import CoreSpiceCompile
import CoreSpiceDevices

/// Untrusted durable proposals. Decoding never constructs a certified numerical owner.
public struct NativePrescribedVoltageFlowStoredRequest: Codable, Sendable, Equatable {
    public struct Value: Codable, Sendable, Equatable {
        public let highBits: UInt64
        public let lowBits: UInt64
        public init(_ value: CompensatedValue) { highBits = value.high.bitPattern; lowBits = value.low.bitPattern }
        public func value() throws -> CompensatedValue {
            try .init(high: Double(bitPattern: highBits), low: Double(bitPattern: lowBits))
        }
    }
    public struct Enclosure: Codable, Sendable, Equatable {
        public let center: Value
        public let radiusBits: UInt64
        public init(_ value: CompensatedEnclosure) { center = .init(value.center); radiusBits = value.radius.bitPattern }
        public func value() throws -> CompensatedEnclosure {
            try .init(center: center.value(), radius: Double(bitPattern: radiusBits))
        }
    }
    public struct Root: Codable, Sendable, Equatable {
        public let coordinates: [Enclosure]
        public let center: [Value]
        public let dimension: Int
        public let rowPointers: [Int]
        public let columnIndices: [Int]
        public let inverseBits: [UInt64]
        init(_ value: NativePrescribedVoltageFlowRootProposal) {
            coordinates = value.coordinates.map(Enclosure.init); center = value.center.map(Value.init)
            dimension = value.inverse.dimension; rowPointers = value.inverse.rowPointers
            columnIndices = value.inverse.columnIndices; inverseBits = value.inverseValues.map(\.bitPattern)
        }
        func value(maximumDimension: Int, maximumNonzeros: Int) throws -> NativePrescribedVoltageFlowRootProposal {
            guard dimension > 0, dimension <= maximumDimension, coordinates.count == dimension,
                  center.count == dimension, rowPointers.count == dimension + 1,
                  columnIndices.count <= maximumNonzeros, inverseBits.count == columnIndices.count,
                  inverseBits.allSatisfy({ Double(bitPattern: $0).isFinite }) else { throw NativePrescribedVoltageFlowFailure.invalidInput }
            return try .init(coordinates: coordinates.map { try $0.value() }, center: center.map { try $0.value() },
                inverse: .init(dimension: dimension, rowPointers: rowPointers, columnIndices: columnIndices),
                inverseValues: inverseBits.map(Double.init(bitPattern:)))
        }
    }
    public struct Source: Codable, Sendable, Equatable {
        public let deviceIndex: Int
        /// Rail values, affine time law, initial/window U and almost-everywhere SI derivative endpoints.
        public let bits: [UInt64]
        public let family: NativePrescribedVoltageInputFamily?
        init(_ value: NativePrescribedVoltageFlowSource) {
            deviceIndex = value.deviceIndex
            family = value.family
            bits = [value.zeroVoltage, value.oneVoltage, value.timeOrigin, value.timeScale,
                value.initialNormalized.lowerBound, value.initialNormalized.upperBound,
                value.normalized.lowerBound, value.normalized.upperBound,
                value.normalizedDerivativePerSecond.lowerBound, value.normalizedDerivativePerSecond.upperBound].map(\.bitPattern)
        }
        func value() throws -> NativePrescribedVoltageFlowSource {
            guard deviceIndex >= 0, bits.count == 10 else { throw NativePrescribedVoltageFlowFailure.invalidInput }
            let x = bits.map(Double.init(bitPattern:))
            guard x.allSatisfy(\.isFinite), x[4] <= x[5], x[6] <= x[7], x[8] <= x[9] else {
                throw NativePrescribedVoltageFlowFailure.invalidInput
            }
            return .init(deviceIndex: deviceIndex, zeroVoltage: x[0], oneVoltage: x[1], timeOrigin: x[2], timeScale: x[3],
                initialNormalized: x[4]...x[5], normalized: x[6]...x[7], normalizedDerivativePerSecond: x[8]...x[9], family: family)
        }
    }
    public let schemaVersion: Int
    public let originalLower: [Value]
    public let originalUpper: [Value]
    public let startTime: Value
    public let duration: Value
    public let sources: [Source]
    public let algebraicRows: [Int]
    public let dynamicInitialCoordinates: [Enclosure]
    public let initial: Root
    public let chargeBox: [Enclosure]
    public let window: Root

    /// Caller must admit value materialization before copying a proposal into durable storage.
    public init(_ value: NativePrescribedVoltageFlowRequest) {
        schemaVersion = 1; originalLower = value.originalLower.map(Value.init); originalUpper = value.originalUpper.map(Value.init)
        startTime = .init(value.startTime); duration = .init(value.duration); sources = value.sources.map(Source.init)
        algebraicRows = value.algebraicRows; dynamicInitialCoordinates = value.dynamicInitialCoordinates.map(Enclosure.init)
        initial = .init(value.initial); chargeBox = value.chargeBox.map(Enclosure.init); window = .init(value.window)
    }
    /// Reconstructs untrusted input values only, bounded independently of their encoded claims.
    public func request(maximumDimension: Int, maximumNonzeros: Int) throws -> NativePrescribedVoltageFlowRequest {
        guard schemaVersion == 1, maximumDimension > 0, maximumDimension < Int.max, maximumNonzeros > 0,
              !originalLower.isEmpty, originalLower.count <= maximumDimension,
              originalUpper.count == originalLower.count, sources.count <= maximumDimension,
              algebraicRows.count <= maximumDimension, dynamicInitialCoordinates.count <= maximumDimension,
              chargeBox.count <= maximumDimension else { throw NativePrescribedVoltageFlowFailure.invalidInput }
        return try .init(originalLower: originalLower.map { try $0.value() }, originalUpper: originalUpper.map { try $0.value() },
            startTime: startTime.value(), duration: duration.value(), sources: sources.map { try $0.value() },
            algebraicRows: algebraicRows, dynamicInitialCoordinates: dynamicInitialCoordinates.map { try $0.value() },
            initial: initial.value(maximumDimension: maximumDimension, maximumNonzeros: maximumNonzeros),
            chargeBox: chargeBox.map { try $0.value() }, window: window.value(maximumDimension: maximumDimension, maximumNonzeros: maximumNonzeros))
    }
}
