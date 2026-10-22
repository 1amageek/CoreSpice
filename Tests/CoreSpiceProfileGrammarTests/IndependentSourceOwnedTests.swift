import CoreSpiceParsedIR
import CoreSpiceParser
@testable import CoreSpiceParserSPICE
import Testing

@Suite("Accounted independent source grammar", .timeLimit(.minutes(1)))
struct IndependentSourceOwnedTests {
    @Test func standardSlotsAndExplicitOperatingInputsMatchOrdinaryGrammarAndRelease() async throws {
        let text = "Source parity\r\nV1 out 0 DC -3 AC 2 -45 SIN(-1 2 1k\r\n"
            + "+ 2m 7 90)\r\nI1 out 0 SIN(0 1 1k 2m 5 -90) AC 2 45 DC 4\r\n"
            + "V2 other 0 PULSE(-2 1 0 1n 1n 2n 5n) DC 3 AC 1\r\n"
            + "I2 other 0 DC 2 AC 1 90 PWL(0 -1 1 2)\r\n.end\r\n"
        let ordinary = try await SPICEParser().parse(source: text, fileName: "source.sp").get()
        let resources = GrammarTestResources()
        try await expectParity(text: text, ordinary: ordinary, resources: resources)
        #expect(resources.used(.liveOwnedBytes) == 0)
        #expect(resources.used(.temporaryBytes) == 0)
    }

    @Test(arguments: [
        "V1 out 0 SIN(0 1 1k 0 0 90 7)", "I1 out 0 PULSE(0 1 0 1n 1n 2n 5n 7)",
        "V1 out 0 SIN(0 1 1k) SIN(0 2 2k)", "I1 out 0 PWL(0 1 1 2) PWL(0 2 1 3)",
        "I1 out 0 SIN(0 1 1k) -2", "V1 out 0 DC 1 {2}",
        "V1 out 0 SIN(0 1 1k 0 \"bad\")", "I1 out 0 AC 1 1e999",
    ])
    func malformedSourceInputsRefuseOwnedPublicationAndRelease(card: String) async throws {
        let text = "Source refusal\n\(card)\n.end\n"
        let ordinary = await SPICEParser().parse(source: text, fileName: "source.sp")
        let resources = GrammarTestResources()
        try await expectRefusal(text: text, ordinary: ordinary, resources: resources)
        #expect(resources.used(.liveOwnedBytes) == 0)
        #expect(resources.used(.temporaryBytes) == 0)
    }

    private func expectParity(text: String, ordinary: ParsedNetlist, resources: GrammarTestResources) async throws {
        let owned = try await parse(text, resources: resources)
        expectComponentSemanticParity(owned: owned.netlist.components, ordinary: ordinary.components)
        #expect(owned.netlist.components[0].parameters["theta"] == .numeric(7))
        #expect(owned.netlist.components[0].parameters["phase"] == .numeric(90))
        #expect(owned.netlist.components[0].parameters["v"] == .numeric(-3))
        #expect(owned.netlist.components[0].parameters["acphase"] == .numeric(-45))
        #expect(resources.used(.temporaryBytes) == 0)
    }

    private func expectRefusal(text: String, ordinary: ParseResult, resources: GrammarTestResources) async throws {
        #expect(!ordinary.isSuccess)
        do {
            _ = try await parse(text, resources: resources)
            Issue.record("Malformed source published an owned netlist")
        } catch let failure as SPICEProfileParseFailure {
            #expect(failure.diagnostic.location == ordinary.errors.first?.location)
            #expect(failure.diagnostic.location?.line == 2)
        }
    }

    private func parse(_ text: String, resources: any SPICESourceResourceAccounting) async throws -> SPICEOwnedParseResult {
        let document = try SPICESourceDocument(accountedText: SPICEAccountedText.copy(text,
            resources: resources, maximumChunkByteCount: 256), sourceKey: "source.sp",
            occurrenceID: .init(0), resolvedPath: "source.sp")
        let configuration = ParserConfiguration(resolveIncludes: true)
        let environment = try SPICEPreprocessingEnvironment.empty(policyIdentity: "source-test",
            configuration: configuration, resources: resources, maximumPageByteCount: 256)
        return try await SPICEParser().parseProfile(document: document, configuration: configuration,
            environment: environment, resolver: IndependentSourceNoDependencyResolver(), resources: resources)
    }
}

private struct IndependentSourceNoDependencyResolver: SPICEContextualFileResolver {
    func resolve(_ request: SPICESourceDependencyRequest) async throws -> SPICESourceDocument {
        throw ParserDiagnostic.error("Unexpected dependency in source fixture")
    }
}
