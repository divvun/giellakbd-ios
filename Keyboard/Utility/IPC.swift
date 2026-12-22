import Foundation

protocol IPCDelegate: AnyObject {
    func didBeginDownloading(id: String)
    /// The package has been installed, or won't be for now.
    func didEndDownloading(id: String)
}

/// Tells the keyboards which packages the app is downloading: while it downloads and installs one, a file named for
/// the package's id, such as `main/proofing-sme`, is in a directory they share.
final class IPC {
    weak var delegate: IPCDelegate? {
        didSet {
            setupFolderWatcher()
        }
    }

    private(set) var folderWatcher: FolderWatcher?
    private let ipcDirectory = KeyboardSettings.groupContainerURL
        .appendingPathComponent("ipc", isDirectory: true)

    init() {
        // Without full access, a keyboard can't write to the app group's container, and must wait for the app to.
        try? FileManager.default.createDirectory(at: ipcDirectory, withIntermediateDirectories: true, attributes: nil)
    }

    /// Says that the packages being downloaded are `ids`, and no others. This one is for HostingApp, which must not
    /// leave one out until it has been installed.
    public func setDownloading(_ ids: Set<String>) {
        let marked = Set(downloadingIds)
        for id in ids.subtracting(marked) {
            FileManager.default.createFile(atPath: file(for: id).path, contents: nil, attributes: nil)
        }
        for id in marked.subtracting(ids) {
            try? FileManager.default.removeItem(at: file(for: id))
        }
    }

    private var downloadingIds: [String] {
        let files = try? FileManager.default.contentsOfDirectory(at: ipcDirectory, includingPropertiesForKeys: nil)
        return files?.compactMap(downloadId(from:)) ?? []
    }

    private func setupFolderWatcher() {
        folderWatcher = FolderWatcher(directory: ipcDirectory)
        folderWatcher?.delegate = self
        folderWatcher?.start()
    }

    public func isDownloading(id: String) -> Bool {
        let fileURL = file(for: id)
        return fileExists(atUrl: fileURL)
    }

    private static let filePrefix = "download-"

    /// An id's slash can't be in a file's name, so it is percent-encoded.
    private func file(for downloadId: String) -> URL {
        let name = downloadId.addingPercentEncoding(withAllowedCharacters: .alphanumerics.union(["-", ".", "_"]))!
        return ipcDirectory.appendingPathComponent(Self.filePrefix + name)
    }

    private func downloadId(from file: URL) -> String? {
        let name = file.lastPathComponent
        guard name.hasPrefix(Self.filePrefix) else {
            return nil
        }
        return name.dropFirst(Self.filePrefix.count).removingPercentEncoding
    }

    private func fileExists(atUrl: URL) -> Bool {
        return FileManager.default.fileExists(atPath: atUrl.path)
    }
}

extension IPC: FolderWatcherDelegate {
    func fileWasAdded(at url: URL) {
        if let id = downloadId(from: url) {
            delegate?.didBeginDownloading(id: id)
        }
    }

    func fileWasRemoved(at url: URL) {
        if let id = downloadId(from: url) {
            delegate?.didEndDownloading(id: id)
        }
    }
}
