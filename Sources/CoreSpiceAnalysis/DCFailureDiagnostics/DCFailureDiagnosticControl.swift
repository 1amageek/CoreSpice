import CoreSpiceDevices
import CoreSpiceEvent
import Synchronization

/// Admits rare observations through the existing invocation without poisoning it.
package final class DCFailureDiagnosticControl: NumericalStateValidationControlling {
    package enum Availability: String, Sendable {
        case available, unsupported, capacity, workLimit, cancelled
        case compensatedCoordinates, unfinishedUpdate, invalidCapture, unexpectedFailure
    }
    package enum Failure: Error {
        case unavailable(Availability)
        case unexpected(any Error)
    }
    private struct Usage: Sendable { var bytes: UInt64 = 0; var work = 0 }
    private let usage = Mutex(Usage())
    private let budget: TransientExecutionBudget?
    private let storage: (any AnalysisResultStorageAccounting)?
    private let cancellation: CancellationToken

    package static var metadataByteCount: Int {
        MemoryLayout<Mutex<Usage>>.stride + MemoryLayout<TransientExecutionBudget?>.stride
            + MemoryLayout<(any AnalysisResultStorageAccounting)?>.stride
            + MemoryLayout<CancellationToken>.stride + 2 * MemoryLayout<UInt>.stride
    }

    package init(budget: TransientExecutionBudget?, storage: (any AnalysisResultStorageAccounting)?,
                 cancellation: CancellationToken) {
        self.budget = budget; self.storage = storage; self.cancellation = cancellation
    }
    package var retainedBytes: UInt64 { usage.withLock { $0.bytes } }
    package var workUnits: Int { usage.withLock { $0.work } }

    package func checkpoint(workUnits: Int) throws {
        if cancellation.isCancelled || Task.isCancelled { throw Failure.unavailable(.cancelled) }
        guard workUnits >= 0 else { throw Failure.unavailable(.invalidCapture) }
        do { try budget?.chargeWork(workUnits) }
        catch TransientExecutionError.limitExceeded(let resource, _, _) where resource == "workUnits" {
            throw Failure.unavailable(.workLimit)
        }
        try usage.withLock { value in
            let (next, overflow) = value.work.addingReportingOverflow(workUnits)
            guard !overflow else { throw Failure.unavailable(.invalidCapture) }
            value.work = next
        }
        if cancellation.isCancelled || Task.isCancelled { throw Failure.unavailable(.cancelled) }
    }
    package func reserveStorage(byteCount: Int) throws -> any Sendable {
        try checkpoint(workUnits: 0)
        guard byteCount >= 0 else { throw Failure.unavailable(.invalidCapture) }
        guard let storage else { throw Failure.unavailable(.unsupported) }
        let lease: any Sendable
        switch storage.reserveFailureDiagnosticBytes(UInt64(byteCount)) {
        case .admitted(let admitted): lease = admitted
        case .unavailable(.unsupported): throw Failure.unavailable(.unsupported)
        case .unavailable(.capacity): throw Failure.unavailable(.capacity)
        case .unavailable(.cancelled): throw Failure.unavailable(.cancelled)
        case .unexpectedFailure(let error): throw Failure.unexpected(error)
        }
        try usage.withLock { value in
            let (next, overflow) = value.bytes.addingReportingOverflow(UInt64(byteCount))
            guard !overflow else { throw Failure.unavailable(.invalidCapture) }
            value.bytes = next
        }
        try checkpoint(workUnits: 0)
        return lease
    }
    package static func sum(_ a: Int, _ b: Int) throws -> Int {
        let (value, overflow) = a.addingReportingOverflow(b)
        guard a >= 0, b >= 0, !overflow else { throw Failure.unavailable(.invalidCapture) }
        return value
    }
    package static func product(_ a: Int, _ b: Int) throws -> Int {
        let (value, overflow) = a.multipliedReportingOverflow(by: b)
        guard a >= 0, b >= 0, !overflow else { throw Failure.unavailable(.invalidCapture) }
        return value
    }
}
