import CoreSpiceCompile
import CoreSpiceDevices
import CoreSpiceIR

/// Immutable exact failed state; frames retain their original prepared layout.
package final class DCFailureStateCapture: Sendable {
    package let context: DCFailureStateCaptureSlot.Context
    package let iteration: Int
    package let damping: Double
    package let matrix: SparseMatrix
    package let rhs: [Double]
    package let previous: ValidatedSolutionFrame
    package let current: ValidatedSolutionFrame
    package let refinedAbsoluteCandidate: ValidatedSolutionFrame
    private let stageResidual: UniqueArray<Double>
    private let lease: any Sendable
    package let retainedBytes: UInt64
    package let workUnits: Int

    private init(context: DCFailureStateCaptureSlot.Context, iteration: Int, damping: Double,
                 matrix: SparseMatrix, rhs: [Double], previous: ValidatedSolutionFrame,
                 current: ValidatedSolutionFrame, refined: ValidatedSolutionFrame,
                 residual: consuming UniqueArray<Double>, lease: any Sendable,
                 retainedBytes: UInt64, workUnits: Int) {
        self.context = context; self.iteration = iteration; self.damping = damping
        self.matrix = matrix; self.rhs = rhs; self.previous = previous; self.current = current
        refinedAbsoluteCandidate = refined; stageResidual = residual; self.lease = lease
        self.retainedBytes = retainedBytes; self.workUnits = workUnits
    }
    package borrowing func withStageResidual<Result>(_ body: (borrowing Span<Double>) throws -> Result) rethrows -> Result {
        try withExtendedLifetime(self) { try Self.lend(stageResidual, body) }
    }
    private static func lend<Result>(_ values: borrowing UniqueArray<Double>,
        _ body: (borrowing Span<Double>) throws -> Result) rethrows -> Result {
        let span = values.span
        return try body(span)
    }
    package static func make(context: DCFailureStateCaptureSlot.Context, iteration: Int, damping: Double,
        matrix: borrowing SparseMatrix, rhs: borrowing [Double], previous: borrowing [Double],
        current: borrowing [Double], refined: borrowing [Double], residual: borrowing [Double],
        preparation: AnalysisSolutionStatePreparation, control: DCFailureDiagnosticControl) throws -> DCFailureStateCapture {
        let count = matrix.dimension
        guard count == previous.count, count == current.count, count == refined.count,
              count == residual.count, count == rhs.count else {
            throw DCFailureDiagnosticControl.Failure.unavailable(.invalidCapture)
        }
        // The existing frame factories own their exact capacity/metadata formula.
        // No retained frame is published before their nonpoisoning admission.
        let previousFrame = try preparation.layout.validateFrame(high: copy previous, low: nil, control: control)
        let currentFrame = try preparation.layout.validateFrame(high: copy current, low: nil, control: control)
        let refinedFrame = try preparation.layout.validateFrame(high: copy refined, low: nil, control: control)
        let doubleCapacity = try DCFailureDiagnosticControl.sum(matrix.values.capacity, rhs.capacity)
        let integerCapacity = try DCFailureDiagnosticControl.sum(matrix.structure.rowPointers.capacity,
                                                                 matrix.structure.columnIndices.capacity)
        let doubles = try DCFailureDiagnosticControl.product(doubleCapacity, MemoryLayout<Double>.stride)
        let integers = try DCFailureDiagnosticControl.product(integerCapacity, MemoryLayout<Int>.stride)
        let misses = try DCFailureDiagnosticControl.product(matrix.structuralMisses.capacity,
                                                             MemoryLayout<SparseMatrixStructuralMiss>.stride)
        let residualBytes = try DCFailureDiagnosticControl.product(count, MemoryLayout<Double>.stride)
        let metadata = MemoryLayout<DCFailureStateCaptureSlot.Context>.stride + MemoryLayout<Int>.stride
            + MemoryLayout<Double>.stride + MemoryLayout<SparseMatrix>.stride + MemoryLayout<[Double]>.stride
            + 3 * MemoryLayout<ValidatedSolutionFrame>.stride + MemoryLayout<UniqueArray<Double>>.stride
            + MemoryLayout<any Sendable>.stride + MemoryLayout<UInt64>.stride + MemoryLayout<Int>.stride
            + 2 * MemoryLayout<UInt>.stride
        let bytes = try DCFailureDiagnosticControl.sum(DCFailureDiagnosticControl.sum(doubles, integers),
            DCFailureDiagnosticControl.sum(misses, DCFailureDiagnosticControl.sum(residualBytes, metadata)))
        let lease = try control.reserveStorage(byteCount: bytes)
        try control.checkpoint(workUnits: DCFailureDiagnosticControl.sum(count, 32))
        var copied = UniqueArray<Double>(capacity: count)
        for index in 0..<count { copied.append(residual[index]) }
        return DCFailureStateCapture(context: context, iteration: iteration, damping: damping,
            matrix: copy matrix, rhs: copy rhs, previous: previousFrame, current: currentFrame, refined: refinedFrame,
            residual: copied, lease: lease, retainedBytes: control.retainedBytes, workUnits: control.workUnits)
    }
}
