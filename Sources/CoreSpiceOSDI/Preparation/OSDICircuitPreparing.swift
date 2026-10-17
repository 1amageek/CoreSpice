import CoreSpiceIR
import CoreSpiceDevices
import OSDIContracts

public protocol OSDICircuitPreparing: Sendable {
    func prepare(ir: CircuitIR, operatingConditions: OperatingConditions,
        provider: any OSDILibraryProviding, loadLimits: OSDILoadLimits,
        evaluationLimits: OSDIEvaluationLimits, maximumInstanceCount: Int,
        maximumAdapterBytes: UInt64) async throws(OSDIAdapterFailure) -> OSDIPreparedCircuit
}
