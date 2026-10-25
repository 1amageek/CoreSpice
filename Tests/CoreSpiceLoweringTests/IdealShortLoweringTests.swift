import CoreSpiceDevices
import CoreSpiceIR
import CoreSpiceParsedIR
import CoreSpiceParserSPICE
import Testing
@testable import CoreSpiceLowering

@Suite("Original exact-zero resistor topology")
struct IdealShortLoweringTests {
    @Test func signedZeroAndHierarchyKeepOriginalResistorIdentityAndPorts() async throws {
        let parsed = try await SPICEParser().parse(source: """
        exact-zero hierarchy
        .subckt link a b
        Rplus a b 0
        Rminus a b -0
        Rstatic a b {2-2}
        .ends
        X1 in out link
        Rpositive out 0 1k
        .end
        """).get()
        let ir = try FrontendTestLowering().lower(parsed)
        for (name, bits) in [("x1.rplus", 0.0.bitPattern), ("x1.rminus", (-0.0).bitPattern), ("x1.rstatic", 0.0.bitPattern)] {
            let resistor = try #require(ir.instances.first { $0.name.lowercased() == name })
            #expect(resistor.typeName == "resistor" && resistor.model == nil)
            #expect(resistor.nodes.map { ir.nodeNames[$0] } == ["in", "out"])
            guard case .real(let value) = resistor.parameters["r"] else { Issue.record("Lost source scalar"); return }
            #expect(value.bitPattern == bits)
            #expect(resistor.ownedBranches.count == 1)
            #expect(ir.branchNames[try #require(resistor.ownedBranches.first)] == resistor.name)
        }
        #expect(ir.branches.count == 3)
        #expect(try #require(ir.instances.first { $0.name.lowercased() == "rpositive" }).ownedBranches.isEmpty)
    }

    @Test func aliasesAndInvalidCandidatesProvisionTopologyWithoutDuplicatingPhysicalAdmission() async throws {
        let parsed = try await SPICEParser().parse(source: """
        conservative candidates
        Ralias a 0 r=0 resistance=-0
        Rextra b 0 0 m=2
        Rmodel c 0 metal r=0
        .model metal R r=1k
        .end
        """).get()
        let ir = try FrontendTestLowering().lower(parsed)
        #expect(ir.instances.allSatisfy { $0.typeName == "resistor" && $0.ownedBranches.count == 1 })
        #expect(ir.instances[0].parameters.count == 2)
        guard case .real(let multiplier) = ir.instances[1].parameters["m"] else {
            Issue.record("Additional source parameter changed type"); return
        }
        #expect(multiplier == 2)
        #expect(ir.instances[2].model?.name.lowercased() == "metal")
        // Extra/model physical refusal belongs to Devices; structural provision does not erase them.
        for resistor in ir.instances.dropFirst() {
            let map = Dictionary(uniqueKeysWithValues: ir.nodes.filter { $0 != .ground }.enumerated().map {
                (MNAVariable.nodeVoltage($0.element), $0.offset)
            })
            var context = BindingContext(variableMap: map, matrixDimension: map.count)
            #expect(throws: DeviceBindingError.self) { _ = try ResistorDescriptor().bind(instance: resistor, context: &context) }
        }
    }

    @Test func positiveAndRuntimeResistanceKeepTheirPreviousBranchTopology() async throws {
        let parsed = try await SPICEParser().parse(source: """
        unchanged resistor topology
        Rpositive a 0 1e-300
        Rruntime b 0 r={V(b)-V(b)}
        .end
        """).get()
        let ir = try FrontendTestLowering().lower(parsed)
        #expect(ir.branches.isEmpty && ir.instances.allSatisfy { $0.ownedBranches.isEmpty })
        guard case .real(let tiny) = ir.instances[0].parameters["r"] else { Issue.record("Tiny positive changed type"); return }
        #expect(tiny > 0)
        guard case .behavioralExpression = ir.instances[1].parameters["r"] else { Issue.record("Runtime zero was frozen"); return }
    }
}
