import UIKit

public indirect enum TransformTree: Codable {
    case tree([String: TransformTree])
    case leaf(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()

        do {
            self = .tree(try container.decode([String: TransformTree].self))
        } catch {
            self = .leaf(try container.decode(String.self))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()

        switch self {
        case let .tree(value):
            try container.encode(value)
        case let .leaf(value):
            try container.encode(value)
        }
    }
}

struct RawKeyDefinition: Decodable {
    let id: String
    let width: Double
    let height: Double

    private enum Keys: CodingKey {
        case id
        case width
        case height
    }

    public init(from decoder: Decoder) throws {
        let container: KeyedDecodingContainer<Keys>

        do {
            container = try decoder.container(keyedBy: Keys.self)
        } catch {
            let container = try decoder.singleValueContainer()
            self.id = try container.decode(String.self)
            self.width = 1.0
            self.height = 1.0
            return
        }

        self.id = try container.decode(String.self, forKey: .id)
        self.width = (try container.decodeIfPresent(Double.self, forKey: .width)) ?? 1.0
        self.height = (try container.decodeIfPresent(Double.self, forKey: .height)) ?? 1.0
    }
}

enum DeviceVariant: String, Decodable {
    case ipad9in = "ipad-9in"
    case ipad12in = "ipad-12in"
    case iphone = "iphone"

    /// The layout a keyboard of this form shows.
    init(form: KeyboardForm) {
        switch form {
        case .iPad(.large):
            self = .ipad12in
        case .iPad:
            self = .ipad9in
        case .iPhone, .iPhoneAppOnIPad, .floatingIPad:
            self = .iphone
        }
    }

    func displayName() -> String {
        switch self {
        case .ipad9in: return "iPad 9\""
        case .ipad12in: return "iPad 12\""
        case .iphone: return "iPhone"
        }
    }
}

public struct RawKeyboardMode: Decodable {
    let normal: [[RawKeyDefinition]]
    let shifted: [[RawKeyDefinition]]
    let alt: [[RawKeyDefinition]]?
    let altShift: [[RawKeyDefinition]]?
    let symbols1: [[RawKeyDefinition]]?
    let symbols2: [[RawKeyDefinition]]?

    private enum Keys: String, CodingKey {
        case normal
        case shifted
        case alt
        case altShift = "alt+shift"
        case symbols1 = "symbols-1"
        case symbols2 = "symbols-2"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: Keys.self)
        normal = try container.decode([[RawKeyDefinition]].self, forKey: .normal)
        shifted = try container.decode([[RawKeyDefinition]].self, forKey: .shifted)
        alt = try container.decodeIfPresent([[RawKeyDefinition]].self, forKey: .alt)
        altShift = try container.decodeIfPresent([[RawKeyDefinition]].self, forKey: .altShift)
        symbols1 = try container.decodeIfPresent([[RawKeyDefinition]].self, forKey: .symbols1)
        symbols2 = try container.decodeIfPresent([[RawKeyDefinition]].self, forKey: .symbols2)
    }
}

struct RawKeyboardDefinition: Decodable {
    let name: String
    let locale: String
    let spaceName: String
    let returnName: String

    let deadKeys: [String: [String: [String]]]?
    let longPress: [String: [String]]?
    let transforms: [String: TransformTree]?

    let ipad9in: RawKeyboardMode?
    let ipad12in: RawKeyboardMode?
    let iphone: RawKeyboardMode

    private enum Keys: String, CodingKey {
        case name
        case locale
        case space
        case `return`
        case deadKeys
        case longPress
        case transforms

        case ipad9in = "ipad-9in"
        case ipad12in = "ipad-12in"
        case iphone = "iphone"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: Keys.self)

        name = try container.decode(String.self, forKey: .name)
        locale = try container.decode(String.self, forKey: .locale)
        spaceName = try container.decode(String.self, forKey: .space)
        returnName = try container.decode(String.self, forKey: .return)

        do {
            if let value = try container.decodeIfPresent([String: [String: [String]]].self, forKey: .deadKeys) {
                deadKeys = value
            } else {
                deadKeys = [:]
            }
        } catch {
            print(error)
            deadKeys = [:]
        }

        do {
            if let value = try container.decodeIfPresent([String: [String]].self, forKey: .longPress) {
                longPress = value
            } else {
                longPress = [:]
            }
        } catch {
            print(error)
            longPress = [:]
        }

        do {
            if let value = try container.decodeIfPresent([String: TransformTree].self, forKey: .transforms) {
                transforms = value
            } else {
                transforms = [:]
            }
        } catch {
            print(error)
            transforms = [:]
        }

        iphone = try container.decode(RawKeyboardMode.self, forKey: .iphone)
        ipad9in = try? container.decode(RawKeyboardMode.self, forKey: .ipad9in)
        ipad12in = try? container.decode(RawKeyboardMode.self, forKey: .ipad12in)
    }
}

enum KeyboardFeature {
    // This is used for deciding whether or not tapping a banner item will
    // result in insertion of a space. Subject to change.
    case compounding
}

public struct KeyboardDefinition: Codable {
    let name: String
    let locale: String
    let spaceName: String
    let returnName: String

    let deadKeys: [String: [String]]
    let longPress: [String: [String]]
    let transforms: [String: TransformTree]

    struct Layout: Codable {
        var normal: [[KeyDefinition]] = []
        var shifted: [[KeyDefinition]] = []
        var symbols1: [[KeyDefinition]] = []
        var symbols2: [[KeyDefinition]] = []
    }

    private(set) var currentDeviceLayout: Layout?

    public var supportsCurrentDevice: Bool {
        return currentDeviceLayout != nil
    }

    /// The label on the space bar that says which language the keyboard types, from iOS 26.
    var spaceBarLanguageLabel: String {
        Self.spaceBarLanguageLabel(forLocale: locale)
    }

    /// The language in `locale`, upper-cased, so `se-NO` is `SE` and `smj` is `SMJ`.
    static func spaceBarLanguageLabel(forLocale locale: String) -> String {
        String(locale.split(whereSeparator: { $0 == "-" || $0 == "_" }).first ?? "").uppercased()
    }

    // TODO: features should be derived from as-yet-undefined JSON input
    var features: Set<KeyboardFeature> {
        return Set()
    }

    /// - Parameters:
    ///   - form: The keyboard's form, which picks the layout and its bottom row.
    ///   - needsGlobeKey: Whether the bottom row includes a globe key, from `SystemKeys.needsGlobeKey`.
    init(fromRaw raw: RawKeyboardDefinition, form: KeyboardForm, needsGlobeKey: Bool) throws {
        let deviceVariant = DeviceVariant(form: form)

        self.name = raw.name
        self.locale = raw.locale
        self.spaceName = raw.spaceName
        self.returnName = raw.returnName

        self.deadKeys = raw.deadKeys?[deviceVariant.rawValue] ?? [:]
        self.longPress = raw.longPress ?? [:]
        self.transforms = raw.transforms ?? [:]

        let mode: RawKeyboardMode?

        switch deviceVariant {
        case .iphone:
            mode = raw.iphone
        case .ipad9in:
            mode = raw.ipad9in
        case .ipad12in:
            mode = raw.ipad12in
        }

        guard let mode = mode else {
            // There's no keyboard definition for the device with the given form
            // Don't set the layout property and return
            return
        }

        switch deviceVariant {
        case .iphone:
            self.currentDeviceLayout = Layout(
                normal: keyDefinitionsFromRaw(mode.normal),
                shifted: keyDefinitionsFromRaw(mode.shifted),
                symbols1: keyDefinitionsFromRaw(mode.symbols1 ?? []),
                symbols2: keyDefinitionsFromRaw(mode.symbols2 ?? [])
            )

        case .ipad12in, .ipad9in:
            let alt = mode.alt ?? []
            let altShift = mode.altShift ?? []
            let symbols1 = mode.symbols1 ?? []
            let symbols2 = mode.symbols2 ?? []

            let normal = keyDefinitionsFromRaw(mode.normal, alternates: alt)
            let shifted = keyDefinitionsFromRaw(mode.shifted, alternates: altShift)
            var symbols1Converted: [[KeyDefinition]] = []
            var symbols2Converted: [[KeyDefinition]] = []

            if symbols2.isEmpty {
                symbols1Converted = keyDefinitionsFromRaw(symbols1)
            } else {
                symbols1Converted = keyDefinitionsFromRaw(symbols1, alternates: symbols2)
                symbols2Converted = keyDefinitionsFromRaw(symbols2)
            }

            self.currentDeviceLayout = Layout(normal: normal, shifted: shifted, symbols1: symbols1Converted, symbols2: symbols2Converted)
        }

        currentDeviceLayout!.normal.platformize(
            page: .normal,
            spaceName: spaceName,
            returnName: returnName,
            form: form,
            needsGlobeKey: needsGlobeKey
        )
        currentDeviceLayout!.shifted.platformize(
            page: .shifted,
            spaceName: spaceName,
            returnName: returnName,
            form: form,
            needsGlobeKey: needsGlobeKey
        )
        currentDeviceLayout!.symbols1.platformize(
            page: .symbols1,
            spaceName: spaceName,
            returnName: returnName,
            form: form,
            needsGlobeKey: needsGlobeKey
        )
        currentDeviceLayout!.symbols2.platformize(
            page: .symbols2,
            spaceName: spaceName,
            returnName: returnName,
            form: form,
            needsGlobeKey: needsGlobeKey
        )
    }

    private func keyDefinitionsFromRaw(_ rawKeyDefinitions: [[RawKeyDefinition]]) -> [[KeyDefinition]] {
        return rawKeyDefinitions.map { $0.map { KeyDefinition(input: $0, spaceName: spaceName, returnName: returnName) } }
    }

    private func keyDefinitionsFromRaw(_ rawKeyDefinitions: [[RawKeyDefinition]],
                                       alternates: [[RawKeyDefinition]]) -> [[KeyDefinition]] {
        return zip(rawKeyDefinitions, alternates).map {
            zip($0, $1).map {
                KeyDefinition(input: $0, alternate: $1.id, spaceName: spaceName, returnName: returnName)
            }
        }
    }

    public func copy(
        normal: [[KeyDefinition]],
        shifted: [[KeyDefinition]],
        symbols1: [[KeyDefinition]],
        symbols2: [[KeyDefinition]]
    ) -> KeyboardDefinition {
        return KeyboardDefinition(
            other: self, normal: normal, shifted: shifted, symbols1: symbols1, symbols2: symbols2)
    }

    private init(
        other: KeyboardDefinition,
        normal: [[KeyDefinition]],
        shifted: [[KeyDefinition]],
        symbols1: [[KeyDefinition]],
        symbols2: [[KeyDefinition]]
    ) {
        self.name = other.name
        self.locale = other.locale
        self.spaceName = other.spaceName
        self.returnName = other.returnName

        self.deadKeys = other.deadKeys
        self.transforms = other.transforms
        self.longPress = other.longPress

        self.currentDeviceLayout = Layout(
            normal: normal,
            shifted: shifted,
            symbols1: symbols1,
            symbols2: symbols2
        )
    }
}

public enum KeyboardPage {
    case normal
    case shifted
    /// Shifted by auto-capitalization rather than by the shift key. As on the system keyboard, only the letters
    /// shift: the other keys, such as `,`, `.`, `-` and the iPad's number row, stay as on the normal page.
    case autoShifted
    /// As on the system keyboard, caps lock also shifts only the letters.
    case capslock
    case symbols1
    case symbols2

    func alternatePage() -> KeyboardPage {
        switch self {
        case .normal, .shifted, .autoShifted, .capslock:
            return .symbols1
        default:
            return .symbols2
        }
    }

    /// The page a key on this page comes from, and shows as. Auto-shift and caps lock shift only the letters and the
    /// shift key, taking them from the shifted page, and take every other key from the normal page.
    /// As on the system keyboard, a layout with a caps lock key shows caps lock on that key, leaving the shift keys
    /// as on the normal page.
    func page(for key: KeyDefinition, hasCapsKey: Bool = false) -> KeyboardPage {
        guard self == .autoShifted || self == .capslock else {
            return self
        }
        let lettersPage: KeyboardPage = self == .capslock ? .capslock : .shifted
        switch key.type {
        case .shift:
            return self == .capslock && hasCapsKey ? .normal : lettersPage
        case .caps:
            return self == .capslock ? .capslock : .normal
        case let .input(string, _):
            return KeyboardPage.isLetter(string) ? lettersPage : .normal
        default:
            return .normal
        }
    }

    /// Whether a key's text is a letter, with an upper and a lower case, which auto-shift and caps lock shift.
    static func isLetter(_ string: String) -> Bool {
        string.lowercased() != string.uppercased()
    }

    /// The page auto-shift and caps lock show: each key from the shifted page where the normal page has a letter, and
    /// from the normal page elsewhere.
    static func lettersShiftedRows(normal: [[KeyDefinition]], shifted: [[KeyDefinition]]) -> [[KeyDefinition]] {
        guard normal.count == shifted.count,
              zip(normal, shifted).allSatisfy({ $0.count == $1.count }) else {
            return shifted
        }
        return zip(normal, shifted).map { normalRow, shiftedRow in
            zip(normalRow, shiftedRow).map { normalKey, shiftedKey in
                if case let .input(string, _) = normalKey.type, isLetter(string) {
                    return shiftedKey
                }
                return normalKey
            }
        }
    }
}

extension RawKeyboardDefinition {
    /// Decodes just one layout from a JSON array of layouts, as chosen by `choose` from every layout's locale.
    ///
    /// An app's `KeyboardDefinitions.json` holds every layout in the app, and decoding them all is slow (about 32 ms
    /// for 25 layouts on a simulator), but each keyboard uses only one. So read just the locales, then decode only
    /// the chosen layout, skipping over the others.
    static func decodeOne(from data: Data, choosingIndex choose: ([String]) throws -> Int) throws -> RawKeyboardDefinition {
        let locales = try JSONDecoder().decode([LocaleOnly].self, from: data).map(\.locale)
        let index = try choose(locales)
        guard locales.indices.contains(index) else {
            throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "No layout at index \(index)"))
        }
        let decoder = JSONDecoder()
        decoder.userInfo[ChosenLayout.indexKey] = index
        return try decoder.decode(ChosenLayout.self, from: data).raw
    }

    private struct LocaleOnly: Decodable {
        let locale: String
    }

    /// Decodes the layout at `userInfo[indexKey]` from the array, without decoding the ones before it.
    private struct ChosenLayout: Decodable {
        static let indexKey = CodingUserInfoKey(rawValue: "RawKeyboardDefinition.index")!
        let raw: RawKeyboardDefinition

        init(from decoder: Decoder) throws {
            guard let index = decoder.userInfo[Self.indexKey] as? Int else {
                throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "No layout index given"))
            }
            var layouts = try decoder.unkeyedContainer()
            for _ in 0..<index {
                _ = try layouts.decode(Skipped.self)
            }
            raw = try layouts.decode(RawKeyboardDefinition.self)
        }

        private struct Skipped: Decodable {}
    }
}
