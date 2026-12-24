import DivvunRuntime
import Foundation

/// The directory of a Pahkat client with a proofing package in it, whose speller knows the one word `viessu`.
///
/// The box is divvun-runtime's `bindings/fixtures/proofing.pkt.box`.
final class ProofingFixture {
    static let package = "main/proofing-sme"
    static let path = "share/divvun/proofing/se.drb"

    let clientURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)

    var boxURL: URL { boxURL(of: Self.package) }

    private func boxURL(of package: String) -> URL {
        clientURL.appendingPathComponent("packages/\(package)/package.pkt.box")
    }

    deinit {
        try? FileManager.default.removeItem(at: clientURL)
    }

    /// Installs the package, or another copy of it in place of the last, as Pahkat installs an update: a new file.
    func install(_ package: String = ProofingFixture.package, from resource: String = "proofing.pkt") throws {
        let source = Bundle(for: Self.self).url(forResource: resource, withExtension: "box")!
        let box = boxURL(of: package)
        try? FileManager.default.removeItem(at: box)
        try FileManager.default.createDirectory(at: box.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(contentsOf: source).write(to: box)
    }

    /// Puts a file that is no box in the package's place.
    func installBroken() throws {
        try install()
        try FileManager.default.removeItem(at: boxURL)
        try Data("not a box".utf8).write(to: boxURL)
    }

    func speller() throws -> Speller {
        try install()
        return try Speller(.fromBundle(boxURL.path, member: Self.path, pipeline: "speller"))
    }
}
