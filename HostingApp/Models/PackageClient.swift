import Foundation
import PahkatMobile

/// What the app asks of Pahkat. `PahkatPackageClient` does it; tests have one of their own.
///
/// A run plans, downloads in the background, and installs, and goes on in a later launch if the app is ended on the way.
protocol PackageClient: AnyObject {
    /// Called on the main thread.
    var onEvent: ((PackageEvent) -> Void)? { get set }

    /// Whether a run has started and not ended, in this launch or an earlier one.
    var isRunning: Bool { get }
    /// Whether the run's downloads wait for Wi-Fi.
    var isWaitingForWiFi: Bool { get }
    /// What the run has to download, once it has planned.
    var downloads: [PackageDownload] { get }

    func installedPackages() throws -> Set<String>

    /// Starts a run that downloads on Wi-Fi only.
    ///
    /// - Parameter updating: Whether to update the other installed packages too.
    func startRun(installing: Set<String>, removing: Set<String>, updating: Bool) throws

    /// Lets the run's downloads use mobile data.
    func allowMobileData()

    /// Gives up the run and its downloads. It ends with the failure `stopped`.
    func stopRun()

    /// Finds what updating the installed packages would download, without starting it.
    func checkForUpdates() async throws -> [PackageDownload]
}

struct PackageDownload: Equatable {
    let package: String
    /// In bytes. An update downloads only what has changed, where the server has a patch for it.
    let size: UInt64
    let remaining: UInt64
}

enum PackageEvent {
    /// The run knows what it will do. `packages` are those it will install or update.
    case planned(packages: Set<String>)
    /// The run's downloads began to wait for Wi-Fi, or go on.
    case waitingChanged
    case downloaded(bytes: UInt64, package: String)
    /// The run ended.
    ///
    /// - `unavailable`: Packages it was to install that have no release for this channel yet.
    /// - `failure`: Why it failed, if it did.
    case ended(unavailable: Set<String>, failure: PackageFailure?)
}

struct PackageFailure: Error, Equatable {
    /// Pahkat's code for it, such as `network`.
    let code: String
    let message: String

    init(code: String, message: String) {
        self.code = code
        self.message = message
    }

    init(_ error: Error) {
        if let failure = error as? PackageFailure {
            self = failure
            return
        }
        let error = error as NSError
        code = error.userInfo[PahkatErrorCode] as? String ?? "unknown"
        message = error.localizedDescription
    }
}

/// The Pahkat client in the app group's container, which installs the packages where the keyboards find them.
final class PahkatPackageClient: NSObject, PackageClient {
    private static let server = "https://pahkat-3.giellalt.org/"

    var onEvent: ((PackageEvent) -> Void)?
    private let client: PahkatClient

    /// Opens the client, which goes on with a run that an earlier launch started. Must be done before the app hands on
    /// the background session's events.
    init(channel: ProofingChannel) throws {
        var directory = KeyboardSettings.pahkatClientURL
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        // The packages are large, and can be downloaded again.
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try directory.setResourceValues(values)

        // The keys the client trusts to begin with. It learns of later ones from the server.
        let keys = try Data(contentsOf: Bundle.main.url(forResource: "pahkat-keys", withExtension: "styx")!)
        client = try PahkatClient(
            directory: directory.path,
            shippedKeys: keys,
            clientName: "pahkat-keyboard",
            clientVersion: Self.version(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")
        )
        super.init()
        client.delegate = self

        let config = try? client.config()
        if config?.server != Self.server || config?.channel != channel.pahkatChannel {
            try client.setServer(Self.server, channel: channel.pahkatChannel)
        }
    }

    /// The app's version with the three numbers Pahkat needs it to have, as an app's may be just `1.0`.
    static func version(_ version: String) -> String {
        let numbers = version.split(separator: ".").prefix(3).map { Int($0) ?? 0 }
        return (numbers + [0, 0, 0]).prefix(3).map(String.init).joined(separator: ".")
    }

    var isRunning: Bool {
        switch client.runState {
        case .planning, .downloading, .applying:
            return true
        default:
            return false
        }
    }

    var isWaitingForWiFi: Bool {
        client.isWaitingForUnmeteredNetwork
    }

    var downloads: [PackageDownload] {
        client.runDownloads.map(PackageDownload.init)
    }

    func installedPackages() throws -> Set<String> {
        Set(try client.installedPackages().map(\.identifier))
    }

    func startRun(installing: Set<String>, removing: Set<String>, updating: Bool) throws {
        try client.startRun(installing: installing.sorted(), removing: removing.sorted(),
                            updating: updating, network: .unmetered)
    }

    func allowMobileData() {
        client.allowAnyNetwork()
    }

    func stopRun() {
        client.stopRun()
    }

    func checkForUpdates() async throws -> [PackageDownload] {
        try await client.check(installing: [], removing: [], updating: true).downloads.map(PackageDownload.init)
    }
}

extension PahkatPackageClient: PahkatClientDelegate {
    func pahkatClient(_ client: PahkatClient, didPlan actions: [PahkatAction], messages: [PahkatMessage]) {
        onEvent?(.planned(packages: Set(actions.filter { $0.step != .remove }.map(\.package))))
    }

    func pahkatClient(_ client: PahkatClient, didChangeWaitingForUnmeteredNetwork waiting: Bool) {
        onEvent?(.waitingChanged)
    }

    func pahkatClient(_ client: PahkatClient, didDownloadBytes downloaded: UInt64, ofTotal total: UInt64,
                      forPackage package: String) {
        onEvent?(.downloaded(bytes: downloaded, package: package))
    }

    func pahkatClient(_ client: PahkatClient, didEndRun result: PahkatRunResult) {
        onEvent?(.ended(unavailable: Set(result.unavailable), failure: result.failure.map(PackageFailure.init)))
    }
}

private extension PackageDownload {
    init(_ download: PahkatDownload) {
        self.init(package: download.package, size: download.size, remaining: download.remaining)
    }
}

/// Which releases the app installs. kbdgen writes it to the app's Info.plist.
enum ProofingChannel: String {
    case stable
    case testing
    case dev

    static var current: ProofingChannel {
        (Bundle.main.infoDictionary?["DivvunProofingChannel"] as? String).flatMap(ProofingChannel.init) ?? .stable
    }

    /// Development releases come often, and each is a full download, so only the user starts those.
    var updatesAutomatically: Bool {
        self != .dev
    }

    fileprivate var pahkatChannel: PahkatChannel {
        switch self {
        case .stable: return .stable
        case .testing: return .testing
        case .dev: return .dev
        }
    }
}
