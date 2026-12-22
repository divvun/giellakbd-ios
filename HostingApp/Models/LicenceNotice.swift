import DivvunRuntime
import Foundation
import PahkatMobileNotices

/// The notice of an open-source library in the app, which its licence asks for.
struct LicenceNotice: Hashable {
    let name: String
    /// More than one when the app holds several releases of the library.
    let versions: [String]
    let licence: String
    let url: String?
    let text: String

    /// Those of the libraries in Divvun Runtime and Pahkat, and of the app's own, which are in `notices.json`.
    static func all() -> [LicenceNotice] {
        let file = Bundle.main.url(forResource: "notices", withExtension: "json")!
        let own = try! JSONDecoder().decode([DivvunRuntime.Notice].self, from: Data(contentsOf: file))
        let runtime = (try? DivvunRuntime.Notice.all()) ?? []
        let pahkat = (try? PahkatMobileNotices.Notice.all()) ?? []
        return merged((own + runtime).map {
            LicenceNotice(name: $0.name, versions: $0.version.map { [$0] } ?? [], licence: $0.licence, url: $0.url, text: $0.text)
        } + pahkat.map {
            LicenceNotice(name: $0.name, versions: $0.version.map { [$0] } ?? [], licence: $0.licence, url: $0.url, text: $0.text)
        })
    }

    /// The notices by name, each library once. A library is only there again when another release of it has another
    /// licence, or another text.
    static func merged(_ notices: [LicenceNotice]) -> [LicenceNotice] {
        var seen: Set<[String]> = []
        let releases = notices.filter { seen.insert([$0.name] + $0.versions).inserted }
        return Dictionary(grouping: releases) { [$0.name, $0.licence, $0.text] }.values
            .map { same in
                LicenceNotice(name: same[0].name,
                              versions: same.flatMap(\.versions).sorted { isEarlier($0, $1) },
                              licence: same[0].licence, url: same[0].url, text: same[0].text)
            }
            .sorted {
                let names = ($0.name.lowercased(), $1.name.lowercased())
                return names.0 == names.1 ? isEarlier($0.versions.first ?? "", $1.versions.first ?? "") : names.0 < names.1
            }
    }

    private static func isEarlier(_ version: String, _ other: String) -> Bool {
        version.compare(other, options: .numeric) == .orderedAscending
    }
}
