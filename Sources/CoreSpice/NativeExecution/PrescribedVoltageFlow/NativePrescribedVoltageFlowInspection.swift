import CircuiteFoundation
import CoreSpiceDevices
import CoreSpiceEvent
import CoreSpiceParsedIR
import OSDIRuntime

/// Caller-owned transport inspection; saved values carry no numerical certification authority.
/// Inspection/Values copies retain materialization admission. Clients own admission for extracted
/// collection/string copies and serialization; this DTO does not track every escaped field buffer.
public struct NativePrescribedVoltageFlowInspection: Codable, Sendable, Equatable {
    public struct Source: Codable, Sendable, Equatable {
        public let deviceIndex: Int
        public let name: String
        public let positiveNode: Int
        public let negativeNode: Int
        public let positiveRow: Int?
        public let negativeRow: Int?
        public let branch: Int
        public let branchRow: Int
        public let dcVoltageBits: UInt64
        public let internalSlopeBits: [UInt64]
        /// Derived data only; fresh execution must reconstruct the admission.
        public let familyWitness: String?
        public let familyCornerBound: Int?
        public let familyDerivativeBits: [UInt64]?
    }
    /// Exact effective setup facts; decoding these values grants no execution authority.
    public struct SimulationParameter: Codable, Sendable, Equatable {
        public enum ScalarKind: String, Codable, Sendable { case real, string }
        public let nameUTF8: [UInt8]
        public let kind: ScalarKind
        public let realValueBits: UInt64?
        public let stringValueUTF8: [UInt8]?
    }
    public struct Model: Codable, Sendable, Equatable {
        public let deviceIndex: Int
        public let instanceName: String
        public let modelReference: ArtifactReference
        public let descriptorIndex: UInt32
        /// Initial constitutive, window constitutive and smooth program/setup/profile identities.
        public let bindingIdentities: [ContentDigest]
        public let initialQuotient: [UInt32]
        public let windowQuotient: [UInt32]
        public let rawNodeGlobalRows: [Int?]
        public let rawNodeNames: [String]
        public let rawNodeUnits: [String]
        public let rawResidualUnits: [String]
        public let activeCoordinates: [Int?]
        public let workerReference: ArtifactReference
        public let numericProfile: ContentDigest
        public let requestedPrecisionBits: UInt32
        public let executionPolicy: [UInt64]
        public let simulationParameters: [SimulationParameter]

        private enum CodingKeys: String, CodingKey {
            case deviceIndex, instanceName, modelReference, descriptorIndex, bindingIdentities
            case initialQuotient, windowQuotient, rawNodeGlobalRows, rawNodeNames, rawNodeUnits, rawResidualUnits
            case activeCoordinates, workerReference, numericProfile, requestedPrecisionBits, executionPolicy, simulationParameters
        }
        internal init(deviceIndex: Int, instanceName: String, modelReference: ArtifactReference,
            descriptorIndex: UInt32, bindingIdentities: [ContentDigest], initialQuotient: [UInt32], windowQuotient: [UInt32],
            rawNodeGlobalRows: [Int?], rawNodeNames: [String], rawNodeUnits: [String], rawResidualUnits: [String],
            activeCoordinates: [Int?], workerReference: ArtifactReference, numericProfile: ContentDigest,
            requestedPrecisionBits: UInt32, executionPolicy: [UInt64], simulationParameters: [SimulationParameter]) {
            self.deviceIndex = deviceIndex; self.instanceName = instanceName; self.modelReference = modelReference
            self.descriptorIndex = descriptorIndex; self.bindingIdentities = bindingIdentities
            self.initialQuotient = initialQuotient; self.windowQuotient = windowQuotient
            self.rawNodeGlobalRows = rawNodeGlobalRows; self.rawNodeNames = rawNodeNames
            self.rawNodeUnits = rawNodeUnits; self.rawResidualUnits = rawResidualUnits; self.activeCoordinates = activeCoordinates
            self.workerReference = workerReference; self.numericProfile = numericProfile
            self.requestedPrecisionBits = requestedPrecisionBits; self.executionPolicy = executionPolicy
            self.simulationParameters = simulationParameters
        }
        public init(from decoder: any Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            deviceIndex = try c.decode(Int.self, forKey: .deviceIndex)
            instanceName = try c.decode(String.self, forKey: .instanceName)
            modelReference = try c.decode(ArtifactReference.self, forKey: .modelReference)
            descriptorIndex = try c.decode(UInt32.self, forKey: .descriptorIndex)
            bindingIdentities = try c.decode([ContentDigest].self, forKey: .bindingIdentities)
            initialQuotient = try c.decode([UInt32].self, forKey: .initialQuotient)
            windowQuotient = try c.decode([UInt32].self, forKey: .windowQuotient)
            rawNodeGlobalRows = try c.decode([Int?].self, forKey: .rawNodeGlobalRows)
            rawNodeNames = try c.decode([String].self, forKey: .rawNodeNames)
            rawNodeUnits = try c.decode([String].self, forKey: .rawNodeUnits)
            rawResidualUnits = try c.decode([String].self, forKey: .rawResidualUnits)
            activeCoordinates = try c.decode([Int?].self, forKey: .activeCoordinates)
            workerReference = try c.decode(ArtifactReference.self, forKey: .workerReference)
            numericProfile = try c.decode(ContentDigest.self, forKey: .numericProfile)
            requestedPrecisionBits = try c.decode(UInt32.self, forKey: .requestedPrecisionBits)
            executionPolicy = try c.decode([UInt64].self, forKey: .executionPolicy)
            // Legacy transport records omit this field; fresh replay still compares actual setup facts.
            simulationParameters = try c.contains(.simulationParameters)
                ? c.decode([SimulationParameter].self, forKey: .simulationParameters) : []
        }
    }
    public struct Values: Codable, Sendable, Equatable {
        public let schemaVersion: Int
        public let status: String
        public let request: NativePrescribedVoltageFlowStoredRequest
        /// Compiled equation order, actual electrical node/branch namespaces.
        public let axisKinds: [String]
        public let axisIdentifiers: [Int]
        public let temperatureBits: [UInt64]
        public let contexts: [UInt64]
        public let sources: [Source]
        public let models: [Model]
        public let algebraicRows: [Int]
        public let chargeRows: [Int]
        public let initialCharge: [NativePrescribedVoltageFlowStoredRequest.Enclosure]
        public let initialReducedLower: [NativePrescribedVoltageFlowStoredRequest.Value]
        public let initialReducedUpper: [NativePrescribedVoltageFlowStoredRequest.Value]
        public let windowReducedLower: [NativePrescribedVoltageFlowStoredRequest.Value]
        public let windowReducedUpper: [NativePrescribedVoltageFlowStoredRequest.Value]
        public let chargeLower: [NativePrescribedVoltageFlowStoredRequest.Value]
        public let chargeUpper: [NativePrescribedVoltageFlowStoredRequest.Value]
        public let endpointCharge: [NativePrescribedVoltageFlowStoredRequest.Enclosure]
        public let coordinates: [NativePrescribedVoltageFlowStoredRequest.Enclosure]
        public let chargeRateAlmostEverywhere: [NativePrescribedVoltageFlowStoredRequest.Enclosure]
        public let selectedCurrentAlmostEverywhere: [NativePrescribedVoltageFlowStoredRequest.Enclosure]
        public let contractionUpperBoundBits: UInt64
        // An escaping value projection retains the same original admission owner.
        internal var storage: SPICESourceStorageReservation? = nil
        private enum CodingKeys: String, CodingKey {
            case schemaVersion, status, request, axisKinds, axisIdentifiers, temperatureBits, contexts, sources, models, algebraicRows, chargeRows, initialCharge, initialReducedLower, initialReducedUpper, windowReducedLower, windowReducedUpper, chargeLower, chargeUpper, endpointCharge, coordinates, chargeRateAlmostEverywhere, selectedCurrentAlmostEverywhere, contractionUpperBoundBits
        }
        public static func == (lhs: Self, rhs: Self) -> Bool {
            lhs.schemaVersion == rhs.schemaVersion &&
            lhs.status == rhs.status &&
            lhs.request == rhs.request &&
            lhs.axisKinds == rhs.axisKinds &&
            lhs.axisIdentifiers == rhs.axisIdentifiers &&
            lhs.temperatureBits == rhs.temperatureBits &&
            lhs.contexts == rhs.contexts &&
            lhs.sources == rhs.sources &&
            lhs.models == rhs.models &&
            lhs.algebraicRows == rhs.algebraicRows &&
            lhs.chargeRows == rhs.chargeRows &&
            lhs.initialCharge == rhs.initialCharge &&
            lhs.initialReducedLower == rhs.initialReducedLower &&
            lhs.initialReducedUpper == rhs.initialReducedUpper &&
            lhs.windowReducedLower == rhs.windowReducedLower &&
            lhs.windowReducedUpper == rhs.windowReducedUpper &&
            lhs.chargeLower == rhs.chargeLower &&
            lhs.chargeUpper == rhs.chargeUpper &&
            lhs.endpointCharge == rhs.endpointCharge &&
            lhs.coordinates == rhs.coordinates &&
            lhs.chargeRateAlmostEverywhere == rhs.chargeRateAlmostEverywhere &&
            lhs.selectedCurrentAlmostEverywhere == rhs.selectedCurrentAlmostEverywhere &&
            lhs.contractionUpperBoundBits == rhs.contractionUpperBoundBits
        }
    }
    public let values: Values
    private let storage: SPICESourceStorageReservation?
    internal init(values: Values, storage: SPICESourceStorageReservation) { self.values = values; self.storage = storage }
    public init(from decoder: any Decoder) throws {
        values = try Values(from: decoder); storage = nil
        guard values.schemaVersion == 1, values.status == "conditional" else { throw NativePrescribedVoltageFlowFailure.invalidInput }
    }
    public func encode(to encoder: any Encoder) throws { try values.encode(to: encoder) }
    public static func == (lhs: Self, rhs: Self) -> Bool { lhs.values == rhs.values }
}

extension NativePrescribedVoltageFlow {
    /// Copies bit-exact inspection under the actual preparation's retained-byte ceiling and shared ledger.
    public func inspection(maximumRetainedBytes: Int, cancellation: CancellationToken)
        throws -> NativePrescribedVoltageFlowInspection {
        let owner = payload
        guard let control = owner.preparation.constitutiveBacking?.control,
              maximumRetainedBytes > 0 else { throw NativePrescribedVoltageFlowFailure.invalidInput }
        func tick() throws { try control.checkpoint(workUnits: 1, cancellation: cancellation) }
        // Count retained logical values before any durable arrays are allocated.
        var bytes = 4096
        func add(_ count: Int, _ stride: Int) throws {
            let (value, overflow) = count.multipliedReportingOverflow(by: stride)
            let (next, sumOverflow) = bytes.addingReportingOverflow(value)
            guard !overflow, !sumOverflow, next <= maximumRetainedBytes else { throw NativePrescribedVoltageFlowFailure.capacityExceeded }
            bytes = next
        }
        let request = owner.request
        try add(dimension, 1024); try add(request.initial.inverseValues.count, 64)
        try add(request.window.inverseValues.count, 64)
        for source in owner.sources { try tick(); try add(source.fact.instance.name.utf8.count, 1); try add(1, 512) }
        for model in owner.models {
            try tick(); try add(1, 4096); try add(model.preparation.instanceName.utf8.count, 1)
            for parameter in model.preparation.receipt.simulationParameters {
                try tick(); try add(1, MemoryLayout<NativePrescribedVoltageFlowInspection.SimulationParameter>.stride)
                try add(parameter.name.utf8.count, 1)
                switch parameter.value {
                case .real: break
                case .string(let value): try add(value.utf8.count, 1)
                case .integer: throw NativePrescribedVoltageFlowFailure.invalidBinding
                }
            }
            for node in model.smoothBinding.topology.nodes {
                try tick(); try add(1, 256)
                try add(node.name.utf8.count, 1); try add(node.units.utf8.count, 1); try add(node.residualUnits.utf8.count, 1)
            }
        }
        let lease = try control.reserveNativeStorage(kind: .liveOwnedBytes, byteCount: UInt64(bytes), cancellation: cancellation)
        // Both n-slot output arrays were admitted above; fill once in actual compiled row order.
        var axisKinds = [String](repeating: "", count: dimension)
        var axisIdentifiers = [Int](repeating: -1, count: dimension)
        for (variable, row) in owner.preparation.plan.topology.variableMap {
            try tick()
            guard axisIdentifiers.indices.contains(row), axisIdentifiers[row] == -1 else {
                throw NativePrescribedVoltageFlowFailure.invalidBinding
            }
            switch variable {
            case .nodeVoltage(let node):
                guard node.id > 0 else { throw NativePrescribedVoltageFlowFailure.invalidBinding }
                axisKinds[row] = "nodeVoltage"; axisIdentifiers[row] = node.id
            case .branchCurrent(let branch):
                guard branch.id >= 0 else { throw NativePrescribedVoltageFlowFailure.invalidBinding }
                axisKinds[row] = "branchCurrent"; axisIdentifiers[row] = branch.id
            }
        }
        for identifier in axisIdentifiers {
            try tick()
            guard identifier >= 0 else { throw NativePrescribedVoltageFlowFailure.invalidBinding }
        }
        let sources = try owner.sources.map { source in
            try tick(); let fact = source.fact
            return NativePrescribedVoltageFlowInspection.Source(deviceIndex: source.deviceIndex, name: fact.instance.name,
                positiveNode: fact.positiveNode.id, negativeNode: fact.negativeNode.id, positiveRow: fact.positiveRow,
                negativeRow: fact.negativeRow, branch: fact.branch.id, branchRow: fact.branchRow,
                dcVoltageBits: fact.dcVoltage.bitPattern,
                internalSlopeBits: [source.internalNormalizedSlope.lowerBound.bitPattern, source.internalNormalizedSlope.upperBound.bitPattern],
                familyWitness: source.familyAdmission.map { $0.witness == .constantZero ? "constant-zero" : "exact-root-relative-clock" },
                familyCornerBound: source.familyAdmission?.maximumExternalCorners,
                familyDerivativeBits: source.familyAdmission.map {
                    [$0.normalizedDerivativePerSecond.lowerBound.bitPattern, $0.normalizedDerivativePerSecond.upperBound.bitPattern]
                })
        }
        let models = try owner.models.map { model in
            try tick()
            let options = model.options, cover = model.coverLimits, limits = model.identityLimits
            let bindings = [model.initialBinding.source, model.windowBinding.source, model.smoothBinding]
            return NativePrescribedVoltageFlowInspection.Model(deviceIndex: model.deviceIndex,
                instanceName: model.preparation.instanceName, modelReference: model.smoothBinding.modelReference,
                descriptorIndex: model.smoothBinding.descriptorIndex,
                bindingIdentities: bindings.flatMap { [$0.programDigest, $0.setupDigest, $0.semanticProfile] },
                initialQuotient: model.initialBinding.coordinateQuotient.representatives,
                windowQuotient: model.windowBinding.coordinateQuotient.representatives,
                rawNodeGlobalRows: model.preparation.rawNodeGlobalRows,
                rawNodeNames: model.smoothBinding.topology.nodes.map(\.name),
                rawNodeUnits: model.smoothBinding.topology.nodes.map(\.units),
                rawResidualUnits: model.smoothBinding.topology.nodes.map(\.residualUnits),
                activeCoordinates: model.smoothBinding.topology.nodes.map(\.activeUnknownIndex),
                workerReference: model.workerReference, numericProfile: model.numericProfile,
                requestedPrecisionBits: model.requestedPrecisionBits,
                executionPolicy: [options.maximumProgramBytes, options.maximumMappingBytes, options.arenaBytes,
                    options.maximumWorkUnits, UInt64(options.minimumPrecisionBits), UInt64(options.maximumPrecisionBits),
                    options.startupTimeoutNanoseconds, options.evaluationTimeoutNanoseconds, options.cleanupTimeoutNanoseconds,
                    options.pollNanoseconds, cover.maximumSteps, cover.maximumGuardRecords, cover.maximumCopiedBytes,
                    cover.maximumCells, UInt64(cover.maximumNodes), UInt64(cover.maximumLeaves), UInt64(cover.maximumPending),
                    UInt64(cover.maximumDepth), UInt64(cover.maximumIntegerBits), UInt64(limits.maximumNodes), UInt64(limits.maximumAtoms),
                    limits.maximumCoefficientBits, limits.maximumWorkspaceBytes],
                simulationParameters: try model.preparation.receipt.simulationParameters.map { parameter in
                    try tick()
                    switch parameter.value {
                    case .real(let value):
                        return .init(nameUTF8: Array(parameter.name.utf8), kind: .real,
                            realValueBits: value.bitPattern, stringValueUTF8: nil)
                    case .string(let value):
                        return .init(nameUTF8: Array(parameter.name.utf8), kind: .string,
                            realValueBits: nil, stringValueUTF8: Array(value.utf8))
                    case .integer: throw NativePrescribedVoltageFlowFailure.invalidBinding
                    }
                })
        }
        typealias V = NativePrescribedVoltageFlowStoredRequest.Value
        typealias E = NativePrescribedVoltageFlowStoredRequest.Enclosure
        func enclosures(_ count: Int, _ body: (Int) throws -> CompensatedEnclosure) throws -> [E] {
            try (0..<count).map { try tick(); return E(try body($0)) }
        }
        var values = try NativePrescribedVoltageFlowInspection.Values(schemaVersion: 1, status: "conditional",
            request: .init(request), axisKinds: axisKinds, axisIdentifiers: axisIdentifiers,
            temperatureBits: [owner.preparation.operatingConditions.temperatureKelvin.bitPattern,
                owner.preparation.operatingConditions.nominalTemperatureKelvin.bitPattern],
            contexts: [owner.initialContext, owner.windowLowerContext, owner.windowUpperContext].flatMap {
                [UInt64($0.mode.rawValue), $0.timeHigh.bitPattern, $0.timeLow.bitPattern]
            }, sources: sources, models: models, algebraicRows: owner.window.algebraic, chargeRows: owner.window.dynamic,
            initialCharge: owner.initial.initialCharge.map(E.init), initialReducedLower: owner.initial.checkedLower.map(V.init),
            initialReducedUpper: owner.initial.checkedUpper.map(V.init), windowReducedLower: owner.window.checkedLower.map(V.init),
            windowReducedUpper: owner.window.checkedUpper.map(V.init), chargeLower: owner.chargeLower.map(V.init),
            chargeUpper: owner.chargeUpper.map(V.init), endpointCharge: enclosures(chargeCoordinateCount, endpointCharge),
            coordinates: enclosures(dimension, coordinate), chargeRateAlmostEverywhere: enclosures(chargeCoordinateCount, chargeRateAlmostEverywhere),
            selectedCurrentAlmostEverywhere: enclosures(selectedSourceCount, selectedCurrentAlmostEverywhere),
            contractionUpperBoundBits: contractionUpperBound.bitPattern)
        values.storage = lease
        try tick()
        return .init(values: values, storage: lease)
    }
}
