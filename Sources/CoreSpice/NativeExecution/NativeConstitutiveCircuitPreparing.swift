import CoreSpiceAnalysis
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceIR
import CoreSpiceParsedIR

/// Explicit package preparation path; ordinary public preparation remains unchanged.
package protocol NativeConstitutiveCircuitPreparing: NativeCircuitPreparing {
    func prepare(ir: CircuitIR, registry: DeviceRegistry, operatingConditions: OperatingConditions,
        limits: SPICENativeExecutionLimits, numericalLimits: TransientExecutionLimits,
        resources: any SPICESourceResourceAccounting, osdi: SPICEOSDIRuntimeInputs,
        constitutive: NativeConstitutivePreparationInputs, cancellation: CancellationToken)
        async throws(SPICENativePreparationError) -> PreparedNativeCircuit
}
