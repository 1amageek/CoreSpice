import CoreSpice

/// The saved record is only a comparison target for a fresh numerical execution.
enum CoreSpiceCLIConditionalFlowFailure: Error, Equatable {
    case replayIdentityMismatch
    case replayInspectionMismatch
}

extension CoreSpiceCLIFailure {
    static func conditionalFlow(_ failure: NativePrescribedVoltageFlowFailure) -> Self {
        let code: String, stage: String
        switch failure {
        case .invalidInput: code = "flow.invalid-input"; stage = "admission"
        case .missingControlledPreparation: code = "flow.missing-controlled-preparation"; stage = "preparation"
        case .invalidBinding: code = "flow.invalid-binding"; stage = "preparation"
        case .unsupportedProfile: code = "flow.unsupported-profile"; stage = "admission"
        case .capacityExceeded: code = "flow.capacity"; stage = "admission"
        case .cancelled: code = "flow.cancelled"; stage = "execution"
        case .uncertified(let phase, _): code = "flow.uncertified"; stage = String(describing: phase)
        case .capture(let phase, _): code = "flow.constitutive"; stage = String(describing: phase)
        case .smooth(let phase, _): code = "flow.smooth-range"; stage = String(describing: phase)
        case .phase(let phase, _): code = "flow.phase"; stage = String(describing: phase)
        }
        return .init(code: code, message: String(describing: failure), stage: stage)
    }
}
