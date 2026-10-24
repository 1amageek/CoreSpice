/// Reuse authority for one solver execution epoch; structural preparation is always cached.
public enum SparseLUReusePolicy: Sendable {
    case disabled
    case identicalValues
    case checkedRefactorization
}
