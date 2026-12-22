import DivvunRuntime
import Foundation

/// A keyboard's proofing bundle: a `.drb` inside the box of an installed Pahkat package. The app installs the package
/// into the app group's container, and the keyboard reads the bundle where it lies in the box.
struct ProofingBundle: Equatable {
    /// The package's id, such as `main/proofing-sme`.
    let package: String
    /// The bundle's path in the package's box, such as `share/divvun/proofing/se.drb`.
    let path: String
    /// The installed package's box.
    let box: URL

    /// Pahkat installs a package in `packages/<id>` in its client's directory.
    init(package: String, path: String, clientURL: URL = KeyboardSettings.pahkatClientURL) {
        self.package = package
        self.path = path
        box = clientURL.appendingPathComponent("packages/\(package)/package.pkt.box")
    }

    var isInstalled: Bool {
        FileManager.default.fileExists(atPath: box.path)
    }
}

extension Bundle {
    /// The proofing bundle of the keyboard this bundle is of, or `nil` if its language has none. kbdgen writes both
    /// keys to the keyboard's Info.plist.
    var proofingBundle: ProofingBundle? {
        guard let package = infoDictionary?["DivvunProofingPackage"] as? String, !package.isEmpty,
              let path = infoDictionary?["DivvunProofingPath"] as? String, !path.isEmpty else {
            return nil
        }
        return ProofingBundle(package: package, path: path)
    }
}

extension Speller {
    /// Loads the speller of `bundle`, and nothing else in it. It gives suggestions for correct words too, as the banner
    /// shows alternatives to them.
    convenience init(_ bundle: ProofingBundle) throws {
        try self.init(.fromBundle(bundle.box.path, member: bundle.path, pipeline: "speller"), suggestions: .all)
    }
}
