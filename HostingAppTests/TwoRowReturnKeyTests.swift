@testable import BaseKeyboard
import XCTest

/// The 13-inch iPad's ISO layouts end two rows in return keys, the lower one narrower. The system keyboard draws
/// them as one key that steps in below.
final class TwoRowReturnKeyTests: XCTestCase {
    private var window: UIWindow!
    private var sut: KeyboardView!
    private let traits = UITraitCollection(userInterfaceIdiom: .phone)

    override func setUpWithError() throws {
        try super.setUpWithError()
        window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.isHidden = false
    }

    override func tearDown() {
        sut?.removeFromSuperview()
        sut = nil
        window = nil
        super.tearDown()
    }

    // MARK: - Finding the rows

    func test_rowsEndingInReturnKeys_theLowerNarrower_makeOneKey() {
        let rows = [[input("q"), returnKey(1.0)], [input("a"), returnKey(0.75)], [input("z")]]
        XCTAssertEqual(TwoRowReturnKey.find(in: rows), TwoRowReturnKey(upperRow: 0))
    }

    func test_returnKeysAsWideAsEachOther_stayApart() {
        let rows = [[input("q"), returnKey(1.0)], [input("a"), returnKey(1.0)]]
        XCTAssertNil(TwoRowReturnKey.find(in: rows))
    }

    func test_aSingleReturnKey_staysAsItIs() {
        let rows = [[input("q"), input("w")], [input("a"), returnKey(2.0)], [input("z")]]
        XCTAssertNil(TwoRowReturnKey.find(in: rows))
    }

    func test_returnKeysNotAtTheEndsOfTheirRows_stayApart() {
        // As in split mode, where the rows end in spacers.
        let spacer = KeyDefinition(type: .spacer, size: CGSize(width: 0, height: 1))
        let rows = [[returnKey(1.0), spacer], [returnKey(0.75), spacer]]
        XCTAssertNil(TwoRowReturnKey.find(in: rows))
    }

    // MARK: - The shape

    func test_shape_coversBothParts_butNotTheSpaceLeftOfTheLowerOne() {
        let upper = CGRect(x: 0, y: 0, width: 100, height: 50)
        let lower = CGRect(x: 25, y: 60, width: 75, height: 50)
        let path = TwoRowReturnKey.path(upper: upper, lower: lower, cornerRadius: 8)
        let box = path.boundingBox
        XCTAssertEqual(box.minX, 0, accuracy: 0.001)
        XCTAssertEqual(box.minY, 0, accuracy: 0.001)
        XCTAssertEqual(box.maxX, 100, accuracy: 0.001)
        XCTAssertEqual(box.maxY, 110, accuracy: 0.001)
        XCTAssertTrue(path.contains(CGPoint(x: 50, y: 25)))
        XCTAssertTrue(path.contains(CGPoint(x: 60, y: 55)), "the gap between the rows is filled")
        XCTAssertTrue(path.contains(CGPoint(x: 60, y: 90)))
        XCTAssertFalse(path.contains(CGPoint(x: 10, y: 90)))
        XCTAssertFalse(path.contains(CGPoint(x: 1, y: 1)), "the corners are rounded")
    }

    func test_lowerKey_isBelowTheUpperCell_atItsRightEdge_insideItsMargins() {
        let lowerKey = TwoRowReturnKey.lowerKey(upperCell: CGSize(width: 100, height: 60),
                                                lowerCell: CGSize(width: 75, height: 64),
                                                lowerKeyMargins: UIEdgeInsets(top: 4, left: 3, bottom: 5, right: 9))
        XCTAssertEqual(lowerKey, CGRect(x: 28, y: 64, width: 63, height: 55))
    }

    // MARK: - In the keyboard

    func test_upperPart_drawsTheWholeKey_overBothRows() throws {
        try makeKeyboard()
        let upper = try XCTUnwrap(keyView(at: upperReturn))
        let lower = try XCTUnwrap(keyView(at: lowerReturn))
        let shape = try XCTUnwrap(upper.layer.sublayers?.compactMap { $0 as? CAShapeLayer }.first)
        let drawn = upper.layer.convert(try XCTUnwrap(shape.path).boundingBox, from: shape)
        let lowerKey = lower.contentView.convert(lower.contentView.bounds, to: upper)

        XCTAssertEqual(drawn.maxX, lowerKey.maxX, accuracy: 1)
        XCTAssertEqual(drawn.maxY, lowerKey.maxY, accuracy: 1)
        XCTAssertGreaterThan(drawn.width, lowerKey.width)
    }

    func test_lowerPart_drawsNothing_andIsHiddenFromVoiceOver() throws {
        try makeKeyboard()
        let lower = try XCTUnwrap(keyView(at: lowerReturn))
        XCTAssertTrue(lower.contentView.isHidden)
        XCTAssertFalse(lower.isAccessibilityElement)
    }

    func test_pressingEitherPart_pressesTheUpperPart() throws {
        try makeKeyboard()
        XCTAssertEqual(sut.drawnKeyIndexPath(for: lowerReturn), upperReturn)
        XCTAssertEqual(sut.drawnKeyIndexPath(for: upperReturn), upperReturn)
        XCTAssertEqual(sut.drawnKeyIndexPath(for: IndexPath(item: 0, section: 1)), IndexPath(item: 0, section: 1))
    }

    func test_pressingTheKey_highlightsTheWholeShape() throws {
        try makeKeyboard()
        let shape = try XCTUnwrap(keyView(at: upperReturn)?.layer.sublayers?.compactMap { $0 as? CAShapeLayer }.first)
        let before = shape.fillColor
        sut.activeKey = KeyboardView.ActiveKey(key: KeyDefinition(type: .returnkey(name: "return")),
                                               indexPath: sut.drawnKeyIndexPath(for: lowerReturn))
        XCTAssertNotEqual(shape.fillColor, before)
        sut.activeKey = nil
        XCTAssertEqual(shape.fillColor, before)
    }

    func test_key_showsTheReturnSymbol_evenWhereTheIOS18DesignLabelsReturnWithText() throws {
        try makeKeyboard(design: .iOS18)
        let upper = try XCTUnwrap(keyView(at: upperReturn))
        XCTAssertFalse(descendants(UIImageView.self, in: upper).filter { $0.image != nil }.isEmpty)
        XCTAssertTrue(descendants(UILabel.self, in: upper).allSatisfy { ($0.text ?? "").isEmpty })
    }

    // MARK: - Helpers

    /// Every view of type `T` inside `view`.
    private func descendants<T: UIView>(_: T.Type, in view: UIView) -> [T] {
        view.subviews.flatMap { (($0 as? T).map { [$0] } ?? []) + descendants(T.self, in: $0) }
    }

    private let upperReturn = IndexPath(item: 3, section: 0)
    private let lowerReturn = IndexPath(item: 3, section: 1)

    private func input(_ key: String) -> KeyDefinition {
        KeyDefinition(type: .input(key: key, alternate: nil))
    }

    private func returnKey(_ width: CGFloat) -> KeyDefinition {
        KeyDefinition(type: .returnkey(name: "return"), size: CGSize(width: width, height: 1))
    }

    private func makeKeyboard(design: KeyboardDesign? = nil) throws {
        let json = """
        {
            "name": "Test",
            "locale": "tt",
            "space": "space",
            "return": "return",
            "iphone": {
                "normal": [["q", "w", "e", {"id": "_return", "width": 1.0}],
                           ["a", "s", "d", {"id": "_return", "width": 0.75}],
                           ["_shift", "z", "x", "_backspace"]],
                "shifted": [["Q", "W", "E", {"id": "_return", "width": 1.0}],
                            ["A", "S", "D", {"id": "_return", "width": 0.75}],
                            ["_shift", "Z", "X", "_backspace"]]
            }
        }
        """
        let raw = try JSONDecoder().decode(RawKeyboardDefinition.self, from: Data(json.utf8))
        let definition = try KeyboardDefinition(fromRaw: raw, traits: traits, needsInputModeSwitchKey: false)
        let theme = design.map {
            ThemeFactory.make(appearance: .light, design: $0, device: DeviceContext(device: .iPhone17Pro, isLandscape: false),
                              traits: traits)
        } ?? Theme.current(for: traits, device: .current)
        sut = KeyboardView(definition: definition, theme: theme)
        sut.translatesAutoresizingMaskIntoConstraints = false
        window.addSubview(sut)
        NSLayoutConstraint.activate([
            sut.topAnchor.constraint(equalTo: window.topAnchor),
            sut.leftAnchor.constraint(equalTo: window.leftAnchor),
            sut.heightAnchor.constraint(equalToConstant: 216),
            sut.widthAnchor.constraint(equalToConstant: 390)
        ])
        window.layoutIfNeeded()
        collectionView.layoutIfNeeded()
    }

    private var collectionView: UICollectionView {
        sut.subviews.compactMap { $0 as? UICollectionView }.first!
    }

    private func keyView(at indexPath: IndexPath) -> KeyView? {
        let keyView = (collectionView.cellForItem(at: indexPath) as? KeyboardView.KeyCell)?.keyView
        keyView?.layoutIfNeeded()
        return keyView
    }
}
