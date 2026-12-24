import Foundation
import DivvunRuntime

protocol BannerManagerDelegate: AnyObject {
    var hasFullAccess: Bool { get }
    func bannerDidProvideInput(banner: Banner, inputText: String)
}

final class BannerManager {
    weak var delegate: BannerManagerDelegate?
    private let view: UIView
    private let spellBanner: SpellBanner
    private let updateInProgressBanner: UpdateBanner
    private let spellerAvailableBanner: SpellerAvailableBanner
    private var currentBanner: Banner?
    private let ipc = IPC()
    /// Where this keyboard's speller comes from, or `nil` if its language has none.
    private let proofingBundle = Bundle.main.proofingBundle

    init(view: UIView, theme: Theme, delegate: BannerManagerDelegate?) {
        self.view = view
        self.delegate = delegate

        spellBanner = SpellBanner(theme: theme)
        updateInProgressBanner = UpdateBanner(theme: theme)
        spellerAvailableBanner = SpellerAvailableBanner(theme: theme)

        ipc.delegate = self
        spellBanner.delegate = self

        updateBanner()
    }

    private func updateBanner() {
        guard let proofingBundle, !spellBanner.isInstalled else {
            // While an update to an installed speller downloads, the one installed goes on giving suggestions.
            presentBanner(spellBanner)
            return
        }

        if ipc.isDownloading(id: proofingBundle.package) {
            presentBanner(updateInProgressBanner)
        } else if ipc.isUnavailable(id: proofingBundle.package) {
            presentBanner(spellBanner)
        } else {
            presentBanner(spellerAvailableBanner)
        }
    }

    private func presentBanner(_ banner: Banner) {
        if banner === currentBanner {
            return
        }
        currentBanner?.view.removeFromSuperview()
        view.addSubview(banner.view)
        banner.view.fill(superview: self.view)
        currentBanner = banner
    }

    /// iOS suspends a keyboard that isn't shown, so it may have missed an install.
    func keyboardWillAppear() {
        spellBanner.loadSpeller()
        updateBanner()
    }

    public func propagateTextInputUpdateToBanners(newContext: CursorContext) {
        spellBanner.updateSuggestions(newContext)
    }

    public func updateTheme(_ theme: Theme) {
        spellBanner.updateTheme(theme)
    }
}

extension BannerManager: IPCDelegate {
    func didBeginDownloading(id: String) {
        updateBanner()
    }

    func didEndDownloading(id: String) {
        guard id == proofingBundle?.package else {
            return
        }
        spellBanner.loadSpeller()
        updateBanner()
    }
}

extension BannerManager: SpellBannerDelegate {
    var hasFullAccess: Bool {
        return delegate?.hasFullAccess ?? false
    }

    func didSelectSuggestion(banner: SpellBanner, suggestion: String) {
        delegate?.bannerDidProvideInput(banner: banner, inputText: suggestion)
    }
}
