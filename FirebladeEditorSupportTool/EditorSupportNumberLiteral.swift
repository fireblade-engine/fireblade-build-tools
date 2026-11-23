import SwiftParser
import SwiftSyntax

/// A plain number literal read from source text, with an optional minus sign and without digit separators.
struct EditorSupportNumberLiteral {
    /// The literal as `Double(_:)`, `Float(_:)` and `Int(_:)` read it, for example `-1.5e3`.
    let text: String
    /// A float literal (`1.0`, `1e3`), not an integer literal.
    let isFloat: Bool

    /// The literal `source` consists of, or nil when it is any other expression (`1 + 2`, `limit`).
    init?(_ source: String) {
        let sign = source.hasPrefix("-") ? "-" : ""
        let body = String(source.dropFirst(sign.count))
        guard let item = Parser.parse(source: body).statements.first?.item,
              case let .expr(expression) = item,
              expression.trimmedDescription == body
        else {
            return nil
        }
        if let integer = expression.as(IntegerLiteralExprSyntax.self) {
            text = sign + integer.literal.text.filter { $0 != "_" }
            isFloat = false
        } else if let float = expression.as(FloatLiteralExprSyntax.self) {
            text = sign + float.literal.text.filter { $0 != "_" }
            isFloat = true
        } else {
            return nil
        }
    }
}
