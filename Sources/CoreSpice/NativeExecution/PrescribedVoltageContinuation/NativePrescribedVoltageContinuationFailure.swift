/// Failure modes for multi-slab prescribed-voltage continuation joins.
public enum NativePrescribedVoltageContinuationFailure: Error, Sendable {
    /// Specific reason why an adjacent slab pair failed continuation certification.
    public enum SlabJoinFailure: Error, Sendable, Equatable {
        case timeGapOrMismatch(slabIndex: Int)
        case coordinateOutsideNextInitial(slabIndex: Int, coordinate: Int)
        case chargeOutsideNextInitial(slabIndex: Int, chargeIndex: Int)
        case sourceOutsideNextInitial(slabIndex: Int, sourceIndex: Int)
        case sourceHistoryMismatch(slabIndex: Int, sourceIndex: Int)
        case branchMismatch(slabIndex: Int)
        case missingAdmittedSourceFamilies(slabIndex: Int)
    }

    case missingControlledPreparation
    case wrongOwner
    case invalidInput
    case invalidBinding
    case capacityExceeded
    case cancelled
    case uncertified(SlabJoinFailure)
    case resourceFailure(any Error)
}

/// Capacity limits for multi-slab prescribed-voltage continuation joins.
public struct NativePrescribedVoltageContinuationLimits: Sendable, Equatable {
    public let maximumSlabs: Int
    public let maximumRetainedBytes: Int
    public let maximumWorkspaceBytes: Int

    public init(maximumSlabs: Int, maximumRetainedBytes: Int, maximumWorkspaceBytes: Int) {
        self.maximumSlabs = maximumSlabs
        self.maximumRetainedBytes = maximumRetainedBytes
        self.maximumWorkspaceBytes = maximumWorkspaceBytes
    }
}
