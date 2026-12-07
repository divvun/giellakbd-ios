import Foundation
import DivvunSpell

extension CursorContext {
    static func from(proxy: UITextDocumentProxy) throws -> CursorContext {
        return try CursorContext.from(leftPart: proxy.documentContextBeforeInput ?? "",
                                  rightPart: proxy.documentContextAfterInput ?? "")
    }
}

extension CursorContext {
    /// How many of `word`'s characters are before the cursor, given the text before and after it, or `nil` if the
    /// word isn't at the cursor. When more than one split fits, the cursor is taken to be as far into the word as it
    /// can be.
    static func offset(ofCursorIn word: String, before: String, after: String) -> Int? {
        let characters = Array(word)
        for split in stride(from: characters.count, through: 0, by: -1)
            where before.hasSuffix(String(characters[..<split])) && after.hasPrefix(String(characters[split...])) {
            return split
        }
        return nil
    }
}
