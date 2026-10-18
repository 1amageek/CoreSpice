import Testing
@testable import CoreSpiceCompile

@Suite("Sparse bounded work polling", .timeLimit(.minutes(1)))
struct SparseBatchPollingTests {
    private enum Stop: Error { case cancelled }
    private struct Control: LinearSolverExecutionControlling {
        func checkpoint(workUnits: Int) throws {
            if workUnits == 0 { throw Stop.cancelled }
        }
        func reserveStorage(byteCount: Int) throws -> any Sendable { byteCount }
    }
    @Test func allocationCreditCannotDelayTraversalCancellation() throws {
        var meter = SparseLUWorkMeter(control: Control())
        try meter.spend(1_000_000)
        #expect(throws: Stop.cancelled) {
            for _ in 0..<256 { try meter.spend() }
        }
    }
}
