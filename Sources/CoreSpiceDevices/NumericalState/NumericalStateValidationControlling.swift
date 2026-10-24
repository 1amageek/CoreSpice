/// Accounting and cancellation for concrete numerical-state validation.
///
/// A returned lease must retain its reservation until its final owner releases it.
/// The controller never decides whether numerical input is valid.
public protocol NumericalStateValidationControlling: Sendable {
    func checkpoint(workUnits: Int) throws
    func reserveStorage(byteCount: Int) throws -> any Sendable
}

internal enum NumericalStateValidationStorage {
    static let batchSize = 256

    static func byteCount(count: Int, stride: Int, overhead: Int = 0) throws -> Int {
        let (payload, productOverflow) = count.multipliedReportingOverflow(by: stride)
        let (total, sumOverflow) = payload.addingReportingOverflow(overhead)
        guard count >= 0, stride >= 0, overhead >= 0,
              !productOverflow, !sumOverflow else {
            throw SolutionStateAccessError.storageSizeOverflow
        }
        return total
    }
}
