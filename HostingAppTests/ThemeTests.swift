@testable import BaseKeyboard
import DeviceKit
import XCTest

final class ThemeTests: XCTestCase {
    private let idioms: [UIUserInterfaceIdiom] = [.phone, .pad]
    private let styles: [UIUserInterfaceStyle] = [.unspecified, .light, .dark]

    func test_theme_hasTheAppearanceOfItsTraits() {
        for idiom in idioms {
            for style in styles {
                let traits = UITraitCollection(traitsFrom: [
                    UITraitCollection(userInterfaceIdiom: idiom),
                    UITraitCollection(userInterfaceStyle: style)
                ])
                XCTAssertEqual(
                    Theme.current(for: traits).appearance,
                    KeyboardAppearance(traits),
                    "idiom \(idiom.rawValue), style \(style.rawValue)"
                )
            }
        }
    }

    func test_appearance_isDarkOnlyForTheDarkStyle() {
        XCTAssertEqual(KeyboardAppearance(UITraitCollection(userInterfaceStyle: .dark)), .dark)
        XCTAssertEqual(KeyboardAppearance(UITraitCollection(userInterfaceStyle: .light)), .light)
        XCTAssertEqual(KeyboardAppearance(UITraitCollection(userInterfaceStyle: .unspecified)), .light)
    }

    func test_appearance_isTheOneTheTextFieldAsksFor_whateverTheStyle() {
        for style in styles {
            let traits = UITraitCollection(userInterfaceStyle: style)
            XCTAssertEqual(KeyboardAppearance(traits, requested: .dark), .dark, "style \(style.rawValue)")
            XCTAssertEqual(KeyboardAppearance(traits, requested: .light), .light, "style \(style.rawValue)")
            XCTAssertEqual(KeyboardAppearance(traits, requested: .default), KeyboardAppearance(traits),
                           "style \(style.rawValue)")
        }
    }

    func test_lightKeys_letTheBackdropThrough_onIOS26() {
        // As the system keyboard's do, greying over a dark page; the shift key when on looks like the others.
        for (device, idiom) in [(DeviceContext(device: .iPhone17Pro, isLandscape: false), UIUserInterfaceIdiom.phone),
                                (DeviceContext(device: .iPadPro11M4, isLandscape: false), .pad)] {
            let traits = UITraitCollection(userInterfaceIdiom: idiom)
            let iOS26 = ThemeFactory.make(appearance: .light, design: .iOS26, device: device.with(traits))
            XCTAssertEqual(iOS26.regularKeyColor, UIColor(white: 1, alpha: 0.88))
            XCTAssertEqual(iOS26.specialKeyColor, iOS26.regularKeyColor)
            XCTAssertEqual(iOS26.shiftActiveColor, iOS26.regularKeyColor)

            let iOS18 = ThemeFactory.make(appearance: .light, design: .iOS18, device: device.with(traits))
            XCTAssertEqual(iOS18.regularKeyColor, .white)
            XCTAssertEqual(iOS18.shiftActiveColor, .white)
        }
    }

    func test_darkBannerSeparators_showOverTheBackground_onIOS26() {
        // The system keyboard's are 62 over its 53 background, on a white page. A solid colour near the background's
        // vanished into it.
        let device = DeviceContext(device: .iPhone17Pro, isLandscape: false)
            .with(UITraitCollection(userInterfaceIdiom: .phone))
        let theme = ThemeFactory.make(appearance: .dark, design: .iOS26, device: device)
        var white: CGFloat = 0
        var alpha: CGFloat = 0
        XCTAssertTrue(theme.bannerSeparatorColor.getWhite(&white, alpha: &alpha))
        XCTAssertEqual(53 + (white * 255 - 53) * alpha, 62, accuracy: 0.5)
    }

    func test_keyLetters_areSmallerInLandscape_onIOS26IPhones() {
        func theme(_ design: KeyboardDesign, landscape: Bool) -> Theme {
            ThemeFactory.make(appearance: .light, design: design,
                              device: DeviceContext(device: .iPhone17Pro, isLandscape: landscape))
        }
        XCTAssertEqual(theme(.iOS26, landscape: false).lowerKeyFont.pointSize, 25)
        XCTAssertEqual(theme(.iOS26, landscape: true).lowerKeyFont.pointSize, 22)
        XCTAssertEqual(theme(.iOS18, landscape: true).lowerKeyFont.pointSize, 25)
        XCTAssertEqual(theme(.iOS26, landscape: false).capitalKeyFont.pointSize, 22)
        XCTAssertEqual(theme(.iOS26, landscape: true).capitalKeyFont.pointSize, 19)
        XCTAssertEqual(theme(.iOS18, landscape: true).capitalKeyFont.pointSize, 22)
    }

    func test_popupFonts_areTheSameInLightAndDark() {
        let cases: [(String, DeviceContext, UITraitCollection)] = [
            ("iPhone", DeviceContext(device: .iPhone17Pro, isLandscape: false), phoneTraits),
            ("iPad", DeviceContext(device: .iPadPro11M4, isLandscape: false), padTraits)
        ]
        for (name, device, traits) in cases {
            for design in [KeyboardDesign.iOS18, .iOS26] {
                let light = ThemeFactory.make(appearance: .light, design: design, device: device.with(traits))
                let dark = ThemeFactory.make(appearance: .dark, design: design, device: device.with(traits))
                XCTAssertEqual(light.popupLowerKeyFont, dark.popupLowerKeyFont, "\(name), \(design)")
                XCTAssertEqual(light.popupCapitalKeyFont, dark.popupCapitalKeyFont, "\(name), \(design)")
            }
        }
    }

    func test_popupFonts_matchTheSystemKeyboard_onIPhones() {
        let iPhone = DeviceContext(device: .iPhone17Pro, isLandscape: false)
        let iOS18 = ThemeFactory.make(appearance: .light, design: .iOS18, device: iPhone.with(phoneTraits))
        XCTAssertEqual(iOS18.popupLowerKeyFont, UIFont.systemFont(ofSize: 41, weight: .light))
        XCTAssertEqual(iOS18.popupCapitalKeyFont, UIFont.systemFont(ofSize: 38, weight: .light))
        let iOS26 = ThemeFactory.make(appearance: .light, design: .iOS26, device: iPhone.with(phoneTraits))
        XCTAssertEqual(iOS26.popupLowerKeyFont, UIFont.systemFont(ofSize: 37))
        XCTAssertEqual(iOS26.popupCapitalKeyFont, UIFont.systemFont(ofSize: 36))
    }

    /// iOS 27 only changes which keyboard iPhone apps on iPad have. Everywhere else its keyboard is iOS 26's, so a
    /// check for `design == .iOS26` that should be `>= .iOS26` shows up here.
    func test_iOS27_hasTheIOS26Theme_whereTheFormIsTheSame() {
        let cases: [(String, DeviceContext, UITraitCollection)] = [
            ("iPhone 17 Pro", DeviceContext(device: .iPhone17Pro, isLandscape: false), phoneTraits),
            ("iPhone 17 Pro, landscape", DeviceContext(device: .iPhone17Pro, isLandscape: true), phoneTraits),
            ("iPhone SE", DeviceContext(device: .iPhoneSE3, isLandscape: false), phoneTraits),
            ("iPad mini", DeviceContext(device: .iPadMini6, isLandscape: false), padTraits),
            ("11-inch iPad", DeviceContext(device: .iPadPro11M4, isLandscape: false), padTraits),
            ("11-inch iPad, landscape", DeviceContext(device: .iPadPro11M4, isLandscape: true), padTraits),
            ("13-inch iPad", DeviceContext(device: .iPadPro13M4, isLandscape: false), padTraits),
            ("floating", DeviceContext(device: .iPadPro11M4, isLandscape: false, form: .floatingIPad), padTraits)
        ]
        for appearance in [KeyboardAppearance.light, .dark] {
            for (name, context, traits) in cases {
                let device = context.form == .floatingIPad ? context : context.with(traits)
                let iOS26 = ThemeFactory.make(appearance: appearance, design: .iOS26, device: device)
                let iOS27 = ThemeFactory.make(appearance: appearance, design: .iOS27, device: device)
                XCTAssertEqual(Self.properties(of: iOS27), Self.properties(of: iOS26), "\(name), \(appearance)")
                XCTAssertEqual(iOS27.specialKeyLabelCorner, iOS26.specialKeyLabelCorner, "\(name), \(appearance)")
            }
        }
    }

    /// A theme's stored properties but its design, described so they can be compared: fonts by name and size, as a
    /// font's description holds its address. Leaves out the special key label corner, whose dictionary is described
    /// in no fixed order: compare it with `==`.
    private static func properties(of theme: Theme) -> [String] {
        Mirror(reflecting: theme).children.compactMap { child in
            guard let label = child.label, label != "design", label != "specialKeyLabelCorner" else {
                return nil
            }
            if let font = child.value as? UIFont {
                return "\(label): \(font.fontName) \(font.pointSize)"
            }
            return "\(label): \(String(describing: child.value))"
        }
    }

    // MARK: - Key area

    // The tests link DeviceKit's enum cases but not its type metadata, so they build DeviceContexts directly rather
    // than keeping arrays of devices.
    private let phoneTraits = UITraitCollection(userInterfaceIdiom: .phone)
    private let padTraits = UITraitCollection(userInterfaceIdiom: .pad)

    private func keyArea(_ context: DeviceContext, traits: UITraitCollection? = nil,
                         design: KeyboardDesign = .iOS26) -> KeyAreaMetrics {
        KeyboardHeightProvider.keyArea(for: traits.map { context.with($0, design: design) } ?? context, design: design)
    }

    private func height(_ context: DeviceContext, traits: UITraitCollection? = nil, rowCount: Int? = nil,
                        design: KeyboardDesign = .iOS26) -> CGFloat {
        KeyboardHeightProvider.height(for: traits.map { context.with($0, design: design) } ?? context,
                                      rowCount: rowCount, design: design)
    }

    private static let duoInner = CGSize(width: 669, height: 951)
    private static let duoOuter = CGSize(width: 466, height: 678)

    /// Devices whose system keyboard has been measured, in both orientations, with their screen's pixels per point.
    private var measuredDevices: [(String, DeviceContext, CGFloat)] {
        [false, true].flatMap { landscape -> [(String, DeviceContext, CGFloat)] in
            let duoInner = landscape ? CGSize(width: Self.duoInner.height, height: Self.duoInner.width) : Self.duoInner
            return [
                ("iPhone 17 Pro", DeviceContext(device: .iPhone17Pro, isLandscape: landscape), 3),
                ("iPhone 17 Pro Max", DeviceContext(device: .iPhone17ProMax, isLandscape: landscape), 3),
                ("iPhone Air", DeviceContext(device: .iPhoneAir, isLandscape: landscape), 3),
                ("iPhone 11", DeviceContext(device: .iPhone11, isLandscape: landscape,
                                            screenSize: landscape ? CGSize(width: 896, height: 414)
                                                                  : CGSize(width: 414, height: 896)), 2),
                ("iPhone Duo inner display", DeviceContext(device: .iPhoneDuo, isLandscape: landscape,
                                                           screenSize: duoInner), 3),
                ("iPad mini 6", DeviceContext(device: .iPadMini6, isLandscape: landscape), 2),
                ("iPad Pro 11 M4", DeviceContext(device: .iPadPro11M4, isLandscape: landscape), 2),
                ("iPad Pro 13 M4", DeviceContext(device: .iPadPro13M4, isLandscape: landscape), 2)
            ].map { ($0.0 + (landscape ? ", landscape" : ""), $0.1, $0.2) }
        }
    }

    func test_keyArea_matchesTheSystemKeyboard() {
        let iPhone = DeviceContext(device: .iPhone17Pro, isLandscape: false)
        XCTAssertEqual(keyArea(iPhone), KeyAreaMetrics(keyHeight: 43, rowGap: 11, topInset: 8, bottomInset: 0,
                                                     sideInset: 3.5))
        let largeIPhone = DeviceContext(device: .iPhone17ProMax, isLandscape: false)
        XCTAssertEqual(keyArea(largeIPhone), KeyAreaMetrics(keyHeight: 45, rowGap: 11, topInset: 8,
                                                          bottomInset: 7, sideInset: 3.5))
        let landscape = DeviceContext(device: .iPhone17Pro, isLandscape: true)
        XCTAssertEqual(keyArea(landscape), KeyAreaMetrics(keyHeight: 32, rowGap: 8, topInset: 6, bottomInset: 2,
                                                        sideInset: 1))
        let largeIPad = DeviceContext(device: .iPadPro13M4, isLandscape: false)
        XCTAssertEqual(keyArea(largeIPad).numberRowKeyHeight, 45.5)
        let homeButtonIPhone = DeviceContext(device: .iPhoneSE3, isLandscape: false)
        XCTAssertEqual(keyArea(homeButtonIPhone), KeyAreaMetrics(keyHeight: 42, rowGap: 12, topInset: 8,
                                                                 bottomInset: 4, sideInset: 3.5))
        let homeButtonIPhoneLandscape = DeviceContext(device: .iPhoneSE3, isLandscape: true)
        XCTAssertEqual(keyArea(homeButtonIPhoneLandscape).sideInset, 69)
        let duoOuter = DeviceContext(device: .iPhoneDuo, isLandscape: false, screenSize: Self.duoOuter)
        XCTAssertEqual(keyArea(duoOuter).keyHeight, 45)
    }

    func test_smallHomeButtonPhones_areThoseUnder5InchesWithAHomeButton() {
        XCTAssertTrue(DeviceContext(device: .iPhoneSE3, isLandscape: false).isSmallHomeButtonPhone)
        XCTAssertTrue(DeviceContext(device: .iPhone8, isLandscape: true).isSmallHomeButtonPhone)
        XCTAssertFalse(DeviceContext(device: .iPhone8Plus, isLandscape: false).isSmallHomeButtonPhone, "Plus model")
        XCTAssertFalse(DeviceContext(device: .iPhone17Pro, isLandscape: false).isSmallHomeButtonPhone, "no Home button")
        XCTAssertFalse(DeviceContext(device: .unknown("iPhone99,1"), isLandscape: false).isSmallHomeButtonPhone,
                       "unrecognised device")
    }

    func test_bannerHeight_putsTheTopOfTheKeyboardWhereTheSystemKeyboardsIs() {
        func banner(_ context: DeviceContext, traits: UITraitCollection? = nil,
                    design: KeyboardDesign = .iOS26) -> CGFloat {
            KeyboardHeightProvider.bannerHeight(for: traits.map { context.with($0, design: design) } ?? context,
                                                design: design)
        }
        let iPhone = DeviceContext(device: .iPhone17Pro, isLandscape: false)
        XCTAssertEqual(banner(iPhone), 39.33)
        XCTAssertEqual(banner(DeviceContext(device: .iPhone17ProMax, isLandscape: false)), 44.33)
        XCTAssertEqual(banner(DeviceContext(device: .iPhoneSE3, isLandscape: false)), 44.5)
        XCTAssertEqual(banner(DeviceContext(device: .iPhone17Pro, isLandscape: true)), 44)
        XCTAssertEqual(banner(DeviceContext(device: .iPhoneDuo, isLandscape: false, screenSize: Self.duoInner)), 38)
        XCTAssertEqual(banner(DeviceContext(device: .iPhoneDuo, isLandscape: false, screenSize: Self.duoOuter)), 44)

        // Unchanged on iPad, where the system shows its own suggestion bar above the keyboard, also in iPhone apps
        // from iOS 27, which have the iPad's keyboard; and in iPhone apps before iOS 27, before iOS 26 and on devices
        // that haven't been measured.
        let iPad = DeviceContext(device: .iPadPro11M4, isLandscape: false)
        XCTAssertEqual(banner(iPad), 55)
        XCTAssertEqual(banner(iPad, traits: phoneTraits, design: .iOS27), 55)
        XCTAssertEqual(banner(iPad, traits: phoneTraits), 48)
        XCTAssertEqual(banner(iPad, traits: phoneTraits, design: .iOS18), 48)
        XCTAssertEqual(banner(iPhone, design: .iOS18), 48)
        XCTAssertEqual(banner(DeviceContext(device: .iPhone8Plus, isLandscape: false)), 48)
    }

    func test_bannerHeight_isWholePixels() {
        let iPhone = DeviceContext(device: .iPhone11, isLandscape: false, screenSize: CGSize(width: 414, height: 896))
        for scale: CGFloat in [2, 3] {
            let traits = UITraitCollection(traitsFrom: [phoneTraits, UITraitCollection(displayScale: scale)])
            let sut = KeyboardHeightProvider.bannerHeight(for: iPhone.with(traits), design: .iOS26)
            XCTAssertEqual((sut * scale).rounded(), sut * scale, accuracy: 0.0001, "\(scale)x")
            XCTAssertEqual(sut, 44.33, accuracy: 0.5, "\(scale)x")
        }
    }

    func test_keyHeight_followsTheScreenWidth_onIPhones() {
        // iPhone 11 is a 6.1-inch iPhone like iPhone 17, but 414 pt wide, and its system keyboard has the taller keys.
        let iPhone11 = DeviceContext(device: .iPhone11, isLandscape: false, screenSize: CGSize(width: 414, height: 896))
        let iPhone17 = DeviceContext(device: .iPhone17, isLandscape: false, screenSize: CGSize(width: 402, height: 874))
        XCTAssertEqual(keyArea(iPhone11).keyHeight, 45)
        XCTAssertEqual(keyArea(iPhone17).keyHeight, 43)
    }

    func test_measuredKeyAreas_areWholePixels() {
        for (name, context, scale) in measuredDevices {
            let sut = keyArea(context)
            // Only the vertical sizes: key widths are shared out across each row, so they are fractional anyway.
            for value in [sut.keyHeight, sut.numberRowKeyHeight ?? 0, sut.rowGap, sut.topInset, sut.bottomInset] {
                XCTAssertEqual((value * scale).rounded(), value * scale, "\(name): \(value)")
            }
        }
    }

    func test_height_isTheBannerPlusTheKeyArea() {
        for (name, context, _) in measuredDevices {
            let banner = KeyboardHeightProvider.bannerHeight(for: context, design: .iOS26)
            let rows = context.isLargeIPad ? 5 : 4
            let keys = keyArea(context).height(rowCount: rows, startsWithNumberRow: context.isLargeIPad)
            XCTAssertEqual(height(context), banner + keys, name)
        }
    }

    func test_height_isUnchanged_onDevicesThatHaveNotBeenMeasured() {
        // iPhone apps on iPad only before iOS 27: from iOS 27 they have the iPad's keyboard, which has been measured.
        let cases: [(String, DeviceContext, UITraitCollection?)] = [
            ("iPhone 8 Plus", DeviceContext(device: .iPhone8Plus, isLandscape: false), nil),
            ("iPhone 8 Plus, landscape", DeviceContext(device: .iPhone8Plus, isLandscape: true), nil),
            ("iPhone app on iPad", DeviceContext(device: .iPadPro11M4, isLandscape: false), phoneTraits),
            ("unrecognised device", DeviceContext(device: .unknown("iPhone99,1"), isLandscape: false), nil)
        ]
        for (name, context, traits) in cases {
            XCTAssertEqual(height(context, traits: traits), height(context, traits: traits, design: .iOS18), name)
        }
    }

    func test_bannerSeparators_lineUpWithTheSystemKeyboards_onIPhones() {
        let iPhone = DeviceContext(device: .iPhone17Pro, isLandscape: false)
        let duoInner = DeviceContext(device: .iPhoneDuo, isLandscape: false, screenSize: Self.duoInner)
        let iPad = DeviceContext(device: .iPadPro11M4, isLandscape: false)
        let cases: [(String, DeviceContext, UITraitCollection, KeyboardDesign, CGFloat?)] = [
            ("iPhone 17 Pro", iPhone, phoneTraits, .iOS26, 7),
            ("iPhone Duo inner display", duoInner, phoneTraits, .iOS26, 7),
            // Before iOS 26, 15 pt above the top row, less its 6 pt inset in portrait and 3.5 pt in landscape.
            ("iPhone 17 Pro before iOS 26", iPhone, phoneTraits, .iOS18, 9),
            ("iPhone 17 Pro before iOS 26, landscape", DeviceContext(device: .iPhone17Pro, isLandscape: true),
             phoneTraits, .iOS18, 12),
            ("iPad", iPad, padTraits, .iOS26, nil),
            ("iPad before iOS 26", iPad, padTraits, .iOS18, nil),
            ("iPhone app on iPad", iPad, phoneTraits, .iOS27, nil),
            ("iPhone app on iPad before iOS 27", iPad, phoneTraits, .iOS26, nil),
            ("iPhone app on iPad before iOS 26", iPad, phoneTraits, .iOS18, nil),
            ("unrecognised device", DeviceContext(device: .unknown("iPhone99,1"), isLandscape: false), phoneTraits,
             .iOS26, nil)
        ]
        for (name, context, traits, design, expected) in cases {
            XCTAssertEqual(KeyboardHeightProvider.bannerSeparatorBottomInset(for: context.with(traits, design: design),
                                                                             design: design),
                           expected, name)
        }
    }

    func test_keyArea_beforeIOS26_hasTheKeyMarginAboveAndBelowTheRows() {
        let sut = keyArea(DeviceContext(device: .iPhone17Pro, isLandscape: false), design: .iOS18)
        XCTAssertEqual(sut.topInset, 6)
        XCTAssertEqual(sut.bottomInset, 6)
        XCTAssertEqual(sut.rowGap, 12)
        XCTAssertEqual(48 + sut.height(rowCount: 4), 262, accuracy: 0.001)
    }

    func test_iPadSymbols_matchTheSystemKeyboards_fromIOS26() {
        let cases: [(String, DeviceContext, KeyboardDesign, CGFloat)] = [
            ("iPad mini", DeviceContext(device: .iPadMini6, isLandscape: false), .iOS26, 24),
            ("11-inch iPad", DeviceContext(device: .iPadPro11M4, isLandscape: false), .iOS26, 23),
            ("13-inch iPad", DeviceContext(device: .iPadPro13M4, isLandscape: false), .iOS26, 20.5),
            ("13-inch iPad in landscape, not measured", DeviceContext(device: .iPadPro13M4, isLandscape: true), .iOS26, 24),
            ("13-inch iPad before iOS 26", DeviceContext(device: .iPadPro13M4, isLandscape: false), .iOS18, 21)
        ]
        for (name, context, design, pointSize) in cases {
            let theme = ThemeFactory.make(appearance: .light, design: design, device: context.with(padTraits))
            XCTAssertEqual(theme.sfSymbolConfiguration, UIImage.SymbolConfiguration(pointSize: pointSize, weight: .light),
                           name)
        }
    }

    func test_specialKeyLabels_goInABottomCorner_onLargerIPads_fromIOS26() {
        let cases: [(String, DeviceContext, UITraitCollection, KeyboardDesign, SpecialKeyLabelCorner?)] = [
            ("11-inch iPad", DeviceContext(device: .iPadPro11M4, isLandscape: false), padTraits, .iOS26,
             SpecialKeyLabelCorner(inset: UIOffset(horizontal: 7, vertical: 5), textInset: 7, textBaseline: 8,
                                   symbolPadding: UIOffset(horizontal: 2.5, vertical: 1.75))),
            ("13-inch iPad", DeviceContext(device: .iPadPro13M4, isLandscape: false), padTraits, .iOS26,
             SpecialKeyLabelCorner(inset: UIOffset(horizontal: 14, vertical: 10), textInset: 13, textBaseline: 13.5,
                                   symbolPadding: UIOffset(horizontal: 2.25, vertical: 1.5),
                                   symbolRaise: ["globe": 1, "return": 2, "keyboard.chevron.compact.down": -3])),
            ("iPad mini", DeviceContext(device: .iPadMini6, isLandscape: false), padTraits, .iOS26, nil),
            ("11-inch iPad before iOS 26", DeviceContext(device: .iPadPro11M4, isLandscape: false), padTraits, .iOS18,
             nil),
            ("iPhone", DeviceContext(device: .iPhone17Pro, isLandscape: false), phoneTraits, .iOS26, nil),
            // From iOS 27 an iPhone app on iPad has the iPad's keyboard; before, the iPhone's.
            ("iPhone app on iPad", DeviceContext(device: .iPadPro11M4, isLandscape: false), phoneTraits, .iOS27,
             SpecialKeyLabelCorner(inset: UIOffset(horizontal: 7, vertical: 5), textInset: 7, textBaseline: 8,
                                   symbolPadding: UIOffset(horizontal: 2.5, vertical: 1.75))),
            ("iPhone app on iPad before iOS 27", DeviceContext(device: .iPadPro11M4, isLandscape: false), phoneTraits,
             .iOS26, nil),
            ("iPhone app on iPad before iOS 26", DeviceContext(device: .iPadPro11M4, isLandscape: false), phoneTraits,
             .iOS18, nil)
        ]
        for (name, context, traits, design, expected) in cases {
            let theme = ThemeFactory.make(appearance: .light, design: design,
                                          device: context.with(traits, design: design))
            XCTAssertEqual(theme.specialKeyLabelCorner, expected, name)
        }
    }

    func test_iPadSpecialKeyText_matchesTheSystemKeyboards_fromIOS26() {
        let cases: [(String, DeviceContext, KeyboardDesign, CGFloat)] = [
            ("11-inch iPad", DeviceContext(device: .iPadPro11M4, isLandscape: false), .iOS26, 15),
            ("13-inch iPad", DeviceContext(device: .iPadPro13M4, isLandscape: false), .iOS26, 17),
            ("iPad mini", DeviceContext(device: .iPadMini6, isLandscape: false), .iOS26, 17),
            ("11-inch iPad in landscape", DeviceContext(device: .iPadPro11M4, isLandscape: true), .iOS26, 17),
            ("11-inch iPad before iOS 26", DeviceContext(device: .iPadPro11M4, isLandscape: false), .iOS18, 17)
        ]
        for (name, context, design, size) in cases {
            let theme = ThemeFactory.make(appearance: .light, design: design, device: context.with(padTraits))
            XCTAssertEqual(theme.modifierKeyFontSize, size, name)
        }
    }

    func test_spaceBarLanguageLabel_isCompressedAndGrey_fromIOS26() throws {
        let phone = ThemeFactory.make(appearance: .light, design: .iOS26,
                                      device: DeviceContext(device: .iPhone17Pro, isLandscape: false))
        let pad = ThemeFactory.make(appearance: .light, design: .iOS26,
                                    device: DeviceContext(device: .iPadPro13M4, isLandscape: false))
        XCTAssertEqual(try XCTUnwrap(phone.spaceBarLanguageLabel).font.pointSize, 13)
        XCTAssertEqual(try XCTUnwrap(pad.spaceBarLanguageLabel).font.pointSize, 15)
        XCTAssertEqual(phone.spaceBarLanguageLabel?.color, UIColor(white: 0, alpha: 0.2))

        let iOS18 = ThemeFactory.make(appearance: .light, design: .iOS18,
                                      device: DeviceContext(device: .iPhone17Pro, isLandscape: false))
        XCTAssertNil(iOS18.spaceBarLanguageLabel)
    }

    func test_extraRows_addOneRowEach() {
        let iPhone = DeviceContext(device: .iPhone17Pro, isLandscape: false)
        XCTAssertEqual(height(iPhone, rowCount: 5) - height(iPhone, rowCount: 4), 43 + 11)
        XCTAssertEqual(height(iPhone, rowCount: 4) - height(iPhone, rowCount: 3), 43 + 11)
        let largeIPad = DeviceContext(device: .iPadPro13M4, isLandscape: false)
        XCTAssertEqual(height(largeIPad, rowCount: 6) - height(largeIPad, rowCount: 5), 61 + 7)
    }

    func test_largeIPadLayoutsWithoutANumberRow_haveFullHeightRows() {
        let largeIPad = DeviceContext(device: .iPadPro13M4, isLandscape: false)
        let withNumberRow = KeyboardHeightProvider.height(for: largeIPad, rowCount: 5,
                                                          startsWithNumberRow: true, design: .iOS26)
        let withoutNumberRow = KeyboardHeightProvider.height(for: largeIPad, rowCount: 5,
                                                             startsWithNumberRow: false, design: .iOS26)
        XCTAssertEqual(withoutNumberRow - withNumberRow, 61 - 45.5)
    }

    func test_extraRows_stopGrowingTheKeyboard_onSmallIPadsInLandscape() {
        // Five full-height rows would cover most of the screen, so the keyboard is capped and the keys shrink to fit.
        let iPad = DeviceContext(device: .iPadMini6, isLandscape: true)
        let banner = KeyboardHeightProvider.bannerHeight(for: iPad, design: .iOS26)
        XCTAssertLessThan(height(iPad, rowCount: 5), banner + keyArea(iPad).height(rowCount: 5))
        XCTAssertGreaterThan(height(iPad, rowCount: 5), height(iPad, rowCount: 4))
    }
}

extension Theme {
    /// The theme for the running system, on the main screen, for a keyboard shown with `traits`.
    static func current(for traits: UITraitCollection) -> Theme {
        current(for: traits, device: .current(in: nil, traitCollection: traits))
    }
}

extension DeviceContext {
    /// The device's own docked keyboard: the iPad layout on iPad, the iPhone's on iPhone.
    init(device: Device, isLandscape: Bool, screenSize: CGSize = .zero) {
        self.init(device: device, isLandscape: isLandscape, screenSize: screenSize,
                  form: device.iPadSize.map(KeyboardForm.iPad) ?? .iPhone)
    }

    /// A keyboard shown on `device` with `traitCollection`, on the running system.
    init(device: Device, isLandscape: Bool, screenSize: CGSize = .zero, traitCollection: UITraitCollection) {
        self.init(device: device, isLandscape: isLandscape, screenSize: screenSize, traitCollection: traitCollection,
                  design: .current)
    }

    /// The same device and screen, for a keyboard shown with `traits`, such as an iPhone app's on an iPad, on a system
    /// with `design`.
    func with(_ traits: UITraitCollection, design: KeyboardDesign = .current) -> DeviceContext {
        DeviceContext(device: device, isLandscape: isLandscape, screenSize: screenSize, traitCollection: traits,
                      design: design)
    }
}
