/// One capacitor field before order-dependent source rewriting.
public struct ParsedCapacitorSourceField: Sendable, Hashable {
    public enum Role: Sendable, Hashable {
        case positionalValue
        case model
        case modelCandidate
        case parameter(String)
    }

    public let role: Role
    public let value: ParsedParameterValue
    /// True for a braced, quoted or admitted complete named expression entrance.
    public let isExpression: Bool
    public let location: SourceLocation?
    public let origin: ParsedStatementOrigin?

    public init(role: Role, value: ParsedParameterValue, isExpression: Bool = false,
                location: SourceLocation? = nil, origin: ParsedStatementOrigin? = nil) {
        self.role = role
        self.value = value
        self.isExpression = isExpression
        self.location = location
        self.origin = origin
    }
}
