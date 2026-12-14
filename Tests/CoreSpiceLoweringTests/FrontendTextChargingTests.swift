@testable import CoreSpiceLowering
import CoreSpiceMOSContracts
import Testing

@Suite(.timeLimit(.minutes(1)))
struct FrontendTextChargingTests {
    private struct AggregateOnly: NetlistTextCharging {
        func checkCancellation() throws(MOSResolutionFailure) {}
        func charge(_ kind: MOSResolutionWork, units: UInt64) throws(MOSResolutionFailure) {
            throw .limitExceeded(kind)
        }
        func chargeTextIfAvailable(units: UInt64) throws(MOSResolutionFailure) -> Bool {
            units == 12
        }
    }

    @Test func eachContiguousReferenceUsesOneCompleteCharge() throws {
        let limits = try FrontendTestLowering.limits()
        let storage = FrontendStorage(limits: limits, control: AggregateOnly())
        try storage.text(nil)
        try storage.text("")
        try storage.text("\u{7DDA}\u{8DEF}")
        try storage.text("\u{7DDA}\u{8DEF}")
        #expect(storage.budget.bytes == 12)
        #expect(storage.budget.peakBytes == 12)
        #expect(storage.budget.steps == 12)
    }

    private struct ScalarOnly: MOSResolutionControlling {
        func checkCancellation() throws(MOSResolutionFailure) {}
        func charge(_ kind: MOSResolutionWork, units: UInt64) throws(MOSResolutionFailure) {
            guard units == 1, kind == .evaluationSteps || kind == .retainedBytes else {
                throw .invalidLimits
            }
        }
    }

    @Test func ordinaryControlStillReceivesIndividualUnits() throws {
        let limits = try FrontendTestLowering.limits()
        let storage = FrontendStorage(limits: limits, control: ScalarOnly())
        try storage.text("abcdef")
        #expect(storage.budget.steps == 6 && storage.budget.bytes == 6)
    }

    private struct LocalLimitControl: NetlistTextCharging {
        func checkCancellation() throws(MOSResolutionFailure) {}
        func charge(_ kind: MOSResolutionWork, units: UInt64) throws(MOSResolutionFailure) {}
        func chargeTextIfAvailable(units: UInt64) throws(MOSResolutionFailure) -> Bool {
            throw .invalidLimits
        }
    }

    @Test(arguments: [MOSResolutionWork.evaluationSteps, .retainedBytes])
    func localLimitPrecedesCombinedCharge(kind: MOSResolutionWork) throws {
        let limits = try FrontendTestLowering.limits()
        let storage = FrontendStorage(limits: limits, control: LocalLimitControl())
        storage.budget = MOSStorageBudget(maximumBytes: kind == .retainedBytes ? 3 : 6,
            maximumSteps: kind == .evaluationSteps ? 3 : 6, control: LocalLimitControl())
        #expect(throws: MOSResolutionFailure.limitExceeded(kind)) {
            try storage.text("abcdef")
        }
        #expect(storage.budget.bytes == 3 && storage.budget.peakBytes == 3)
        #expect(storage.budget.steps == (kind == .retainedBytes ? 4 : 3))
    }
}
