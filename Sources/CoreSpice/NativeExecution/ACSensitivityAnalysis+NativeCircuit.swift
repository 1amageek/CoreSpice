import CoreSpiceAnalysis
import CoreSpiceDevices
import CoreSpiceEvent

extension ACSensitivityAnalysis {
    public func run(circuit: consuming PreparedNativeCircuit, solver: any LinearSolver,
                    observer: EventDispatcher?, cancellation: CancellationToken)
        async throws -> NativeCircuitRun<ACSensitivityResult> {
        let (record, devices) = circuit.takeState()
        if let instance = record.plan.ir.instances.first(where: { $0.mos != nil }) {
            throw AnalysisError.requiresFreshMOSResolution(instance: instance.name)
        }
        do {
            let points = try NativeCircuitExecution.frequencyPointCount(sweep)
            let reservation = try await NativeCircuitExecution.admit(record, capabilities: [.dc, .ac], points: points, cancellation: cancellation, observer: observer, analysis: .sens,
                additionalRetainedBytes: NativeDiodeSensitivityBinding.capacities(record).retained)
            return try await withTaskCancellationHandler {
                let budget = try NativeCircuitExecution.budget(record)
                let scratch = try NativeDiodeSensitivityBinding.reserve(record: record, storage: reservation)
                defer { withExtendedLifetime(scratch) {} }
                var analysis = ACSensitivityAnalysis(outputPositiveNode: outputPositiveNode, outputReferenceNode: outputReferenceNode,
                    sweep: sweep, dcConfig: dcConfig, perturbationFraction: perturbationFraction,
                    minimumPerturbation: minimumPerturbation,
                    deviceBinding: try NativeDiodeSensitivityBinding.binding(deviceBinding, record: record, capabilities: [.dc, .ac]))
                analysis.executionBudget = budget
                analysis.resultStorage = reservation
                let result = try await analysis.run(plan: record.plan, devices: devices, solver: solver,
                    observer: observer, cancellation: cancellation)
                try NativeCircuitExecution.check(cancellation)
                return NativeCircuitRun(result: result, phases: [.init(record: record,
                    instances: record.plan.ir.instances, analysis: "sens-ac", completedPointCount: points, reservation: reservation,
                    diodePerturbationReceipts: result.sensitivities.compactMap(\.diodePreparation))], reservation: reservation, statistics: budget.statistics)
            } onCancel: { cancellation.cancel() }
        } catch { throw NativeCircuitExecution.failure(error, closing: record) }
    }
}
