extension MemberName {
    /// Why a file or folder has no Swift name. The description completes "'3.frbscn' has no name in code: ".
    enum Error: Swift.Error, Equatable, CustomStringConvertible {
        /// It holds neither a letter nor a digit.
        case empty
        /// A Swift name cannot start with a digit.
        case startsWithDigit
        /// Swift does not take the name after a dot, such as `self` and `init`.
        case notUsable(String)

        var description: String {
            switch self {
            case .empty: "it holds no letter and no digit"
            case .startsWithDigit: "a Swift name cannot start with a digit"
            case let .notUsable(name): "Swift does not allow '\(name)' as a name after a dot"
            }
        }
    }
}
