import CircuiteFoundation
import OSDIContracts
import OSDIRuntime

/// Explicit source snapshot policy; Native supplies the actual request control.
package struct NativeConstitutivePreparationInputs: Sendable {
    package let preparer: any OSDIPrecisionSessionPreparing
    package let semanticProfile: ContentDigest
    package let options: OSDIPrecisionOptions
    package let simulationParameters: [OSDISimulationParameter]
    package init(preparer: any OSDIPrecisionSessionPreparing, semanticProfile: ContentDigest,
        options: OSDIPrecisionOptions, simulationParameters: [OSDISimulationParameter] = []) {
        self.preparer = preparer; self.semanticProfile = semanticProfile
        self.options = options; self.simulationParameters = simulationParameters
    }
}
