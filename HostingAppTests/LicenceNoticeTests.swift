@testable import HostingApp
import XCTest

final class LicenceNoticeTests: XCTestCase {
    func test_hasTheLibrariesOfTheApp_ofDivvunRuntime_andOfPahkat_byName() {
        let notices = LicenceNotice.all()
        let names = notices.map(\.name)
        for name in ["DeviceKit", "Sentry", "SimpleButton", "SQLite.swift", "memmap2", "frakt"] {
            XCTAssertTrue(names.contains(name), name)
        }
        XCTAssertEqual(names, names.sorted { $0.lowercased() < $1.lowercased() })
        XCTAssertEqual(notices.filter { $0.text.isEmpty || $0.licence.isEmpty }, [])
    }

    func test_aReleaseInTwoLists_isThereOnce() {
        // The lists may have the same text with other line breaks.
        let merged = LicenceNotice.merged([notice("serde", "1.0.2", text: "a\nb"), notice("serde", "1.0.2", text: "a\r\nb")])
        XCTAssertEqual(merged, [notice("serde", "1.0.2", text: "a\nb")])
    }

    func test_releasesWithOneText_areTogether_andThoseWithOthersApart() {
        let merged = LicenceNotice.merged([notice("sha2", "0.11.1", text: "new"), notice("memmap2", "0.9.12"),
                                           notice("memmap2", "0.9.9"), notice("Sentry"), notice("sha2", "0.10.9")])
        XCTAssertEqual(merged, [notice("memmap2", "0.9.9", "0.9.12"), notice("Sentry"), notice("sha2", "0.10.9"),
                                notice("sha2", "0.11.1", text: "new")])
    }

    private func notice(_ name: String, _ versions: String..., text: String = "text") -> LicenceNotice {
        LicenceNotice(name: name, versions: versions, licence: "MIT", url: nil, text: text)
    }
}
