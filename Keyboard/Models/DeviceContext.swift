import DeviceKit
import UIKit

/// Centralized source of truth for device type, size, and orientation detection
/// Wraps DeviceKit's Device to provide additional computed properties
struct DeviceContext {
    let device: Device
    let isLandscape: Bool
    /// Size of the screen the keyboard is on, in the current interface orientation.
    /// `.zero` when unknown, which only happens in tests.
    let screenSize: CGSize

    init(device: Device, isLandscape: Bool, screenSize: CGSize = .zero) {
        self.device = device
        self.isLandscape = isLandscape
        self.screenSize = screenSize
    }

    // MARK: - Device Property Accessors

    var isPad: Bool { device.isPad }
    var isPhone: Bool { device.isPhone }

    var screenInches: CGFloat {
        // Default to maxSupportedInches for legacy reasons
        // TODO: this could be improved to guess screen size based on device bounds
        let maxSupportedInches = 13.0
        return device.diagonal > 0
            ? device.diagonal
            : maxSupportedInches
    }

    /// Whether the system shows its own bar below the keyboard, holding the globe and dictation keys.
    ///
    /// iPhones without a Home button have this bar, and the keyboard extension's view ends above it. On iPhones with a
    /// Home button, and for iPhone apps on iPad, the view reaches the bottom of the screen. DeviceKit lists the iPhones
    /// without a Home button as those with rounded display corners. iPhone Duo is the exception: on both its displays
    /// the globe and dictation keys are in the keyboard's bottom row. Unrecognised devices report `false`.
    var hasSystemBarBelowKeyboard: Bool {
        isPhone && device.hasRoundedDisplayCorners && device.realDevice != .iPhoneDuo
    }

    /// Whether this iPhone has a Home button and a screen under 5 inches, such as iPhone SE (2nd and 3rd generation)
    /// and iPhone 8. Their system keyboard has no bar below it. Says nothing about the iOS version: callers that need
    /// iOS 26 check it themselves.
    ///
    /// Larger Home-button phones are kept apart because the system keyboard's sizes come from the 4.7-inch screen.
    /// The 5.5-inch Plus models are wider and lay out their keyboard differently, so those sizes wouldn't match them.
    /// The size check also leaves out iPhones the device list doesn't know: they report no rounded corners, which
    /// would otherwise look like a Home button, but their diagonal falls back to 13 inches.
    var isSmallHomeButtonPhone: Bool {
        isPhone && !device.hasRoundedDisplayCorners && screenInches < 5
    }

    // MARK: - iPad Size Categories

    var isMiniIPad: Bool {
        isPad && screenInches < 9
    }

    var isMediumIPad: Bool {
        isPad && !isMiniIPad && !isLargeIPad
    }

    var isLargeIPad: Bool {
        isPad && screenInches >= 12
    }

    // MARK: - Orientation-Specific iPad Categories

    var isLargeLandscape: Bool {
        isLargeIPad && isLandscape
    }

    var isSmallOrMediumLandscape: Bool {
        (isMiniIPad || isMediumIPad) && isLandscape
    }

    // MARK: - Keyboard Form

    /// Which of the system's keyboards this keyboard imitates, given the trait collection it is shown with. The only
    /// place that reads the trait collection's idiom and size class: everything that depends on them asks this.
    func keyboardForm(traitCollection: UITraitCollection) -> KeyboardForm {
        guard isPad else {
            return .iPhone
        }
        guard traitCollection.userInterfaceIdiom == .pad else {
            return .iPhoneAppOnIPad
        }
        // Only the floating keyboard has a compact width: in narrow windows an iPad app's keyboard is still docked.
        if traitCollection.horizontalSizeClass == .compact {
            return .floatingIPad
        }
        if isLargeIPad {
            return .iPad(.large)
        }
        return .iPad(isMiniIPad ? .mini : .medium)
    }

    /// Whether the keyboard uses the iPad layout: an iPad app's keyboard, docked.
    func shouldUseIPadLayout(traitCollection: UITraitCollection) -> Bool {
        keyboardForm(traitCollection: traitCollection).usesIPadLayout
    }

    /// The context the keyboard's sizes come from. The floating keyboard is the same in either orientation, so on a
    /// landscape screen its sizes are still those of portrait.
    func forKeyboard(traitCollection: UITraitCollection) -> DeviceContext {
        guard isLandscape, keyboardForm(traitCollection: traitCollection) == .floatingIPad else {
            return self
        }
        return DeviceContext(device: device, isLandscape: false, screenSize: screenSize)
    }

    // MARK: - Factory

    /// The context for the screen `view` is currently shown on.
    ///
    /// Reads the view's window scene rather than `UIScreen.main`: on devices with more than one built-in
    /// display, such as iPhone Duo, `UIScreen.main` stays on one display while the keyboard can be on another.
    /// The scene's screen bounds follow the current interface orientation.
    /// Falls back to `UIScreen.main` until the view is in a window.
    private static let currentDevice = Device.current

    static func current(in view: UIView?) -> DeviceContext {
        let screenSize = view?.window?.windowScene?.screen.bounds.size ?? UIScreen.main.bounds.size
        return DeviceContext(
            device: currentDevice,
            isLandscape: screenSize.width > screenSize.height,
            screenSize: screenSize
        )
    }

    /// Context without a view. Prefer `current(in:)` whenever orientation or screen size matter.
    static var current: DeviceContext {
        current(in: nil)
    }
}

/// The system keyboard a keyboard imitates: its layout, and the sizes measured from it.
enum KeyboardForm: Equatable {
    /// An iPhone's keyboard.
    case iPhone
    /// The keyboard of an iPhone app running on iPad: the iPhone layout, at the iPad's sizes.
    case iPhoneAppOnIPad
    /// The small keyboard an iPad app's keyboard becomes when the user makes it float: the iPhone layout, the same
    /// size on every iPad.
    case floatingIPad
    /// An iPad app's docked keyboard: the iPad layout.
    case iPad(IPadSize)

    enum IPadSize: Equatable {
        /// Under 9 inches.
        case mini
        case medium
        /// 12 inches and over, whose layouts start with a number row.
        case large
    }

    var usesIPadLayout: Bool {
        if case .iPad = self {
            return true
        }
        return false
    }
}
