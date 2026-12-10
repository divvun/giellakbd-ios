import UIKit
import DivvunSpell

protocol KeyboardViewProvider {
    var delegate: (KeyboardViewDelegate & KeyboardViewKeyboardKeyDelegate)? { get set }

    var page: BaseKeyboard.KeyboardPage { get set }

    func updateTheme(theme: Theme)

    func update()

    var topAnchor: NSLayoutYAxisAnchor { get }
    var heightAnchor: NSLayoutDimension { get }

    init(definition: KeyboardDefinition, theme: Theme)

    func remove()
}

enum KeyboardMode: String {
    case normal
    case split
    case left
    case right

    /// The mode the keyboard shows when `saved` is the mode last picked. Only the iPad layout has the keyboard mode
    /// key, so any other layout, such as the iPhone layout of the floating keyboard, shows the normal keyboard: the
    /// user couldn't otherwise switch back.
    static func shown(saved: KeyboardMode, usesIPadLayout: Bool) -> KeyboardMode {
        usesIPadLayout ? saved : .normal
    }
}

open class KeyboardViewController: UIInputViewController {
    @IBOutlet var nextKeyboardButton: UIButton!
    private var keyboardContainer: UIView!
    private var keyboardView: KeyboardViewProvider!
    private var bannerContainerView: UIView?
    /// The message shown in place of the keys when the keyboard has no layout for its form, or `nil` when the keys are
    /// shown.
    private var notSupportedView: UIView?
    private var bannerHeightConstraint: NSLayoutConstraint?
    private var heightConstraint: NSLayoutConstraint!
    private var extraSpacingView: UIView!
    private var deadKeyHandler: DeadKeyHandler!
    public private(set) var keyboardDefinition: KeyboardDefinition!
    /// The mode last picked with the keyboard mode key, kept between launches, as the system keyboard keeps it.
    private var keyboardMode: KeyboardMode = KeyboardSettings.keyboardMode.flatMap(KeyboardMode.init) ?? .normal {
        didSet { KeyboardSettings.keyboardMode = keyboardMode.rawValue }
    }
    /// What the current layout was built for, or `nil` before it is first built. The layout is rebuilt when either
    /// changes.
    private var layoutBuiltFor: (form: KeyboardForm, needsInputModeSwitchKey: Bool)?

    private var bannerManager: BannerManager?

    private var showsBanner = true

    public var page: BaseKeyboard.KeyboardPage {
        keyboardView.page
    }

    public init(withBanner: Bool) {
        showsBanner = withBanner
        super.init(nibName: nil, bundle: nil)
    }

    public override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
        super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil)
    }

    public required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private(set) lazy var theme: Theme = {
        // First built in viewDidLoad, before the view is in a window, so this may be UIScreen.main rather than
        // the screen the keyboard ends up on. Recording it lets viewDidLayoutSubviews correct the theme.
        let context = self.deviceContext
        self.lastScreenSize = context.screenSize
        return Theme.current(for: self.traitCollection, requested: self.requestedAppearance(), device: context)
    }()

    /// The keyboard appearance the text field asks for, `.default` if it doesn't say. Tests replace it, as their
    /// keyboard has no text field.
    lazy var requestedAppearance: () -> UIKeyboardAppearance = { [unowned self] in
        self.textDocumentProxy.keyboardAppearance ?? .default
    }

    /// Whether the keyboard should be light or dark now.
    private var appearance: KeyboardAppearance {
        KeyboardAppearance(traitCollection, requested: requestedAppearance())
    }

    /// The device, the screen this keyboard is currently on, and the keyboard's form for the current traits.
    private var deviceContext: DeviceContext {
        makeDeviceContext(viewIfLoaded, traitCollection)
    }

    /// Works out the device, screen and form for the keyboard's view and traits. Tests replace it to move the keyboard
    /// to another screen, which a simulator can't do.
    var makeDeviceContext: (UIView?, UITraitCollection) -> DeviceContext = DeviceContext.current(in:traitCollection:)

    /// The screen size the current theme and height were computed for.
    private var lastScreenSize: CGSize?

    /// For the theme's iOS version, so the height is for the same keyboard as the keys.
    private var preferredHeight: CGFloat {
        var height = KeyboardHeightProvider.height(
            for: deviceContext,
            rowCount: keyboardDefinition.currentDeviceLayout?.normal.count,
            startsWithNumberRow: keyboardDefinition.currentDeviceLayout?.normal.startsWithNumberRow,
            design: theme.design
        )

        if !bannerVisible {
            height -= theme.bannerHeight
        }

        return height
    }

    /// True during a size transition such as a rotation, whose completion applies the new screen geometry.
    private var isTransitioningSize = false

    open override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        isTransitioningSize = true
        coordinator.animate { _ in
            // moving the height updating here causes jank
            // where there's a black box under the keyboard before it corrects
        } completion: { [weak self] _ in
            self?.isTransitioningSize = false
            self?.applyScreenGeometryChange()
        }
    }

    /// Regenerates the theme and height for the screen the keyboard is now on.
    /// Runs after rotation and whenever the screen size changes, e.g. when iPhone Duo folds or unfolds.
    private func applyScreenGeometryChange() {
        applyTheme(for: deviceContext)
        view.layoutIfNeeded()
    }

    /// Regenerates the theme and height for `context`. If its form isn't the one the keys were built for, the keys are
    /// rebuilt too, after the theme they are built with and before the height, which depends on the new layout's rows.
    /// Before the keys are first built, only the theme changes: `viewDidLoad` builds them.
    private func applyTheme(for context: DeviceContext) {
        lastScreenSize = context.screenSize
        apply(Theme.current(for: traitCollection, requested: requestedAppearance(), device: context))
        if let built = layoutBuiltFor, built.form != context.form {
            setupKeyboard(for: context)
        }
        updateHeightConstraint()
    }

    private func initHeightConstraint() {
        // If this is removed, iPhone 5s glitches before finding the correct height.
        DispatchQueue.main.async {
            self.heightConstraint = self.keyboardContainer.heightAnchor
                .constraint(equalToConstant: self.preferredHeight)
                .enable(priority: UILayoutPriority(999))
        }
    }

    private func updateHeightConstraint() {
        DispatchQueue.main.async {
            self.heightConstraint?.constant = self.preferredHeight
        }
    }

    open override func viewDidLoad() {
        super.viewDidLoad()
        setupKeyboard(for: deviceContext)
    }

    open override func viewDidAppear(_ animated: Bool) {
        Audio.checkIfSoundEnabled()
        KeyHaptics.checkIfEnabled()
        capitalizesAfterPeriod = KeyboardSettings.isAutoCapitalizeEnabled
    }

    /// Builds the keys for `context`'s form. The theme is regenerated first if it was made for another form, so the
    /// keys and the theme are always for the same one.
    private func setupKeyboard(for context: DeviceContext) {
        let form = context.form
        if theme.form != form {
            lastScreenSize = context.screenSize
            apply(Theme.current(for: traitCollection, requested: requestedAppearance(), device: context))
        }
        let needsSwitchKey = needsInputModeSwitchKey
        layoutBuiltFor = (form, needsSwitchKey)
        self.keyboardDefinition = loadKeyboardDefinition(form: form, needsInputModeSwitchKey: needsSwitchKey)

        guard keyboardDefinition.supportsCurrentDevice else {
            setupKeyboardNotSupportedOnThisDeviceView()
            return
        }

        deadKeyHandler = DeadKeyHandler(keyboard: keyboardDefinition)
        setupKeyboardView(keyboardDefinition, withBanner: showsBanner)
    }

    /// This keyboard's layouts for every form, read once from the app's `KeyboardDefinitions.json`, as the keys are
    /// rebuilt whenever the form changes. Tests replace it to show a keyboard without some of its layouts.
    lazy var rawKeyboardDefinition: RawKeyboardDefinition = {
        let path = Bundle.top.url(forResource: "KeyboardDefinitions", withExtension: "json")!
        do {
            let data = try String(contentsOf: path).data(using: .utf8)!
            // The file holds every layout in the app; decode only this keyboard's.
            return try RawKeyboardDefinition.decodeOne(from: data) { locales in
                print("keyboard definition locales: \(locales)")
                return isBeingRunFromTests() ? 0 : keyboardDefinitionIndex(locales: locales)
            }
        } catch {
            fatalError("Error getting keyboard definitions from json file: \(error)")
        }
    }()

    private func loadKeyboardDefinition(form: KeyboardForm, needsInputModeSwitchKey: Bool) -> KeyboardDefinition {
        let needsGlobeKey = SystemKeys.needsGlobeKey(systemAsks: needsInputModeSwitchKey, form: form,
                                                     design: theme.design)
        do {
            return try KeyboardDefinition(fromRaw: rawKeyboardDefinition, form: form, needsGlobeKey: needsGlobeKey)
        } catch {
            fatalError("Error building the keyboard definition: \(error)")
        }
    }

    /// The position of this extension's layout in `KeyboardDefinitions.json`.
    ///
    /// Each keyboard extension in an app shares the same `KeyboardDefinitions.json`. kbdgen sets the extension's
    /// `PrimaryLanguage` to its layout's language tag, which is also the layout's `locale` in the JSON, so the layout is
    /// found by matching the two. `DivvunKeyboardIndex` is a position in the JSON. It is only used when no layout matches,
    /// because if kbdgen ever writes the JSON and the indices in different orders, every keyboard after the first
    /// difference loads its neighbour's layout.
    private func keyboardDefinitionIndex(locales: [String]) -> Int {
        let info = Bundle.main.infoDictionary
        let extensionAttributes = (info?["NSExtension"] as? [String: Any])?["NSExtensionAttributes"] as? [String: Any]
        let primaryLanguage = extensionAttributes?["PrimaryLanguage"] as? String
        let storedIndex = info?["DivvunKeyboardIndex"] as? Int

        let matches = locales.indices.filter { locales[$0] == primaryLanguage }
        if matches.count > 1 {
            fatalError("\(matches.count) keyboard definitions have the locale \(primaryLanguage ?? ""); locales: \(locales)")
        }
        if let match = matches.first {
            if let storedIndex, storedIndex != match {
                print("DivvunKeyboardIndex \(storedIndex) disagrees with the layout for \(primaryLanguage ?? "") at \(match); using \(match)")
            }
            return match
        }

        guard let storedIndex, locales.indices.contains(storedIndex) else {
            fatalError("No keyboard definition for PrimaryLanguage \(primaryLanguage ?? "nil"), and DivvunKeyboardIndex " +
                "\(storedIndex.map(String.init) ?? "nil") is not valid; locales: \(locales)")
        }
        print("No keyboard definition for PrimaryLanguage \(primaryLanguage ?? "nil"); using DivvunKeyboardIndex \(storedIndex)")
        return storedIndex
    }

    /// Shows the message in place of the keys and the banner, replacing any message already shown: a theme change
    /// rebuilds it, and the form can change from one with a layout to one without while the keyboard is open.
    private func setupKeyboardNotSupportedOnThisDeviceView() {
        setupKeyboardContainer()
        removeKeyboardView()
        notSupportedView?.removeFromSuperview()
        // Hidden rather than removed, so the banner and its speller are kept for when the keys come back.
        bannerContainerView?.isHidden = true

        let messageView = UIView()
        messageView.translatesAutoresizingMaskIntoConstraints = false
        keyboardContainer.addSubview(messageView)
        messageView.fill(superview: keyboardContainer)
        notSupportedView = messageView

        let notSupportedLabel = UILabel()
        let notSupported = String(format: NSLocalizedString("The %@ keyboard is currently not supported on this device.", comment: ""), keyboardDefinition.name)
        let submitRequest = NSLocalizedString("You can submit a request for support with one of the following options:", comment: "")
        notSupportedLabel.text = "\(notSupported)\n\(submitRequest)"
        notSupportedLabel.textAlignment = .center
        notSupportedLabel.lineBreakMode = .byWordWrapping
        notSupportedLabel.numberOfLines = 0
        notSupportedLabel.font = UIFont.systemFont(ofSize: 20)

        func actionButton(_ title: String, _ action: Selector) -> UIButton {
            let button = UIButton()
            button.backgroundColor = .white
            button.setTitle(title, for: .normal)
            button.setTitleColor(.blue, for: .normal)
            button.sizeToFit()
            let width = button.frame.width
            button.widthAnchor.constraint(equalToConstant: width + 20).enable()
            button.heightAnchor.constraint(equalToConstant: 44).enable()
            button.addTarget(self, action: action, for: .touchUpInside)
            button.layer.cornerRadius = 10
            return button
        }

        let emailButton = actionButton("Email Us", #selector(emailButtonTapped))
        let githubIssueButton = actionButton("Submit GitHub Issue", #selector(githubIssueButtonTapped))

        let vstack = UIStackView(arrangedSubviews: [notSupportedLabel, emailButton, githubIssueButton])
        messageView.addSubview(vstack)
        vstack.axis = .vertical
        vstack.spacing = 20
        vstack.alignment = .center
        vstack.translatesAutoresizingMaskIntoConstraints = false
        vstack.centerXAnchor.constraint(equalTo: messageView.centerXAnchor).enable()
        vstack.centerYAnchor.constraint(equalTo: messageView.centerYAnchor).enable()
        vstack.widthAnchor.constraint(equalTo: messageView.widthAnchor, multiplier: 0.9).enable()

        if needsInputModeSwitchKey {
            let symbolConfig = UIImage.SymbolConfiguration(pointSize: 24, weight: .regular)
            let globeImage = UIImage(systemName: "globe", withConfiguration: symbolConfig)

            let globeButton = UIButton()
            messageView.addSubview(globeButton)
            globeButton.setImage(globeImage, for: .normal)
            globeButton.backgroundColor = .clear
            globeButton.tintColor = theme.textColor
            globeButton.isAccessibilityElement = true
            globeButton.accessibilityLabel = NSLocalizedString("accessibility.nextKeyboard", comment: "")
            globeButton.translatesAutoresizingMaskIntoConstraints = false
            globeButton.widthAnchor.constraint(equalToConstant: 44).enable()
            globeButton.heightAnchor.constraint(equalToConstant: 44).enable()
            globeButton.bottomAnchor.constraint(equalTo: messageView.bottomAnchor, constant: -10).enable()
            globeButton.leftAnchor.constraint(equalTo: messageView.leftAnchor, constant: 10).enable()
            globeButton.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
        }
    }

    private func removeKeyboardView() {
        keyboardView?.remove()
        keyboardView = nil
    }

    private func setupKeyboardView(_ keyboardDefinition: KeyboardDefinition, withBanner: Bool) {
        removeKeyboardView()
        notSupportedView?.removeFromSuperview()
        notSupportedView = nil

        setupKeyboardContainer()

        let mode = KeyboardMode.shown(saved: keyboardMode, usesIPadLayout: theme.form.usesIPadLayout)
        switch mode {
        case .split:
            setupSplitKeyboard(keyboardDefinition)
        case .left, .right:
            setupOneHandedKeyboard(keyboardDefinition, mode: mode)
        default:
            setupNormalKeyboard(keyboardDefinition)
        }

        if withBanner {
            // Reuse the banner container on a rebuild: the banner manager draws into it, so a new one would stay empty.
            // Removing the previous keyboard view also removed its constraint to the banner, so anchor the new one.
            let bannerContainer = bannerContainerView ?? makeBannerContainerView()
            bannerContainerView = bannerContainer
            bannerContainer.isHidden = false
            bannerContainer.bottomAnchor.constraint(equalTo: keyboardView.topAnchor).enable()

            if bannerManager == nil {
                bannerManager = BannerManager(view: bannerContainer, theme: theme, delegate: self)
            }
        } else {
            self.keyboardView.topAnchor.constraint(equalTo: keyboardContainer.topAnchor).enable()
        }

        updateCapitalization()
    }

    private func setupKeyboardContainer() {
        guard keyboardContainer == nil else {
            return
        }

        keyboardContainer = UIView()
        keyboardContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(keyboardContainer)
        keyboardContainer.topAnchor.constraint(equalTo: view.topAnchor).enable(priority: .defaultHigh)
        keyboardContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor).enable(priority: .required)
        keyboardContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor).enable(priority: .required)
        keyboardContainer.bottomAnchor.constraint(equalTo: view.bottomAnchor).enable(priority: .required)
    }

    private func setupSplitKeyboard(_ keyboardDefinition: KeyboardDefinition) {
        let splitKeyboard = SplitKeyboardView(definition: keyboardDefinition, theme: theme)

        keyboardContainer.addSubview(splitKeyboard.leftKeyboardView)
        keyboardContainer.addSubview(splitKeyboard.rightKeyboardView)

        let leftWidthMultiplier: CGFloat = 0.3181 // proportion used on native keyboard
        splitKeyboard.leftKeyboardView.bottomAnchor.constraint(equalTo: keyboardContainer.bottomAnchor).enable()
        splitKeyboard.leftKeyboardView.leftAnchor.constraint(equalTo: keyboardContainer.leftAnchor).enable()
        splitKeyboard.leftKeyboardView.widthAnchor.constraint(equalTo: keyboardContainer.widthAnchor,
                                                              multiplier: leftWidthMultiplier).enable()

        let rightWidthMultiplier: CGFloat = 0.3561 // proportion used on native keyboard
        splitKeyboard.rightKeyboardView.bottomAnchor.constraint(equalTo: keyboardContainer.bottomAnchor).enable()
        splitKeyboard.rightKeyboardView.widthAnchor.constraint(equalTo: keyboardContainer.widthAnchor,
                                                               multiplier: rightWidthMultiplier).enable()
        splitKeyboard.rightKeyboardView.rightAnchor.constraint(equalTo: keyboardContainer.rightAnchor).enable()

        splitKeyboard.rightKeyboardView.topAnchor.constraint(equalTo: splitKeyboard.leftKeyboardView.topAnchor).enable()
        splitKeyboard.rightKeyboardView.heightAnchor.constraint(equalTo: splitKeyboard.leftKeyboardView.heightAnchor).enable()

        splitKeyboard.delegate = self

        self.keyboardView = splitKeyboard
    }

    private func setupOneHandedKeyboard(_ keyboardDefinition: KeyboardDefinition, mode: KeyboardMode) {
        guard mode == .left || mode == .right else {
            fatalError("Attemtping to setup one-handed keyboard with invalid KeyboardMode")
        }

        let keyboardView = KeyboardView(definition: keyboardDefinition, theme: theme)
        keyboardView.translatesAutoresizingMaskIntoConstraints = false

        keyboardContainer.addSubview(keyboardView)

        keyboardView.bottomAnchor.constraint(equalTo: keyboardContainer.bottomAnchor).enable()
        keyboardView.widthAnchor.constraint(equalTo: keyboardContainer.widthAnchor, multiplier: 0.8).enable()

        if mode == .left {
            keyboardView.leftAnchor.constraint(equalTo: keyboardContainer.leftAnchor).enable()
        } else if mode == .right {
            keyboardView.rightAnchor.constraint(equalTo: keyboardContainer.rightAnchor).enable()
        }

        keyboardView.delegate = self

        self.keyboardView = keyboardView
    }

    private func setupNormalKeyboard(_ keyboardDefinition: KeyboardDefinition) {
        let keyboardView = KeyboardView(definition: keyboardDefinition, theme: theme)
        keyboardView.translatesAutoresizingMaskIntoConstraints = false

        keyboardContainer.addSubview(keyboardView)

        keyboardView.bottomAnchor.constraint(equalTo: keyboardContainer.bottomAnchor).enable()
        keyboardView.leftAnchor.constraint(equalTo: keyboardContainer.leftAnchor).enable()
        keyboardView.rightAnchor.constraint(equalTo: keyboardContainer.rightAnchor).enable()

        keyboardView.delegate = self

        self.keyboardView = keyboardView
    }

    private func makeBannerContainerView() -> UIView {
        let bannerContainer = UIView()

        bannerContainer.translatesAutoresizingMaskIntoConstraints = false

        keyboardContainer.insertSubview(bannerContainer, at: 0)

        bannerHeightConstraint = bannerContainer.heightAnchor.constraint(equalToConstant: theme.bannerHeight).enable()
        bannerContainer.leftAnchor.constraint(equalTo: keyboardContainer.leftAnchor).enable()
        bannerContainer.rightAnchor.constraint(equalTo: keyboardContainer.rightAnchor).enable()
        bannerContainer.topAnchor.constraint(equalTo: keyboardContainer.topAnchor).enable()

        bannerContainer.isHidden = false

        return bannerContainer
    }

    private var isFirstRun = true
    open override func viewDidLayoutSubviews() {
        if isFirstRun {
            isFirstRun = false
            initHeightConstraint()
        }

        if !isTransitioningSize, lastScreenSize != deviceContext.screenSize {
            // The theme was built for a different screen size: either before the view was in a window, or the
            // keyboard moved screens without a rotation transition, e.g. iPhone Duo folding or unfolding.
            // Skipped mid-transition: updating the height during the animation leaves a black box under the
            // keyboard, and the transition's completion applies the change anyway.
            // Deferred so we don't trigger a layout pass from inside this one.
            lastScreenSize = deviceContext.screenSize
            DispatchQueue.main.async { [weak self] in
                self?.applyScreenGeometryChange()
            }
        }

        super.viewDidLayoutSubviews()
    }

    deinit {
        // UIKit can keep a keyboard's root view after the keyboard is freed, as on iPad when the user moves between
        // an iPad app and an iPhone app: each move makes a new keyboard, and the old one's root view stays. Take our
        // views out of it, or every move keeps a whole keyboard's keys and banner alive.
        keyboardContainer?.removeFromSuperview()
    }

    open override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        self.disablesDelayingGestureRecognizers = true
        updateThemeIfNeeded()

        // needsInputModeSwitchKey isn't guaranteed to be accurate in viewDidLoad, where the layout is first built.
        // Rebuild if it has changed so the globe key appears exactly when the system expects us to provide one.
        if let built = layoutBuiltFor, built.needsInputModeSwitchKey != needsInputModeSwitchKey {
            setupKeyboard(for: deviceContext)
            updateHeightConstraint()
        }
    }

    private var application: UIApplication? {
        var responder: UIResponder? = self
        while responder != nil {
            if let app = responder as? UIApplication {
                return app
            }
            responder = responder?.next
        }
        return nil
    }

    open override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)

        disablesDelayingGestureRecognizers = false
    }

    var bannerVisible: Bool {
        set {
            bannerContainerView?.isHidden = !newValue
            updateHeightConstraint()
        }

        get {
            guard let bannerContainer = bannerContainerView else {
                return false
            }
            return bannerContainer.isHidden == false
        }
    }

    private func propagateTextInputUpdateToBanner() {
        if let context = try? CursorContext.from(proxy: textDocumentProxy) {
            bannerManager?.propagateTextInputUpdateToBanners(newContext: context)
        }
    }

    func replaceSelected(with input: String) {
        do {
            // Straight on the proxy rather than through `deleteBackward()`, so the input state (suggestions,
            // the user dictionary, capitalisation) is only updated once, by `insertText`, not for every letter.
            try textDocumentProxy.deleteCurrentWord()
            insertText(input)
        } catch let error {
            // Log and run
            print(error)
        }
    }

    private var lastInput: String = ""

    func insertText(_ input: String) {
        let proxy = textDocumentProxy
        proxy.insertText(input)

        if lastInput != " " && input == " " {
            handleAutoFullStop()
            lastInput = ""
        } else {
            lastInput = input
        }

        updateInputState()
    }

    private func deleteBackward() {
        let proxy = textDocumentProxy
        proxy.deleteBackward()
        updateInputState()
    }

    open override func textWillChange(_: UITextInput?) {
        // The app is about to change the document's contents. Perform any preparation here.
    }

    /// Mirrors the Auto-Capitalization setting, which only covers sentences ending in a period.
    private var capitalizesAfterPeriod = true

    private func updateCapitalization() {
        let proxy = textDocumentProxy
        let ctx = InputContext.from(proxy: proxy)

        guard let page = keyboardView?.page else {
            return
        }

        switch page {
        case .symbols1, .symbols2:
            return
        default:
            break
        }

        if let autoCapitalizationType = proxy.autocapitalizationType {
            // Opening quotes and brackets don't start the word: the letter after them is its first.
            let hasNoCurrentWord = InputContext.isOnlyOpeningPunctuation(ctx.currentWord)

            // Auto-capitalization shifts only the letters, and leaves a shift or caps lock the user chose alone
            func autoShift() {
                if page == .normal {
                    keyboardView.page = .autoShifted
                }
            }

            switch autoCapitalizationType {
            case .words:
                if hasNoCurrentWord {
                    autoShift()
                }
            case .sentences:
                let hasNoPreviousWord = ctx.previousWord == nil
                var endsSentence = false
                if let previousWord = ctx.previousWord,
                   let terminator = InputContext.sentenceTerminator(endingWord: previousWord) {
                    endsSentence = terminator != "." || capitalizesAfterPeriod
                }

                if hasNoCurrentWord, endsSentence || hasNoPreviousWord {
                    autoShift()
                } else if page == .shifted || page == .autoShifted {
                    if !(ctx.previousWord?.last?.isUppercase ?? false) {
                        keyboardView.page = .normal
                    }
                }
            case .allCharacters:
                autoShift()
            default:
                break
            }
        }
    }

    private func handleAutoFullStop() {
        let proxy = textDocumentProxy

        if let text = proxy.documentContextBeforeInput?.suffix(3), text.count == 3 && text.suffix(2) == "  " {
            let first = text.prefix(1)

            if first != "." && first != " " {
                proxy.deleteBackward()
                proxy.deleteBackward()
                proxy.insertText(". ")
            }
        }
    }

    open override func willTransition(to newCollection: UITraitCollection,
                                      with coordinator: UIViewControllerTransitionCoordinator) {
        super.willTransition(to: newCollection, with: coordinator)
        coordinator.animate(alongsideTransition: { _ in
            self.updateThemeIfNeeded()
        }, completion: nil)
    }

    override open func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        updateThemeIfNeeded()
    }

    /// Regenerates the theme, and the keys with it, when the keyboard's appearance or form has changed.
    ///
    /// Both arrive as trait changes. Light/dark changes include a text field asking for a dark or light keyboard: iOS
    /// changes our trait collection when the user moves into or out of such a field. An iPad's keyboard changes form
    /// when it starts or stops floating, and when the idiom first arrives, as it may not have when the keyboard was
    /// first built.
    private func updateThemeIfNeeded() {
        // Most trait changes are neither, and applying a theme rebuilds every key, so check cheaply first.
        let context = deviceContext
        guard appearance != theme.appearance || context.form != theme.form else {
            return
        }
        applyTheme(for: context)
    }

    private func apply(_ newTheme: Theme) {
        theme = newTheme
        view.backgroundColor = theme.backgroundColor
        bannerHeightConstraint?.constant = theme.bannerHeight
        bannerManager?.updateTheme(theme)
        keyboardView?.updateTheme(theme: theme)
        if keyboardDefinition?.supportsCurrentDevice == false {
            // Rebuilt so its globe button picks up the new text colour
            setupKeyboardNotSupportedOnThisDeviceView()
        }
    }

    private func updateInputState() {
        propagateTextInputUpdateToBanner()
        updateCapitalization()
    }

    open override func textDidChange(_: UITextInput?) {
        // The app has just changed the document's contents, the document context has been updated.
        updateInputState()
    }

    // Disable edge swipe gestures
    private var recognizersThatDelayTouches: Set<Int> = Set<Int>()
    private var disablesDelayingGestureRecognizers: Bool = false {
        didSet {
            if disablesDelayingGestureRecognizers {
                if let window = view.window,
                    let recognizers = window.gestureRecognizers {
                    recognizers.forEach { recognizer in
                        recognizer.delaysTouchesBegan = false
                        self.recognizersThatDelayTouches.insert(recognizer.hash)
                    }
                }
            } else {
                if let window = view.window,
                    let recognizers = window.gestureRecognizers {
                    recognizers.filter { self.recognizersThatDelayTouches.contains($0.hash) }.forEach { recognizer in
                        recognizer.delaysTouchesBegan = true
                    }
                }
            }
        }
    }

    // MARK: Actions

    @objc private func emailButtonTapped() {
        let keyboardName = keyboardDefinition.name
        let keyboardLocale = keyboardDefinition.locale
        let deviceName = DeviceVariant(form: deviceContext.form).displayName()

        // TODO: get email dynamically from kbdgen bundle
        let email = Bundle.main.object(forInfoDictionaryKey: "DivvunContactEmail") as? String ?? "feedback@divvun.no"
        let subject = "Request for \(keyboardName) (keyboard-\(keyboardLocale)) on \(deviceName)"
        let body =
        """
        Keyboard: \(keyboardName)
        Repository: https://github.com/giellalt/keyboard-\(keyboardLocale)
        Device: \(deviceName)
        
        Additional notes (optional):
        
        """
        let coded = "mailto:\(email)?subject=\(subject)&body=\(body)"

        guard let escaped = coded.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: escaped) else {
            print("Error creating request email URL")
            return
        }

        URLOpener().aggressivelyOpenURL(url, responder: self)
    }

    @objc private func githubIssueButtonTapped() {
        let deviceName = DeviceVariant(form: deviceContext.form).displayName()
        let repo = "keyboard-\(keyboardDefinition.locale)"
        let coded = "https://github.com/giellalt/\(repo)/issues/new?labels=enhancement&title=Add Support for \(deviceName)&body=Additional notes (optional):\n\n"

        guard let escaped = coded.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: escaped) else {
            print("Error creating request github URL")
            return
        }

        URLOpener().aggressivelyOpenURL(url, responder: self)
    }

}

extension KeyboardViewController: KeyboardViewDelegate {
    func didMoveCursor(_ movement: Int) {
        textDocumentProxy.adjustTextPosition(byCharacterOffset: movement)
    }

    func didTriggerHoldKey(_ key: KeyDefinition) {
        if case .backspace = key.type {
            self.deleteBackward()
        }
    }

    func didTriggerDoubleTap(forKey key: KeyDefinition) {
        if case .shift = key.type {
            keyboardView.page = (keyboardView.page == .capslock ? .normal : .capslock)
        } else if key.type.supportsDoubleTap {
            didTriggerKey(key)
        }
    }

    private func handleDeadKey(string: String, endShifted: Bool = true) {
        let output: String?
        switch deadKeyHandler.handleInput(string, page: keyboardView.page) {
        case .none:
            output = string
        case .transforming:
            output = nil
        case let .output(value):
            output = value
        }

        guard let output else {
            // In the middle of a dead key, the shift lasts until the letter it makes
            return
        }

        // A key ends a shift, but before its text goes in, so auto-capitalization can shift again for what follows:
        // a sentence still starts after an opening quote.
        if endShifted, keyboardView.page == .shifted || keyboardView.page == .autoShifted {
            keyboardView.page = .normal
        }
        insertText(output)
    }

    private func playKeyFeedback(_ key: KeyDefinition) {
        switch key.type {
        case .input, .comma, .fullStop, .tab:
            Audio.playClickSound()
        case .caps, .keyboard, .keyboardMode, .shift, .shiftSymbols, .symbols, .spacebar, .returnkey:
            Audio.playModifierSound()
        case .backspace:
            Audio.playDeleteSound()
        default:
            return
        }
        KeyHaptics.playKeyPress()
    }

    func didSwipeKey(_ key: KeyDefinition) {
        switch key.type {
        case let .input(_, alt):
            if let alt = alt {
                handleDeadKey(string: alt)
            }
        case .fullStop:
            handleDeadKey(string: ":")
        case .comma:
            handleDeadKey(string: ";")
        default:
            break
        }
    }

    func didTriggerKey(_ key: KeyDefinition) {
        playKeyFeedback(key)

        switch key.type {
        case .comma:
            handleDeadKey(string: ",")
        case .fullStop:
            handleDeadKey(string: ".")
        case .tab:
            handleTab()
//            textDocumentProxy.
        case let .input(string, _):
            handleDeadKey(string: string)
        case .spacer:
            // TODO: hit most approximate key instead!
            break
        case .shift:
            keyboardView.page = (keyboardView.page == .normal ? .shifted : .normal)
        case .caps:
            keyboardView.page = (keyboardView.page == .capslock ? .normal : .capslock)
        case .backspace:
            handleBackspace()
        case .spacebar:
            handleSpace()
        case .returnkey:
            handleReturn()
        case .symbols:
            if keyboardView.page == .symbols1 || keyboardView.page == .symbols2 {
                keyboardView.page = .normal
                // Back on the letters at the start of a sentence, as after typing " there, they're shifted
                updateCapitalization()
            } else {
                keyboardView.page = .symbols1
            }
        case .shiftSymbols:
            keyboardView.page = (keyboardView.page == .symbols1 ? .symbols2 : .symbols1)
        case .keyboard:
            break
        case .normalKeyboard:
            updateKeyboardMode(.normal)
        case .splitKeyboard:
            updateKeyboardMode(.split)
        case .sideKeyboardLeft:
            updateKeyboardMode(.left)
        case .sideKeyboardRight:
            updateKeyboardMode(.right)
        case .keyboardMode:
            dismissKeyboard()
        }
    }

    private func updateKeyboardMode(_ keyboardMode: KeyboardMode) {
        self.keyboardMode = keyboardMode
        setupKeyboardView(keyboardDefinition, withBanner: showsBanner)
    }

    private func handleBackspace() {
        if let value = deadKeyHandler.finish() {
            insertText(value)
        }
        deleteBackward()
    }

    fileprivate func handleSpace() {
        if let page = keyboardView?.page, page == .symbols1 || page == .symbols2 {
            keyboardView.page = .normal
        }
        handleDeadKey(string: " ", endShifted: false)
    }

    fileprivate func handleReturn() {
        if let value = deadKeyHandler.finish() {
            insertText(value)
        }
        insertText("\n")
    }

    fileprivate func handleTab() {
        if let value = deadKeyHandler.finish() {
            insertText(value)
        }
        insertText("\t")
    }

}

extension KeyboardViewController: KeyboardViewKeyboardKeyDelegate {
    func didTriggerKeyboardButton(sender: UIView, forEvent event: UIEvent) {
        self.handleInputModeList(from: sender, with: event)
    }
}

extension KeyboardViewController: BannerManagerDelegate {
    func bannerDidProvideInput(banner: Banner, inputText: String) {
        if banner is SpellBanner {
            Audio.playClickSound()
            KeyHaptics.playKeyPress()
            replaceSelected(with: inputText)

            // If the keyboard is not compounding, we add a space
            if !self.keyboardDefinition.features.contains(.compounding) {
                insertText(" ")
            }
        }
    }
}

extension UITextDocumentProxy {
    /// Deletes the whole word the cursor is in, even when the cursor is partway through it.
    func deleteCurrentWord() throws {
        let before = documentContextBeforeInput ?? ""
        let after = documentContextAfterInput ?? ""
        let ctx = try CursorContext.from(leftPart: before, rightPart: after)
        let word = ctx.current.1
        // The speller ends words at punctuation like `/` or `;`, but `currentOffset` is counted from the last space,
        // so it would move the cursor too far back and delete the end of the text before the punctuation. Find how
        // much of the speller's word is before the cursor instead.
        let offset = CursorContext.offset(ofCursorIn: word, before: before, after: after) ?? Int(ctx.currentOffset)
        adjustTextPosition(byCharacterOffset: word.count - offset)

        for _ in 0 ..< word.count {
            deleteBackward()
        }
    }
}
