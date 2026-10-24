import CircuiteFoundation
import CoreSpiceIO
import CoreSpiceEvent
import CoreSpiceMOSContracts
import CoreSpiceParsedIR
import Foundation
import OSDIContracts

/// Host values for existing public normalization rules; foreign metadata is never decoded.
struct CoreSpiceCLIExternalMOSProfile: Decodable, Sendable {
    struct Selection: Decodable, Sendable {
        let instanceName: String
        let profileID: String
    }
    struct Rule: Decodable, Sendable {
        let sourceNames: [String]
        let scope: String
        let providerName: String?
        let scale: String
        let meaning: String
        let requiredValue: Double?
        let nonnegative: Bool

        func checked() throws -> ExternalMOSParameterRule {
            let role: OSDIParameterScope
            switch scope { case "model": role = .model; case "instance": role = .instance
            default: throw CoreSpiceCLIOSDIError.invalidCatalog("Unknown external MOS rule scope") }
            let scaling: MOSParameterScale
            switch scale { case "none": scaling = .none; case "length": scaling = .length; case "area": scaling = .area
            default: throw CoreSpiceCLIOSDIError.invalidCatalog("Unknown external MOS rule scale") }
            guard let semantic = ExternalMOSParameterRule.Meaning(rawValue: meaning),
                  !sourceNames.isEmpty, sourceNames.allSatisfy({ !$0.isEmpty && $0 == $0.lowercased() && !$0.utf8.contains(0) }),
                  requiredValue?.isFinite != false else {
                throw CoreSpiceCLIOSDIError.invalidCatalog("Invalid external MOS source rule")
            }
            return .init(sourceNames: sourceNames, scope: role, providerName: providerName,
                scale: scaling, meaning: semantic, requiredValue: requiredValue, nonnegative: nonnegative)
        }
    }

    let id: String
    let label: String
    let artifact: ArtifactReference
    let descriptorIndex: Int
    let expectedDescriptorName: String
    let metadataTemperatureKelvin: Double
    let metadataParameters: [CoreSpiceCLIOSDIParameterRecord]
    let maximumIdentityBytes: UInt64
    let sourceLevel: Int
    let sourceVersions: [String]
    let rules: [Rule]
    let nmosAssignments: [CoreSpiceCLIOSDIParameterRecord]
    let pmosAssignments: [CoreSpiceCLIOSDIParameterRecord]
    let versionParameter: String?
    let sourceWidth: String
    let selectionWidth: String
    let providerWidth: String
    let omittedFingerCount: Double?
    let candidateOrder: String
    let duplicateModels: String
    let endpointToleranceSI: Double

    func assignments(_ records: [CoreSpiceCLIOSDIParameterRecord]) throws -> [OSDIParameterAssignment] {
        try records.map { value in
            guard value.descriptorIndex == nil, value.isGiven == nil else {
                throw CoreSpiceCLIOSDIError.invalidCatalog("External MOS input cannot assert descriptor/Given facts")
            }
            return try value.assignment()
        }
    }

    func checked(descriptor: OSDIDescriptorInfo, metadata: [OSDIParameterInfo],
        resources: any SPICESourceResourceAccounting, cancellation: CancellationToken = .init()) throws -> ExternalMOSNormalizationProfile {
        guard !id.isEmpty, !id.utf8.contains(0), !label.isEmpty, !label.utf8.contains(0),
              descriptor.index == descriptorIndex, descriptor.name == expectedDescriptorName,
              descriptor.terminalCount == 4, metadataTemperatureKelvin.isFinite, metadataTemperatureKelvin > 0,
              maximumIdentityBytes > 0, sourceLevel > 0, !sourceVersions.isEmpty,
              sourceVersions.allSatisfy({ !$0.isEmpty && !$0.utf8.contains(0) }),
              endpointToleranceSI.isFinite, endpointToleranceSI >= 0,
              let source = ExternalMOSNormalizationProfile.WidthConvention(rawValue: sourceWidth),
              let selected = ExternalMOSNormalizationProfile.SelectionWidth(rawValue: selectionWidth),
              let provider = ExternalMOSNormalizationProfile.WidthConvention(rawValue: providerWidth),
              let order = ExternalMOSNormalizationProfile.CandidateOrder(rawValue: candidateOrder),
              let duplicates = ExternalMOSNormalizationProfile.DuplicateModels(rawValue: duplicateModels) else {
            throw CoreSpiceCLIOSDIError.invalidCatalog("Invalid external MOS profile or actual descriptor")
        }
        func tick() throws {
            try resources.checkCancellation()
            guard !cancellation.isCancelled, !Task.isCancelled else { throw CancellationError() }
            try resources.charge(.retainedElements, units: 1)
        }
        func setter(_ name: String, scope: OSDIParameterScope) throws -> OSDIParameterInfo {
            var result: OSDIParameterInfo?
            for parameter in metadata {
                try tick()
                if parameter.kind != .operatingPoint && parameter.names.contains(name) {
                    guard result == nil || result?.index == parameter.index else {
                        throw CoreSpiceCLIOSDIError.invalidCatalog("Ambiguous external MOS provider alias: \(name)")
                    }
                    result = parameter
                }
            }
            guard let result, result.arrayLength == 0, scope == .model || result.kind == .instance else {
                throw CoreSpiceCLIOSDIError.invalidCatalog("Invalid external MOS provider scope/shape: \(name)")
            }
            return result
        }
        var checkedRules: [ExternalMOSParameterRule] = []
        var sourceKeys = Set<String>(), providerKeys = Set<String>()
        for rule in rules {
            try tick()
            let value = try rule.checked()
            for name in rule.sourceNames {
                try tick()
                guard sourceKeys.insert(rule.scope + ":" + name).inserted else {
                    throw CoreSpiceCLIOSDIError.invalidCatalog("Duplicate external MOS source alias")
                }
            }
            if let name = value.providerName {
                let parameter = try setter(name, scope: value.scope)
                guard parameter.type != .string, providerKeys.insert(rule.scope + ":" + String(parameter.index)).inserted else {
                    throw CoreSpiceCLIOSDIError.invalidCatalog("External MOS provider alias/type conflict")
                }
            }
            checkedRules.append(value)
        }
        let nmos = try assignments(nmosAssignments), pmos = try assignments(pmosAssignments)
        guard !nmos.isEmpty, !pmos.isEmpty, nmos != pmos else {
            throw CoreSpiceCLIOSDIError.invalidCatalog("External MOS polarity assignments must be explicit and distinct")
        }
        for vector in [nmos, pmos] {
            var seen = providerKeys
            for assignment in vector {
                try tick()
                let parameter = try setter(assignment.name, scope: .model)
                guard assignment.scope == .model, parameter.type == assignment.value.type,
                      seen.insert("model:" + String(parameter.index)).inserted else {
                    throw CoreSpiceCLIOSDIError.invalidCatalog("External MOS polarity type/scope/alias conflict")
                }
            }
        }
        if let versionParameter {
            let parameter = try setter(versionParameter, scope: .model)
            guard parameter.type == .string, !providerKeys.contains("model:" + String(parameter.index)) else {
                throw CoreSpiceCLIOSDIError.invalidCatalog("External MOS version setter conflict")
            }
            for assignment in nmos + pmos {
                guard try setter(assignment.name, scope: .model).index != parameter.index else {
                    throw CoreSpiceCLIOSDIError.invalidCatalog("External MOS version/polarity alias conflict")
                }
            }
        }
        return .init(label: label, artifact: artifact, descriptor: descriptor, parameters: metadata,
            sourceLevel: sourceLevel, sourceVersions: sourceVersions, rules: checkedRules,
            nmosAssignments: nmos, pmosAssignments: pmos, versionParameter: versionParameter,
            sourceWidth: source, selectionWidth: selected, providerWidth: provider,
            omittedFingerCount: omittedFingerCount, candidateOrder: order, duplicateModels: duplicates,
            endpointToleranceSI: endpointToleranceSI)
    }
}
