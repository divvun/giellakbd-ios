import Foundation
import UIKit

struct iOSVersion {
    static var current: OperatingSystemVersion {
        return ProcessInfo.processInfo.operatingSystemVersion
    }

    static var majorVersion: Int {
        return current.majorVersion
    }

    static var isIOS26OrNewer: Bool {
        return majorVersion >= 26
    }
}

extension UIUserInterfaceStyle {
    public var debugDescription: String {
        switch self {
        case .dark:
            return "UIUserInterfaceStyle.dark"
        case .light:
            return "UIUserInterfaceStyle.light"
        case .unspecified:
            return "UIUserInterfaceStyle.unspecified"
        @unknown default:
            fatalError("Could not debug print unknown UIUserInterfaceStyle (\(self.rawValue))")
        }
    }
}

extension UIUserInterfaceIdiom {
    public var debugDescription: String {
        switch self {
        case .phone:
            return "UIUserInterfaceIdiom.phone"
        case .unspecified:
            return "UIUserInterfaceIdiom.unspecified"
        case .pad:
            return "UIUserInterfaceIdiom.pad"
        case .tv:
            return "UIUserInterfaceIdiom.tv"
        case .carPlay:
            return "UIUserInterfaceIdiom.carPlay"
        case .mac:
            return "UIUserInterfaceIdiom.mac"
        case .vision:
            return "UIUserInterfaceIdiom.vision"
        @unknown default:
            return "UIUserInterfaceIdiom.<unknown>"
        }
    }
}

extension UIUserInterfaceSizeClass {
    public var debugDescription: String {
        switch self {
        case .compact:
            return "UIUserInterfaceSizeClass.compact"
        case .regular:
            return "UIUserInterfaceSizeClass.regular"
        case .unspecified:
            return "UIUserInterfaceSizeClass.unspecified"
        @unknown default:
            return "UIUserInterfaceSizeClass.<unknown>"
        }
    }
}

extension UIKeyboardAppearance {
    public var debugDescription: String {
        switch self {
        case .dark:
            return "UIKeyboardAppearance.dark"
        case .light:
            return "UIKeyboardAppearance.light"
        case .default:
            return "UIKeyboardAppearance.default"
        @unknown default:
            fatalError("Could not debug print unknown UIKeyboardAppearance (\(self.rawValue))")
        }
    }
}

extension String {
    func bolden(substring: String, size: CGFloat = UIFont.labelFontSize, caseInsensitive: Bool = false) -> NSAttributedString {
        let nsstring = self as NSString
        let attr = NSMutableAttributedString(string: self)

        let boldRange: NSRange
        if caseInsensitive {
            boldRange = (nsstring.lowercased as NSString).range(of: substring.lowercased())
        } else {
            boldRange = nsstring.range(of: substring)
        }

        attr.addAttribute(NSAttributedString.Key.font, value: UIFont.systemFont(ofSize: size), range: nsstring.range(of: self))
        attr.addAttribute(NSAttributedString.Key.font,
                          value: UIFont.systemFont(ofSize: size,
                                                   weight: UIFont.Weight(rawValue: 0.3)),
                          range: boldRange)

        return attr
    }

    subscript(index: Int) -> Character {
        return self[self.index(self.startIndex, offsetBy: index)]
    }

    public func levenshtein(_ other: String) -> Int {
        levenshtein(other, maxDistance: .max)!
    }

    /// The edit distance to `other`, or `nil` if it's more than `maxDistance`.
    ///
    /// Works on arrays of characters, as indexing a String by offset walks it from the start each time,
    /// and keeps only two rows of the table. Gives up as soon as the distance must exceed `maxDistance`.
    public func levenshtein(_ other: String, maxDistance: Int) -> Int? {
        let source = Array(self)
        let target = Array(other)

        // Every extra character needs at least one insertion or deletion.
        guard abs(source.count - target.count) <= maxDistance else {
            return nil
        }
        guard !source.isEmpty, !target.isEmpty else {
            return Swift.max(source.count, target.count)
        }

        var previous = Array(0...target.count)
        var current = [Int](repeating: 0, count: target.count + 1)

        for i in 1...source.count {
            current[0] = i
            var rowMinimum = i
            for j in 1...target.count {
                let substitution = previous[j - 1] + (source[i - 1] == target[j - 1] ? 0 : 1)
                current[j] = Swift.min(previous[j] + 1, current[j - 1] + 1, substitution)
                rowMinimum = Swift.min(rowMinimum, current[j])
            }
            // Later rows can't go below this row's smallest value.
            if rowMinimum > maxDistance {
                return nil
            }
            swap(&previous, &current)
        }

        let distance = previous[target.count]
        return distance <= maxDistance ? distance : nil
    }
}

extension Substring {
    func lastIndex(after character: Character) -> String.Index? {
        guard let index = self.lastIndex(of: character) else { return nil }
        if index == endIndex { return nil }
        return self.index(after: index)
    }
}

extension UIColor {
    convenience init(r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat = 1.0) {
        self.init(red: r/255.0, green: g/255.0, blue: b/255.0, alpha: a)
    }
}

extension UIView {
    func fill(superview other: UIView, margins: UIEdgeInsets = .zero) {
        leftAnchor.constraint(equalTo: other.leftAnchor, constant: margins.left).isActive = true
        rightAnchor.constraint(equalTo: other.rightAnchor, constant: -margins.right).isActive = true
        topAnchor.constraint(equalTo: other.topAnchor, constant: margins.top).isActive = true
        bottomAnchor.constraint(equalTo: other.bottomAnchor, constant: -margins.bottom).isActive = true
    }

    /// Makes `content` this view's only subview, filling it.
    func replaceSubviews(with content: UIView) {
        subviews.forEach { $0.removeFromSuperview() }
        addSubview(content)
        content.translatesAutoresizingMaskIntoConstraints = false
        content.fill(superview: self)
    }

    func centerIn(superview other: UIView) {
        centerXAnchor.constraint(equalTo: other.centerXAnchor).isActive = true
        centerYAnchor.constraint(equalTo: other.centerYAnchor).isActive = true
    }

    var shouldUseiPadLayout: Bool {
        return DeviceContext.current.shouldUseIPadLayout(traitCollection: self.traitCollection)
    }
}

extension UIViewController {
    func enableSwipeToGoBackGesture() {
        navigationController?.interactivePopGestureRecognizer?.delegate = nil
        navigationController?.interactivePopGestureRecognizer?.isEnabled = true
    }
}

public extension UIColor {
    // FIXME: is there a cleaner way to do this?
    // swiftlint:disable:next large_tuple
    private var components: (r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat) {
        let components = cgColor.components!

        switch components.count == 2 {
        case true: return (r: components[0], g: components[0], b: components[0], a: components[1])
        case false: return (r: components[0], g: components[1], b: components[2], a: components[3])
        }
    }

    static func interpolate(from fromColor: UIColor, to toColor: UIColor, with progress: CGFloat) -> UIColor {
        let fromComponents = fromColor.components
        let toComponents = toColor.components

        //swiftlint:disable identifier_name
        let r = (1 - progress) * fromComponents.r + progress * toComponents.r
        let g = (1 - progress) * fromComponents.g + progress * toComponents.g
        let b = (1 - progress) * fromComponents.b + progress * toComponents.b
        let a = (1 - progress) * fromComponents.a + progress * toComponents.a
        //swiftlint:enable identifier_name

        return UIColor(red: r, green: g, blue: b, alpha: a)
    }
}

extension NSLayoutConstraint {
    @discardableResult
    func enable(priority: UILayoutPriority? = nil) -> NSLayoutConstraint {
        if let priority = priority {
            self.priority = priority
        }
        self.isActive = true
        return self
    }
}

let str1 = "containing"
let str2 = "Bundle"

extension Bundle {
    static var allKeyboardBundles: [Bundle] {
        do {
            guard let pluginsPath = Bundle.main.resourceURL?.appendingPathComponent("PlugIns") else {
                return []
            }
            return try FileManager.default.contentsOfDirectory(at: pluginsPath, includingPropertiesForKeys: .none, options: [])
                .compactMap {
                    Bundle(url: $0)
            }
        } catch {
            fatalError("Error getting plugin bundles: \(error)")
        }
    }

    // Returns the keyboard bundles for keyboards the user has enabled in iOS Keyboard Settings
    static var enabledKeyboardBundles: [Bundle] {
        let enabledLanguages = enabledGiellaKeyboardLanguages
        return allKeyboardBundles.filter { enabledLanguages.contains($0.primaryLanguage ?? "") }
    }

    var spellerPackageKey: URL? {
        guard let info = infoDictionary, let packageKey = info["DivvunSpellerPackageKey"] as? String else {
            return nil
        }
        return packageKey.isEmpty ? nil : URL(string: packageKey)
    }
    
    var spellerPath: String? {
        guard let info = infoDictionary, let spellerPath = info["DivvunSpellerPath"] as? String else {
            return nil
        }
        return spellerPath.isEmpty ? nil : spellerPath
    }

    var primaryLanguage: String? {
        guard let extensionInfo = infoDictionary!["NSExtension"] as? [String: AnyObject],
            let attrs = extensionInfo["NSExtensionAttributes"] as? [String: AnyObject],
            let lang = attrs["PrimaryLanguage"] as? String else {
                return nil
        }
        return lang
    }

    var urlScheme: String? {
        guard let schemes = infoDictionary!["LSApplicationQueriesSchemes"] as? [String],
            let urlScheme = schemes.first else {
                return nil
        }
        return urlScheme
    }

    //swiftlint:disable identifier_name
    private static var enabledGiellaInputModes: [UITextInputMode] {
        UITextInputMode.activeInputModes.compactMap {
            let s = str1 + str2
            let v = $0.perform(Selector(s))
            if let x = v?.takeUnretainedValue() as? Bundle,
                let bunId = x.bundleIdentifier,
                let mainId = Bundle.main.bundleIdentifier {
                if bunId.contains(mainId) {
                    return $0
                }
            }
            return nil
        }
    }
    //swiftlint:enable identifier_name

    private static var enabledGiellaKeyboardLanguages: [String] {
        return enabledGiellaInputModes.compactMap { $0.primaryLanguage }
    }
}

func isBeingRunFromTests() -> Bool {
    return ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
}

class URLOpener {
    // App extensions don't have access to UIApplication.shared. Do an ugly song and dance to work around this.
    @objc func aggressivelyOpenURL(_ url: URL, responder: UIResponder?) {
        var responder = responder
        while responder != nil {
            if let application = responder as? UIApplication {
                application.open(url, options: [:], completionHandler: nil)
                return
            }
            responder = responder?.next
        }
    }
}

extension UIScrollView {
    /// From iOS 26, scroll views blur and fade content near their edges. The keyboard's scroll views are small, with
    /// content right against their edges, so this blurred the keys, popups and suggestions themselves.
    func hideEdgeEffects() {
        if #available(iOS 26.0, *) {
            topEdgeEffect.isHidden = true
            leftEdgeEffect.isHidden = true
            bottomEdgeEffect.isHidden = true
            rightEdgeEffect.isHidden = true
        }
    }
}
