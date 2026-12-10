import UIKit

protocol LongPressOverlayDelegate: AnyObject {
    func longpress(didCreateOverlayContentView contentView: UIView)
    func longpressDidCancel()
    func longpress(didSelectKey key: KeyDefinition)

    func longpressFrameOfReference() -> CGRect
    func longpressKeySize() -> CGSize
}

protocol LongPressCursorMovementDelegate: AnyObject {
    func longpress(movedCursor: Int)
    func longpressDidCancel()
}

protocol LongPressBehaviorProvider {
    func touchesBegan(_ point: CGPoint)
    func touchesMoved(_ point: CGPoint)
    func touchesEnded(_ point: CGPoint)
}

final class LongPressCursorMovementController: NSObject, LongPressBehaviorProvider {
    public weak var delegate: LongPressCursorMovementDelegate?

    private var baselinePoint: CGPoint?
    let delta: CGFloat = 20.0

    public func touchesBegan(_ point: CGPoint) {
        if baselinePoint == nil {
            baselinePoint = point
        }
        pointUpdated(point)
    }

    public func touchesMoved(_ point: CGPoint) {
        if baselinePoint == nil {
            baselinePoint = point
        }
        pointUpdated(point)
    }

    public func touchesEnded(_ point: CGPoint) {
        pointUpdated(point)
        delegate?.longpressDidCancel()
    }

    private func pointUpdated(_ point: CGPoint) {
        guard let baselinePoint = baselinePoint else { return }

        let diff = point.x - baselinePoint.x
        if abs(diff) > delta {
            let cursorMovement = Int((diff / delta).rounded(.towardZero))
            delegate?.longpress(movedCursor: cursorMovement)
            self.baselinePoint = CGPoint(x: baselinePoint.x + (delta * CGFloat(cursorMovement)), y: baselinePoint.y)
        }
    }
}

// swiftlint:disable all
class LongPressOverlayController: NSObject,
    LongPressBehaviorProvider,
    UICollectionViewDelegate,
    UICollectionViewDataSource,
    UICollectionViewDelegateFlowLayout
{
// swiftlint:enable all
    class LongpressCollectionView: UICollectionView {}

    private let deadZone: CGFloat = 20.0

    private let key: KeyDefinition
    private let theme: Theme
    /// The keys to choose from, top row first.
    let rows: [[KeyDefinition]]
    /// Where the pressed key's own option is in the bottom row, for popups that put it over the key.
    let pressedKeyColumn: Int?
    /// Where the keys are, for keys arranged around the pressed key. Found on the first touch.
    private struct KeyPositions {
        /// What to add to the finger's position so it starts on the pressed key's option.
        let touchOffset: CGPoint
        /// Each row's vertical centre, top row first, as in `rows`.
        let rowCentres: [CGFloat]
        /// Each key's horizontal centre, row by row, as in `rows`.
        let keyCentres: [[CGFloat]]
    }
    private var keyPositions: KeyPositions?

    private var baselinePoint: CGPoint?
    private var collectionView: UICollectionView?

    private let reuseIdentifier = "longpressCell"

    private var selectedKey: KeyDefinition? {
        didSet {
            if selectedKey?.type != oldValue?.type {
                collectionView?.reloadData()
            }
        }
    }

    weak var delegate: LongPressOverlayDelegate?
    private let labelFont: UIFont

    init(key: KeyDefinition, page: KeyboardPage, theme: Theme, rows: [[KeyDefinition]],
         pressedKeyColumn: Int? = nil) {
        self.key = key
        self.theme = theme
        self.rows = rows
        self.pressedKeyColumn = pressedKeyColumn
        switch page {
        case .normal:
            labelFont = theme.popupLongpressLowerKeyFont
        default:
            labelFont = theme.popupLongpressCapitalKeyFont
        }
    }

    private func setup() {
        collectionView = LongpressCollectionView(frame: .zero, collectionViewLayout: UICollectionViewFlowLayout())
        collectionView?.register(LongpressKeyCell.self, forCellWithReuseIdentifier: reuseIdentifier)
        collectionView?.translatesAutoresizingMaskIntoConstraints = false
        collectionView?.delegate = self
        collectionView?.dataSource = self
        collectionView?.backgroundColor = .clear
        collectionView?.hideEdgeEffects()

        if let delegate = self.delegate {
            delegate.longpress(didCreateOverlayContentView: collectionView!)
        }
    }

    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public func touchesBegan(_ point: CGPoint) {
        if baselinePoint == nil {
            baselinePoint = point
            setup()
        }
        pointUpdated(point)
    }

    public func touchesMoved(_ point: CGPoint) {
        if baselinePoint == nil {
            baselinePoint = point
            setup()
        }
        pointUpdated(point)
    }

    public func touchesEnded(_ point: CGPoint) {
        pointUpdated(point)

        if let selectedKey = self.selectedKey {
            delegate?.longpress(didSelectKey: selectedKey)
        } else {
            delegate?.longpressDidCancel()
        }
    }

    private func longPressTouchPoint(at point: CGPoint,
                                     cellSize: CGSize,
                                     view collectionView: UICollectionView,
                                     parentView: UIView) -> CGPoint {
        // Calculate the long press finger position relative to the long press popup
        // This function returns a point that remains inside the popover.
        // This way a long press key can remain selected even if the
        // user drags past the popover

        // This function returns a point that lies within the collection view's bounds.
        // It is used for keeping a letter selected in the popup even after a user's
        // touch point falls outside of the collectionView.
        func pointInCollectionView(with point: CGPoint) -> CGPoint {
            let bounds = collectionView.bounds
            let halfWidth = cellSize.width / 2.0
            let halfHeight = cellSize.height / 2.0
            let heightOffset: CGFloat = theme.form.usesIPadLayout ? 0 : -halfHeight

            var x = point.x
            let minX = bounds.minX
            let maxX = bounds.maxX

            if x <= minX {
                x = minX + halfWidth
            } else if x >= maxX {
                x = maxX - halfWidth
            }

            var y = point.y + heightOffset
            let minY = collectionView.bounds.minY
            let maxY = collectionView.bounds.maxY

            if y <= minY {
                y = minY + halfHeight
            } else if y >= maxY {
                y = maxY - halfHeight
            }

            return CGPoint(x: x, y: y)
        }

        // Define a box in which touches cause selection in the long press popup.
        // Touches outside of this box will deselect keys in the popup.
        var selectionBox: CGRect = collectionView.frame.insetBy(dx: -cellSize.width, dy: -cellSize.height)
        if case let .floating(metrics) = theme.popupStyle {
            // A floating popup's keys sit above the pressed key, and two rows of them are shorter than one. Reach as far
            // below them as one row's, so the finger still selects a key from where it is on the pressed key.
            selectionBox.size.height += max(0, metrics.longpressCellHeight - cellSize.height)
        }

        let convertedPoint = parentView.convert(point, to: collectionView)
        if selectionBox.contains(convertedPoint) {
            // The touch was inside the selection box. Convert it to a point inside the collection view so a key is selected.
            return pointInCollectionView(with: convertedPoint)
        }

        // The point is outside the selection allowance box. Return what we got.
        return point
    }

    private func pointUpdated(_ point: CGPoint) {
        let cellSize = delegate?.longpressKeySize() ?? CGSize(width: 20, height: 30.0)
        let bigFrame = delegate!.longpressFrameOfReference()
        var superView: UIView? = collectionView

        repeat {
            superView = superView?.superview
        } while superView?.bounds != bigFrame && superView != nil

        guard let wholeView = superView else { return }
        guard let collectionView = self.collectionView else { return }

        if let pressedKeyColumn = pressedKeyColumn {
            let touch = wholeView.convert(point, to: collectionView)
            selectedKey = nearestKey(to: touch, pressedKeyColumn: pressedKeyColumn, cellSize: cellSize,
                                     in: collectionView)
            return
        }

        let point = longPressTouchPoint(at: point, cellSize: cellSize, view: collectionView, parentView: wholeView)

        if let indexPath = collectionView.indexPathForItem(at: point) {
            selectedKey = rows[indexPath.section][indexPath.row]
        } else {
            selectedKey = nil

            // TODO: Logic for canceling it
//            if false {
//                delegate?.longpressDidCancel()
//            }
        }
    }

    /// The key nearest the finger, for keys arranged around the pressed key. The finger starts on the pressed key's
    /// option, and the nearest key stays selected while it's within a key's size of them.
    private func nearestKey(to touch: CGPoint, pressedKeyColumn: Int, cellSize: CGSize,
                            in collectionView: UICollectionView) -> KeyDefinition? {
        // The keys don't move while the popup is up, so find them once.
        let positions = keyPositions
            ?? makeKeyPositions(firstTouch: touch, pressedKeyColumn: pressedKeyColumn, in: collectionView)
        keyPositions = positions

        let point = CGPoint(x: touch.x + positions.touchOffset.x, y: touch.y + positions.touchOffset.y)
        let reach = collectionView.bounds.insetBy(dx: -cellSize.width, dy: -cellSize.height)
        guard reach.contains(point) else { return nil }

        let row = indexOfNearest(to: point.y, in: positions.rowCentres)
        let column = indexOfNearest(to: point.x, in: positions.keyCentres[row])
        return rows[row][column]
    }

    private func makeKeyPositions(firstTouch: CGPoint, pressedKeyColumn: Int,
                                  in collectionView: UICollectionView) -> KeyPositions {
        // The popup has only just been shown, so lay it out first: without that the keys have no positions yet.
        collectionView.superview?.layoutIfNeeded()
        collectionView.layoutIfNeeded()

        func centre(row: Int, column: Int) -> CGPoint {
            let indexPath = IndexPath(row: column, section: row)
            return collectionView.layoutAttributesForItem(at: indexPath)?.center ?? .zero
        }
        let rowCentres = rows.indices.map { centre(row: $0, column: 0).y }
        let keyCentres = rows.indices.map { row in rows[row].indices.map { centre(row: row, column: $0).x } }

        let pressedKey = centre(row: rows.count - 1, column: pressedKeyColumn)
        let offset = CGPoint(x: pressedKey.x - firstTouch.x, y: pressedKey.y - firstTouch.y)
        return KeyPositions(touchOffset: offset, rowCentres: rowCentres, keyCentres: keyCentres)
    }

    /// The index of the value in `values` nearest `target`.
    private func indexOfNearest(to target: CGFloat, in values: [CGFloat]) -> Int {
        return values.indices.min { abs(values[$0] - target) < abs(values[$1] - target) } ?? 0
    }

    func numberOfSections(in _: UICollectionView) -> Int {
        return rows.count
    }

    func collectionView(_: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return rows[section].count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: reuseIdentifier,
                                                            for: indexPath) as? LongpressKeyCell else {
            fatalError("Unable to cast to LongpressKeyCell")
        }
        cell.configure(theme: theme)
        let key = rows[indexPath.section][indexPath.row]

        cell.label.font = labelFont

        func setupKeyboardModeCell(imageName: String) {
            // The images come only in iPhone and iPad variants, and an iPhone app's keyboard on iPad has traits that
            // match neither, which left the cells blank. Pick the variant by the keyboard's form, as the menu's keys
            // are, keeping the view's other traits, such as its scale.
            let idiom = UITraitCollection(userInterfaceIdiom: theme.form.usesIPadLayout ? .pad : .phone)
            let traits = UITraitCollection(traitsFrom: [collectionView.traitCollection, idiom])
            cell.imageView.image = UIImage(named: imageName, in: Bundle.top, compatibleWith: traits)
                ?? UIImage(named: imageName, in: Bundle.top, compatibleWith: nil)
        }

        // SF Symbols doesn't provide a split keyboard icon. Use our own images.
        if case let .input(string, _) = key.type {
            cell.label.text = string
            cell.imageView.image = nil
        } else if case .normalKeyboard = key.type {
            setupKeyboardModeCell(imageName: "keyboard-mode-normal")
        } else if case .splitKeyboard = key.type {
            setupKeyboardModeCell(imageName: "keyboard-mode-split")
        } else if case .sideKeyboardLeft = key.type {
            setupKeyboardModeCell(imageName: "keyboard-mode-left")
        } else if case .sideKeyboardRight = key.type {
            setupKeyboardModeCell(imageName: "keyboard-mode-right")
        } else {
            print("ERROR: Invalid key type in longpress")
        }

        if key.type == selectedKey?.type {
            cell.select(theme: theme)
        } else {
            cell.deselect(theme: theme)
        }

        return cell
    }

    func collectionView(_: UICollectionView, layout _: UICollectionViewLayout, sizeForItemAt _: IndexPath) -> CGSize {
        return delegate?.longpressKeySize() ?? CGSize(width: 20, height: 30.0)
    }

    func collectionView(_: UICollectionView,
                        layout _: UICollectionViewLayout,
                        minimumInteritemSpacingForSectionAt _: Int) -> CGFloat {
        return 0
    }

    func collectionView(_: UICollectionView, layout _: UICollectionViewLayout, minimumLineSpacingForSectionAt _: Int) -> CGFloat {
        return 0
    }

    func collectionView(_ collectionView: UICollectionView,
                        layout _: UICollectionViewLayout,
                        insetForSectionAt section: Int) -> UIEdgeInsets {
        let cellSize = delegate?.longpressKeySize() ?? CGSize(width: 20.0, height: 30.0)
        let cellWidth = cellSize.width

        if pressedKeyColumn != nil {
            // Keys arranged around the pressed key: a shorter row is centred over the longer one, as the system
            // keyboard's is, rather than leaving its gap at one end. Inset on both sides, or the layout spreads the row
            // across the width.
            let longest = rows.map(\.count).max() ?? 0
            let inset = CGFloat(longest - rows[section].count) * cellWidth / 2
            return UIEdgeInsets(top: 0, left: inset, bottom: 0, right: inset)
        }

        let numberOfCells = CGFloat(rows.joined().count)

        guard numberOfCells <= 1 else { return .zero }

        // Center single cells
        let edgeInsets = (collectionView.frame.size.width - (numberOfCells * cellWidth)) / (numberOfCells + 1)
        return UIEdgeInsets(top: 0, left: edgeInsets, bottom: 0, right: edgeInsets)
    }

    class LongpressKeyCell: UICollectionViewCell {
        let label: UILabel
        let imageView: UIImageView

        private(set) var isSelectedKey: Bool = false
//            didSet {
//                label.textColor = isSelectedKey ? theme.activeTextColor : theme.textColor
//                label.backgroundColor = isSelectedKey ? theme.activeColor : theme.popupColor
//            }
//        }

        func select(theme: Theme) {
            label.textColor = theme.longPressActiveTextColor
            label.backgroundColor = theme.longPressActiveColor
            imageView.tintColor = theme.longPressActiveTextColor
            isSelectedKey = true
        }

        func deselect(theme: Theme) {
            label.textColor = theme.textColor
            label.backgroundColor = .clear
            imageView.tintColor = theme.textColor
            isSelectedKey = false
        }

        override init(frame: CGRect) {
            label = UILabel(frame: frame)
            label.translatesAutoresizingMaskIntoConstraints = false
            label.textAlignment = .center
            label.clipsToBounds = true

            imageView = UIImageView()
            imageView.translatesAutoresizingMaskIntoConstraints = false
            imageView.contentMode = .scaleAspectFit

            super.init(frame: frame)

            addSubview(label)
            addSubview(imageView)
            imageView.fill(superview: self)
            label.fill(superview: self)
        }

        func configure(theme: Theme) {
            label.layer.cornerRadius = theme.longpressHighlightCornerRadius
            imageView.tintColor = theme.textColor
        }

        required init?(coder _: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }
    }
}

/// How long-press keys are arranged in rows.
enum LongpressRows {
    /// The iOS 18 arrangement: the keys in order, split into two rows, top first, when there are more than fit in one.
    static func split<Key>(_ keys: [Key], perRow: Int) -> [[Key]] {
        guard keys.count > perRow else { return [keys] }
        let topCount = Int(ceil(Double(keys.count) / 2.0))
        return [Array(keys[..<topCount]), Array(keys[topCount...])]
    }

    /// The iOS 26 arrangement, as the system keyboard does it: the pressed key's own option, first in `keys`, sits over
    /// the key, and the other keys run from it towards the wider side of the keyboard, nearest first. Those that don't
    /// fit on that side continue on the other. With more than `perRow` keys, the row with the pressed key's option is
    /// at the bottom, next to the key, and the rest go in a row above.
    /// - Parameters:
    ///   - area: The horizontal extent the popup must stay inside.
    ///   - sidePadding: The space between the popup's sides and its keys.
    /// - Returns: The rows, top first, and the column of the pressed key's option in the bottom row.
    static func aroundKey<Key>(_ keys: [Key], perRow: Int, keyCentre: CGFloat, area: ClosedRange<CGFloat>,
                               cellWidth: CGFloat, sidePadding: CGFloat) -> (rows: [[Key]], pressedKeyColumn: Int) {
        guard let pressed = keys.first else { return ([], 0) }
        let halves = split(keys, perRow: perRow)
        let restOfBottomRow = Array(halves[0].dropFirst())
        let topRow = halves.count > 1 ? halves[1] : []

        // A key in the middle, as g is, runs right like the system keyboard's.
        let roundingTolerance: CGFloat = 0.5
        let towardsRight = keyCentre <= (area.lowerBound + area.upperBound) / 2 + roundingTolerance
        let room = towardsRight
            ? area.upperBound - sidePadding - (keyCentre + cellWidth / 2)
            : (keyCentre - cellWidth / 2) - sidePadding - area.lowerBound
        let fitting = max(0, Int((room / cellWidth).rounded(.down)))
        let near = Array(restOfBottomRow.prefix(fitting))
        let far = Array(restOfBottomRow.dropFirst(fitting))

        let (before, after) = towardsRight ? (far, near) : (near, far)
        let bottomRow = before.reversed() + [pressed] + after
        let rows = topRow.isEmpty ? [bottomRow] : [towardsRight ? topRow : topRow.reversed(), bottomRow]
        return (rows, before.count)
    }
}
