import CoreSpiceParsedIR
import CoreSpiceParser
@testable import CoreSpiceParserSPICE
import Testing

@Suite("Independent source grammar", .timeLimit(.minutes(1)))
struct IndependentSourceParserTests {
    @Test(arguments: ["V1", "I1"])
    func sineOptionalSlotsRetainStandardMeaning(name: String) async throws {
        let offset = name.hasPrefix("I") ? "io" : "vo"
        let amplitude = name.hasPrefix("I") ? "ia" : "va"
        for (tail, count) in [("", 3), (" 2m", 4), (" 2m 7", 5), (" 2m 7 -90", 6)] {
            let parsed = try await parse("\(name) out 0 sin(-1 2 1k\(tail))")
            let source = try #require(parsed.components.first)
            #expect(source.parameters.count == count)
            #expect(source.parameters[offset] == .numeric(-1))
            #expect(source.parameters[amplitude] == .numeric(2))
            #expect(source.parameters["freq"] == .numeric(1000))
            #expect(source.parameters["td"] == (count >= 4 ? .numeric(0.002) : nil))
            #expect(source.parameters["theta"] == (count >= 5 ? .numeric(7) : nil))
            #expect(source.parameters["phase"] == (count == 6 ? .numeric(-90) : nil))
            if count == 6 {
                #expect(source.description.contains("theta=7.0"))
                #expect(source.description.contains("phase=-90.0"))
            }
        }
    }

    @Test(arguments: [
        "V1 out 0 DC -3 AC 2 -45 SIN(-1 2 1k 2m 7 90)",
        "I1 out 0 SIN(-1 2 1k 2m 7 -90) AC 2 +45 DC -3",
        "V1 out 0 DC 4 AC 2 SIN(0 1 1k)",
        "I1 out 0 AC 2 SIN(0 1 1k 2m)",
        "V1 out 0 SIN(0 1 1k 2m 7)",
        "I1 out 0 DC -3 AC 2 -45 PULSE(-2 1 0 1n 1n 2n 5n)",
        "V1 out 0 PULSE(-2 1 0 1n 1n 2n 5n) AC 2 +45 DC -3",
        "I1 out 0 DC -3 AC 2 -45 PWL(0 -1 1 2)",
        "V1 out 0 PWL(0 -1 1 2) AC 2 +45 DC -3",
        "I1 out 0 -3 AC 2 -45",
    ])
    func standardSourceSerializationPreservesSuppliedValues(card: String) async throws {
        let parsed = try await parse(card)
        let original = try #require(parsed.components.first)
        let serialized = SPICESerializer().serialize(parsed)
        let restored = try await SPICEParser().parse(source: serialized).get()
        let source = try #require(restored.components.first)
        #expect(source.parameters == original.parameters)
        #expect(source.type == original.type)
        if original.parameters["freq"] != nil {
            #expect(serialized.contains("SIN("))
            #expect(!serialized.contains("theta="))
            #expect(!serialized.contains("phase="))
        }
        if original.parameters["v"] != nil || original.parameters["i"] != nil {
            #expect(serialized.contains("DC "))
        }
        if original.parameters["ac"] != nil { #expect(serialized.contains("AC ")) }
    }

    @Test func incompleteNamedSourceStateDoesNotGainInventedInputsDuringSerialization() async throws {
        let original = try await parse("V1 out 0 vo=0 va=1 freq=1000 phase=90")
        let serialized = SPICESerializer().serialize(original)
        let restored = try await SPICEParser().parse(source: serialized).get()
        #expect(restored.components.first?.parameters == original.components.first?.parameters)
        #expect(restored.components.first?.parameters["theta"] == nil)
        #expect(restored.components.first?.parameters["td"] == nil)
    }

    @Test(arguments: [
        "V1 out 0 SIN(0 1)", "V1 out 0 SIN(0 1 1k 0 0 90 7)",
        "I1 out 0 SIN(0 1 1k 0 \"bad\")", "V1 out 0 SIN(0 1 {1k})",
        "V1 out 0 SIN(0 1 1e999)", "V1 out 0 SIN(0 1 1k 0 -)",
        "V1 out 0 PULSE(0 1 0 1n 1n 2n)", "I1 out 0 PULSE(0 1 0 1n 1n 2n 5n 7)",
        "V1 out 0 SIN(0 1 1k) SIN(0 2 2k)",
        "I1 out 0 SIN(0 1 1k) SINE(0 2 2k)",
        "V1 out 0 PWL(0 1 1 2) PWL(0 3 1 4)",
        "I1 out 0 SIN(0 1 1k) PULSE(0 1 0 1n 1n 2n 5n)",
        "V1 out 0 SIN(0 1 1k) -2", "I1 out 0 PWL(0 1 1 2) +2",
        "V1 out 0 DC 1 {2}", "I1 out 0 SIN(0 1 1k) {2}",
        "V1 out 0 SIN(0 1 1k) stray", "V1 out 0 +stray",
        "V1 out 0 AC 1 45 90", "I1 out 0 DC 1 AC \"bad\"",
        "V1 out 0 AC 1 1e999", "V1 out 0 FM(0 1 1k)",
    ])
    func malformedSourceInputsAreLocatedFailures(card: String) async {
        let result = await SPICEParser().parse(source: "Source refusal\n\(card)\n.end\n", fileName: "source.sp")
        #expect(!result.isSuccess)
        #expect(result.errors.first?.location?.file == "source.sp")
        #expect(result.errors.first?.location?.line == 2)
    }

    @Test func nonSourceSignedAndBracedParametersKeepTheirGrammar() async throws {
        let parsed = try await SPICEParser().parse(source: "Non-source\nR1 out 0 -2\nL1 out 0 {2m}\n.end\n").get()
        #expect(parsed.components[0].parameters["r"] == .numeric(-2))
        #expect(parsed.components[1].parameters["l"] == .expression(.literal(0.002)))
    }

    private func parse(_ card: String) async throws -> ParsedNetlist {
        try await SPICEParser().parse(source: "Source grammar\n\(card)\n.end\n").get()
    }
}
