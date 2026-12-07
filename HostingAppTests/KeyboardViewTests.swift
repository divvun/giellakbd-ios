@testable import BaseKeyboard
import XCTest

final class KeyboardViewTests: XCTestCase {
    private var window: UIWindow!
    private var sut: KeyboardView!
    private var widthConstraint: NSLayoutConstraint!
    private let traits = UITraitCollection(userInterfaceIdiom: .phone)

    override func setUpWithError() throws {
        try super.setUpWithError()
        window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.isHidden = false
        sut = KeyboardView(definition: try makeDefinition(), theme: Theme.current(for: traits, device: .current))
        // Size the view with Auto Layout, as the keyboard does, so size changes go through `bounds`.
        sut.translatesAutoresizingMaskIntoConstraints = false
        window.addSubview(sut)
        sut.topAnchor.constraint(equalTo: window.topAnchor).isActive = true
        sut.leftAnchor.constraint(equalTo: window.leftAnchor).isActive = true
        sut.heightAnchor.constraint(equalToConstant: 216).isActive = true
        widthConstraint = sut.widthAnchor.constraint(equalToConstant: 390)
        widthConstraint.isActive = true
        layout()
    }

    override func tearDown() {
        sut.removeFromSuperview()
        sut = nil
        window = nil
        super.tearDown()
    }

    // MARK: - Pages show the right keys

    func test_initialPage_showsNormalKeys() {
        XCTAssertEqual(sut.page, .normal)
        XCTAssertEqual(inputLabels(), ["q", "w", "e", "a", "z"])
    }

    func test_shiftedPage_showsShiftedKeys() {
        sut.page = .shifted
        layout()
        XCTAssertEqual(inputLabels(), ["Q", "W", "E", "A", "Z"])
    }

    func test_capslockPage_showsShiftedKeys() {
        sut.page = .capslock
        layout()
        XCTAssertEqual(inputLabels(), ["Q", "W", "E", "A", "Z"])
    }

    func test_symbolPages_showSymbolKeys() {
        sut.page = .symbols1
        layout()
        XCTAssertEqual(inputLabels(), ["1", "2", "3"])

        sut.page = .symbols2
        layout()
        XCTAssertEqual(inputLabels(), ["[", "]", "{"])
    }

    func test_returningToNormalPage_showsNormalKeysAgain() {
        sut.page = .shifted
        layout()
        sut.page = .normal
        layout()
        XCTAssertEqual(inputLabels(), ["q", "w", "e", "a", "z"])
    }

    func test_changingPage_rebuildsKeys() {
        let before = keyViewIDs()
        sut.page = .shifted
        layout()
        XCTAssertTrue(Set(before).isDisjoint(with: keyViewIDs()))
    }

    // MARK: - Theme and size changes still apply

    // MARK: - Popups

    func test_pressingAKey_showsAJoinedPopup_onIOS18() throws {
        try press(IndexPath(row: 1, section: 1), design: .iOS18)
        XCTAssertTrue(try XCTUnwrap(sut.overlays.values.first) is KeyOverlayView)
    }

    func test_pressingAKey_showsAFloatingPopupJustAboveIt_onIOS26() throws {
        // The middle row's "a", with room above it and away from the edges.
        let indexPath = IndexPath(row: 1, section: 1)
        try press(indexPath, design: .iOS26)
        let popup = try XCTUnwrap(sut.overlays.values.first)
        let key = keyFrame(at: indexPath)
        XCTAssertTrue(popup is FloatingKeyPopup)
        XCTAssertEqual(popup.frame.midX, key.midX, accuracy: 0.5)
        XCTAssertEqual(popup.frame.maxY, key.minY - 10.0 / 3.0, accuracy: 0.5)
    }

    func test_lettingGoOfAKey_removesItsPopupAtOnce() throws {
        try press(IndexPath(row: 1, section: 2), design: .iOS26)
        sut.popupShownAt = CACurrentMediaTime() - 0.1
        sut.activeKey = nil
        XCTAssertTrue(sut.overlays.isEmpty)
    }

    func test_lettingGoOfAKey_keepsItsPopupForTheMinimumTime_afterAVeryQuickTap() throws {
        try press(IndexPath(row: 1, section: 2), design: .iOS26)
        sut.activeKey = nil
        XCTAssertFalse(sut.overlays.isEmpty)

        let gone = expectation(description: "popup removed")
        DispatchQueue.main.asyncAfter(deadline: .now() + KeyboardView.minimumPopupDuration + 0.05) { gone.fulfill() }
        wait(for: [gone], timeout: 1)
        XCTAssertTrue(sut.overlays.isEmpty)
    }

    func test_pressingAKeyWithoutAPopup_removesAVeryQuickTapsPopup() throws {
        try press(IndexPath(row: 1, section: 2), design: .iOS26)
        sut.activeKey = nil
        sut.activeKey = KeyboardView.ActiveKey(key: KeyDefinition(type: .shift), indexPath: IndexPath(row: 0, section: 1))
        XCTAssertTrue(sut.overlays.isEmpty)
    }

    func test_draggingFromALetterOntoAKeyWithoutAPopup_removesTheLettersPopup() throws {
        try press(IndexPath(row: 1, section: 2), design: .iOS26)
        // As touchesMoved does when the finger slides onto the bottom row's keyboard key, then lifts.
        sut.activeKey = KeyboardView.ActiveKey(key: KeyDefinition(type: .keyboard), indexPath: IndexPath(row: 0, section: 2))
        XCTAssertTrue(sut.overlays.isEmpty, "while over the key")
        sut.activeKey = nil
        XCTAssertTrue(sut.overlays.isEmpty, "after letting go")
    }

    func test_aTranslucentPopup_hidesTheKeysAndBannerUnderIt_untilItGoes() throws {
        // Dark mode's popup is translucent, so the keys, and the banner beside the keyboard, must not draw under it.
        let banner = UIView(frame: CGRect(x: 0, y: 0, width: 390, height: 40))
        window.addSubview(banner)
        let indexPath = IndexPath(row: 1, section: 2)
        try press(indexPath, theme: iPhoneTheme(.iOS26, appearance: .dark))
        XCTAssertNotNil(banner.layer.mask)
        let popup = try XCTUnwrap(sut.overlays.values.first)
        let mask = try XCTUnwrap(collectionView.layer.mask as? CAShapeLayer)
        let path = try XCTUnwrap(mask.path)
        let inPopup = popup.convert(CGPoint(x: popup.bounds.midX, y: popup.bounds.midY), to: collectionView)
        XCTAssertFalse(path.contains(inPopup, using: .evenOdd), "under the popup")
        let key = keyFrame(at: indexPath)
        XCTAssertTrue(path.contains(CGPoint(x: key.midX, y: key.midY), using: .evenOdd), "the pressed key")

        sut.popupShownAt = CACurrentMediaTime() - 1
        sut.activeKey = nil
        XCTAssertNil(collectionView.layer.mask)
        XCTAssertNil(banner.layer.mask)
    }

    func test_aLightPopupsShadow_staysOutsideIt() throws {
        // The popup is translucent, so a shadow drawn under it would darken it.
        try press(IndexPath(row: 1, section: 2), design: .iOS26)
        let popup = try XCTUnwrap(sut.overlays.values.first)
        let shadow = try XCTUnwrap(popup.layer.sublayers?.first { $0.shadowOpacity > 0 })
        let path = try XCTUnwrap((shadow.mask as? CAShapeLayer)?.path)
        XCTAssertFalse(path.contains(CGPoint(x: popup.bounds.midX, y: popup.bounds.midY), using: .evenOdd), "inside")
        XCTAssertTrue(path.contains(CGPoint(x: popup.bounds.midX, y: popup.bounds.maxY + 5), using: .evenOdd), "below")
    }

    func test_aDarkPopup_hasNoShadow() throws {
        try press(IndexPath(row: 1, section: 2), theme: iPhoneTheme(.iOS26, appearance: .dark))
        let popup = try XCTUnwrap(sut.overlays.values.first)
        XCTAssertEqual(popup.layer.shadowOpacity, 0)
        XCTAssertFalse(popup.layer.sublayers?.contains { $0.shadowOpacity > 0 } ?? false)
    }

    func test_longpressKeys_keepEachRowOnOneLine_whenTheKeysAreAFractionalWidth() throws {
        // Northern Sámi: 11 keys a row make long-press keys (395 / 11) - 2 pt wide, and o has two rows of six.
        let top = ["á", "š", "e", "r", "t", "y", "u", "i", "o", "p", "ŋ"]
        let definition = try makeDefinition(
            normal: [top, ["a", "s", "d"], ["_keyboard", "z"]],
            longPress: ["o": ["ø", "ö", "ó", "ò", "ô", "õ", "ō", "ọ", "ȯ", "ő", "œ"]])
        show(definition, theme: iPhoneTheme(.iOS26), width: 402, top: 200)

        let indexPath = IndexPath(row: 8, section: 0)
        let cell = try XCTUnwrap(collectionView.cellForItem(at: indexPath))
        sut.activeKey = KeyboardView.ActiveKey(key: KeyDefinition(type: .input(key: "o", alternate: nil)),
                                               indexPath: indexPath)
        let gesture = LongPressStub()
        gesture.point = CGPoint(x: cell.frame.midX, y: cell.frame.midY)
        sut.touchesFoundLongpress(gesture)

        let popup = try XCTUnwrap(sut.overlays.values.first)
        XCTAssertEqual(popup.frame.height, 2 * 32 + 20, accuracy: 0.001, "two tightly stacked rows")
        let keys = try XCTUnwrap(descendants(UICollectionView.self, in: popup).first)
        keys.layoutIfNeeded()
        for section in 0..<2 {
            let frames = (0..<6).compactMap { keys.layoutAttributesForItem(at: IndexPath(row: $0, section: section))?.frame }
            XCTAssertEqual(Set(frames.map(\.minY)).count, 1, "row \(section) is on one line")
            XCTAssertTrue(frames.allSatisfy { keys.bounds.contains($0.insetBy(dx: 0.01, dy: 0.01)) }, "row \(section)")
        }

        // There's no room above the top row, so the keys cover the pressed key; the finger still starts on its option.
        let selected = keys.visibleCells.compactMap { $0 as? LongPressOverlayController.LongpressKeyCell }
            .filter(\.isSelectedKey)
        XCTAssertEqual(selected.map { $0.label.text }, ["o"])
        XCTAssertEqual(selected.first.flatMap { keys.indexPath(for: $0) }, IndexPath(row: 5, section: 1))
    }

    func test_updateTheme_rebuildsKeysOnSamePage() {
        let before = keyViewIDs()
        sut.updateTheme(theme: Theme.current(for: traits, device: .current))
        layout()
        XCTAssertEqual(sut.page, .normal)
        XCTAssertTrue(Set(before).isDisjoint(with: keyViewIDs()))
    }

    func test_resizing_relaysOutKeysToNewWidth() {
        widthConstraint.constant = 600
        layout()
        // The first row has three keys of width 1. The first key's cell also takes the side inset.
        let sideInset = Theme.current(for: traits, device: .current).keyArea.sideInset
        let firstKey = collectionView.cellForItem(at: IndexPath(item: 0, section: 0))
        XCTAssertEqual(firstKey?.frame.width ?? 0, (600 - 2 * sideInset) / 3 + sideInset, accuracy: 0.5)
    }

    func test_resizing_rebuildsKeys() {
        let before = keyViewIDs()
        widthConstraint.constant = 600
        layout()
        XCTAssertTrue(Set(before).isDisjoint(with: keyViewIDs()))
    }

    // MARK: - Globe button

    func test_globeButton_coversKeyboardKey() {
        XCTAssertEqual(globeButtons().count, 1)
        XCTAssertEqual(globeButtons().first?.frame, keyboardKeyCell()?.frame)
    }

    func test_globeButton_survivesPageChanges() {
        for page: KeyboardPage in [.shifted, .shifted, .normal, .normal] {
            sut.page = page
            layout()
            XCTAssertEqual(globeButtons().count, 1, "after setting page to \(page)")
            XCTAssertEqual(globeButtons().first?.frame, keyboardKeyCell()?.frame)
        }
    }

    // MARK: - Redundant updates don't rebuild keys

    func test_settingSamePage_doesNotRebuildKeys() {
        let before = keyViewIDs()
        sut.page = .normal
        layout()
        XCTAssertEqual(keyViewIDs(), before)
    }

    func test_settingSameShiftedPage_doesNotRebuildKeys() {
        sut.page = .shifted
        layout()
        let before = keyViewIDs()
        sut.page = .shifted
        layout()
        XCTAssertEqual(keyViewIDs(), before)
        XCTAssertEqual(inputLabels(), ["Q", "W", "E", "A", "Z"])
    }

    func test_settingSameBounds_doesNotRebuildKeys() {
        let before = keyViewIDs()
        sut.bounds = sut.bounds
        layout()
        XCTAssertEqual(keyViewIDs(), before)
    }

    func test_movingWithoutResizing_doesNotRebuildKeys() {
        let before = keyViewIDs()
        sut.bounds = CGRect(origin: CGPoint(x: 0, y: 10), size: sut.bounds.size)
        layout()
        XCTAssertEqual(keyViewIDs(), before)
    }

    // MARK: - Row layout

    private let phoneKeys = KeyAreaMetrics(keyHeight: 43, rowGap: 11, topInset: 8, bottomInset: 0)
    private let numberRowKeys = KeyAreaMetrics(keyHeight: 61, numberRowKeyHeight: 45.5, rowGap: 7, topInset: 8,
                                               bottomInset: 4)

    func test_rowLayout_rowsFillTheKeyArea_forEveryRowCount() {
        for rowCount in [3, 4, 5, 6] {
            let height = phoneKeys.height(rowCount: rowCount)
            let sut = KeyRowLayout(metrics: phoneKeys, rowCount: rowCount, height: height, scale: 3)
            XCTAssertEqual(totalHeight(sut, rowCount: rowCount), height, accuracy: 0.001, "\(rowCount) rows")
            XCTAssertEqual(sut.keyHeights, Array(repeating: 43, count: rowCount), "\(rowCount) rows")
        }
    }

    func test_rowLayout_keyEdgesAreOnWholePixels() {
        // Fitted key areas share a height between the rows, which gives fractional key heights.
        let fitted = KeyAreaMetrics(keyHeight: 42.25, rowGap: 11, topInset: 5.5, bottomInset: 5.5)
        for scale: CGFloat in [2, 3] {
            let sut = KeyRowLayout(metrics: fitted, rowCount: 4, height: 214, scale: scale)
            for edge in keyEdges(sut, rowCount: 4) {
                XCTAssertEqual((edge * scale).rounded(), edge * scale, accuracy: 0.0001, "edge \(edge) at \(scale)x")
            }
            XCTAssertLessThanOrEqual(totalHeight(sut, rowCount: 4), 214 + 0.001)
        }
    }

    func test_rowLayout_putsSpareHeightAboveTheTopRow() {
        let sut = KeyRowLayout(metrics: phoneKeys, rowCount: 4, height: 220, scale: 3)
        XCTAssertEqual(sut.keyHeights, [43, 43, 43, 43])
        XCTAssertEqual(sut.topInset, 15)
        XCTAssertEqual(sut.bottomInset, 0)
    }

    func test_rowLayout_shrinksKeysToFit_whenTheAreaIsTooShort() {
        let sut = KeyRowLayout(metrics: phoneKeys, rowCount: 5, height: 200, scale: 3)
        XCTAssertEqual(Set(sut.keyHeights).count, 1, "rows keep equal heights")
        XCTAssertLessThan(sut.keyHeights[0], 43)
        XCTAssertLessThanOrEqual(totalHeight(sut, rowCount: 5), 200 + 0.001)
        XCTAssertEqual(sut.bottomInset, 0)
    }

    func test_rowLayout_numberRowIsShorter_onLayoutsWithANumberRow() {
        let height = numberRowKeys.height(rowCount: 5, startsWithNumberRow: true)
        let sut = KeyRowLayout(metrics: numberRowKeys, rowCount: 5, startsWithNumberRow: true, height: height, scale: 2)
        XCTAssertEqual(sut.keyHeights, [45.5, 61, 61, 61, 61])
        XCTAssertEqual(sut.topInset, 8)
        XCTAssertTrue(sut.hasShortNumberRow)
    }

    func test_rowLayout_numberRowStaysShorter_whenKeysShrink() {
        let sut = KeyRowLayout(metrics: numberRowKeys, rowCount: 6, startsWithNumberRow: true, height: 380, scale: 2)
        XCTAssertLessThan(sut.keyHeights[0], sut.keyHeights[1])
        XCTAssertEqual(Set(sut.keyHeights.dropFirst()).count, 1)
        XCTAssertLessThanOrEqual(totalHeight(sut, rowCount: 6), 380 + 0.001)
    }

    func test_rowLayout_aNumberRowOnItsOwn_isFullHeight() {
        // Neither the short keys nor, through hasShortNumberRow, the number row's font.
        let height = numberRowKeys.height(rowCount: 1, startsWithNumberRow: true)
        let sut = KeyRowLayout(metrics: numberRowKeys, rowCount: 1, startsWithNumberRow: true, height: height, scale: 2)
        XCTAssertEqual(sut.keyHeights, [61])
        XCTAssertFalse(sut.hasShortNumberRow)
    }

    func test_rowLayout_everyRowIsFullHeight_withoutANumberRow() {
        // Some 13-inch iPad layouts, such as Kildin Sami's, put letters where the number row usually is.
        let sut = KeyRowLayout(metrics: numberRowKeys, rowCount: 5, height: numberRowKeys.height(rowCount: 5), scale: 2)
        XCTAssertEqual(sut.keyHeights, [61, 61, 61, 61, 61])
        XCTAssertFalse(sut.hasShortNumberRow)
    }

    func test_startsWithNumberRow_whenMostOfTheFirstRowIsDigits() {
        func rows(_ first: [String]) -> [[KeyDefinition]] {
            [first.map { KeyDefinition(type: .input(key: $0, alternate: nil)) } + [KeyDefinition(type: .backspace)],
             [KeyDefinition(type: .input(key: "q", alternate: nil))]]
        }
        XCTAssertTrue(rows(["'", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "+", "´"]).startsWithNumberRow)
        XCTAssertFalse(rows(["а̄", "я̄", "ӯ", "ю̄", "е̄", "о̄", "ӣ", "э̄", "ӭ", "ӓ", "ҍ", "ъ"]).startsWithNumberRow)
        XCTAssertFalse(rows(["q", "w", "e", "1"]).startsWithNumberRow)
    }

    func test_bottomRowKeys_endAtTheKeyAreaInset() {
        let theme = Theme.current(for: traits, device: .current)
        let lastRow = collectionView.numberOfSections - 1
        let frame = keyFrame(at: IndexPath(item: 1, section: lastRow))
        XCTAssertEqual(frame.maxY, sut.bounds.maxY - theme.keyArea.bottomInset, accuracy: 0.5)
    }

    func test_keys_areOnWholePixels() {
        let scale = sut.traitCollection.displayScale
        for section in 0..<collectionView.numberOfSections {
            let frame = keyFrame(at: IndexPath(item: 0, section: section))
            for edge in [frame.minY, frame.maxY] {
                XCTAssertEqual((edge * scale).rounded(), edge * scale, accuracy: 0.01, "row \(section) edge \(edge)")
            }
        }
    }

    func test_outerKeys_areInsetFromTheEdges_butTheirCellsReachThem() throws {
        let theme = Theme.current(for: traits, device: .current)
        let row = collectionView.numberOfItems(inSection: 0)
        let first = try XCTUnwrap(collectionView.cellForItem(at: IndexPath(item: 0, section: 0)))
        let last = try XCTUnwrap(collectionView.cellForItem(at: IndexPath(item: row - 1, section: 0)))

        XCTAssertEqual(first.frame.minX, 0, accuracy: 0.5)
        XCTAssertEqual(keyFrame(at: IndexPath(item: 0, section: 0)).minX,
                       theme.keyHorizontalMargin + theme.keyArea.sideInset, accuracy: 0.5)
        XCTAssertEqual(last.frame.maxX, sut.bounds.maxX, accuracy: 1)
        XCTAssertEqual(keyFrame(at: IndexPath(item: row - 1, section: 0)).maxX,
                       last.frame.maxX - theme.keyHorizontalMargin - theme.keyArea.sideInset, accuracy: 0.5)
    }

    func test_numberRowKeys_useTheNumberRowFont_whenTheNumberRowIsShort() throws {
        // The short number row is only on 13-inch iPads.
        let theme = ThemeFactory.make(appearance: .light, design: .iOS26,
                                      device: DeviceContext(device: .iPadPro13M4, isLandscape: false),
                                      traits: UITraitCollection(userInterfaceIdiom: .pad))
        XCTAssertNotNil(theme.keyArea.shortNumberRowKeyHeight(rowCount: 3, startsWithNumberRow: true),
                        "test assumes a short number row")
        try showNumberRowLayout(theme: theme)
        XCTAssertEqual(Set(labelFonts(inRow: 0)), [theme.numberRowKeyFont])
        XCTAssertFalse(labelFonts(inRow: 1).contains(theme.numberRowKeyFont))
    }

    func test_numberRowKeys_useTheUsualFont_whenTheNumberRowIsFullHeight() throws {
        let theme = Theme.current(for: traits, device: .current)
        XCTAssertNil(theme.keyArea.shortNumberRowKeyHeight(rowCount: 3, startsWithNumberRow: true),
                     "test assumes iPhones have no short number row")
        try showNumberRowLayout(theme: theme)
        XCTAssertFalse(labelFonts(inRow: 0).contains(theme.numberRowKeyFont))
    }

    private func showNumberRowLayout(theme: Theme) throws {
        show(try makeDefinition(normal: [["1", "2", "3"], ["q", "w", "e"], ["a", "s"]]), theme: theme, width: 390)
    }

    /// Replaces `sut` with a 216 pt-tall keyboard for `definition`, `top` points below the window's top.
    private func show(_ definition: KeyboardDefinition, theme: Theme, width: CGFloat, top: CGFloat = 0) {
        sut.removeFromSuperview()
        sut = KeyboardView(definition: definition, theme: theme)
        sut.translatesAutoresizingMaskIntoConstraints = false
        window.addSubview(sut)
        NSLayoutConstraint.activate([
            sut.topAnchor.constraint(equalTo: window.topAnchor, constant: top),
            sut.leftAnchor.constraint(equalTo: window.leftAnchor),
            sut.heightAnchor.constraint(equalToConstant: 216),
            sut.widthAnchor.constraint(equalToConstant: width)
        ])
        layout()
    }

    /// A light theme for an iPhone 17 Pro in portrait.
    private func iPhoneTheme(_ design: KeyboardDesign, appearance: KeyboardAppearance = .light) -> Theme {
        ThemeFactory.make(appearance: appearance, design: design,
                          device: DeviceContext(device: .iPhone17Pro, isLandscape: false), traits: traits)
    }

    /// Every view of type `T` inside `view`, not looking inside those it finds.
    private func descendants<T: UIView>(_: T.Type, in view: UIView) -> [T] {
        view.subviews.flatMap { ($0 as? T).map { [$0] } ?? descendants(T.self, in: $0) }
    }

    /// Fonts of the labels on the input keys in a row.
    private func labelFonts(inRow row: Int) -> [UIFont] {
        return collectionView.indexPathsForVisibleItems.filter { $0.section == row }
            .compactMap { (collectionView.cellForItem(at: $0) as? KeyboardView.KeyCell)?.keyView }
            .flatMap { descendants(UILabel.self, in: $0) }.map(\.font)
    }

    private func keyFrame(at indexPath: IndexPath) -> CGRect {
        let cell = collectionView.cellForItem(at: indexPath) as? KeyboardView.KeyCell
        let key = cell?.keyView?.contentView
        return key.map { $0.convert($0.bounds, to: sut) } ?? .null
    }

    private func totalHeight(_ layout: KeyRowLayout, rowCount: Int) -> CGFloat {
        (0..<rowCount).map { layout.height(ofRow: $0) }.reduce(0, +)
    }

    /// The top and bottom edge of every row's keys, measured from the top of the key area.
    private func keyEdges(_ layout: KeyRowLayout, rowCount: Int) -> [CGFloat] {
        var rowTop: CGFloat = 0
        var edges: [CGFloat] = []
        for row in 0..<rowCount {
            let keyTop = rowTop + layout.keyMargins(forRow: row).top
            edges += [keyTop, keyTop + layout.keyHeights[row]]
            rowTop += layout.height(ofRow: row)
        }
        return edges
    }

    // MARK: - Helpers

    /// Presses the input key at `indexPath` with a theme for `design`, as a touch would.
    private func press(_ indexPath: IndexPath, design: KeyboardDesign) throws {
        try press(indexPath, theme: iPhoneTheme(design))
    }

    private func press(_ indexPath: IndexPath, theme: Theme) throws {
        sut.updateTheme(theme: theme)
        layout()
        let label = try XCTUnwrap(
            (collectionView.cellForItem(at: indexPath) as? KeyboardView.KeyCell)?.keyView?.accessibilityLabel)
        sut.activeKey = KeyboardView.ActiveKey(key: KeyDefinition(type: .input(key: label, alternate: nil)),
                                               indexPath: indexPath)
    }

    private var collectionView: UICollectionView {
        sut.subviews.compactMap { $0 as? UICollectionView }.first!
    }

    private func layout() {
        window.layoutIfNeeded()
        sut.layoutIfNeeded()
        collectionView.layoutIfNeeded()
    }

    private func keyViews() -> [KeyView] {
        collectionView.indexPathsForVisibleItems.sorted().compactMap {
            (collectionView.cellForItem(at: $0) as? KeyboardView.KeyCell)?.keyView
        }
    }

    private func keyViewIDs() -> [ObjectIdentifier] {
        keyViews().map(ObjectIdentifier.init)
    }

    /// Labels of the letter and symbol keys, excluding the system row.
    func test_spaceBarLanguageLabel_isTheLocalesLanguage() {
        XCTAssertEqual(KeyboardDefinition.spaceBarLanguageLabel(forLocale: "se"), "SE")
        XCTAssertEqual(KeyboardDefinition.spaceBarLanguageLabel(forLocale: "smj"), "SMJ")
        XCTAssertEqual(KeyboardDefinition.spaceBarLanguageLabel(forLocale: "se-NO"), "SE")
        XCTAssertEqual(KeyboardDefinition.spaceBarLanguageLabel(forLocale: "sr_Latn"), "SR")
    }

    /// The split keyboard's space bar is in two halves, and only the right one has the label.
    func test_rowWithTwoSpaceBars_labelsOnlyTheRightOne() throws {
        let theme = Theme.current(for: traits, device: .current)
        try XCTSkipUnless(theme.spaceBarLanguageLabel != nil, "The language label is from iOS 26")
        sut.removeFromSuperview()
        sut = KeyboardView(definition: try makeDefinition(normal: [["q", "w", "e"], ["_spacebar", "_spacebar"],
                                                                   ["_keyboard", "z"]]),
                           theme: theme)
        sut.translatesAutoresizingMaskIntoConstraints = false
        window.addSubview(sut)
        NSLayoutConstraint.activate([
            sut.topAnchor.constraint(equalTo: window.topAnchor),
            sut.leftAnchor.constraint(equalTo: window.leftAnchor),
            sut.heightAnchor.constraint(equalToConstant: 216),
            sut.widthAnchor.constraint(equalToConstant: 390)
        ])
        layout()

        let spaceBars = (0..<2).map { collectionView.cellForItem(at: IndexPath(item: $0, section: 1)) as? KeyboardView.KeyCell }
        let labels = spaceBars.map { cell in
            cell.flatMap { $0.keyView }.map { view in
                Self.descendants(UILabel.self, in: view).compactMap(\.text).filter { !$0.isEmpty }
            }
        }
        XCTAssertEqual(labels, [[], ["TT"]])
    }

    private static func descendants<T: UIView>(_: T.Type, in view: UIView) -> [T] {
        view.subviews.flatMap { (($0 as? T).map { [$0] } ?? []) + descendants(T.self, in: $0) }
    }

    private func inputLabels() -> [String] {
        let inputSections = collectionView.numberOfSections - 1
        return collectionView.indexPathsForVisibleItems.sorted()
            .filter { $0.section < inputSections }
            .compactMap { (collectionView.cellForItem(at: $0) as? KeyboardView.KeyCell)?.keyView?.accessibilityLabel }
            .filter { $0.count == 1 }
    }

    private func globeButtons() -> [UIButton] {
        sut.subviews.compactMap { $0 as? UIButton }
    }

    private func keyboardKeyCell() -> UICollectionViewCell? {
        // `_keyboard` is the first key of the third row in the test layout.
        collectionView.cellForItem(at: IndexPath(item: 0, section: 2))
    }

    private func makeDefinition(normal: [[String]] = [["q", "w", "e"], ["_shift", "a", "_backspace"],
                                                      ["_keyboard", "z"]],
                                longPress: [String: [String]] = [:]) throws -> KeyboardDefinition {
        let normalJSON = String(decoding: try JSONEncoder().encode(normal), as: UTF8.self)
        let longPressJSON = String(decoding: try JSONEncoder().encode(longPress), as: UTF8.self)
        let json = """
        {
            "name": "Test",
            "locale": "tt",
            "space": "space",
            "return": "return",
            "iphone": {
                "normal": \(normalJSON),
                "shifted": [["Q", "W", "E"], ["_shift", "A", "_backspace"], ["_keyboard", "Z"]],
                "symbols-1": [["1", "2", "3"]],
                "symbols-2": [["[", "]", "{"]]
            },
            "longPress": \(longPressJSON)
        }
        """
        let raw = try JSONDecoder().decode(RawKeyboardDefinition.self, from: Data(json.utf8))
        return try KeyboardDefinition(fromRaw: raw, traits: traits, needsInputModeSwitchKey: false)
    }

    /// A long press that has just begun at a fixed point.
    private final class LongPressStub: UILongPressGestureRecognizer {
        var point: CGPoint = .zero
        override var state: UIGestureRecognizer.State {
            get { .began }
            set {}
        }
        override func location(in _: UIView?) -> CGPoint { point }
    }
}

/// How the flow layout places a row's keys across the width: every key on one line, with edges on whole pixels.
@available(iOS 17.0, *)
final class KeyRowWidthTests: XCTestCase {
    private var window: UIWindow!
    private var sut: KeyboardView!
    private var widthConstraint: NSLayoutConstraint!
    private let traits = UITraitCollection(userInterfaceIdiom: .phone)

    /// Widths of iPhones and iPads in portrait and landscape that don't divide evenly by the rows' key counts.
    private let widths: [CGFloat] = [375, 393, 402, 440, 874, 1194, 1366]

    override func setUpWithError() throws {
        try super.setUpWithError()
        window = UIWindow(frame: CGRect(x: 0, y: 0, width: 1400, height: 1000))
        window.isHidden = false
        sut = KeyboardView(definition: try makeDefinition(), theme: Theme.current(for: traits, device: .current))
        sut.translatesAutoresizingMaskIntoConstraints = false
        window.addSubview(sut)
        sut.topAnchor.constraint(equalTo: window.topAnchor).isActive = true
        sut.leftAnchor.constraint(equalTo: window.leftAnchor).isActive = true
        sut.heightAnchor.constraint(equalToConstant: 216).isActive = true
        widthConstraint = sut.widthAnchor.constraint(equalToConstant: 402)
        widthConstraint.isActive = true
    }

    override func tearDown() {
        sut.removeFromSuperview()
        sut = nil
        window = nil
        super.tearDown()
    }

    func test_everyRowStaysOnOneLine() {
        forEachWidthAndScale { width, scale in
            for (section, frames) in cellFrames().enumerated() {
                XCTAssertEqual(Set(frames.map(\.minY)).count, 1,
                               "row \(section) wrapped at \(width) pt, \(scale)x: \(frames.map(\.minY))")
            }
        }
    }

    func test_everyRowFillsTheWidth() {
        forEachWidthAndScale { width, scale in
            for (section, frames) in cellFrames().enumerated() {
                XCTAssertEqual(frames.first?.minX ?? -1, 0, accuracy: 0.001, "row \(section) at \(width) pt, \(scale)x")
                XCTAssertEqual(frames.last?.maxX ?? -1, width, accuracy: 0.001, "row \(section) at \(width) pt, \(scale)x")
            }
        }
    }

    func test_keyEdges_areOnWholePixels() {
        forEachWidthAndScale { width, scale in
            for (section, frames) in cellFrames().enumerated() {
                let edges = frames.flatMap { [$0.minX, $0.maxX] }
                let offPixel = edges.filter { abs(($0 * scale).rounded() - $0 * scale) > 0.01 }
                XCTAssertTrue(offPixel.isEmpty, "row \(section) at \(width) pt, \(scale)x: edges off a pixel \(offPixel)")
            }
        }
    }

    private func forEachWidthAndScale(_ check: (CGFloat, CGFloat) -> Void) {
        for scale: CGFloat in [2, 3] {
            sut.traitOverrides.displayScale = scale
            for width in widths {
                widthConstraint.constant = width
                window.layoutIfNeeded()
                sut.layoutIfNeeded()
                collectionView.layoutIfNeeded()
                XCTAssertEqual(sut.traitCollection.displayScale, scale)
                check(width, scale)
            }
        }
    }

    /// Each row's cell frames, left to right.
    private func cellFrames() -> [[CGRect]] {
        (0..<collectionView.numberOfSections).map { section in
            (0..<collectionView.numberOfItems(inSection: section)).compactMap {
                collectionView.layoutAttributesForItem(at: IndexPath(item: $0, section: section))?.frame
            }.sorted { $0.minX < $1.minX }
        }
    }

    private var collectionView: UICollectionView {
        sut.subviews.compactMap { $0 as? UICollectionView }.first!
    }

    /// Rows of 10 and 11 keys, and one with wider special keys, as on real layouts.
    private func makeDefinition() throws -> KeyboardDefinition {
        let json = """
        {
            "name": "Test",
            "locale": "tt",
            "space": "space",
            "return": "return",
            "iphone": {
                "normal": [["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"],
                           ["a", "s", "d", "f", "g", "h", "j", "k", "l", "ö", "ä"],
                           ["_shift", "z", "x", "c", "v", "b", "n", "m", "_backspace"],
                           ["_keyboard", "_spacebar", "_return"]],
                "shifted": [["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P"],
                            ["A", "S", "D", "F", "G", "H", "J", "K", "L", "Ö", "Ä"],
                            ["_shift", "Z", "X", "C", "V", "B", "N", "M", "_backspace"],
                            ["_keyboard", "_spacebar", "_return"]],
                "symbols-1": [["1", "2", "3"]],
                "symbols-2": [["[", "]", "{"]]
            }
        }
        """
        let raw = try JSONDecoder().decode(RawKeyboardDefinition.self, from: Data(json.utf8))
        return try KeyboardDefinition(fromRaw: raw, traits: traits, needsInputModeSwitchKey: false)
    }
}

/// Auto-capitalization shifts only the letters, as the system keyboard does: on the iPad, `,`, `.`, `-` and the
/// number row stay as they are, rather than turning into `;`, `:`, `_` and `!"#`.
final class AutoShiftTests: XCTestCase {
    private func keys(_ rows: [[String]]) -> [[KeyDefinition]] {
        rows.map { row in
            row.map { $0 == "_shift" ? KeyDefinition(type: .shift) : KeyDefinition(type: .input(key: $0, alternate: nil)) }
        }
    }

    private func labels(_ rows: [[KeyDefinition]]) -> [[String]] {
        rows.map { row in row.map { $0.type.inputText ?? "_shift" } }
    }

    func test_lettersShiftedRows_shiftOnlyTheLetters() {
        let normal = keys([["'", "1", "2", "+", "´"], ["á", "š", "e", "ø"], ["_shift", "ž", "m", ",", ".", "-"]])
        let shifted = keys([["§", "!", "\"", "?", "`"], ["Á", "Š", "E", "Ø"], ["_shift", "Ž", "M", ";", ":", "_"]])
        XCTAssertEqual(labels(KeyboardPage.lettersShiftedRows(normal: normal, shifted: shifted)),
                       [["'", "1", "2", "+", "´"], ["Á", "Š", "E", "Ø"], ["_shift", "Ž", "M", ",", ".", "-"]])
    }

    func test_lettersShiftedRows_areTheShiftedRows_whenThePagesDontMatch() {
        let normal = keys([["a", ","]])
        let shifted = keys([["A", ";", ":"]])
        XCTAssertEqual(labels(KeyboardPage.lettersShiftedRows(normal: normal, shifted: shifted)), [["A", ";", ":"]])
    }

    func test_autoShiftedKeys_showAsShiftedLettersAndShiftKey_andOtherwiseAsNormal() {
        let page = KeyboardPage.autoShifted
        XCTAssertEqual(page.page(for: KeyDefinition(type: .input(key: "A", alternate: nil))), .shifted)
        XCTAssertEqual(page.page(for: KeyDefinition(type: .shift)), .shifted)
        XCTAssertEqual(page.page(for: KeyDefinition(type: .input(key: ",", alternate: nil))), .normal)
        XCTAssertEqual(page.page(for: KeyDefinition(type: .input(key: "1", alternate: nil))), .normal)
        XCTAssertEqual(page.page(for: KeyDefinition(type: .backspace)), .normal)
        XCTAssertEqual(KeyboardPage.shifted.page(for: KeyDefinition(type: .input(key: ";", alternate: nil))), .shifted)
    }

    func test_capsLockedKeys_showAsCapsLockedLettersAndShiftKey_andOtherwiseAsNormal() {
        let page = KeyboardPage.capslock
        XCTAssertEqual(page.page(for: KeyDefinition(type: .input(key: "A", alternate: nil))), .capslock)
        XCTAssertEqual(page.page(for: KeyDefinition(type: .shift)), .capslock)
        XCTAssertEqual(page.page(for: KeyDefinition(type: .input(key: ".", alternate: nil))), .normal)
        XCTAssertEqual(page.page(for: KeyDefinition(type: .input(key: "-", alternate: nil))), .normal)
    }

    func test_capsLock_showsOnTheCapsKey_andLeavesTheShiftKeysNormal_whenTheLayoutHasACapsKey() {
        let caps = KeyDefinition(type: .caps)
        let shift = KeyDefinition(type: .shift)
        XCTAssertEqual(KeyboardPage.capslock.page(for: caps, hasCapsKey: true), .capslock)
        XCTAssertEqual(KeyboardPage.capslock.page(for: shift, hasCapsKey: true), .normal)
        XCTAssertEqual(KeyboardPage.capslock.page(for: shift, hasCapsKey: false), .capslock)
        XCTAssertEqual(KeyboardPage.autoShifted.page(for: caps, hasCapsKey: true), .normal)
        XCTAssertEqual(KeyboardPage.autoShifted.page(for: shift, hasCapsKey: true), .shifted)
    }

    func test_deadKeys_whenAutoShiftedOrCapsLocked_areTheShiftedPagesForLetters_andTheNormalPagesOtherwise() throws {
        let json = """
        {
            "name": "Test", "locale": "tt", "space": "space", "return": "return",
            "iphone": {
                "normal": [["a", "´"]], "shifted": [["A", "`"]],
                "symbols-1": [["1"]], "symbols-2": [["["]]
            },
            "deadKeys": { "iphone": { "default": ["´"], "shift": ["`", "A"], "caps": ["`", "A"] } },
            "transforms": { "´": { "e": "é", " ": "´" }, "`": { "e": "è", " ": "`" }, "A": { "e": "Æ", " ": "A" } }
        }
        """
        let raw = try JSONDecoder().decode(RawKeyboardDefinition.self, from: Data(json.utf8))
        let definition = try KeyboardDefinition(fromRaw: raw, traits: UITraitCollection(userInterfaceIdiom: .phone),
                                                needsInputModeSwitchKey: false)
        var handler = DeadKeyHandler(keyboard: definition)

        guard case .transforming = handler.handleInput("´", page: .autoShifted) else {
            return XCTFail("´ is a dead key on the normal page")
        }
        guard case .output("é") = handler.handleInput("e", page: .normal) else {
            return XCTFail("´ then e makes é")
        }
        guard case .transforming = handler.handleInput("A", page: .autoShifted) else {
            return XCTFail("A is a dead key on the shifted page")
        }
        _ = handler.finish()
        guard case .none = handler.handleInput("`", page: .autoShifted) else {
            return XCTFail("` is only a dead key on the shifted page, whose ` key auto-shift doesn't show")
        }
        guard case .transforming = handler.handleInput("´", page: .capslock),
              case .output("é") = handler.handleInput("e", page: .capslock) else {
            return XCTFail("´ is a dead key under caps lock, which shows the normal page's ´ key")
        }
        guard case .transforming = handler.handleInput("A", page: .capslock) else {
            return XCTFail("A is a dead key on the caps lock page")
        }
    }
}
