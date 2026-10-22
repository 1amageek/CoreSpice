import CoreSpiceParsedIR
import CoreSpiceParser
@testable import CoreSpiceParserSPICE
import Testing

@Suite("Transient control serialization", .timeLimit(.minutes(1)))
struct TransientSerializationTests {
    @Test(arguments: ["100n 3u UIC", "100n 3u 0 20n UIC", "100n 3u"])
    func parsedControlAndInitialConditionsSurviveSerialization(tail: String) async throws {
        let source = "Transient control\nV1 out 0 DC 1\n.ic V(out)=1\n.tran \(tail)\n.end\n"
        let original = try await SPICEParser().parse(source: source).get()
        let serialized = SPICESerializer().serialize(original)
        let restored = try await SPICEParser().parse(source: serialized).get()
        let before = try transient(original)
        let after = try transient(restored)
        try expectSameBits(before.stepTime, after.stepTime)
        try expectSameBits(before.stopTime, after.stopTime)
        try expectSameBits(before.startTime, after.startTime)
        try expectSameBits(before.maxStep, after.maxStep)
        #expect(before.useInitialConditions == after.useInitialConditions)
        #expect(serialized.contains("UIC") == tail.contains("UIC"))
        #expect(original.initialConditions == restored.initialConditions)
        #expect(!restored.initialConditions.isEmpty)
    }

    @Test func maximumStepWithoutStartUsesOnlyTheRequiredPositionalPlaceholder() async throws {
        let maximum = 20 * 1e-9
        let original = ParsedNetlist(title: "Maximum step position", analyses: [
            .transient(.init(stopTime: .numeric(3e-6), stepTime: .numeric(100 * 1e-9),
                maxStep: .numeric(maximum)))
        ])
        let source = SPICESerializer().serialize(original)
        let restored = try await SPICEParser().parse(source: source).get()
        let after = try transient(restored)
        #expect(after.startTime == .numeric(0))
        try expectSameBits(.numeric(maximum), after.maxStep)
        #expect(!after.useInitialConditions)
        #expect(!source.contains("UIC"))
    }

    private func transient(_ netlist: ParsedNetlist) throws -> TransientAnalysisSpec {
        guard case .transient(let specification)? = netlist.analyses.first else {
            throw ParserDiagnostic.error("Expected transient control")
        }
        return specification
    }

    private func expectSameBits(_ before: ParsedParameterValue?, _ after: ParsedParameterValue?) throws {
        if before == nil {
            #expect(after == nil)
            return
        }
        guard case .numeric(let original) = before, case .numeric(let restored) = after else {
            throw ParserDiagnostic.error("Expected numeric transient control")
        }
        #expect(original.bitPattern == restored.bitPattern)
    }
}
