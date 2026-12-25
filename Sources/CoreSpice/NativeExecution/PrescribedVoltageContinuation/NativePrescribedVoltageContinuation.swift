import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceParsedIR

/// A checked multi-slab continuation chain of conditional prescribed-voltage flows.
public final class NativePrescribedVoltageContinuation: Sendable {
    internal struct Payload: Sendable {
        let slabs: [NativePrescribedVoltageFlow]
        let totalDuration: CompensatedEnclosure
        let lease: SPICESourceStorageReservation
    }

    private let payload: Payload

    private init(_ payload: Payload) {
        self.payload = payload
    }

    public var slabCount: Int { payload.slabs.count }
    public var dimension: Int { payload.slabs[0].dimension }
    public var chargeCoordinateCount: Int { payload.slabs[0].chargeCoordinateCount }
    public var selectedSourceCount: Int { payload.slabs[0].selectedSourceCount }
    public var hasAdmittedSourceFamilies: Bool { payload.slabs.allSatisfy(\.hasAdmittedSourceFamilies) }
    public var startTime: CompensatedValue { payload.slabs[0].payload.request.startTime }
    public var totalDuration: CompensatedEnclosure { payload.totalDuration }

    public func slab(at index: Int) throws(NativePrescribedVoltageContinuationFailure) -> NativePrescribedVoltageFlow {
        guard payload.slabs.indices.contains(index) else { throw .invalidInput }
        return payload.slabs[index]
    }

    /// Tests one cut of a linear transition family. A clock already fixes all phases.
    public func admitsPhaseJoin(afterSlab index: Int, sourceIndex: Int,
        from left: NativePrescribedVoltagePhase, to right: NativePrescribedVoltagePhase
    ) throws(NativePrescribedVoltageContinuationFailure) -> Bool {
        guard index >= 0, index < slabCount - 1, (0..<selectedSourceCount).contains(sourceIndex),
              let family = payload.slabs[index].payload.sources[sourceIndex].familyAdmission?.family,
              case .allPhaseLinearTransitions = family else { throw .invalidInput }
        do {
            return try NativePrescribedVoltagePhase.joins(left, right,
                at: payload.slabs[index + 1].payload.request.startTime, family: family)
        } catch { throw .resourceFailure(error) }
    }

    public func finalEndpointCharge(at index: Int) throws(NativePrescribedVoltageContinuationFailure) -> CompensatedEnclosure {
        guard let last = payload.slabs.last else { throw .invalidInput }
        do {
            return try last.endpointCharge(at: index)
        } catch {
            throw .invalidInput
        }
    }

    internal static func certify(
        record: NativeCircuitPreparationRecord,
        slabs: [NativePrescribedVoltageFlow],
        requireAdmittedSourceFamilies: Bool,
        limits: NativePrescribedVoltageContinuationLimits,
        cancellation: CancellationToken
    ) throws(NativePrescribedVoltageContinuationFailure) -> NativePrescribedVoltageContinuation {
        Self(try NativePrescribedVoltageContinuationAssembly.certify(
            record: record,
            slabs: slabs,
            requireAdmittedSourceFamilies: requireAdmittedSourceFamilies,
            limits: limits,
            cancellation: cancellation
        ))
    }
}

extension PreparedNativeCircuit {
    /// Certify a gap-free, same-branch multi-slab continuation chain from checked flow slabs.
    public borrowing func certifyPrescribedVoltageContinuation(
        slabs: [NativePrescribedVoltageFlow],
        requireAdmittedSourceFamilies: Bool = false,
        limits: NativePrescribedVoltageContinuationLimits,
        cancellation: CancellationToken
    ) throws(NativePrescribedVoltageContinuationFailure) -> NativePrescribedVoltageContinuation {
        try NativePrescribedVoltageContinuation.certify(
            record: record,
            slabs: slabs,
            requireAdmittedSourceFamilies: requireAdmittedSourceFamilies,
            limits: limits,
            cancellation: cancellation
        )
    }
}
