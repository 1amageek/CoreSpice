import CoreSpiceCompile
import CoreSpiceDevices
import CoreSpiceEvent
import Synchronization

/// One correlated latest failure; the next NR invalidates it before doing work.
package final class DCFailureStateCaptureSlot: Sendable {
    package enum LinearUnknownMode: Sendable, Equatable { case absoluteSolution, newtonCorrection }
    package struct Context: Sendable {
        package let token: UInt64
        package let gmin: Double
        package let sourceScale: Double
        package let sourceMode: IndependentSourceDCMode
        package let linearUnknownMode: LinearUnknownMode?
        package init(token: UInt64, gmin: Double, sourceScale: Double,
                     sourceMode: IndependentSourceDCMode, linearUnknownMode: LinearUnknownMode? = nil) {
            self.token = token; self.gmin = gmin; self.sourceScale = sourceScale
            self.sourceMode = sourceMode; self.linearUnknownMode = linearUnknownMode
        }
    }
    package struct Outcome: Sendable {
        package let context: Context
        package let iterations: Int
        package let residualBits: UInt64
        package let capture: DCFailureStateCapture?
        package let availability: DCFailureDiagnosticControl.Availability
        package let secondary: (any Error)?
        package let retainedBytes: UInt64
        package let workUnits: Int
    }
    private struct State: Sendable {
        var next: UInt64 = 0
        var active: Context?
        var outcome: Outcome?
    }
    private let state = Mutex(State())
    private let lease: (any Sendable)?

    package init(retaining lease: (any Sendable)? = nil) { self.lease = lease }
    package static var metadataByteCount: Int {
        MemoryLayout<Mutex<State>>.stride + MemoryLayout<(any Sendable)?>.stride
            + 2 * MemoryLayout<UInt>.stride + DCFailureDiagnosticControl.metadataByteCount
    }
    package func begin(gmin: Double, sourceScale: Double, sourceMode: IndependentSourceDCMode) -> Context? {
        let result = state.withLock { value -> (Context?, Outcome?) in
            let old = value.outcome; value.outcome = nil; value.active = nil
            let (next, overflow) = value.next.addingReportingOverflow(1)
            guard !overflow else { return (nil, old) }
            value.next = next
            let context = Context(token: next, gmin: gmin, sourceScale: sourceScale, sourceMode: sourceMode)
            value.active = context
            return (context, old)
        }
        withExtendedLifetime(result.1) {}
        return result.0
    }
    package func invalidate(_ context: Context?) {
        let old = state.withLock { value -> Outcome? in
            guard let context, value.active?.token == context.token else { return nil }
            let old = value.outcome; value.active = nil; value.outcome = nil
            return old
        }
        withExtendedLifetime(old) {}
    }
    package func take(matching error: any Error) -> Outcome? {
        guard case AnalysisError.convergenceFailure(let iterations, let residual) = error else { return nil }
        return state.withLock { value in
            guard let outcome = value.outcome, outcome.context.token == value.active?.token,
                  outcome.iterations == iterations, outcome.residualBits == residual.bitPattern else { return nil }
            value.outcome = nil; value.active = nil
            return outcome
        }
    }
    package func record(context: Context, iterations: Int, residualNorm: Double, damping: Double,
        matrix: borrowing SparseMatrix, rhs: borrowing [Double], previous: borrowing [Double],
        current: borrowing [Double], refined: borrowing [Double], residual: borrowing [Double],
        linearUnknownMode: LinearUnknownMode = .absoluteSolution,
        compensated: Bool, unfinished: Bool, preparation: AnalysisSolutionStatePreparation?,
        budget: TransientExecutionBudget?, storage: (any AnalysisResultStorageAccounting)?, cancellation: CancellationToken) {
        guard state.withLock({ $0.active?.token == context.token }) else { return }
        let observedContext = Context(token: context.token, gmin: context.gmin, sourceScale: context.sourceScale,
            sourceMode: context.sourceMode, linearUnknownMode: linearUnknownMode)
        let control = DCFailureDiagnosticControl(budget: budget, storage: storage, cancellation: cancellation)
        let capture: DCFailureStateCapture?
        let availability: DCFailureDiagnosticControl.Availability
        let secondary: (any Error)?
        do {
            if compensated { throw DCFailureDiagnosticControl.Failure.unavailable(.compensatedCoordinates) }
            if unfinished { throw DCFailureDiagnosticControl.Failure.unavailable(.unfinishedUpdate) }
            guard let preparation else { throw DCFailureDiagnosticControl.Failure.unavailable(.unsupported) }
            capture = try DCFailureStateCapture.make(context: observedContext, iteration: iterations, damping: damping,
                matrix: matrix, rhs: rhs, previous: previous, current: current, refined: refined, residual: residual,
                preparation: preparation, control: control)
            availability = .available; secondary = nil
        } catch DCFailureDiagnosticControl.Failure.unavailable(let reason) {
            capture = nil; availability = reason; secondary = nil
        } catch DCFailureDiagnosticControl.Failure.unexpected(let error) {
            capture = nil; availability = .unexpectedFailure; secondary = error
        } catch {
            capture = nil; availability = .unexpectedFailure; secondary = error
        }
        let outcome = Outcome(context: observedContext, iterations: iterations, residualBits: residualNorm.bitPattern,
            capture: capture, availability: availability, secondary: secondary,
            retainedBytes: control.retainedBytes, workUnits: control.workUnits)
        let old = state.withLock { value -> Outcome? in
            guard value.active?.token == context.token else { return nil }
            let old = value.outcome
            value.outcome = outcome
            return old
        }
        withExtendedLifetime(old) {}
    }
}
