import CoreSpiceCompile
import CoreSpiceIR
import CoreSpiceDevices
import CoreSpiceAnalysis
import CoreSpiceMOSContracts
import CoreSpiceParsedIR
import CoreSpiceOSDI
import CoreSpiceDiodeContracts

/// Immutable evidence without prepared executable device owners; retains caller-supplied acquisition inputs for fresh setup.
public struct NativeCircuitPreparationRecord: Sendable {
    public let plan: ExecutionPlan
    public let operatingConditions: OperatingConditions
    public let limits: SPICENativeExecutionLimits
    public let numericalLimits: TransientExecutionLimits
    public let osdiPreparationRecords: [NativeOSDIPreparationRecord]
    public let osdiRuntimeInputs: SPICEOSDIRuntimeInputs?
    public let osdiVariableKinds: [MNAVariable: OSDIVariableKind]
    internal let osdiLifetime: OSDIExecutionLifetime?
    public let diodePreparationReceipts: [DiodePreparationReceipt]
    public let mosPreparationReceipts: [MOSPreparationReceipt]
    public let bsim45Models: [NativeBSIM45PreparationRecord]
    public let bsim4Models: [NativeBSIM4PreparationRecord]
    internal let resources: any SPICESourceResourceAccounting
    internal let compileCapacity: UInt64
    internal let reservations: [SPICESourceStorageReservation]
}
