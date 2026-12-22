@testable import HostingApp
import XCTest

final class LicenceNoticeTests: XCTestCase {
    func test_hasTheAppsLibraries_andTheRuntimes_byName() {
        let notices = LicenceNotice.all()
        let names = notices.map(\.name)
        for name in ["DeviceKit", "Sentry", "SimpleButton", "SQLite.swift"] {
            XCTAssertTrue(names.contains(name), name)
        }
        XCTAssertGreaterThan(notices.count, 50, "Divvun Runtime's are missing")
        XCTAssertEqual(names, names.sorted { $0.lowercased() < $1.lowercased() })
        XCTAssertEqual(notices.filter { $0.text.isEmpty || $0.licence.isEmpty }, [])
    }
}
