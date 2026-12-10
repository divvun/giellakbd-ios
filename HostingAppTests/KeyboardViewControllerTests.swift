@testable import BaseKeyboard
import DeviceKit
import XCTest

final class KeyboardViewControllerTests: XCTestCase {
    // These tests cover the height table, which sets the keyboard's height before iOS 26 and on devices whose
    // system keyboard hasn't been measured.
    // MARK: - Landscape Height Tests

    func testLandscapeHeight_iPadMini_7_9Inch() {
        let traitCollection = UITraitCollection(traitsFrom: [
            UITraitCollection(userInterfaceIdiom: .pad),
            UITraitCollection(horizontalSizeClass: .regular)
        ])

        let height = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPadMini5, isLandscape: true, traitCollection: traitCollection),
            design: .iOS18
        )
        XCTAssertEqual(height, 404, "iPad Mini 7.9\" should return 404 in landscape")
    }

    func testLandscapeHeight_iPad_9_7Inch() {
        let traitCollection = UITraitCollection(traitsFrom: [
            UITraitCollection(userInterfaceIdiom: .pad),
            UITraitCollection(horizontalSizeClass: .regular)
        ])

        let height = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPadPro9Inch, isLandscape: true, traitCollection: traitCollection),
            design: .iOS18
        )
        XCTAssertEqual(height, 404, "iPad 9.7\" should return 404 in landscape")
    }

    func testLandscapeHeight_iPad_10_5Inch() {
        let traitCollection = UITraitCollection(traitsFrom: [
            UITraitCollection(userInterfaceIdiom: .pad),
            UITraitCollection(horizontalSizeClass: .regular)
        ])

        let height = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPadPro10Inch, isLandscape: true, traitCollection: traitCollection),
            design: .iOS18
        )
        XCTAssertEqual(height, 404, "iPad 10.5\" should return 404 in landscape")
    }

    func testLandscapeHeight_iPad_11Inch() {
        let traitCollection = UITraitCollection(traitsFrom: [
            UITraitCollection(userInterfaceIdiom: .pad),
            UITraitCollection(horizontalSizeClass: .regular)
        ])

        let height = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPadPro11Inch, isLandscape: true, traitCollection: traitCollection),
            design: .iOS18
        )
        XCTAssertEqual(height, 404, "iPad 11\" should return 404 in landscape")
    }

    func testLandscapeHeight_iPad_12_9Inch() {
        let traitCollection = UITraitCollection(traitsFrom: [
            UITraitCollection(userInterfaceIdiom: .pad),
            UITraitCollection(horizontalSizeClass: .regular)
        ])

        let height = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPadPro12Inch, isLandscape: true, traitCollection: traitCollection),
            design: .iOS18
        )
        XCTAssertEqual(height, 476, "iPad 12.9\" should return 476 in landscape")
    }

    func testLandscapeHeight_iPhone_4_7Inch() {
        let traitCollection = UITraitCollection(userInterfaceIdiom: .phone)

        let height = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPhone8, isLandscape: true, traitCollection: traitCollection),
            design: .iOS18
        )
        XCTAssertEqual(height, 208, "iPhone 4.7\" should return 208 in landscape")
    }

    func testLandscapeHeight_iPhone_5_5Inch() {
        let traitCollection = UITraitCollection(userInterfaceIdiom: .phone)

        let height = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPhone8Plus, isLandscape: true, traitCollection: traitCollection),
            design: .iOS18
        )
        XCTAssertEqual(height, 208, "iPhone 5.5\" should return 208 in landscape")
    }

    func testLandscapeHeight_iPhone_5_8Inch() {
        let traitCollection = UITraitCollection(userInterfaceIdiom: .phone)

        let height = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPhoneX, isLandscape: true, traitCollection: traitCollection),
            design: .iOS18
        )
        XCTAssertEqual(height, 196, "iPhone 5.8\" should return 196 in landscape")
    }

    func testLandscapeHeight_iPhone_6_1Inch() {
        let traitCollection = UITraitCollection(userInterfaceIdiom: .phone)

        let height = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPhone11, isLandscape: true, traitCollection: traitCollection),
            design: .iOS18
        )
        XCTAssertEqual(height, 206, "iPhone 6.1\" should return 206 in landscape")
    }

    func testLandscapeHeight_iPhoneXSMax() {
        let traitCollection = UITraitCollection(userInterfaceIdiom: .phone)

        let height = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPhoneXSMax, isLandscape: true, traitCollection: traitCollection),
            design: .iOS18
        )
        XCTAssertEqual(height, 196, "iPhone XS Max should return 196 in landscape (device override)")
    }

    func testLandscapeHeight_iPhone11ProMax() {
        let traitCollection = UITraitCollection(userInterfaceIdiom: .phone)

        let height = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPhone11ProMax, isLandscape: true, traitCollection: traitCollection),
            design: .iOS18
        )
        XCTAssertEqual(height, 196, "iPhone 11 Pro Max should return 196 in landscape (device override)")
    }

    // MARK: - Portrait Height Tests

    func testPortraitHeight_iPhone_4_7Inch() {
        let traitCollection = UITraitCollection(userInterfaceIdiom: .phone)

        let height = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPhone8, isLandscape: false, traitCollection: traitCollection),
            design: .iOS18
        )
        XCTAssertEqual(height, 262, "iPhone 4.7\" should return 262 in portrait")
    }

    func testPortraitHeight_iPhone_5_5Inch() {
        let traitCollection = UITraitCollection(userInterfaceIdiom: .phone)

        let height = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPhone8Plus, isLandscape: false, traitCollection: traitCollection),
            design: .iOS18
        )
        XCTAssertEqual(height, 272, "iPhone 5.5\" should return 272 in portrait")
    }

    func testPortraitHeight_iPhone_5_8Inch() {
        let traitCollection = UITraitCollection(userInterfaceIdiom: .phone)

        let height = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPhoneX, isLandscape: false, traitCollection: traitCollection),
            design: .iOS18
        )
        XCTAssertEqual(height, 262, "iPhone 5.8\" should return 262 in portrait")
    }

    func testPortraitHeight_iPhone_6_1Inch() {
        let traitCollection = UITraitCollection(userInterfaceIdiom: .phone)

        let height = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPhone11, isLandscape: false, traitCollection: traitCollection),
            design: .iOS18
        )
        XCTAssertEqual(height, 262, "iPhone 6.1\" should return 262 in portrait")
    }

    func testPortraitHeight_iPhoneXSMax() {
        let traitCollection = UITraitCollection(userInterfaceIdiom: .phone)

        let height = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPhoneXSMax, isLandscape: false, traitCollection: traitCollection),
            design: .iOS18
        )
        XCTAssertEqual(height, 272, "iPhone XS Max should return 272 in portrait (device override)")
    }

    func testPortraitHeight_iPhone11ProMax() {
        let traitCollection = UITraitCollection(userInterfaceIdiom: .phone)

        let height = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPhone11ProMax, isLandscape: false, traitCollection: traitCollection),
            design: .iOS18
        )
        XCTAssertEqual(height, 272, "iPhone 11 Pro Max should return 272 in portrait (device override)")
    }

    func testPortraitHeight_iPad_7_9Inch() {
        let traitCollection = UITraitCollection(traitsFrom: [
            UITraitCollection(userInterfaceIdiom: .pad),
            UITraitCollection(horizontalSizeClass: .regular)
        ])

        let height = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPadMini5, isLandscape: false, traitCollection: traitCollection),
            design: .iOS18
        )
        XCTAssertEqual(height, 318, "iPad 7.9\" should return 318 in portrait")
    }

    func testPortraitHeight_iPad_9_7Inch() {
        let traitCollection = UITraitCollection(traitsFrom: [
            UITraitCollection(userInterfaceIdiom: .pad),
            UITraitCollection(horizontalSizeClass: .regular)
        ])

        let height = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPadPro9Inch, isLandscape: false, traitCollection: traitCollection),
            design: .iOS18
        )
        XCTAssertEqual(height, 318, "iPad 9.7\" should return 318 in portrait")
    }

    func testPortraitHeight_iPad_11Inch() {
        let traitCollection = UITraitCollection(traitsFrom: [
            UITraitCollection(userInterfaceIdiom: .pad),
            UITraitCollection(horizontalSizeClass: .regular)
        ])

        let height = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPadPro11Inch, isLandscape: false, traitCollection: traitCollection),
            design: .iOS18
        )
        XCTAssertEqual(height, 318, "iPad 11\" should return 318 in portrait")
    }

    func testPortraitHeight_iPad_12_9Inch() {
        let traitCollection = UITraitCollection(traitsFrom: [
            UITraitCollection(userInterfaceIdiom: .pad),
            UITraitCollection(horizontalSizeClass: .regular)
        ])

        let height = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPadPro12Inch, isLandscape: false, traitCollection: traitCollection),
            design: .iOS18
        )
        XCTAssertEqual(height, 384, "iPad 12.9\" should return 384 in portrait")
    }

    // MARK: - iPad Compatibility Mode Tests

//    func testCompatibilityMode_iPadRunningIPhoneApp_SmallIPad() {
//        let traitCollection = UITraitCollection(userInterfaceIdiom: .phone)
//
//        // Simulate iPad Mini running iPhone app
//        let height = KeyboardHeightProvider.height(
//            for: DeviceContext(device: .iPadMini5, isLandscape: true),
//            traitCollection: traitCollection,
//            isLandscape: false
//        )
//        XCTAssertEqual(height, 258, "iPad ≤11\" in compatibility mode should return 258 in portrait")
//    }
//
//    func testCompatibilityMode_iPadRunningIPhoneApp_LargeIPad() {
//        let traitCollection = UITraitCollection(userInterfaceIdiom: .phone)
//
//        // Simulate iPad Pro 12.9" running iPhone app
//        let height = KeyboardHeightProvider.height(
//            for: DeviceContext(device: .iPadPro12Inch, isLandscape: true),
//            traitCollection: traitCollection,
//            isLandscape: false
//        )
//        XCTAssertEqual(height, 328, "iPad >11\" in compatibility mode should return 328 in portrait")
//    }

    // MARK: - Row Count Adjustment Tests

    func testRowCountAdjustment_StandardKeyboard() {
        let traitCollection = UITraitCollection(userInterfaceIdiom: .phone)

        // Standard 4-row keyboard
        let height = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPhone8, isLandscape: false, traitCollection: traitCollection),
            rowCount: 4,
            design: .iOS18
        )
        XCTAssertEqual(height, 262, "Standard 4-row keyboard should return base height")
    }

    func testRowCountAdjustment_ExtraRows() {
        let traitCollection = UITraitCollection(userInterfaceIdiom: .phone)

        // 5-row keyboard should be taller
        let height4Row = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPhone8, isLandscape: false, traitCollection: traitCollection),
            rowCount: 4,
            design: .iOS18
        )

        let height5Row = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPhone8, isLandscape: false, traitCollection: traitCollection),
            rowCount: 5,
            design: .iOS18
        )

        XCTAssertGreaterThan(height5Row, height4Row, "5-row keyboard should be taller than 4-row")
    }

    func testRowCountAdjustment_iPad12Inch() {
        let traitCollection = UITraitCollection(traitsFrom: [
            UITraitCollection(userInterfaceIdiom: .pad),
            UITraitCollection(horizontalSizeClass: .regular)
        ])

        // iPad 12"+ uses 5 rows as normal
        let height = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPadPro12Inch, isLandscape: false, traitCollection: traitCollection),
            rowCount: 5,
            design: .iOS18
        )
        XCTAssertEqual(height, 384, "iPad 12\" with 5 rows should return base height")
    }

    func testRowCountAdjustment_SmallIPadLandscape_ManyRows() {
        let traitCollection = UITraitCollection(traitsFrom: [
            UITraitCollection(userInterfaceIdiom: .pad),
            UITraitCollection(horizontalSizeClass: .regular)
        ])

        // Small iPad with >4 rows in landscape should have height reduction
        let height4Row = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPadMini5, isLandscape: true, traitCollection: traitCollection),
            rowCount: 4,
            design: .iOS18
        )

        let height5Row = KeyboardHeightProvider.height(
            for: DeviceContext(device: .iPadMini5, isLandscape: true, traitCollection: traitCollection),
            rowCount: 5,
            design: .iOS18
        )

        // The 5-row should be adjusted down by 40 pixels to prevent taking up too much screen
        let expectedDifference = (height4Row / 4.0) - 40
        XCTAssertEqual(height5Row - height4Row, expectedDifference, accuracy: 0.1,
                       "Small iPad with 5 rows in landscape should have 40px reduction")
    }
}

/// Unrecognised screen sizes are reported to Sentry so new devices get noticed, but the height is worked out on
/// every layout, so reporting each time would send the same event over and over.
final class UnrecognizedScreenSizeReportingTests: XCTestCase {
    private let phone = UITraitCollection(userInterfaceIdiom: .phone)
    private var reported: [Double] = []
    private var originalReporter: ((Double) -> Void)!

    override func setUp() {
        super.setUp()
        originalReporter = KeyboardHeightProvider.reportUnrecognizedScreenSize
        KeyboardHeightProvider.reportUnrecognizedScreenSize = { [unowned self] in self.reported.append($0) }
        KeyboardHeightProvider.reportedScreenSizes = []
    }

    override func tearDown() {
        KeyboardHeightProvider.reportUnrecognizedScreenSize = originalReporter
        KeyboardHeightProvider.reportedScreenSizes = []
        super.tearDown()
    }

    func test_unknownDevice_isReportedOnce() {
        for isLandscape in [false, true, false, true] {
            _ = height(.unknown("iPhone99,1"), isLandscape: isLandscape)
        }
        XCTAssertEqual(reported, [-1])
    }

    func test_unknownDevice_stillGetsAHeightFromItsScreen_everyTime() {
        let first = height(.unknown("iPhone99,1"))
        XCTAssertGreaterThan(first, 0)
        XCTAssertEqual(height(.unknown("iPhone99,1")), first)
    }

    func test_knownDevice_isNotReported() {
        _ = height(.iPhone16)
        _ = height(.iPadMini5)
        XCTAssertEqual(reported, [])
    }

    /// Sized for the keyboard before iOS 26, which always looks the device up in the height table.
    private func height(_ device: Device, isLandscape: Bool = false) -> CGFloat {
        let screen = isLandscape ? CGSize(width: 874, height: 402) : CGSize(width: 402, height: 874)
        let context = DeviceContext(device: device, isLandscape: isLandscape, screenSize: screen,
                                    traitCollection: phone)
        return KeyboardHeightProvider.height(for: context, design: .iOS18)
    }
}

final class CurrentDeviceContextTests: XCTestCase {
    private let traits = UITraitCollection(userInterfaceIdiom: UIDevice.current.userInterfaceIdiom)

    func test_device_isTheSameOnEveryCall() {
        let first = DeviceContext.current(in: nil, traitCollection: traits)
        for _ in 0..<5 {
            let context = DeviceContext.current(in: nil, traitCollection: traits)
            XCTAssertEqual(context.screenInches, first.screenInches)
            XCTAssertEqual(context.isPad, first.isPad)
            XCTAssertEqual(context.isPhone, first.isPhone)
        }
    }

    func test_device_isThisDevice() {
        // The test host runs on the same hardware (or simulator) as the device it reports.
        let context = DeviceContext.current(in: nil, traitCollection: traits)
        XCTAssertEqual(context.isPad, UIDevice.current.userInterfaceIdiom == .pad)
        XCTAssertEqual(context.isPhone, UIDevice.current.userInterfaceIdiom == .phone)
    }

    func test_withoutAView_screenIsTheMainScreen() {
        let context = DeviceContext.current(in: nil, traitCollection: traits)
        XCTAssertEqual(context.screenSize, UIScreen.main.bounds.size)
        XCTAssertEqual(context.isLandscape, UIScreen.main.bounds.width > UIScreen.main.bounds.height)
    }

    func test_viewInAWindow_screenIsItsWindowsScreen() throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.isHidden = false
        let view = UIView()
        window.addSubview(view)
        defer { window.isHidden = true }

        let context = DeviceContext.current(in: view, traitCollection: traits)
        XCTAssertEqual(context.screenSize, scene.screen.bounds.size)
        XCTAssertEqual(context.screenInches, DeviceContext.current(in: nil, traitCollection: traits).screenInches)
        XCTAssertEqual(context.isPad, DeviceContext.current(in: nil, traitCollection: traits).isPad)
    }
}

/// Moving the keyboard to a screen of another size, as when iPhone Duo folds or unfolds, resizes the banner.
final class KeyboardScreenChangeTests: XCTestCase {
    private var window: UIWindow!
    private var sut: KeyboardViewController!
    private var device = KeyboardScreenChangeTests.duoOuter

    private static let duoOuter = DeviceContext(device: .iPhoneDuo, isLandscape: false,
                                                screenSize: CGSize(width: 466, height: 678))
    private static let duoInner = DeviceContext(device: .iPhoneDuo, isLandscape: false,
                                                screenSize: CGSize(width: 669, height: 951))

    override func setUp() {
        super.setUp()
        window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        sut = KeyboardViewController()
        sut.makeDeviceContext = { [unowned self] _, traits in device.with(traits) }
        window.rootViewController = sut
        window.isHidden = false
        layout()
    }

    override func tearDown() {
        window.isHidden = true
        window.rootViewController = nil
        sut = nil
        window = nil
        super.tearDown()
    }

    func test_bannerStartsAtTheScreensHeight() throws {
        XCTAssertEqual(try bannerHeight(), expectedBannerHeight(for: Self.duoOuter))
    }

    func test_movingToAnotherScreen_resizesTheBanner() throws {
        let inner = expectedBannerHeight(for: Self.duoInner)
        try XCTSkipIf(inner == expectedBannerHeight(for: Self.duoOuter),
                      "both displays have the same banner on this iOS version")
        device = Self.duoInner
        sut.view.setNeedsLayout()
        layout()
        XCTAssertEqual(sut.theme.bannerHeight, inner)
        XCTAssertEqual(try bannerHeight(), inner)
    }

    // MARK: - Helpers

    private func expectedBannerHeight(for device: DeviceContext) -> CGFloat {
        KeyboardHeightProvider.bannerHeight(for: device.with(sut.traitCollection), design: .current)
    }

    /// Height of the view holding the banner.
    private func bannerHeight() throws -> CGFloat {
        func banners(in view: UIView) -> [SpellBannerView] {
            view.subviews.flatMap { ($0 as? SpellBannerView).map { [$0] } ?? banners(in: $0) }
        }
        let banner = try XCTUnwrap(banners(in: sut.view).first)
        return try XCTUnwrap(banner.superview).frame.height
    }

    private func layout() {
        window.layoutIfNeeded()
        sut.view.layoutIfNeeded()
        // The screen change is applied on the next turn of the run loop.
        RunLoop.current.run(until: Date().addingTimeInterval(0.05))
        window.layoutIfNeeded()
    }
}

/// Changing the keyboard's form while it is open, as when an iPad's keyboard starts or stops floating, rebuilds the
/// keys and sizes the keyboard for the new layout.
final class KeyboardFormChangeTests: XCTestCase {
    private var window: UIWindow!
    private var sut: KeyboardViewController!
    private var device = KeyboardFormChangeTests.dockedLargeIPad

    private static let dockedLargeIPad = DeviceContext(device: .iPadPro13M4, isLandscape: false, form: .iPad(.large))
    private static let floating = DeviceContext(device: .iPadPro13M4, isLandscape: false, form: .floatingIPad)
    /// Floating, on a screen of another size than the docked keyboard's, so a layout pass notices the change.
    private static let floatingOnAnotherScreen = DeviceContext(device: .iPadPro13M4, isLandscape: false,
                                                               screenSize: CGSize(width: 1032, height: 1376),
                                                               form: .floatingIPad)

    override func setUp() {
        super.setUp()
        window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        sut = KeyboardViewController()
        sut.makeDeviceContext = { [unowned self] _, _ in device }
        window.rootViewController = sut
        window.isHidden = false
        layout()
    }

    override func tearDown() {
        window.isHidden = true
        window.rootViewController = nil
        sut = nil
        window = nil
        super.tearDown()
    }

    func test_startsDocked_withTheLargeIPadLayout() throws {
        XCTAssertEqual(sut.theme.form, .iPad(.large))
        XCTAssertEqual(sut.keyboardDefinition.currentDeviceLayout?.normal.startsWithNumberRow, true)
        XCTAssertEqual(try keyboardHeight(), expectedHeight(for: Self.dockedLargeIPad), accuracy: pixel)
    }

    func test_startingToFloat_sizesTheKeyboardForTheFloatingLayout() throws {
        let docked = try keyboardHeight()
        float()
        XCTAssertEqual(sut.theme.form, .floatingIPad)
        XCTAssertEqual(sut.keyboardDefinition.currentDeviceLayout?.normal.startsWithNumberRow, false)
        let floating = expectedHeight(for: Self.floating)
        XCTAssertNotEqual(floating, docked, accuracy: pixel, "the test needs the two forms to differ in height")
        XCTAssertEqual(try keyboardHeight(), floating, accuracy: pixel)
    }

    func test_dockingAgain_sizesTheKeyboardForTheDockedLayout() throws {
        float()
        device = Self.dockedLargeIPad
        sut.traitCollectionDidChange(sut.traitCollection)
        layout()
        XCTAssertEqual(sut.theme.form, .iPad(.large))
        XCTAssertEqual(try keyboardHeight(), expectedHeight(for: Self.dockedLargeIPad), accuracy: pixel)
    }

    func test_aFormChangeFoundByAScreenChange_rebuildsTheKeysWithTheTheme() throws {
        // No trait change arrives: the screen change regenerates the theme, which must bring the keys along.
        device = Self.floatingOnAnotherScreen
        sut.view.setNeedsLayout()
        layout()
        XCTAssertEqual(sut.theme.form, .floatingIPad)
        XCTAssertEqual(sut.keyboardDefinition.currentDeviceLayout?.normal.startsWithNumberRow, false,
                       "the keys should be the floating keyboard's, like the theme")
        XCTAssertEqual(try keyboardHeight(), expectedHeight(for: Self.floatingOnAnotherScreen), accuracy: pixel)
    }

    func test_aKeyboardWithoutIPadLayouts_showsOnlyTheMessage_whenDocked() throws {
        try showKeyboardWithoutIPadLayouts()
        XCTAssertEqual(messageCount(), 1)
        XCTAssertEqual(keyboardViewCount(), 0)
        XCTAssertFalse(sut.bannerVisible)
    }

    func test_aKeyboardWithoutIPadLayouts_replacesTheMessageWithTheKeys_whenItStartsToFloat() throws {
        try showKeyboardWithoutIPadLayouts()
        float()
        XCTAssertEqual(messageCount(), 0, "the message shouldn't stay over the keys")
        XCTAssertEqual(keyboardViewCount(), 1)
        XCTAssertTrue(sut.bannerVisible)
        XCTAssertEqual(try keyboardHeight(), expectedHeight(for: Self.floating), accuracy: pixel)
    }

    func test_aKeyboardWithoutIPadLayouts_replacesTheKeysWithTheMessage_whenItDocksAgain() throws {
        try showKeyboardWithoutIPadLayouts()
        float()
        device = Self.dockedLargeIPad
        sut.traitCollectionDidChange(sut.traitCollection)
        layout()
        XCTAssertEqual(messageCount(), 1)
        XCTAssertEqual(keyboardViewCount(), 0, "the keys shouldn't stay under the message")
        XCTAssertFalse(sut.bannerVisible)
    }

    func test_theMessage_isReplaced_notAddedTo_whenTheAppearanceChanges() throws {
        try showKeyboardWithoutIPadLayouts()
        for style in [UIUserInterfaceStyle.dark, .light, .dark] {
            sut.overrideUserInterfaceStyle = style
            layout()
        }
        XCTAssertEqual(messageCount(), 1)
    }

    // MARK: - Helpers

    /// Replaces the keyboard with a docked one whose definition has only the iPhone layout, as some keyboards do.
    private func showKeyboardWithoutIPadLayouts() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "KeyboardDefinitions", withExtension: "json"))
        let all = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url), options: .json5Allowed)
                                    as? [[String: Any]])
        var definition = try XCTUnwrap(all.first)
        definition["ipad-9in"] = nil
        definition["ipad-12in"] = nil
        let data = try JSONSerialization.data(withJSONObject: [definition])
        let raw = try XCTUnwrap(JSONDecoder().decode([RawKeyboardDefinition].self, from: data).first)
        XCTAssertNil(raw.ipad12in)

        window.rootViewController = nil
        device = Self.dockedLargeIPad
        sut = KeyboardViewController()
        sut.makeDeviceContext = { [unowned self] _, _ in device }
        sut.rawKeyboardDefinition = raw
        window.rootViewController = sut
        layout()
    }

    /// How many "not supported" messages are shown, counted by their email buttons.
    private func messageCount() -> Int {
        all(in: sut.view).filter { ($0 as? UIButton)?.title(for: .normal) == "Email Us" }.count
    }

    private func keyboardViewCount() -> Int {
        all(in: sut.view).filter { $0 is KeyboardView }.count
    }

    private func all(in view: UIView) -> [UIView] {
        [view] + view.subviews.flatMap { all(in: $0) }
    }

    /// Layout puts the keyboard's edges on whole pixels, so its height may be up to a pixel off the computed one.
    private var pixel: CGFloat { 1 / window.screen.scale }

    private func float() {
        device = Self.floating
        sut.traitCollectionDidChange(sut.traitCollection)
        layout()
    }

    /// The height for `context` with the layout the keyboard now shows, as the keyboard works it out.
    private func expectedHeight(for context: DeviceContext) -> CGFloat {
        let layout = sut.keyboardDefinition.currentDeviceLayout
        var height = KeyboardHeightProvider.height(for: context, rowCount: layout?.normal.count,
                                                   startsWithNumberRow: layout?.normal.startsWithNumberRow,
                                                   design: sut.theme.design)
        if !sut.bannerVisible {
            height -= sut.theme.bannerHeight
        }
        return height
    }

    /// Height of the view holding the keys and the banner.
    private func keyboardHeight() throws -> CGFloat {
        func keyboardViews(in view: UIView) -> [KeyboardView] {
            view.subviews.flatMap { ($0 as? KeyboardView).map { [$0] } ?? keyboardViews(in: $0) }
        }
        let keyboardView = try XCTUnwrap(keyboardViews(in: sut.view).first)
        return try XCTUnwrap(keyboardView.superview).frame.height
    }

    private func layout() {
        window.layoutIfNeeded()
        sut.view.layoutIfNeeded()
        // The height constraint is made and updated on the next turn of the run loop.
        RunLoop.current.run(until: Date().addingTimeInterval(0.05))
        window.layoutIfNeeded()
    }
}

/// Switching keyboard modes (normal, split, one-handed) replaces the keyboard view. The old views must be freed and
/// the banner kept, not duplicated, or every switch leaks a keyboard's worth of views.
final class KeyboardModeSwitchingTests: XCTestCase {
    private var window: UIWindow!
    private var sut: KeyboardViewController!
    private var savedMode: String?

    override func setUp() {
        super.setUp()
        // Switching modes saves the mode, so put back the one saved before the tests.
        savedMode = KeyboardSettings.keyboardMode
        KeyboardSettings.keyboardMode = nil
        // In its own pool, so objects autoreleased while the first keyboard is built don't outlive it in the tests.
        autoreleasepool {
            window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
            sut = makeKeyboardWithIPadLayout()
            window.rootViewController = sut
            window.isHidden = false
            layout()
        }
    }

    override func tearDown() {
        window.isHidden = true
        window.rootViewController = nil
        sut = nil
        window = nil
        KeyboardSettings.keyboardMode = savedMode
        super.tearDown()
    }

    func test_aNewKeyboard_showsTheModeLastPicked() {
        for (mode, expected) in zip(modeKeys, [2, 1, 1, 1]) {
            sut.didTriggerKey(KeyDefinition(type: mode))
            showNewKeyboard()
            XCTAssertEqual(keyboardViews().count, expected, "after \(mode)")
            XCTAssertEqual(keyboardViews().first?.frame.minX ?? -1 > 0, mode == .sideKeyboardRight, "after \(mode)")
        }
    }

    func test_aNewKeyboard_showsTheNormalKeyboard_whenItHasNoKeyboardModeKey() {
        sut.didTriggerKey(KeyDefinition(type: .splitKeyboard))
        window.rootViewController = nil
        sut = KeyboardViewController()
        sut.makeDeviceContext = { _, _ in DeviceContext(device: .iPhone17, isLandscape: false, form: .iPhone) }
        window.rootViewController = sut
        layout()
        XCTAssertEqual(keyboardViews().count, 1)
        XCTAssertEqual(KeyboardSettings.keyboardMode, KeyboardMode.split.rawValue, "keeps the mode for the iPad layout")
    }

    func test_switchingModes_keepsOneBanner() {
        XCTAssertEqual(count(SpellBannerView.self), 1)
        for mode in modeKeys + modeKeys {
            sut.didTriggerKey(KeyDefinition(type: mode))
            layout()
            XCTAssertEqual(count(SpellBannerView.self), 1, "after \(mode)")
        }
    }

    func test_switchingModes_freesTheOldKeyboardViews() {
        var replaced: [Weak] = []
        for mode in modeKeys + modeKeys {
            autoreleasepool {
                replaced += keyboardViews().map(Weak.init)
                sut.didTriggerKey(KeyDefinition(type: mode))
                layout()
            }
        }
        RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        XCTAssertEqual(replaced.count, 10) // 2 split halves + 3 single keyboards, twice
        XCTAssertEqual(replaced.filter { $0.view != nil }.count, 0, "keyboard views still alive after being replaced")
    }

    func test_switchingModes_showsOnlyTheCurrentKeyboard() {
        for (mode, expected) in zip(modeKeys, [2, 1, 1, 1]) {
            sut.didTriggerKey(KeyDefinition(type: mode))
            layout()
            XCTAssertEqual(keyboardViews().count, expected, "after \(mode)")
        }
    }

    func test_switchingModes_doesNotAddViews() {
        sut.didTriggerKey(KeyDefinition(type: .normalKeyboard))
        layout()
        let before = viewCount(sut.view)
        for mode in modeKeys + modeKeys {
            sut.didTriggerKey(KeyDefinition(type: mode))
            layout()
        }
        XCTAssertEqual(viewCount(sut.view), before)
    }

    // MARK: - Helpers

    /// A keyboard with the docked iPad layout, whose keyboard modes an iPhone doesn't have, on any simulator.
    private func makeKeyboardWithIPadLayout() -> KeyboardViewController {
        let keyboard = KeyboardViewController()
        keyboard.makeDeviceContext = { _, _ in
            DeviceContext(device: .iPadPro11M4, isLandscape: false, form: .iPad(.medium))
        }
        return keyboard
    }

    /// Replaces the keyboard with a new one, as when the keyboard is opened again.
    private func showNewKeyboard() {
        window.rootViewController = nil
        sut = makeKeyboardWithIPadLayout()
        window.rootViewController = sut
        layout()
    }

    /// Split, left, right, then back to normal.
    private let modeKeys: [KeyType] = [.splitKeyboard, .sideKeyboardLeft, .sideKeyboardRight, .normalKeyboard]

    private func layout() {
        window.layoutIfNeeded()
        sut.view.layoutIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.01))
    }

    private func keyboardViews() -> [KeyboardView] {
        all(in: sut.view).compactMap { $0 as? KeyboardView }
    }

    private func count<T: UIView>(_ type: T.Type) -> Int {
        all(in: sut.view).filter { $0 is T }.count
    }

    private func viewCount(_ view: UIView) -> Int {
        all(in: view).count
    }

    private func all(in view: UIView) -> [UIView] {
        [view] + view.subviews.flatMap { all(in: $0) }
    }
}

private final class Weak {
    weak var view: UIView?
    init(_ view: UIView) { self.view = view }
}

/// On iPad, moving between an iPad app and an iPhone app makes a new keyboard each time, and UIKit keeps the old
/// keyboard's root view after the keyboard is freed. The keys and banner must not stay in it.
final class KeyboardRootViewKeptByUIKitTests: XCTestCase {
    func test_freeingTheKeyboard_freesItsViews_whenSomethingKeepsItsRootView() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.isHidden = false
        var keptRootView: UIView?
        var keyboardViews: [Weak] = []
        weak var keyboard: KeyboardViewController?

        autoreleasepool {
            let sut = KeyboardViewController()
            sut.makeDeviceContext = { _, _ in
                DeviceContext(device: .iPadPro11M4, isLandscape: false, form: .iPad(.medium))
            }
            window.rootViewController = sut
            window.layoutIfNeeded()
            RunLoop.current.run(until: Date().addingTimeInterval(0.05))

            keptRootView = sut.view
            keyboardViews = all(in: sut.view).filter { $0 is KeyboardView || $0 is SpellBannerView }.map(Weak.init)
            keyboard = sut
            window.rootViewController = nil
        }
        RunLoop.current.run(until: Date().addingTimeInterval(0.2))

        XCTAssertNil(keyboard, "the test needs the keyboard itself to be freed")
        XCTAssertEqual(keyboardViews.count, 2, "a keyboard view and a banner")
        XCTAssertEqual(keyboardViews.filter { $0.view != nil }.count, 0, "views still alive in the kept root view")
        XCTAssertNotNil(keptRootView)
        window.isHidden = true
    }

    private func all(in view: UIView) -> [UIView] {
        [view] + view.subviews.flatMap { all(in: $0) }
    }
}

/// Switching between light and dark mode while the keyboard is open.
final class KeyboardAppearanceTests: XCTestCase {
    private var window: UIWindow!
    private var sut: KeyboardViewController!

    override func setUp() {
        super.setUp()
        window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        sut = KeyboardViewController()
        sut.overrideUserInterfaceStyle = .light
        window.rootViewController = sut
        window.isHidden = false
        layout()
    }

    override func tearDown() {
        window.isHidden = true
        window.rootViewController = nil
        sut = nil
        window = nil
        super.tearDown()
    }

    func test_startsWithTheLightTheme() {
        XCTAssertEqual(sut.theme.appearance, .light)
        assertViewsUseTheCurrentTheme()
    }

    func test_switchingToDark_appliesTheDarkThemeEverywhere() {
        let lightKeys = keyViewIDs()
        setStyle(.dark)
        XCTAssertEqual(sut.theme.appearance, .dark)
        XCTAssertTrue(Set(lightKeys).isDisjoint(with: keyViewIDs()), "keys should be rebuilt in the new theme")
        // Only set on a theme change: every theme's background is transparent, so the first load leaves it unset.
        XCTAssertEqual(sut.view.backgroundColor, sut.theme.backgroundColor)
        assertViewsUseTheCurrentTheme()
    }

    func test_switchingBackToLight_appliesTheLightThemeAgain() {
        setStyle(.dark)
        setStyle(.light)
        XCTAssertEqual(sut.theme.appearance, .light)
        XCTAssertEqual(sut.view.backgroundColor, sut.theme.backgroundColor)
        assertViewsUseTheCurrentTheme()
    }

    func test_traitChangeWithTheSameStyle_keepsTheThemeAndKeys() {
        let keys = keyViewIDs()
        let background = sut.theme.backgroundColor
        sut.traitCollectionDidChange(sut.traitCollection)
        layout()
        XCTAssertEqual(keyViewIDs(), keys)
        XCTAssertEqual(sut.theme.backgroundColor, background)
    }

    func test_typing_keepsTheThemeAndKeys() {
        // The appearance is checked on every keystroke, so this must not rebuild anything.
        let keys = keyViewIDs()
        for _ in 0..<3 {
            sut.textDidChange(nil)
            layout()
        }
        XCTAssertEqual(keyViewIDs(), keys)
    }

    func test_aFieldAskingForDark_keepsTheDarkThemeAndKeys_whenTheTraitsTurnLight() {
        // As they do for the whole of a rotation, before turning dark again.
        sut.requestedAppearance = { .dark }
        setStyle(.dark)
        let keys = keyViewIDs()
        setStyle(.light)
        XCTAssertEqual(sut.theme.appearance, .dark)
        XCTAssertEqual(keyViewIDs(), keys, "keys shouldn't be rebuilt")
        setStyle(.dark)
        XCTAssertEqual(keyViewIDs(), keys, "keys shouldn't be rebuilt")
    }

    // MARK: - Helpers

    private func setStyle(_ style: UIUserInterfaceStyle) {
        sut.overrideUserInterfaceStyle = style
        layout()
    }

    private func layout() {
        window.layoutIfNeeded()
        sut.view.layoutIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.01))
        sut.view.layoutIfNeeded()
    }

    private func assertViewsUseTheCurrentTheme(file: StaticString = #filePath, line: UInt = #line) {
        let theme = sut.theme
        let banner = all(in: sut.view).compactMap { $0 as? SpellBannerView }.first
        let bannerList = banner.flatMap { all(in: $0).compactMap { $0 as? UICollectionView }.first }
        XCTAssertNotNil(bannerList, "spell banner", file: file, line: line)
        XCTAssertEqual(bannerList?.backgroundColor, theme.bannerBackgroundColor, "banner background", file: file, line: line)

        let letterLabels = all(in: sut.view).compactMap { $0 as? KeyView }
            .flatMap { all(in: $0).compactMap { $0 as? UILabel } }
            .filter { $0.text?.count == 1 && $0.text?.first?.isLetter == true }
        XCTAssertFalse(letterLabels.isEmpty, "letter keys", file: file, line: line)
        for label in letterLabels where label.textColor != theme.textColor {
            XCTFail("key \(label.text ?? "") has the other theme's text colour", file: file, line: line)
            break
        }
    }

    private func keyViewIDs() -> [ObjectIdentifier] {
        all(in: sut.view).compactMap { $0 as? KeyView }.map(ObjectIdentifier.init)
    }

    private func all(in view: UIView) -> [UIView] {
        [view] + view.subviews.flatMap { all(in: $0) }
    }
}

final class SentenceTerminatorTests: XCTestCase {
    // As on the system keyboard: only . ! ? and their counterparts end a sentence, and closing quotes after them
    // don't hide them, but closing brackets do.
    func testSentenceTerminators() {
        for word in ["end.", "end!", "end?", "Mr.", "\"Yes.\"", "«Ja!»", "“Hi?”", "'Hi.'",
                     "վերջ։", "انتهى؟", "समाप्त।", "終わり。"] {
            XCTAssertNotNil(InputContext.sentenceTerminator(endingWord: word), word)
        }
        XCTAssertEqual(InputContext.sentenceTerminator(endingWord: "\"done.\""), ".")
        XCTAssertEqual(InputContext.sentenceTerminator(endingWord: "really?!"), "!")
    }

    func testOtherPunctuationDoesntEndASentence() {
        for word in ["-", "–", "—", "word-", "(word)", ")", "word,", "word:", "word;", "\"word\"", "'word'", "«word»",
                     "word/", "#tag", "@name", "50%", "&", "*", "\"", "word…", "word",
                     "(hi.)", "(see above.)", "end.)\"", "[sic.]", "{end!}"] {
            XCTAssertNil(InputContext.sentenceTerminator(endingWord: word), word)
        }
    }

    func testOpeningPunctuationDoesntStartAWord() {
        for word in ["", "\"", "“", "„", "'", "(", "[", "{", "¿", "¡", "(\"", "(¿"] {
            XCTAssertTrue(InputContext.isOnlyOpeningPunctuation(word), word)
        }
        for word in ["\"h", "(a", "a", "-", "*", "#", "1", ".", "\".", "«", "‹", "(«"] {
            XCTAssertFalse(InputContext.isOnlyOpeningPunctuation(word), word)
        }
    }
}

final class KeyboardModeTests: XCTestCase {
    func test_theSavedMode_isShown_onTheIPadLayout() {
        for mode in [KeyboardMode.normal, .split, .left, .right] {
            XCTAssertEqual(KeyboardMode.shown(saved: mode, usesIPadLayout: true), mode)
        }
    }

    func test_theNormalKeyboard_isShown_onLayoutsWithoutTheKeyboardModeKey() {
        for mode in [KeyboardMode.normal, .split, .left, .right] {
            XCTAssertEqual(KeyboardMode.shown(saved: mode, usesIPadLayout: false), .normal)
        }
    }

    func test_aSavedMode_survivesItsRawValue() {
        for mode in [KeyboardMode.normal, .split, .left, .right] {
            XCTAssertEqual(KeyboardMode(rawValue: mode.rawValue), mode)
        }
    }
}

final class FloatingKeyboardTests: XCTestCase {
    private func padTraits(_ sizeClass: UIUserInterfaceSizeClass,
                           appearance: UIUserInterfaceStyle = .light) -> UITraitCollection {
        UITraitCollection(traitsFrom: [
            UITraitCollection(userInterfaceIdiom: .pad),
            UITraitCollection(horizontalSizeClass: sizeClass),
            UITraitCollection(userInterfaceStyle: appearance)
        ])
    }

    private let phoneTraits = UITraitCollection(traitsFrom: [
        UITraitCollection(userInterfaceIdiom: .phone),
        UITraitCollection(horizontalSizeClass: .compact)
    ])

    /// The floating keyboard on `device`, on a screen in portrait unless `isLandscape`.
    private func floating(_ device: Device, isLandscape: Bool = false) -> DeviceContext {
        DeviceContext(device: device, isLandscape: isLandscape, form: .floatingIPad)
    }

    private func form(_ device: Device, _ traits: UITraitCollection,
                      design: KeyboardDesign = .current) -> KeyboardForm {
        DeviceContext(device: device, isLandscape: false, traitCollection: traits, design: design).form
    }

    func test_aCompactIPadKeyboard_floats_andUsesTheIPhoneLayout() {
        XCTAssertEqual(form(.iPadPro11M4, padTraits(.compact)), .floatingIPad)
        XCTAssertFalse(KeyboardForm.floatingIPad.usesIPadLayout)
    }

    func test_aRegularOrUnspecifiedIPadKeyboard_isDocked_andUsesTheIPadLayout() {
        for sizeClass in [UIUserInterfaceSizeClass.regular, .unspecified] {
            let form = form(.iPadPro11M4, padTraits(sizeClass))
            XCTAssertEqual(form, .iPad(.medium), "\(sizeClass.rawValue)")
            XCTAssertTrue(form.usesIPadLayout, "\(sizeClass.rawValue)")
        }
    }

    func test_eachIPadSize_hasItsOwnDockedForm() {
        XCTAssertEqual(form(.iPadMini6, padTraits(.regular)), .iPad(.mini))
        XCTAssertEqual(form(.iPadPro13M4, padTraits(.regular)), .iPad(.large))
        XCTAssertEqual(form(.iPadPro13M4, padTraits(.compact)), .floatingIPad)
    }

    func test_aContextFromTraits_hasTheirFormAndScale() {
        let traits = UITraitCollection(traitsFrom: [padTraits(.compact), UITraitCollection(displayScale: 2)])
        let context = DeviceContext.current(in: nil, traitCollection: traits)
        XCTAssertEqual(context.form, form(context.device, traits))
        XCTAssertEqual(context.displayScale, 2)
    }

    func test_iPhoneAppsOnIPad_andIPhones_neverFloat() {
        for design in [KeyboardDesign.iOS18, .iOS26, .iOS27] {
            XCTAssertNotEqual(form(.iPadPro11M4, phoneTraits, design: design), .floatingIPad, "\(design)")
            XCTAssertEqual(form(.iPhone17, phoneTraits, design: design), .iPhone, "\(design)")
        }
    }

    /// Before iOS 27, also on iOS 26 with its new look, an iPhone app on iPad keeps the iPhone layout.
    func test_beforeIOS27_anIPhoneAppOnIPad_hasTheIPhoneLayout() {
        for design in [KeyboardDesign.iOS18, .iOS26] {
            XCTAssertEqual(form(.iPadPro13M4, phoneTraits, design: design), .iPhoneAppOnIPad, "\(design)")
            XCTAssertEqual(form(.iPadMini6, phoneTraits, design: design), .iPhoneAppOnIPad, "\(design)")
        }
    }

    func test_fromIOS27_anIPhoneAppOnIPad_hasTheDockedIPadKeyboard_whateverItsWidth() {
        // From iOS 27 its keyboard spans the screen, measured with a regular width; a narrow window may be compact.
        for sizeClass in [UIUserInterfaceSizeClass.compact, .regular] {
            let traits = UITraitCollection(traitsFrom: [UITraitCollection(userInterfaceIdiom: .phone),
                                                        UITraitCollection(horizontalSizeClass: sizeClass)])
            XCTAssertEqual(form(.iPadPro13M4, traits, design: .iOS27), .iPad(.large), "\(sizeClass.rawValue)")
            XCTAssertEqual(form(.iPadMini6, traits, design: .iOS27), .iPad(.mini), "\(sizeClass.rawValue)")
        }
    }

    /// Before iOS 27 the iPhone layout in an iPhone app on a 13-inch iPad is as tall as an iPhone's keyboard, as the
    /// system's is there: its keys are sized for 5 rows of the height table, not stretched to fill it with 4.
    func test_beforeIOS27_anIPhoneAppOnA13InchIPad_isAsTallAsAnIPhoneKeyboard() {
        let context = DeviceContext(device: .iPadPro13M4, isLandscape: false, form: .iPhoneAppOnIPad)
        let height = KeyboardHeightProvider.height(for: context, rowCount: 4, startsWithNumberRow: false,
                                                   design: .iOS18)
        XCTAssertEqual(height, 272, accuracy: 0.001)
    }

    func test_theFloatingKeyboard_isSizedAsInPortrait_onALandscapeScreen() {
        XCTAssertFalse(floating(.iPadPro11M4, isLandscape: true).usesLandscapeSizes)
        XCTAssertTrue(floating(.iPadPro11M4, isLandscape: true).isLandscape, "the screen is still in landscape")
        XCTAssertTrue(DeviceContext(device: .iPadPro11M4, isLandscape: true, form: .iPad(.medium)).usesLandscapeSizes)
    }

    /// Measured from the system's floating keyboard on an iPad Air 11-inch: on iOS 26 a 49 pt banner over four rows,
    /// with the system's globe bar below. Before, the same rows under a 42.5 pt banner, ending closer to the bottom.
    func test_theFloatingKeyboard_isTheSameHeight_onEveryIPad_inEitherOrientation() {
        // Separate calls rather than an array of devices: the test target doesn't link DeviceKit.
        expectFloatingHeight(floating(.iPadPro11M4), "11-inch iPad")
        expectFloatingHeight(floating(.iPadPro13M4), "13-inch iPad")
        expectFloatingHeight(floating(.iPadMini6), "iPad mini")
        expectFloatingHeight(floating(.iPadPro13M4, isLandscape: true), "13-inch iPad in landscape")
        for design in [KeyboardDesign.iOS26, .iOS18] {
            let keyArea = KeyboardHeightProvider.keyArea(for: floating(.iPadPro11M4), design: design)
            XCTAssertEqual(keyArea.keyHeight, 38.5, "\(design)")
            XCTAssertEqual(keyArea.rowGap, 16, "\(design)")
        }
    }

    private func expectFloatingHeight(_ device: DeviceContext, _ name: String) {
        XCTAssertEqual(KeyboardHeightProvider.height(for: device, design: .iOS26), 271, accuracy: 0.5,
                       "\(name) on iOS 26")
        XCTAssertEqual(KeyboardHeightProvider.height(for: device, design: .iOS18), 254.5, accuracy: 0.5,
                       "\(name) before iOS 26")
    }

    func test_theFloatingKeyboard_onA13InchIPad_hasFourRows_withoutANumberRow() {
        let large = floating(.iPadPro13M4)
        let fourRows = KeyboardHeightProvider.height(for: large, rowCount: 4, design: .iOS26)
        XCTAssertEqual(KeyboardHeightProvider.height(for: large, design: .iOS26), fourRows)
    }

    /// Layouts such as sjd's add a row of letters above the iPhone's three: the floating keyboard grows by a row of
    /// full-height keys, on the 13-inch iPad as elsewhere, rather than drawing a short number row or capping its
    /// height.
    func test_theFloatingKeyboard_growsByAFullRow_forAFiveRowLayoutWithoutANumberRow() {
        // Separate calls rather than an array of devices: the test target doesn't link DeviceKit.
        expectFloatingFiveRowHeight(floating(.iPadPro11M4), "11-inch iPad")
        expectFloatingFiveRowHeight(floating(.iPadPro13M4), "13-inch iPad")
        expectFloatingFiveRowHeight(floating(.iPadPro11M4, isLandscape: true), "11-inch iPad in landscape")
        for design in [KeyboardDesign.iOS26, .iOS18] {
            let keyArea = KeyboardHeightProvider.keyArea(for: floating(.iPadPro13M4), design: design)
            let layout = KeyRowLayout(metrics: keyArea, rowCount: 5, startsWithNumberRow: false,
                                      height: keyArea.height(rowCount: 5), scale: 2)
            XCTAssertFalse(layout.hasShortNumberRow, "\(design)")
            XCTAssertEqual(layout.keyHeights, Array(repeating: 38.5, count: 5), "\(design)")
        }
    }

    private func expectFloatingFiveRowHeight(_ device: DeviceContext, _ name: String) {
        for (design, fourRows) in [(KeyboardDesign.iOS26, 271.0), (.iOS18, 254.5)] {
            let fiveRows = KeyboardHeightProvider.height(for: device, rowCount: 5, startsWithNumberRow: false,
                                                         design: design)
            XCTAssertEqual(fiveRows, fourRows + 38.5 + 16, accuracy: 0.5, "\(name), \(design)")
        }
    }

    func test_theFloatingKeyboard_showsTheNormalMode() {
        XCTAssertEqual(KeyboardMode.shown(saved: .split, usesIPadLayout: floating(.iPadPro11M4).form.usesIPadLayout),
                       .normal)
    }

    /// Measured in dark mode on a 13-inch iPad: the system's floating keyboard lightens its long-press highlight about
    /// as much as the iPhone's does, half as much as the docked iPad keyboard.
    func test_theFloatingKeyboard_hasTheIPhoneColours_onEveryIPad() {
        for appearance in [UIUserInterfaceStyle.dark, .light] {
            func theme(_ device: Device, _ traits: UITraitCollection) -> Theme {
                let traits = UITraitCollection(traitsFrom: [traits, UITraitCollection(userInterfaceStyle: appearance)])
                return Theme.current(for: traits,
                                     device: DeviceContext(device: device, isLandscape: false, traitCollection: traits))
            }
            let floating = theme(.iPadPro13M4, padTraits(.compact))
            let iPhone = theme(.iPhone17, phoneTraits)
            let docked = theme(.iPadPro13M4, padTraits(.regular))
            XCTAssertEqual(floating.form, .floatingIPad)
            XCTAssertEqual(floating.longPressActiveColor, iPhone.longPressActiveColor, "\(appearance.rawValue)")
            XCTAssertEqual(floating.altKeyTextColor, iPhone.altKeyTextColor, "\(appearance.rawValue)")
            XCTAssertNotEqual(floating.altKeyTextColor, docked.altKeyTextColor, "\(appearance.rawValue)")
        }
    }
}
