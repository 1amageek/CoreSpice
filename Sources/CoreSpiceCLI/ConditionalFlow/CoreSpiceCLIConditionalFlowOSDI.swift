import CircuiteFoundation
import CircuiteFoundationCrypto
import CoreSpice
import CoreSpiceOSDI
import Foundation
import OSDIContracts
import OSDIRuntime

/// Converts only the exact catalog's concrete local worker capability to the public sealed bridge.
struct CoreSpiceCLIConditionalFlowOSDI {
    let constitutive: NativeConstitutivePreparationInputs
    let capture: OSDIConstitutiveCaptureInputs
    let range: OSDISmoothRangeCaptureInputs
    init(catalog: CoreSpiceCLIOSDICatalog.Loaded, policy: CoreSpiceCLIConditionalFlowRequest.OSDIPolicy) throws {
        guard let precision = catalog.precisionInput else {
            throw CoreSpiceCLIOSDIError.invalidCatalog("Conditional flow requires an explicit precision worker")
        }
        let options = try precision.options.checked()
        let root = try ArtifactRootID(rawValue: UUID().uuidString)
        let worker = try ArtifactAccessIntent(expectedReference: precision.worker.reference,
            availability: .local(artifactID: precision.worker.reference.id, rootID: root,
                relativePath: .init(segments: precision.worker.relativePath)), operation: .read,
            budget: precision.worker.accessBudget.checked())
        let source = try SPICEOSDILocalArtifactSource(rootID: root,
            directoryURL: URL(fileURLWithPath: precision.workerRootPath, isDirectory: true), digester: SHA256ContentDigester())
        let preparer = OSDINativePrecisionSessionPreparer(stagingParentDirectory:
            URL(fileURLWithPath: catalog.stagingParentDirectory, isDirectory: true))
        let numeric = try ContentDigest(algorithm: .sha256, hexadecimalValue: precision.numericProfileSHA256)
        constitutive = NativeConstitutivePreparationInputs(preparer: preparer,
            semanticProfile: try .init(algorithm: .sha256, hexadecimalValue: precision.semanticProfileSHA256), options: options)
        capture = OSDIConstitutiveCaptureInputs(preparer: preparer, worker: worker, source: source,
            numericProfile: numeric, options: options, coverLimits: try policy.cover(), limits: try policy.identity())
        range = OSDISmoothRangeCaptureInputs(preparer: preparer, worker: worker, source: source,
            numericProfile: numeric, options: options)
    }
}
