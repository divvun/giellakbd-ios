@testable import BaseKeyboard
import XCTest

final class FloatingKeyPopupTests: XCTestCase {
    private let iOS26Theme = ThemeFactory.make(appearance: .light, design: .iOS26,
                                               device: DeviceContext(device: .iPhone17Pro, isLandscape: false),
                                               traits: UITraitCollection(userInterfaceIdiom: .phone))
    private let phoneMetrics = FloatingPopupMetrics.iPhone
    /// A 402 pt-wide keyboard whose area reaches 47⅓ pt above the top row: the banner and the inset above the keys.
    private let area = CGRect(x: 0, y: -(118.0 / 3.0 + 8), width: 402, height: 270)

    private func key(x: CGFloat, y: CGFloat = 54, width: CGFloat = 33.5, height: CGFloat = 43) -> CGRect {
        CGRect(x: x, y: y, width: width, height: height)
    }

    private func frame(over key: CGRect, content: CGSize? = nil,
                       metrics: FloatingPopupMetrics? = nil) -> CGRect {
        FloatingPopupLayout.frame(over: key, within: area, contentSize: content, metrics: metrics ?? phoneMetrics)
    }

    // MARK: - Magnified letters

    func test_letter_isCentredJustAboveItsKey() {
        let g = key(x: 184.25)
        let sut = frame(over: g)
        XCTAssertEqual(sut.midX, g.midX, accuracy: 0.001)
        XCTAssertEqual(sut.maxY, g.minY - 10.0 / 3.0, accuracy: 0.001)
        XCTAssertEqual(sut.width, 172.0 / 3.0, accuracy: 0.001)
        XCTAssertEqual(sut.height, 65, accuracy: 0.001)
    }

    func test_letter_isWiderThanAWideKey() {
        // A landscape key, as on a 402 pt-wide iPhone, where the system keyboard's bubble is 89.7 × 65 pt.
        let sut = frame(over: key(x: 300, width: 66.3, height: 32))
        XCTAssertEqual(sut.width, 89.8, accuracy: 0.001)
        XCTAssertEqual(sut.height, 65, accuracy: 0.001)
    }

    func test_letter_staysInsideTheArea_atItsEdges() {
        XCTAssertEqual(frame(over: key(x: 3)).minX, 0)
        XCTAssertEqual(frame(over: key(x: 365.5)).maxX, 402)
    }

    func test_letter_shrinksToTheHeightItsDescendersNeed_overTheTopRow() {
        let q = key(x: 3, y: 0)
        let sut = frame(over: q)
        XCTAssertEqual(sut.height, 52, accuracy: 0.001)
        XCTAssertEqual(sut.minY, area.minY, accuracy: 0.001)
        XCTAssertEqual(sut.maxY - q.minY, 52 - 142.0 / 3.0, accuracy: 0.001, "covers only the top of the key")
    }

    func test_letter_shrinksWithoutCoveringTheKey_whenThereIsRoomForTheMinimum() {
        let roomy = CGRect(x: 0, y: -60, width: 402, height: 300)
        let q = key(x: 3, y: 0)
        let sut = FloatingPopupLayout.frame(over: q, within: roomy, contentSize: nil, metrics: phoneMetrics)
        XCTAssertEqual(sut.minY, roomy.minY, accuracy: 0.001)
        XCTAssertEqual(sut.maxY, q.minY - 10.0 / 3.0, accuracy: 0.001)
    }

    // MARK: - Long-press keys

    func test_longpressKeys_arePaddedAndCentredAboveTheKey() {
        let g = key(x: 184.25)
        let sut = frame(over: g, content: CGSize(width: 110, height: 48))
        XCTAssertEqual(sut.size, CGSize(width: 128, height: 68))
        XCTAssertEqual(sut.midX, g.midX, accuracy: 0.001)
        XCTAssertEqual(sut.maxY, g.minY - 10.0 / 3.0, accuracy: 0.001)
    }

    func test_longpressKeys_keepTheirSize_andCoverTheKey_whenThereIsNoRoomAbove() {
        let q = key(x: 3, y: 0)
        let sut = frame(over: q, content: CGSize(width: 110, height: 48))
        XCTAssertEqual(sut.height, 68)
        XCTAssertEqual(sut.minY, area.minY, accuracy: 0.001)
        XCTAssertGreaterThan(sut.maxY, q.minY)
    }

    func test_longpressKeys_putThePressedKeysOptionOverTheKey() {
        let g = key(x: 184.25)
        let sut = FloatingPopupLayout.frame(over: g, within: area, contentSize: CGSize(width: 112.5, height: 47.7),
                                            pressedKeyCentre: 18.75, metrics: phoneMetrics)
        XCTAssertEqual(sut.minX + phoneMetrics.longpressPadding.left + 18.75, g.midX, accuracy: 0.001)
    }

    func test_longpressKeys_putThePressedKeysOptionOverTheKey_untilTheyReachTheEdge() {
        let sut = FloatingPopupLayout.frame(over: key(x: 365.5), within: area, contentSize: CGSize(width: 112.5, height: 47.7),
                                            pressedKeyCentre: 18.75, metrics: phoneMetrics)
        XCTAssertEqual(sut.maxX, 402, accuracy: 0.001)
    }

    func test_longpressPanel_isTheSystemKeyboardsSize() {
        // The system keyboard's panel for g, ğ and ġ is 130.3 × 67.7 pt.
        let cell = phoneMetrics.longpressCellSize(keyPitch: 39.5, rowCount: 1)
        let sut = frame(over: key(x: 184.25), content: CGSize(width: cell.width * 3, height: cell.height))
        XCTAssertEqual(sut.width, 130.5, accuracy: 0.001)
        XCTAssertEqual(sut.height, 67.67, accuracy: 0.01)
    }

    func test_iPadLongpressPanel_isTheSystemKeyboardsSize() {
        // The system keyboard's panel for t, þ, ţ and ť is 111 × 73.5 pt, whatever its keys' spacing.
        let cell = FloatingPopupMetrics.iPad(landscape: false).longpressCellSize(keyPitch: 65, rowCount: 1)
        let sut = FloatingPopupLayout.frame(over: CGRect(x: 350, y: 200, width: 55, height: 55),
                                            within: CGRect(x: 0, y: 0, width: 820, height: 400),
                                            contentSize: CGSize(width: cell.width * 3, height: cell.height),
                                            metrics: .iPad(landscape: false))
        XCTAssertEqual(sut.width, 111.5, accuracy: 0.001)
        XCTAssertEqual(sut.height, 73)
        XCTAssertEqual(sut.maxY, 197)
        // And 42.5 pt apart in landscape.
        XCTAssertEqual(FloatingPopupMetrics.iPad(landscape: true).longpressCellSize(keyPitch: 93, rowCount: 1).width, 42.5)
    }

    func test_longpressRows_areStackedTightly_whenThereAreTwo() {
        XCTAssertEqual(phoneMetrics.longpressCellSize(keyPitch: 39.5, rowCount: 2), CGSize(width: 37.5, height: 32))
    }

    func test_longpressKeys_widerThanTheArea_fillIt() {
        let sut = frame(over: key(x: 184.25), content: CGSize(width: 500, height: 48))
        XCTAssertEqual(sut.minX, 0)
        XCTAssertEqual(sut.width, 402)
    }

    func test_twoRowsOfLongpressKeys_selectAKey_withTheFingerOnTheCentreOfThePressedKey() {
        // The keys are 64 pt tall, the panel's padding and gap reach 13⅓ pt below them, and the key's centre 21½ pt
        // further.
        let keyboard = UIView(frame: area)
        let cellSize = phoneMetrics.longpressCellSize(keyPitch: 39.5, rowCount: 2)
        let delegate = LongpressDelegateSpy(frameOfReference: keyboard.bounds, cellSize: cellSize) { keys in
            let panel = UIView(frame: CGRect(x: 100, y: 0, width: cellSize.width * 6, height: cellSize.height * 2))
            keyboard.addSubview(panel)
            panel.addSubview(keys)
            keys.fill(superview: panel)
        }
        let options = (0..<12).map { KeyDefinition(type: .input(key: String($0), alternate: nil)) }
        let sut = LongPressOverlayController(key: options[0], page: .normal, theme: iOS26Theme,
                                             rows: LongpressRows.split(options, perRow: 10))
        sut.delegate = delegate
        let finger = CGPoint(x: 100 + cellSize.width * 3, y: 64 + 10 + 10.0 / 3.0 + 21.5)

        sut.touchesBegan(finger)
        keyboard.layoutIfNeeded()
        sut.touchesEnded(finger)

        XCTAssertNotNil(delegate.selectedKey)
    }

    func test_aShorterRowOfLongpressKeys_isCentredOverTheLongerOne() {
        // As the system keyboard's are: ı ī ĩ į over ǐ î ì í ï, half a key in from each side.
        let keyboard = UIView(frame: area)
        let cellSize = CGSize(width: 30, height: 36)
        var keys: UICollectionView?
        let delegate = LongpressDelegateSpy(frameOfReference: keyboard.bounds, cellSize: cellSize) { view in
            let panel = UIView(frame: CGRect(x: 100, y: 0, width: cellSize.width * 5, height: cellSize.height * 2))
            keyboard.addSubview(panel)
            panel.addSubview(view)
            view.fill(superview: panel)
            keys = view as? UICollectionView
        }
        let options = (0..<9).map { KeyDefinition(type: .input(key: String($0), alternate: nil)) }
        let sut = LongPressOverlayController(key: options[0], page: .normal, theme: iOS26Theme,
                                             rows: [Array(options[5...]), Array(options[..<5])], pressedKeyColumn: 2)
        sut.delegate = delegate

        sut.touchesBegan(CGPoint(x: 175, y: 60))
        keyboard.layoutIfNeeded()
        keys?.layoutIfNeeded()

        let top = (0..<4).compactMap { keys?.layoutAttributesForItem(at: IndexPath(row: $0, section: 0))?.center.x }
        let bottom = (0..<5).compactMap { keys?.layoutAttributesForItem(at: IndexPath(row: $0, section: 1))?.center.x }
        XCTAssertEqual(top, [30, 60, 90, 120])
        XCTAssertEqual(bottom, [15, 45, 75, 105, 135])
    }

    // MARK: - Arranging long-press keys

    private func arrange(_ keys: [String], keyCentre: CGFloat, perRow: Int = 10) -> ([[String]], Int) {
        let result = LongpressRows.aroundKey(keys, perRow: perRow, keyCentre: keyCentre, area: 0...402,
                                             cellWidth: 37.5, sidePadding: 9)
        return (result.rows, result.pressedKeyColumn)
    }

    func test_arrangement_runsRight_fromAKeyLeftOfCentre() {
        let (rows, column) = arrange(["g", "ğ", "ġ"], keyCentre: 201)
        XCTAssertEqual(rows, [["g", "ğ", "ġ"]])
        XCTAssertEqual(column, 0)
    }

    func test_arrangement_runsLeft_fromAKeyRightOfCentre() {
        let (rows, column) = arrange(["l", "ł", "ļ", "ľ"], keyCentre: 359)
        XCTAssertEqual(rows, [["ľ", "ļ", "ł", "l"]])
        XCTAssertEqual(column, 3)
    }

    func test_arrangement_continuesOnTheOtherSide_whenTheKeysDontFit() {
        // As the system keyboard's e: seven alternates fit to its right, the other two go to its left.
        let (rows, column) = arrange(["e", "1", "2", "3", "4", "5", "6", "7", "8", "9"], keyCentre: 102.25)
        XCTAssertEqual(rows, [["9", "8", "e", "1", "2", "3", "4", "5", "6", "7"]])
        XCTAssertEqual(column, 2)
    }

    func test_arrangement_putsThePressedKeysRowAtTheBottom_whenThereAreTwo() {
        let keys = ["a", "1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "11"]
        let (rows, column) = arrange(keys, keyCentre: 43)
        XCTAssertEqual(rows, [["6", "7", "8", "9", "10", "11"], ["a", "1", "2", "3", "4", "5"]])
        XCTAssertEqual(column, 0)
    }

    func test_arrangement_mirrorsBothRows_fromAKeyRightOfCentre() {
        let keys = ["l", "1", "2", "3", "4", "5", "6", "7", "8", "9", "10"]
        let (rows, column) = arrange(keys, keyCentre: 359)
        XCTAssertEqual(rows, [["10", "9", "8", "7", "6"], ["5", "4", "3", "2", "1", "l"]])
        XCTAssertEqual(column, 5)
    }

    func test_iOS18Arrangement_splitsInOrder_topRowFirst() {
        XCTAssertEqual(LongpressRows.split(["a", "b", "c"], perRow: 10), [["a", "b", "c"]])
        XCTAssertEqual(LongpressRows.split(Array("abcde").map(String.init), perRow: 4), [["a", "b", "c"], ["d", "e"]])
    }

    // MARK: - Theme

    func test_theme_floatsPopupsOnIOS26_only() {
        let iPhone = DeviceContext(device: .iPhone17Pro, isLandscape: false)
        let iPhoneLandscape = DeviceContext(device: .iPhone17Pro, isLandscape: true)
        let iPad = DeviceContext(device: .iPadPro11M4, isLandscape: false)
        let phone = UITraitCollection(userInterfaceIdiom: .phone)
        let pad = UITraitCollection(userInterfaceIdiom: .pad)
        func style(_ design: KeyboardDesign, _ device: DeviceContext, _ traits: UITraitCollection) -> PopupStyle {
            ThemeFactory.make(appearance: .light, design: design, device: device, traits: traits).popupStyle
        }
        XCTAssertEqual(style(.iOS26, iPhone, phone), .floating(phoneMetrics))
        XCTAssertEqual(style(.iOS26, iPhoneLandscape, phone), .floating(phoneMetrics))
        XCTAssertEqual(style(.iOS18, iPhone, phone), .joinedToKey)
        XCTAssertEqual(style(.iOS26, iPad, pad), .floating(.iPad(landscape: false)))
        XCTAssertEqual(style(.iOS26, DeviceContext(device: .iPadPro11M4, isLandscape: true), pad),
                       .floating(.iPad(landscape: true)))
        XCTAssertEqual(style(.iOS18, iPad, pad), .joinedToKey)
    }

    func test_theme_styleLongpressKeysAsTheSystemKeyboard() {
        let iPhone = DeviceContext(device: .iPhone17Pro, isLandscape: false)
        let phone = UITraitCollection(userInterfaceIdiom: .phone)
        let iOS26 = ThemeFactory.make(appearance: .light, design: .iOS26, device: iPhone, traits: phone)
        XCTAssertEqual(iOS26.popupLongpressLowerKeyFont, UIFont.systemFont(ofSize: 22))
        XCTAssertEqual(iOS26.popupLongpressCapitalKeyFont, UIFont.systemFont(ofSize: 21))
        XCTAssertEqual(iOS26.longPressActiveColor, UIColor(r: 0, g: 0, b: 30, a: 0.09))
        XCTAssertEqual(iOS26.longPressActiveTextColor, .black)

        let iOS18 = ThemeFactory.make(appearance: .light, design: .iOS18, device: iPhone, traits: phone)
        XCTAssertEqual(iOS18.popupLongpressLowerKeyFont, iOS18.lowerKeyFont)
        XCTAssertEqual(iOS18.longPressActiveTextColor, .white)
    }
}

/// Puts long-press keys where `place` says and records the key chosen.
private final class LongpressDelegateSpy: LongPressOverlayDelegate {
    private let frameOfReference: CGRect
    private let cellSize: CGSize
    private let place: (UIView) -> Void
    private(set) var selectedKey: KeyDefinition?

    init(frameOfReference: CGRect, cellSize: CGSize, place: @escaping (UIView) -> Void) {
        self.frameOfReference = frameOfReference
        self.cellSize = cellSize
        self.place = place
    }

    func longpress(didCreateOverlayContentView contentView: UIView) { place(contentView) }
    func longpressDidCancel() {}
    func longpress(didSelectKey key: KeyDefinition) { selectedKey = key }
    func longpressFrameOfReference() -> CGRect { frameOfReference }
    func longpressKeySize() -> CGSize { cellSize }
}
