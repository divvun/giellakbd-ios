import Foundation
import UIKit

// MARK: - Theme

struct Theme {
    /// The system keyboard this theme copies. `Theme.current` picks it for the running system, and everything else
    /// sized or drawn for one system keyboard, such as the keyboard's height, takes it from here.
    let design: KeyboardDesign

    /// Whether this theme copies the light or the dark system keyboard.
    let appearance: KeyboardAppearance

    /// Which of the system's keyboards this theme copies, from the device context it was made for. Views ask this
    /// rather than the device, so the keys match the theme they are drawn with.
    let form: KeyboardForm

    // Colors
    let regularKeyColor: UIColor
    let specialKeyColor: UIColor
    let popupColor: UIColor
    let backgroundColor: UIColor
    let textColor: UIColor
    let inactiveTextColor: UIColor
    let borderColor: UIColor
    let specialKeyBorderColor: UIColor
    let keyShadowColor: UIColor
    let shiftActiveColor: UIColor
    let shiftTintColor: UIColor
    let popupBorderColor: UIColor
    let activeColor: UIColor
    let activeTextColor: UIColor
    /// The highlight behind the long-press key under the finger, and its text.
    let longPressActiveColor: UIColor
    let longPressActiveTextColor: UIColor
    let altKeyTextColor: UIColor

    // Metrics
    let keyCornerRadius: CGFloat
    /// The corner radius of the iOS 18 popup, which is joined to its key.
    let popupCornerRadius: CGFloat
    /// How the bubble for a pressed key is drawn and placed.
    let popupStyle: PopupStyle
    /// The corner radius of the highlight behind the long-press key under the finger.
    var longpressHighlightCornerRadius: CGFloat {
        if case let .floating(metrics) = popupStyle { return metrics.longpressHighlightCornerRadius }
        return keyCornerRadius
    }
    let keyHorizontalMargin: CGFloat
    /// Key heights, the gap between rows and the space above and below them.
    let keyArea: KeyAreaMetrics

    // Fonts
    let lowerKeyFont: UIFont
    let capitalKeyFont: UIFont
    let modifierKeyFontSize: CGFloat
    let altKeyFontSize: CGFloat
    let altKeyFont: UIFont
    /// Font for both labels of the keys in a number row drawn shorter than the other rows, as on 13-inch iPads.
    let numberRowKeyFont: UIFont
    let popupLowerKeyFont: UIFont
    let popupCapitalKeyFont: UIFont
    let popupLongpressLowerKeyFont: UIFont
    let popupLongpressCapitalKeyFont: UIFont
    let bannerFont: UIFont

    // SF Symbols
    let sfSymbolConfiguration: UIImage.SymbolConfiguration
    /// Where special keys' symbols and text sit in a bottom corner, the left one on the left of the keyboard and the
    /// right one on the right, as on 11- and 13-inch iPads from iOS 26. `nil` centres them.
    let specialKeyLabelCorner: SpecialKeyLabelCorner?
    /// How the space bar shows which language the keyboard types, in its bottom right corner, as from iOS 26. `nil`
    /// shows the layout's word for space in the middle instead.
    let spaceBarLanguageLabel: SpaceBarLanguageLabel?

    // Banner
    let bannerBackgroundColor: UIColor
    let bannerSeparatorColor: UIColor
    /// Space between the banner's separators and its bottom edge, where they line up with the system keyboard's.
    /// `nil` centres them in the banner.
    let bannerSeparatorBottomInset: CGFloat?
    let bannerTextColor: UIColor
    let bannerHorizontalMargin: CGFloat
    let bannerHeight: CGFloat

    // Layout
    let altLabelTopAnchorConstant: CGFloat
    let altLabelBottomAnchorConstant: CGFloat
    let popupLongpressKeysPerRow: Int

    // MARK: - Static Factory Methods

    /// The theme for the running system. This is the main entry point for creating themes.
    /// - Parameters:
    ///   - traits: Decide whether the theme is light or dark, unless the text field asks for one.
    ///   - requested: The keyboard appearance the text field asks for.
    ///   - device: The context for the screen the keyboard is on, made with the same traits. The keyboard's form and
    ///     orientation-dependent sizes come from it, so pass `DeviceContext.current(in:traitCollection:)` with the
    ///     view the theme is for.
    static func current(for traits: UITraitCollection, requested: UIKeyboardAppearance = .default,
                        device: DeviceContext) -> Theme {
        ThemeFactory.make(appearance: KeyboardAppearance(traits, requested: requested), design: .current,
                          device: device)
    }
}

/// Where special keys' symbols and text sit in a bottom corner of the key.
struct SpecialKeyLabelCorner: Equatable {
    /// How far a symbol's drawn part is from the key's side and from its bottom.
    let inset: UIOffset
    /// How far text is from the key's side.
    let textInset: CGFloat
    /// How far text's baseline is above the key's bottom.
    let textBaseline: CGFloat
    /// The space SF Symbols leave around their drawn part at the theme's size, about the same for every symbol, at
    /// the side and at the bottom.
    let symbolPadding: UIOffset
    /// How much higher than `inset` puts them the system keyboard draws some symbols, by symbol name.
    var symbolRaise: [String: CGFloat] = [:]

    /// How far the image of the symbol named `name` is from the key's side and from its bottom.
    func symbolImageInset(named name: String) -> UIOffset {
        UIOffset(horizontal: inset.horizontal - symbolPadding.horizontal,
                 vertical: inset.vertical + (symbolRaise[name] ?? 0) - symbolPadding.vertical)
    }
}

/// How the space bar shows which language the keyboard types: a short grey label in its bottom right corner.
struct SpaceBarLanguageLabel: Equatable {
    let font: UIFont
    let color: UIColor
    /// How far the label's right side is from the key's.
    let trailingInset: CGFloat
    /// How far the label's baseline is above the key's bottom.
    let baseline: CGFloat
}

// MARK: - Keyboard Appearance

/// Whether the keyboard copies the system's light or dark keyboard.
enum KeyboardAppearance {
    case light
    case dark

    /// The appearance a text field asking for `requested` gets with these traits: the one it asks for, or the
    /// traits' interface style when it asks for the default. Callers can check for a light/dark switch cheaply,
    /// without building a theme. An unspecified style is light.
    ///
    /// The request comes first because the traits only follow it some of the time. iOS gives a keyboard in a field
    /// asking for a dark keyboard the dark style, but while the screen rotates it gives the system's style instead,
    /// from the start of the rotation to its end, and only then the dark style again. Measured on iOS 27.2.
    init(_ traits: UITraitCollection, requested: UIKeyboardAppearance = .default) {
        switch requested {
        case .dark:
            self = .dark
        case .light:
            self = .light
        default:
            self = traits.userInterfaceStyle == .dark ? .dark : .light
        }
    }
}

// MARK: - Keyboard Design

/// The system keyboard whose sizes, colours and keys the keyboard copies.
///
/// Ordered by release. Ask whether a design is from a release or later with `>=`, not `==`: a later release keeps
/// what it doesn't change, so `== .iOS26` would leave iOS 27 with the iOS 18 keyboard.
enum KeyboardDesign: Int, Comparable {
    /// The keyboard from iOS 18 and earlier: every version the app supports before iOS 26.
    case iOS18
    /// The keyboard from iOS 26, with its new look.
    case iOS26
    /// The keyboard from iOS 27: iOS 26's look and sizes, but iPhone apps on iPad have the docked iPad keyboard.
    /// Later versions use it until their keyboard is measured.
    case iOS27

    /// The design for the running system. The only place the keyboard checks the iOS version.
    static var current: KeyboardDesign {
        switch iOSVersion.majorVersion {
        case 27...:
            return .iOS27
        case 26:
            return .iOS26
        default:
            return .iOS18
        }
    }

    static func < (lhs: KeyboardDesign, rhs: KeyboardDesign) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

// MARK: - Popup Style

/// How the bubble for a pressed key, holding its magnified letter or long-press keys, is drawn and placed.
enum PopupStyle: Equatable {
    /// iOS 18: the bubble grows out of the key, joined to it by curves.
    case joinedToKey
    /// iOS 26: a rounded bubble floating just above the key, which stays in sight beneath it.
    case floating(FloatingPopupMetrics)
}

/// The sizes of a floating popup.
struct FloatingPopupMetrics: Equatable {
    /// The space between the bubble's bottom and the top of its key.
    let gapAboveKey: CGFloat
    let cornerRadius: CGFloat
    /// A magnified letter's bubble is `widthBeyondKey` wider than its key, and at least `minimumWidth` wide.
    let minimumWidth: CGFloat
    let widthBeyondKey: CGFloat
    /// A magnified letter's bubble height, when there's room for it above the key.
    let height: CGFloat
    /// The shortest a magnified letter's bubble gets where there isn't room above its key, as over the top row.
    let minimumHeight: CGFloat

    /// The panel of long-press keys: its corner radius and the space around its keys.
    let longpressCornerRadius: CGFloat
    let longpressPadding: UIEdgeInsets
    /// A long-press key is `longpressCellNarrowing` narrower than the space between the keyboard's keys, or
    /// `longpressCellWidth` wide whatever their spacing.
    let longpressCellNarrowing: CGFloat
    var longpressCellWidth: CGFloat?
    /// A long-press key's height in a single row, and in each of two rows.
    let longpressCellHeight: CGFloat
    let longpressStackedCellHeight: CGFloat
    let longpressHighlightCornerRadius: CGFloat

    /// The size of one long-press key, for a keyboard whose keys are `keyPitch` apart.
    func longpressCellSize(keyPitch: CGFloat, rowCount: Int) -> CGSize {
        CGSize(width: longpressCellWidth ?? keyPitch - longpressCellNarrowing,
               height: rowCount > 1 ? longpressStackedCellHeight : longpressCellHeight)
    }

    /// The system keyboard's, measured on 402 pt-wide iPhones running iOS 26 and 27: a letter's bubble is 65 pt tall
    /// and about 23.5 pt wider than its key in both orientations, 57.3 pt over a 33.5 pt-wide key in portrait and
    /// 89.7 pt over a 66.3 pt-wide key in landscape. Long-press keys are 37.5 pt apart in portrait and 70.2 pt in
    /// landscape, where the keys are 39.5 and 72.2 pt apart, and 47.7 pt tall in both.
    static let iPhone = FloatingPopupMetrics(
        gapAboveKey: 10.0 / 3.0,
        cornerRadius: 14.0,
        minimumWidth: 172.0 / 3.0,
        widthBeyondKey: 23.5,
        height: 65.0,
        // Room for the 37 pt letters' 43.6 pt line, descenders included, and 4 pt above and below.
        minimumHeight: 52.0,
        // Concentric with the highlights' 8 pt corners, 10 pt in from the panel's edges.
        longpressCornerRadius: 18.0,
        longpressPadding: UIEdgeInsets(top: 10.0, left: 9.0, bottom: 10.0, right: 9.0),
        longpressCellNarrowing: 2.0,
        longpressCellHeight: 143.0 / 3.0,
        // The system keyboard's two rows are as tall as its single one, 20 pt apart, and rise above the keyboard,
        // which an extension can't do. Stacked like this, they cover only the row above the key, as on iOS 18.
        longpressStackedCellHeight: 32.0,
        longpressHighlightCornerRadius: 8.0
    )

    /// The system keyboard's on an 11-inch iPad running iOS 26: no letter bubbles, and long-press keys 30.5 pt apart
    /// in portrait and 42.5 pt in landscape, where its keys are 65 and 93 pt apart, 53 pt tall, with 10 pt around them.
    /// Its panel is 3 pt above the key. The letter bubble's sizes are the iPhone's, as the iPad shows none.
    static func iPad(landscape: Bool) -> FloatingPopupMetrics { FloatingPopupMetrics(
        gapAboveKey: 3.0,
        cornerRadius: iPhone.cornerRadius,
        minimumWidth: iPhone.minimumWidth,
        widthBeyondKey: iPhone.widthBeyondKey,
        height: iPhone.height,
        minimumHeight: iPhone.minimumHeight,
        // Concentric with the highlights' 10 pt corners, 10 pt in from the panel's edges.
        longpressCornerRadius: 20.0,
        longpressPadding: UIEdgeInsets(top: 10.0, left: 10.0, bottom: 10.0, right: 10.0),
        longpressCellNarrowing: 0,
        longpressCellWidth: landscape ? 42.5 : 30.5,
        longpressCellHeight: 53.0,
        // The system keyboard's two rows are as tall as its single one, 19.5 pt apart, and rise above the keyboard,
        // which an extension can't do. Stacked in proportion to the iPhone's, over the top row they cover a little
        // over half its keys.
        longpressStackedCellHeight: 36.0,
        longpressHighlightCornerRadius: 10.0
    ) }
}

// MARK: - Theme Factory

struct ThemeFactory {
    static func make(appearance: KeyboardAppearance, design: KeyboardDesign, device: DeviceContext) -> Theme {
        let form = device.form
        let metrics = makeMetrics(for: device, form: form, design: design)
        let fonts = makeFonts(for: device, design: design)
        let colors = makeColors(appearance: appearance, design: design, form: form)

        return Theme(
            design: design,
            appearance: appearance,
            form: form,

            // Colors
            regularKeyColor: colors.regularKey,
            specialKeyColor: colors.specialKey,
            popupColor: colors.popup,
            backgroundColor: colors.background,
            textColor: colors.text,
            inactiveTextColor: colors.inactiveText,
            borderColor: colors.border,
            specialKeyBorderColor: colors.specialKeyBorder,
            keyShadowColor: colors.keyShadow,
            shiftActiveColor: colors.shiftActive,
            shiftTintColor: colors.shiftTint,
            popupBorderColor: colors.popupBorder,
            activeColor: colors.active,
            activeTextColor: colors.activeText,
            longPressActiveColor: colors.longPressActive,
            longPressActiveTextColor: colors.longPressActiveText,
            altKeyTextColor: colors.altKeyText,

            // Metrics
            keyCornerRadius: metrics.keyCornerRadius,
            popupCornerRadius: 12.0,
            popupStyle: metrics.popupStyle,
            keyHorizontalMargin: metrics.keyHorizontalMargin,
            keyArea: KeyboardHeightProvider.keyArea(for: device, design: design),

            // Fonts
            lowerKeyFont: fonts.lowerKey,
            capitalKeyFont: fonts.capitalKey,
            modifierKeyFontSize: fonts.modifierKeySize,
            altKeyFontSize: fonts.altKeySize,
            altKeyFont: fonts.altKey,
            numberRowKeyFont: fonts.numberRowKey,
            popupLowerKeyFont: fonts.popupLowerKey,
            popupCapitalKeyFont: fonts.popupCapitalKey,
            popupLongpressLowerKeyFont: fonts.longpressLowerKey,
            popupLongpressCapitalKeyFont: fonts.longpressCapitalKey,
            bannerFont: fonts.banner,

            // SF Symbols
            sfSymbolConfiguration: metrics.sfSymbolConfiguration,
            specialKeyLabelCorner: metrics.specialKeyLabelCorner,
            spaceBarLanguageLabel: spaceBarLanguageLabel(appearance: appearance, design: design, form: form),

            // Banner
            bannerBackgroundColor: colors.background,
            bannerSeparatorColor: colors.bannerSeparator,
            bannerSeparatorBottomInset: KeyboardHeightProvider.bannerSeparatorBottomInset(for: device, design: design),
            bannerTextColor: colors.bannerText,
            bannerHorizontalMargin: 16.0,
            bannerHeight: KeyboardHeightProvider.bannerHeight(for: device, design: design),

            // Layout
            altLabelTopAnchorConstant: metrics.altLabelTop,
            altLabelBottomAnchorConstant: metrics.altLabelBottom,
            popupLongpressKeysPerRow: metrics.popupLongpressKeysPerRow
        )
    }

    // MARK: - Metrics

    private struct Metrics {
        let keyCornerRadius: CGFloat
        let keyHorizontalMargin: CGFloat
        let altLabelTop: CGFloat
        let altLabelBottom: CGFloat
        let popupLongpressKeysPerRow: Int
        let sfSymbolConfiguration: UIImage.SymbolConfiguration
        let specialKeyLabelCorner: SpecialKeyLabelCorner?
        let popupStyle: PopupStyle
    }

    private static func makeMetrics(for device: DeviceContext, form: KeyboardForm,
                                    design: KeyboardDesign) -> Metrics {
        if case .iPad(let size) = form {
            return makeiPadMetrics(size: size, isLandscape: device.usesLandscapeSizes, design: design)
        } else {
            return makeiPhoneMetrics(for: device, form: form, design: design)
        }
    }

    private static func makeiPhoneMetrics(for device: DeviceContext, form: KeyboardForm,
                                          design: KeyboardDesign) -> Metrics {
        // iOS 26 has significantly larger corner radius for rounder keys. The floating iPad keyboard's narrower keys
        // are less round, about 8 pt, measured on an iPad Air 11-inch (M4).
        let keyCornerRadius: CGFloat = design == .iOS18 ? 5.0 : (form == .floatingIPad ? 8.0 : 10.0)

        let sfSymbolConfiguration = UIImage.SymbolConfiguration(
            pointSize: device.usesLandscapeSizes ? 19 : 20,
            weight: .regular
        )

        return Metrics(
            keyCornerRadius: keyCornerRadius,
            keyHorizontalMargin: 3.0,
            altLabelTop: 0.0,
            altLabelBottom: 0.0,
            popupLongpressKeysPerRow: 10,
            sfSymbolConfiguration: sfSymbolConfiguration,
            specialKeyLabelCorner: nil,
            popupStyle: design == .iOS18 ? .joinedToKey : .floating(.iPhone)
        )
    }

    /// Metrics for the iPad layout on an iPad of `size`.
    private static func makeiPadMetrics(size: IPadSize, isLandscape: Bool, design: KeyboardDesign) -> Metrics {
        let isLarge = size == .large

        let keyCornerRadius: CGFloat = {
            if design == .iOS18 {
                if isLandscape { return isLarge ? 7.0 : 6.0 }
                return 5.0
            } else {
                // iOS 26 style - significantly larger corner radius for rounder keys
                if isLandscape { return isLarge ? 12.0 : 11.0 }
                return 10.0
            }
        }()

        let keyHorizontalMargin: CGFloat = {
            if isLandscape { return isLarge ? 4.0 : 7.0 }
            return isLarge ? 3.0 : 5.0
        }()

        let altLabelTop: CGFloat = {
            if isLarge { return 3.0 } // More spacing from top edge
            return isLandscape ? 4.0 : 5.0
        }()

        let altLabelBottom: CGFloat = {
            if isLarge { return -3.0 } // More spacing from bottom
            return isLandscape ? -5.0 : -4.0
        }()

        return Metrics(
            keyCornerRadius: keyCornerRadius,
            keyHorizontalMargin: keyHorizontalMargin,
            altLabelTop: altLabelTop,
            altLabelBottom: altLabelBottom,
            // The system keyboard's iOS 26 long press shows up to 5 keys in a row.
            popupLongpressKeysPerRow: design == .iOS18 ? 4 : 5,
            sfSymbolConfiguration: UIImage.SymbolConfiguration(
                pointSize: iPadSymbolPointSize(size: size, isLandscape: isLandscape, design: design),
                weight: .light
            ),
            specialKeyLabelCorner: iPadSpecialKeyLabelCorner(size: size, design: design),
            // The iPad layout has no typing popups, only long-press ones.
            popupStyle: design == .iOS18 ? .joinedToKey : .floating(.iPad(landscape: isLandscape))
        )
    }

    /// Size of the special keys' symbols on iPad. From iOS 26, in portrait, they match the system keyboard's, measured
    /// on an iPad mini, an 11-inch and a 13-inch iPad. Landscape hasn't been measured.
    private static func iPadSymbolPointSize(size: IPadSize, isLandscape: Bool, design: KeyboardDesign) -> CGFloat {
        guard design >= .iOS26, !isLandscape else {
            return isLandscape ? 24 : 21
        }
        switch size {
        case .mini: return 24
        case .medium: return 23
        case .large: return 20.5
        }
    }

    /// From iOS 26, the system keyboard on 11- and 13-inch iPads puts special keys' symbols and text in a bottom
    /// corner. Measured in portrait; landscape hasn't been measured and uses the same insets. The iPad mini centres
    /// them, as earlier versions do. On 13-inch iPads the system keyboard draws the globe, return and dismiss symbols
    /// higher or lower than the others.
    private static func iPadSpecialKeyLabelCorner(size: IPadSize, design: KeyboardDesign) -> SpecialKeyLabelCorner? {
        guard design >= .iOS26, size != .mini else {
            return nil
        }
        return size == .large
            ? SpecialKeyLabelCorner(inset: UIOffset(horizontal: 14, vertical: 10), textInset: 13, textBaseline: 13.5,
                                    symbolPadding: UIOffset(horizontal: 2.25, vertical: 1.5),
                                    symbolRaise: ["globe": 1, "return": 2, "keyboard.chevron.compact.down": -3])
            : SpecialKeyLabelCorner(inset: UIOffset(horizontal: 7, vertical: 5), textInset: 7, textBaseline: 8,
                                    symbolPadding: UIOffset(horizontal: 2.5, vertical: 1.75))
    }

    /// From iOS 26 the system keyboard's space bar has no word on it, only a short grey label for the language in its
    /// bottom right corner, in a compressed font: 13 pt on iPhone and 15 pt on iPad, measured from its letters' size.
    /// Grey 204 on a white key in light mode; dark mode hasn't been measured.
    private static func spaceBarLanguageLabel(appearance: KeyboardAppearance, design: KeyboardDesign,
                                              form: KeyboardForm) -> SpaceBarLanguageLabel? {
        guard design >= .iOS26 else {
            return nil
        }
        let isPad = form.usesIPadLayout
        let size: CGFloat = isPad ? 15 : 13
        let font: UIFont
        if #available(iOS 16.0, *) {
            font = UIFont.systemFont(ofSize: size, weight: .regular, width: .compressed)
        } else {
            font = UIFont.systemFont(ofSize: size)
        }
        return SpaceBarLanguageLabel(
            font: font,
            color: appearance == .light ? UIColor(white: 0, alpha: 0.2) : UIColor(white: 1, alpha: 0.3),
            trailingInset: isPad ? 5.25 : 6,
            baseline: isPad ? 7 : 6.67
        )
    }

    // MARK: - Fonts

    private struct Fonts {
        let lowerKey: UIFont
        let capitalKey: UIFont
        let modifierKeySize: CGFloat
        let altKeySize: CGFloat
        let altKey: UIFont
        let numberRowKey: UIFont
        let popupLowerKey: UIFont
        let popupCapitalKey: UIFont
        let longpressLowerKey: UIFont
        let longpressCapitalKey: UIFont
        let banner: UIFont
    }

    private static func makeFonts(for device: DeviceContext, design: KeyboardDesign) -> Fonts {
        if case .iPad(let size) = device.form {
            let isLandscape = device.usesLandscapeSizes
            let altKeySize: CGFloat = isLandscape && size != .large ? 16.0 : 13.0
            let lowerKey = isLandscape
                ? UIFont.systemFont(ofSize: 29.0)
                : UIFont.systemFont(ofSize: 24.0, weight: .light)
            let capitalKey = isLandscape
                ? UIFont.systemFont(ofSize: 28.0)
                : UIFont.systemFont(ofSize: 22.0)

            return Fonts(
                lowerKey: lowerKey,
                capitalKey: capitalKey,
                // From iOS 26 the system keyboard's .?123 is smaller on 11-inch iPads in portrait.
                modifierKeySize: design >= .iOS26 && !isLandscape && size == .medium ? 15.0 : 17.0,
                altKeySize: altKeySize,
                altKey: UIFont.systemFont(ofSize: altKeySize),
                // The system keyboard's number row on 13-inch iPads, measured from its digits' cap height
                numberRowKey: UIFont.systemFont(ofSize: isLandscape ? 19.0 : 14.0),
                popupLowerKey: lowerKey.withSize(lowerKey.pointSize + 16.0),
                popupCapitalKey: capitalKey.withSize(capitalKey.pointSize + 16.0),
                longpressLowerKey: lowerKey,
                longpressCapitalKey: capitalKey,
                banner: UIFont.systemFont(ofSize: 17.0)
            )
        } else {
            let altKeySize: CGFloat = 13.0
            // iOS 26 draws the keys' letters smaller in landscape: an h or k 46 px tall at 3x, where ours at 25 pt
            // were 53 px, as they are in portrait, and an H or K 40 px, where ours at 22 pt were 46 px.
            let lowerKey = design == .iOS18
                ? UIFont.systemFont(ofSize: 25.0, weight: .light)
                : UIFont.systemFont(ofSize: device.usesLandscapeSizes ? 22.0 : 25.0)
            let capitalKey = UIFont.systemFont(ofSize: design >= .iOS26 && device.usesLandscapeSizes ? 19.0 : 22.0)

            // iOS 18 draws the popup letters in SF Pro Light, 16 pt larger than the keys' letters. iOS 26 draws them
            // in SF Compact Regular at about 37.6 pt, which apps can't use: these SF Pro sizes match its letters'
            // heights, though SF Pro's capitals are a little wider.
            let popupLowerKey = design == .iOS18
                ? UIFont.systemFont(ofSize: lowerKey.pointSize + 16.0, weight: .light)
                : UIFont.systemFont(ofSize: 37.0)
            let popupCapitalKey = design == .iOS18
                ? UIFont.systemFont(ofSize: capitalKey.pointSize + 16.0, weight: .light)
                : UIFont.systemFont(ofSize: 36.0)

            return Fonts(
                lowerKey: lowerKey,
                capitalKey: capitalKey,
                modifierKeySize: 16.0,
                altKeySize: altKeySize,
                altKey: UIFont.systemFont(ofSize: altKeySize),
                numberRowKey: UIFont.systemFont(ofSize: altKeySize),
                popupLowerKey: popupLowerKey,
                popupCapitalKey: popupCapitalKey,
                // iOS 26 draws long-press keys smaller than the keys, about 22 pt in portrait and landscape.
                longpressLowerKey: design == .iOS18 ? lowerKey : UIFont.systemFont(ofSize: 22.0),
                // Its capitals are about 21 pt: 44 px tall at 3x, where the keys' 22 pt capitals are 46 px.
                longpressCapitalKey: design == .iOS18 ? capitalKey : UIFont.systemFont(ofSize: 21.0),
                banner: UIFont.systemFont(ofSize: 17.0)
            )
        }
    }

    // MARK: - Colors

    private struct Colors {
        let regularKey: UIColor
        let specialKey: UIColor
        let popup: UIColor
        let background: UIColor
        let text: UIColor
        let inactiveText: UIColor
        let border: UIColor
        let specialKeyBorder: UIColor
        let keyShadow: UIColor
        let shiftActive: UIColor
        let shiftTint: UIColor
        let popupBorder: UIColor
        let active: UIColor
        let activeText: UIColor
        let longPressActive: UIColor
        let longPressActiveText: UIColor
        let altKeyText: UIColor
        let bannerSeparator: UIColor
        let bannerText: UIColor
    }

    private static let blueLegacy = UIColor(r: 31, g: 126, b: 249)

    private static func makeColors(appearance: KeyboardAppearance, design: KeyboardDesign,
                                   form: KeyboardForm) -> Colors {
        switch appearance {
        case .light: return makeLightColors(design: design, form: form)
        case .dark: return makeDarkColors(design: design, form: form)
        }
    }

    private static func makeDarkColors(design: KeyboardDesign, form: KeyboardForm) -> Colors {
        let keyShadow = design == .iOS18
            ? UIColor(r: 103, g: 106, b: 110, a: 0.5)
            : .clear

        // iOS 26: the system keyboard's keys let its backdrop show through, so they're lighter over light content.
        // Measured on iOS 27.2 over white, black and red pages, to within 1 level.
        let regularKey = design == .iOS18
            ? UIColor.lightGray.withAlphaComponent(0.4)
            : UIColor(r: 188, g: 188, b: 188, a: 0.234)

        // iOS 26: Special keys use same color as regular keys
        let specialKey = design == .iOS18
            ? UIColor.gray.withAlphaComponent(0.3)
            : regularKey
        
        // iOS 26: the popup is translucent like the keys, but more opaque, so it follows the backdrop as they do. The
        // system keyboard's is about 100 over a white page, where the keys are 87 and the background 55, and about 75
        // over a black one. Its popup hides the keys under it; ours does by masking them (see FloatingKeyPopup). The
        // iPad's long press is about the same: 73 over a black page's 30 background, where ours gives 82.
        let popup = design == .iOS18
            ? UIColor(r: 109, g: 109, b: 109)
            : UIColor(r: 188, g: 188, b: 188, a: 0.33)

        // iOS 26: a pressed key lightens, from 58 to 93 over a background of 28 in the system keyboard, so it lifts about
        // twice as far from the background as an unpressed key.
        let activeKeyColor = design == .iOS18
            ? blueLegacy
            : UIColor(r: 188, g: 188, b: 188, a: 0.5)

        // iOS 26: a faint, slightly blue lightening of the popup, (106, 106, 109) over the system keyboard's 97 panel
        // on a white page, with white text. The iPad layout's is about twice as light, 24 over its panel on a black
        // page. The floating keyboard's is the iPhone's: about 12 over its popup, on a 13-inch iPad.
        let longPressActive = design == .iOS18
            ? blueLegacy
            : UIColor(r: 188, g: 188, b: 220, a: form.usesIPadLayout ? 0.2 : 0.1)

        return Colors(
            regularKey: regularKey,
            specialKey: specialKey,
            popup: popup,
            background: .clear,
            text: .white,
            inactiveText: .lightGray,
            border: .clear,
            specialKeyBorder: .clear,
            keyShadow: keyShadow,
            shiftActive: specialKey,
            shiftTint: .white,
            popupBorder: .clear,
            active: activeKeyColor,
            activeText: .white,
            longPressActive: longPressActive,
            longPressActiveText: .white,
            altKeyText: form == .iPad(.large) ? UIColor.white : UIColor.lightGray,
            bannerSeparator: design == .iOS18 ? UIColor(r: 56, g: 56, b: 57) : UIColor(white: 1, alpha: 0.045),
            bannerText: UIColor(r: 233, g: 233, b: 233)
        )
    }

    private static func makeLightColors(design: KeyboardDesign, form: KeyboardForm) -> Colors {
        let keyShadow = design == .iOS18
            ? UIColor(r: 136, g: 138, b: 141)
            : .clear

        // iOS 26: the system keyboard's keys let its backdrop show through, as in dark mode, so they grey over a dark
        // page and tint over a coloured one: 253 over a white page's (223, 225, 229) background, (245, 245, 249) over a
        // black page's (190, 193, 196), and (253, 239, 243) over a red page's (243, 188, 193). Its blend isn't a plain
        // fill: matching both white and black would need a fill whiter than white. White at 88% gives 249, 246 and
        // (252, 245, 246).
        let regularKey = design == .iOS18 ? UIColor.white : UIColor(white: 1, alpha: 0.88)

        // iOS 26: Special keys look the same as regular keys
        let specialKeyColor = design == .iOS18
            ? UIColor(r: 171, g: 177, b: 186)
            : regularKey
        
        let popupBorder = design == .iOS18
            ? UIColor(hue: 0.595, saturation: 0.04, brightness: 0.65, alpha: 1.0)
            : .clear

        // iOS 26: the system keyboard's pressed key, a neutral 228 over a white page, a little lighter than its
        // background. Set 2 levels lighter, as ours draws about that much darker.
        let activeKeyColor = design == .iOS18
            ? blueLegacy
            : UIColor(r: 230, g: 230, b: 230)
        
        // iOS 26: the popup is translucent, as in dark mode, so it greys over a dark page. The system keyboard's blurs
        // what's behind it: where it's over the keyboard it's 253 over a white page and 243–251 over a black one, where
        // the keyboard's background behind ours is 223 and 190 (where it's over the page it's darker, about 215 over
        // black, but ours never covers the page). White at 85% gives 250 and 244, about as white as the keys. The iPad's
        // long press is the same, 253 over a white page.
        let popup = design >= .iOS26 ? UIColor(white: 1, alpha: 0.85) : .white

        // iOS 26 highlights the long-press key under the finger in light grey with black text: (226, 226, 229) over a
        // white page and 202 over a black one. A faint, slightly blue darkening of the translucent popup follows the
        // page as it does, giving about (226, 226, 229) and 218. The iPad's is the same over a white page.
        let longPressActive = design == .iOS18
            ? blueLegacy
            : UIColor(r: 0, g: 0, b: 30, a: 0.09)

        return Colors(
            regularKey: regularKey,
            specialKey: specialKeyColor,
            popup: popup,
            background: UIColor(r: 209, g: 212, b: 217, a: 0.0),
            text: .black,
            inactiveText: UIColor(white: 0.0, alpha: 0.3),
            border: .clear,
            specialKeyBorder: .clear,
            keyShadow: keyShadow,
            shiftActive: regularKey,
            shiftTint: .black,
            popupBorder: popupBorder,
            active: activeKeyColor,
            activeText: .white,
            longPressActive: longPressActive,
            longPressActiveText: design == .iOS18 ? .white : .black,
            altKeyText: form == .iPad(.large) ? UIColor.black : UIColor(white: 0.0, alpha: 0.3),
            // The system keyboard's separators: black at 6.6%, (211, 212, 217) over the keyboard's background
            bannerSeparator: design == .iOS18 ? UIColor(r: 188, g: 191, b: 195) : UIColor(white: 0, alpha: 0.066),
            bannerText: UIColor(r: 21, g: 21, b: 21)
        )
    }
}
