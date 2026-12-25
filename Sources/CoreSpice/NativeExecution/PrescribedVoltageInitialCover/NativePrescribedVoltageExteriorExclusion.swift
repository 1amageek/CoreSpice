import CoreSpiceAnalysis
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceParsedIR

/// Admission failures are distinct from an inconclusive mathematical test.
package enum NativePrescribedVoltageExteriorExclusionFailure: Error, Sendable {
    case missingControlledPreparation, wrongOwner, invalidInput, invalidBinding, capacityExceeded, cancelled
    case numerical(NumericalStateError)
    case resourceFailure(any Error)
}

/// Local limits in addition to the original invocation's cumulative budget.
package struct NativePrescribedVoltageExteriorExclusionLimits: Sendable, Equatable {
    package let maximumAxes: Int
    package let maximumRetainedBytes: Int
    package let maximumWorkspaceBytes: Int

    package init(maximumAxes: Int, maximumRetainedBytes: Int, maximumWorkspaceBytes: Int) {
        self.maximumAxes = maximumAxes
        self.maximumRetainedBytes = maximumRetainedBytes
        self.maximumWorkspaceBytes = maximumWorkspaceBytes
    }
}

/// A checked conclusion bound to one reduced target, parameter scope and original preparation.
package final class NativePrescribedVoltageExteriorExclusion: Sendable {
    /// Requests a proof. No caller-provided scalar estimate carries proof authority.
    package enum Method: Sendable {
        /// Uses exactly the root's retained d0 intervals and the structure's source domain.
        case affine(NativePrescribedVoltageInitialRoot)
        /// Checks the projected algebraic equations for every supplied d0.
        case rowDominance(dynamicInitialCoordinates: [CompensatedEnclosure])
        /// Rechecks full projected residuals on each unbounded exterior cell.
        case exteriorCells(dynamicInitialCoordinates: [CompensatedEnclosure])
        /// Joins all roots of an autonomous, storage-free original system to constant histories.
        case algebraicHistory
        /// Excludes entire responses with strictly outward escape in either time direction.
        case diagonalHistory
        /// Separates physical charge on each tail from all states beyond an inner cut.
        case chargeHistory(lowerCuts: [Double], upperCuts: [Double])
        /// Checks all bounded entire responses over full normalized input histories.
        case boundedHistory
        /// Uses a passive energy estimate including differential and feedthrough capacitances.
        case coupledHistory
    }

    package enum InconclusiveReason: Sendable, Equatable {
        case missingExteriorLaw, unsupportedPassiveTopology, unprovedMargin, outsideTarget
    }

    /// A diagnostic projection. Consumers must retain the evidence for its scope.
    package enum Status: Sendable, Equatable {
        case conditionallyExcluded, uniformlyEnclosed, provenNoncompact
        case inconclusive(InconclusiveReason)
    }

    /// All roots are contained for this evidence's explicit d0 and source ranges.
    package struct Conditional: Sendable {
        package let proof: NativePrescribedVoltageExteriorExclusion
        fileprivate init(_ proof: NativePrescribedVoltageExteriorExclusion) { self.proof = proof }
    }

    /// Every bounded entire response under the retained method's premises has its reduced voltages in the target.
    package struct Uniform: Sendable {
        package let proof: NativePrescribedVoltageExteriorExclusion
        fileprivate init(_ proof: NativePrescribedVoltageExteriorExclusion) { self.proof = proof }

        /// Checks only containment and signed stored charge, without asserting reachability.
        package func admitsStorage(reduced: [Double], signedCharge: [Double],
            cancellation: CancellationToken) throws -> Bool {
            guard case .diagonalHistory = proof.method else { throw NativePrescribedVoltageExteriorExclusionFailure.invalidInput }
            let record = proof.structure.preparation
            let base = try proof.structure.values.reconstructionPayload(record: record)
            guard let control = record.constitutiveBacking?.control, reduced.count == proof.dimension,
                  signedCharge.count == base.plan.axisCount else { throw NativePrescribedVoltageExteriorExclusionFailure.invalidInput }
            for j in reduced.indices {
                try control.checkpoint(workUnits: 1, cancellation: cancellation)
                let x = try CompensatedValue(high: reduced[j])
                guard NativePrescribedVoltageArithmetic.ordered(proof.payload.lower[j], x),
                      NativePrescribedVoltageArithmetic.ordered(x, proof.payload.upper[j]) else { return false }
            }
            for row in signedCharge.indices {
                try control.checkpoint(workUnits: 1, cancellation: cancellation)
                var q: DescriptorScalar = 0
                for term in base.terms {
                    try control.checkpoint(workUnits: 1, cancellation: cancellation)
                    guard term.row == row, term.plane == .charge else { continue }
                    guard let axis = try base.plan.reducedCoordinate(at: row) else {
                        throw NativePrescribedVoltageExteriorExclusionFailure.invalidBinding
                    }
                    let coefficient = try DescriptorScalar(Double(bitPattern: term.coefficientBits))
                    q = try q + coefficient * DescriptorScalar(reduced[axis])
                }
                if try DescriptorScalar(signedCharge[row]) != q { return false }
            }
            return true
        }
    }

    /// The reduced initial family admits an arbitrary constant shift.
    package struct Noncompact: Sendable {
        package let proof: NativePrescribedVoltageExteriorExclusion
        fileprivate init(_ proof: NativePrescribedVoltageExteriorExclusion) { self.proof = proof }
    }

    /// Consumers must distinguish the parameter scopes of the enclosed families.
    package enum Evidence: Sendable {
        case conditional(Conditional)
        case uniform(Uniform)
        case noncompact(Noncompact)
        case inconclusive(InconclusiveReason)
    }

    package var evidence: Evidence {
        switch status {
        case .conditionallyExcluded: .conditional(Conditional(self))
        case .uniformlyEnclosed: .uniform(Uniform(self))
        case .provenNoncompact: .noncompact(Noncompact(self))
        case .inconclusive(let reason): .inconclusive(reason)
        }
    }

    internal struct Payload: Sendable {
        let structure: NativePrescribedVoltageInitialStructure
        let lower: [CompensatedValue]
        let upper: [CompensatedValue]
        let method: Method
        let finiteCover: NativePrescribedVoltageInitialCover?
        let status: Status
        let radiusUpperBound: Double?
        let lease: SPICESourceStorageReservation
    }

    private let payload: Payload
    private init(_ payload: Payload) { self.payload = payload }

    package var status: Status { payload.status }
    package var dimension: Int { payload.lower.count }
    package var sourceCount: Int { payload.structure.values.selectedSourceCount }
    package var method: Method { payload.method }
    package var structure: NativePrescribedVoltageInitialStructure { payload.structure }
    /// Exact finite evidence when requested and successfully joined.
    package var finiteCover: NativePrescribedVoltageInitialCover? { payload.finiteCover }
    /// Outward algebraic radius, available only after proving every row margin.
    package var radiusUpperBound: Double? { payload.radiusUpperBound }

    package func reducedLower(at index: Int) throws -> CompensatedValue {
        guard payload.lower.indices.contains(index) else { throw NativePrescribedVoltageExteriorExclusionFailure.invalidInput }
        return payload.lower[index]
    }

    package func reducedUpper(at index: Int) throws -> CompensatedValue {
        guard payload.upper.indices.contains(index) else { throw NativePrescribedVoltageExteriorExclusionFailure.invalidInput }
        return payload.upper[index]
    }

    internal static func check(record: NativeCircuitPreparationRecord, devices: [any BoundDevice],
        structure: NativePrescribedVoltageInitialStructure, lower: [CompensatedValue], upper: [CompensatedValue],
        method: Method, finiteCover: NativePrescribedVoltageInitialCover?,
        limits: NativePrescribedVoltageExteriorExclusionLimits, cancellation: CancellationToken
    ) throws(NativePrescribedVoltageExteriorExclusionFailure) -> NativePrescribedVoltageExteriorExclusion {
        Self(try NativePrescribedVoltageExteriorExclusionAssembly.check(record: record, devices: devices,
            structure: structure, lower: lower, upper: upper, method: method, finiteCover: finiteCover,
            limits: limits, cancellation: cancellation))
    }
}
