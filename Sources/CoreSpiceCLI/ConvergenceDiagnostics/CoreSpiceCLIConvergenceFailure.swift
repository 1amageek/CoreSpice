/// Final Newton measurements. The norm has no single physical unit across mixed rows.
public struct CoreSpiceCLIConvergenceFailure: Codable, Sendable, Hashable {
    public let iterations: Int
    public let residualNorm: Double

    var isValid: Bool {
        iterations > 0 && residualNorm.isFinite && residualNorm >= 0
    }
}
