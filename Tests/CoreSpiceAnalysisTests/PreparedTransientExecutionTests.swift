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
        #expect(discovery == 2 * devices.count)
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

    @Test
    func exactTableStorageIsAdmittedBeforeInitializationAndSharedUntilLastRelease() throws {
        let capacity = 4746
        let bytes = try PreparedExecutionTable<Int>.retainedByteCount(capacity: capacity)
        let control = PreparedTableControl(maximumBytes: bytes)
        var table: PreparedExecutionTable<Int>? = try .init(capacity: capacity, control: control) { output in
            #expect(control.liveBytes == bytes)
            for index in 0..<capacity { output.append(index) }
        }
        #expect(table?.capacity == capacity && table?.count == capacity)
        #expect(control.reservationCount == 1 && control.peakBytes == bytes)
        var retained = table
        table = nil
        #expect(retained?.last == capacity - 1 && control.liveBytes == bytes)
        withExtendedLifetime(retained) {}
        retained = nil
        #expect(control.liveBytes == 0)

        let refused = PreparedTableControl(maximumBytes: bytes - 1)
        #expect(throws: PreparedTableFailure.capacity) {
            _ = try PreparedExecutionTable<Int>(capacity: capacity, control: refused) { _ in
                Issue.record("Rejected capacity reached initialization")
            }
        }
        #expect(refused.liveBytes == 0 && refused.reservationCount == 0)

        let log = PreparedCallLog()
        var elements: PreparedExecutionTable<PreparedElement>? = try .init(capacity: 2, control: control) { output in
            output.append(PreparedElement(index: 0, log: log, control: control))
            output.append(PreparedElement(index: 1, log: log, control: control))
        }
        var retainedElements = elements
        elements = nil
        #expect(log.values.isEmpty)
        withExtendedLifetime(retainedElements) {}
        retainedElements = nil
        #expect(log.values.sorted() == ["release:0:admitted:true", "release:1:admitted:true"])
        #expect(control.liveBytes == 0)
    }

    @Test
    func partiallyInitializedTableReleasesOnlyInitializedElementsAndReservation() throws {
        let log = PreparedCallLog(), control = PreparedTableControl()
        #expect(throws: PreparedTableFailure.work) {
            _ = try PreparedExecutionTable<PreparedElement>(capacity: 3, control: control) { output in
                output.append(PreparedElement(index: 0, log: log, control: control))
                output.append(PreparedElement(index: 1, log: log, control: control))
                throw PreparedTableFailure.work
            }
        }
        #expect(log.values.sorted() == ["release:0:admitted:true", "release:1:admitted:true"])
        #expect(control.liveBytes == 0 && control.reservationCount == 1)
    }

    @Test
    func actualLargePreparedTablesKeepExactCapacityWithinPriorAdmission() throws {
        let count = 4746
        let circuit = try makeResistorCircuit(deviceCount: count)
        let entryBytes = try PreparedExecutionTable<PreparedTransientExecution.Entry>.retainedByteCount(capacity: count)
        let bytes = try entryBytes
            + PreparedExecutionTable<any VoltageLimitingDevice>.retainedByteCount(capacity: count)
            + PreparedExecutionTable<PreparedTransientExecution.OpticalEntry>.retainedByteCount(capacity: 0)
        let control = PreparedTableControl(maximumBytes: bytes)
        var execution: PreparedTransientExecution? = try .init(circuit: circuit, control: control)
        #expect(execution?.entries.capacity == count && execution?.entries.count == count)
        #expect(execution?.voltageLimiters.capacity == count && execution?.voltageLimiters.count == 0)
        #expect(execution?.opticalEntries.capacity == 0)
        #expect(control.peakBytes == bytes && control.liveBytes == bytes)
        var extracted = execution?.entries
        execution = nil
        #expect(extracted?.last?.ordinal == count - 1 && control.liveBytes == entryBytes)
        withExtendedLifetime(extracted) {}
        extracted = nil
        #expect(control.liveBytes == 0)
        let refused = PreparedTableControl(maximumBytes: bytes - 1)
        #expect(throws: PreparedTableFailure.capacity) {
            _ = try PreparedTransientExecution(circuit: circuit, control: refused)
        }
        #expect(refused.liveBytes == 0)
    }

    @Test
    func failedBeginCleansOnlySuccessfulPrefixAcrossNilSessionEntries() async throws {
        let circuit = try makeResistorCircuit(deviceCount: 5)
        let log = PreparedCallLog()
        let devices: [any BoundDevice] = circuit.devices.enumerated().map { ordinal, device in
            if ordinal == 1 { return device }
            return RecordingPreparedDevice(original: device, log: log, failBegin: ordinal == 3)
        }
        let analysis = TransientAnalysis(config: TransientConfig(stopTime: 1, executionLimits: .validationFixture,
            maxTimeStep: 1, initialTimeStep: 1, useInitialConditions: true))
        await #expect(throws: PreparedTableFailure.begin) {
            _ = try await analysis.run(plan: circuit.plan, devices: devices, solver: SparseLUSolver(),
                observer: nil, cancellation: CancellationToken())
        }
        #expect(log.values == ["begin:R1", "begin:R3", "begin:R4", "end:R3", "end:R1"])
    }

    @Test
    func successfulCleanupPrecedesFinalizerAndIsNotRepeatedAfterReturnOrThrow() async throws {
        let circuit = try makeResistorCircuit(deviceCount: 3)
        for shouldFail in [false, true] {
            let log = PreparedCallLog()
            let devices: [any BoundDevice] = circuit.devices.enumerated().map { ordinal, device in
                if ordinal == 1 { return device }
                return RecordingPreparedDevice(original: device, log: log)
            }
            let analysis = TransientAnalysis(config: TransientConfig(stopTime: 1, executionLimits: .validationFixture,
                maxTimeStep: 1, initialTimeStep: 1, useInitialConditions: true),
                completionFinalizer: PreparedFinalizer(log: log, shouldFail: shouldFail))
            do {
                let result = try await analysis.run(plan: circuit.plan, devices: devices, solver: SparseLUSolver(),
                    observer: nil, cancellation: CancellationToken())
                #expect(!shouldFail && result.timePoints == [0, 1])
            } catch let failure as PreparedTableFailure {
                #expect(shouldFail && failure == .finalizer)
            }
            let terminalCalls = log.values.filter { $0.hasPrefix("end:") || $0 == "finalize" }
            #expect(terminalCalls == ["end:R3", "end:R1", "finalize"])
        }
    }

    @Test
    func borrowedTraversalPreservesOrderThrowPrefixAndDeliberateRetention() throws {
        let log = PreparedCallLog(), control = PreparedTableControl()
        var table: PreparedExecutionTable<PreparedElement>? = try .init(capacity: 3, control: control) { output in
            for index in 0..<3 { output.append(PreparedElement(index: index, log: log, control: control)) }
        }
        var visited: [Int] = []
        #expect(throws: PreparedTableFailure.work) {
            try table!.forEachBorrowing { element in
                visited.append(element.index)
                if element.index == 1 { throw PreparedTableFailure.work }
            }
        }
        #expect(visited == [0, 1])
        var extracted = table!.withElement(at: 2) { copy $0 }
        table = nil
        #expect(log.values.sorted() == ["release:0:admitted:true", "release:1:admitted:true"])
        // An element copy is independent of table storage; an extracted table retains its lease.
        #expect(control.liveBytes == 0 && extracted.index == 2)
        withExtendedLifetime(extracted) {}
        extracted = PreparedElement(index: 3, log: log)
        #expect(log.values.contains("release:2:admitted:false"))
    }

    @Test
    func compactSourcesPreserveDCModeScaleAndFreshTransientWaveform() throws {
        let circuit = try makeSourceCircuit()
        let execution = try PreparedTransientExecution(circuit: circuit, control: PreparedTableControl())
        #expect(MemoryLayout<PreparedTransientExecution.Stamp>.stride <= 48)
        #expect(MemoryLayout<PreparedTransientExecution.Entry>.stride <= 512)
        let state = SolutionState(variables: [Double](repeating: 0, count: circuit.plan.topology.dimension),
            variableMap: circuit.plan.topology.variableMap)
        for mode in [IndependentSourceDCMode.operatingPoint, .transientInitialization] {
            for scale in [0.25, 1.0] {
                let prepared = try stamped(circuit: circuit) { stamper in
                    try execution.entries.forEachBorrowing { entry in
                        try entry.stamp.stampDC(into: &stamper, state: state,
                            opticalState: OpticalState(nodeCount: 0), sourceScale: scale, sourceMode: mode)
                    }
                }
                let raw = try stamped(circuit: circuit) { stamper in
                    for device in circuit.devices {
                        if let source = device as? BoundVoltageSource {
                            source.stampDC(into: &stamper, state: state, sourceScale: scale, mode: mode)
                        } else if let source = device as? BoundCurrentSource {
                            source.stampDC(into: &stamper, state: state, sourceScale: scale, mode: mode)
                        } else { try device.stampDC(into: &stamper, state: state) }
                    }
                }
                #expect(prepared.0 == raw.0 && prepared.1 == raw.1)
                let voltage = mode == .operatingPoint ? 10.0 : 2.0
                let current = mode == .operatingPoint ? 7.0 : 0.005
                #expect(prepared.1.contains(voltage * scale) && prepared.1.contains(current * scale))
            }
        }
        for time in [0.0, 0.5, 1.0] {
            let integration = IntegrationState(method: .backwardEuler, timeStep: 0.5, currentTime: time)
            let prepared = try stamped(circuit: circuit) {
                try execution.stampTransient(into: &$0, state: state,
                    opticalState: OpticalState(nodeCount: 0), integration: integration)
            }
            let raw = try stamped(circuit: circuit) { stamper in
                for device in circuit.devices { try device.stampTransient(into: &stamper, state: state, integration: integration) }
            }
            #expect(prepared.0 == raw.0 && prepared.1 == raw.1)
            #expect(prepared.1.contains(2 + 2 * time))
        }
    }

    @Test
    func sourceOwnersArePriorAdmittedUnwindPartiallyAndSurviveExtractedEntry() throws {
        let circuit = try makeSourceCircuit()
        let tableBytes = try PreparedExecutionTable<PreparedTransientExecution.Entry>.retainedByteCount(capacity: 3)
        let voltageBytes = try PreparedSourceReference<BoundVoltageSource>.retainedByteCount()
        let currentBytes = try PreparedSourceReference<BoundCurrentSource>.retainedByteCount()
        let refused = PreparedTableControl(maximumBytes: tableBytes + voltageBytes + currentBytes - 1)
        #expect(throws: PreparedTableFailure.capacity) {
            _ = try PreparedTransientExecution(circuit: circuit, control: refused)
        }
        #expect(refused.reservationCount == 2 && refused.liveBytes == 0)
        let control = PreparedTableControl()
        do {
            var execution: PreparedTransientExecution? = try .init(circuit: circuit, control: control)
            let expected = try tableBytes + voltageBytes + currentBytes
                + PreparedExecutionTable<any VoltageLimitingDevice>.retainedByteCount(capacity: 3)
                + PreparedExecutionTable<PreparedTransientExecution.OpticalEntry>.retainedByteCount(capacity: 0)
            #expect(control.liveBytes == expected && control.peakBytes == expected)
            var extracted: PreparedTransientExecution.Entry? = execution?.entries[0]
            execution = nil
            #expect(control.liveBytes == voltageBytes)
            if case .voltageSource(let reference) = extracted?.stamp {
                #expect(reference.source.instance.name == circuit.devices[0].instance.name)
                #expect(reference.source.instance.nodes == circuit.devices[0].instance.nodes)
            } else { Issue.record("Expected original voltage source reference") }
            withExtendedLifetime(extracted) {}
            extracted = nil
        }
        #expect(control.liveBytes == 0)
        let log = PreparedCallLog()
        var observed: PreparedSourceReference<ObservedPreparedSource>? = try .retaining(
            ObservedPreparedSource(original: circuit.devices[2],
                element: PreparedElement(index: 0, log: log, control: control)), control: control)
        withExtendedLifetime(observed) {}
        observed = nil
        #expect(log.values == ["release:0:admitted:true"] && control.liveBytes == 0)
    }

    @Test
    func emitterPrecedenceAndOpticalStampUseFreshArgumentsInOriginalOrder() throws {
        let fixture = try makeResistorCircuit(deviceCount: 2), log = PreparedCallLog()
        let devices = fixture.devices.map { RecordingPreparedOpticalDevice(instance: $0.instance, log: log) }
        let circuit = try PreparedCircuit(plan: fixture.plan, devices: devices)
        let execution = try PreparedTransientExecution(circuit: circuit, control: PreparedTableControl())
        execution.entries.forEachBorrowing { entry in
            guard case .emitter = entry.optical, case .optical = entry.stamp else {
                Issue.record("Emitter and optical stamp precedence changed"); return
            }
        }
        let state = SolutionState(variables: [0], variableMap: circuit.plan.topology.variableMap)
        for time in [1.0, 2.0] {
            _ = try stamped(circuit: circuit) {
                try execution.stampTransient(into: &$0, state: state, opticalState: OpticalState(nodeCount: 1),
                    integration: IntegrationState(method: .backwardEuler, timeStep: 1, currentTime: time))
            }
        }
        #expect(log.values == ["optical:R1:1.0", "optical:R2:1.0", "optical:R1:2.0", "optical:R2:2.0"])
    }

    private func stamped(circuit: PreparedCircuit, body: (inout MatrixStamper) throws -> Void) throws -> ([Double], [Double]) {
        var matrix = SparseMatrix(structure: circuit.plan.matrixStructure)
        var rhs = [Double](repeating: 0, count: circuit.plan.topology.dimension)
        var stamper = MatrixStamper(variableMap: circuit.plan.topology.variableMap,
            stampMatrix: { matrix.addValue(row: $0, col: $1, value: $2) },
            stampRHS: { rhs[$0] += $1 }, stampValue: { matrix.addValueDirect(at: $0, value: $1) })
        try body(&stamper)
        return (matrix.values, rhs)
    }

    private func makeSourceCircuit() throws -> PreparedCircuit {
        var netlist = Netlist()
        _ = netlist.branch()
        try netlist.addInstance(name: "V1", typeName: "vsource", nodes: ["drive", "0"],
            parameters: ["v": .real(10), "pwl": .realVector([0, 2, 1, 4])])
        try netlist.addInstance(name: "I1", typeName: "isource", nodes: ["0", "out"],
            parameters: ["i": .real(7), "pwl": .realVector([0, 0.005, 1, 0.01])])
        try netlist.addInstance(name: "R1", typeName: "resistor", nodes: ["out", "0"], parameters: ["r": .real(1000)])
        let plan = try StandardCompiler().compile(ir: netlist.build())
        return try StandardCircuitDeviceBinding().bind(plan: plan, instances: plan.ir.instances)
    }

    private func makeResistorCircuit(deviceCount: Int) throws -> PreparedCircuit {
        var netlist = Netlist()
        for index in 0..<deviceCount {
            try netlist.addInstance(name: "R\(index + 1)", typeName: "resistor", nodes: ["out", "0"],
                parameters: ["r": .real(1)])
        }
        let plan = try StandardCompiler().compile(ir: netlist.build())
        return try StandardCircuitDeviceBinding().bind(plan: plan, instances: plan.ir.instances)
    }

    private func makeCircuit() throws -> PreparedCircuit {
        var netlist = Netlist()
        try netlist.addInstance(name: "R1", typeName: "resistor", nodes: ["out", "0"], parameters: ["r": .real(1)])
        try netlist.addInstance(name: "I1", typeName: "isource", nodes: ["0", "out"], parameters: ["i": .real(1)])
        let plan = try StandardCompiler().compile(ir: netlist.build())
        return try StandardCircuitDeviceBinding().bind(plan: plan, instances: plan.ir.instances)
    }
}

private enum PreparedTableFailure: Error, Equatable { case capacity, work, commit, begin, finalizer }

private struct PreparedFinalizer: AnalysisCompletionFinalizing {
    let log: PreparedCallLog
    let shouldFail: Bool
    func finalizeCompletion() throws {
        log.record("finalize")
        if shouldFail { throw PreparedTableFailure.finalizer }
    }
}

private final class PreparedTableControl: NumericalStateValidationControlling {
    private struct State { var work = 0; var liveBytes = 0; var peakBytes = 0; var reservations = 0 }
    private let state = Mutex(State())
    private let refuseStorage: Bool
    private let refuseWork: Bool
    private let maximumBytes: Int
    var work: Int { state.withLock { $0.work } }
    var liveBytes: Int { state.withLock { $0.liveBytes } }
    var peakBytes: Int { state.withLock { $0.peakBytes } }
    var reservationCount: Int { state.withLock { $0.reservations } }
    init(refuseStorage: Bool = false, refuseWork: Bool = false, maximumBytes: Int = .max) {
        self.refuseStorage = refuseStorage
        self.refuseWork = refuseWork
        self.maximumBytes = maximumBytes
    }
    func checkpoint(workUnits: Int) throws {
        if refuseWork && workUnits > 0 { throw PreparedTableFailure.work }
        state.withLock { $0.work += workUnits }
    }
    func reserveStorage(byteCount: Int) throws -> any Sendable {
        try state.withLock {
            guard !refuseStorage, byteCount <= maximumBytes - $0.liveBytes else { throw PreparedTableFailure.capacity }
            $0.liveBytes += byteCount
            $0.peakBytes = max($0.peakBytes, $0.liveBytes)
            $0.reservations += 1
        }
        return Lease(owner: self, bytes: byteCount)
    }
    private final class Lease: Sendable {
        let owner: PreparedTableControl
        let bytes: Int
        init(owner: PreparedTableControl, bytes: Int) { self.owner = owner; self.bytes = bytes }
        deinit { owner.state.withLock { $0.liveBytes -= bytes } }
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
    var failBegin = false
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
    func beginTransientSession(initialState: SolutionState) throws {
        log.record("begin:\(instance.name)")
        if failBegin { throw PreparedTableFailure.begin }
    }
    func endTransientSession() { log.record("end:\(instance.name)") }
    func commitTransientStep(state: SolutionState, integration: IntegrationState) throws {
        log.record("commit:\(instance.name)")
        if failCommit { throw PreparedTableFailure.commit }
    }
}

private final class PreparedElement: Sendable {
    let index: Int
    let log: PreparedCallLog
    let control: PreparedTableControl?
    init(index: Int, log: PreparedCallLog, control: PreparedTableControl? = nil) {
        self.index = index; self.log = log; self.control = control
    }
    deinit {
        if let control { log.record("release:\(index):admitted:\(control.liveBytes > 0)") }
        else { log.record("release:\(index)") }
    }
}

private struct RecordingPreparedOpticalDevice: OpticalEmitter, OpticalDevice {
    let instance: Instance
    let log: PreparedCallLog
    var opticalInputNodes: [OpticalNode] { [] }
    var opticalOutputNodes: [OpticalNode] { [] }
    func computeOpticalOutputWithSensitivity(electricalState: SolutionState, opticalState: OpticalState)
        -> (signals: [OpticalNode: OpticalSignal], sensitivities: [(opticalNodeID: Int, electricalVarIndex: Int, dPdV: Double)]) { ([:], []) }
    func propagate(inputs: [OpticalNode: OpticalSignal]) -> [OpticalNode: OpticalSignal] { [:] }
    func transferCoefficients() -> [OpticalTransferEntry] { [] }
    func stampDC(into stamper: inout MatrixStamper, state: SolutionState) { log.record("wrong-electrical") }
    func stampAC(into stamper: inout ComplexMatrixStamper, state: SolutionState, omega: Double) {}
    func stampTransient(into stamper: inout MatrixStamper, state: SolutionState, integration: IntegrationState) {
        log.record("wrong-electrical")
    }
    func checkConvergence(state: SolutionState, previousState: SolutionState) -> ConvergenceResult { .converged }
    func stampDC(into stamper: inout MatrixStamper, state: SolutionState, opticalState: OpticalState) {}
    func stampAC(into stamper: inout ComplexMatrixStamper, state: SolutionState, opticalState: OpticalState, omega: Double) {}
    func stampTransient(into stamper: inout MatrixStamper, state: SolutionState, opticalState: OpticalState, integration: IntegrationState) {
        log.record("optical:\(instance.name):\(integration.currentTime)")
    }
    func checkConvergence(state: SolutionState, previousState: SolutionState, opticalState: OpticalState,
        previousOpticalState: OpticalState) -> ConvergenceResult { .converged }
}

private struct ObservedPreparedSource: BoundDevice {
    let original: any BoundDevice
    let element: PreparedElement
    var instance: Instance { original.instance }
    func stampDC(into stamper: inout MatrixStamper, state: SolutionState) throws {
        try original.stampDC(into: &stamper, state: state)
    }
    func stampAC(into stamper: inout ComplexMatrixStamper, state: SolutionState, omega: Double) throws {
        try original.stampAC(into: &stamper, state: state, omega: omega)
    }
    func stampTransient(into stamper: inout MatrixStamper, state: SolutionState, integration: IntegrationState) throws {
        try original.stampTransient(into: &stamper, state: state, integration: integration)
    }
    func checkConvergence(state: SolutionState, previousState: SolutionState) -> ConvergenceResult { .converged }
}
