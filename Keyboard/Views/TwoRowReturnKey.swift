import UIKit

/// A return key drawn over two rows, as on the 13-inch iPad's ISO layouts.
///
/// Those layouts end two rows in return keys, the lower one narrower, and the system keyboard draws them as one key
/// that steps in below. Each row keeps its own return key, so a touch on either part finds a return key, but the upper
/// part draws the whole key and the lower part draws nothing.
struct TwoRowReturnKey: Equatable {
    let upperRow: Int
    var lowerRow: Int { upperRow + 1 }

    /// The part of the key a key view draws.
    enum Part: Equatable {
        /// The upper part, which draws the whole key. `lowerKey` is where the lower part's key is, in the upper part's
        /// coordinates.
        case upper(lowerKey: CGRect)
        /// The lower part, which the upper part draws.
        case lower
    }

    /// The first two rows in a row that end in return keys, the lower one narrower. In split mode rows end in spacers
    /// rather than return keys, so their return keys stay apart.
    static func find(in rows: [[KeyDefinition]]) -> TwoRowReturnKey? {
        for upper in rows.indices.dropLast() {
            guard let upperKey = rows[upper].last, let lowerKey = rows[upper + 1].last,
                  case .returnkey = upperKey.type, case .returnkey = lowerKey.type,
                  lowerKey.size.width < upperKey.size.width else {
                continue
            }
            return TwoRowReturnKey(upperRow: upper)
        }
        return nil
    }

    /// Whether `indexPath` is the lower part, the last key of the lower row.
    func isLowerPart(_ indexPath: IndexPath, in rows: [[KeyDefinition]]) -> Bool {
        indexPath.section == lowerRow && indexPath.item == rows[lowerRow].count - 1
    }

    /// Whether `indexPath` is the upper part, the last key of the upper row.
    func isUpperPart(_ indexPath: IndexPath, in rows: [[KeyDefinition]]) -> Bool {
        indexPath.section == upperRow && indexPath.item == rows[upperRow].count - 1
    }

    func upperPart(in rows: [[KeyDefinition]]) -> IndexPath {
        IndexPath(item: rows[upperRow].count - 1, section: upperRow)
    }

    func lowerPart(in rows: [[KeyDefinition]]) -> IndexPath {
        IndexPath(item: rows[lowerRow].count - 1, section: lowerRow)
    }

    /// Where the lower part's key is, in the upper part's cell's coordinates. Both cells end at the keyboard's right
    /// edge, and the lower cell starts where the upper one ends.
    static func lowerKey(upperCell: CGSize, lowerCell: CGSize, lowerKeyMargins: UIEdgeInsets) -> CGRect {
        CGRect(x: upperCell.width - lowerCell.width, y: upperCell.height,
               width: lowerCell.width, height: lowerCell.height).inset(by: lowerKeyMargins)
    }

    /// The outline of the key: `upper` and the narrower `lower` below it, joined and sharing their right edge, with
    /// every corner rounded, the inner one too. If `lower` isn't narrower, there is no step, and the parts make one
    /// rounded rectangle.
    static func path(upper: CGRect, lower: CGRect, cornerRadius: CGFloat) -> CGPath {
        guard lower.minX > upper.minX else {
            let whole = upper.union(lower)
            let radius = max(min(cornerRadius, whole.width / 2, whole.height / 2), 0)
            return CGPath(roundedRect: whole, cornerWidth: radius, cornerHeight: radius, transform: nil)
        }
        // Corners clockwise from the top left. The fifth is the inner one, where the key steps in.
        let corners = [
            CGPoint(x: upper.minX, y: upper.minY),
            CGPoint(x: upper.maxX, y: upper.minY),
            CGPoint(x: upper.maxX, y: lower.maxY),
            CGPoint(x: lower.minX, y: lower.maxY),
            CGPoint(x: lower.minX, y: upper.maxY),
            CGPoint(x: upper.minX, y: upper.maxY)
        ]
        func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(b.x - a.x, b.y - a.y) }

        let path = CGMutablePath()
        let last = corners[corners.count - 1]
        path.move(to: CGPoint(x: (last.x + corners[0].x) / 2, y: (last.y + corners[0].y) / 2))
        for (index, corner) in corners.enumerated() {
            let previous = corners[(index + corners.count - 1) % corners.count]
            let next = corners[(index + 1) % corners.count]
            // A corner can't be rounded past the middle of either of its sides.
            let radius = max(min(cornerRadius, distance(previous, corner) / 2, distance(corner, next) / 2), 0)
            path.addArc(tangent1End: corner, tangent2End: next, radius: radius)
        }
        path.closeSubpath()
        return path
    }
}

/// Draws a return key over two rows, filled and bordered as the other keys' backgrounds are.
final class TwoRowReturnKeyLayer: CAShapeLayer {
    private let keyCornerRadius: CGFloat

    init(fillColor: UIColor, borderColor: CGColor, borderWidth: CGFloat, cornerRadius: CGFloat) {
        self.keyCornerRadius = cornerRadius
        super.init()
        self.fillColor = fillColor.cgColor
        strokeColor = borderColor
        lineWidth = borderWidth
    }

    override init(layer: Any) {
        keyCornerRadius = (layer as? TwoRowReturnKeyLayer)?.keyCornerRadius ?? 0
        super.init(layer: layer)
    }

    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Fills the key with `color` at once, as the other keys' backgrounds change, rather than with a layer's implicit
    /// animation.
    func setFill(_ color: UIColor) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        fillColor = color.cgColor
        CATransaction.commit()
    }

    /// Draws the key over `bounds`, its parts at `upperKey` and `lowerKey`, and returns its outline for a shadow.
    func layOut(in bounds: CGRect, upperKey: CGRect, lowerKey: CGRect) -> CGPath {
        // A stroke is centred on its path, so the border's path is half its width inside the shape, as a layer's
        // border is.
        let inset = lineWidth / 2
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        frame = bounds
        path = TwoRowReturnKey.path(upper: upperKey.insetBy(dx: inset, dy: inset),
                                    lower: lowerKey.insetBy(dx: inset, dy: inset),
                                    cornerRadius: max(keyCornerRadius - inset, 0))
        CATransaction.commit()
        return TwoRowReturnKey.path(upper: upperKey, lower: lowerKey, cornerRadius: keyCornerRadius)
    }
}
