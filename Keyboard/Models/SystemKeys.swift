import Foundation
import UIKit

final class SystemKeys {
    /// Whether the bottom row needs a globe key, given the input view controller's `needsInputModeSwitchKey`.
    ///
    /// The system asks for one when it draws no globe for us (Touch ID iPhones, iPhone Duo, iPads). Face ID iPhones
    /// and single-keyboard setups don't ask. Its answer can't always be trusted on iPad:
    /// - From iOS 26 it asks the floating keyboard for a globe key but draws its own in a bar below it, so the row has
    ///   none.
    /// - From iOS 27 iPhone apps also get the docked iPad keyboard, but there it asks for no globe key, as if it would
    ///   draw the iPhone's bar below the keyboard, and draws none. So from iOS 27 the iPad layout always has one, even
    ///   with only one keyboard enabled.
    static func needsGlobeKey(systemAsks: Bool, form: KeyboardForm, design: KeyboardDesign) -> Bool {
        switch form {
        case .floatingIPad:
            return systemAsks && design < .iOS26
        case .iPad:
            return systemAsks || design >= .iOS27
        case .iPhone, .iPhoneAppOnIPad:
            return systemAsks
        }
    }

    /// Builds the bottom row of system keys.
    /// - Parameter needsGlobeKey: Whether the row includes a globe key, from `needsGlobeKey(systemAsks:form:design:)`.
    static func systemKeyRowsForCurrentDevice(spaceName: String,
                                              returnName: String,
                                              form: KeyboardForm,
                                              needsGlobeKey: Bool) -> [KeyDefinition] {
        var keys = [KeyDefinition]()

        let shouldUseIPadLayout = form.usesIPadLayout
        // The system's floating keyboard has its globe first, as the iPad layout does, where it has one in the row.
        let globeComesFirst = shouldUseIPadLayout || form == .floatingIPad

        // Left side of space bar. The iPad and floating keyboards' globe key is furthest left; the iPhone's follows the
        // symbols key.
        if needsGlobeKey {
            if globeComesFirst {
                keys.append(KeyDefinition(type: .keyboard, size: CGSize(width: 1.25, height: 1.0)))
                keys.append(KeyDefinition(type: .symbols, size: CGSize(width: 1.25, height: 1.0)))
            } else {
                keys.append(KeyDefinition(type: .symbols, size: CGSize(width: 1.25, height: 1.0)))
                keys.append(KeyDefinition(type: .keyboard, size: CGSize(width: 1.25, height: 1.0)))
            }
        } else if !shouldUseIPadLayout {
            keys.append(KeyDefinition(type: .symbols, size: CGSize(width: 2.5, height: 1.0)))
        } else {
            keys.append(KeyDefinition(type: .symbols))
        }
        keys.append(KeyDefinition(type: .spacebar(name: spaceName), size: CGSize(width: 5.0, height: 1.0)))

        // Right of spacebar
        if shouldUseIPadLayout {
            keys.append(KeyDefinition(type: .symbols, size: CGSize(width: 1.25, height: 1.0)))
            keys.append(KeyDefinition(type: .keyboardMode, size: CGSize(width: 1.25, height: 1.0)))
        } else {
            keys.append(KeyDefinition(type: .returnkey(name: returnName), size: CGSize(width: 2.5, height: 1.0)))
        }

        return keys
    }
}

extension Array where Element == [KeyDefinition] {
    mutating func platformize(page: KeyboardPage,
                              spaceName: String,
                              returnName: String,
                              form: KeyboardForm,
                              needsGlobeKey: Bool) {
        append(SystemKeys.systemKeyRowsForCurrentDevice(spaceName: spaceName,
                                                        returnName: returnName,
                                                        form: form,
                                                        needsGlobeKey: needsGlobeKey))
    }

    func splitAndBalanceSpacebar() -> [[KeyDefinition]] {
        var copy = self
        for (i, row) in copy.enumerated() {
            var splitPoint = row.count / 2
            var length: CGFloat = 0.0
            for (keyIndex, key) in row.enumerated() {
                length += key.size.width
                if case .spacebar = key.type {
                    let splitSpace = KeyDefinition(type: key.type,
                                                   size: CGSize(width: key.size.width / 2.0,
                                                                height: key.size.height))
                    copy[i].remove(at: keyIndex)

                    copy[i].insert(splitSpace, at: keyIndex)
                    copy[i].insert(splitSpace, at: keyIndex)
                    splitPoint = keyIndex + 1
                }
            }

            while splitPoint != (copy[i].count / 2) {
                if splitPoint > copy[i].count / 2 {
                    copy[i].append(KeyDefinition(type: .spacer, size: CGSize(width: 0.0, height: 1.0)))
                } else {
                    copy[i].insert(KeyDefinition(type: .spacer, size: CGSize(width: 0.0, height: 1.0)), at: 0)
                }
            }
        }
        return copy
    }
}
