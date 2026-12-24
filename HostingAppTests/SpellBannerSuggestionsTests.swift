@testable import BaseKeyboard
import DivvunRuntime
import XCTest

final class SpellBannerSuggestionsTests: XCTestCase {
    private let fixture = ProofingFixture()

    // MARK: - Banner items

    func test_incorrectWord_firstSuggestionIsACorrection() {
        let items = SpellBanner.makeSuggestionBannerItems(
            currentWord: "helo", suggestions: ["hello", "help"], isWordCorrect: false
        )
        XCTAssertEqual(items.map(describe), ["human:helo:false=helo", "correction:hello=hello", "normal:help=help"])
    }

    func test_correctWord_hasNoCorrection() {
        let items = SpellBanner.makeSuggestionBannerItems(
            currentWord: "help", suggestions: ["hello", "held"], isWordCorrect: true
        )
        XCTAssertEqual(items.map(describe), ["human:help:true=help", "normal:hello=hello", "normal:held=held"])
    }

    func test_currentWordIsNotSuggestedTwice() {
        let items = SpellBanner.makeSuggestionBannerItems(
            currentWord: "help", suggestions: ["help", "hello", "help"], isWordCorrect: false
        )
        XCTAssertEqual(items.map(describe), ["human:help:false=help", "correction:hello=hello"])
    }

    func test_userDictionaryMarker_isKeptInTitleButNotValue() {
        let items = SpellBanner.makeSuggestionBannerItems(
            currentWord: "helo", suggestions: ["*heloo", "hello"], isWordCorrect: false
        )
        XCTAssertEqual(items.map(describe), ["human:helo:false=helo", "correction:*heloo=heloo", "normal:hello=hello"])
    }

    func test_noSuggestions_showsOnlyTheCurrentWord() {
        let items = SpellBanner.makeSuggestionBannerItems(currentWord: "helo", suggestions: [], isWordCorrect: false)
        XCTAssertEqual(items.map(describe), ["human:helo:false=helo"])
    }

    // MARK: - Suggestion operation

    func test_operation_checksTheWordWithTheSpeller() throws {
        let speller = try makeSpeller()

        let misspelt = try XCTUnwrap(result(for: "viesu", speller: speller))
        XCTAssertFalse(misspelt.isWordCorrect)
        XCTAssertEqual(misspelt.suggestions, ["viessu"])

        let known = try XCTUnwrap(result(for: "viessu", speller: speller))
        XCTAssertTrue(known.isWordCorrect)
        XCTAssertEqual(known.suggestions, ["viessu"], "correct words get suggestions too, the word itself among them")
    }

    /// Lushootseed's lexicon has x and its caron as two symbols, and none for the letter they make.
    func test_operation_lexiconWithALetterAndItsMarkApart_knowsItsWords() throws {
        let word = "x\u{30C}əč"
        let package = "main/proofing-lut"
        try fixture.install(package, from: "letters-apart.pkt")
        let speller = try Speller(ProofingBundle(package: package, path: "share/divvun/proofing/lut.drb",
                                                 clientURL: fixture.clientURL))

        let known = try XCTUnwrap(result(for: word, speller: speller))
        XCTAssertTrue(known.isWordCorrect)
        XCTAssertEqual(known.suggestions, [word])

        let misspelt = try XCTUnwrap(result(for: "xəč", speller: speller))
        XCTAssertFalse(misspelt.isWordCorrect)
        XCTAssertEqual(misspelt.suggestions, [word])
    }

    func test_operation_textWithoutAWord_isCorrect() throws {
        let outcome = try XCTUnwrap(result(for: "–", speller: try makeSpeller()))
        XCTAssertTrue(outcome.isWordCorrect)
        XCTAssertEqual(outcome.suggestions, [])
    }

    func test_operation_putsTheUserDictionarysSuggestionFirst() throws {
        let dictionary = UserDictionary(locale: KeyboardLocale(identifier: "se-x-test", languageName: "Test"))
        dictionary.addWordManually("viesut")
        defer { dictionary.removeWord("viesut") }

        let outcome = try XCTUnwrap(result(for: "viesu", speller: try makeSpeller(), userDictionary: dictionary))
        XCTAssertEqual(outcome.suggestions, ["*viesut", "viessu"])
    }

    func test_operation_cancelledWhileItRuns_doesNotComplete() throws {
        let speller = try makeSpeller()
        let queue = OperationQueue()
        for length in 1...40 {
            let op = SuggestionOperation(userDictionary: nil, speller: speller,
                                         word: String(repeating: "viesu", count: length)) { _ in
                XCTFail("completed")
            }
            queue.addOperation(op)
            op.cancel()
        }
        queue.waitUntilAllOperationsAreFinished()
        let mainQueueDrained = expectation(description: "drained")
        DispatchQueue.main.async { mainQueueDrained.fulfill() }
        wait(for: [mainQueueDrained], timeout: 5)

        XCTAssertNotNil(result(for: "viesu", speller: speller), "the speller goes on working")
    }

    func test_operation_withoutASpeller_givesNoResult() {
        XCTAssertNil(result(for: "helo", speller: nil))
    }

    func test_operation_cancelled_doesNotComplete() throws {
        let completed = expectation(description: "completion")
        completed.isInverted = true
        let op = SuggestionOperation(userDictionary: nil, speller: try makeSpeller(), word: "helo") { _ in
            completed.fulfill()
        }
        op.cancel()
        op.start()
        wait(for: [completed], timeout: 0.2)
    }

    func test_operation_completesOnTheMainThread() throws {
        let speller = try makeSpeller()
        let done = expectation(description: "completion")
        let op = SuggestionOperation(userDictionary: nil, speller: speller, word: "helo") { _ in
            XCTAssertTrue(Thread.isMainThread)
            done.fulfill()
        }
        let queue = OperationQueue()
        queue.addOperation(op)
        wait(for: [done], timeout: 5)
    }

    // MARK: - Helpers

    private func result(for word: String, speller: Speller?, userDictionary: UserDictionary? = nil) -> SuggestionResult? {
        let done = expectation(description: "completion")
        var result: SuggestionResult?
        let op = SuggestionOperation(userDictionary: userDictionary, speller: speller, word: word) {
            result = $0
            done.fulfill()
        }
        op.start()
        wait(for: [done], timeout: 5)
        return result
    }

    /// The speller as the keyboard loads it.
    private func makeSpeller() throws -> Speller {
        try fixture.install()
        return try Speller(ProofingBundle(package: ProofingFixture.package, path: ProofingFixture.path,
                                          clientURL: fixture.clientURL))
    }

    private func describe(_ item: SpellBannerItem) -> String {
        switch item.title {
        case .humanInput(let word, let isCorrect):
            return "human:\(word):\(isCorrect)=\(item.value)"
        case .correction(let word):
            return "correction:\(word)=\(item.value)"
        case .normal(let word):
            return "normal:\(word)=\(item.value)"
        }
    }
}
