import CoreSpiceCompile
import CoreSpiceDevices
import CoreSpiceIR

/// Immutable invocation dispatch views of the original bound device owners.
package struct PreparedTransientExecution: Sendable {
    package enum Stamp: Sendable {
        case electrical(any BoundDevice)
        case optical(any OptoelectronicDevice)
        case voltageSource(PreparedSourceReference<BoundVoltageSource>)
        case currentSource(PreparedSourceReference<BoundCurrentSource>)

        func apply(into stamper: inout MatrixStamper, state: SolutionState,
            opticalState: OpticalState, integration: IntegrationState) throws {
            switch self {
            case .electrical(let device):
                try device.stampTransient(into: &stamper, state: state, integration: integration)
            case .optical(let device):
                device.stampTransient(into: &stamper, state: state, opticalState: opticalState, integration: integration)
            case .voltageSource(let reference):
                reference.source.stampTransient(into: &stamper, state: state, integration: integration)
            case .currentSource(let reference):
                reference.source.stampTransient(into: &stamper, state: state, integration: integration)
            }
        }

        package func stampDC(into stamper: inout MatrixStamper, state: SolutionState,
            opticalState: OpticalState, sourceScale: Double, sourceMode: IndependentSourceDCMode) throws {
            switch self {
            case .electrical(let device): try device.stampDC(into: &stamper, state: state)
            case .optical(let device): device.stampDC(into: &stamper, state: state, opticalState: opticalState)
            case .voltageSource(let reference):
                reference.source.stampDC(into: &stamper, state: state, sourceScale: sourceScale, mode: sourceMode)
            case .currentSource(let reference):
                reference.source.stampDC(into: &stamper, state: state, sourceScale: sourceScale, mode: sourceMode)
            }
        }
    }

    package enum Optical: Sendable {
        case emitter(any OpticalEmitter)
        case receiver(any OptoelectronicDevice)
        case passive(any OpticalDevice)
        case none
    }

    package struct Entry: Sendable {
        package let ordinal: Int
        package let stamp: Stamp
        package let optical: Optical
        package let session: (any TransientSessionDevice)?
        package let commit: (any TransientStateCommittingDevice)?
        package let dcCommit: (any AcceptedStateCommittingDevice)?
        package let acceptedConstraint: (any TransientTimeStepConstraintDevice)?
        package let trialConstraint: (any TransientTrialTimeStepConstraintDevice)?
        package let residual: (any TransientPhysicalResidualContributing)?
        package let enclosure: (any TransientPhysicalResidualEnclosureContributing)?
        package let decomposition: (any TransientPhysicalEquationDecomposing)?
        package let enclosedDecomposition: (any TransientPhysicalEquationEnclosureDecomposing)?
        package let limiter: (any VoltageLimitingDevice)?
    }

    package struct OpticalEntry: Sendable {
        package let graphEntry: OpticalNetworkGraph.EvaluationEntry
        package let optical: Optical
    }

    package let circuit: PreparedCircuit
    package let entries: PreparedExecutionTable<Entry>
    package let opticalEntries: PreparedExecutionTable<OpticalEntry>
    package let voltageLimiters: PreparedExecutionTable<any VoltageLimitingDevice>

    package init(circuit: PreparedCircuit, control: any NumericalStateValidationControlling) throws {
        try control.checkpoint(workUnits: 0)
        let deviceCount = circuit.devices.count
        let opticalCount = circuit.plan.opticalNetwork?.evaluationOrder.count ?? 0
        let entries = try PreparedExecutionTable<Entry>(capacity: deviceCount, control: control) { entries in
            for (ordinal, device) in circuit.devices.enumerated() {
                if ordinal % 128 == 0 { try control.checkpoint(workUnits: min(128, deviceCount - ordinal)) }
                let opto = device as? any OptoelectronicDevice
                let optical: Optical
                if let emitter = device as? any OpticalEmitter { optical = .emitter(emitter) }
                else if let opto { optical = .receiver(opto) }
                else if let passive = device as? any OpticalDevice { optical = .passive(passive) }
                else { optical = .none }
                let limiter = device as? any VoltageLimitingDevice
                let stamp: Stamp
                if let source = device as? BoundVoltageSource { stamp = .voltageSource(try .retaining(source, control: control)) }
                else if let source = device as? BoundCurrentSource { stamp = .currentSource(try .retaining(source, control: control)) }
                else if let opto { stamp = .optical(opto) }
                else { stamp = .electrical(device) }
                entries.append(Entry(ordinal: ordinal,
                    stamp: stamp, optical: optical,
                    session: device as? any TransientSessionDevice,
                    commit: device as? any TransientStateCommittingDevice,
                    dcCommit: device as? any AcceptedStateCommittingDevice,
                    acceptedConstraint: device as? any TransientTimeStepConstraintDevice,
                    trialConstraint: device as? any TransientTrialTimeStepConstraintDevice,
                    residual: device as? any TransientPhysicalResidualContributing,
                    enclosure: device as? any TransientPhysicalResidualEnclosureContributing,
                    decomposition: device as? any TransientPhysicalEquationDecomposing,
                    enclosedDecomposition: device as? any TransientPhysicalEquationEnclosureDecomposing,
                    limiter: limiter))
            }
        }
        let voltageLimiters = try PreparedExecutionTable<any VoltageLimitingDevice>(
            capacity: deviceCount, control: control) { limiters in
            try entries.forEachBorrowing { entry in
                if entry.ordinal % 128 == 0 { try control.checkpoint(workUnits: min(128, deviceCount - entry.ordinal)) }
                if let limiter = entry.limiter { limiters.append(limiter) }
            }
        }
        let opticalEntries = try PreparedExecutionTable<OpticalEntry>(
            capacity: opticalCount, control: control) { opticalEntries in
            if let graph = circuit.plan.opticalNetwork {
                for (index, entry) in graph.evaluationOrder.enumerated() {
                    if index % 128 == 0 { try control.checkpoint(workUnits: min(128, opticalCount - index)) }
                    opticalEntries.append(OpticalEntry(graphEntry: entry, optical: entries[entry.deviceIndex].optical))
                }
            }
        }
        try control.checkpoint(workUnits: 0)
        self.circuit = circuit
        self.entries = entries
        self.opticalEntries = opticalEntries
        self.voltageLimiters = voltageLimiters
    }

    package func stampTransient(into stamper: inout MatrixStamper, state: SolutionState,
        opticalState: OpticalState, integration: IntegrationState) throws {
        try entries.forEachBorrowing { entry in
            try entry.stamp.apply(into: &stamper, state: state, opticalState: opticalState, integration: integration)
        }
    }
}
