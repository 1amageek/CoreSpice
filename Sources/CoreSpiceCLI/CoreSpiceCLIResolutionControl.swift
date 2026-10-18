import CoreSpiceEvent
import CoreSpiceIO
import CoreSpiceMOSContracts
import Synchronization

/// The source evaluation participates in the same counted invocation resources as preparation.
final class CoreSpiceCLIResolutionControl: MOSResolutionControlling {
    let resources: SPICESimulationResources
    let cancellation: CancellationToken?
    private let firstResourceFailure = Mutex<(any Error)?>(nil)
    init(resources: SPICESimulationResources, cancellation: CancellationToken?) {
        self.resources = resources; self.cancellation = cancellation
    }
    func checkCancellation() throws(MOSResolutionFailure) {
        guard !Task.isCancelled, cancellation?.isCancelled != true else { throw .cancelled }
        do { try resources.checkCancellation() }
        catch { record(error); throw .cancelled }
    }
    func charge(_ kind: MOSResolutionWork, units: UInt64) throws(MOSResolutionFailure) {
        try checkCancellation()
        do { try resources.charge(.retainedElements, units: units) }
        catch { record(error); throw .limitExceeded(kind) }
    }
    private func record(_ error: any Error) {
        firstResourceFailure.withLock { if $0 == nil { $0 = error } }
    }
    func preservingResourceCause(_ error: any Error) -> any Error {
        guard let cause = firstResourceFailure.withLock({ $0 }),
              let resolution = error as? MOSResolutionFailure else { return error }
        return SPICESimulationPreparationError.resolution(resolution, resourceCause: cause)
    }
}
