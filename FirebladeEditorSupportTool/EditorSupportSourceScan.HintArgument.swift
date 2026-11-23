import SwiftParser
import SwiftSyntax

extension EditorSupportSourceScan.HintArgument {
    /// The hint's member name and the arguments it is called with, as written: `range` and `["0...10"]` for `.range(0...10)`.
    /// The name is empty for an expression that is no member of `EditorHint`.
    var call: (name: String, arguments: [String]) {
        guard let item = Parser.parse(source: text).statements.first?.item, case let .expr(expression) = item else {
            return (name: "", arguments: [])
        }
        if let call = expression.as(FunctionCallExprSyntax.self), let member = call.calledExpression.as(MemberAccessExprSyntax.self) {
            return (name: member.declName.baseName.text, arguments: call.arguments.map { $0.expression.trimmedDescription })
        }
        if let member = expression.as(MemberAccessExprSyntax.self) {
            return (name: member.declName.baseName.text, arguments: [])
        }
        return (name: "", arguments: [])
    }
}

extension EditorSupportSourceScan.HintArgument {
    /// The type named by `.widget("Name")`; nil for any other hint or an argument that is no plain string literal.
    var widgetTypeName: String? {
        let (name, arguments) = call
        guard name == "widget", let argument = arguments.first,
              let literal = Parser.parse(source: argument).statements.first?.item.as(StringLiteralExprSyntax.self),
              literal.segments.count == 1, let segment = literal.segments.first?.as(StringSegmentSyntax.self)
        else {
            return nil
        }
        return segment.content.text
    }
}
