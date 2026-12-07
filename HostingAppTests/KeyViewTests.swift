@testable import BaseKeyboard
import DeviceKit
import XCTest

final class KeyViewTests: XCTestCase {
    private let theme = Theme.current(for: UITraitCollection(traitsFrom: [
        UITraitCollection(userInterfaceIdiom: .phone),
        UITraitCollection(userInterfaceStyle: .light)
    ]), device: .current)
    private var window: UIWindow!
    private var heightConstraint: NSLayoutConstraint!

    override func setUp() {
        super.setUp()
        window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.isHidden = false
    }

    override func tearDown() {
        window = nil
        super.tearDown()
    }

    // MARK: - Key shape

    func test_regularKey_hasThemeBorderAndCorners() {
        let sut = makeKey(.input(key: "a", alternate: nil))
        assertShape(of: sut, borderColor: theme.borderColor)
    }

    func test_specialKey_hasSpecialKeyBorder() {
        let sut = makeKey(.backspace)
        assertShape(of: sut, borderColor: theme.specialKeyBorderColor)
    }

    func test_eachKindOfKey_hasItsShape() {
        let types: [KeyType] = [.input(key: "a", alternate: "1"), .spacebar(name: "space"), .returnkey(name: "return"),
                                .shift, .symbols, .keyboard, .comma, .fullStop, .spacer]
        for type in types {
            let sut = makeKey(type)
            assertShape(of: sut, borderColor: type.isSpecialKeyStyle ? theme.specialKeyBorderColor : theme.borderColor,
                        "\(type)")
        }
    }

    func test_afterResizing_keyKeepsItsShape() {
        let sut = makeKey(.input(key: "a", alternate: nil))
        heightConstraint.constant = 80
        layout(sut)
        assertShape(of: sut, borderColor: theme.borderColor)
    }

    func test_layout_doesNotResetTheShape() {
        // The shape never changes, so laying out again (on every resize or touch) shouldn't redo it.
        let sut = makeKey(.input(key: "a", alternate: nil))
        sut.contentView.layer.borderWidth = 5
        heightConstraint.constant = 80
        layout(sut)
        XCTAssertEqual(sut.contentView.layer.borderWidth, 5)
    }

    // MARK: - Swipe keys

    func test_swipeKey_altLabelStartsAtTheThemePosition() throws {
        let sut = makeKey(.input(key: "a", alternate: "1"))
        XCTAssertEqual(try XCTUnwrap(sut.swipeLayoutConstraint).constant, theme.altLabelTopAnchorConstant)
    }

    func test_swipeKey_altLabelMovesWithTheSwipe() throws {
        let sut = makeKey(.input(key: "a", alternate: "1"))
        sut.percentageAlternative = 0.5
        XCTAssertEqual(try XCTUnwrap(sut.swipeLayoutConstraint).constant,
                       theme.altLabelTopAnchorConstant + sut.frame.height / 6.5 * 0.5, accuracy: 0.001)
    }

    func test_swipeKey_midSwipe_altLabelFollowsTheKeysNewHeight() throws {
        let sut = makeKey(.input(key: "a", alternate: "1"))
        sut.percentageAlternative = 0.5
        heightConstraint.constant = 80
        layout(sut)
        XCTAssertEqual(sut.frame.height, 80)
        XCTAssertEqual(try XCTUnwrap(sut.swipeLayoutConstraint).constant,
                       theme.altLabelTopAnchorConstant + 80 / 6.5 * 0.5, accuracy: 0.001)
    }

    func test_swipeKey_midSwipe_labelsKeepTheirSwipeStyleAfterLayout() throws {
        let sut = makeKey(.input(key: "a", alternate: "1"))
        sut.percentageAlternative = 0.5
        let before = labelStyles(in: sut)
        heightConstraint.constant = 80
        layout(sut)
        XCTAssertEqual(labelStyles(in: sut), before)
        XCTAssertNotEqual(before, labelStyles(in: makeKey(.input(key: "a", alternate: "1"))),
                          "test assumes swiping changes the labels")
    }

    // MARK: - Number row

    func test_numberRowKey_usesTheNumberRowFont_forBothLabels() {
        let sut = makeKey(.input(key: "1", alternate: "!"), isNumberRow: true)
        let fonts = labels(in: sut).map(\.font)
        XCTAssertEqual(fonts.count, 2)
        XCTAssertEqual(fonts, [theme.numberRowKeyFont, theme.numberRowKeyFont])
    }

    func test_keyOutsideTheNumberRow_usesTheUsualFont() throws {
        XCTAssertNotEqual(theme.numberRowKeyFont, theme.lowerKeyFont, "test assumes the fonts differ")
        let sut = makeKey(.input(key: "1", alternate: "!"), isNumberRow: false)
        let label = try XCTUnwrap(labels(in: sut).first { $0.text == "1" })
        XCTAssertEqual(label.font, theme.lowerKeyFont)
    }

    // MARK: - Helpers

    private func makeKey(_ type: KeyType, isNumberRow: Bool = false) -> KeyView {
        let sut = KeyView(page: .normal, key: KeyDefinition(type: type), theme: theme,
                          traits: UITraitCollection(userInterfaceIdiom: .phone), isNumberRow: isNumberRow)
        sut.translatesAutoresizingMaskIntoConstraints = false
        window.addSubview(sut)
        heightConstraint = sut.heightAnchor.constraint(equalToConstant: 54)
        NSLayoutConstraint.activate([
            sut.topAnchor.constraint(equalTo: window.topAnchor),
            sut.leftAnchor.constraint(equalTo: window.leftAnchor),
            sut.widthAnchor.constraint(equalToConstant: 40),
            heightConstraint
        ])
        layout(sut)
        return sut
    }

    private func layout(_ sut: KeyView) {
        window.layoutIfNeeded()
        sut.layoutIfNeeded()
    }

    private func assertShape(of sut: KeyView, borderColor: UIColor, _ message: String = "",
                             file: StaticString = #filePath, line: UInt = #line) {
        let layer = sut.contentView.layer
        XCTAssertEqual(layer.borderWidth, 1, message, file: file, line: line)
        XCTAssertEqual(layer.borderColor, borderColor.cgColor, message, file: file, line: line)
        XCTAssertEqual(layer.cornerRadius, theme.keyCornerRadius, message, file: file, line: line)
        XCTAssertTrue(sut.contentView.clipsToBounds, message, file: file, line: line)
    }

    private func labelStyles(in sut: KeyView) -> [String] {
        labels(in: sut).map { "\($0.text ?? "") \($0.font.pointSize) \($0.textColor.description)" }
    }

    private func labels(in view: UIView) -> [UILabel] {
        view.subviews.flatMap { subview -> [UILabel] in
            (subview as? UILabel).map { [$0] } ?? labels(in: subview)
        }
        .sorted { ($0.text ?? "") < ($1.text ?? "") }
    }
}

/// From iOS 26, 11- and 13-inch iPads put special keys' symbols and text in the bottom corner on their side of the
/// keyboard. The iPad mini and earlier versions centre them.
final class KeyLabelCornerTests: XCTestCase {
    private let padTraits = UITraitCollection(userInterfaceIdiom: .pad)
    private var window: UIWindow!

    override func setUp() {
        super.setUp()
        window = UIWindow(frame: CGRect(x: 0, y: 0, width: 834, height: 1194))
        window.isHidden = false
    }

    override func tearDown() {
        window = nil
        super.tearDown()
    }

    func test_symbolOnTheLeft_isDrawnInTheBottomLeftCorner() throws {
        // The 11-inch iPad's symbols are 7 by 5 points from the corner, less 2.5 by 1.75 points of padding.
        let sut = makeKey(.shift, side: .left, theme: theme(DeviceContext(device: .iPadPro11M4, isLandscape: false)))
        let image = try symbolImageView(in: sut)
        XCTAssertEqual(image.view.contentMode, .bottomLeft)
        XCTAssertEqual(image.frame.minX - sut.contentView.frame.minX, 4.5, accuracy: Self.tolerance)
        XCTAssertEqual(sut.contentView.frame.maxY - image.frame.maxY, 3.25, accuracy: Self.tolerance)
    }

    func test_symbolOnTheRight_isDrawnInTheBottomRightCorner() throws {
        // The 13-inch iPad's symbols are 14 by 10 points from the corner, less 2.25 by 1.5 points of padding.
        let sut = makeKey(.backspace, side: .right,
                          theme: theme(DeviceContext(device: .iPadPro13M4, isLandscape: false)))
        let image = try symbolImageView(in: sut)
        XCTAssertEqual(image.view.contentMode, .bottomRight)
        XCTAssertEqual(sut.contentView.frame.maxX - image.frame.maxX, 11.75, accuracy: Self.tolerance)
        XCTAssertEqual(sut.contentView.frame.maxY - image.frame.maxY, 8.5, accuracy: Self.tolerance)
    }

    func test_someSymbols_areHigherOrLower_on13InchIPads() throws {
        let theme = theme(DeviceContext(device: .iPadPro13M4, isLandscape: false))
        let cases: [(String, KeyType, KeyView.Side, CGFloat)] = [
            ("globe", .keyboard, .left, 9.5),
            ("return", .returnkey(name: "return"), .right, 10.5),
            ("dismiss", .keyboardMode, .right, 5.5)
        ]
        for (name, type, side, bottom) in cases {
            let sut = makeKey(type, side: side, theme: theme)
            let image = try symbolImageView(in: sut)
            XCTAssertEqual(sut.contentView.frame.maxY - image.frame.maxY, bottom, accuracy: Self.tolerance, name)
        }
    }

    func test_text_isInTheBottomCorner_onItsBaseline() throws {
        let sut = makeKey(.symbols, side: .right, theme: theme(DeviceContext(device: .iPadPro11M4, isLandscape: false)))
        let label = try XCTUnwrap(descendants(UILabel.self, in: sut).first)
        let frame = label.convert(label.bounds, to: sut)
        let key = sut.contentView.frame
        XCTAssertEqual(label.textAlignment, .right)
        XCTAssertEqual(key.maxX - frame.maxX, 7, accuracy: Self.tolerance)
        XCTAssertEqual(key.maxY - (frame.minY + label.font.ascender), 8, accuracy: 0.5)
    }

    func test_symbols_areCentred_onTheIPadMini_beforeIOS26_andOnLetterKeys() throws {
        let cases: [(String, KeyType, Theme)] = [
            ("iPad mini", .shift, theme(DeviceContext(device: .iPadMini6, isLandscape: false))),
            ("before iOS 26", .shift, theme(DeviceContext(device: .iPadPro11M4, isLandscape: false), design: .iOS18))
        ]
        for (name, type, theme) in cases {
            let sut = makeKey(type, side: .left, theme: theme)
            let image = try XCTUnwrap(sut.imageView, name)
            let centre = image.convert(CGPoint(x: image.bounds.midX, y: image.bounds.midY), to: sut)
            XCTAssertEqual(centre.x, sut.contentView.frame.midX, accuracy: Self.tolerance, name)
            XCTAssertEqual(centre.y, sut.contentView.frame.midY, accuracy: Self.tolerance, name)
        }
        let letter = makeKey(.input(key: "a", alternate: nil), side: .left, theme: theme(DeviceContext(device: .iPadPro11M4, isLandscape: false)))
        let label = try XCTUnwrap(descendants(UILabel.self, in: letter).first)
        XCTAssertEqual(label.convert(label.bounds, to: letter).midX, letter.contentView.frame.midX, accuracy: Self.tolerance)
    }

    func test_spaceBar_showsItsLanguageInTheBottomRightCorner_fromIOS26() throws {
        let theme = theme(DeviceContext(device: .iPadPro11M4, isLandscape: false))
        let style = try XCTUnwrap(theme.spaceBarLanguageLabel)
        let sut = KeyView(page: .normal, key: KeyDefinition(type: .spacebar(name: "gaska")), theme: theme,
                          traits: padTraits, spaceBarLanguageLabel: "SE")
        sut.frame = CGRect(x: 0, y: 0, width: 300, height: 64)
        window.addSubview(sut)
        sut.layoutIfNeeded()

        let labels = descendants(UILabel.self, in: sut)
        XCTAssertEqual(labels.map(\.text), ["SE"])
        let label = try XCTUnwrap(labels.first)
        let frame = label.convert(label.bounds, to: sut)
        XCTAssertEqual(sut.contentView.frame.maxX - frame.maxX, style.trailingInset, accuracy: Self.tolerance)
        XCTAssertEqual(sut.contentView.frame.maxY - (frame.minY + label.font.ascender), style.baseline,
                       accuracy: Self.tolerance)
    }

    func test_spaceBar_showsTheLayoutsWordForSpace_beforeIOS26() {
        let theme = theme(DeviceContext(device: .iPadPro11M4, isLandscape: false), design: .iOS18)
        let sut = KeyView(page: .normal, key: KeyDefinition(type: .spacebar(name: "gaska")), theme: theme,
                          traits: padTraits, spaceBarLanguageLabel: "SE")
        XCTAssertEqual(descendants(UILabel.self, in: sut).map(\.text), ["gaska"])
    }

    // MARK: - Helpers

    /// Views are laid out on whole pixels, a third of a point at 3x.
    private static let tolerance: CGFloat = 0.34

    private func theme(_ device: DeviceContext, design: KeyboardDesign = .iOS26) -> Theme {
        ThemeFactory.make(appearance: .light, design: design, device: device, traits: padTraits)
    }

    private func makeKey(_ type: KeyType, side: KeyView.Side, theme: Theme, width: CGFloat = 120) -> KeyView {
        let sut = KeyView(page: .normal, key: KeyDefinition(type: type), theme: theme, traits: padTraits, side: side)
        sut.translatesAutoresizingMaskIntoConstraints = false
        window.addSubview(sut)
        NSLayoutConstraint.activate([
            sut.topAnchor.constraint(equalTo: window.topAnchor),
            sut.leftAnchor.constraint(equalTo: window.leftAnchor),
            sut.widthAnchor.constraint(equalToConstant: width),
            sut.heightAnchor.constraint(equalToConstant: 64)
        ])
        window.layoutIfNeeded()
        sut.layoutIfNeeded()
        return sut
    }

    /// The key's symbol image view, and its frame in the key view's coordinates.
    private func symbolImageView(in sut: KeyView) throws -> (view: UIImageView, frame: CGRect) {
        let imageView = try XCTUnwrap(sut.imageView)
        XCTAssertNotNil(imageView.image)
        return (imageView, imageView.convert(imageView.bounds, to: sut))
    }

    private func descendants<T: UIView>(_: T.Type, in view: UIView) -> [T] {
        view.subviews.flatMap { (($0 as? T).map { [$0] } ?? []) + descendants(T.self, in: $0) }
    }
}
