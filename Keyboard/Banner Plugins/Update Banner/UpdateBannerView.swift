import Foundation

final class UpdateBannerView: UIView, BannerView {
    private let stackView = UIStackView()
    private let label = UILabel()
    private let activityIndicator = UIActivityIndicatorView()

    var text: String? {
        get { label.text }
        set { label.text = newValue }
    }

    init(theme: Theme) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        setupView()
    }

    private func setupView() {
        setupStackView()
        setupLabel()
        setupActivityIndicator()
        // The app shows how far the download is, and goes on with one that stopped.
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(openHostingApp)))
    }

    @objc private func openHostingApp() {
        URLOpener().openHostingApp(responder: self)
    }

    private func setupStackView() {
        addSubview(stackView)
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .horizontal
        stackView.spacing = 8
        stackView.centerXAnchor.constraint(equalTo: centerXAnchor).enable()
        stackView.centerYAnchor.constraint(equalTo: centerYAnchor).enable()
    }

    private func setupLabel() {
        stackView.addArrangedSubview(label)
        label.text = NSLocalizedString("Updating dictionaries", comment: "Shown in the keyboard banner during a download")
    }

    private func setupActivityIndicator() {
        stackView.addArrangedSubview(activityIndicator)
        activityIndicator.startAnimating()
    }

    func updateTheme(_ theme: Theme) {

    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
