import CircuiteFoundation
import CoreSpiceIO
import CoreSpiceCompile
import CoreSpiceDevices
import CoreSpiceOSDI
import CoreSpiceEvent

/// Exclusive executable state; inspection records never expose device history.
public struct PreparedNativeSPICESimulation: ~Copyable, Sendable {
    public let record: SPICENativeSimulationRecord
    public var input: PreparedSPICESimulation { record.input }
    public var plan: ExecutionPlan { record.plan }
    public var limits: SPICENativeExecutionLimits { record.limits }
    public var configurationIdentity: ContentDigest { record.configurationIdentity }
    public var algorithmIdentity: String { record.algorithmIdentity }
    public var solverIdentity: String { record.solverIdentity }
    private let circuit: PreparedNativeCircuit

    internal init(record: SPICENativeSimulationRecord, circuit: consuming PreparedNativeCircuit) {
        self.record = record; self.circuit = circuit
    }

    public func close() throws(OSDIAdapterFailure) { try circuit.close() }
    /// Preserves both the primary failure and retryable cleanup authority when close fails.
    public borrowing func close(after primary: any Error) throws -> Never {
        do { try circuit.close() }
        catch {
            if let lifetime = record.circuitPreparation.osdiLifetime {
                throw SPICENativePreparationError.osdiCleanup(.init(primary: primary, secondary: error,
                    lifetime: lifetime, reservations: record.circuitPreparation.reservations))
            }
            throw error
        }
        throw primary
    }
    /// Uses the same actual bound-source inspection with this preparation's exact SPICE identities.
    public borrowing func withIndependentVoltageSources<Result>(cancellation: CancellationToken,
        _ body: (borrowing NativeVoltageSourceInspectionView) throws -> Result)
        throws(NativeVoltageSourceInspectionFailure) -> Result {
        try circuit.inspectIndependentVoltageSources(origin: .spice(sourceInputIdentity: input.sourceInputIdentity,
            sourceConfigurationIdentity: input.configuration.identity, nativeConfigurationIdentity: configurationIdentity),
            cancellation: cancellation, body)
    }
    /// Certifies one finite conditional slab on this actual controlled SPICE preparation.
    public borrowing func certifyPrescribedVoltageFlow(request: NativePrescribedVoltageFlowRequest,
        capture: OSDIConstitutiveCaptureInputs?, range: OSDISmoothRangeCaptureInputs?,
        limits: NativePrescribedVoltageFlowLimits, cancellation: CancellationToken)
        async throws(NativePrescribedVoltageFlowFailure) -> NativePrescribedVoltageFlow {
        try await circuit.certifyPrescribedVoltageFlow(request: request, capture: capture,
            range: range, limits: limits, cancellation: cancellation)
    }
    package borrowing func prepareConstitutiveCapture(at index: Int, inputs: OSDIConstitutiveCaptureInputs,
        cancellation: CancellationToken) async throws -> OSDIConstitutiveCapture {
        try await circuit.prepareConstitutiveCapture(at: index, inputs: inputs, cancellation: cancellation)
    }
    internal consuming func takeCircuit() -> PreparedNativeCircuit { circuit }
}
