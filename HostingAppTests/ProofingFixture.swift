import DivvunRuntime
import Foundation

/// The directory of a Pahkat client with a proofing package in it, whose speller knows the one word `viessu`.
///
/// The box is divvun-runtime's `bindings/fixtures/proofing.pkt.box`.
final class ProofingFixture {
    static let package = "main/proofing-sme"
    static let path = "share/divvun/proofing/se.drb"

    let clientURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)

    private var packageURL: URL { clientURL.appendingPathComponent("packages/\(Self.package)", isDirectory: true) }
    var boxURL: URL { packageURL.appendingPathComponent("package.pkt.box") }

    deinit {
        try? FileManager.default.removeItem(at: clientURL)
    }

    /// Installs the package, or another copy of it in place of the last, as Pahkat installs an update: a new file.
    func install() throws {
        let source = Bundle(for: Self.self).url(forResource: "proofing.pkt", withExtension: "box")!
        try? FileManager.default.removeItem(at: packageURL)
        try FileManager.default.createDirectory(at: packageURL, withIntermediateDirectories: true)
        try Data(contentsOf: source).write(to: boxURL)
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
