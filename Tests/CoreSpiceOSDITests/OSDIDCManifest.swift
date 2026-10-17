import Foundation
import OSDIContracts

struct OSDIDCManifest: Decodable, Sendable {
    let libraries: [OSDIAdapterFixture.Library]
    let cases: [Case]
    struct Case: Decodable, Sendable {
        let id: String
        let input: Input
        let reference: Reference
        let validationBaseCommand: [String]
    }
    struct Input: Decodable, Sendable {
        let devices: [Device]
        let resistors: [Linear]
        let voltageSources: [Linear]
        let currentSources: [Linear]
        let initialUnknowns: [String: Double]
        let policy: Policy
        let expectedOutcome: String
    }
    struct Device: Decodable, Sendable {
        let id: String
        let library: String
        let descriptorIndex: Int
        let temperatureKelvin: Double
        let connectedTerminalCount: Int
        let terminals: [String: String]
        let parameters: [Parameter]
        let previousState: [Double]
    }
    struct Parameter: Decodable, Sendable {
        let scope: String
        let name: String
        let value: Value
        struct Value: Decodable, Sendable { let kind: String; let real: Double?; let integer: Int32?; let string: String? }
        func assignment() throws -> OSDIParameterAssignment {
            let converted: OSDIParameterValue
            switch value.kind {
            case "real": guard let real = value.real else { throw Failure.invalidManifest }; converted = .real(real)
            case "integer": guard let integer = value.integer else { throw Failure.invalidManifest }; converted = .integer(integer)
            case "string": guard let string = value.string else { throw Failure.invalidManifest }; converted = .string(string)
            default: throw Failure.invalidManifest
            }
            let parameterScope: OSDIParameterScope
            switch scope {
            case "model": parameterScope = .model
            case "instance": parameterScope = .instance
            default: throw Failure.invalidManifest
            }
            return try OSDIParameterAssignment(name: name, scope: parameterScope, value: converted)
        }
    }
    struct Linear: Decodable, Sendable { let id: String; let positive: String; let negative: String; let value: Double }
    struct Policy: Decodable, Sendable {
        let unknownAbsoluteTolerances: [String: Double]
        let equationAbsoluteTolerances: [String: Double]
        let relativeTolerance: Double
        let maximumIterations: Int
    }
    struct Reference: Decodable, Sendable {
        let status: String
        let unknowns: [Unknown]?
        let candidateUnknowns: [Unknown]?
        let devices: [PreparedDevice]
    }
    struct Unknown: Decodable, Sendable { let id: String; let unit: String; let residualUnit: String; let value: Double }
    struct PreparedDevice: Decodable, Sendable { let id: String; let rawNodes: [RawNode] }
    struct RawNode: Decodable, Sendable { let index: Int; let name: String; let unknownID: String?; let unit: String; let residualUnit: String; let isFlow: Bool }
    enum Failure: Error { case invalidManifest, physicalResidual(row: Int, value: Double), missingMapping(String), oracleFailure(String) }
}
