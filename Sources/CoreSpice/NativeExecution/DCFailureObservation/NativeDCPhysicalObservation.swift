import CoreSpiceAnalysis
import CoreSpiceDevices
import CoreSpiceIR
import CoreSpiceOSDI

/// Owns two admitted physical vectors collected after the original recovery ends.
internal final class NativeDCPhysicalObservation: Sendable {
    private let previous: UniqueArray<Double>
    private let current: UniqueArray<Double>
    private let lease: any Sendable
    let retainedBytes: UInt64
    let workUnits: Int
    private init(previous: consuming UniqueArray<Double>, current: consuming UniqueArray<Double>,
                 lease: any Sendable, retainedBytes: UInt64, workUnits: Int) {
        self.previous = previous; self.current = current; self.lease = lease
        self.retainedBytes = retainedBytes; self.workUnits = workUnits
    }
    borrowing func withPrevious<Result>(_ body: (borrowing Span<Double>) throws -> Result) rethrows -> Result {
        try withExtendedLifetime(self) { try Self.lend(previous, body) }
    }
    borrowing func withCurrent<Result>(_ body: (borrowing Span<Double>) throws -> Result) rethrows -> Result {
        try withExtendedLifetime(self) { try Self.lend(current, body) }
    }
    private static func lend<Result>(_ values: borrowing UniqueArray<Double>,
        _ body: (borrowing Span<Double>) throws -> Result) rethrows -> Result {
        let span = values.span
        return try body(span)
    }
    static func contributionLimit(devices: [any BoundDevice], record: NativeCircuitPreparationRecord) throws -> Int {
        do {
            guard let limit = try NativeOSDIPhysicalValidator.contributionLimit(devices: devices, record: record) else {
                throw DCFailureDiagnosticControl.Failure.unavailable(.unsupported)
            }
            return limit
        } catch NativeOSDIPhysicalValidator.ContributionFailure.invalidCapture {
            throw DCFailureDiagnosticControl.Failure.unavailable(.invalidCapture)
        } catch NativeOSDIPhysicalValidator.ContributionFailure.capacity {
            throw DCFailureDiagnosticControl.Failure.unavailable(.invalidCapture)
        }
    }

    static func collect(capture: DCFailureStateCapture, validator: NativeOSDIPhysicalValidator,
                        devices: [any BoundDevice], record: NativeCircuitPreparationRecord,
                        control: DCFailureDiagnosticControl) throws -> NativeDCPhysicalObservation {
        let count = capture.current.count
        guard validator.contributors.count == devices.count else {
            throw DCFailureDiagnosticControl.Failure.unavailable(.invalidCapture)
        }
        switch (capture.context.sourceMode, validator.sourceMode) {
        case (.operatingPoint, .operatingPoint), (.transientInitialization, .transientInitialization): break
        default: throw DCFailureDiagnosticControl.Failure.unavailable(.invalidCapture)
        }
        let limit = try contributionLimit(devices: devices, record: record)
        let terms = try DCFailureDiagnosticControl.product(limit, 16)
        let rows = try DCFailureDiagnosticControl.product(count, 6)
        let entries = try DCFailureDiagnosticControl.product(devices.count, 2)
        let onePass = try DCFailureDiagnosticControl.sum(DCFailureDiagnosticControl.sum(terms, rows),
                                                        DCFailureDiagnosticControl.sum(entries, 32))
        let work = try DCFailureDiagnosticControl.product(onePass, 2)
        let buffers = try DCFailureDiagnosticControl.product(count, 2 * MemoryLayout<Double>.stride)
        let metadata = 2 * MemoryLayout<UniqueArray<Double>>.stride + MemoryLayout<any Sendable>.stride
            + MemoryLayout<UInt64>.stride + MemoryLayout<Int>.stride + 2 * MemoryLayout<UInt>.stride
        let lease = try control.reserveStorage(byteCount: DCFailureDiagnosticControl.sum(buffers, metadata))
        try control.checkpoint(workUnits: work)
        var previous = UniqueArray<Double>(capacity: count), current = UniqueArray<Double>(capacity: count)
        try validator.collect(state: SolutionState(current: capture.previous), maximumContributions: limit) { _, value in
            previous.append(value)
        }
        try control.checkpoint(workUnits: 0)
        try validator.collect(state: SolutionState(current: capture.current), maximumContributions: limit) { _, value in
            current.append(value)
        }
        try control.checkpoint(workUnits: 0)
        return NativeDCPhysicalObservation(previous: previous, current: current, lease: lease,
            retainedBytes: control.retainedBytes, workUnits: control.workUnits)
    }
}
