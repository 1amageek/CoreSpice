import CoreSpiceAnalysis
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceIR
import CoreSpiceIO
import CoreSpiceParsedIR

/// A consistency or entire-history result over the actual original MNA axes.
package final class NativeLinearInitialRelation: Sendable {
    package typealias S = DescriptorScalar
    package enum Side: Sendable { case left, right }
    package enum Scope: Sendable, Equatable {
        case local(time: Double, side: Side)
        case boundedEntireDC
    }
    package enum Status: Equatable, Sendable {
        case inconsistentSide, noBoundedEntireResponse
        case consistent(free: Int), boundedEntire(free: Int)
    }
    package enum Failure: Error {
        case missingControlledPreparation, invalidBinding, invalidInput, capacityExceeded, cancelled
        case missingSourceJet(String), nonconstantSource(String), unsupportedProducer(String)
        case resourceFailure(any Error)
    }

    package let scope: Scope
    package let status: Status
    package let preparation: NativeCircuitPreparationRecord
    private let relation: DescriptorRelation?
    private let lease: any Sendable
    private let control: NativeConstitutivePreparationControl

    private init(scope: Scope, preparation: NativeCircuitPreparationRecord, relation: DescriptorRelation?,
        control: NativeConstitutivePreparationControl, lease: any Sendable) {
        self.scope = scope
        self.preparation = preparation
        self.relation = relation
        self.control = control
        self.lease = lease
        switch (scope, relation) {
        case (.local, nil): status = .inconsistentSide
        case (.boundedEntireDC, nil): status = .noBoundedEntireResponse
        case (.local, let result?): status = .consistent(free: result.freeCount)
        case (.boundedEntireDC, let result?): status = .boundedEntire(free: result.freeCount)
        }
    }

    package enum Direction: Equatable, Sendable { case physicalStorage, floatingVoltage, unconstrainedCurrent }

    /// Identifies the original free coordinate and whether it changes physical storage.
    package func direction(_ index: Int, cancellation: CancellationToken) throws -> (row: Int, kind: Direction) {
        guard let relation else { throw Failure.invalidInput }
        let axis = try relation.freeAxis(index) { try control.checkpoint(workUnits: $0, cancellation: cancellation) }
        if axis.stored { return (axis.row, .physicalStorage) }
        for (variable, row) in preparation.plan.topology.variableMap {
            try control.checkpoint(workUnits: 1, cancellation: cancellation)
            if row == axis.row {
                switch variable {
                case .nodeVoltage: return (row, .floatingVoltage)
                case .branchCurrent: return (row, .unconstrainedCurrent)
                }
            }
        }
        throw Failure.invalidBinding
    }

    /// Checks an actual one-sided pair with the same owner, time and all storage rows.
    package func admitsCorner(to right: NativeLinearInitialRelation, leftState: [S], leftVelocity: [S],
        rightState: [S], rightVelocity: [S], signedCharge: [S], cancellation: CancellationToken) throws -> Bool {
        try control.checkpoint(workUnits: 0, cancellation: cancellation)
        guard right.control === control, case .local(let time, .left) = scope,
              right.scope == .local(time: time, side: .right) else { throw Failure.invalidBinding }
        guard try accepts(state: leftState, velocity: leftVelocity, signedCharge: signedCharge,
            cancellation: cancellation) else { return false }
        return try right.accepts(state: rightState, velocity: rightVelocity, signedCharge: signedCharge,
            cancellation: cancellation)
    }

    /// Evaluates the entire affine family, with all independent values supplied in original axis order.
    package func coordinate(at row: Int, free: [S], cancellation: CancellationToken) throws -> S {
        guard let relation else { throw Failure.invalidInput }
        return try relation.coordinate(at: row, free: free) {
            try control.checkpoint(workUnits: $0, cancellation: cancellation)
        }
    }

    /// Returns nil exactly when this observable is unbounded on the nonempty family.
    package func constantProjection(_ weights: [S], cancellation: CancellationToken) throws -> S? {
        guard let relation else { throw Failure.invalidInput }
        return try relation.constantProjection(weights) {
            try control.checkpoint(workUnits: $0, cancellation: cancellation)
        }
    }

    /// Replays a complete witness with signed storage in the same original row order.
    package func accepts(state: [S], velocity: [S], signedCharge: [S], cancellation: CancellationToken) throws -> Bool {
        try control.checkpoint(workUnits: 0, cancellation: cancellation)
        guard let relation else { return false }
        return try relation.accepts(state: state, velocity: velocity, signedCharge: signedCharge) {
            try control.checkpoint(workUnits: $0, cancellation: cancellation)
        }
    }

    /// Resolves the exact affine jet on the requested side of a continuous source segment.
    // FIXME(INCOMPLETE_IMPLEMENTATION): Non-affine inputs on the descriptor path
    // still need checked one-sided jets and history bounds before general admission.
    private static func jet(_ waveform: Waveform, name: String, scope: Scope, tick: (Int) throws -> Void)
        throws -> (value: S, slope: S) {
        if case .dc(let value) = waveform { return (try S(value), 0) }
        guard case .local(let time, let side) = scope else { throw Failure.nonconstantSource(name) }
        guard case .pwl(let points) = waveform, let first = points.first, let last = points.last else {
            throw Failure.missingSourceJet(name)
        }
        if time < first.time || (time == first.time && side == .left) { return (try S(first.value), 0) }
        if time > last.time || (time == last.time && side == .right) { return (try S(last.value), 0) }
        for j in 1..<points.count {
            try tick(1)
            let l = points[j-1], r = points[j]
            if time > r.time || (time == r.time && side == .right) { continue }
            guard l.time <= time, l.time < r.time else { throw Failure.invalidBinding }
            let dt = try S(r.time) - S(l.time)
            let slope = try (S(r.value) - S(l.value)) / dt
            let value = try S(l.value) + (S(time) - S(l.time)) * slope
            return (value, slope)
        }
        throw Failure.missingSourceJet(name)
    }

    private static func assemble(_ devices: [any BoundDevice], record: NativeCircuitPreparationRecord,
        scope: Scope, tick: (Int) throws -> Void) throws -> LinearDescriptor {
        var rows = try LinearDescriptor(dimension: record.plan.topology.dimension, tick: tick)
        for device in devices {
            try tick(1)
            let name = device.instance.name
            if let current = device as? BoundCurrentSource {
                let law = current.descriptorBinding
                let u = try jet(law.waveform, name: name, scope: scope, tick: tick)
                if let p = law.positiveRow { try rows.force(row: p, value: 0 - u.value, slope: 0 - u.slope) }
                if let n = law.negativeRow { try rows.force(row: n, value: u.value, slope: u.slope) }
                continue
            }
            if let coil = device as? BoundInductor {
                let law = coil.descriptorBinding
                guard let branch = law.row else { throw Failure.invalidBinding }
                if let p = law.positiveRow {
                    try rows.stamp(row: p, column: branch, coefficient: 1)
                    try rows.stamp(row: branch, column: p, coefficient: 1)
                }
                if let n = law.negativeRow {
                    try rows.stamp(row: n, column: branch, coefficient: -1)
                    try rows.stamp(row: branch, column: n, coefficient: -1)
                }
                try rows.stamp(row: branch, column: branch, coefficient: S(-law.inductance), storage: true)
                continue
            }
            guard let linear = device as? any ContinuousEquationLinearLawProviding else {
                throw Failure.unsupportedProducer(name)
            }
            if let voltage = device as? BoundVoltageSource {
                let fact = try voltage.independentVoltageSourceFact()
                let u = try jet(fact.waveform, name: name, scope: scope, tick: tick)
                try rows.force(row: fact.branchRow, value: u.value, slope: u.slope)
            }
            var firstTerminalTerm = true
            try linear.visitContinuousEquationLinearLaw(checkpoint: { try tick(1) }) { term in
                try term.validateJoin(variableMap: record.plan.topology.variableMap, device: name)
                let coefficient = Double(bitPattern: term.coefficientBits)
                if firstTerminalTerm && (device is BoundResistor || device is BoundCapacitor) {
                    // The device enumerates pp,pn,np,nn, omitting only ground terms.
                    guard term.row == term.column, coefficient >= 0 else { throw Failure.unsupportedProducer(name) }
                    firstTerminalTerm = false
                }
                try rows.stamp(row: term.row, column: term.column, coefficient: S(coefficient),
                    storage: term.plane == .charge, dissipative: device is BoundResistor)
            }
        }
        return rows
    }

    // FIXME(INCOMPLETE_IMPLEMENTATION): Nonlinear mode and rank transitions remain
    // outside this original linear relation. They require a complete guarded
    // descriptor cover before arbitrary-circuit history admission.
    internal static func check(record: NativeCircuitPreparationRecord, devices: [any BoundDevice], scope: Scope,
        limits: NativePrescribedVoltageExteriorExclusionLimits, cancellation: CancellationToken) throws(Failure) -> NativeLinearInitialRelation {
        do {
            guard let control = record.constitutiveBacking?.control else { throw Failure.missingControlledPreparation }
            func tick(_ count: Int) throws { try control.checkpoint(workUnits: count, cancellation: cancellation) }
            try tick(0)
            if case .local(let time, _) = scope, !time.isFinite || time < 0 { throw Failure.invalidInput }
            let n = record.plan.topology.dimension
            guard n <= limits.maximumAxes else { throw Failure.capacityExceeded }
            let bytes = try LinearDescriptor.storage(dimension: n)
            let retained = try NativePrescribedVoltageArithmetic.add(bytes.result,
                MemoryLayout<(NativeCircuitPreparationRecord, Scope, Status, any Sendable, NativeConstitutivePreparationControl)>.stride)
            let axisBytes = try NativePrescribedVoltageArithmetic.multiply(n, MemoryLayout<MNAVariable?>.stride)
            guard retained <= limits.maximumRetainedBytes,
                  max(bytes.scratch, axisBytes + MemoryLayout<[MNAVariable?]>.stride) <= limits.maximumWorkspaceBytes
            else { throw Failure.capacityExceeded }
            if let foreign = record.osdiPreparationRecords.first { throw Failure.unsupportedProducer(foreign.instanceName) }
            try NativeConstitutiveInspection.validate(record: record, devices: devices, cancellation: cancellation, linearDescriptor: true)
            try tick(0)
            let lease = try control.reserveNativeStorage(kind: .liveOwnedBytes, byteCount: UInt64(retained), cancellation: cancellation)
            let result: DescriptorRelation?
            do {
                let workspace = try control.reserveStorage(byteCount: bytes.scratch, cancellation: cancellation)
                defer { withExtendedLifetime(workspace) {} }
                let descriptor = try assemble(devices, record: record, scope: scope, tick: tick)
                result = try descriptor.solve(entireDC: scope == .boundedEntireDC, tick: tick)
            }
            try tick(0)
            return NativeLinearInitialRelation(scope: scope, preparation: record, relation: result, control: control, lease: lease)
        } catch let failure as Failure { throw failure }
        catch DescriptorScalar.Failure.capacityExceeded, LinearDescriptor.Failure.capacityExceeded,
              NativePrescribedVoltageFailure.capacityExceeded, NativeConstitutivePreparationControl.Failure.capacityExceeded,
              NativeConstitutiveInspection.Failure.capacityExceeded { throw .capacityExceeded }
        catch NativeConstitutiveInspection.Failure.unsupportedProducer(let name) { throw .unsupportedProducer(name) }
        catch NativeConstitutiveInspection.Failure.invalidBinding, is DescriptorScalar.Failure, is LinearDescriptor.Failure {
            throw .invalidBinding
        } catch NativeConstitutiveInspection.Failure.cancelled, NativeConstitutivePreparationControl.Failure.cancelled,
                SPICESimulationResources.ResourceError.cancelled, is CancellationError { throw .cancelled }
        catch { throw .resourceFailure(error) }
    }
}
