import CircuiteFoundation
import CoreSpiceIO
import CoreSpiceCompile
import CoreSpiceMOSContracts
import CoreSpiceDiodeContracts
import CoreSpiceParsedIR

/// Copyable evidence and rerun inputs, without executable device owners.
public struct SPICENativeSimulationRecord: Sendable {
    public let input: PreparedSPICESimulation
    public let circuitPreparation: NativeCircuitPreparationRecord
    public var plan: ExecutionPlan { circuitPreparation.plan }
    public var limits: SPICENativeExecutionLimits { circuitPreparation.limits }
    public let configurationIdentity: ContentDigest
    public let algorithmIdentity: String
    public let solverIdentity: String
    public var osdiRuntimeInputs: SPICEOSDIRuntimeInputs? { circuitPreparation.osdiRuntimeInputs }
    public var osdiPreparationRecords: [NativeOSDIPreparationRecord] { circuitPreparation.osdiPreparationRecords }
    public var diodePreparationReceipts: [DiodePreparationReceipt] { circuitPreparation.diodePreparationReceipts }
    public var mosPreparationReceipts: [MOSPreparationReceipt] { circuitPreparation.mosPreparationReceipts }
    package var compileCapacity: UInt64 { circuitPreparation.compileCapacity }

    internal init(input: PreparedSPICESimulation, circuitPreparation: NativeCircuitPreparationRecord,
                  configurationIdentity: ContentDigest) {
        self.input = input; self.circuitPreparation = circuitPreparation
        self.configurationIdentity = configurationIdentity
        algorithmIdentity = circuitPreparation.osdiPreparationRecords.isEmpty ? "CoreSpice.NativeCPU.op-dc-tran.v1" : "CoreSpice.NativeCPU.OSDI.op.v1"
        solverIdentity = "CoreSpice.SparseLU.Accelerate.v1"
    }
}
