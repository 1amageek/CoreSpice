import CoreSpiceIR
@testable import CoreSpiceDevices
import Foundation
import Testing

@Suite("Independent source analysis contexts", .timeLimit(.minutes(1)))
struct IndependentSourceSemanticsTests {
    @Test func standardSineHoldDampingAndGrowthAreDistinctFromHistoricalTypedSine() throws {
        let old = Waveform.sine(offset: 2, amplitude: 1, frequency: 1, delay: 1, phase: 90)
        let standard = Waveform.dampedSine(offset: 2, amplitude: 1, frequency: 1, delay: 1, damping: 2, phase: 90)
        #expect(old.value(at: 0) == 2)
        for time in [0.0, 0.5, 1] { #expect(standard.value(at: time) == 3) }
        #expect(standard.dcValue == 3)
        #expect(abs(standard.value(at: 1.5) - (2 - exp(-1))) < 1e-14)
        #expect(try standard.constantValue(through: 1) == 3)
        #expect(try standard.constantValue(through: 1.1) == nil)
        #expect(try standard.breakpoints(in: 0...2, maximumCount: 1) == [1])
        #expect(throws: WaveformError.breakpointLimitExceeded(0)) {
            try standard.breakpoints(in: 0...2, maximumCount: 0)
        }
        let growth = Waveform.dampedSine(offset: 0, amplitude: 1, frequency: 1, delay: 0, damping: -2, phase: 90)
        try growth.validateTimeDomain(through: 0.5)
        #expect(abs(growth.value(at: 0.5) + exp(1)) < 1e-14)
        #expect(throws: WaveformError.invalidDomain) { try growth.validateTimeDomain(through: 1000) }
        let zero = Waveform.dampedSine(offset: 2, amplitude: 0, frequency: 1, delay: 0, damping: -1000, phase: 90)
        try zero.validateTimeDomain(through: 1000)
        #expect(zero.value(at: 1000) == 2)
        #expect(try zero.constantValue(through: 1000) == 2)
    }

    @Test func explicitDCAndSourceModeReachScaledAndPairedOriginalEquations() throws {
        let node = Node(id: 1), branch = Branch(id: 0)
        let map: [MNAVariable: Int] = [.nodeVoltage(node): 0, .branchCurrent(branch): 1]
        for voltage in [true, false] {
            let type = voltage ? "vsource" : "isource"
            let parameters: [String: ParameterValue] = [voltage ? "v" : "i": .real(2),
                voltage ? "vo" : "io": .real(0), voltage ? "va" : "ia": .real(1),
                "freq": .real(1), "td": .real(1), "phase": .real(90)]
            let instance = Instance(name: "source", typeName: type, nodes: [node, .ground], parameters: parameters,
                ownedBranches: voltage ? [branch] : [])
            var context = BindingContext(variableMap: map, matrixDimension: 2)
            let device = try voltage ? VoltageSourceDescriptor().bind(instance: instance, context: &context)
                : CurrentSourceDescriptor().bind(instance: instance, context: &context)
            let dc = try voltage ? VoltageSourceDescriptor().prescribedDCValue(for: instance)
                : CurrentSourceDescriptor().prescribedDCValue(for: instance)
            #expect(dc == 2)
            for (mode, expected) in [(IndependentSourceDCMode.operatingPoint, 2.0), (.transientInitialization, 1.0)] {
                let state = SolutionState(variables: [0.5, 0], variableMap: map, variableLowComponents: [0, 0])
                var rhs = [Double](repeating: 0, count: 2), paired: [Int: CompensatedValue] = [:], ordinary: [Int: Double] = [:]
                var stamper = MatrixStamper(variableMap: map, stampMatrix: { _, _, _ in }, stampRHS: { rhs[$0] += $1 })
                if let source = device as? BoundVoltageSource {
                    source.stampDC(into: &stamper, state: state, sourceScale: 0.5, mode: mode)
                    try source.accumulatePhysicalResidual(state: state, mode: mode) { ordinary[$0] = $1 }
                    try source.accumulatePhysicalResidualEnclosure(state: state, sourceScale: 0.5, mode: mode) { row, center, _ in paired[row] = center }
                    #expect(rhs[1] == expected * 0.5)
                    #expect(ordinary[1] == 0.5 - expected)
                    #expect(paired[1]?.high == 0.5 - expected * 0.5)
                } else if let source = device as? BoundCurrentSource {
                    source.stampDC(into: &stamper, state: state, sourceScale: 0.5, mode: mode)
                    try source.accumulatePhysicalResidual(state: state, mode: mode) { ordinary[$0] = $1 }
                    try source.accumulatePhysicalResidualEnclosure(state: state, sourceScale: 0.5, mode: mode) { row, center, _ in paired[row] = center }
                    #expect(rhs[0] == -expected * 0.5)
                    #expect(ordinary[0] == expected)
                    #expect(paired[0]?.high == expected * 0.5)
                } else { Issue.record("Independent source binding was lost") }
            }
            guard case .real(let unchanged) = instance.parameters[voltage ? "v" : "i"] else {
                Issue.record("Mode selection mutated source metadata"); return
            }
            #expect(unchanged == 2)
        }
    }

    @Test func canonicalAdmissionRetainsExplicitZeroAndRejectsInvalidThetaOrMultipleFamilies() throws {
        let node = Node(id: 1)
        let descriptor = VoltageSourceDescriptor()
        let parameters: [String: ParameterValue] = ["v": .real(0), "vo": .real(2), "va": .real(1),
            "freq": .real(1), "theta": .real(0), "phase": .real(90)]
        let source = Instance(name: "v", typeName: "vsource", nodes: [node, .ground], parameters: parameters)
        enum Cancelled: Error, Equatable { case checkpoint }
        #expect(throws: Cancelled.checkpoint) {
            try descriptor.prescribedDCValue(for: source, checkpoint: { throw Cancelled.checkpoint })
        }
        #expect(try descriptor.prescribedDCValue(for: source) == 0)
        guard case .dampedSine = try descriptor.prescribedWaveform(for: source) else {
            Issue.record("Canonical theta-zero sine was mapped to historical typed sine"); return
        }
        for invalid in [ParameterValue.real(.nan), .string("wrong")] {
            var changed = parameters; changed["theta"] = invalid
            #expect(throws: DeviceBindingError.self) {
                try descriptor.prescribedWaveform(for: .init(name: "v", typeName: "vsource", nodes: [node, .ground], parameters: changed))
            }
        }
        var absent = parameters; absent.removeValue(forKey: "v")
        #expect(try descriptor.prescribedDCValue(for: .init(name: "v", typeName: "vsource",
            nodes: [node, .ground], parameters: absent)) == 3)
        var mixed = parameters; mixed["pwl"] = .realVector([0, 1, 1, 2])
        #expect(throws: DeviceBindingError.self) {
            try descriptor.prescribedWaveform(for: .init(name: "v", typeName: "vsource", nodes: [node, .ground], parameters: mixed))
        }
    }
}
