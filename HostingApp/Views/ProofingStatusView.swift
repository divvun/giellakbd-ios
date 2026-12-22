import UIKit

/// Says how installing the spellers is going, with a button where there is something for the user to decide. Takes no
/// room when there is nothing to say.
final class ProofingStatusView: UIStackView {
    private let label = ProofingStatusView.makeLabel(.subheadline)
    private let progressBar = UIProgressView(progressViewStyle: .default)
    private let detailLabel = ProofingStatusView.makeLabel(.footnote)
    private let button = UIButton(configuration: .borderedTinted())
    private let unavailableLabel = ProofingStatusView.makeLabel(.footnote)

    private var onButton: (() -> Void)?

    init() {
        super.init(frame: .zero)
        axis = .vertical
        alignment = .fill
        spacing = 8
        translatesAutoresizingMaskIntoConstraints = false
        [label, progressBar, detailLabel, button, unavailableLabel].forEach(addArrangedSubview)
        button.addAction(UIAction { [weak self] _ in self?.onButton?() }, for: .touchUpInside)
        detailLabel.textColor = .secondaryLabel
        unavailableLabel.textColor = .secondaryLabel
    }

    required init(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show(_ installer: ProofingInstaller) {
        switch installer.activity {
        case .idle:
            set(text: nil)
        case .planning, .installing:
            set(text: Strings.installingSpellers)
        case let .waitingForWiFi(languages, bytes):
            set(text: String(format: Self.localized("%1$@ (%2$@) will be downloaded when there is Wi-Fi."),
                             Self.list(languages), Self.size(bytes)),
                button: Self.localized("Download on Mobile Data"),
                action: installer.allowMobileData)
        case let .downloading(languages, done, total):
            set(text: Strings.downloading(package: Self.list(languages)),
                detail: String(format: Self.localized("%1$@ of %2$@"), Self.size(done), Self.size(total)),
                progress: Float(done) / Float(total))
        case let .updatesAvailable(bytes):
            set(text: String(format: Self.localized("There are updates to the spellers (%@)."), Self.size(bytes)),
                button: Self.localized("Update"),
                action: installer.updateNow)
        case let .failed(message):
            set(text: Self.localized("The spellers couldn’t be installed."), detail: message,
                button: Self.localized("Try Again"),
                action: { installer.update(always: true) })
        }

        let missing = installer.languagesWithoutSpeller
        unavailableLabel.isHidden = missing.isEmpty
        unavailableLabel.text = String(format: Self.localized("There is no speller for %@ yet."), Self.list(missing))
    }

    private func set(text: String?, detail: String? = nil, progress: Float? = nil, button title: String? = nil,
                     action: (() -> Void)? = nil) {
        label.text = text
        label.isHidden = text == nil
        detailLabel.text = detail
        detailLabel.isHidden = detail == nil
        progressBar.progress = progress ?? 0
        progressBar.isHidden = progress == nil
        button.configuration?.title = title
        button.isHidden = title == nil
        onButton = action
    }

    private static func makeLabel(_ style: UIFont.TextStyle) -> UILabel {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: style)
        label.adjustsFontForContentSizeCategory = true
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }

    /// In the language picked in the app, like the rest of its strings.
    private static func localized(_ key: String) -> String {
        Strings.bundle.localizedString(forKey: key, value: nil, table: nil)
    }

    private static func list(_ names: [String]) -> String {
        ListFormatter.localizedString(byJoining: names)
    }

    private static func size(_ bytes: UInt64) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
    }
}
