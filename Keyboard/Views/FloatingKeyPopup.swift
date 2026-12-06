import UIKit

/// The iOS 26 popup: a rounded bubble floating just above the pressed key, which stays in sight beneath it.
final class FloatingKeyPopup: UIView, KeyPopup {
    private let pressedKey: PressedKeyFrame
    private let metrics: FloatingPopupMetrics
    private let contentView = UIView()
    private weak var area: UIView?
    /// The long-press keys' size, or `nil` while the popup shows a magnified letter.
    private var contentSize: CGSize?
    private var pressedKeyCentre: CGFloat?
    /// The keys and banner, which a translucent popup hides beneath it.
    private let viewsBeneath: [UIView]
    /// The shadow, drawn only outside the popup so it never darkens a translucent one from behind.
    private let shadowLayer = CALayer()
    private let shadowMask = CAShapeLayer()

    init(pressedKey: PressedKeyFrame, theme: Theme, metrics: FloatingPopupMetrics, hiding viewsBeneath: [UIView] = []) {
        self.pressedKey = pressedKey
        self.metrics = metrics
        self.viewsBeneath = viewsBeneath
        super.init(frame: .zero)

        isUserInteractionEnabled = false
        backgroundColor = theme.popupColor
        layer.cornerRadius = metrics.cornerRadius
        // A faint, wide shadow, a little lower than the popup, fitted to the system keyboard's in light mode: about 10
        // levels deep just below its edge over the keyboard's background, 7 above it over a white page, and gone by
        // 25 pt out. The system keyboard shows none in dark mode.
        if theme.appearance == .light {
            shadowLayer.shadowColor = UIColor.black.cgColor
            shadowLayer.shadowOpacity = 0.075
            shadowLayer.shadowRadius = 15.0
            shadowLayer.shadowOffset = CGSize(width: 0, height: 4)
            shadowMask.fillRule = .evenOdd
            shadowLayer.mask = shadowMask
            layer.addSublayer(shadowLayer)
        }

        addSubview(contentView)
    }

    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func attach(within area: UIView) {
        self.area = area
        updateFrame()
    }

    override func willMove(toSuperview newSuperview: UIView?) {
        super.willMove(toSuperview: newSuperview)
        if newSuperview == nil {
            viewsBeneath.forEach { $0.layer.mask = nil }
        }
    }

    func show(_ content: UIView, size: CGSize?, pressedKeyCentre: CGFloat?) {
        contentView.replaceSubviews(with: content)
        contentSize = size
        self.pressedKeyCentre = pressedKeyCentre
        layer.cornerRadius = size == nil ? metrics.cornerRadius : metrics.longpressCornerRadius
        updateFrame()
    }

    private func updateFrame() {
        guard let superview = superview, let area = area else { return }
        // The popup sits in the keyboard view, whose coordinates the pressed key's frame is in.
        let allowed = area.convert(area.bounds, to: superview)
        frame = FloatingPopupLayout.frame(over: pressedKey.key, within: allowed, contentSize: contentSize,
                                          pressedKeyCentre: pressedKeyCentre, metrics: metrics)
        let shape = UIBezierPath(roundedRect: bounds, cornerRadius: layer.cornerRadius)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        shadowLayer.frame = bounds
        shadowLayer.shadowPath = shape.cgPath
        let outside = UIBezierPath(rect: bounds.insetBy(dx: -100, dy: -100))
        outside.append(shape)
        shadowMask.path = outside.cgPath
        CATransaction.commit()
        hideViewsBeneath()
        if contentSize == nil {
            contentView.frame = bounds
        } else {
            // Auto Layout rounds the long-press keys' collection view to whole pixels, which can leave it a fraction
            // narrower than its keys and wrap the last one onto another line. Let it reach 1 pt into the padding on
            // the right, where its left-aligned keys never go.
            var keysFrame = bounds.inset(by: metrics.longpressPadding)
            keysFrame.size.width += 1
            contentView.frame = keysFrame
        }
    }
}

// MARK: - Hiding what's beneath

extension FloatingKeyPopup {
    /// A translucent popup, like the system keyboard's in dark mode, shows the keyboard's backdrop through it as the
    /// keys do, but not the keys or banner under it. So they're masked around it while it's up.
    fileprivate func hideViewsBeneath() {
        guard backgroundColor?.cgColor.alpha ?? 1 < 1 else { return }
        for view in viewsBeneath {
            // Everything the view draws, however far beyond its bounds, except the popup's shape.
            let path = UIBezierPath(rect: view.bounds.insetBy(dx: -10_000, dy: -10_000))
            path.append(UIBezierPath(roundedRect: convert(bounds, to: view), cornerRadius: layer.cornerRadius))
            let mask = CAShapeLayer()
            mask.fillRule = .evenOdd
            mask.path = path.cgPath
            view.layer.mask = mask
        }
    }
}

/// Where a floating popup goes, apart from the view so it can be tested on its own.
enum FloatingPopupLayout {
    /// The popup's frame.
    /// - Parameters:
    ///   - key: The pressed key's visible rectangle.
    ///   - area: The rectangle the popup must stay inside, in the same coordinates.
    ///   - contentSize: The long-press keys' size, or `nil` for a magnified letter.
    ///   - pressedKeyCentre: Where the pressed key's own option is in the long-press keys, to put it over the key.
    static func frame(over key: CGRect, within area: CGRect, contentSize: CGSize?, pressedKeyCentre: CGFloat? = nil,
                      metrics: FloatingPopupMetrics) -> CGRect {
        let padding = metrics.longpressPadding
        let size = contentSize.map {
            CGSize(width: $0.width + padding.left + padding.right, height: $0.height + padding.top + padding.bottom)
        } ?? CGSize(width: max(metrics.minimumWidth, key.width + metrics.widthBeyondKey), height: metrics.height)
        let width = min(size.width, area.width)

        // Centred over the key, or with the pressed key's option over it, but moved sideways to stay inside the area,
        // as the system keyboard does at its edges.
        let idealX = pressedKeyCentre.map { key.midX - padding.left - $0 } ?? key.midX - width / 2
        let x = min(max(idealX, area.minX), area.maxX - width)

        // Just above the key. Over the top row the system keyboard's popup rises above its own top edge, which a
        // keyboard extension can't do. A letter's bubble shrinks into the room there is, down to the height its
        // descenders need, and only covers the top of the key beyond that; long-press keys keep their size.
        let bottom = key.minY - metrics.gapAboveKey
        let height = contentSize == nil
            ? max(min(size.height, bottom - area.minY), metrics.minimumHeight)
            : size.height
        let top = max(bottom - height, area.minY)
        return CGRect(x: x, y: top, width: width, height: height)
    }
}
