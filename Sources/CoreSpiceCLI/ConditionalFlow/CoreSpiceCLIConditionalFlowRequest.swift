import CoreSpice
import Foundation
import OSDIContracts

/// Explicit finite proposals and policy; no imported proof or result is accepted here.
struct CoreSpiceCLIConditionalFlowRequest: Codable, Sendable, Equatable {
    struct OSDIPolicy: Codable, Sendable, Equatable {
        let maximumSteps: UInt64
        let maximumGuardRecords: UInt64
        let maximumCopiedBytes: UInt64
        let maximumCells: UInt64
        let maximumNodes: UInt32
        let maximumLeaves: UInt32
        let maximumPending: UInt32
        let maximumDepth: UInt32
        let maximumIntegerBits: UInt32
        let maximumIdentityNodes: UInt32
        let maximumAtoms: UInt32
        let maximumCoefficientBits: UInt64
        let maximumWorkspaceBytes: UInt64
        func cover() throws -> OSDIPrecisionDecisionCoverLimits {
            try .init(maximumSteps: maximumSteps, maximumGuardRecords: maximumGuardRecords,
                maximumCopiedBytes: maximumCopiedBytes, maximumCells: maximumCells, maximumNodes: maximumNodes,
                maximumLeaves: maximumLeaves, maximumPending: maximumPending, maximumDepth: maximumDepth,
                maximumIntegerBits: maximumIntegerBits)
        }
        func identity() throws -> OSDIPrecisionConstitutiveLimits {
            try .init(maximumNodes: maximumIdentityNodes, maximumAtoms: maximumAtoms,
                maximumCoefficientBits: maximumCoefficientBits, maximumWorkspaceBytes: maximumWorkspaceBytes)
        }
    }
    let schemaVersion: Int
    let request: NativePrescribedVoltageFlowStoredRequest
    let limits: NativePrescribedVoltageFlowLimits
    let maximumInspectionBytes: Int
    let maximumRecordBytes: UInt64
    let osdi: OSDIPolicy?
    func validate() throws {
        guard schemaVersion == 1, maximumInspectionBytes > 0, maximumInspectionBytes <= 64 * 1024 * 1024,
              maximumRecordBytes > 0, maximumRecordBytes <= 64 * 1024 * 1024 else {
            throw NativePrescribedVoltageFlowFailure.invalidInput
        }
    }
}
