import UIKit

final class KeyView: UIView {
    /// Which half of the keyboard a key is in. Special keys put their symbol or text in the bottom corner on that side
    /// where the theme says so.
    enum Side {
        case left
        case right
    }

    private let key: KeyDefinition
    private let theme: Theme
    private let side: Side?
    /// The language label a space bar shows, if the theme has one.
    private let spaceBarLanguageLabel: String?
    private let margins: UIEdgeInsets
    private let twoRowReturnKeyPart: TwoRowReturnKey.Part?
    /// The upper part of a return key over two rows draws the key here, as it isn't a rectangle.
    private var twoRowReturnKeyLayer: TwoRowReturnKeyLayer?

    public var contentView: UIView!

    var isSwipeKey: Bool {
        if case let .input(_, alt) = key.type, alt != nil {
            return true
        }
        switch key.type {
        case .comma, .fullStop:
            return true
        default:
            return false
        }
    }

    private var label: UILabel! = UILabel()
    private var alternateLabel: UILabel?

    private var fontSize: CGFloat = 0.0
    private var altFontSize: CGFloat = 0.0
    private let device = DeviceContext.current
    /// Whether the key is in a number row drawn shorter than the other rows, as on 13-inch iPads.
    private let isNumberRow: Bool

    var swipeLayoutConstraint: NSLayoutConstraint?

    var imageView: UIImageView?

    var active: Bool = false {
        didSet {
            if let contentView = self.contentView {
                let regularColor = key.type.isSpecialKeyStyle
                    ? theme.specialKeyColor
                    : theme.regularKeyColor

                let activeColor: UIColor
                if theme.design == .iOS18 {
                    activeColor = key.type.isSpecialKeyStyle
                        ? theme.regularKeyColor
                        : theme.specialKeyColor
                } else {
                    activeColor = theme.activeColor
                }

                setKeyColor(active ? activeColor : regularColor)
            }

            if !active {
                percentageAlternative = 0.0
            }
        }
    }

    var percentageAlternative: CGFloat = 0.0 {
        didSet {
            updateSwipeLayoutConstraint()

            if isSwipeKey {
                let fontSizeDelta = fontSize - theme.modifierKeyFontSize

                if let alternateLabel = alternateLabel {
                    alternateLabel.textColor = UIColor.interpolate(from: theme.altKeyTextColor,
                                                                   to: theme.textColor, with: percentageAlternative)
                    alternateLabel.font = alternateLabel.font.withSize(altFontSize + fontSizeDelta * percentageAlternative)
                }

                label.textColor = UIColor.interpolate(from: theme.textColor, to: UIColor.clear, with: percentageAlternative)
                label.font = label.font.withSize(fontSize - fontSizeDelta * percentageAlternative)
            }
        }
    }

    /// How far the alt label has moved depends on the key's height, so this also needs redoing on layout.
    private func updateSwipeLayoutConstraint() {
        let minValue = theme.altLabelTopAnchorConstant
        let maxValue = frame.height / 6.5

        swipeLayoutConstraint?.constant = minValue + (maxValue * percentageAlternative)
    }

    private func configureKeyLabel(_ label: UILabel, page: KeyboardPage, text: String) {
        label.textColor = theme.textColor
        label.numberOfLines = 0
        label.minimumScaleFactor = 0.1
        label.textAlignment = .center
        label.backgroundColor = .clear
        label.clipsToBounds = false
        label.translatesAutoresizingMaskIntoConstraints = false
        label.lineBreakMode = .byWordWrapping
        label.setContentHuggingPriority(.defaultLow, for: .horizontal)
        label.setContentHuggingPriority(.defaultLow, for: .vertical)
        label.adjustsFontSizeToFitWidth = false
        label.text = text

        if case .input = key.type, isNumberRow {
            label.font = theme.numberRowKeyFont
        } else if case .input = key.type {
            switch page {
            case .shifted, .capslock, .symbols1, .symbols2:
                label.font = theme.capitalKeyFont
            default:
                label.font = theme.lowerKeyFont
            }
        } else {
            // ABC key and friends will not shrink properly
            if text.count > 6 {
                label.numberOfLines = 2
            } else {
                label.numberOfLines = 1
            }
            label.lineBreakMode = .byTruncatingTail
            label.font = theme.capitalKeyFont.withSize(theme.modifierKeyFontSize)
            label.adjustsFontSizeToFitWidth = true
            label.sizeToFit()
        }

        fontSize = label.font.pointSize
    }

    private func configureAltKeyLabel(_ alternateLabel: UILabel, page: KeyboardPage) {
        alternateLabel.textColor = theme.inactiveTextColor
        alternateLabel.adjustsFontSizeToFitWidth = false
        alternateLabel.numberOfLines = 0
        alternateLabel.textAlignment = .center
        alternateLabel.backgroundColor = .clear
        alternateLabel.clipsToBounds = false
        alternateLabel.translatesAutoresizingMaskIntoConstraints = false
        alternateLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)
        alternateLabel.setContentHuggingPriority(.defaultLow, for: .vertical)

        if isNumberRow {
            alternateLabel.font = theme.numberRowKeyFont
        } else if device.keyboardForm(traitCollection: traitCollection) == .iPad(.large) {
            switch page {
            case .shifted, .capslock, .symbols1, .symbols2:
                alternateLabel.font = theme.capitalKeyFont
            default:
                alternateLabel.font = theme.lowerKeyFont
            }
        } else {
            alternateLabel.font = theme.altKeyFont
        }

        altFontSize = alternateLabel.font.pointSize
    }

    private func input(string: String, alt: String?, page: KeyboardPage) {
        let labelContainer = UIView(frame: .zero)
        labelContainer.translatesAutoresizingMaskIntoConstraints = false
        labelContainer.backgroundColor = .clear
        labelContainer.clipsToBounds = false

        configureKeyLabel(label, page: page, text: string)

        if let alternateString = alt {
            self.alternateLabel = UILabel(frame: .zero)
            configureAltKeyLabel(self.alternateLabel!, page: page)
            alternateLabel!.text = alternateString

            labelContainer.addSubview(alternateLabel!)
        }

        labelContainer.addSubview(label)
        addSubview(labelContainer)

        label.centerXAnchor.constraint(equalTo: labelContainer.centerXAnchor).enable()
        label.widthAnchor.constraint(equalTo: labelContainer.widthAnchor).enable()

        let yConstant: CGFloat
        if case .normal = page, case KeyType.input(_, _) = self.key.type {
            yConstant = -2.0
        } else {
            yConstant = 0.0
        }

        if let alternateLabel = self.alternateLabel {
            swipeLayoutConstraint = alternateLabel.topAnchor
                .constraint(equalTo: labelContainer.topAnchor, constant: theme.altLabelTopAnchorConstant)
                .enable()

            label.bottomAnchor.constraint(equalTo: labelContainer.bottomAnchor,
                                          constant: theme.altLabelBottomAnchorConstant).enable()

            alternateLabel.centerXAnchor.constraint(equalTo: labelContainer.centerXAnchor).enable()
            alternateLabel.widthAnchor.constraint(equalTo: labelContainer.widthAnchor, multiplier: 1.0, constant: -4.0).enable()
        } else {
            label.centerYAnchor.constraint(equalTo: labelContainer.centerYAnchor, constant: yConstant).enable()
            swipeLayoutConstraint = nil
        }

        contentView = labelContainer
    }

    private func text(_ string: String, page: KeyboardPage) {
        let labelContainer = UIView(frame: .zero)
        labelContainer.translatesAutoresizingMaskIntoConstraints = false
        labelContainer.backgroundColor = .clear
        labelContainer.clipsToBounds = false

        configureKeyLabel(label, page: page, text: string)

        labelContainer.addSubview(label)
        addSubview(labelContainer)

        let yConstant: CGFloat
        if case .normal = page, case KeyType.input(_, _) = self.key.type {
            yConstant = -2.0
        } else {
            yConstant = 0.0
        }

        if let corner = cornerPlacement {
            label.textAlignment = corner.side == .left ? .left : .right
            label.lastBaselineAnchor.constraint(equalTo: labelContainer.bottomAnchor,
                                                constant: -corner.layout.textBaseline).enable()
            pinToSide(label, in: labelContainer, side: corner.side, inset: corner.layout.textInset)
        } else {
            label.centerXAnchor.constraint(equalTo: labelContainer.centerXAnchor).enable()
            label.centerYAnchor.constraint(equalTo: labelContainer.centerYAnchor, constant: yConstant).enable()
            label.widthAnchor.constraint(equalTo: labelContainer.widthAnchor, multiplier: 1.0, constant: -4.0).enable()
        }

        swipeLayoutConstraint = nil

        contentView = labelContainer
    }

    /// The space bar's language label, in its bottom right corner.
    private func languageLabel(_ string: String, style: SpaceBarLanguageLabel) {
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        container.backgroundColor = .clear

        label.text = string
        label.font = style.font
        label.textColor = style.color
        label.textAlignment = .right
        label.backgroundColor = .clear
        label.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(label)
        label.rightAnchor.constraint(equalTo: container.rightAnchor, constant: -style.trailingInset).enable()
        label.leftAnchor.constraint(greaterThanOrEqualTo: container.leftAnchor, constant: style.trailingInset).enable()
        label.lastBaselineAnchor.constraint(equalTo: container.bottomAnchor, constant: -style.baseline).enable()

        addSubview(container)
        contentView = container
    }

    private func sfSymbol(named symbolName: String, traits: UITraitCollection, tintColor: UIColor) {
        let image = UIImage(systemName: symbolName, withConfiguration: theme.sfSymbolConfiguration)

        // Create a container view to control sizing
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false

        imageView = UIImageView()
        if let imageView = self.imageView {
            imageView.translatesAutoresizingMaskIntoConstraints = false
            // In a corner the image view is placed by its edges, so the image's alignment insets, which the image view
            // takes as its own, must not move it.
            imageView.image = cornerPlacement == nil ? image : image?.withAlignmentRectInsets(.zero)
            imageView.contentMode = switch cornerPlacement?.side {
            case .left: .bottomLeft
            case .right: .bottomRight
            case nil: .center
            }
            imageView.tintColor = tintColor

            // Prevent image from affecting layout size
            imageView.setContentHuggingPriority(.defaultLow, for: .vertical)
            imageView.setContentHuggingPriority(.defaultLow, for: .horizontal)
            imageView.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
            imageView.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

            container.addSubview(imageView)

            if let corner = cornerPlacement {
                // The image view fills the key, less the corner's insets, and draws the image in its bottom corner.
                let inset = corner.layout.symbolImageInset(named: symbolName)
                imageView.fill(superview: container, margins: UIEdgeInsets(top: 0, left: inset.horizontal,
                                                                           bottom: inset.vertical,
                                                                           right: inset.horizontal))
            } else {
                // Center imageView in container without affecting container size
                imageView.centerXAnchor.constraint(equalTo: container.centerXAnchor).isActive = true
                imageView.centerYAnchor.constraint(equalTo: container.centerYAnchor).isActive = true
            }

            addSubview(container)

            contentView = container
        }
    }

    private func sfSymbol(named symbolName: String, traits: UITraitCollection) {
        sfSymbol(named: symbolName, traits: traits, tintColor: theme.textColor)
    }

    /// The bottom corner a special key's symbol or text goes in, and where in it, or `nil` to centre it.
    private var cornerPlacement: (side: Side, layout: SpecialKeyLabelCorner)? {
        guard key.type.isSpecialKeyStyle, let side, let layout = theme.specialKeyLabelCorner else {
            return nil
        }
        return (side, layout)
    }

    /// Puts `view` `inset` from the container's edge on `side`, and keeps it at least as far from the other edge.
    private func pinToSide(_ view: UIView, in container: UIView, side: Side, inset: CGFloat) {
        switch side {
        case .left:
            view.leftAnchor.constraint(equalTo: container.leftAnchor, constant: inset).enable()
            view.rightAnchor.constraint(lessThanOrEqualTo: container.rightAnchor, constant: -inset).enable()
        case .right:
            view.rightAnchor.constraint(equalTo: container.rightAnchor, constant: -inset).enable()
            view.leftAnchor.constraint(greaterThanOrEqualTo: container.leftAnchor, constant: inset).enable()
        }
    }

    /// - Parameters:
    ///   - margins: Space around the key inside this view. Defaults to half the gap between rows above and below, and
    ///     the theme's horizontal margin at the sides; the keyboard passes the margins of the key's place in its row.
    ///   - isNumberRow: Whether the key is in a number row drawn shorter than the other rows, whose labels are smaller.
    ///   - twoRowReturnKeyPart: The part of a return key over two rows that this key is, if it is one.
    ///   - side: Which half of the keyboard the key is in, for themes that put special keys' labels in a bottom
    ///     corner. Without it they're centred.
    ///   - spaceBarLanguageLabel: For a space bar, the language label it shows, if the theme has one, such as `SE`.
    ///     Without it a space bar on such a theme is blank.
    init(page: KeyboardPage, key: KeyDefinition, theme: Theme, traits: UITraitCollection,
         margins: UIEdgeInsets? = nil, isNumberRow: Bool = false, twoRowReturnKeyPart: TwoRowReturnKey.Part? = nil,
         side: Side? = nil, spaceBarLanguageLabel: String? = nil) {
        self.key = key
        self.theme = theme
        self.side = side
        self.spaceBarLanguageLabel = spaceBarLanguageLabel
        self.isNumberRow = isNumberRow
        self.margins = margins ?? UIEdgeInsets(
            top: theme.keyArea.rowGap / 2,
            left: theme.keyHorizontalMargin,
            bottom: theme.keyArea.rowGap / 2,
            right: theme.keyHorizontalMargin)
        self.twoRowReturnKeyPart = twoRowReturnKeyPart

        super.init(frame: .zero)

        // HACK: UIColor.clear or alpha value below 0.001 here breaks indexPathForItemAtPoint:
        backgroundColor = UIColor(white: 0.001, alpha: 0.001)

        setupContentView(key, page, traits, theme)

        layer.shadowColor = theme.keyShadowColor.cgColor
        layer.shadowOffset = CGSize(width: 0, height: 1)
        // iOS 26 themes have no key shadow (a clear colour). Turn it off rather than draw it invisibly:
        // a shadow without a shadowPath makes Core Animation render each key offscreen to find its shape.
        layer.shadowOpacity = theme.keyShadowColor.cgColor.alpha > 0 ? 1.0 : 0.0
        layer.shadowRadius = 0.0

        let borderColor = (key.type.isSpecialKeyStyle ? theme.specialKeyBorderColor : theme.borderColor).cgColor
        switch twoRowReturnKeyPart {
        case let .upper(lowerKey):
            // The label goes in the lower part, as on the system keyboard. The key is drawn on layout, when the
            // upper part's size is known.
            contentView.leftAnchor.constraint(equalTo: leftAnchor, constant: lowerKey.minX).enable()
            contentView.topAnchor.constraint(equalTo: topAnchor, constant: lowerKey.minY).enable()
            contentView.widthAnchor.constraint(equalToConstant: lowerKey.width).enable()
            contentView.heightAnchor.constraint(equalToConstant: lowerKey.height).enable()

            let keyLayer = TwoRowReturnKeyLayer(fillColor: backgroundColor(for: key, page: page), borderColor: borderColor,
                                                borderWidth: Self.borderWidth, cornerRadius: theme.keyCornerRadius)
            layer.insertSublayer(keyLayer, at: 0)
            twoRowReturnKeyLayer = keyLayer
        case .lower:
            contentView.fill(superview: self, margins: self.margins)
            contentView.isHidden = true
            layer.shadowOpacity = 0
        case nil:
            contentView.fill(superview: self, margins: self.margins)
            contentView.backgroundColor = backgroundColor(for: key, page: page)
            contentView.layer.borderWidth = Self.borderWidth
            contentView.layer.borderColor = borderColor
            contentView.layer.cornerRadius = theme.keyCornerRadius
            contentView.clipsToBounds = true
        }
    }

    private static let borderWidth: CGFloat = 1.0

    private func setKeyColor(_ color: UIColor) {
        if let twoRowReturnKeyLayer {
            twoRowReturnKeyLayer.setFill(color)
        } else {
            contentView.backgroundColor = color
        }
    }

    private func setupContentView(_ key: KeyDefinition, _ page: KeyboardPage, _ traits: UITraitCollection, _ theme: Theme) {
        switch key.type {
        case let .input(string, alt):
            input(string: string, alt: alt, page: page)
        case let .spacebar(string):
            if let style = theme.spaceBarLanguageLabel {
                languageLabel(spaceBarLanguageLabel ?? "", style: style)
            } else {
                text(string, page: page)
            }
        case let .returnkey(string):
            setupReturnKey(page, traits, string)
        case .symbols:
            setupSymbols(page, traits)
        case .keyboardMode:
            sfSymbol(named: "keyboard.chevron.compact.down", traits: traits)
        case .backspace:
            sfSymbol(named: "delete.backward", traits: traits)
        case .keyboard:
            sfSymbol(named: "globe", traits: traits)
        case .shift:
            setupShift(page, traits, theme)
        case .shiftSymbols:
            setupShiftSymbols(page, traits)
        case .spacer, .normalKeyboard, .splitKeyboard, .sideKeyboardLeft, .sideKeyboardRight:
            // TODO: why is an empty image view being added here?
            imageView = UIImageView()
            if let imageView = self.imageView {
                self.imageView?.translatesAutoresizingMaskIntoConstraints = false

                addSubview(imageView)

                contentView = imageView
            }
        case .comma:
            setupComma(traits, page)
        case .fullStop:
            setupFullStop(traits, page)
        case .caps:
            setupCaps(page, traits, theme)
        case .tab:
            sfSymbol(named: "arrow.right.to.line", traits: traits)
        }
    }

    private func setupReturnKey(_ page: KeyboardPage, _ traits: UITraitCollection, _ string: String) {
        // Before iOS 26 the large iPad keyboard labels its return key with text, unless the key is over two rows.
        if theme.design == .iOS18 && device.keyboardForm(traitCollection: traits) == .iPad(.large)
            && twoRowReturnKeyPart == nil {
            text(string, page: page)
        } else {
            sfSymbol(named: "return", traits: traits)
        }
    }
    private func setupSymbols(_ page: KeyboardPage, _ traits: UITraitCollection) {
        if case .symbols1 = page {
            text("ABC", page: page)
        } else if case .symbols2 = page {
            text("ABC", page: page)
        } else {
            if device.shouldUseIPadLayout(traitCollection: traits) {
                text(".?123", page: page)
            } else {
                text("123", page: page)
            }
        }
    }

    private func setupShiftSymbols(_ page: KeyboardPage, _ traits: UITraitCollection) {
        if case .symbols1 = page {
            text("#+=", page: page)
        } else if case .symbols2 = page {
            text("123", page: page)
        } else {
            sfSymbol(named: "shift", traits: traits)
        }
    }

    private func setupShift(_ page: KeyboardPage, _ traits: UITraitCollection, _ theme: Theme) {
        switch page {
        case .shifted, .capslock:
            sfSymbol(named: "shift.fill", traits: traits, tintColor: theme.shiftTintColor)
        default:
            sfSymbol(named: "shift", traits: traits)
        }
    }

    private func setupCaps(_ page: KeyboardPage, _ traits: UITraitCollection, _ theme: Theme) {
        if page == .capslock {
            sfSymbol(named: "capslock.fill", traits: traits, tintColor: theme.shiftTintColor)
        } else {
            sfSymbol(named: "capslock", traits: traits)
        }
    }

    private func setupComma(_ traits: UITraitCollection, _ page: KeyboardPage) {
        switch device.keyboardForm(traitCollection: traits) {
        case .iPad(.large):
            input(string: ",", alt: ";", page: page)
        case .iPad:
            input(string: ",", alt: "!", page: page)
        case .iPhone, .iPhoneAppOnIPad, .floatingIPad:
            input(string: ",", alt: nil, page: page)
        }
    }

    private func setupFullStop(_ traits: UITraitCollection, _ page: KeyboardPage) {
        switch device.keyboardForm(traitCollection: traits) {
        case .iPad(.large):
            input(string: ".", alt: ":", page: page)
        case .iPad:
            input(string: ".", alt: "?", page: page)
        case .iPhone, .iPhoneAppOnIPad, .floatingIPad:
            input(string: ".", alt: nil, page: page)
        }
    }

    private func backgroundColor(for key: KeyDefinition, page: KeyboardPage) -> UIColor {
        if key.type == .shift,
            (page == .shifted || page == .capslock) {
            return theme.shiftActiveColor
        }
        if key.type == .caps, page == .capslock {
            return theme.shiftActiveColor
        }

        return key.type.isSpecialKeyStyle
            ? theme.specialKeyColor
            : theme.regularKeyColor
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        // The key's shape and label styles are set when they change, so only the height-dependent part is left.
        updateSwipeLayoutConstraint()

        if let twoRowReturnKeyLayer, case let .upper(lowerKey) = twoRowReturnKeyPart {
            let outline = twoRowReturnKeyLayer.layOut(in: bounds, upperKey: bounds.inset(by: margins), lowerKey: lowerKey)
            if layer.shadowOpacity > 0 {
                layer.shadowPath = outline
            }
        }
    }

    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
