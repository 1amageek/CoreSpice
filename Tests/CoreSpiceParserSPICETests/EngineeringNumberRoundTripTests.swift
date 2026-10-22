import CoreSpiceParsedIR
import CoreSpiceParser
@testable import CoreSpiceParserSPICE
import Testing

@Suite("Engineering numeric bit preservation", .timeLimit(.minutes(1)))
struct EngineeringNumberRoundTripTests {
    @Test(arguments: [
        0.0, -0.0, 100 * 1e-9, -(100 * 1e-9),
        1.0.nextUp, 1e-15.nextDown, 1e-15, 1e-12, 1e-9, 1e-6, 1e-3,
        1e3, 1e6, 1e9, 1e12, Double.leastNonzeroMagnitude,
        -Double.leastNonzeroMagnitude, Double.greatestFiniteMagnitude,
        -Double.greatestFiniteMagnitude,
    ])
    func typedDoubleSurvivesDefaultSourceAndActualParser(value: Double) async throws {
        let netlist = ParsedNetlist(title: "Typed numeric boundary", components: [
            ParsedComponent(name: "V1", type: .voltageSource, nodes: ["out", "0"],
                parameters: ["v": .numeric(value)])
        ])
        let source = SPICESerializer().serialize(netlist)
        let parsed = try await SPICEParser().parse(source: source).get()
        let restored = try number(parsed.components.first?.parameters["v"])
        #expect(restored.bitPattern == value.bitPattern)
    }

    @Test func transientStepAndSourceCoefficientsKeepExactParsedBits() async throws {
        let source = """
        Actual source numeric regression
        V1 out 0 DC 100n AC 100n -100n SIN(100n -100n 1k 100n 100n -100n)
        I1 out 0 PULSE(-100n 100n 100n 100n 100n 100n 1u)
        .tran 100n 3u
        .end
        """
        let original = try await SPICEParser().parse(source: source).get()
        let serialized = SPICESerializer().serialize(original)
        let restored = try await SPICEParser().parse(source: serialized).get()
        for (before, after) in zip(original.components, restored.components) {
            #expect(before.parameters.keys.sorted() == after.parameters.keys.sorted())
            for key in before.parameters.keys {
                #expect(try number(before.parameters[key]).bitPattern == number(after.parameters[key]).bitPattern)
            }
        }
        guard case .transient(let before)? = original.analyses.first,
              case .transient(let after)? = restored.analyses.first else {
            Issue.record("Expected transient control before and after serialization")
            return
        }
        #expect(try number(before.stepTime).bitPattern == number(after.stepTime).bitPattern)
        #expect(try number(before.stopTime).bitPattern == number(after.stopTime).bitPattern)
    }

    @Test(arguments: [(1000.0, "1.0k"), (1e6, "1.0Meg"), (1e-3, "1.0m")])
    func exactEngineeringSpellingIsRetained(value: Double, spelling: String) {
        let netlist = ParsedNetlist(title: "Stable suffix", components: [
            ParsedComponent(name: "V1", type: .voltageSource, nodes: ["out", "0"],
                parameters: ["v": .numeric(value)])
        ])
        #expect(SPICESerializer().serialize(netlist).contains("DC \(spelling)"))
    }

    private func number(_ value: ParsedParameterValue?) throws -> Double {
        guard case .numeric(let number) = value else {
            throw ParserDiagnostic.error("Expected numeric round-trip value")
        }
        return number
    }
}
