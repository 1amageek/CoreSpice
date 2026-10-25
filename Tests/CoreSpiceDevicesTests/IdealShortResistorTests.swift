import CoreSpiceIR
@testable import CoreSpiceDevices
import Testing
import Synchronization

@Suite("Source-exact ideal-short resistor", .timeLimit(.minutes(1)))
struct IdealShortResistorTests {
    private let positive = Node(id: 1), negative = Node(id: 2), branch = Branch(id: 7)
    private var axis: [MNAVariable: Int] {
        [.nodeVoltage(positive): 0, .nodeVoltage(negative): 1, .branchCurrent(branch): 2]
    }
    private let matrix = [0.0, 0, 1, 0, 0, -1, 1, -1, 0]

    private func instance(_ parameters: [String: ParameterValue] = ["r": .real(0)],
        branches: [Branch]? = nil, model: ResolvedDeviceModel? = nil, grounded: Bool = false) -> Instance {
        Instance(name: "Xpex.Rlink", typeName: "resistor", nodes: [positive, grounded ? .ground : negative],
            parameters: parameters, model: model, ownedBranches: branches ?? [branch])
    }
    private func bind(_ input: Instance, csr: Bool = false,
        conditions: OperatingConditions = .nominal) throws -> any BoundDevice {
        let resolver: (@Sendable (Int, Int) -> Int?)?
        if csr { resolver = { row, column in row * 3 + column } }
        else { resolver = nil }
        var context = BindingContext(variableMap: axis, matrixDimension: 3, operatingConditions: conditions,
            stampIndexResolver: resolver)
        return try ResistorDescriptor().bind(instance: input, context: &context)
    }
    private func state(_ values: [Double] = [1.25, 0.25, 2]) -> SolutionState {
        SolutionState(variables: values, variableMap: axis)
    }
    private func stamp(_ bound: any BoundDevice, integration: IntegrationState? = nil,
        csr: Bool = false) throws -> ([Double], [Double]) {
        var values = [Double](repeating: 0, count: 9), rhs = [Double](repeating: 0, count: 3)
        let stampValue: ((Int, Double) -> Void)?
        if csr { stampValue = { index, value in values[index] += value } }
        else { stampValue = nil }
        var stamper = MatrixStamper(variableMap: axis,
            stampMatrix: { row, col, value in
                if csr { Issue.record("CSR short unexpectedly used coordinate stamping") }
                values[row * 3 + col] += value
            }, stampRHS: { rhs[$0] += $1 },
            stampValue: stampValue)
        if let integration { try bound.stampTransient(into: &stamper, state: state(), integration: integration) }
        else { try bound.stampDC(into: &stamper, state: state()) }
        return (values, rhs)
    }

    @Test func exactSignedZeroAliasesAndOriginalInstanceRemainPassive() throws {
        for zero in [0.0, -0.0] {
            let original = instance(["R": .real(zero), "resistance": .real(zero)])
            let bound = try bind(original)
            #expect(bound is BoundIdealShortResistor)
            #expect(!(bound is BoundVoltageSource))
            #expect(!(bound is any IndependentVoltageSourceFactProviding))
            #expect(bound.instance.name == original.name && bound.instance.typeName == "resistor")
            #expect(bound.instance.nodes == original.nodes && bound.instance.ownedBranches == original.ownedBranches)
            for key in ["R", "resistance"] {
                guard case .real(let value) = bound.instance.parameters[key] else { Issue.record("Lost original scalar"); continue }
                #expect(value.bitPattern == zero.bitPattern)
            }
            #expect(bound.poleZeroStampApplicability == .affine)
            let noisy = try #require(bound as? any NoisyDevice)
            #expect(try noisy.noiseContributions(state: state(), frequency: 1).isEmpty)
            #expect(try bound.breakpoints(in: 0...1, maximumCount: 1).isEmpty)
        }
    }

    @Test func dcACAndTransientUseExactFiniteIncidenceAndZeroRHS() throws {
        for csr in [false, true] {
            let bound = try bind(instance(), csr: csr)
            let dc = try stamp(bound, csr: csr)
            #expect(dc.0 == matrix && dc.1 == [0, 0, 0])
            for method in [IntegrationMethod.backwardEuler, .trapezoidal] {
                let transient = try stamp(bound, integration: .init(method: method, timeStep: 0.125, currentTime: 0.25), csr: csr)
                #expect(transient.0 == matrix && transient.1 == [0, 0, 0])
            }
            var real = [Double](repeating: 0, count: 9), imaginary = real
            var rhs = [Double](repeating: 0, count: 3)
            var ac = ComplexMatrixStamper(variableMap: axis,
                stampMatrix: { r, c, re, im in real[r * 3 + c] += re; imaginary[r * 3 + c] += im },
                stampRHS: { row, re, im in rhs[row] += re; #expect(im == 0) })
            try bound.stampAC(into: &ac, state: state(), omega: 17)
            #expect(real == matrix && imaginary.allSatisfy { $0 == 0 } && rhs == [0, 0, 0])
        }
        let grounded = try bind(instance(grounded: true))
        #expect(try stamp(grounded).0 == [0, 0, 1, 0, 0, 0, 1, 0, 0])
    }

    @Test func originalPhysicalResidualAndPairedLowComponentsRemainDetectable() throws {
        let bound = try #require(bind(instance()) as? BoundIdealShortResistor)
        var direct = [Double](repeating: 0, count: 3)
        try bound.accumulatePhysicalResidual(state: state()) { direct[$0] += $1 }
        #expect(direct == [2, -2, 1])
        let low = 0x1p-54, currentLow = 0x1p-55
        let paired = SolutionState(variables: [1, 1, 2], variableMap: axis,
            variableLowComponents: [low, 0, currentLow])
        for scale in [0.0, 1.0] {
            var values: [Int: CompensatedValue] = [:]
            try bound.accumulatePhysicalResidualEnclosure(state: paired, sourceScale: scale) { row, center, radius in
                #expect(radius >= 0 && radius.isFinite); values[row] = center
            }
            let positiveValue = try #require(values[0]), negativeValue = try #require(values[1])
            let constraint = try #require(values[2])
            #expect(positiveValue.high == 2 && positiveValue.low == currentLow)
            #expect(negativeValue.high == -2 && negativeValue.low == -currentLow)
            #expect(constraint.high + constraint.low == low)
        }
        #expect(throws: DeviceBindingError.self) {
            try bound.accumulatePhysicalResidualEnclosure(state: paired, sourceScale: -1) { _, _, _ in }
        }
        try bound.validateTransientPhysicalEquationDecomposition()
        for method in [IntegrationMethod.backwardEuler, .trapezoidal] {
            var terms: [TransientPhysicalEquationTerm] = [], values = [Double](repeating: 0, count: 3)
            try bound.accumulateTransientPhysicalEquation(state: state(),
                integration: .init(method: method, timeStep: 0.125, currentTime: 0.25)) { row, term, value in
                terms.append(term); values[row] += value
            }
            #expect(terms.count == 3 && terms.allSatisfy { $0 == .staticResidual })
            #expect(values == direct)
            var count = 0
            try bound.accumulateTransientPhysicalEquationEnclosure(state: paired,
                integration: .init(method: method, timeStep: 0.125, currentTime: 0.25)) { _, term, _, _ in
                #expect(term == .staticResidual); count += 1
            }
            #expect(count == 3)
        }
    }

    @Test func linearStructureJoinsTheOriginalPassiveRowsAndChecksCallerFailure() throws {
        let bound = try #require(bind(instance()) as? any ContinuousEquationLinearLawProviding)
        var terms: [ContinuousEquationLinearTerm] = []
        try bound.visitContinuousEquationLinearLaw(checkpoint: {}) { term in
            try term.validateJoin(variableMap: axis, device: bound.instance.name); terms.append(term)
        }
        var actual = [Double](repeating: 0, count: 9)
        for term in terms { #expect(term.plane == .staticResidual); actual[term.row * 3 + term.column] += Double(bitPattern: term.coefficientBits) }
        #expect(actual == matrix && terms.count == 4)
        var reads: Set<MNAVariable> = [], writes: Set<MNAVariable> = []
        try bound.visitContinuousEquationStructure(checkpoint: {}) { access, variable, row in
            #expect(axis[variable] == row)
            if access == .readCoordinate { reads.insert(variable) }
            if access == .writeStaticResidual { writes.insert(variable) }
            #expect(access != .writeCharge)
        }
        #expect(reads == Set(axis.keys) && writes == Set(axis.keys))
        enum Stop: Error { case cancelled }
        #expect(throws: Stop.self) {
            try bound.visitContinuousEquationLinearLaw(checkpoint: { throw Stop.cancelled }) { _ in Issue.record("Visited after cancellation") }
        }
        #expect(throws: Stop.self) {
            try bound.visitContinuousEquationStructure(checkpoint: {}) { _, _, _ in throw Stop.cancelled }
        }
    }

    @Test func unsupportedZeroProfilesAndDerivedUnderflowDoNotEnterTheShortRoute() throws {
        for extra in ["ac", "temp", "dtemp", "scale", "m", "tc1", "kf", "unknown"] {
            #expect(throws: DeviceBindingError.self) { _ = try bind(instance(["r": .real(0), extra: .real(0)])) }
        }
        #expect(throws: DeviceBindingError.self) { _ = try bind(instance(["r": .real(0), "resistance": .real(1)])) }
        #expect(throws: DeviceBindingError.self) {
            _ = try bind(instance(model: .init(name: "model", typeName: "resistor", parameters: ["r": .real(1)])))
        }
        for value in [-1.0, Double.infinity, Double.nan, Double.leastNonzeroMagnitude] {
            #expect(throws: DeviceBindingError.self) { _ = try bind(instance(["r": .real(value)])) }
        }
        #expect(throws: DeviceBindingError.self) {
            _ = try bind(instance(["r": .real(Double.leastNormalMagnitude), "scale": .real(Double.leastNormalMagnitude)]))
        }
        let positive = try bind(instance(["r": .real(8)], branches: []))
        #expect(positive is BoundResistor)
    }

    @Test func incompleteCSRRefusesBeforeBranchClaimAndSameContextCanRetry() throws {
        let complete = Mutex(false)
        let resolver: @Sendable (Int, Int) -> Int? = { row, column in
            if complete.withLock({ $0 }) || (row == 0 && column == 2) { return row * 3 + column }
            return nil
        }
        var context = BindingContext(variableMap: axis, matrixDimension: 3, stampIndexResolver: resolver)
        #expect(throws: DeviceBindingError.self) {
            _ = try ResistorDescriptor().bind(instance: instance(), context: &context)
        }
        complete.withLock { $0 = true }
        let retried = try ResistorDescriptor().bind(instance: instance(), context: &context)
        #expect(try stamp(retried, csr: true).0 == matrix)
        for missing in [(0, 2), (2, 0), (1, 2), (2, 1)] {
            let partial: @Sendable (Int, Int) -> Int? = { row, column in
                row == missing.0 && column == missing.1 ? nil : row * 3 + column
            }
            var incomplete = BindingContext(variableMap: axis, matrixDimension: 3, stampIndexResolver: partial)
            #expect(throws: DeviceBindingError.self) {
                _ = try ResistorDescriptor().bind(instance: instance(), context: &incomplete)
            }
        }
        let grounded = try bind(instance(grounded: true), csr: true)
        #expect(try stamp(grounded, csr: true).0 == [0, 0, 1, 0, 0, 0, 1, 0, 0])
    }

    @Test func branchAdmissionIsExplicitUniqueAndDoesNotMutateOnProfileFailure() throws {
        #expect(throws: DeviceBindingError.self) { _ = try bind(instance(branches: [])) }
        #expect(throws: DeviceBindingError.self) { _ = try bind(instance(branches: [Branch(id: 99)])) }
        #expect(throws: DeviceBindingError.self) { _ = try bind(instance(branches: [branch, branch])) }
        var context = BindingContext(variableMap: axis, matrixDimension: 3)
        #expect(throws: DeviceBindingError.self) {
            _ = try ResistorDescriptor().bind(instance: instance(["r": .real(0), "unknown": .real(0)]), context: &context)
        }
        _ = try ResistorDescriptor().bind(instance: instance(), context: &context)
        #expect(throws: DeviceBindingError.self) {
            _ = try ResistorDescriptor().bind(instance: instance(), context: &context)
        }
        let bound = try #require(bind(instance()) as? BoundIdealShortResistor)
        #expect(throws: (any Error).self) {
            try bound.accumulatePhysicalResidual(state: state([1, 1, .nan])) { _, _ in }
        }
    }
}
