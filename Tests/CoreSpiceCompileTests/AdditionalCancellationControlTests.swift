import CoreSpiceCompile
import Synchronization
import Testing

@Suite("Additional solver cancellation capability", .timeLimit(.minutes(1)))
struct AdditionalCancellationControlTests {
    @Test func unsupportedWitnessRefusesBeforeLegacyCallbacksThroughExistential() throws {
        let legacy = LegacyControl()
        let control: any LinearSolverExecutionControlling = legacy
        #expect(throws: SparseSolverError.executionControlUnsupported) {
            try control.checkpoint(workUnits: 8, cancellation: .init())
        }
        #expect(throws: SparseSolverError.executionControlUnsupported) {
            _ = try control.reserveStorage(byteCount: 64, cancellation: .init())
        }
        #expect(legacy.calls.withLock { $0 } == 0)
        try control.checkpoint(workUnits: 8)
        _ = try control.reserveStorage(byteCount: 64)
        #expect(legacy.calls.withLock { $0 } == 2)
    }

    private final class LegacyControl: LinearSolverExecutionControlling {
        let calls = Mutex(0)
        func checkpoint(workUnits: Int) throws { calls.withLock { $0 += 1 } }
        func reserveStorage(byteCount: Int) throws -> any Sendable {
            calls.withLock { $0 += 1 }
            return byteCount
        }
    }
}
