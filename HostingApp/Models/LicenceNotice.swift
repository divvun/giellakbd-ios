import DivvunRuntime
import Foundation

/// The notice of one of the open-source libraries in the app, which its licence asks for.
struct LicenceNotice: Decodable, Hashable {
    let name: String
    let version: String?
    let licence: String
    let url: String?
    let text: String

    /// Those of the libraries in Divvun Runtime, and of the app's own, which are in `notices.json`, by name.
    static func all() -> [LicenceNotice] {
        let file = Bundle.main.url(forResource: "notices", withExtension: "json")!
        let own = try! JSONDecoder().decode([LicenceNotice].self, from: Data(contentsOf: file))
        let runtime = ((try? Notice.all()) ?? []).map {
            LicenceNotice(name: $0.name, version: $0.version, licence: $0.licence, url: $0.url, text: $0.text)
        }
        return Set(own + runtime).sorted {
            ($0.name.lowercased(), $0.version ?? "") < ($1.name.lowercased(), $1.version ?? "")
        }
    }
}
