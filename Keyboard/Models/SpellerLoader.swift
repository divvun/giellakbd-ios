import DivvunRuntime
import Foundation
import Sentry

/// A speller, and which file it was read from.
final class LoadedSpeller {
    let speller: Speller
    /// The box's file number. An update puts a new file in the box's place. The speller holds its own file open, so no
    /// other file has the number while the speller is alive.
    fileprivate let fileNumber: Int

    fileprivate init(speller: Speller, fileNumber: Int) {
        self.speller = speller
        self.fileNumber = fileNumber
    }
}

/// Loads spellers off the main thread.
///
/// iOS makes a new view controller each time the keyboard is shown, and may keep the last one for a while. They share a
/// speller while any of them has it, as each speller in use takes many megabytes, and iOS ends a keyboard that takes too
/// much.
final class SpellerLoader {
    static let shared = SpellerLoader()

    /// Serial, so if a speller is asked for while an earlier load is still running, the later one wins.
    /// User-initiated: suggestions can't appear until it finishes.
    private let queue = DispatchQueue(label: "SpellerLoader", qos: .userInitiated)
    private weak var loaded: LoadedSpeller?
    private var loadedBundle: ProofingBundle?

    /// Gives `completion` the speller of the bundle now installed, or `nil` if there is none that loads.
    ///
    /// - Parameter completion: Called on the loader's queue.
    func load(_ bundle: ProofingBundle, completion: @escaping (LoadedSpeller?) -> Void) {
        queue.async { [self] in
            guard let fileNumber = Self.fileNumber(of: bundle.box) else {
                print("No proofing package at \(bundle.box.path)")
                completion(nil)
                return
            }
            if let loaded, loadedBundle == bundle, loaded.fileNumber == fileNumber {
                completion(loaded)
                return
            }
            do {
                let speller = LoadedSpeller(speller: try Speller(bundle), fileNumber: fileNumber)
                loaded = speller
                loadedBundle = bundle
                completion(speller)
            } catch {
                SentrySDK.capture(error: error)
                print("No speller from \(bundle.path) in \(bundle.box.path): \(error)")
                completion(nil)
            }
        }
    }

    private static func fileNumber(of url: URL) -> Int? {
        (try? FileManager.default.attributesOfItem(atPath: url.path))?[.systemFileNumber] as? Int
    }
}
