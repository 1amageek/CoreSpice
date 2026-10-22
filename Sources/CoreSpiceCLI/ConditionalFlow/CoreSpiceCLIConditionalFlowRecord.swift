import CircuiteFoundation
import CoreSpice

/// Inspection and reproducibility data; decoding cannot restore a checked flow owner.
struct CoreSpiceCLIConditionalFlowRecord: Codable, Sendable, Equatable {
    let schemaVersion: Int
    let status: String
    let sourceInputIdentity: ContentDigest
    let sourceConfigurationIdentity: ContentDigest
    let nativeConfigurationIdentity: ContentDigest
    let algorithmIdentity: String
    let solverIdentity: String
    let request: CoreSpiceCLIConditionalFlowRequest
    let sources: [ArtifactReference]
    let osdiCatalog: ArtifactReference?
    let inspection: NativePrescribedVoltageFlowInspection
}
