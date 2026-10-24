import Testing
import Synchronization
import CoreSpiceCompile
import CoreSpiceDevices
import CoreSpiceIR
import CoreSpiceEvent
@testable import CoreSpiceAnalysis

@Suite(.timeLimit(.minutes(1)))
struct PreparedTransientExecutionTests {
    @Test
    func orderedPreparedStampsMatchRawDispatchAndKeepFreshArguments() throws {
        let fixture = try makeCircuit()
        let log = PreparedCallLog()
        let devices = fixture.devices.map { RecordingPreparedDevice(original: $0, log: log) }
        let circuit = try PreparedCircuit(plan: fixture.plan, devices: devices)
        let control = PreparedTableControl()
        let execution = try PreparedTransientExecution(circuit: circuit, control: control)
        #expect(log.values.isEmpty)
        let discovery = control.work
        #expect(discovery == devices.count)
        var matrix = SparseMatrix(structure: fixture.plan.matrixStructure)
        var rhs = [Double](repeating: 0, count: fixture.plan.topology.dimension)
        var stamper = MatrixStamper(variableMap: fixture.plan.topology.variableMap,
            stampMatrix: { matrix.addValue(row: $0, col: $1, value: $2) },
            stampRHS: { rhs[$0] += $1 }, stampValue: { matrix.addValueDirect(at: $0, value: $1) })
        let state = SolutionState(variables: [Double](repeating: 0.5, count: fixture.plan.topology.dimension),
            variableMap: fixture.plan.topology.variableMap)
        for time in [1.0, 2.0] {
            try execution.stampTransient(into: &stamper, state: state,
                opticalState: OpticalState(nodeCount: 0),
                integration: IntegrationState(method: .backwardEuler, timeStep: 1, currentTime: time))
        }
        #expect(log.values == devices.map { "stamp:\($0.instance.name):1.0" }
            + devices.map { "stamp:\($0.instance.name):2.0" })
        var rawMatrix = SparseMatrix(structure: fixture.plan.matrixStructure)
        var rawRHS = [Double](repeating: 0, count: fixture.plan.topology.dimension)
        var rawStamper = MatrixStamper(variableMap: fixture.plan.topology.variableMap,
            stampMatrix: { rawMatrix.addValue(row: $0, col: $1, value: $2) },
            stampRHS: { rawRHS[$0] += $1 }, stampValue: { rawMatrix.addValueDirect(at: $0, value: $1) })
        for time in [1.0, 2.0] {
            for device in devices {
                try device.stampTransient(into: &rawStamper, state: state,
                    integration: IntegrationState(method: .backwardEuler, timeStep: 1, currentTime: time))
            }
        }
        #expect(matrix.values == rawMatrix.values)
        #expect(rhs == rawRHS)
        #expect(control.work == discovery)
        #expect(execution.entries.map(\.ordinal) == Array(devices.indices))
        #expect(execution.entries.allSatisfy { $0.session != nil && $0.commit != nil })
        #expect(execution.entries.allSatisfy { $0.residual == nil && $0.enclosure == nil })
    }

    @Test
    func refusalPrecedesSessionsAndDoesNotPublishTables() throws {
        let fixture = try makeCircuit()
        let log = PreparedCallLog()
        let devices = fixture.devices.map { RecordingPreparedDevice(original: $0, log: log) }
        let circuit = try PreparedCircuit(plan: fixture.plan, devices: devices)
        #expect(throws: PreparedTableFailure.capacity) {
            _ = try PreparedTransientExecution(circuit: circuit, control: PreparedTableControl(refuseStorage: true))
        }
        #expect(throws: PreparedTableFailure.work) {
            _ = try PreparedTransientExecution(circuit: circuit, control: PreparedTableControl(refuseWork: true))
        }
        #expect(log.values.isEmpty)
    }

    @Test
    func copiedPreparedCapacitorRetainsOneActualSessionOwner() throws {
        var netlist = Netlist()
        try netlist.addInstance(name: "C1", typeName: "capacitor", nodes: ["out", "0"], parameters: ["c": .real(1e-6)])
        let plan = try StandardCompiler().compile(ir: netlist.build())
        let circuit = try StandardCircuitDeviceBinding().bind(plan: plan, instances: plan.ir.instances)
        let first = try PreparedTransientExecution(circuit: circuit, control: PreparedTableControl())
        let copied = first
        let session = try #require(first.entries.first?.session)
        let copiedSession = try #require(copied.entries.first?.session)
        let state = SolutionState(variables: [0.5], variableMap: plan.topology.variableMap)
        try session.beginTransientSession(initialState: state)
        #expect(throws: DeviceBindingError.self) { try copiedSession.beginTransientSession(initialState: state) }
        session.endTransientSession()
        try copiedSession.beginTransientSession(initialState: state)
        copiedSession.endTransientSession()
    }

    @Test
    func partialCommitFailurePublishesNoStepAndCleansAcquiredSessionsInReverseOrder() async throws {
        let fixture = try makeCircuit()
        let log = PreparedCallLog()
        let devices = fixture.devices.enumerated().map {
            RecordingPreparedDevice(original: $0.element, log: log, failCommit: $0.offset == 1)
        }
        let analysis = TransientAnalysis(config: TransientConfig(stopTime: 1, executionLimits: .validationFixture,
            maxTimeStep: 1, initialTimeStep: 1, useInitialConditions: true),
            onStepAccepted: { _, _ in log.record("published") })
        await #expect(throws: PreparedTableFailure.commit) {
            _ = try await analysis.run(plan: fixture.plan, devices: devices, solver: SparseLUSolver(),
                observer: nil, cancellation: CancellationToken())
        }
        #expect(!log.values.contains("published"))
        #expect(log.values.filter { $0.hasPrefix("commit:") } == devices.map { "commit:\($0.instance.name)" })
        #expect(log.values.suffix(2) == devices.reversed().map { "end:\($0.instance.name)" })
    }

    private func makeCircuit() throws -> PreparedCircuit {
        var netlist = Netlist()
        try netlist.addInstance(name: "R1", typeName: "resistor", nodes: ["out", "0"], parameters: ["r": .real(1)])
        try netlist.addInstance(name: "I1", typeName: "isource", nodes: ["0", "out"], parameters: ["i": .real(1)])
        let plan = try StandardCompiler().compile(ir: netlist.build())
        return try StandardCircuitDeviceBinding().bind(plan: plan, instances: plan.ir.instances)
    }
}

private enum PreparedTableFailure: Error, Equatable { case capacity, work, commit }

private final class PreparedTableControl: NumericalStateValidationControlling {
    private let units = Mutex(0)
    private let refuseStorage: Bool
    private let refuseWork: Bool
    var work: Int { units.withLock { $0 } }
    init(refuseStorage: Bool = false, refuseWork: Bool = false) {
        self.refuseStorage = refuseStorage
        self.refuseWork = refuseWork
    }
    func checkpoint(workUnits: Int) throws {
        if refuseWork && workUnits > 0 { throw PreparedTableFailure.work }
        units.withLock { $0 += workUnits }
    }
    func reserveStorage(byteCount: Int) throws -> any Sendable {
        if refuseStorage { throw PreparedTableFailure.capacity }
        return byteCount
    }
}

private final class PreparedCallLog: Sendable {
    private let calls = Mutex<[String]>([])
    var values: [String] { calls.withLock { $0 } }
    func record(_ value: String) { calls.withLock { $0.append(value) } }
}

private struct RecordingPreparedDevice: TransientSessionDevice {
    let original: any BoundDevice
    let log: PreparedCallLog
    var failCommit = false
    var instance: Instance { original.instance }
    func stampDC(into stamper: inout MatrixStamper, state: SolutionState) throws {
        try original.stampDC(into: &stamper, state: state)
    }
    func stampAC(into stamper: inout ComplexMatrixStamper, state: SolutionState, omega: Double) throws {
        try original.stampAC(into: &stamper, state: state, omega: omega)
    }
    func stampTransient(into stamper: inout MatrixStamper, state: SolutionState, integration: IntegrationState) throws {
        log.record("stamp:\(instance.name):\(integration.currentTime)")
        try original.stampTransient(into: &stamper, state: state, integration: integration)
    }
    func checkConvergence(state: SolutionState, previousState: SolutionState) -> ConvergenceResult {
        original.checkConvergence(state: state, previousState: previousState)
    }
    func beginTransientSession(initialState: SolutionState) throws { log.record("begin:\(instance.name)") }
    func endTransientSession() { log.record("end:\(instance.name)") }
    func commitTransientStep(state: SolutionState, integration: IntegrationState) throws {
        log.record("commit:\(instance.name)")
        if failCommit { throw PreparedTableFailure.commit }
    }
}
