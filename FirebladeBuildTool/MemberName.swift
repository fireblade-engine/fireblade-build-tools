import Foundation
import SwiftParser

/// The Swift name of a file or folder, as code writes it after a dot: `mainMenu` for `Main Menu`.
struct MemberName: Hashable {
    /// The name as code uses it.
    let text: String

    /// The name as code declares it: a word that Swift reserves there, such as `default`, is in backticks.
    var declaration: String {
        text.isValidSwiftIdentifier(for: .variableName) ? text : "`\(text)`"
    }

    /// Makes a name of the letters and digits in `fileName`; every other character separates two words.
    /// - Parameter fileName: The name of the file without its extension, or the name of the folder.
    init(fileName: some StringProtocol) throws(MemberName.Error) {
        // Swift takes the two ways to store "é" for different names, and a file system can hold either.
        let words = fileName.precomposedStringWithCanonicalMapping.split { !$0.isLetter && !$0.isNumber }
        guard let first = words.first else {
            throw .empty
        }
        guard first.first?.isNumber == false else {
            throw .startsWithDigit
        }
        let name = words.dropFirst().reduce(into: Self.lowercasingFirstWord(of: first)) { name, word in
            name += word.prefix(1).uppercased() + word.dropFirst()
        }
        guard name.isValidSwiftIdentifier(for: .memberAccess) else {
            throw .notUsable(name)
        }
        text = name
    }

    /// `text` with its first word in lower case, where an abbreviation is one word: `hudDemo` for `HUDDemo`.
    private static func lowercasingFirstWord(of text: Substring) -> String {
        let capitals = text.prefix(while: \.isUppercase)
        let rest = text[capitals.endIndex...]
        // In front of a small letter, the last of several capitals starts the next word.
        guard capitals.count > 1, rest.first?.isLowercase == true else {
            return capitals.lowercased() + rest
        }
        return capitals.dropLast().lowercased() + capitals.suffix(1) + rest
    }
}
