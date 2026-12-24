import Foundation

protocol IPCDelegate: AnyObject {
    func didBeginDownloading(id: String)
    /// The package has been installed, or won't be for now.
    func didEndDownloading(id: String)
}

/// Tells the keyboards which packages the app is downloading, and which there are none of to download yet. While the app
/// downloads and installs one, a file named for the package's id, such as `main/proofing-sme`, is in a directory they
/// share, and so is one for each that has not been released.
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
        set(ids, marked: .download)
    }

    /// Says that `ids` are the packages with no release to install. This one is for HostingApp.
    public func setUnavailable(_ ids: Set<String>) {
        set(ids, marked: .unavailable)
    }

    private func set(_ ids: Set<String>, marked mark: Mark) {
        let files = try? FileManager.default.contentsOfDirectory(at: ipcDirectory, includingPropertiesForKeys: nil)
        let marked = Set(files?.compactMap { id(from: $0, marked: mark) } ?? [])
        for id in ids.subtracting(marked) {
            FileManager.default.createFile(atPath: file(for: id, marked: mark).path, contents: nil, attributes: nil)
        }
        for id in marked.subtracting(ids) {
            try? FileManager.default.removeItem(at: file(for: id, marked: mark))
        }
    }

    private func setupFolderWatcher() {
        folderWatcher = FolderWatcher(directory: ipcDirectory)
        folderWatcher?.delegate = self
        folderWatcher?.start()
    }

    public func isDownloading(id: String) -> Bool {
        return fileExists(atUrl: file(for: id, marked: .download))
    }

    public func isUnavailable(id: String) -> Bool {
        return fileExists(atUrl: file(for: id, marked: .unavailable))
    }

    /// What a file says of the package it is named for, which its name begins with.
    private enum Mark: String {
        case download = "download-"
        case unavailable = "unavailable-"
    }

    /// An id's slash can't be in a file's name, so it is percent-encoded.
    private func file(for id: String, marked mark: Mark) -> URL {
        let name = id.addingPercentEncoding(withAllowedCharacters: .alphanumerics.union(["-", ".", "_"]))!
        return ipcDirectory.appendingPathComponent(mark.rawValue + name)
    }

    private func id(from file: URL, marked mark: Mark) -> String? {
        let name = file.lastPathComponent
        guard name.hasPrefix(mark.rawValue) else {
            return nil
        }
        return name.dropFirst(mark.rawValue.count).removingPercentEncoding
    }

    private func fileExists(atUrl: URL) -> Bool {
        return FileManager.default.fileExists(atPath: atUrl.path)
    }
}

extension IPC: FolderWatcherDelegate {
    func fileWasAdded(at url: URL) {
        if let id = id(from: url, marked: .download) {
            delegate?.didBeginDownloading(id: id)
        }
    }

    func fileWasRemoved(at url: URL) {
        if let id = id(from: url, marked: .download) {
            delegate?.didEndDownloading(id: id)
        }
    }
}
