import CoreSpice
import CoreSpiceEvent
import CoreSpiceIO
import CoreSpiceMOSContracts
import Testing
@testable import CoreSpiceCLICore

@Suite(.timeLimit(.minutes(1)))
struct ResolutionTextBudgetTests {
    private func resources(_ work: UInt64) throws -> SPICESimulationResources {
        try SPICESimulationResources(maximumLiveBytes: 1024, maximumTemporaryBytes: 1024,
            maximumWorkUnits: work, maximumHashedBytes: 1024)
    }

    @Test(arguments: 0...12)
    func exactWorkPrefixAndOriginalFailure(remaining: Int) throws {
        let owner = try resources(UInt64(remaining + 1))
        let host = CoreSpiceCLIResolutionControl(resources: owner, cancellation: nil)
        try owner.charge(.tokens, units: 1)
        var budget = MOSStorageBudget(maximumBytes: 6, maximumSteps: 6, control: host)
        let admitted = try budget.admitText(byteCount: 6, charge: host.chargeTextIfAvailable)
        #expect(admitted == (remaining == 12))
        if !admitted {
            #expect(budget.steps == 0 && budget.bytes == 0)
            let kind: MOSResolutionWork = remaining.isMultiple(of: 2) ? .evaluationSteps : .retainedBytes
            let expected = MOSResolutionFailure.limitExceeded(kind)
            #expect(host.preservingResourceCause(expected) as? MOSResolutionFailure == expected)
            do {
                try budget.addText("abcdef")
                Issue.record("Partial work was accepted")
            } catch {
                #expect(error == expected)
                let failure = host.preservingResourceCause(error)
                guard case .resolution(let translated, let cause) = failure as? SPICESimulationPreparationError else {
                    Issue.record("Lost the first invocation refusal")
                    return
                }
                #expect(translated == expected)
                #expect(cause as? SPICESimulationResources.ResourceError == .workLimit)
                #expect(CoreSpiceCLIFailure(error: failure).code == "invocation.work-limit")
            }
        }
        #expect(budget.steps == UInt64((remaining + 1) / 2))
        #expect(budget.bytes == UInt64(remaining / 2))
        #expect(budget.peakBytes == budget.bytes)
        #expect(throws: SPICESimulationResources.ResourceError.workLimit) {
            try owner.charge(.tokens, units: 1)
        }
    }

    @Test func cancelledTextLeavesAllWorkAvailable() throws {
        let owner = try resources(12)
        let token = CancellationToken()
        let host = CoreSpiceCLIResolutionControl(resources: owner, cancellation: token)
        var budget = MOSStorageBudget(maximumBytes: 6, maximumSteps: 6, control: host)
        token.cancel()
        #expect(throws: MOSResolutionFailure.cancelled) {
            try budget.admitText(byteCount: 6, charge: host.chargeTextIfAvailable)
        }
        #expect(budget.steps == 0 && budget.bytes == 0)
        try owner.charge(.tokens, units: 12)
    }
}
