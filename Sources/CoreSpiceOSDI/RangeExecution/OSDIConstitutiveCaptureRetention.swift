import CircuiteFoundation
import OSDIContracts
import OSDIRuntime

/// Source/mapping backing retention only; the actual query box remains caller-owned.
package struct OSDIConstitutiveCaptureRetention: Sendable {
    package let source: OSDIPrecisionConstitutiveBinding
    package let workerReference: ArtifactReference
    package let numericProfile: ContentDigest
    package let options: OSDIPrecisionOptions
    package let coverLimits: OSDIPrecisionDecisionCoverLimits
    package let identityLimits: OSDIPrecisionConstitutiveLimits
    private let snapshot: OSDIConstitutiveSnapshot
    private let inventory: OSDIConstitutiveInventory
    init(source: OSDIPrecisionConstitutiveBinding, workerReference: ArtifactReference, numericProfile: ContentDigest,
        options: OSDIPrecisionOptions, coverLimits: OSDIPrecisionDecisionCoverLimits,
        identityLimits: OSDIPrecisionConstitutiveLimits, snapshot: OSDIConstitutiveSnapshot, inventory: OSDIConstitutiveInventory) {
        self.source = source; self.workerReference = workerReference; self.numericProfile = numericProfile
        self.options = options; self.coverLimits = coverLimits; self.identityLimits = identityLimits
        self.snapshot = snapshot; self.inventory = inventory
    }
    package func withInventory<Result>(_ body: (OSDIConstitutiveInventoryView) throws -> Result) rethrows -> Result {
        try inventory.withView(retention: self, body)
    }
}

extension OSDIConstitutiveCaptureRetention {
    /// Upper bound before reading either retained byte region. Registers use at least eight bytes each.
    package func exteriorWorkspaceBytes() throws -> Int {
        let program = snapshot.program
        let (bytes, overflow) = program.programByteCount.addingReportingOverflow(program.setupByteCount)
        let (slots, tooMany) = (program.programByteCount / 8).multipliedReportingOverflow(by: 3 * MemoryLayout<OSDIExteriorProgram.Value?>.stride)
        let (total, tooLarge) = slots.addingReportingOverflow(bytes)
        guard !overflow, !tooMany, !tooLarge, total <= Int.max - 5 * MemoryLayout<[UInt8]>.stride else {
            throw OSDIExteriorFailure.capacityExceeded
        }
        return total + 5 * MemoryLayout<[UInt8]>.stride
    }

    /// Governs the demanded input and physical charge checks during mathematical replay.
    package enum ExteriorScope: Sendable {
        case conditional, autonomousAlgebraic, autonomousStorage
    }

    /// Rechecks outer laws on the actual retained program, with one caller-admitted scratch lease.
    package func checkExterior(global: borrowing [OSDIExteriorRange], initializing: Bool,
        scope: ExteriorScope = .conditional, tick: (Int) throws -> Void,
        emit: (Int, Int, OSDIExteriorRange) throws -> Void) throws {
        let program = snapshot.program
        let capacity = try exteriorWorkspaceBytes()
        guard source.source == OSDIPrecisionChartBinding(program: program), options == snapshot.options else {
            throw OSDIExteriorFailure.invalidBinding
        }
        try tick(program.programByteCount)
        let p = OSDIExteriorProgram.Records(bytes: program.programBytes, directory: 72)
        try tick(program.setupByteCount)
        let u = OSDIExteriorProgram.Records(bytes: program.setupBytes, directory: 32)
        if scope != .conditional {
            guard try p.word(36) == 0 else { throw OSDIExteriorFailure.unprovedDomain }
            for i in 0..<(try p.count(2)) {
                try tick(1)
                switch try p.read(2, i, 2) {
                case 1, 2, 3, 6, 7, 8, 10, 11, 12, 13, 14, 15: continue
                default: throw OSDIExteriorFailure.unprovedDomain
                }
            }
        }
        try withInventory { view in
            guard view.matrixDimension == global.count, view.rawGlobal.count == program.topology.nodes.count,
                  view.coordinateQuotient == source.coordinateQuotient else { throw OSDIExteriorFailure.invalidBinding }
            func mapped(_ raw: Int) throws -> Int? {
                guard raw >= 0, raw < view.rawGlobal.count else { throw OSDIExteriorFailure.invalidBinding }
                let row = view.rawGlobal[raw]
                if let row, !global.indices.contains(row) { throw OSDIExteriorFailure.invalidBinding }
                return row
            }
            try OSDIExteriorProgram.check(program: p, setup: u, initializing: initializing, maxSteps: coverLimits.maximumSteps,
                workspace: capacity - p.bytes.count - u.bytes.count - 5 * MemoryLayout<[UInt8]>.stride,
                raw: { raw in
                    guard let row = try mapped(raw) else { return .zero }
                    return global[row]
                }, tick: tick, emit: { kind, index, value in
                    if scope == .autonomousAlgebraic, kind == 2, value != .zero { throw OSDIExteriorFailure.unprovedDomain }
                    if let row = try mapped(index) { try emit(kind, row, value) }
                })
        }
    }
}
