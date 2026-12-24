import DivvunRuntime
import Foundation
import Sentry
import UIKit

/// One of the app's keyboards.
struct AppKeyboard: Equatable {
    /// What the user knows it as, such as `Northern Sami`.
    let name: String
    /// Where its speller comes from, or `nil` if its language has none.
    let proofing: ProofingBundle?
    /// Whether the user has added it in Settings.
    let isEnabled: Bool

    /// All of them, or none when iOS doesn't say which are enabled: it always has some keyboard to list, so when it lists
    /// none it isn't telling.
    static var all: [AppKeyboard] {
        guard !UITextInputMode.activeInputModes.isEmpty else {
            return []
        }
        let enabled = Set(Bundle.enabledKeyboardBundles.map(\.bundleURL))
        return Bundle.allKeyboardBundles.map { bundle in
            AppKeyboard(name: KeyboardLocale.localeFromBundle(bundle)?.languageName ?? "",
                        proofing: bundle.proofingBundle,
                        isEnabled: enabled.contains(bundle.bundleURL))
        }
    }
}

/// Installs and updates the spellers of the keyboards the user has enabled, deletes those of the keyboards the user has
/// removed, and says how that is going.
///
/// All of it runs on the main thread, but for loading spellers to try them out.
final class ProofingInstaller {
    enum Activity: Equatable {
        /// There is nothing to tell the user.
        case idle
        case planning
        /// The download waits for Wi-Fi, unless the user lets it use mobile data.
        case waitingForWiFi(languages: [String], bytes: UInt64)
        case downloading(languages: [String], bytes: UInt64, of: UInt64)
        case installing
        /// Updates that only the user starts.
        case updatesAvailable(bytes: UInt64)
        case failed(message: String)
    }

    private(set) var activity: Activity = .idle {
        didSet { if activity != oldValue { onChange?() } }
    }
    /// The enabled keyboards whose language has no speller to install yet.
    private(set) var languagesWithoutSpeller: [String] = [] {
        didSet { if languagesWithoutSpeller != oldValue { onChange?() } }
    }
    var onChange: (() -> Void)?

    private let updatesAutomatically: Bool
    private let openClient: () throws -> PackageClient
    private let keyboards: () -> [AppKeyboard]
    private let ipc: IPC
    private let oldSpellersURL: URL
    private var client: PackageClient?

    /// The packages the run was started to install.
    private var asked: Set<String> = []
    /// Those there was no release of when last asked for.
    private var unavailable: Set<String> = []
    /// What the run downloads: each package's size, how much of it has arrived, and the languages they are for.
    private var sizes: [String: UInt64] = [:]
    private var arrived: [String: UInt64] = [:]
    private var languages: [String] = []
    /// The packages the run installs or updates.
    private var changing: Set<String> = []
    private var lastCheck: Date?
    private var restarts = 0
    /// Told once what the app was woken in the background for has started, or there is nothing to do.
    private var onStarted: (() -> Void)?

    /// How long to go without looking for updates each time the app is opened.
    private static let checkInterval: TimeInterval = 60 * 60

    init(channel: ProofingChannel = .current,
         keyboards: @escaping () -> [AppKeyboard] = { AppKeyboard.all },
         ipc: IPC = IPC(),
         oldSpellersURL: URL = KeyboardSettings.groupContainerURL.appendingPathComponent("pahkat"),
         openClient: (() throws -> PackageClient)? = nil) {
        updatesAutomatically = channel.updatesAutomatically
        self.keyboards = keyboards
        self.ipc = ipc
        self.oldSpellersURL = oldSpellersURL
        self.openClient = openClient ?? { try PahkatPackageClient(channel: channel) }
    }

    /// Opens the Pahkat client. The app does so at every launch, before it hands on the background session's events, so
    /// that a run from an earlier launch goes on.
    func open() {
        guard client == nil else {
            return
        }
        do {
            let client = try openClient()
            client.onEvent = { [weak self] in self?.handle($0) }
            self.client = client
            if client.isRunning {
                takeUpDownloads()
                showRun()
            } else {
                ipc.setDownloading([])
            }
        } catch {
            fail(PackageFailure(error))
        }
    }

    /// Installs the spellers that are missing, deletes those no longer needed, and updates the others.
    ///
    /// - Parameters:
    ///   - always: Whether to look for updates however short a time ago that was last done.
    ///   - onStarted: Called once the downloads have been handed to the system, or there are none.
    func update(always: Bool = false, onStarted: (() -> Void)? = nil) {
        started()
        self.onStarted = onStarted
        open()
        guard let client else {
            started()
            return
        }
        let keyboards = self.keyboards()
        let needed = packages(of: keyboards.filter(\.isEnabled))
        guard !client.isRunning else {
            if !keyboards.isEmpty, !changing.isEmpty, changing.isDisjoint(with: needed) {
                // The user has removed the keyboards it was for since it began.
                client.stopRun()
            } else {
                showRun()
            }
            started()
            return
        }

        let installed: Set<String>
        do {
            installed = try client.installedPackages()
        } catch {
            fail(PackageFailure(error))
            return
        }
        // The box too, as it is what the keyboard needs. Pahkat installs a package again whose files are gone.
        let gone = packages(of: keyboards.filter { $0.proofing?.isInstalled == false })
        let missing = needed.subtracting(installed.subtracting(gone))
        let unneeded = installed.intersection(packages(of: keyboards)).subtracting(needed)

        if missing.isSubset(of: unavailable) {
            removeOldSpellers()
        }

        let isTimeToCheck = always || lastCheck.map { -$0.timeIntervalSinceNow > Self.checkInterval } ?? true
        guard isTimeToCheck || !missing.isSubset(of: unavailable) || !unneeded.isEmpty else {
            started()
            return
        }

        if missing.isEmpty && unneeded.isEmpty {
            if installed.isEmpty {
                activity = .idle
                started()
                return
            }
            if !updatesAutomatically {
                offerUpdates(from: client)
                started()
                return
            }
        }
        start(installing: missing, removing: unneeded, updating: updatesAutomatically)
    }

    /// Updates every installed speller, for the user, who was told how much there is to download.
    func updateNow() {
        guard let client, !client.isRunning else {
            return
        }
        start(installing: [], removing: [], updating: true)
    }

    /// Lets the download go on with mobile data, for the user, who was told how much there is to download.
    func allowMobileData() {
        client?.allowMobileData()
        showRun()
    }

    private func start(installing: Set<String>, removing: Set<String>, updating: Bool) {
        asked = installing
        sizes = [:]
        arrived = [:]
        changing = []
        do {
            try client?.startRun(installing: installing, removing: removing, updating: updating)
            // Looking for updates isn't worth telling the user about.
            if !installing.isEmpty {
                activity = .planning
            }
        } catch {
            fail(PackageFailure(error))
        }
    }

    private func offerUpdates(from client: PackageClient) {
        Task { @MainActor in
            do {
                let downloads = try await client.checkForUpdates()
                lastCheck = Date()
                if !client.isRunning {
                    activity = downloads.isEmpty ? .idle : .updatesAvailable(bytes: downloads.map(\.remaining).reduce(0, +))
                }
            } catch {
                print("Couldn't look for updates: \(error)")
            }
        }
    }

    // MARK: - The run

    private func handle(_ event: PackageEvent) {
        switch event {
        case let .planned(packages):
            changing = packages
            takeUpDownloads()
            showRun()
            started()
        case .waitingChanged:
            showRun()
        case let .downloaded(bytes, package):
            arrived[package] = bytes
            showRun()
        case let .ended(unavailable, failure):
            ended(unavailable: unavailable, failure: failure)
        }
    }

    private func takeUpDownloads() {
        for download in client?.downloads ?? [] {
            sizes[download.package] = download.size
            arrived[download.package] = download.size - min(download.size, download.remaining)
        }
        changing.formUnion(sizes.keys)
        languages = names(of: Set(sizes.keys))
    }

    private func showRun() {
        guard let client, client.isRunning, !changing.isEmpty else {
            return
        }
        let total = sizes.values.reduce(0, +)
        let done = sizes.map { min(arrived[$0.key] ?? 0, $0.value) }.reduce(0, +)
        if client.isWaitingForWiFi {
            activity = .waitingForWiFi(languages: languages, bytes: total - done)
        } else if done < total {
            activity = .downloading(languages: languages, bytes: done, of: total)
        } else {
            activity = .installing
        }
        // While it waits, a keyboard without a speller offers to open the app, where the user can use mobile data.
        ipc.setDownloading(client.isWaitingForWiFi ? [] : changing)
    }

    private func ended(unavailable: Set<String>, failure: PackageFailure?) {
        if failure == nil {
            self.unavailable = self.unavailable.subtracting(asked).union(unavailable)
            languagesWithoutSpeller = names(of: self.unavailable)
            ipc.setUnavailable(self.unavailable)
        }
        // Only now, with the packages in place, so that the keyboards find them.
        ipc.setDownloading([])
        started()

        if let failure {
            // iOS suspended or ended the app before the run could plan, or the keyboards it was for were removed.
            if ["interrupted", "suspended", "stopped"].contains(failure.code), restarts < 3 {
                restarts += 1
                changing = []
                activity = .idle
                update()
                return
            }
            fail(failure)
            return
        }
        restarts = 0
        lastCheck = Date()
        activity = .idle
        removeOldSpellers()

        // The user may have enabled another keyboard since the run began.
        let installed = (try? client?.installedPackages()) ?? []
        let needed = packages(of: keyboards().filter(\.isEnabled))
        if !needed.subtracting(installed).subtracting(asked).isEmpty {
            update()
        } else if !updatesAutomatically, !installed.isEmpty, let client {
            offerUpdates(from: client)
        }
    }

    private func fail(_ failure: PackageFailure) {
        started()
        print("Installing spellers failed: \(failure.code): \(failure.message)")
        if !["network", "download"].contains(failure.code) {
            SentrySDK.capture(error: failure)
        }
        // When all that failed was looking for updates, the spellers installed go on working, and the next look is soon
        // enough.
        let isMissingSpeller = keyboards().contains { $0.isEnabled && $0.proofing?.isInstalled == false }
        activity = isMissingSpeller || !changing.isEmpty ? .failed(message: failure.message) : .idle
    }

    private func started() {
        onStarted?()
        onStarted = nil
    }

    private func packages(of keyboards: [AppKeyboard]) -> Set<String> {
        Set(keyboards.compactMap { $0.proofing?.package })
    }

    private func names(of packages: Set<String>) -> [String] {
        keyboards().filter { $0.isEnabled && $0.proofing.map { packages.contains($0.package) } ?? false }
            .map(\.name).sorted()
    }

    // MARK: - Spellers from before proofing bundles

    /// Deletes what the app's former Pahkat client installed, once the spellers that replace it work.
    private func removeOldSpellers() {
        let keyboards = self.keyboards().filter(\.isEnabled)
        let bundles = keyboards.compactMap(\.proofing)
        let replacements = bundles.filter { !unavailable.contains($0.package) }
        guard !keyboards.isEmpty, bundles.isEmpty || !replacements.isEmpty,
              FileManager.default.fileExists(atPath: oldSpellersURL.path) else {
            return
        }
        DispatchQueue.global(qos: .utility).async { [oldSpellersURL] in
            do {
                for bundle in replacements {
                    _ = try Speller(bundle)
                }
                try FileManager.default.removeItem(at: oldSpellersURL)
            } catch {
                print("Kept the old spellers: \(error)")
            }
        }
    }
}
