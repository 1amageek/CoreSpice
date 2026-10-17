import CoreSpiceIR
import CoreSpiceDevices
import CoreSpiceOSDIContracts

public struct OSDIPreparedDevice: ~Copyable, Sendable {
    public let instance: Instance
    public let receipt: OSDIPreparationReceipt
    package let owner: OSDIExecutionOwner
    package let projection: OSDITopologyProjection
    package let noiseSources: [ResidualNoiseSource]
    package let hasReactiveResidual: Bool
    public let transientPrecisionReceipt: OSDITransientPrecisionReceipt?

    public consuming func bind(context: inout BindingContext) throws(OSDIAdapterFailure) -> any BoundDevice {
        guard !Task.isCancelled else { throw .cancelled }
        guard context.operatingConditions.temperatureKelvin == receipt.effectiveTemperatureKelvin else { throw .conditionsMismatch }
        let mapping = try OSDIBoundMapping(projection: projection, context: context)
        var tentative = context
        do {
            try tentative.claimOwnedNodes(for: instance)
            for offset in instance.ownedBranches.indices { _ = try tentative.claimBranch(for: instance, ownedIndex: offset) }
        } catch { throw .invalidMatrixMapping }
        context = tentative
        return BoundOSDIDevice(instance: instance, owner: owner, mapping: mapping,
            residualNoiseSources: noiseSources, hasReactiveResidual: hasReactiveResidual, transientPrecisionReceipt: transientPrecisionReceipt)
    }
}
