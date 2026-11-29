import UIKit

/// The iOS 26 popup: a rounded bubble floating just above the pressed key, which stays in sight beneath it.
final class FloatingKeyPopup: UIView, KeyPopup {
    private let ghostKeyView: GhostKeyView
    private let metrics: FloatingPopupMetrics
    private let contentView = UIView()
    private weak var area: UIView?
    /// The long-press keys' size, or `nil` while the popup shows a magnified letter.
    private var contentSize: CGSize?

    init(ghostKeyView: GhostKeyView, theme: Theme, metrics: FloatingPopupMetrics) {
        self.ghostKeyView = ghostKeyView
        self.metrics = metrics
        super.init(frame: .zero)

        isUserInteractionEnabled = false
        backgroundColor = theme.popupColor
        layer.cornerRadius = metrics.cornerRadius
        // A faint, wide shadow, estimated from the system keyboard in light mode.
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.08
        layer.shadowRadius = 10.0
        layer.shadowOffset = .zero

        addSubview(contentView)
    }

    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func attach(within area: UIView) {
        self.area = area
        updateFrame()
    }

    func show(_ content: UIView, size: CGSize?) {
        contentView.subviews.forEach { $0.removeFromSuperview() }
        contentView.addSubview(content)
        content.translatesAutoresizingMaskIntoConstraints = false
        content.fill(superview: contentView)
        contentSize = size
        updateFrame()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: metrics.cornerRadius).cgPath
    }

    private func updateFrame() {
        guard let superview = superview, let area = area else { return }
        // The ghost key is placed with constraints, so lay it out before reading where its key is.
        ghostKeyView.layoutIfNeeded()
        let key = ghostKeyView.contentView.convert(ghostKeyView.contentView.bounds, to: superview)
        let allowed = area.convert(area.bounds, to: superview)
        frame = FloatingPopupLayout.frame(over: key, within: allowed, contentSize: contentSize, metrics: metrics)
        contentView.frame = contentSize == nil
            ? bounds
            : bounds.insetBy(dx: metrics.padding, dy: metrics.padding)
    }
}

/// Where a floating popup goes, apart from the view so it can be tested on its own.
enum FloatingPopupLayout {
    /// The popup's frame.
    /// - Parameters:
    ///   - key: The pressed key's visible rectangle.
    ///   - area: The rectangle the popup must stay inside, in the same coordinates.
    ///   - contentSize: The long-press keys' size, or `nil` for a magnified letter.
    static func frame(over key: CGRect, within area: CGRect, contentSize: CGSize?,
                      metrics: FloatingPopupMetrics) -> CGRect {
        let size = contentSize.map {
            CGSize(width: $0.width + metrics.padding * 2, height: $0.height + metrics.padding * 2)
        } ?? CGSize(width: max(metrics.minimumWidth, key.width + metrics.widthBeyondKey), height: metrics.height)
        let width = min(size.width, area.width)

        // Centred over the key, but moved sideways to stay inside the area, as the system keyboard does at its edges.
        let x = min(max(key.midX - width / 2, area.minX), area.maxX - width)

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
