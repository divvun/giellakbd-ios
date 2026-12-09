import DeviceKit
import UIKit

/// Centralized source of truth for the device, its screen and orientation, and which system keyboard the keyboard
/// imitates there. Wraps DeviceKit's Device to provide additional computed properties.
struct DeviceContext {
    let device: Device
    /// Whether the screen is in landscape. Sizes ask `usesLandscapeSizes` instead.
    let isLandscape: Bool
    /// Size of the screen the keyboard is on, in the current interface orientation.
    /// `.zero` when unknown, which only happens in tests.
    let screenSize: CGSize
    /// Which of the system's keyboards this keyboard imitates. Everything that depends on the layout or on the sizes
    /// measured from the system keyboard asks this.
    let form: KeyboardForm
    /// Pixels per point of the screen, or 0 when unknown.
    let displayScale: CGFloat

    /// - Parameters:
    ///   - isLandscape: Whether the screen is in landscape.
    ///   - form: Which of the system's keyboards this keyboard imitates. `init(device:isLandscape:screenSize:
    ///     traitCollection:design:)` works it out from the keyboard's traits.
    init(device: Device, isLandscape: Bool, screenSize: CGSize = .zero, form: KeyboardForm, displayScale: CGFloat = 0) {
        self.device = device
        self.isLandscape = isLandscape
        self.screenSize = screenSize
        self.form = form
        self.displayScale = displayScale
    }

    /// The context for a keyboard shown on `device` with `traitCollection`, on a system with `design`. The only place
    /// a context is made from traits.
    init(device: Device, isLandscape: Bool, screenSize: CGSize = .zero, traitCollection: UITraitCollection,
         design: KeyboardDesign) {
        self.init(device: device, isLandscape: isLandscape, screenSize: screenSize,
                  form: KeyboardForm(device: device, traitCollection: traitCollection, design: design),
                  displayScale: traitCollection.displayScale)
    }

    /// Whether the keyboard takes the system keyboard's landscape sizes. The floating keyboard is the same in either
    /// orientation, so it never does, even on a landscape screen.
    var usesLandscapeSizes: Bool { isLandscape && form != .floatingIPad }

    // MARK: - Device Property Accessors

    var isPad: Bool { device.isPad }
    var isPhone: Bool { device.isPhone }

    var screenInches: CGFloat { device.screenInches }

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

    /// Whether the hardware is a large iPad, whatever the keyboard's form: an iPhone app on a 13-inch iPad is still on
    /// a large iPad. False on iPhone. Only for forms that don't carry a size: the iPad layout's sizes come from
    /// `KeyboardForm.iPad(_:)`.
    var isLargeIPad: Bool { device.iPadSize == .large }

    // MARK: - Factory

    /// The context for the screen `view` is currently shown on, for a keyboard shown with `traitCollection` on the
    /// running system.
    ///
    /// Reads the view's window scene rather than `UIScreen.main`: on devices with more than one built-in
    /// display, such as iPhone Duo, `UIScreen.main` stays on one display while the keyboard can be on another.
    /// The scene's screen bounds follow the current interface orientation.
    /// Falls back to `UIScreen.main` until the view is in a window.
    static func current(in view: UIView? = nil, traitCollection: UITraitCollection) -> DeviceContext {
        let screenSize = view?.window?.windowScene?.screen.bounds.size ?? UIScreen.main.bounds.size
        return DeviceContext(device: currentDevice, isLandscape: screenSize.width > screenSize.height,
                             screenSize: screenSize, traitCollection: traitCollection, design: .current)
    }

    private static let currentDevice = Device.current
}

/// The system keyboard a keyboard imitates: its layout, and the sizes measured from it.
enum KeyboardForm: Equatable {
    /// An iPhone's keyboard.
    case iPhone
    /// Before iOS 26, the keyboard of an iPhone app running on iPad, inside the app's zoomed iPhone frame: the iPhone
    /// layout, at the iPad's sizes. From iOS 26 an iPhone app's keyboard spans the screen as an iPad app's does, and
    /// is the docked iPad keyboard.
    case iPhoneAppOnIPad
    /// The small keyboard an iPad app's keyboard becomes when the user makes it float: the iPhone layout, the same
    /// size on every iPad.
    case floatingIPad
    /// An iPad app's docked keyboard, and from iOS 26 an iPhone app's on iPad: the iPad layout.
    case iPad(IPadSize)

    /// The form of the keyboard shown on `device` with `traitCollection`, on a system with `design`. The only place
    /// that reads the trait collection's idiom and size class; contexts reach it through `DeviceContext`.
    fileprivate init(device: Device, traitCollection: UITraitCollection, design: KeyboardDesign) {
        guard let size = device.iPadSize else {
            self = .iPhone
            return
        }
        if traitCollection.userInterfaceIdiom != .pad {
            // An iPhone app's. Before the size class: its window may be compact, but its keyboard never floats.
            self = design == .iOS26 ? .iPad(size) : .iPhoneAppOnIPad
        } else if traitCollection.horizontalSizeClass == .compact {
            // Only the floating keyboard has a compact width: in narrow windows an iPad app's keyboard is still docked.
            self = .floatingIPad
        } else {
            self = .iPad(size)
        }
    }

    var usesIPadLayout: Bool {
        if case .iPad = self {
            return true
        }
        return false
    }
}

/// An iPad's size. The system keyboard's layout and sizes differ between them.
enum IPadSize: Equatable {
    /// Under 9 inches.
    case mini
    case medium
    /// 12 inches and over, whose layouts start with a number row.
    case large

    init(screenInches: CGFloat) {
        if screenInches >= 12 {
            self = .large
        } else if screenInches < 9 {
            self = .mini
        } else {
            self = .medium
        }
    }
}

extension Device {
    /// The screen's diagonal in inches, or 13 for devices DeviceKit doesn't know.
    var screenInches: CGFloat {
        // Default to maxSupportedInches for legacy reasons
        // TODO: this could be improved to guess screen size based on device bounds
        let maxSupportedInches = 13.0
        return diagonal > 0 ? diagonal : maxSupportedInches
    }

    /// The iPad's size, or `nil` on iPhone.
    var iPadSize: IPadSize? {
        isPad ? IPadSize(screenInches: screenInches) : nil
    }
}
