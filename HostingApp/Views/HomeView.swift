import UIKit

private let blue = UIColor(r: 92, g: 133, b: 224)

final class HomePrimaryButton: MenuButton {
    override func configureButtonStyles() {
        super.configureButtonStyles()

        setBackgroundColor(blue, for: .normal)
        setTitleColor(.white, for: .normal)
    }
}

final class HomeView: UIView, Nibbable {
    @IBOutlet var bgImage: UIImageView!
    @IBOutlet var titleLabel: UILabel!
    @IBOutlet var langButton: UIButton!
    @IBOutlet var langButton2: UIButton!
    @IBOutlet var helpButton: MenuButton!
    @IBOutlet var layoutsButton: MenuButton!
    @IBOutlet var keyboardSettingsButton: MenuButton!
    @IBOutlet var aboutButton: MenuButton!
    @IBOutlet var testingButton: MenuButton!
    @IBOutlet var personalDictionary: MenuButton!

    @IBOutlet var mainStack: UIStackView!
    @IBOutlet var configStack: UIStackView?

    let proofingStatus = ProofingStatusView()

    /// Puts the status of the spellers at the bottom, below the main stack, which gives way to it when it's tall.
    func addProofingStatus() {
        addSubview(proofingStatus)
        let guide = safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            proofingStatus.centerXAnchor.constraint(equalTo: guide.centerXAnchor),
            proofingStatus.widthAnchor.constraint(lessThanOrEqualToConstant: 420),
            proofingStatus.leadingAnchor.constraint(greaterThanOrEqualTo: guide.leadingAnchor, constant: 24),
            proofingStatus.bottomAnchor.constraint(equalTo: guide.bottomAnchor, constant: -24),
            proofingStatus.topAnchor.constraint(greaterThanOrEqualTo: mainStack.bottomAnchor, constant: 16)
        ])
        proofingStatus.widthAnchor.constraint(equalTo: guide.widthAnchor, constant: -48).enable(priority: .defaultHigh)
    }

    override func awakeFromNib() {
        titleLabel.text = Strings.localizedName
        langButton2.setTitle(Strings.language, for: [])
        helpButton.setTitle(Strings.setUp(keyboard: Strings.localizedName), for: [])
        layoutsButton.setTitle(Strings.layouts, for: [])
        aboutButton.setTitle(Strings.about, for: [])
        keyboardSettingsButton.setTitle(NSLocalizedString("Keyboard Settings", comment: "Keyboard settings button title"), for: [])
        personalDictionary.setTitle(NSLocalizedString("My Words", comment: ""), for: [])
    }
}
