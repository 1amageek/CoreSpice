/// Actual checked source association and the retained conditional interval assumptions.
public struct NativePrescribedVoltageFlowSourceScope: Sendable {
    public let deviceIndex: Int
    public let fact: NativeVoltageSourceFact
    public let assumptions: NativePrescribedVoltageFlowSource
    public let internalNormalizedSlope: ClosedRange<Double>
    public let familyAdmission: NativePrescribedVoltageInputFamilyAdmission?
    internal init(deviceIndex: Int, fact: NativeVoltageSourceFact,
        assumptions: NativePrescribedVoltageFlowSource, internalNormalizedSlope: ClosedRange<Double>,
        familyAdmission: NativePrescribedVoltageInputFamilyAdmission? = nil) {
        self.deviceIndex = deviceIndex; self.fact = fact
        self.assumptions = assumptions; self.internalNormalizedSlope = internalNormalizedSlope
        self.familyAdmission = familyAdmission
    }
}
