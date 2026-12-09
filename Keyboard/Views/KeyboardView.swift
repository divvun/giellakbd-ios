import UIKit

protocol KeyboardViewDelegate: AnyObject {
    func didSwipeKey(_ key: KeyDefinition)
    func didTriggerKey(_ key: KeyDefinition)
    func didTriggerDoubleTap(forKey key: KeyDefinition)
    func didTriggerHoldKey(_ key: KeyDefinition)
    func didMoveCursor(_ movement: Int)
}

@objc protocol KeyboardViewKeyboardKeyDelegate {
    @objc func didTriggerKeyboardButton(sender: UIView, forEvent event: UIEvent)
}

// FIXME: this could be simplified with a typealias
// swiftlint:disable all
final internal class KeyboardView: UIView,
    KeyboardViewProvider,
    UICollectionViewDataSource,
    UICollectionViewDelegate,
    UICollectionViewDelegateFlowLayout,
    LongPressOverlayDelegate,
    LongPressCursorMovementDelegate
{
// swiftlint:enable all
    private static let pauseBeforeRepeatTimeInterval: TimeInterval = 0.5
    private static let keyRepeatTimeInterval: TimeInterval = 0.1
    private var theme: Theme

    private let definition: KeyboardDefinition

    weak var delegate: (KeyboardViewDelegate & KeyboardViewKeyboardKeyDelegate)?

    private var currentPage: [[KeyDefinition]] {
        return keyDefinitionsForPage(page)
    }

    private func keyDefinitionsForPage(_ page: KeyboardPage) -> [[KeyDefinition]] {
        guard let layout = definition.currentDeviceLayout else {
            return []
        }
        switch page {
        case .symbols1:
            return layout.symbols1
        case .symbols2:
            return layout.symbols2
        case .shifted:
            return layout.shifted
        case .autoShifted, .capslock:
            return lettersShiftedRows
        default:
            return layout.normal
        }
    }

    /// Whether the layout has a caps lock key, which then shows caps lock instead of the shift keys.
    private lazy var hasCapsKey: Bool = {
        definition.currentDeviceLayout?.normal.joined().contains { $0.type == .caps } ?? false
    }()

    /// The page a key shows as on the page showing.
    private func keyPage(for key: KeyDefinition) -> KeyboardPage {
        page.page(for: key, hasCapsKey: hasCapsKey)
    }

    private lazy var lettersShiftedRows: [[KeyDefinition]] = {
        guard let layout = definition.currentDeviceLayout else {
            return []
        }
        return KeyboardPage.lettersShiftedRows(normal: layout.normal, shifted: layout.shifted)
    }()

    public var page: KeyboardPage = .normal {
        didSet {
            // Capitalization sets the page on every keystroke, usually to the page already showing.
            guard page != oldValue else { return }
            update()
        }
    }

    private let reuseIdentifier = "cell"
    private let collectionView: UICollectionView
    private let layout = UICollectionViewFlowLayout()

    private var longpressController: LongPressBehaviorProvider?
    private var currentlyLongpressedKey: KeyDefinition?

    // Sorry. The globe button is the greatest lie of them all. This is the only known way to have a UIEvent we can trigger the
    // keyboard switcher popup with. I don't like it either.
    private var keyboardButtonFrame: CGRect? {
        didSet {
            if let keyboardButtonExtraButton = keyboardButtonExtraButton {
                keyboardButtonExtraButton.removeFromSuperview()
                self.keyboardButtonExtraButton = nil
            }
            if let keyboardButtonFrame = keyboardButtonFrame {
                keyboardButtonExtraButton = UIButton(frame: keyboardButtonFrame)
                keyboardButtonExtraButton?.backgroundColor = .clear
                keyboardButtonExtraButton?.isAccessibilityElement = true
                keyboardButtonExtraButton?.accessibilityLabel = NSLocalizedString("accessibility.nextKeyboard", comment: "")
            }
            if let keyboardButtonExtraButton = keyboardButtonExtraButton {
                addSubview(keyboardButtonExtraButton)
                keyboardButtonExtraButton.addTarget(delegate,
                                                    action: #selector(KeyboardViewKeyboardKeyDelegate.didTriggerKeyboardButton),
                                                    for: UIControl.Event.allEvents)
            }
        }
    }

    private var keyboardButtonExtraButton: UIButton?
    private let hapticFeedback = UIImpactFeedbackGenerator(style: .light)

    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private(set) lazy var longpressGestureRecognizer: UILongPressGestureRecognizer = {
        let recognizer =  UILongPressGestureRecognizer(target: self, action: #selector(KeyboardView.touchesFoundLongpress))
        recognizer.cancelsTouchesInView = false
        return recognizer
    }()

    required init(definition: KeyboardDefinition, theme: Theme) {
        self.definition = definition
        self.theme = theme

        collectionView = UICollectionView(frame: CGRect.zero, collectionViewLayout: layout)

        super.init(frame: CGRect.zero)
        update()

        collectionView.delegate = self
        collectionView.dataSource = self
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.register(KeyCell.self, forCellWithReuseIdentifier: reuseIdentifier)
        collectionView.isUserInteractionEnabled = false
        collectionView.isScrollEnabled = false
        collectionView.hideEdgeEffects()

        addSubview(collectionView)
        collectionView.topAnchor.constraint(equalTo: topAnchor).enable()
        collectionView.bottomAnchor.constraint(equalTo: bottomAnchor).enable()
        collectionView.leftAnchor.constraint(equalTo: leftAnchor).enable()
        collectionView.rightAnchor.constraint(equalTo: rightAnchor).enable()
        collectionView.backgroundColor = .clear

        addGestureRecognizer(longpressGestureRecognizer)

        isMultipleTouchEnabled = true
    }

    func updateTheme(theme: Theme) {
        self.theme = theme
        update()
    }

    public func update() {
        backgroundColor = theme.backgroundColor
        keyboardButtonFrame = nil
        calculateRows()
    }

    func remove() {
        delegate = nil
        removeFromSuperview()
    }

    // MARK: - Overlay handling

    private(set) var overlays: [KeyType: KeyPopup] = [:]

    override var bounds: CGRect {
        didSet {
            // Key sizes only depend on the size; layout passes often set the same bounds again.
            guard bounds.size != oldValue.size else { return }
            update()
        }
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        // Rows are rounded to whole pixels, so they change with the scale, e.g. when the view first joins a window.
        if previousTraitCollection?.displayScale != traitCollection.displayScale {
            update()
        }
    }

    private func showOverlay(forKeyAtIndexPath indexPath: IndexPath) {
        guard let pressedKey = pressedKeyFrame(at: indexPath) else {
            return
        }
        let key = currentPage[indexPath.section][indexPath.row]
        removeAllOverlays()

        let overlay = makePopup(for: pressedKey)
        self.addSubview(overlay)
        if let area = superview {
            overlay.attach(within: area)
        }
        overlays[key.type] = overlay
        popupShownAt = CACurrentMediaTime()

        let keyLabelContainerView = UIView()
        keyLabelContainerView.backgroundColor = .clear
        keyLabelContainerView.translatesAutoresizingMaskIntoConstraints = false

        let keyLabel = UILabel(frame: .zero)
        keyLabel.clipsToBounds = false
        if case let .input(title, _) = key.type {
            keyLabel.text = title
        }
        keyLabel.textColor = theme.textColor

        switch keyPage(for: key) {
        case .normal:
            keyLabel.font = theme.popupLowerKeyFont
        default:
            keyLabel.font = theme.popupCapitalKeyFont
        }
        keyLabel.textAlignment = .center
        keyLabel.translatesAutoresizingMaskIntoConstraints = false
        keyLabelContainerView.addSubview(keyLabel)
        keyLabel.centerIn(superview: keyLabelContainerView)
        overlay.show(keyLabelContainerView, size: nil)

        superview?.setNeedsLayout()
    }

    /// Where the key at `indexPath` is, from the collection view's layout rather than its cell, which the collection
    /// view may lay out again or reuse while the popup is up.
    private func pressedKeyFrame(at indexPath: IndexPath) -> PressedKeyFrame? {
        guard let attributes = collectionView.layoutAttributesForItem(at: indexPath) else {
            return nil
        }
        let cell = collectionView.convert(attributes.frame, to: self)
        return PressedKeyFrame(cell: cell, key: cell.inset(by: keyMargins(at: indexPath)))
    }

    private func makePopup(for pressedKey: PressedKeyFrame) -> KeyPopup {
        switch theme.popupStyle {
        case .joinedToKey:
            return KeyOverlayView(pressedKey: pressedKey, theme: theme, contentHeight: longpressKeySize().height)
        case let .floating(metrics):
            // A top row key's popup reaches into the banner, beside this view, so it hides that as well as the keys.
            let besideKeyboard = superview?.subviews.filter { $0 !== self } ?? []
            return FloatingKeyPopup(pressedKey: pressedKey, theme: theme, metrics: metrics,
                                    hiding: [collectionView] + besideKeyboard)
        }
    }

    func removeOverlay(forKey key: KeyDefinition) {
        overlays[key.type]?.removeFromSuperview()
        overlays[key.type] = nil
    }

    func removeAllOverlays() {
        for overlay in overlays.values {
            overlay.removeFromSuperview()
        }
        overlays = [:]
    }

    // MARK: - LongPressOverlayDelegate

    func longpress(didCreateOverlayContentView contentView: UIView) {
        hapticFeedback.impactOccurred()

        if overlays.isEmpty, let activeKey = activeKey {
            showOverlay(forKeyAtIndexPath: activeKey.indexPath)
        }

        guard let popup = overlays.first?.value else {
            return
        }

        // HACK: Because uicollectionview's intrinsic size just isn't enough

        guard activeKey != nil, let controller = longpressController as? LongPressOverlayController else {
            popup.show(contentView, size: nil)
            return
        }
        let cell = longpressKeySize()
        let columns = CGFloat(controller.rows.map(\.count).max() ?? 0)
        let rowCount = CGFloat(controller.rows.count)
        let size = CGSize(width: cell.width * columns, height: cell.height * rowCount)
        let pressedKeyCentre = controller.pressedKeyColumn.map { (CGFloat($0) + 0.5) * cell.width }
        popup.show(contentView, size: size, pressedKeyCentre: pressedKeyCentre)
    }

    /// Arranges long-press keys, the pressed key's own option first, in rows as the theme's popups show them.
    private func makeLongpressController(for key: KeyDefinition, keys: [KeyDefinition],
                                         at indexPath: IndexPath) -> LongPressOverlayController {
        let perRow = theme.popupLongpressKeysPerRow
        guard case let .floating(metrics) = theme.popupStyle,
              let pressedKey = pressedKeyFrame(at: indexPath) else {
            return LongPressOverlayController(key: key, page: keyPage(for: key), theme: theme,
                                              rows: LongpressRows.split(keys, perRow: perRow))
        }
        // The layout may list the pressed key's letter anywhere among its long-press keys; its option goes over the key.
        // A layout that leaves the letter out gets its first long-press key there instead.
        var keys = keys
        if let pressed = key.type.inputText,
           let index = keys.firstIndex(where: { $0.type.inputText == pressed }) {
            keys.insert(keys.remove(at: index), at: 0)
        }
        let area = superview.map { $0.convert($0.bounds, to: self) } ?? bounds
        let arrangement = LongpressRows.aroundKey(keys, perRow: perRow, keyCentre: pressedKey.key.midX,
                                                  area: area.minX...area.maxX, cellWidth: longpressKeySize().width,
                                                  sidePadding: metrics.longpressPadding.left)
        return LongPressOverlayController(key: key, page: keyPage(for: key), theme: theme, rows: arrangement.rows,
                                          pressedKeyColumn: arrangement.pressedKeyColumn)
    }

    func longpressDidCancel() {
        longpressController = nil
        currentlyLongpressedKey = nil
        collectionView.alpha = 1.0
        if theme.form.usesIPadLayout, let activeKey = activeKey {
            switch activeKey.key.type {
            case .spacebar(name: _):
                break
            default:
                delegate?.didTriggerKey(activeKey.key)
            }
        }
    }

    func longpress(didSelectKey key: KeyDefinition) {
        delegate?.didTriggerKey(key)
        longpressController = nil
        currentlyLongpressedKey = nil
    }

    func longpressFrameOfReference() -> CGRect {
        return bounds
    }

    func longpressKeySize() -> CGSize {
        switch currentlyLongpressedKey?.type {
        case .returnkey(name: _):
            // iPhone keyboard mode overlay
            return CGSize(width: 50, height: 35)
        case .keyboardMode:
            // iPad keyboard mode overlay
            return CGSize(width: 75, height: 53)
        default:
            break
        }

        if case let .floating(metrics) = theme.popupStyle {
            let keyPitch = (bounds.width - theme.keyArea.sideInset * 2) / CGFloat(currentPage.first?.count ?? 10)
            let rowCount = (longpressController as? LongPressOverlayController)?.rows.count ?? 1
            return metrics.longpressCellSize(keyPitch: keyPitch, rowCount: rowCount)
        }

        let width = bounds.size.width / CGFloat(currentPage.first?.count ?? 10)
        var height = (bounds.size.height / CGFloat(currentPage.count)) - theme.popupCornerRadius * 2
        height = max(32.0, height)
        return CGSize(
            width: width,
            height: height
        )
    }

    // MARK: - LongPressCursorMovementDelegate

    func longpress(movedCursor: Int) {
        delegate?.didMoveCursor(movedCursor)
    }

    // MARK: - Input handling

    struct KeyTriggerTiming {
        let time: TimeInterval
        let key: KeyDefinition

        static let doubleTapTime: TimeInterval = 0.4
        // static let longpressTime: TimeInterval = 0.9
    }

    var keyTriggerTiming: KeyTriggerTiming?
    var keyRepeatTimer: Timer?
    var dismissOverlayTimer: Timer?
    var popupShownAt: CFTimeInterval?
    static let minimumPopupDuration: CFTimeInterval = 0.1

    struct ActiveKey: Hashable {
        static func == (lhs: KeyboardView.ActiveKey, rhs: KeyboardView.ActiveKey) -> Bool {
            return lhs.key.type == rhs.key.type
        }

        func hash(into hasher: inout Hasher) {
            hasher.combine(key.type)
        }

        let key: KeyDefinition
        let indexPath: IndexPath
    }

    var activeKey: ActiveKey? {
        willSet {
            // A quick tap's popup is still waiting to go. Remove it now: pressing a key without a popup of its own
            // wouldn't replace it, and letting go of that key only removes that key's popup.
            dismissOverlayTimer?.fire()
            dismissOverlayTimer = nil

            if let activeKey = activeKey,
                let cell = collectionView.cellForItem(at: activeKey.indexPath) as? KeyCell,
                newValue?.indexPath != activeKey.indexPath {
                cell.keyView?.active = false
            }
            if newValue == nil, let activeKey = activeKey {
                // Like the system keyboard, the popup goes when the key is let go, so quick taps on a key show it going
                // and coming back. Only a tap shorter than the popup's minimum time on screen leaves it up a moment.
                let shownFor = popupShownAt.map { CACurrentMediaTime() - $0 } ?? .infinity
                let remaining = KeyboardView.minimumPopupDuration - shownFor
                if remaining > 0 {
                    dismissOverlayTimer = Timer.scheduledTimer(withTimeInterval: remaining, repeats: false) { [weak self] _ in
                        self?.removeOverlay(forKey: activeKey.key)
                    }
                } else {
                    removeOverlay(forKey: activeKey.key)
                }
                keyRepeatTimer?.invalidate()
                keyRepeatTimer = nil
            }

            // Should repeat trigger?
            if let key = newValue, key.key.type.supportsRepeatTrigger, keyRepeatTimer == nil {
                keyRepeatTimer = makeKeyRepeatTimer(timeInterval: KeyboardView.pauseBeforeRepeatTimeInterval)
            }
        }
        didSet {
            // Show the new key's popup, which replaces the last key's. A key without one, as the finger slides onto
            // the bottom row, still removes the last key's: letting go only removes the key's own.
            if let activeKey = activeKey,
                let cell = collectionView.cellForItem(at: activeKey.indexPath) as? KeyCell,
                activeKey.indexPath != oldValue?.indexPath {
                cell.keyView?.active = true
                if case .input = activeKey.key.type, !theme.form.usesIPadLayout {
                    showOverlay(forKeyAtIndexPath: activeKey.indexPath)
                } else {
                    removeAllOverlays()
                }
            }
        }
    }

    private func makeKeyRepeatTimer(timeInterval: TimeInterval) -> Timer {
        return Timer.scheduledTimer(
            timeInterval: timeInterval,
            target: self,
            selector: #selector(KeyboardView.keyRepeatTimerDidTrigger),
            userInfo: nil,
            repeats: true)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with _: UIEvent?) {
        // Only the key-press haptic is prepared here, and only when it's on. Preparing keeps the Taptic Engine
        // powered for a few seconds, which isn't worth it on every touch for the occasional long-press tap.
        KeyHaptics.prepare()
        // Forward to longpress controller?
        if let longpressController = self.longpressController, let touch = touches.first {
            longpressController.touchesBegan(touch.location(in: collectionView))
            return
        }

        // Trigger key if the user was already holding a key
        if let key = activeKey?.key {
            if key.type.triggersOnTouchUp {
                if let delegate = delegate {
                    delegate.didTriggerKey(key)
                }
            }
            activeKey = nil
        }

        handleTouches(touches)
    }

    private func handleTouches(_ touches: Set<UITouch>) {
        for touch in touches {
            if let indexPath = collectionView.indexPathForItem(at: touch.location(in: collectionView)) {
                let key = currentPage[indexPath.section][indexPath.row]

                if key.type.supportsDoubleTap {
                    let timeInterval = Date.timeIntervalSinceReferenceDate
                    if let keyTriggerTiming = keyTriggerTiming {
                        if max(0.0, timeInterval - keyTriggerTiming.time) < KeyTriggerTiming.doubleTapTime {
                            if let delegate = delegate {
                                delegate.didTriggerDoubleTap(forKey: key)
                                self.keyTriggerTiming = nil
                                return
                            }
                        }
                    }
                    keyTriggerTiming = KeyTriggerTiming(time: timeInterval, key: key)
                }

                if !key.type.isInputKey {
                    removeAllOverlays()
                }

                if key.type.triggersOnTouchDown {
                    if let delegate = delegate {
                        delegate.didTriggerKey(key)
                    }
                }

                // Set activeKey for highlighting. Exclude symbols and shiftSymbols keys.
                let isSymbolsKey = key.type == .symbols || key.type == .shiftSymbols
                let shouldSetActiveKey = (key.type.triggersOnTouchUp ||
                                         key.type.supportsRepeatTrigger ||
                                         key.type.triggersOnTouchDown) && !isSymbolsKey

                if shouldSetActiveKey {
                    activeKey = ActiveKey(key: key, indexPath: drawnKeyIndexPath(for: indexPath))
                }
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with _: UIEvent?) {
        // Forward to longpress controller?
        if let longpressController = self.longpressController, let touch = touches.first {
            longpressController.touchesMoved(touch.location(in: collectionView))
            return
        }

        // Swipe key handling
        if let activeKey = activeKey,
            let cell = collectionView.cellForItem(at: activeKey.indexPath) as? KeyCell,
            let swipeKeyView = cell.keyView,
            swipeKeyView.isSwipeKey,
            let touchLocation = touches.first?.location(in: cell.superview) {
            let deadZone: CGFloat = 20.0
            let delta: CGFloat = 60.0
            let yOffset = touchLocation.y - cell.center.y

            var percentage: CGFloat = 0.0
            if yOffset > deadZone {
                if yOffset - deadZone > delta {
                    percentage = 1.0
                } else {
                    percentage = (yOffset - deadZone) / delta
                }
            }
            swipeKeyView.percentageAlternative = percentage
            return
        }

        if activeKey != nil {
            for touch in touches {
                if let indexPath = collectionView.indexPathForItem(at: touch.location(in: collectionView)) {
                    let key = currentPage[indexPath.section][indexPath.row]
                    activeKey = ActiveKey(key: key, indexPath: drawnKeyIndexPath(for: indexPath))
                } else {
                    activeKey = nil
                }
            }
        }
    }

    override func touchesCancelled(_: Set<UITouch>, with _: UIEvent?) {
        longpressController = nil
        activeKey = nil
    }

    override func touchesEnded(_ touches: Set<UITouch>, with _: UIEvent?) {
        // Forward to longpress controller?
        if let longpressController = self.longpressController, let touch = touches.first {
            longpressController.touchesEnded(touch.location(in: collectionView))
            removeAllOverlays()
            activeKey = nil

            return
        }

        if let activeKey = activeKey {
            if activeKey.key.type.triggersOnTouchUp {
                if let cell = collectionView.cellForItem(at: activeKey.indexPath) as? KeyCell,
                    let swipeKeyView = cell.keyView,
                    swipeKeyView.isSwipeKey,
                    swipeKeyView.percentageAlternative > 0.5 {
                    delegate?.didSwipeKey(activeKey.key)
                } else {
                    delegate?.didTriggerKey(activeKey.key)
                }
            }
        }

        // Ensuring not already nil fixes a glitch where the overlay isn't dismissed when user taps two keys nearly simultaneously
        if activeKey != nil {
            activeKey = nil
        }
    }

    private func showKeyboardModeOverlay(_ longpressGestureRecognizer: UILongPressGestureRecognizer, key: KeyDefinition) {
        let rows = LongpressRows.split(keyboardModeDefinitions(), perRow: theme.popupLongpressKeysPerRow)
        let longpressController = LongPressOverlayController(key: key, page: keyPage(for: key), theme: theme, rows: rows)
        longpressController.delegate = self

        self.longpressController = longpressController
        longpressController.touchesBegan(
            longpressGestureRecognizer.location(in: collectionView))
    }

    private func keyboardModeDefinitions() -> [KeyDefinition] {
        if theme.form.usesIPadLayout {
            return [
                KeyDefinition(type: .sideKeyboardLeft),
                KeyDefinition(type: .normalKeyboard),
                KeyDefinition(type: .sideKeyboardRight),
                KeyDefinition(type: .splitKeyboard)
            ]
        } else {
            return [
                KeyDefinition(type: .sideKeyboardLeft),
                KeyDefinition(type: .normalKeyboard),
                KeyDefinition(type: .sideKeyboardRight)
            ]
        }
    }

    @objc func touchesFoundLongpress(_ longpressGestureRecognizer: UILongPressGestureRecognizer) {
        if let indexPath = collectionView.indexPathForItem(at: longpressGestureRecognizer.location(in: collectionView)),
            longpressController == nil {
            let key = currentPage[indexPath.section][indexPath.row]
            currentlyLongpressedKey = key
            switch key.type {
            case let .input(string, _):
                guard let longpressValues = longpressKeys(for: string),
                    longpressGestureRecognizer.state == .began else {
                        break
                }
                let longpressController = makeLongpressController(for: key, keys: longpressValues, at: indexPath)
                longpressController.delegate = self

                self.longpressController = longpressController
                let location = longpressGestureRecognizer.location(in: collectionView)
                longpressController.touchesBegan(location)
            case .keyboardMode:
                if longpressGestureRecognizer.state == .began {
                    showKeyboardModeOverlay(longpressGestureRecognizer, key: key)
                }

            case .spacebar:
                if longpressGestureRecognizer.state == .began {
                    let longpressController = LongPressCursorMovementController()
                    longpressController.delegate = self
                    self.longpressController = longpressController
                    collectionView.alpha = 0.4
                }
            case .backspace:
                // Cancel, the repeat trigger timing deals with this
                break
            case .returnkey(name: _):
                if longpressGestureRecognizer.state == .began {
                    showKeyboardModeOverlay(longpressGestureRecognizer, key: key)
                }
            default:
                delegate?.didTriggerHoldKey(key)
            }
        }
    }

    @objc func keyRepeatTimerDidTrigger() {
        if let activeKey = activeKey, activeKey.key.type.supportsRepeatTrigger {
            delegate?.didTriggerKey(activeKey.key)
            increaseKeyRepeatRateIfNeeded()
        }
    }

    private func increaseKeyRepeatRateIfNeeded() {
        if keyRepeatTimer?.timeInterval == KeyboardView.pauseBeforeRepeatTimeInterval {
            keyRepeatTimer?.invalidate()
            keyRepeatTimer = makeKeyRepeatTimer(timeInterval: KeyboardView.keyRepeatTimeInterval)
        }
    }

    private func longpressKeys(for key: String) -> [KeyDefinition]? {
        let longpressKeys = self.definition
        .longPress[key]?
        .compactMap({
            KeyDefinition(type: .input(key: $0, alternate: nil))
        })

        guard var keys = longpressKeys else {
            return nil
        }

        if !theme.form.usesIPadLayout {
            let originalKey = KeyDefinition(type: .input(key: key, alternate: nil))
            if keys.contains(where: { (keyDefinition) -> Bool in
                keyDefinition.type == originalKey.type
            }) {
                // Already contains this key. Do nothing.
            } else {
                // Add the originally pressed key to the list of long press options.
                keys = [originalKey] + keys
            }
        }

        return keys
    }

    // MARK: - CollectionView

    /// Each row's cell widths, left to right, rebuilt with the rows. They depend on the page, the width, the theme's
    /// side inset and the display scale, and each of those changes runs `update()`.
    private var rowCellWidths: [[CGFloat]]!
    /// The rows' heights and margins, rebuilt with the rows rather than for every cell. It depends on the theme, the
    /// page, the height and the display scale, and each of those changes runs `update()`.
    private var rowLayout: KeyRowLayout!
    /// A return key over two rows, if the page has one. Rebuilt with the rows.
    private var twoRowReturnKey: TwoRowReturnKey?

    /// The part of a return key over two rows at `indexPath`, if it is one.
    private func twoRowReturnKeyPart(at indexPath: IndexPath) -> TwoRowReturnKey.Part? {
        guard let returnKey = twoRowReturnKey else { return nil }
        if returnKey.isLowerPart(indexPath, in: currentPage) {
            return .lower
        }
        guard returnKey.isUpperPart(indexPath, in: currentPage) else { return nil }
        let lower = returnKey.lowerPart(in: currentPage)
        let upperCell = CGSize(width: rowCellWidths[indexPath.section][indexPath.item],
                               height: rowLayout.height(ofRow: indexPath.section))
        let lowerCell = CGSize(width: rowCellWidths[lower.section][lower.item], height: rowLayout.height(ofRow: lower.section))
        return .upper(lowerKey: TwoRowReturnKey.lowerKey(upperCell: upperCell, lowerCell: lowerCell,
                                                         lowerKeyMargins: keyMargins(at: lower)))
    }

    /// The key drawn at `indexPath`: for the lower part of a return key over two rows, its upper part, which draws the
    /// key, and otherwise the key there. Pressing either part presses the one key.
    func drawnKeyIndexPath(for indexPath: IndexPath) -> IndexPath {
        guard let returnKey = twoRowReturnKey, returnKey.isLowerPart(indexPath, in: currentPage) else {
            return indexPath
        }
        return returnKey.upperPart(in: currentPage)
    }

    private func calculateRows() {
        rowLayout = makeRowLayout()
        twoRowReturnKey = TwoRowReturnKey.find(in: currentPage)
        // Using self.bounds here, because self.collectionView.frame isnt correctly sized in iOS 10.
        rowCellWidths = currentPage.map { row in
            Self.cellWidths(forUnits: row.map(\.size.width), width: bounds.size.width,
                            sideInset: theme.keyArea.sideInset, scale: traitCollection.displayScale)
        }

        collectionView.reloadData()
    }

    func numberOfSections(in _: UICollectionView) -> Int {
        return currentPage.count
    }

    func collectionView(_: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return currentPage[section].count
    }

    func collectionView(_ collectionView: UICollectionView,
                        willDisplay cell: UICollectionViewCell,
                        forItemAt indexPath: IndexPath) {
        let key = currentPage[indexPath.section][indexPath.row]

        if key.type == .keyboard {
            keyboardButtonFrame = cell.frame
        }

        // Ensure cell active state matches current activeKey
        if let keyCell = cell as? KeyCell,
           let activeKey = activeKey,
           activeKey.indexPath == indexPath {
            keyCell.keyView?.active = true
        } else if let keyCell = cell as? KeyCell {
            keyCell.keyView?.active = false
        }
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: reuseIdentifier,
                                                            for: indexPath) as? KeyCell else {
            fatalError("Unable to cast to KeyCell")
        }
        let key = currentPage[indexPath.section][indexPath.row]

        let margins = keyMargins(at: indexPath)
        let isNumberRow = indexPath.section == 0 && rowLayout.hasShortNumberRow
        cell.configure(page: keyPage(for: key), key: key, theme: theme, traits: self.traitCollection, margins: margins,
                       isNumberRow: isNumberRow,
                       twoRowReturnKeyPart: twoRowReturnKeyPart(at: indexPath), side: side(ofItemAt: indexPath),
                       spaceBarLanguageLabel: spaceBarLanguageLabel(forItemAt: indexPath))

        if let swipeKeyView = cell.keyView, swipeKeyView.isSwipeKey {
            // FIXME: this is a code smell side effect bad idea.
            swipeKeyView.percentageAlternative = 0.0
        }

        return cell
    }

    /// Which half of the keyboard the key at `indexPath` is in, by the middle of its cell.
    /// The language label for the space bar at `indexPath`. The split keyboard's space bar is in two halves, and only
    /// the right one has the label.
    private func spaceBarLanguageLabel(forItemAt indexPath: IndexPath) -> String? {
        let row = currentPage[indexPath.section]
        let lastSpaceBar = row.lastIndex { if case .spacebar = $0.type { return true } else { return false } }
        return indexPath.item == lastSpaceBar ? definition.spaceBarLanguageLabel : nil
    }

    private func side(ofItemAt indexPath: IndexPath) -> KeyView.Side {
        let widths = rowCellWidths[indexPath.section]
        let middle = widths[..<indexPath.item].reduce(0, +) + widths[indexPath.item] / 2
        return middle < bounds.width / 2 ? .left : .right
    }

    func collectionView(_: UICollectionView, layout _: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        CGSize(width: rowCellWidths[indexPath.section][indexPath.item],
               height: rowLayout.height(ofRow: indexPath.section))
    }

    /// Widths of a row's cells. Each key gets a share of the key area by its units, and the first and last cells also
    /// take the side inset.
    ///
    /// Rather than rounding each width, this works out where each cell ends and rounds that to a whole pixel. Keys are
    /// then drawn sharply, neighbours meet exactly, and no key drifts more than half a pixel from where it belongs.
    static func cellWidths(forUnits units: [CGFloat], width: CGFloat, sideInset: CGFloat,
                           scale: CGFloat) -> [CGFloat] {
        let totalUnits = units.reduce(0, +)
        guard totalUnits > 0, width > 0 else { return units.map { _ in 0 } }
        let unitWidth = max(width - 2 * sideInset, 0) / totalUnits
        let scale = max(scale, 1)
        func roundedToPixel(_ x: CGFloat) -> CGFloat { (x * scale).rounded() / scale }

        // Where each cell ends, from the left of the view. The last one ends at the view's right edge.
        var unitsSoFar: CGFloat = 0
        var cellEnds = units.map { unit -> CGFloat in
            unitsSoFar += unit
            return roundedToPixel(sideInset + unitsSoFar * unitWidth)
        }
        cellEnds[cellEnds.count - 1] = width - lineFitTolerance

        // Each cell runs from where the one before it ends.
        let cellStarts = [0] + cellEnds.dropLast()
        return zip(cellStarts, cellEnds).map { start, end in end - start }
    }

    /// How far short of the view's edge a row stops. The flow layout moves a cell to a new line if the row is wider
    /// than the view by any amount, and at 3x its sums of thirds of a point come out a hair over even when the widths
    /// add up exactly. A ten-thousandth of a point is far too little to see.
    private static let lineFitTolerance: CGFloat = 0.0001

    /// The key area's side inset on the outer side of a row's first and last keys, and 0 elsewhere. Those keys' cells
    /// take the inset, so touches near the edges still land on a key.
    /// Space around the key at `indexPath` inside its cell: the row's share of the gaps above and below, the theme's
    /// margin at the sides, and at the ends of the row the side inset too.
    private func keyMargins(at indexPath: IndexPath) -> UIEdgeInsets {
        let vertical = rowLayout.keyMargins(forRow: indexPath.section)
        let sides = sideInsets(forItemAt: indexPath)
        return UIEdgeInsets(top: vertical.top,
                            left: theme.keyHorizontalMargin + sides.left,
                            bottom: vertical.bottom,
                            right: theme.keyHorizontalMargin + sides.right)
    }

    private func sideInsets(forItemAt indexPath: IndexPath) -> (left: CGFloat, right: CGFloat) {
        let sideInset = theme.keyArea.sideInset
        return (left: indexPath.item == 0 ? sideInset : 0,
                right: indexPath.item == currentPage[indexPath.section].count - 1 ? sideInset : 0)
    }

    private func makeRowLayout() -> KeyRowLayout {
        KeyRowLayout(metrics: theme.keyArea, rowCount: currentPage.count, startsWithNumberRow: startsWithNumberRow,
                     height: bounds.size.height, scale: traitCollection.displayScale)
    }

    /// Whether the current page's first row is a number row. Decided from the normal page, whose first row has the
    /// digits themselves, so the rows keep their heights on every page with as many rows.
    private var startsWithNumberRow: Bool {
        guard let normal = definition.currentDeviceLayout?.normal, normal.count == currentPage.count else {
            return false
        }
        return normal.startsWithNumberRow
    }

    func collectionView(_: UICollectionView, layout _: UICollectionViewLayout,
                        minimumInteritemSpacingForSectionAt _: Int) -> CGFloat {
        return 0
    }

    func collectionView(_: UICollectionView, layout _: UICollectionViewLayout, minimumLineSpacingForSectionAt _: Int) -> CGFloat {
        return 0
    }

    final class KeyCell: UICollectionViewCell {
        var keyView: KeyView?

        override init(frame: CGRect) {
            super.init(frame: frame)

            contentView.clipsToBounds = false
            contentView.translatesAutoresizingMaskIntoConstraints = false
            contentView.fill(superview: self)
        }

        func configure(page: KeyboardPage, key: KeyDefinition, theme: Theme, traits: UITraitCollection,
                       margins: UIEdgeInsets, isNumberRow: Bool, twoRowReturnKeyPart: TwoRowReturnKey.Part? = nil,
                       side: KeyView.Side? = nil, spaceBarLanguageLabel: String? = nil) {
            contentView.subviews.forEach { view in
                view.removeFromSuperview()
            }
            keyView = nil

            if case .spacer = key.type {
                let emptyview = UIView(frame: .zero)
                emptyview.translatesAutoresizingMaskIntoConstraints = false
                emptyview.backgroundColor = .clear
                contentView.addSubview(emptyview)
                emptyview.fill(superview: contentView)
            } else {
                let keyView = KeyView(page: page, key: key, theme: theme, traits: traits, margins: margins,
                                      isNumberRow: isNumberRow, twoRowReturnKeyPart: twoRowReturnKeyPart, side: side,
                                      spaceBarLanguageLabel: spaceBarLanguageLabel)
                // VoiceOver finds the key once, at its upper part.
                if twoRowReturnKeyPart != .lower, let accessibilityLabel = key.accessibilityLabel(for: page) {
                    keyView.isAccessibilityElement = true
                    keyView.accessibilityLabel = accessibilityLabel
                }
                keyView.translatesAutoresizingMaskIntoConstraints = false
                contentView.addSubview(keyView)
                keyView.fill(superview: contentView)
                self.keyView = keyView
            }
        }

        required init?(coder _: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }
    }
}

/// How the key rows fill the key area.
///
/// Rows get the key heights, gaps and insets of `KeyAreaMetrics`, rounded down to whole pixels so key edges are
/// crisp. If the area is too short for them, as for layouts with more rows than usual, the keys shrink to fit. Any
/// space left over goes above the top row, so the bottom row stays where the metrics put it. Each row's cell takes
/// the whole strip around its keys, including its share of the gaps, so every touch lands in a row.
struct KeyRowLayout {
    /// Height of the keys in each row.
    let keyHeights: [CGFloat]
    let topInset: CGFloat
    let bottomInset: CGFloat
    /// The gap between rows, split into the space below one row's keys and above the next row's.
    private let gapAbove: CGFloat
    private let gapBelow: CGFloat

    /// Whether the first row is a number row drawn shorter than the others.
    let hasShortNumberRow: Bool

    /// - Parameters:
    ///   - startsWithNumberRow: Whether the first row is a number row.
    ///   - scale: Pixels per point of the screen the keys are drawn on.
    init(metrics: KeyAreaMetrics, rowCount: Int, startsWithNumberRow: Bool = false, height: CGFloat, scale: CGFloat) {
        let scale = max(scale, 1)
        func pixelFloor(_ value: CGFloat) -> CGFloat {
            (max(value, 0) * scale).rounded(.down) / scale
        }

        hasShortNumberRow = metrics.shortNumberRowKeyHeight(rowCount: rowCount,
                                                            startsWithNumberRow: startsWithNumberRow) != nil

        // The insets and gaps, in whole pixels.
        gapBelow = pixelFloor(metrics.rowGap / 2)
        gapAbove = pixelFloor(metrics.rowGap - gapBelow)
        bottomInset = pixelFloor(metrics.bottomInset)
        let topInset = pixelFloor(metrics.topInset)
        let spacing = topInset + CGFloat(max(rowCount - 1, 0)) * (gapAbove + gapBelow) + bottomInset

        // The keys get the rest, shrunk in proportion if they don't fit.
        let naturalKeyHeights = metrics.keyHeights(rowCount: rowCount, startsWithNumberRow: startsWithNumberRow)
        let naturalKeys = naturalKeyHeights.reduce(0, +)
        let spaceForKeys = max(height - spacing, 0)
        let shrink = naturalKeys > spaceForKeys ? spaceForKeys / naturalKeys : 1
        keyHeights = naturalKeyHeights.map { pixelFloor($0 * shrink) }

        // Whatever is left over goes above the top row.
        self.topInset = topInset + pixelFloor(height - spacing - keyHeights.reduce(0, +))
    }

    func height(ofRow row: Int) -> CGFloat {
        guard keyHeights.indices.contains(row) else {
            return 0
        }
        let margins = keyMargins(forRow: row)
        return margins.top + keyHeights[row] + margins.bottom
    }

    /// Space above and below the keys within the row's cell.
    func keyMargins(forRow row: Int) -> (top: CGFloat, bottom: CGFloat) {
        (top: row == 0 ? topInset : gapAbove,
         bottom: row == keyHeights.count - 1 ? bottomInset : gapBelow)
    }
}
