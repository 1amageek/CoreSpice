import CoreSpiceParsedIR
import CoreSpiceParser
import CoreSpiceParserSPICE
import Testing

@Suite("DC sweep source fidelity", .timeLimit(.minutes(1)))
struct DCSweepSerializationTests {
    @Test func nestedSweepSurvivesRoundTrip() async throws {
        let source = "Sweep\n.param limit=1\n.dc V1 0 2 0.5 I2 {limit} -1 -0.25 $ reverse\n.end\n"
        let parsed = await SPICEParser().parse(source: source)
        let netlist = try parsed.get()
        guard case .dc(let spec) = netlist.analyses.first else {
            Issue.record("Missing DC command")
            return
        }
        #expect(spec.source.lowercased() == "v1")
        #expect(spec.source2?.lowercased() == "i2")
        #expect(spec.startValue == .numeric(0))
        #expect(spec.stopValue == .numeric(2))
        #expect(spec.stepValue == .numeric(0.5))
        guard case .expression = spec.startValue2 else {
            Issue.record("Lost second sweep expression")
            return
        }
        #expect(spec.stopValue2 == .numeric(-1))
        #expect(spec.stepValue2 == .numeric(-0.25))
        let text = SPICESerializer().serialize(netlist)
        let restored = await SPICEParser().parse(source: text)
        let roundTrip = try restored.get()
        #expect(roundTrip.analyses == netlist.analyses)
    }

    @Test(arguments: ["V2", "V2 0", "V2 0 1", "V2 0 1 1 V3 0 1 1", "42"])
    func invalidTailCannotBecomeASingleSweep(_ tail: String) async {
        let source = "Sweep\n.dc V1 0 1 1 \(tail)\n.end\n"
        let parsed = await SPICEParser().parse(source: source)
        #expect(!parsed.isSuccess)
    }
}
