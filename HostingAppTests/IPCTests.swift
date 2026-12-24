@testable import BaseKeyboard
@testable import HostingApp
import XCTest

/// The app's side of `IPC` against the keyboard's, each from its own module.
final class IPCTests: XCTestCase {
    private let app = HostingApp.IPC()
    private let keyboard = BaseKeyboard.IPC()
    private let package = "main/proofing-sme"

    override func tearDown() {
        app.setDownloading([])
        app.setUnavailable([])
        super.tearDown()
    }

    func test_theKeyboardSeesADownload_byThePackagesId() {
        app.setDownloading([package])
        XCTAssertTrue(keyboard.isDownloading(id: package))
        XCTAssertFalse(keyboard.isDownloading(id: "main/proofing-sma"))
        app.setDownloading([])
        XCTAssertFalse(keyboard.isDownloading(id: package))
    }

    func test_settingDownloads_dropsThoseNotNamed() {
        app.setDownloading([package, "main/proofing-sma"])
        app.setDownloading(["main/proofing-sma", "main/proofing-smj"])
        XCTAssertFalse(keyboard.isDownloading(id: package))
        XCTAssertTrue(keyboard.isDownloading(id: "main/proofing-sma"))
        XCTAssertTrue(keyboard.isDownloading(id: "main/proofing-smj"))
    }

    func test_theKeyboardSeesAPackageWithNoRelease_apartFromDownloads() {
        app.setUnavailable([package])
        app.setDownloading(["main/proofing-sma"])
        XCTAssertTrue(keyboard.isUnavailable(id: package))
        XCTAssertFalse(keyboard.isDownloading(id: package))
        XCTAssertFalse(keyboard.isUnavailable(id: "main/proofing-sma"))
        app.setUnavailable([])
        XCTAssertFalse(keyboard.isUnavailable(id: package))
        XCTAssertTrue(keyboard.isDownloading(id: "main/proofing-sma"))
    }

    func test_theKeyboardIsToldOfThePackage_whenItsDownloadBeginsAndEnds() {
        let spy = Spy()
        keyboard.delegate = spy

        spy.began = expectation(description: "began")
        app.setDownloading([package])
        wait(for: [spy.began!], timeout: 3)
        XCTAssertEqual(spy.beganIds, [package])

        spy.ended = expectation(description: "ended")
        app.setDownloading([])
        wait(for: [spy.ended!], timeout: 3)
        XCTAssertEqual(spy.endedIds, [package])
    }

    private final class Spy: BaseKeyboard.IPCDelegate {
        var began: XCTestExpectation?
        var ended: XCTestExpectation?
        var beganIds: [String] = []
        var endedIds: [String] = []

        func didBeginDownloading(id: String) {
            beganIds.append(id)
            began?.fulfill()
        }

        func didEndDownloading(id: String) {
            endedIds.append(id)
            ended?.fulfill()
        }
    }
}
