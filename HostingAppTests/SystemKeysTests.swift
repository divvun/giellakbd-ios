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
                           traits: UITraitCollection,
                           needsInputModeSwitchKey: Bool) -> [KeyDefinition] {
        SystemKeys.systemKeyRowsForCurrentDevice(
            spaceName: "space",
            returnName: "return",
            traits: traits,
            needsInputModeSwitchKey: needsInputModeSwitchKey,
            device: device
        )
    }

    private func types(_ row: [KeyDefinition]) -> [KeyType] {
        row.map(\.type)
    }

    @Test("iPhone Duo shows a globe key when the system asks for one")
    func iPhoneDuoShowsGlobe() {
        let row = bottomRow(device: DeviceContext(device: .iPhoneDuo, isLandscape: false), traits: phoneTraits, needsInputModeSwitchKey: true)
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
        let row = bottomRow(device: device, traits: phoneTraits, needsInputModeSwitchKey: false)
        #expect(!types(row).contains(.keyboard), name)
        #expect(row.first?.type == .symbols, name)
        #expect(row.first?.size.width == 2.5, name)
    }

    @Test("Home button iPhone shows a globe key")
    func homeButtoniPhoneShowsGlobe() {
        let row = bottomRow(device: DeviceContext(device: .iPhoneSE3, isLandscape: false), traits: phoneTraits, needsInputModeSwitchKey: true)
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
        let row = bottomRow(device: device, traits: padTraits, needsInputModeSwitchKey: true)
        #expect(types(row).prefix(2) == [.keyboard, .symbols], name)
    }

    private let floatingTraits = UITraitCollection(traitsFrom: [
        UITraitCollection(userInterfaceIdiom: .pad),
        UITraitCollection(horizontalSizeClass: .compact)
    ])

    /// From iOS 26 iOS asks the floating keyboard for a globe key but draws its own below it, as for the system's
    /// floating keyboard, whose bottom row is 123, the space bar and return.
    @Test("From iOS 26 the floating iPad keyboard has the iPhone bottom row without a globe key")
    func floatingKeyboardHasIPhoneRowWithoutGlobe() {
        let row = SystemKeys.systemKeyRowsForCurrentDevice(
            spaceName: "space", returnName: "return", traits: floatingTraits, needsInputModeSwitchKey: true,
            device: DeviceContext(device: .iPadPro11M4, isLandscape: false), design: .iOS26)
        #expect(types(row) == [.symbols, .spacebar(name: "space"), .returnkey(name: "return")])
        #expect(row.first?.size.width == 2.5)
    }

    /// Before iOS 26 the system draws no globe below the floating keyboard. Its own has the globe furthest left, then
    /// 123, dictation, the space bar and return.
    @Test("Before iOS 26 the floating iPad keyboard puts the globe key furthest left")
    func floatingKeyboardBeforeIOS26HasGlobeFirst() {
        let row = SystemKeys.systemKeyRowsForCurrentDevice(
            spaceName: "space", returnName: "return", traits: floatingTraits, needsInputModeSwitchKey: true,
            device: DeviceContext(device: .iPadPro11M4, isLandscape: false), design: .iOS18)
        #expect(types(row) == [.keyboard, .symbols, .spacebar(name: "space"), .returnkey(name: "return")])
    }
}
