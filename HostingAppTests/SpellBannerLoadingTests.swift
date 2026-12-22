@testable import BaseKeyboard
import DivvunRuntime
import XCTest

final class SpellBannerLoadingTests: XCTestCase {
    private let locale = KeyboardLocale(identifier: "se", languageName: "North Sámi")
    private let fixture = ProofingFixture()
    private var window: UIWindow!
    private var sut: SpellBanner!
    /// Made-up words, so the speller doesn't know them. The picking test may add them to the shared user dictionary.
    private let pickingWords = ["zorb", "zorp"]

    override func setUp() {
        super.setUp()
        window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.isHidden = false
        // The test host has no proofing bundle, so this initial load finds nothing.
        sut = SpellBanner(theme: Theme.current(for: UITraitCollection(userInterfaceIdiom: .phone)))
    }

    override func tearDown() {
        for word in pickingWords { sut.dictionaryService?.dictionary.removeWord(word) }
        sut.view.removeFromSuperview()
        sut = nil
        window = nil
        super.tearDown()
    }

    func test_loadedSpeller_isPutInUseOnTheMainThread() throws {
        let loaded = expectation(description: "loaded")
        sut.spellerDidLoad = {
            XCTAssertTrue(Thread.isMainThread)
            loaded.fulfill()
        }
        try fixture.install()
        sut.loadSpeller(from: bundle, locale: { self.locale })
        wait(for: [loaded], timeout: 10)
    }

    func test_afterLoading_suggestionsAppear() throws {
        try loadSpeller()
        showBanner()

        sut.updateSuggestions(try CursorContext(before: "viesu", after: ""))

        let shown = expectation(for: NSPredicate { _, _ in self.texts().starts(with: ["\"viesu\"", "viessu"]) },
                                evaluatedWith: nil)
        wait(for: [shown], timeout: 5)
    }

    func test_finishingAWord_dropsItsSuggestions() throws {
        try loadSpeller()
        showBanner()

        for _ in 0..<20 {
            sut.updateSuggestions(try CursorContext(before: "viesu", after: ""))
            sut.updateSuggestions(try CursorContext(before: "viesu ", after: ""))
        }

        let shown = expectation(for: NSPredicate { _, _ in self.texts().contains { !$0.isEmpty } }, evaluatedWith: nil)
        shown.isInverted = true
        wait(for: [shown], timeout: 1)
    }

    func test_missingPackage_isNotLoaded() {
        assertNothingLoads()
    }

    func test_brokenPackage_isNotLoaded() throws {
        try fixture.installBroken()
        assertNothingLoads()
    }

    func test_bundleMissingFromThePackage_isNotLoaded() throws {
        try fixture.install()
        assertNothingLoads(path: "share/divvun/proofing/se-x-other.drb")
    }

    // MARK: - Updates

    func test_theSamePackage_isNotLoadedAgain() throws {
        try loadSpeller()
        assertNothingLoads()
    }

    func test_anUpdatedPackage_isLoaded_andTheOldSpellerIsFreed() throws {
        weak var oldService: UserDictionaryService?
        weak var oldSpeller: Speller?
        try autoreleasepool {
            try loadSpeller()
            oldService = sut.dictionaryService
            oldSpeller = Mirror(reflecting: try XCTUnwrap(oldService)).descendant("speller") as? Speller
        }
        XCTAssertNotNil(oldSpeller)

        try autoreleasepool { try loadSpeller() }

        XCTAssertNil(oldService)
        XCTAssertNil(oldSpeller)
    }

    func test_aBrokenUpdate_leavesTheSpellerInUse() throws {
        try loadSpeller()
        let service = sut.dictionaryService
        try fixture.installBroken()
        assertNothingLoads()
        XCTAssertTrue(sut.dictionaryService === service)
    }

    func test_bannersAliveTogether_shareASpeller() throws {
        func speller(of banner: SpellBanner) throws -> Speller {
            try XCTUnwrap(Mirror(reflecting: try XCTUnwrap(banner.dictionaryService)).descendant("speller") as? Speller)
        }
        try loadSpeller()
        let first = sut!
        sut = SpellBanner(theme: Theme.current(for: UITraitCollection(userInterfaceIdiom: .phone)))
        try loadSpeller(installing: false)
        XCTAssertTrue(try speller(of: first) === speller(of: sut))
    }

    func test_pickingASuggestion_teachesTheUserDictionaryTheSuggestion_notTheTypo() throws {
        try loadSpeller()
        let dictionary = try XCTUnwrap(sut.dictionaryService?.dictionary)
        for word in pickingWords { dictionary.removeWord(word) }
        let delegate = PickingDelegate()
        sut.delegate = delegate
        // What the keyboard does after a suggestion is picked: the word is replaced, then a space is added.
        delegate.onSelect = { suggestion in
            self.sut.updateSuggestions(try! CursorContext(before: suggestion, after: ""))
            self.sut.updateSuggestions(try! CursorContext(before: suggestion + " ", after: ""))
        }

        for length in 1...4 {
            sut.updateSuggestions(try CursorContext(before: String("zorb".prefix(length)), after: ""))
        }
        sut.didSelectBannerItem(try XCTUnwrap(sut.view as? SpellBannerView),
                                item: SpellBannerItem(title: .normal("zorp"), value: "zorp"))
        sut.dictionaryQueue.sync {}

        XCTAssertEqual(delegate.selected, ["zorp"])
        XCTAssertFalse(dictionary.containsWord("zorb"))
        XCTAssertTrue(dictionary.containsWord("zorp"))
    }

    // MARK: - Helpers

    private var bundle: ProofingBundle {
        ProofingBundle(package: ProofingFixture.package, path: ProofingFixture.path, clientURL: fixture.clientURL)
    }

    private func loadSpeller(installing: Bool = true) throws {
        if installing {
            try fixture.install()
        }
        let loaded = expectation(description: "loaded")
        sut.spellerDidLoad = { loaded.fulfill() }
        sut.loadSpeller(from: bundle, locale: { self.locale })
        wait(for: [loaded], timeout: 10)
    }

    private func assertNothingLoads(path: String = ProofingFixture.path) {
        let loaded = expectation(description: "loaded")
        loaded.isInverted = true
        sut.spellerDidLoad = { loaded.fulfill() }
        sut.loadSpeller(from: ProofingBundle(package: ProofingFixture.package, path: path, clientURL: fixture.clientURL),
                        locale: { self.locale })
        wait(for: [loaded], timeout: 1)
    }

    private func showBanner() {
        let view = sut.view
        view.translatesAutoresizingMaskIntoConstraints = false
        window.addSubview(view)
        NSLayoutConstraint.activate([
            view.topAnchor.constraint(equalTo: window.topAnchor),
            view.leftAnchor.constraint(equalTo: window.leftAnchor),
            view.widthAnchor.constraint(equalToConstant: 390),
            view.heightAnchor.constraint(equalToConstant: 48)
        ])
        window.layoutIfNeeded()
    }

    private func texts() -> [String] {
        window.layoutIfNeeded()
        guard let collectionView = sut.view.subviews.compactMap({ $0 as? UICollectionView }).first else {
            return []
        }
        collectionView.layoutIfNeeded()
        return collectionView.indexPathsForVisibleItems.sorted().compactMap {
            collectionView.cellForItem(at: $0)?.contentView.subviews.compactMap { $0 as? UILabel }.first?.attributedText?.string
        }
    }
}

private final class PickingDelegate: SpellBannerDelegate {
    var hasFullAccess: Bool { true }
    var selected: [String] = []
    var onSelect: ((String) -> Void)?

    func didSelectSuggestion(banner: SpellBanner, suggestion: String) {
        selected.append(suggestion)
        onSelect?(suggestion)
    }
}
