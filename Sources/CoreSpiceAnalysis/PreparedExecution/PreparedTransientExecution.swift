import CoreSpiceCompile
import CoreSpiceDevices
import CoreSpiceIR

/// Immutable invocation dispatch views of the original bound device owners.
package struct PreparedTransientExecution: Sendable {
    package enum Stamp: Sendable {
        case electrical(any BoundDevice)
        case optical(any OptoelectronicDevice)
        case voltageSource(BoundVoltageSource)
        case currentSource(BoundCurrentSource)

        func apply(into stamper: inout MatrixStamper, state: SolutionState,
            opticalState: OpticalState, integration: IntegrationState) throws {
            switch self {
            case .electrical(let device):
                try device.stampTransient(into: &stamper, state: state, integration: integration)
            case .optical(let device):
                device.stampTransient(into: &stamper, state: state, opticalState: opticalState, integration: integration)
            case .voltageSource(let device):
                device.stampTransient(into: &stamper, state: state, integration: integration)
            case .currentSource(let device):
                device.stampTransient(into: &stamper, state: state, integration: integration)
            }
        }

        package func stampDC(into stamper: inout MatrixStamper, state: SolutionState,
            opticalState: OpticalState, sourceScale: Double, sourceMode: IndependentSourceDCMode) throws {
            switch self {
            case .electrical(let device): try device.stampDC(into: &stamper, state: state)
            case .optical(let device): device.stampDC(into: &stamper, state: state, opticalState: opticalState)
            case .voltageSource(let device):
                device.stampDC(into: &stamper, state: state, sourceScale: sourceScale, mode: sourceMode)
            case .currentSource(let device):
                device.stampDC(into: &stamper, state: state, sourceScale: sourceScale, mode: sourceMode)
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
    package let entries: [Entry]
    package let opticalEntries: [OpticalEntry]
    package let voltageLimiters: [any VoltageLimitingDevice]
    private let storageLease: any Sendable

    package init(circuit: PreparedCircuit, control: any NumericalStateValidationControlling) throws {
        try control.checkpoint(workUnits: 0)
        let deviceCount = circuit.devices.count
        let opticalCount = circuit.plan.opticalNetwork?.evaluationOrder.count ?? 0
        let entryBytes = try TransientExecutionBudget.multiply(deviceCount,
            MemoryLayout<Entry>.stride + MemoryLayout<any VoltageLimitingDevice>.stride
                + MemoryLayout<any TransientSessionDevice>.stride, "prepared transient device tables")
        let opticalBytes = try TransientExecutionBudget.multiply(opticalCount,
            MemoryLayout<OpticalEntry>.stride, "prepared transient optical table")
        let lease = try control.reserveStorage(byteCount:
            TransientExecutionBudget.add(entryBytes, opticalBytes, "prepared transient tables"))
        var entries: [Entry] = []
        var opticalEntries: [OpticalEntry] = []
        var voltageLimiters: [any VoltageLimitingDevice] = []
        entries.reserveCapacity(deviceCount)
        opticalEntries.reserveCapacity(opticalCount)
        voltageLimiters.reserveCapacity(deviceCount)
        for (ordinal, device) in circuit.devices.enumerated() {
            if ordinal % 128 == 0 { try control.checkpoint(workUnits: min(128, deviceCount - ordinal)) }
            let opto = device as? any OptoelectronicDevice
            let optical: Optical
            if let emitter = device as? any OpticalEmitter { optical = .emitter(emitter) }
            else if let opto { optical = .receiver(opto) }
            else if let passive = device as? any OpticalDevice { optical = .passive(passive) }
            else { optical = .none }
            let limiter = device as? any VoltageLimitingDevice
            if let limiter { voltageLimiters.append(limiter) }
            let stamp: Stamp
            if let source = device as? BoundVoltageSource { stamp = .voltageSource(source) }
            else if let source = device as? BoundCurrentSource { stamp = .currentSource(source) }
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
        if let graph = circuit.plan.opticalNetwork {
            for (index, entry) in graph.evaluationOrder.enumerated() {
                if index % 128 == 0 { try control.checkpoint(workUnits: min(128, opticalCount - index)) }
                opticalEntries.append(OpticalEntry(graphEntry: entry, optical: entries[entry.deviceIndex].optical))
            }
        }
        try control.checkpoint(workUnits: 0)
        self.circuit = circuit
        self.entries = entries
        self.opticalEntries = opticalEntries
        self.voltageLimiters = voltageLimiters
        self.storageLease = lease
    }

    package func stampTransient(into stamper: inout MatrixStamper, state: SolutionState,
        opticalState: OpticalState, integration: IntegrationState) throws {
        for entry in entries {
            try entry.stamp.apply(into: &stamper, state: state, opticalState: opticalState, integration: integration)
        }
    }
}
