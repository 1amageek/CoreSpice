import CoreSpiceAnalysis
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceOSDI

/// A scoped view of one terminal failed Newton attempt and original-source equations.
public struct NativeDCFailureObservation: ~Copyable {
    public enum Availability: String, Sendable {
        case available, unsupported, capacity, workLimit, cancelled
        case compensatedCoordinates, unfinishedUpdate, invalidCapture, unexpectedFailure, physicalFailure
    }
    public enum AccessFailure: Error { case unavailable }
    public enum LinearUnknownMode: String, Sendable, Equatable { case absoluteSolution, newtonCorrection }
    internal let outcome: DCFailureStateCaptureSlot.Outcome?
    internal let physical: NativeDCPhysicalObservation?
    internal let physicalAdmittedByteCount: UInt64
    internal let physicalAcceptedWorkUnits: Int
    public let contextRetainedBytes: UInt64
    public let stateAvailability: Availability
    public let physicalAvailability: Availability
    public let secondaryError: (any Error)?
    public var token: UInt64? { outcome?.context.token }
    public var gmin: Double? { outcome?.context.gmin }
    public var sourceScale: Double? { outcome?.context.sourceScale }
    public var linearUnknownMode: LinearUnknownMode? {
        guard let mode = outcome?.context.linearUnknownMode else { return nil }
        switch mode {
        case .absoluteSolution: return .absoluteSolution
        case .newtonCorrection: return .newtonCorrection
        }
    }
    public var sourceMode: String? {
        guard let mode = outcome?.context.sourceMode else { return nil }
        switch mode { case .operatingPoint: return "operatingPoint"
        case .transientInitialization: return "transientInitialization" }
    }
    public var iteration: Int? { outcome?.iterations }
    public var damping: Double? { outcome?.capture?.damping }
    public var dimension: Int? { outcome?.capture?.matrix.dimension }
    public var stateAdmittedBytes: UInt64 { outcome?.retainedBytes ?? 0 }
    public var stateRetainedBytes: UInt64 { outcome?.capture?.retainedBytes ?? 0 }
    public var stateWorkUnits: Int { outcome?.workUnits ?? 0 }
    public var physicalRetainedBytes: UInt64 { physical?.retainedBytes ?? 0 }
    public var physicalAdmittedBytes: UInt64 { physicalAdmittedByteCount }
    public var physicalWorkUnits: Int { physicalAcceptedWorkUnits }

    internal static func deliver(outcome: DCFailureStateCaptureSlot.Outcome?,
        initialAvailability: DCFailureDiagnosticControl.Availability?, initialSecondary: (any Error)?,
        validator: NativeOSDIPhysicalValidator?, devices: [any BoundDevice],
        record: NativeCircuitPreparationRecord, budget: TransientExecutionBudget,
        storage: NativeExecutionStorage, cancellation: CancellationToken,
        contextRetainedBytes: UInt64, observer: any NativeDCFailureObserving) {
        var physical: NativeDCPhysicalObservation?
        var status = availability(outcome?.availability ?? initialAvailability ?? .invalidCapture)
        var secondary = outcome?.secondary ?? initialSecondary
        var physicalBytes: UInt64 = 0, physicalWork = 0
        if let capture = outcome?.capture {
            let control = DCFailureDiagnosticControl(budget: budget, storage: storage, cancellation: cancellation)
            do {
                guard let validator else { throw DCFailureDiagnosticControl.Failure.unavailable(.unsupported) }
                physical = try NativeDCPhysicalObservation.collect(capture: capture, validator: validator,
                    devices: devices, record: record, control: control)
                status = .available
            } catch DCFailureDiagnosticControl.Failure.unavailable(let reason) {
                status = availability(reason)
            } catch DCFailureDiagnosticControl.Failure.unexpected(let error) {
                status = .unexpectedFailure; secondary = error
            } catch let error as OSDIAdapterFailure {
                if case .cancelled = error { status = .cancelled } else { status = .physicalFailure }
                secondary = error
            } catch let error as SPICENativeExecutionError {
                if case .cancelled = error { status = .cancelled } else { status = .physicalFailure }
                secondary = error
            } catch {
                status = .unexpectedFailure; secondary = error
            }
            physicalBytes = control.retainedBytes; physicalWork = control.workUnits
        }
        let observation = NativeDCFailureObservation(outcome: outcome, physical: physical,
            physicalAdmittedByteCount: physicalBytes, physicalAcceptedWorkUnits: physicalWork,
            contextRetainedBytes: contextRetainedBytes,
            stateAvailability: availability(outcome?.availability ?? initialAvailability ?? .invalidCapture),
            physicalAvailability: status, secondaryError: secondary)
        observer.observe(observation)
    }

    internal static func availability(_ value: DCFailureDiagnosticControl.Availability) -> Availability {
        switch value {
        case .available: return .available
        case .unsupported: return .unsupported
        case .capacity: return .capacity
        case .workLimit: return .workLimit
        case .cancelled: return .cancelled
        case .compensatedCoordinates: return .compensatedCoordinates
        case .unfinishedUpdate: return .unfinishedUpdate
        case .invalidCapture: return .invalidCapture
        case .unexpectedFailure: return .unexpectedFailure
        }
    }
    public borrowing func withLinearSystem<Result>(
        _ body: (borrowing Span<Int>, borrowing Span<Int>, borrowing Span<Double>, borrowing Span<Double>) throws -> Result
    ) throws -> Result {
        guard let capture = outcome?.capture else { throw AccessFailure.unavailable }
        return try withExtendedLifetime(capture) {
            try Self.lendLinearSystem(capture.matrix.structure.rowPointers, capture.matrix.structure.columnIndices,
                capture.matrix.values, capture.rhs, body)
        }
    }
    private static func lendLinearSystem<Result>(
        _ rows: borrowing [Int], _ columns: borrowing [Int],
        _ values: borrowing [Double], _ rhs: borrowing [Double],
        _ body: (borrowing Span<Int>, borrowing Span<Int>, borrowing Span<Double>, borrowing Span<Double>) throws -> Result
    ) rethrows -> Result {
        let rowView = rows.span, columnView = columns.span
        let valueView = values.span, rhsView = rhs.span
        return try body(rowView, columnView, valueView, rhsView)
    }
    public borrowing func withPrevious<Result>(_ body: (borrowing Span<Double>) throws -> Result) throws -> Result {
        guard let capture = outcome?.capture else { throw AccessFailure.unavailable }
        return try capture.previous.withHighValues(body)
    }
    public borrowing func withCurrent<Result>(_ body: (borrowing Span<Double>) throws -> Result) throws -> Result {
        guard let capture = outcome?.capture else { throw AccessFailure.unavailable }
        return try capture.current.withHighValues(body)
    }
    public borrowing func withRefinedAbsoluteCandidate<Result>(
        _ body: (borrowing Span<Double>) throws -> Result
    ) throws -> Result {
        guard let capture = outcome?.capture else { throw AccessFailure.unavailable }
        return try capture.refinedAbsoluteCandidate.withHighValues(body)
    }
    public borrowing func withStageResidual<Result>(_ body: (borrowing Span<Double>) throws -> Result) throws -> Result {
        guard let capture = outcome?.capture else { throw AccessFailure.unavailable }
        return try capture.withStageResidual(body)
    }
    public borrowing func withOriginalPhysicalPrevious<Result>(
        _ body: (borrowing Span<Double>) throws -> Result
    ) throws -> Result {
        guard let physical else { throw AccessFailure.unavailable }
        return try physical.withPrevious(body)
    }
    public borrowing func withOriginalPhysicalCurrent<Result>(
        _ body: (borrowing Span<Double>) throws -> Result
    ) throws -> Result {
        guard let physical else { throw AccessFailure.unavailable }
        return try physical.withCurrent(body)
    }
}
