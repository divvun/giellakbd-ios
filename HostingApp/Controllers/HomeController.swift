import UIKit

final class HomeController: ViewController<HomeView>, HideNavBar {
    @objc private func openLanguages() {
        navigationController?.pushViewController(LanguagesController(), animated: true)
    }

    @objc private func openInstructions() {
        navigationController?.pushViewController(InstructionsController(), animated: true)
    }

    @objc private func openKeyboardSettings() {
        UIApplication.shared.open(URL(string: UIApplication.openSettingsURLString)!)
    }

    @objc private func openAbout() {
        navigationController?.pushViewController(AboutController(), animated: true)
    }

    @objc private func openTesting() {
        navigationController?.pushViewController(TestingController(), animated: true)
    }

    @objc private func openSettings() {
        let destination: UIViewController
        let locales = KeyboardLocale.enabledLocales

        if locales.count == 1, let locale = locales.first {
            destination = UserDictionaryViewController(keyboardLocale: locale)
        } else {
            destination = KeyboardLocalesViewController()
        }

        navigationController?.pushViewController(destination, animated: true)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        contentView.awakeFromNib()
        refreshUI()
    }

    @objc private func refreshUI() {
        contentView.configStack?.isHidden = AppDelegate.instance.isKeyboardEnabled
        showProofingStatus()
    }

    private func showProofingStatus() {
        contentView.proofingStatus.show(AppDelegate.instance.proofing)
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        title = Strings.localizedName

        contentView.addProofingStatus()
        AppDelegate.instance.proofing.onChange = { [weak self] in self?.showProofingStatus() }

        NotificationCenter.default.addObserver(self,
                                               selector: #selector(refreshUI),
                                               name: UIApplication.didBecomeActiveNotification,
                                               object: nil)

        contentView.langButton.addTarget(self, action: #selector(openLanguages), for: [.touchUpInside])
        contentView.langButton2.addTarget(self, action: #selector(openLanguages), for: [.touchUpInside])
        contentView.helpButton.addTarget(self, action: #selector(openInstructions), for: [.touchUpInside])
        contentView.keyboardSettingsButton.addTarget(self, action: #selector(openKeyboardSettings), for: [.touchUpInside])
        contentView.aboutButton.addTarget(self, action: #selector(openAbout), for: [.touchUpInside])
        contentView.testingButton.addTarget(self, action: #selector(openTesting), for: [.touchUpInside])
        contentView.personalDictionary.addTarget(self, action: #selector(openSettings), for: [.touchUpInside])

        // The testing screen, with text fields to try the keyboard in, is only for development builds. This target's
        // Debug configuration doesn't define `DEBUG`, so check for an unoptimised build instead.
        if _isDebugAssertConfiguration() {
            contentView.testingButton.isHidden = false
        }

        // Currently settings only has user dictionary, hide if not enabled
        if !FeatureFlag.userDictionary {
            contentView.personalDictionary.isHidden = true
        }

        // Settings button must not show with no keyboards enabled
        if KeyboardLocale.enabledLocales.isEmpty {
            contentView.personalDictionary.isHidden = true
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
