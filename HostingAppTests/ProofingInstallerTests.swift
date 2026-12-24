@testable import HostingApp
import XCTest

final class ProofingInstallerTests: XCTestCase {
    private let fixture = ProofingFixture()
    private let client = FakePackageClient()
    private let ipc = IPC()
    private var keyboards: [AppKeyboard] = []
    private var oldSpellersURL: URL { fixture.clientURL.appendingPathComponent("old") }

    private let se = "main/proofing-sme"
    private let crk = "main/proofing-crk"

    override func setUp() {
        super.setUp()
        keyboards = [keyboard("Northern Sami", se)]
    }

    override func tearDown() {
        ipc.setDownloading([])
        ipc.setUnavailable([])
        super.tearDown()
    }

    // MARK: - What it installs

    func test_installsThePackagesOfTheEnabledKeyboards() {
        keyboards = [keyboard("Northern Sami", se), keyboard("Plains Cree", crk, isEnabled: false),
                     AppKeyboard(name: "Faroese", proofing: nil, isEnabled: true)]
        let sut = makeSUT()
        sut.update()
        XCTAssertEqual(client.runs, [.init(installing: [se], removing: [], updating: true)])
        XCTAssertEqual(sut.activity, .planning)
    }

    func test_variantsOfALanguage_shareItsPackage() {
        keyboards = [keyboard("Plains Cree", crk), keyboard("Plains Cree (syllabics)", crk)]
        let sut = makeSUT()
        sut.update()
        XCTAssertEqual(client.runs.map(\.installing), [[crk]])
        client.plan([PackageDownload(package: crk, size: 100, remaining: 100)])
        XCTAssertEqual(sut.activity,
                       .downloading(languages: ["Plains Cree", "Plains Cree (syllabics)"], bytes: 0, of: 100))
    }

    func test_deletesThePackagesOfRemovedKeyboards() {
        keyboards = [keyboard("Northern Sami", se), keyboard("Plains Cree", crk, isEnabled: false)]
        install(se, crk, "main/something-else")
        makeSUT().update()
        XCTAssertEqual(client.runs, [.init(installing: [], removing: [crk], updating: true)])
    }

    func test_aPackageWhoseFilesAreGone_isInstalledAgain() {
        client.installed = [se]
        makeSUT().update()
        XCTAssertEqual(client.runs.map(\.installing), [[se]])
    }

    func test_theLastKeyboardRemoved_deletesItsPackage() {
        keyboards = [keyboard("Northern Sami", se, isEnabled: false)]
        install(se)
        makeSUT().update()
        XCTAssertEqual(client.runs, [.init(installing: [], removing: [se], updating: true)])
    }

    func test_notKnowingWhichKeyboardsAreEnabled_deletesNothing() {
        keyboards = []
        install(se)
        makeSUT().update()
        XCTAssertEqual(client.runs, [.init(installing: [], removing: [], updating: true)])
    }

    func test_nothingToInstallOrUpdate_doesNotRun() {
        keyboards = [AppKeyboard(name: "Faroese", proofing: nil, isEnabled: true)]
        let sut = makeSUT()
        sut.update()
        XCTAssertEqual(client.runs, [])
        XCTAssertEqual(sut.activity, .idle)
    }

    func test_looksForUpdatesOnceInAWhile_butInstallsWhatIsMissingAtOnce() {
        install(se)
        let sut = makeSUT()
        sut.update()
        client.end()
        sut.update()
        XCTAssertEqual(client.runs.count, 1)

        sut.update(always: true)
        client.end()
        XCTAssertEqual(client.runs.count, 2)

        keyboards.append(keyboard("Plains Cree", crk))
        sut.update()
        XCTAssertEqual(client.runs.last?.installing, [crk])
    }

    func test_aKeyboardEnabledDuringTheRun_isInstalledAfterIt() {
        let sut = makeSUT()
        sut.update()
        keyboards.append(keyboard("Plains Cree", crk))
        sut.update()
        XCTAssertEqual(client.runs.count, 1)

        install(se)
        client.end()
        XCTAssertEqual(client.runs.map(\.installing), [[se], [crk]])
    }

    func test_aKeyboardRemovedDuringTheRun_stopsItsDownload() {
        let sut = makeSUT()
        sut.update()
        client.plan([PackageDownload(package: se, size: 521, remaining: 500)])
        XCTAssertTrue(ipc.isDownloading(id: se))

        keyboards = [keyboard("Northern Sami", se, isEnabled: false)]
        sut.update()
        XCTAssertEqual(client.stops, 1)
        XCTAssertEqual(sut.activity, .idle)
        XCTAssertFalse(ipc.isDownloading(id: se))
        XCTAssertEqual(client.runs.count, 1)
    }

    func test_oneOfTwoKeyboardsRemovedDuringTheRun_letsItGoOn() {
        keyboards.append(keyboard("Plains Cree", crk))
        let sut = makeSUT()
        sut.update()
        client.plan([PackageDownload(package: se, size: 521, remaining: 500), PackageDownload(package: crk, size: 5, remaining: 5)])
        keyboards = [keyboard("Northern Sami", se), keyboard("Plains Cree", crk, isEnabled: false)]
        sut.update()
        keyboards = []
        sut.update()
        XCTAssertEqual(client.stops, 0)
    }

    // MARK: - What it says

    func test_saysHowFarTheDownloadIs() {
        let sut = makeSUT()
        sut.update()
        client.plan([PackageDownload(package: se, size: 521, remaining: 521)])
        XCTAssertEqual(sut.activity, .downloading(languages: ["Northern Sami"], bytes: 0, of: 521))
        client.send(.downloaded(bytes: 100, package: se))
        XCTAssertEqual(sut.activity, .downloading(languages: ["Northern Sami"], bytes: 100, of: 521))
        client.send(.downloaded(bytes: 521, package: se))
        XCTAssertEqual(sut.activity, .installing)
        install(se)
        client.end()
        XCTAssertEqual(sut.activity, .idle)
    }

    func test_waitsForWiFi_untilTheUserLetsItUseMobileData() {
        let sut = makeSUT()
        sut.update()
        client.isWaitingForWiFi = true
        client.plan([PackageDownload(package: se, size: 521, remaining: 500)])
        XCTAssertEqual(sut.activity, .waitingForWiFi(languages: ["Northern Sami"], bytes: 500))
        XCTAssertFalse(ipc.isDownloading(id: se))

        sut.allowMobileData()
        XCTAssertEqual(sut.activity, .downloading(languages: ["Northern Sami"], bytes: 21, of: 521))
        XCTAssertTrue(ipc.isDownloading(id: se))
    }

    func test_goesOnWithARunFromAnEarlierLaunch() {
        client.isRunning = true
        client.downloads = [PackageDownload(package: se, size: 521, remaining: 21)]
        let sut = makeSUT()
        sut.open()
        XCTAssertEqual(sut.activity, .downloading(languages: ["Northern Sami"], bytes: 500, of: 521))
        sut.update()
        XCTAssertEqual(client.runs, [])
    }

    func test_aLanguageWithNoSpellerYet_isNoError_andDoesNotStopTheOthers() {
        keyboards.append(keyboard("Plains Cree", crk))
        let sut = makeSUT()
        sut.update()
        install(se)
        client.end(unavailable: [crk])
        XCTAssertEqual(sut.activity, .idle)
        XCTAssertEqual(sut.languagesWithoutSpeller, ["Plains Cree"])
        XCTAssertTrue(ipc.isUnavailable(id: crk))
        XCTAssertFalse(ipc.isUnavailable(id: se))

        sut.update()
        XCTAssertEqual(client.runs.count, 1, "not asked for again until the next check")
        sut.update(always: true)
        XCTAssertEqual(client.runs.last?.installing, [crk])
        client.end(failure: PackageFailure(code: "network", message: "No connection"))
        XCTAssertEqual(sut.languagesWithoutSpeller, ["Plains Cree"], "it is still so for all the app knows")
        sut.update(always: true)
        install(se, crk)
        client.end()
        XCTAssertEqual(sut.languagesWithoutSpeller, [])
        XCTAssertFalse(ipc.isUnavailable(id: crk))
    }

    // MARK: - Failures

    func test_aFailureWithASpellerMissing_isShown_andTriedAgain() {
        let sut = makeSUT()
        sut.update()
        client.end(failure: PackageFailure(code: "network", message: "No connection"))
        XCTAssertEqual(sut.activity, .failed(message: "No connection"))
        sut.update()
        XCTAssertEqual(client.runs.count, 2)
    }

    func test_failingToLookForUpdates_isNotShown() throws {
        install(se)
        let sut = makeSUT()
        sut.update()
        client.end(failure: PackageFailure(code: "server", message: "Down"))
        XCTAssertEqual(sut.activity, .idle)
        sut.update()
        XCTAssertEqual(client.runs.count, 2)
    }

    func test_failingToInstallAnUpdate_isShown() throws {
        install(se)
        let sut = makeSUT()
        sut.update()
        client.plan([PackageDownload(package: se, size: 5, remaining: 5)])
        client.end(failure: PackageFailure(code: "io", message: "No room"))
        XCTAssertEqual(sut.activity, .failed(message: "No room"))
    }

    func test_aRunCutShortBySuspension_startsAgain_butNotForever() {
        let sut = makeSUT()
        sut.update()
        for _ in 0..<10 where client.isRunning {
            client.end(failure: PackageFailure(code: "suspended", message: "Out of time"))
        }
        XCTAssertEqual(client.runs.count, 4)
        XCTAssertEqual(sut.activity, .failed(message: "Out of time"))
    }

    func test_aClientThatDoesNotOpen_isAFailure_andIsTriedAgain() {
        client.openFailure = PackageFailure(code: "state", message: "Damaged")
        let sut = makeSUT()
        sut.update()
        XCTAssertEqual(sut.activity, .failed(message: "Damaged"))
        client.openFailure = nil
        sut.update()
        XCTAssertEqual(client.runs.count, 1)
    }

    func test_theAppsVersion_alwaysHasThreeNumbers() {
        for (version, expected) in [("1.0", "1.0.0"), ("3.12.0", "3.12.0"), ("4", "4.0.0"), ("1.2.3.4", "1.2.3"), ("", "0.0.0")] {
            XCTAssertEqual(PahkatPackageClient.version(version), expected)
        }
    }

    // MARK: - Development releases

    func test_onDev_installsButDoesNotUpdate() {
        keyboards.append(keyboard("Plains Cree", crk))
        install(se)
        makeSUT(channel: .dev).update()
        XCTAssertEqual(client.runs, [.init(installing: [crk], removing: [], updating: false)])
    }

    func test_onDev_offersUpdates_andTheUserStartsThem() {
        install(se)
        client.updates = [PackageDownload(package: se, size: 521, remaining: 521)]
        let sut = makeSUT(channel: .dev)
        let offered = expectation(description: "offered")
        sut.onChange = { offered.fulfill() }
        sut.update()
        wait(for: [offered], timeout: 5)
        XCTAssertEqual(sut.activity, .updatesAvailable(bytes: 521))
        XCTAssertEqual(client.runs, [])

        sut.onChange = nil
        sut.updateNow()
        XCTAssertEqual(client.runs, [.init(installing: [], removing: [], updating: true)])
    }

    // MARK: - Telling the keyboards

    func test_keyboardsAreToldOfTheDownload_untilItIsInstalled() {
        let sut = makeSUT()
        ipc.setDownloading(["speller-sme"])
        sut.update()
        XCTAssertFalse(ipc.isDownloading(id: "speller-sme"), "left by an earlier launch")
        client.plan([PackageDownload(package: se, size: 521, remaining: 521)])
        XCTAssertTrue(ipc.isDownloading(id: se))
        client.send(.downloaded(bytes: 521, package: se))
        XCTAssertTrue(ipc.isDownloading(id: se), "it is yet to be installed")
        install(se)
        client.end()
        XCTAssertFalse(ipc.isDownloading(id: se))
    }

    // MARK: - In the background

    func test_whatWokeTheApp_isToldOnce_whenTheDownloadsHaveStarted() {
        var told = 0
        let sut = makeSUT()
        sut.update(always: true) { told += 1 }
        XCTAssertEqual(told, 0)
        client.plan([PackageDownload(package: se, size: 521, remaining: 521)])
        XCTAssertEqual(told, 1)
        client.end()
        XCTAssertEqual(told, 1)
    }

    func test_whatWokeTheApp_isTold_whenARunIsGoingOnAlready() {
        var told: [String] = []
        let sut = makeSUT()
        sut.update { told.append("first") }
        sut.update { told.append("second") }
        XCTAssertEqual(told, ["first", "second"])
    }

    func test_whatWokeTheApp_isTold_whenThereIsNothingToDo() {
        keyboards = []
        var told = 0
        makeSUT().update { told += 1 }
        XCTAssertEqual(told, 1)

        client.openFailure = PackageFailure(code: "state", message: "Damaged")
        makeSUT().update { told += 1 }
        XCTAssertEqual(told, 2)
    }

    // MARK: - The spellers from before

    func test_oldSpellers_areDeleted_onceTheNewOneWorks() throws {
        try makeOldSpellers()
        let sut = makeSUT()
        sut.update()
        client.plan([PackageDownload(package: se, size: 521, remaining: 521)])
        XCTAssertTrue(oldSpellersExist)

        install(se)
        client.end()
        let deleted = expectation(for: NSPredicate { _, _ in !self.oldSpellersExist }, evaluatedWith: nil)
        wait(for: [deleted], timeout: 10)
    }

    func test_oldSpellers_areKept_whileTheNewOneDoesNotLoad() throws {
        try makeOldSpellers()
        let sut = makeSUT()
        sut.update()
        install(se)
        try fixture.installBroken()
        client.end()
        assertOldSpellersStay()
    }

    func test_oldSpellers_areKept_whileThereIsNoNewOne() throws {
        try makeOldSpellers()
        let sut = makeSUT()
        sut.update()
        client.end(unavailable: [se])
        sut.update()
        assertOldSpellersStay()
    }

    // MARK: - Helpers

    private func makeSUT(channel: ProofingChannel = .stable) -> ProofingInstaller {
        ProofingInstaller(channel: channel, keyboards: { self.keyboards }, ipc: ipc, oldSpellersURL: oldSpellersURL,
                          openClient: { [client] in
                              if let failure = client.openFailure { throw failure }
                              return client
                          })
    }

    /// Has the client say it has installed the packages, and nothing else, with their boxes in place.
    private func install(_ packages: String...) {
        client.installed = Set(packages)
        packages.forEach { try! fixture.install($0) }
    }

    private func keyboard(_ name: String, _ package: String, isEnabled: Bool = true) -> AppKeyboard {
        AppKeyboard(name: name,
                    proofing: ProofingBundle(package: package, path: ProofingFixture.path, clientURL: fixture.clientURL),
                    isEnabled: isEnabled)
    }

    private var oldSpellersExist: Bool { FileManager.default.fileExists(atPath: oldSpellersURL.path) }

    private func makeOldSpellers() throws {
        try FileManager.default.createDirectory(at: oldSpellersURL.appendingPathComponent("pkg/speller-sme"),
                                                withIntermediateDirectories: true)
    }

    private func assertOldSpellersStay() {
        let deleted = expectation(for: NSPredicate { _, _ in !self.oldSpellersExist }, evaluatedWith: nil)
        deleted.isInverted = true
        wait(for: [deleted], timeout: 1)
    }
}

private final class FakePackageClient: PackageClient {
    struct Run: Equatable {
        let installing: Set<String>
        let removing: Set<String>
        let updating: Bool
    }

    var onEvent: ((PackageEvent) -> Void)?
    var isRunning = false
    var isWaitingForWiFi = false
    var downloads: [PackageDownload] = []
    var installed: Set<String> = []
    var updates: [PackageDownload] = []
    var openFailure: PackageFailure?
    private(set) var runs: [Run] = []
    private(set) var stops = 0

    func installedPackages() throws -> Set<String> { installed }

    func startRun(installing: Set<String>, removing: Set<String>, updating: Bool) throws {
        runs.append(Run(installing: installing, removing: removing, updating: updating))
        isRunning = true
    }

    func allowMobileData() { isWaitingForWiFi = false }

    func stopRun() {
        stops += 1
        end(failure: PackageFailure(code: "stopped", message: "Stopped"))
    }

    func checkForUpdates() async throws -> [PackageDownload] { updates }

    func send(_ event: PackageEvent) { onEvent?(event) }

    func plan(_ downloads: [PackageDownload]) {
        self.downloads = downloads
        send(.planned(packages: Set(downloads.map(\.package))))
    }

    func end(unavailable: Set<String> = [], failure: PackageFailure? = nil) {
        isRunning = false
        downloads = []
        send(.ended(unavailable: unavailable, failure: failure))
    }
}
