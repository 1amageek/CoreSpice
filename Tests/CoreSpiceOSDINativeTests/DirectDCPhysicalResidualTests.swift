import CoreSpice
import CoreSpiceDevices
import Testing

@Suite(.timeLimit(.minutes(1)))
struct DirectDCPhysicalResidualTests {
    @Test func resistorUsesVoltageDifferenceBeforeMultiplicationAtLargeCommonMode() throws {
        let p = Node(id: 1), n = Node(id: 2)
        let instance = Instance(name: "R1", typeName: "resistor", nodes: [p, n], parameters: ["r": .real(1000)])
        let map: [MNAVariable: Int] = [.nodeVoltage(p): 0, .nodeVoltage(n): 1]
        var context = BindingContext(variableMap: map, matrixDimension: 2)
        let device = try ResistorDescriptor().bind(instance: instance, context: &context)
        let physical = try #require(device as? any DCPhysicalResidualContributing)
        let x = [1e16, 1e16 - 2]
        var residual = [Double](repeating: 0, count: 2)
        try physical.accumulatePhysicalResidual(state: .init(variables: x, variableMap: map)) { residual[$0] += $1 }
        #expect(residual == [0.002, -0.002])
        #expect(residual[0] != 0.001 * x[0] - 0.001 * x[1])
        #expect(throws: (any Error).self) {
            try physical.accumulatePhysicalResidual(state: .init(variables: [1], variableMap: map)) { _, _ in }
        }
        #expect(throws: (any Error).self) {
            try physical.accumulatePhysicalResidual(state: .init(variables: [.infinity, 0], variableMap: map)) { _, _ in }
        }
    }

    @Test func sourcePhysicalResidualUsesActualDCValueAndBoundCurrent() throws {
        let p = Node(id: 1), branch = Branch(id: 0)
        let map: [MNAVariable: Int] = [.nodeVoltage(p): 0, .branchCurrent(branch): 1]
        var context = BindingContext(variableMap: map, matrixDimension: 2)
        let voltage = Instance(name: "V1", typeName: "vsource", nodes: [p, .ground],
            parameters: ["v1": .real(2), "v2": .real(100), "td": .real(0),
                         "tr": .real(1), "tf": .real(1), "pw": .real(1), "per": .real(4)], ownedBranches: [branch])
        let source = try VoltageSourceDescriptor().bind(instance: voltage, context: &context)
        let physical = try #require(source as? any DCPhysicalResidualContributing)
        var f = [Double](repeating: 0, count: 2)
        try physical.accumulatePhysicalResidual(state: .init(variables: [3, 0.02], variableMap: map)) { f[$0] += $1 }
        #expect(f == [0.02, 1])
        let current = Instance(name: "I1", typeName: "isource", nodes: [.ground, p], parameters: ["i": .real(0.005)])
        let other = try CurrentSourceDescriptor().bind(instance: current, context: &context)
        try #require(other as? any DCPhysicalResidualContributing)
            .accumulatePhysicalResidual(state: .init(variables: [3, 0.02], variableMap: map)) { f[$0] += $1 }
        #expect(abs(f[0] - 0.015) < 1e-15 && f[1] == 1)
        let currentPhysical = try #require(other as? any DCPhysicalResidualContributing)
        #expect(throws: (any Error).self) {
            try currentPhysical.accumulatePhysicalResidual(state: .init(variables: [.nan, 0.02], variableMap: map)) { _, _ in }
        }
    }

    @Test(arguments: [0.0, 0.5, 1.0])
    func recoveryScaleChangesExcitationWithoutScalingVoltageSourceKCL(_ scale: Double) throws {
        let p = Node(id: 1), n = Node(id: 2), branch = Branch(id: 0)
        let map: [MNAVariable: Int] = [.nodeVoltage(p): 0, .nodeVoltage(n): 1, .branchCurrent(branch): 2]
        var context = BindingContext(variableMap: map, matrixDimension: 3)
        let waveform: [String: ParameterValue] = ["vo": .real(0), "va": .real(1), "freq": .real(1),
            "td": .real(1), "phase": .real(90), "v": .real(2)]
        let voltage = try #require(VoltageSourceDescriptor().bind(instance: .init(name: "V", typeName: "vsource",
            nodes: [p, n], parameters: waveform, ownedBranches: [branch]), context: &context) as? BoundVoltageSource)
        let current = try #require(CurrentSourceDescriptor().bind(instance: .init(name: "I", typeName: "isource",
            nodes: [p, n], parameters: ["i": .real(2), "io": .real(0), "ia": .real(1), "freq": .real(1),
                "td": .real(1), "phase": .real(90)]), context: &context) as? BoundCurrentSource)
        let state = SolutionState(variables: [3, 1, 0.02], variableMap: map)
        for (mode, excitation) in [(IndependentSourceDCMode.operatingPoint, 2.0), (.transientInitialization, 1.0)] {
            var voltageResidual = [Double](repeating: 0, count: 3)
            try voltage.accumulatePhysicalResidual(state: state, sourceScale: scale, mode: mode) { voltageResidual[$0] += $1 }
            #expect(voltageResidual == [0.02, -0.02, 2 - excitation * scale])
            var currentResidual = [Double](repeating: 0, count: 3)
            try current.accumulatePhysicalResidual(state: state, sourceScale: scale, mode: mode) { currentResidual[$0] += $1 }
            #expect(currentResidual == [excitation * scale, -excitation * scale, 0])
        }
        var original = [Double](repeating: 0, count: 3)
        try voltage.accumulatePhysicalResidual(state: state) { original[$0] += $1 }
        #expect(original == [0.02, -0.02, 0])
        original = [Double](repeating: 0, count: 3)
        try current.accumulatePhysicalResidual(state: state) { original[$0] += $1 }
        #expect(original == [2, -2, 0])
    }

    @Test(arguments: [-0.5, 1.5, Double.nan])
    func invalidStageSourceScaleRefusesBeforePublishingContributions(_ scale: Double) throws {
        let p = Node(id: 1), branch = Branch(id: 0)
        let map: [MNAVariable: Int] = [.nodeVoltage(p): 0, .branchCurrent(branch): 1]
        var context = BindingContext(variableMap: map, matrixDimension: 2)
        let voltage = try #require(VoltageSourceDescriptor().bind(instance: .init(name: "V", typeName: "vsource",
            nodes: [p, .ground], parameters: ["v": .real(2)], ownedBranches: [branch]), context: &context) as? BoundVoltageSource)
        let current = try #require(CurrentSourceDescriptor().bind(instance: .init(name: "I", typeName: "isource",
            nodes: [p, .ground], parameters: ["i": .real(2)]), context: &context) as? BoundCurrentSource)
        let state = SolutionState(variables: [1, 0.02], variableMap: map)
        for isVoltage in [true, false] {
            var offered = false
            do {
                if isVoltage {
                    try voltage.accumulatePhysicalResidual(state: state, sourceScale: scale, mode: .operatingPoint) { _, _ in offered = true }
                } else {
                    try current.accumulatePhysicalResidual(state: state, sourceScale: scale, mode: .operatingPoint) { _, _ in offered = true }
                }
                Issue.record("Invalid stage scale must be refused")
            } catch let DeviceBindingError.invalidParameterValue(_, parameter, _) {
                #expect(parameter == "sourceScale")
            }
            #expect(!offered)
        }
    }
}
