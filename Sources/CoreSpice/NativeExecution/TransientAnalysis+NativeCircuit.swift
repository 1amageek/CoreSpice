import CoreSpiceAnalysis
import CoreSpiceDevices
import CoreSpiceEvent

extension TransientAnalysis {
    public func run(circuit: consuming PreparedNativeCircuit, solver: any LinearSolver,
                    observer: EventDispatcher?, cancellation: CancellationToken)
        async throws(SPICENativeExecutionError) -> NativeCircuitRun<TransientResult> {
        let (record, devices) = circuit.takeState()
        do {
            guard try config.requiredExecutionLimits() == record.numericalLimits else {
                throw SPICENativeExecutionError.unsupportedCapability("Transient numerical limits changed after preparation")
            }
            let reservation = try await NativeCircuitExecution.admit(record, capabilities: [.dc, .transient], points: 1, cancellation: cancellation, observer: observer, analysis: .tran, additionalRetainedBytes: NativeCircuitExecution.physicalValidationCapacity(record), allowOSDIOperatingPoint: true)
            return try await withTaskCancellationHandler {
                var analysis = self
                if record.osdiLifetime != nil {
                    let validator = try NativeCircuitExecution.physicalValidator(record: record, devices: devices,
                        config: convergenceConfig, cancellation: cancellation, prior: operatingPointValidator)
                    let selectedEncloser: (any TransientPhysicalResidualEnclosing)?
                    let selectedValidator: (any TransientPhysicalResidualValidating)?
                    if record.osdiRuntimeInputs?.transientPrecision != nil {
                        guard physicalResidualEncloser == nil else {
                            throw SPICENativeExecutionError.unsupportedCapability("Multiple complete transient precision providers")
                        }
                        let contributors = try devices.map { device -> any TransientPhysicalResidualEnclosureContributing in
                            guard let contributor = device as? any TransientPhysicalResidualEnclosureContributing else {
                                throw SPICENativeExecutionError.unsupportedCapability("Missing paired original transient equation")
                            }
                            return contributor
                        }
                        selectedEncloser = NativeOSDITransientEncloser(contributors: contributors,
                            rowCount: validator.rows.count, cancellation: cancellation, prior: physicalResidualValidator)
                        selectedValidator = nil
                    } else {
                        let contributors = try devices.map { device -> any TransientPhysicalResidualContributing in
                            guard let contributor = device as? any TransientPhysicalResidualContributing else {
                                throw SPICENativeExecutionError.unsupportedCapability("Missing original physical transient equation")
                            }
                            return contributor
                        }
                        selectedEncloser = physicalResidualEncloser
                        selectedValidator = NativeOSDITransientValidator(contributors: contributors, rows: validator.rows,
                            workspace: validator.workspace, cancellation: cancellation, prior: physicalResidualValidator)
                    }
                    var selectedVariables = NativeCircuitExecution.errorControlVariables(devices: devices, variableMap: record.plan.topology.variableMap)
                    if let requested = errorControlVariables {
                        let full = Set(record.plan.topology.variableMap.keys)
                        guard requested == full || requested == selectedVariables else {
                            throw SPICENativeExecutionError.unsupportedCapability("Transient error control differs from the structural Native profile")
                        }
                        selectedVariables = requested
                    }
                    analysis = TransientAnalysis(config: config, convergenceConfig: convergenceConfig,
                        onStepAccepted: onStepAccepted, equationPolicy: try .init(rows: validator.rows),
                        operatingPointValidator: validator, physicalResidualValidator: selectedValidator,
                        completionFinalizer: NativeOSDICompletionFinalizer(record: record, cancellation: cancellation, prior: completionFinalizer),
                        errorControlVariables: selectedVariables, physicalResidualEncloser: selectedEncloser)
                }
                analysis.resultStorage = reservation
                let result = try await analysis.run(plan: record.plan, devices: devices, solver: solver,
                    observer: observer, cancellation: cancellation)
                try NativeCircuitExecution.check(cancellation)
                guard result.timePoints.last == config.stopTime, result.executionStatistics != nil,
                      result.solutionTrace.rowMajorValues.allSatisfy({ $0.isFinite }) else {
                    throw SPICENativeExecutionError.invalidOutput
                }
                if analysis.physicalResidualEncloser != nil {
                    guard let lowTrace = result.solutionLowTrace,
                          lowTrace.variableCount == result.solutionTrace.variableCount,
                          lowTrace.pointCount == result.timePoints.count,
                          result.acceptedSteps.count == result.timePoints.count - 1,
                          result.timeSteps == result.acceptedSteps.count else {
                        throw SPICENativeExecutionError.invalidOutput
                    }
                    for point in result.timePoints.indices {
                        try result.withCompensatedSolution(at: point) { high, low in
                            guard let low, low.count == high.count else { throw SPICENativeExecutionError.invalidOutput }
                            for index in high.indices { _ = try CompensatedValue(high: high[index], low: low[index]) }
                        }
                    }
                    for (index, step) in result.acceptedSteps.enumerated() {
                        let interval = try CompensatedValue(high: result.timePoints[index + 1])
                            .subtracting(CompensatedValue(high: result.timePoints[index]))
                        guard step.time == result.timePoints[index + 1],
                              interval == (try CompensatedValue(high: step.timeStep, low: step.timeStepLowComponent)) else {
                            throw SPICENativeExecutionError.invalidOutput
                        }
                    }
                }
                return NativeCircuitRun(result: result, phases: NativeCircuitExecution.phases(record: record, operatingPoint: result.operatingPoint,
                    analysis: "tran", points: result.timePoints.count, reservation: reservation, equationPolicy: analysis.equationPolicy),
                    reservation: reservation, statistics: result.executionStatistics)
            } onCancel: { cancellation.cancel() }
        } catch { throw NativeCircuitExecution.failure(error, closing: record) }
    }
}
