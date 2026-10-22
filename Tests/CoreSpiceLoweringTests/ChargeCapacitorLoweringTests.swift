import CoreSpiceIR
import CoreSpiceParsedIR
import CoreSpiceParserSPICE
import CoreSpiceLowering
import Testing
import CoreSpiceMOSContracts
import CoreSpiceDevices
import Synchronization

@Suite("Charge capacitor selected lowering", .timeLimit(.minutes(1)))
struct ChargeCapacitorLoweringTests {
    @Test func unusedChargeBodyRemainsUnevaluatedAndSelectedUnknownScalarFails() async throws {
        let source = """
        selected charge closure
        V1 out 0 1
        R1 out 0 1k
        .subckt varactor a
        .param unused=missing
        Cq a 0 q={unresolved*v(a)}
        .ends
        .end
        """
        let parsed = try await SPICEParser().parse(source: source).get()
        let ir = try FrontendTestLowering().lower(parsed)
        #expect(Set(ir.instances.map(\.name)) == Set(["v1", "r1"]))
        let charge = try await SPICEParser().parse(source: "charge\nCq out 0 q={unresolved*v(out)}\n.end\n").get()
        #expect(throws: (any Error).self) { _ = try FrontendTestLowering().lower(charge) }
    }

    @Test func totalChargeAndDifferentialCapacitanceKeepDistinctKeysAndDependencies() async throws {
        let parsed = try await SPICEParser().parse(source: """
        independent capacitor laws
        Cq out 0 q={1n*v(control)}
        Cc out 0 c={2n+1n*v(control)}
        Cconstant other 0 q={3n}
        .end
        """).get()
        let ir = try FrontendTestLowering().lower(parsed)
        for (name, key) in [("cq", "q"), ("cc", "c")] {
            let instance = try #require(ir.instances.first { $0.name == name })
            guard case .behavioralExpression = instance.parameters[key] else {
                Issue.record("Capacitor law lost its expression role"); return
            }
            #expect(instance.referencedNodes.count == 1)
            #expect(instance.parameters[key == "q" ? "c" : "q"] == nil)
        }
        let constant = try #require(ir.instances.first { $0.name == "cconstant" })
        guard case .behavioralExpression(.constant(let charge)) = constant.parameters["q"] else {
            Issue.record("Constant total charge was interpreted as capacitance"); return
        }
        // SPICE suffixes multiply independently rounded binary64 mantissa and scale values.
        let mantissa = 3.0
        let nanoScale = 1e-9
        #expect(charge.bitPattern == (mantissa * nanoScale).bitPattern)
    }

    @Test func modelCapacitanceRetainsItsSourceAndScaledGeometry() async throws {
        let parsed = try await SPICEParser().parse(source: """
        model capacitor role
        .model cm C cox=1n capsw=2p
        C1 out 0 cm l=2 w=3
        .end
        """).get()
        let ir = try FrontendTestLowering(configuration: .init(geometryScale: 1e-6)).lower(parsed)
        let cap = try #require(ir.instances.first)
        #expect(cap.model?.name == "cm")
        #expect(cap.parameters["cox"] == nil)
        guard case .real(let length) = cap.parameters["l"], case .real(let width) = cap.parameters["w"] else {
            Issue.record("Missing source geometry"); return
        }
        #expect(length == 2e-6)
        #expect(width == 3e-6)
    }

    @Test func orderedSourceRewritePrecedesModelLookupAndKeepsQAndCDistinct() async throws {
        let cases: [(String, String, Double)] = [
            ("c={2*v(out)} q={3*v(out)} m=2", "q", 4),
            ("q={3*v(out)} c={2*v(out)} m=2", "q", 6),
            ("cm q={3*v(out)} m=2", "q", 6),
            ("cm c={2*v(out)} m=2", "c", 8),
            ("c={2*v(out)} cm m=2", "c", 8),
            ("cm {2} c={3*v(out)}", "c", 2),
            ("m={2} q={3*v(out)}", "q", 0),
            ("m=2 q={3*v(out)}", "q", 6),
            ("tc1={0} q={3*v(out)} m=2", "q", 0),
            ("1p cm q={3*v(out)}", "q", 3),
            ("c={2*v(out)} q=3p", "q", 2),
            ("cv q={3*v(out)}", "q", 0),
            ("cm q={3*v(out)} ic=99 l=unresolved", "q", 3),
            ("cm c={law(v(out))} m=2", "c", 8),
            ("q={3*v(out)} m=2 m=7 tc1=0 tc1=1", "q", 6),
        ]
        for (tail, key, expectedSusceptance) in cases {
            let source = """
            ordered capacitor rewrite
            .param cv=4
            .func law(x) {2*x}
            .model cm R r={unresolved}
            C1 out 0 \(tail)
            .end
            """
            let parsed = try await SPICEParser().parse(source: source).get()
            let reparsed = try await SPICEParser().parse(source: SPICESerializer().serialize(parsed)).get()
            for input in [parsed, reparsed] {
                let ir = try FrontendTestLowering().lower(input)
                let instance = try #require(ir.instances.first)
                #expect(instance.model == nil, "Source: \(tail)")
                #expect(instance.parameters[key == "q" ? "c" : "q"] == nil)
                guard case .behavioralExpression = instance.parameters[key] else {
                    Issue.record("Ordered capacitor lost its selected law: \(tail)"); continue
                }
                let map: [MNAVariable: Int] = [.nodeVoltage(instance.nodes[0]): 0]
                var context = BindingContext(variableMap: map, matrixDimension: 1)
                let bound = try CapacitorDescriptor().bind(instance: instance, context: &context)
                let imaginary = Mutex(0.0)
                var stamper = ComplexMatrixStamper(variableMap: map,
                    stampMatrix: { _, _, _, susceptance in imaginary.withLock { $0 += susceptance } },
                    stampRHS: { _, _, _ in })
                try bound.stampAC(into: &stamper,
                    state: SolutionState(variables: [2], variableMap: map), omega: 1)
                #expect(imaginary.withLock { $0 } == expectedSusceptance, "Source: \(tail)")
                #expect(instance.parameters["ic"] == nil)
                #expect(instance.parameters["l"] == nil)
            }
        }
    }

    @Test func unorderedProgrammaticMixedFormsStillRefuseMissingSourceOrder() throws {
        let forms: [[String: ParsedParameterValue]] = [
            ["q": .expression(.identifier("v")), "c": .numeric(1)],
            ["q": .expression(.literal(1))],
            ["c": .expression(.functionCall(name: "v", arguments: [.identifier("out")]))],
        ]
        for parameters in forms {
            let component = ParsedComponent(name: "C1", type: .capacitor, nodes: ["out", "0"],
                modelName: "cm", parameters: parameters)
            let model = ParsedModel(name: "cm", type: .capacitor, parameters: ["cap": .numeric(1)])
            #expect(throws: LoweringError.self) {
                _ = try FrontendTestLowering().lower(ParsedNetlist(components: [component], models: [model]))
            }
        }
    }

    @Test func runtimeCapacitanceSourceModelBecomesPreservedMetadata() async throws {
        let parsed = try await SPICEParser().parse(source:
            "mixed runtime model\n.model cm C cap=1n\nC1 out 0 cm c={1n*v(out)}\n.end\n").get()
        let ir = try FrontendTestLowering().lower(parsed)
        #expect(ir.instances.first?.model == nil)
        guard case .behavioralExpression = ir.instances.first?.parameters["c"] else {
            Issue.record("Runtime source model rewrite lost differential capacitance"); return
        }
    }
}
