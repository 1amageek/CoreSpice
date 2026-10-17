import CoreSpiceIR
import CoreSpiceDevices

struct BoundOSDIDevice: BoundDevice, OSDIPhysicalResidualContributing {
    let instance: Instance
    let owner: OSDIExecutionOwner
    let mapping: OSDIBoundMapping
    func stampDC(into stamper: inout MatrixStamper, state: SolutionState) throws {
        try owner.stamp(mapping: mapping, stamper: &stamper, solution: state)
    }
    func accumulatePhysicalResidual(state: SolutionState, add: (Int, Double) -> Void) throws {
        try owner.accumulatePhysicalResidual(mapping: mapping, solution: state, add: add)
    }
    // FIXME(INCOMPLETE_IMPLEMENTATION): OSDI AC contribution is not implemented.
    // Current production callers use the DC-only native profile; real Q/C assembly
    // and independent AC behavior must be verified before AC can report success.
    func stampAC(into stamper: inout ComplexMatrixStamper, state: SolutionState, omega: Double) throws {
        throw OSDIAdapterFailure.unsupportedAnalysis
    }
    // FIXME(INCOMPLETE_IMPLEMENTATION): OSDI transient contribution is not implemented.
    // Current production callers use the DC-only native profile; real Q/C/history
    // assembly and accepted/rejected-step behavior must be verified before transient success.
    func stampTransient(into stamper: inout MatrixStamper, state: SolutionState, integration: IntegrationState) throws {
        throw OSDIAdapterFailure.unsupportedAnalysis
    }
    func checkConvergence(state: SolutionState, previousState: SolutionState) -> ConvergenceResult { .converged }
}
