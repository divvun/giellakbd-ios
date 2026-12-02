import UIKit

/// The bubble shown for a pressed key, holding its magnified letter or, after a long press, the keys to choose from.
///
/// Each design's popup decides its own shape and where it goes, so `KeyboardView` only fills it.
protocol KeyPopup: UIView {
    /// Places the popup for its key. It stays inside `area`, the view holding the keyboard and its banner, as a
    /// keyboard can't draw outside its own view.
    func attach(within area: UIView)

    /// Shows `content` in the popup, replacing what it showed before. `size` is the size the content needs, such as
    /// the long-press keys'; without one the popup gives the content its usual size for a magnified letter.
    /// `pressedKeyCentre` is where in the content the pressed key's own option is, for popups that put it over the key.
    func show(_ content: UIView, size: CGSize?, pressedKeyCentre: CGFloat?)
}

extension KeyPopup {
    func show(_ content: UIView, size: CGSize?) {
        show(content, size: size, pressedKeyCentre: nil)
    }
}
