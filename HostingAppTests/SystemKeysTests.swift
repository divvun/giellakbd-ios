@testable import BaseKeyboard
import Testing
import UIKit

/// The bottom row must include a globe key exactly when the system asks for one via
/// `UIInputViewController.needsInputModeSwitchKey`, whatever hardware the device has.
@MainActor
struct SystemKeysTests {
    private let phoneTraits = UITraitCollection(userInterfaceIdiom: .phone)
    private let padTraits = UITraitCollection(traitsFrom: [
        UITraitCollection(userInterfaceIdiom: .pad),
        UITraitCollection(horizontalSizeClass: .regular)
    ])

    private func bottomRow(device: DeviceContext,
                           needsInputModeSwitchKey: Bool,
                           design: KeyboardDesign = .current) -> [KeyDefinition] {
        SystemKeys.systemKeyRowsForCurrentDevice(
            spaceName: "space",
            returnName: "return",
            form: device.form,
            needsGlobeKey: SystemKeys.needsGlobeKey(systemAsks: needsInputModeSwitchKey, form: device.form,
                                                    design: design)
        )
    }

    private func types(_ row: [KeyDefinition]) -> [KeyType] {
        row.map(\.type)
    }

    @Test("iPhone Duo shows a globe key when the system asks for one")
    func iPhoneDuoShowsGlobe() {
        let row = bottomRow(device: DeviceContext(device: .iPhoneDuo, isLandscape: false, traitCollection: phoneTraits),
                            needsInputModeSwitchKey: true)
        #expect(types(row) == [.symbols, .keyboard, .spacebar(name: "space"), .returnkey(name: "return")])
    }

    /// Covers Face ID iPhones, where the system draws the globe below the keyboard, and any device with only
    /// one keyboard enabled. Both report `false`, and the device model must not change the result.
    @Test("No globe key when the system doesn't ask for one, on Face ID and home button iPhones")
    func hidesGlobeWhenNotNeeded() {
        // Separate calls rather than an array of devices: the test target doesn't link DeviceKit,
        // so it can't use DeviceKit.Device's type metadata.
        expectNoGlobe(DeviceContext(device: .iPhone17, isLandscape: false), "Face ID iPhone")
        expectNoGlobe(DeviceContext(device: .iPhoneSE3, isLandscape: false), "Home button iPhone")
    }

    private func expectNoGlobe(_ device: DeviceContext, _ name: Comment) {
        let row = bottomRow(device: device.with(phoneTraits), needsInputModeSwitchKey: false)
        #expect(!types(row).contains(.keyboard), name)
        #expect(row.first?.type == .symbols, name)
        #expect(row.first?.size.width == 2.5, name)
    }

    @Test("Home button iPhone shows a globe key")
    func homeButtoniPhoneShowsGlobe() {
        let row = bottomRow(device: DeviceContext(device: .iPhoneSE3, isLandscape: false, traitCollection: phoneTraits),
                            needsInputModeSwitchKey: true)
        #expect(types(row).prefix(2) == [.symbols, .keyboard])
    }

    @Test("Every iPad puts the globe key furthest left")
    func iPadsOrderGlobeFirst() {
        // Separate calls rather than an array of devices, as above.
        expectGlobeFirst(DeviceContext(device: .iPadPro13M5, isLandscape: false), "13-inch iPad")
        expectGlobeFirst(DeviceContext(device: .iPadPro11M4, isLandscape: false), "11-inch iPad")
        expectGlobeFirst(DeviceContext(device: .iPadMini6, isLandscape: false), "iPad mini")
    }

    private func expectGlobeFirst(_ device: DeviceContext, _ name: Comment) {
        let row = bottomRow(device: device.with(padTraits), needsInputModeSwitchKey: true)
        #expect(types(row).prefix(2) == [.keyboard, .symbols], name)
    }

    private let floatingIPad = DeviceContext(
        device: .iPadPro11M4, isLandscape: false,
        traitCollection: UITraitCollection(traitsFrom: [
            UITraitCollection(userInterfaceIdiom: .pad),
            UITraitCollection(horizontalSizeClass: .compact)
        ]))

    /// From iOS 26 iOS asks the floating keyboard for a globe key but draws its own below it, as for the system's
    /// floating keyboard, whose bottom row is 123, the space bar and return.
    @Test("From iOS 26 the floating iPad keyboard has the iPhone bottom row without a globe key")
    func floatingKeyboardHasIPhoneRowWithoutGlobe() {
        let row = bottomRow(device: floatingIPad, needsInputModeSwitchKey: true, design: .iOS26)
        #expect(types(row) == [.symbols, .spacebar(name: "space"), .returnkey(name: "return")])
        #expect(row.first?.size.width == 2.5)
    }

    /// Before iOS 26 the system draws no globe below the floating keyboard. Its own has the globe furthest left, then
    /// 123, dictation, the space bar and return.
    @Test("Before iOS 26 the floating iPad keyboard puts the globe key furthest left")
    func floatingKeyboardBeforeIOS26HasGlobeFirst() {
        let row = bottomRow(device: floatingIPad, needsInputModeSwitchKey: true, design: .iOS18)
        #expect(types(row) == [.keyboard, .symbols, .spacebar(name: "space"), .returnkey(name: "return")])
    }

    /// From iOS 27 iPhone apps on iPad also get the docked iPad keyboard, but the system asks for no globe key there,
    /// as if it would draw the iPhone's bar below the keyboard, and draws none. So the iPad layout always has one.
    @Test("From iOS 27 the iPad bottom row has a globe key even when the system asks for none")
    func iPadLayoutFromIOS27AlwaysHasGlobe() {
        let device = DeviceContext(device: .iPadPro13M4, isLandscape: false, form: .iPad(.large))
        for systemAsks in [false, true] {
            let row = bottomRow(device: device, needsInputModeSwitchKey: systemAsks, design: .iOS27)
            #expect(types(row).prefix(2) == [.keyboard, .symbols], "system asks: \(systemAsks)")
        }
    }

    /// Before iOS 27, also on iOS 26, the iPad layout follows the system, as the other keyboards do.
    @Test("Before iOS 27 the iPad bottom row has a globe key exactly when the system asks for one")
    func iPadLayoutBeforeIOS27FollowsTheSystem() {
        let device = DeviceContext(device: .iPadPro13M4, isLandscape: false, form: .iPad(.large))
        for design in [KeyboardDesign.iOS18, .iOS26] {
            #expect(!types(bottomRow(device: device, needsInputModeSwitchKey: false, design: design))
                .contains(.keyboard), "\(design)")
            #expect(types(bottomRow(device: device, needsInputModeSwitchKey: true, design: design))
                .prefix(2) == [.keyboard, .symbols], "\(design)")
        }
    }

    /// Before iOS 27 the system draws the iPhone's globe and dictation bar below an iPhone app's keyboard on iPad.
    @Test("Before iOS 27 an iPhone app on iPad has no globe key when the system asks for none")
    func iPhoneAppOnIPadBeforeIOS27WithoutGlobe() {
        let device = DeviceContext(device: .iPadPro13M4, isLandscape: false, form: .iPhoneAppOnIPad)
        for design in [KeyboardDesign.iOS18, .iOS26] {
            let row = bottomRow(device: device, needsInputModeSwitchKey: false, design: design)
            #expect(types(row) == [.symbols, .spacebar(name: "space"), .returnkey(name: "return")], "\(design)")
        }
    }
}
