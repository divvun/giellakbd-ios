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

    // MARK: - Trait Collection Helpers

    /// Whether the keyboard uses the iPad layout: an iPad app's keyboard, docked. iPhone apps on iPad and the floating
    /// keyboard use the iPhone layout, as the system keyboard does.
    func shouldUseIPadLayout(traitCollection: UITraitCollection) -> Bool {
        isPad && traitCollection.userInterfaceIdiom == .pad && !isFloatingKeyboard(traitCollection: traitCollection)
    }

    /// Whether this is the small keyboard an iPad app's keyboard becomes when the user makes the system keyboard float.
    func isFloatingKeyboard(traitCollection: UITraitCollection) -> Bool {
        isPad && traitCollection.userInterfaceIdiom == .pad && traitCollection.horizontalSizeClass == .compact
    }

    /// Check if this is an iPhone app running on iPad in compatibility mode
    func isIPhoneAppRunningOnIPad(traitCollection: UITraitCollection) -> Bool {
        isPad && traitCollection.userInterfaceIdiom == .phone
    }

    /// Whether an iPad shows the iPhone layout: for iPhone apps, and when the keyboard floats.
    func usesIPhoneLayoutOnIPad(traitCollection: UITraitCollection) -> Bool {
        isPad && !shouldUseIPadLayout(traitCollection: traitCollection)
    }

    /// The context the keyboard's sizes come from. The floating keyboard is the same in either orientation, so on a
    /// landscape screen its sizes are still those of portrait.
    func forKeyboard(traitCollection: UITraitCollection) -> DeviceContext {
        guard isLandscape, isFloatingKeyboard(traitCollection: traitCollection) else {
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
