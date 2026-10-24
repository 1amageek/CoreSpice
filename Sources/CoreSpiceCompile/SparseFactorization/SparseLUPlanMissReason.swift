/// A checked numerical prefix changed, requiring full dynamic LU from column zero.
public enum SparseLUPlanMissReason: Sendable {
    case pivot
    case lowerPattern
    case upperPattern
}
