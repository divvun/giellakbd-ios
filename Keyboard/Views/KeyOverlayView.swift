import UIKit

/// The iOS 18 popup: a bubble that grows out of the pressed key, joined to it by curves.
final class KeyOverlayView: UIView, KeyPopup {
    private class KeyOverlayShadowView: UIView {}

    private let pressedKey: PressedKeyFrame
    private let theme: Theme
    /// The height of a magnified letter's content.
    private let contentHeight: CGFloat

    // This view is what contains the character (or collection of characters) above the key that
    // has been tapped. We then later draw curves to make it appear connected to the tapped key.
    private let overlayContentView: UIView
    private var shadowView: KeyOverlayShadowView?

    private var path: CGPath!

    init(pressedKey: PressedKeyFrame, theme: Theme, contentHeight: CGFloat) {
        self.pressedKey = pressedKey

        self.theme = theme
        self.contentHeight = contentHeight
        let cell = pressedKey.cell
        overlayContentView = UIView(frame: CGRect(origin: .zero, size: cell.size))
        overlayContentView.clipsToBounds = false
        overlayContentView.translatesAutoresizingMaskIntoConstraints = false

        super.init(frame: CGRect(x: 0, y: 0, width: cell.width, height: cell.height * 2))
        self.translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = .clear
        addSubview(overlayContentView)

        // This one breaks the top of the keyboard when given any chance to do so
        overlayContentView.topAnchor
            .constraint(equalTo: topAnchor, constant: theme.popupCornerRadius)
            .enable(priority: .required)

        overlayContentView.bottomAnchor
            .constraint(greaterThanOrEqualTo: bottomAnchor, constant: -cell.height - theme.popupCornerRadius)
            .enable(priority: .defaultHigh)

        overlayContentView.leftAnchor
            .constraint(equalTo: leftAnchor, constant: theme.popupCornerRadius)
            .enable(priority: .required)

        overlayContentView.rightAnchor
            .constraint(equalTo: rightAnchor, constant: -theme.popupCornerRadius)
            .enable(priority: .required)

        overlayContentView.heightAnchor
            .constraint(greaterThanOrEqualToConstant: cell.height - theme.popupCornerRadius * 2)
            .enable(priority: .defaultHigh)

        overlayContentView.widthAnchor
            .constraint(greaterThanOrEqualToConstant: cell.width)
            .enable(priority: .required)

        overlayContentView.backgroundColor = .clear
        isUserInteractionEnabled = false
    }

    func attach(within area: UIView) {
        // The popup sits in the keyboard view, whose coordinates the pressed key's frame is in.
        guard let keyboard = superview else { return }
        let cell = pressedKey.cell
        clipsToBounds = false

        heightAnchor
            .constraint(greaterThanOrEqualToConstant: cell.height)
            .enable(priority: .defaultHigh)

        widthAnchor
            .constraint(greaterThanOrEqualToConstant: cell.width + theme.popupCornerRadius * 2)
            .enable(priority: .required)

        topAnchor
            .constraint(greaterThanOrEqualTo: area.topAnchor)
            .enable(priority: .defaultLow)

        let offset: CGFloat = 0.5 // Without this small offset, the overlay appears slightly above the key
        bottomAnchor.constraint(equalTo: keyboard.topAnchor, constant: pressedKey.key.maxY + offset)
            .enable(priority: .defaultHigh)

        centerXAnchor.constraint(equalTo: keyboard.leftAnchor, constant: cell.midX)
            .enable(priority: .defaultHigh)

        // Handle the left and right sides not getting crushed on the edges of the screen

        leftAnchor.constraint(greaterThanOrEqualTo: keyboard.leftAnchor, constant: cell.minX)
            .enable(priority: .defaultHigh)
        leftAnchor
            .constraint(greaterThanOrEqualTo: area.leftAnchor)
            .enable(priority: .required)

        rightAnchor.constraint(lessThanOrEqualTo: keyboard.leftAnchor, constant: cell.maxX)
            .enable(priority: .defaultHigh)
        rightAnchor
            .constraint(lessThanOrEqualTo: area.rightAnchor)
            .enable(priority: .required)
    }

    func show(_ content: UIView, size: CGSize?, pressedKeyCentre _: CGFloat?) {
        overlayContentView.replaceSubviews(with: content)
        content.setContentCompressionResistancePriority(.required, for: .vertical)

        if let size = size {
            content.widthAnchor.constraint(equalToConstant: size.width + theme.keyHorizontalMargin)
                .enable(priority: .required)
            content.heightAnchor.constraint(equalToConstant: size.height).enable(priority: .required)
        } else {
            content.heightAnchor.constraint(equalToConstant: contentHeight).enable(priority: .required)
        }
        content.layoutIfNeeded()
    }

    func addShadow() {
        guard self.shadowView == nil else { return }
        guard let superview = self.superview else { return }

        let shadowView = KeyOverlayShadowView()
        self.shadowView = shadowView
        shadowView.translatesAutoresizingMaskIntoConstraints = false
        shadowView.backgroundColor = UIColor.black
        superview.insertSubview(shadowView, belowSubview: self)

        // overlayContentView is centered in the popup with `popupCornerRadius` amount of padding on each side.
        // Stretch our shadow view to fill the entire popup
        shadowView.fill(superview: overlayContentView)
        shadowView.layer.shadowColor = UIColor(white: 0.0, alpha: 1.0).cgColor
        shadowView.layer.shadowOffset = CGSize(width: 0, height: theme.popupCornerRadius / 2.0)
        shadowView.layer.shadowOpacity = 1.0
        shadowView.layer.shadowRadius = 12.0
        shadowView.clipsToBounds = false
    }

    override func didMoveToSuperview() {
        shadowView?.removeFromSuperview()
        shadowView = nil

        addShadow()
        super.didMoveToSuperview()
    }

    override func removeFromSuperview() {
        shadowView?.removeFromSuperview()
        super.removeFromSuperview()
    }

    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draw(_: CGRect) {
        guard self.superview != nil else { return }

        let path = createPath()
        let bezier = UIBezierPath(cgPath: path)

        theme.popupColor.setFill()
        bezier.fill()
        theme.popupBorderColor.setStroke()
        bezier.stroke()

        let mask = CAShapeLayer()
        mask.path = path
        layer.mask = mask
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        setNeedsDisplay()
    }

    fileprivate struct PopupPathPoint {
        let radius: CGFloat
        let point: CGPoint
    }

    func createPath() -> CGPath {
        let points = getOverlayPoints()
        let path = CGMutablePath()

        path.move(to: CGPoint(x: frame.midX, y: 0.0))
        for (index, point) in points.enumerated() where index < points.count - 1 {
            path.addArc(tangent1End: point.point, tangent2End: points[index + 1].point, radius: point.radius)
        }
        path.closeSubpath()

        return path
    }

    private func getOverlayPoints() -> [PopupPathPoint] {
        // The height of the wide bubble at the top of the popup that contains the magnified character (or long press options)
        let bubbleHeight = overlayContentView.frame.height + theme.popupCornerRadius * 2

        let topCenter = CGPoint(x: self.bounds.midX, y: 0.0).withRadius(theme.popupCornerRadius)
        let topLeft = CGPoint.zero.withRadius(theme.popupCornerRadius)

        // These are the bottom left and right points of the bubble that contain the letter in the popup.
        // This box is usually wider than the key.
        let letterBottomLeft = CGPoint(x: 0, y: bubbleHeight).withRadius(theme.popupCornerRadius)
        let letterBottomRight = CGPoint(x: self.frame.width, y: bubbleHeight).withRadius(theme.popupCornerRadius)

        let topRight = CGPoint(x: self.frame.width, y: 0.0).withRadius(theme.popupCornerRadius)

        let shouldShowRoundedRect = self.bounds.maxY < bubbleHeight
        let shouldShowRegularBubble = bounds.width < pressedKey.cell.width * 2

        let contentViewFrameInKeyboardView = pressedKey.key

        if shouldShowRoundedRect {
            return [
                topCenter,
                topLeft,
                letterBottomLeft,
                letterBottomRight,
                topRight,
                topCenter
            ]
        } else if shouldShowRegularBubble {
            let y = overlayContentView.frame.height + theme.popupCornerRadius * 3

            let keyTopLeft = CGPoint(x: contentViewFrameInKeyboardView.minX - frame.minX, y: y).withRadius(theme.popupCornerRadius)
            let keyTopRight = CGPoint(x: contentViewFrameInKeyboardView.maxX - frame.minX, y: y).withRadius(theme.popupCornerRadius)
            let bottomLeft = CGPoint(x: contentViewFrameInKeyboardView.minX - frame.minX, y: self.bounds.maxY).withRadius(theme.keyCornerRadius)
            let bottomRight = CGPoint(x: contentViewFrameInKeyboardView.maxX - frame.minX, y: self.bounds.maxY).withRadius(theme.keyCornerRadius)

            return [
                topCenter,
                topLeft,
                letterBottomLeft,
                keyTopLeft,
                bottomLeft,
                bottomRight,
                keyTopRight,
                letterBottomRight,
                topRight,
                topCenter
            ]
        } else {
            // Longpress bubble and keys near edge of keyboard
            var bubbleConnectionCornerRadius: CGFloat = theme.popupCornerRadius
            var keyRadius: CGFloat = theme.keyCornerRadius

            let spaceBetweenBubbleBottomAndKeyBottom = self.frame.height - bubbleHeight

            if spaceBetweenBubbleBottomAndKeyBottom < 0 {
                // Unexpected; do nothing.
            } else if spaceBetweenBubbleBottomAndKeyBottom <= keyRadius {
                // Only enough room for the key radius (which we prefer). Give it as much room as we have.
                bubbleConnectionCornerRadius = 0
                keyRadius = spaceBetweenBubbleBottomAndKeyBottom
            } else if spaceBetweenBubbleBottomAndKeyBottom < keyRadius + bubbleConnectionCornerRadius {
                // Enough room for the key radius and part of the bubble radius. Use the full key radius
                // and give the bubble radius whatever space we have left over
                bubbleConnectionCornerRadius = spaceBetweenBubbleBottomAndKeyBottom - keyRadius
            }

            let leftRadius = contentViewFrameInKeyboardView.minX - frame.minX < theme.popupCornerRadius
                ? 0
                : theme.popupCornerRadius
            let rightRadius = contentViewFrameInKeyboardView.maxX - frame.minX > self.frame.width - theme.popupCornerRadius
                ? 0
                : theme.popupCornerRadius
            return [
                topCenter,
                topLeft,
                CGPoint(x: 0, y: bubbleHeight).withRadius(leftRadius),
                CGPoint(x: contentViewFrameInKeyboardView.minX - frame.minX, y: bubbleHeight).withRadius(bubbleConnectionCornerRadius),
                CGPoint(x: contentViewFrameInKeyboardView.minX - frame.minX, y: self.bounds.maxY).withRadius(keyRadius),
                CGPoint(x: contentViewFrameInKeyboardView.maxX - frame.minX, y: self.bounds.maxY).withRadius(keyRadius),
                CGPoint(x: contentViewFrameInKeyboardView.maxX - frame.minX, y: bubbleHeight).withRadius(bubbleConnectionCornerRadius),
                CGPoint(x: self.frame.width, y: bubbleHeight).withRadius(rightRadius),
                topRight,
                topCenter
            ]
        }
    }
}

private extension CGPoint {
    func withRadius(_ radius: CGFloat) -> KeyOverlayView.PopupPathPoint {
        return KeyOverlayView.PopupPathPoint(radius: radius, point: self)
    }
}
