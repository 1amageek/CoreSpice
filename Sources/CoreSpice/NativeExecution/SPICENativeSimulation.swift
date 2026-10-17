import CircuiteFoundation
import CoreSpiceIO
import CoreSpiceIR
import CoreSpiceCompile
import CoreSpiceDevices
import CoreSpiceMOSContracts
import CoreSpiceAnalysis
import CoreSpiceEvent
import CoreSpiceWaveform
import CoreSpiceOSDI

public struct SPICENativeSimulation: SPICENativePreparing, SPICENativeExecuting {
    public init() {}
    public func prepare(_ input: PreparedSPICESimulation, limits: SPICENativeExecutionLimits)
        throws(SPICENativePreparationError) -> PreparedNativeSPICESimulation {
        do { return try checkedPrepare(input, limits: limits) }
        catch let error as SPICENativePreparationError { throw error }
        catch { throw .resource(error) }
    }
    private func checkedPrepare(_ input: PreparedSPICESimulation, limits: SPICENativeExecutionLimits) throws -> PreparedNativeSPICESimulation {
        if input.circuit.instances.contains(where: { $0.mos != nil }) {
            try validateMOSConditions(input: input, limits: limits)
        }
        if input.circuit.instances.contains(where: { $0.diode != nil }) {
            try validateDiodeConditions(input: input, limits: limits)
        }
        let circuit = try NativeCircuitPreparer().prepare(ir: input.circuit,
            registry: .standard(),
            operatingConditions: input.configuration.options.operatingConditions(), limits: limits,
            numericalLimits: input.configuration.numericalLimits, resources: input.resources)
        return try finishPreparation(input, limits: limits, circuit: circuit)
    }
    public func prepare(_ input: PreparedSPICESimulation, limits: SPICENativeExecutionLimits,
                        osdi: SPICEOSDIRuntimeInputs) async throws(SPICENativePreparationError) -> PreparedNativeSPICESimulation {
        do {
            guard case .op = input.configuration.analysis else {
                throw SPICENativePreparationError.unsupportedCapability("OSDI supports the operating-point schedule only")
            }
            let circuit = try await NativeCircuitPreparer().prepare(ir: input.circuit, registry: .standard(),
                operatingConditions: input.configuration.options.operatingConditions(), limits: limits,
                numericalLimits: input.configuration.numericalLimits, resources: input.resources, osdi: osdi)
            return try finishPreparation(input, limits: limits, circuit: circuit)
        } catch let error as SPICENativePreparationError { throw error }
        catch { throw .resource(error) }
    }
    private func finishPreparation(_ input: PreparedSPICESimulation, limits: SPICENativeExecutionLimits,
                                   circuit: consuming PreparedNativeCircuit) throws -> PreparedNativeSPICESimulation {
        let common = circuit.record
        let plan = common.plan
        let resources = input.resources
        do {
        let identity = try SPICEPreparationEncoding.digest(domain: common.osdiPreparationRecords.isEmpty ? "CoreSpice.native-configuration.v2.diode" : "CoreSpice.native-configuration.v3.osdi",
            maximumBytes: input.maximumTransformBytes, resources: resources) { encoding in
            try encoding.field(input.configuration.identity.hexadecimalValue)
            try encoding.field(common.osdiPreparationRecords.isEmpty ? "CoreSpice.NativeCPU.op-dc-tran.v1" : "CoreSpice.NativeCPU.OSDI.op.v1")
            try encoding.field("CoreSpice.SparseLU.Accelerate.v1")
            try encoding.integer(UInt64(limits.maximumDeviceCount)); try encoding.integer(UInt64(limits.maximumMatrixDimension))
            try encoding.integer(limits.maximumAllocationBytes)
            try encodeDiodePolicy(limits, encoding: &encoding)
            if let osdi = common.osdiRuntimeInputs { try encodeOSDI(osdi, records: common.osdiPreparationRecords, encoding: &encoding) }
            for instance in plan.ir.instances {
                try encoding.field(instance.name); try encoding.field(instance.typeName)
                try encoding.field(instance.model?.name ?? "")
                if let declaration = instance.model?.declarationID,
                   let origin = input.netlist.models.first(where: { $0.origin?.declarationID == declaration })?.origin,
                   let source = input.sources.first(where: { $0.binding.key == origin.captureID }) {
                    try encoding.field(source.binding.reference.digest.hexadecimalValue)
                    try encoding.integer(origin.occurrenceID?.rawValue ?? 0)
                    try encoding.integer(origin.statementByteOffset ?? UInt64(origin.location.line))
                    try encoding.integer(UInt64(origin.ordinal))
                } else { try encoding.field("") }
            }
            for instance in plan.ir.instances {
                if case .prepared(let receipt) = instance.mos {
                    try encodeMOS(receipt, input: input, encoding: &encoding)
                }
                if case .prepared(let receipt) = instance.diode {
                    try encodeDiode(receipt, input: input, encoding: &encoding)
                }
            }
        }
        try resources.checkCancellation()
        let record = SPICENativeSimulationRecord(input: input, circuitPreparation: common,
            configurationIdentity: identity)
        return PreparedNativeSPICESimulation(record: record, circuit: circuit)
        } catch {
            if let lifetime = common.osdiLifetime {
                do { try lifetime.close() }
                catch let secondary { throw SPICENativePreparationError.osdiCleanup(.init(primary: error, secondary: secondary,
                    lifetime: lifetime, reservations: common.reservations)) }
            }
            throw error
        }
    }
    public func execute(_ prepared: consuming PreparedNativeSPICESimulation, cancellation: CancellationToken)
        async throws(SPICENativeExecutionError) -> SPICENativeSimulationOutput {
        let record = prepared.record.circuitPreparation
        do { return try await checkedExecute(prepared, cancellation: cancellation) }
        catch { throw NativeCircuitExecution.failure(error, closing: record) }
    }
    private func checkedExecute(_ prepared: consuming PreparedNativeSPICESimulation,
                                cancellation: CancellationToken) async throws -> SPICENativeSimulationOutput {
        try NativeCircuitExecution.check(cancellation)
        let record = prepared.record
        let input = record.input, plan = record.plan, config = input.configuration
        let circuit = prepared.takeCircuit()
        let solver = SparseLUSolver()
        var guesses: [Node: Double] = [:]; guesses.reserveCapacity(input.nodeSets.bindings.count)
        for binding in input.nodeSets.bindings { guesses[binding.node] = binding.voltage }
        let waveform: WaveformData
        let statistics: TransientExecutionStatistics
        let reservation: NativeExecutionStorage
        switch config.analysis {
        case .op:
            let run = try await DCAnalysis(config: config.options.convergence, nodeInitialGuess: guesses)
                .run(circuit: circuit, solver: solver, observer: nil, cancellation: cancellation)
            let thermal = Set(record.circuitPreparation.osdiVariableKinds.compactMap { variable, kind -> Node? in
                guard kind == .thermalPotential, case .nodeVoltage(let node) = variable else { return nil }; return node
            })
            let layout = try WaveformVariableLayout(validatingVariableMap: plan.topology.variableMap,
                topology: plan.topology.circuitTopology, temperatureRiseNodes: thermal)
            waveform = try WaveformData.from(dcResult: run.result, variableLayout: layout, title: "Operating Point")
            guard let actual = run.statistics else { throw SPICENativeExecutionError.invalidOutput }
            statistics = actual; reservation = run.reservation
        case .dc(let source, let values, _):
            let run = try await DCAnalysis(config: config.options.convergence, nodeInitialGuess: guesses)
                .runSweep(circuit: circuit, source: source, values: values, solver: solver,
                    observer: nil, cancellation: cancellation)
            waveform = WaveformData.from(sweepResult: run.result,
                topology: plan.topology.circuitTopology, title: "DC Sweep")
            guard let actual = run.statistics else { throw SPICENativeExecutionError.invalidOutput }
            statistics = actual; reservation = run.reservation
        case .transient(let transient):
            let run = try await TransientAnalysis(config: transient, convergenceConfig: config.options.convergence)
                .run(circuit: circuit, solver: solver, observer: nil, cancellation: cancellation)
            waveform = try WaveformData.from(transientResult: run.result, topology: plan.topology.circuitTopology, title: "Transient")
            guard let actual = run.statistics else { throw SPICENativeExecutionError.invalidOutput }
            statistics = actual; reservation = run.reservation
        }
        try NativeCircuitExecution.check(cancellation)
        guard waveform.pointCount > 0 else { throw SPICENativeExecutionError.invalidOutput }
        let pointCount: Int
        if case .dc(_, let values, _) = config.analysis { pointCount = values.count }
        else { pointCount = waveform.pointCount }
        var receipts: [SPICENativeModelReceipt] = []; receipts.reserveCapacity(plan.ir.instances.count)
        for instance in plan.ir.instances {
            try NativeCircuitExecution.check(cancellation)
            let selectedModelIdentifier: String?
            if let resolved = instance.diode?.resolved {
                selectedModelIdentifier = try input.lowered.compiled.modelName(for: resolved)
            } else if let resolved = instance.osdi?.resolved {
                selectedModelIdentifier = resolved.binding.modelName
            } else {
                selectedModelIdentifier = instance.model?.name
            }
            receipts.append(.init(instanceName: instance.name, deviceType: instance.typeName,
                model: instance.model, mosPreparation: {
                    if case .prepared(let receipt) = instance.mos { return receipt }
                    return nil
                }(), osdiPreparation: record.osdiPreparationRecords.first { $0.instanceName == instance.name }, diodePreparation: {
                    if case .prepared(let receipt) = instance.diode { return receipt }
                    return nil
                }(), selectedModelIdentifier: selectedModelIdentifier, completedPointCount: pointCount))
        }
        return SPICENativeSimulationOutput(prepared: record, waveform: waveform, executedModels: receipts,
                                           statistics: statistics, reservation: reservation)
    }
}
