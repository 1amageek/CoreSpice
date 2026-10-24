import CoreSpice
import CoreSpiceDevices
import CoreSpiceIO
import CoreSpiceLowering
import CoreSpiceParsedIR
import Foundation
import OSDIContracts
import OSDIRuntime

/// Short-lived SDK acquisition; only immutable copied metadata reaches source preparation.
enum CoreSpiceCLIExternalMOSLoader {
    static func prepare(catalog: CoreSpiceCLIOSDICatalog.Loaded, resources: any SPICESourceResourceAccounting,
        cancellation: CancellationToken) async throws -> [String: any ExternalMOSPreparing] {
        guard !catalog.externalMOSProfiles.isEmpty else { return [:] }
        func tick() throws {
            try resources.checkCancellation()
            guard !cancellation.isCancelled, !Task.isCancelled else { throw CancellationError() }
            try resources.charge(.retainedElements, units: 1)
        }
        try tick()
        var profiles: [String: MOSBinExternalPreparer] = [:]
        for input in catalog.externalMOSProfiles {
            try tick()
            let runtime = catalog.runtime
            var bytes = input.artifact.byteCount
            for value in [runtime.loadLimits.maximumMetadataBytes, runtime.loadLimits.maximumStorageBytes,
                runtime.evaluationLimits.maximumWorkspaceBytes, runtime.evaluationLimits.maximumDiagnosticBytes,
                runtime.evaluationLimits.maximumStringBytes] {
                let (next, overflow) = bytes.addingReportingOverflow(value)
                guard !overflow else { throw CoreSpiceCLIOSDIError.invalidCatalog("External MOS bootstrap byte overflow") }
                bytes = next
            }
            let reservation = try resources.reserveStorage(kind: .temporaryBytes, byteCount: bytes)
            defer { withExtendedLifetime(reservation) {} }
            try resources.chargeHashedBytes(input.artifact.byteCount)
            try resources.charge(.projectedBytes, units: input.artifact.byteCount)
            let library = try await runtime.provider.load(reference: input.artifact, limits: runtime.loadLimits)
            let preparer: MOSBinExternalPreparer
            do {
                try tick()
                guard library.reference == input.artifact, library.descriptors.indices.contains(input.descriptorIndex) else {
                    throw CoreSpiceCLIOSDIError.invalidCatalog("External MOS artifact/descriptor mismatch")
                }
                let descriptor = library.descriptors[input.descriptorIndex]
                guard descriptor.index == input.descriptorIndex, descriptor.name == input.expectedDescriptorName,
                      descriptor.terminalCount == 4 else {
                    throw CoreSpiceCLIOSDIError.invalidCatalog("External MOS descriptor name/terminal mismatch")
                }
                var model = try OSDINativeModelPreparer().prepare(library: library, descriptorIndex: descriptor.index,
                    options: .init(parameters: input.assignments(input.metadataParameters),
                        simulationParameters: runtime.simulationParameters ?? [],
                        temperatureKelvin: input.metadataTemperatureKelvin, connectedTerminalCount: descriptor.terminalCount,
                        limits: runtime.evaluationLimits))
                defer { model.close() }
                try tick()
                let profile = try input.checked(descriptor: descriptor, metadata: model.parameterMetadata,
                    resources: resources, cancellation: cancellation)
                preparer = try MOSBinExternalPreparer(profile: profile, resources: resources,
                    maximumIdentityBytes: input.maximumIdentityBytes)
                try tick()
            } catch {
                let primary = error
                do { try library.close() }
                catch { throw OSDIError.cleanup(primary: .host(operation: "external MOS metadata bootstrap", underlying: primary), secondary: error) }
                throw primary
            }
            try library.close()
            try tick()
            profiles[input.id] = preparer
        }
        var result: [String: any ExternalMOSPreparing] = [:]
        for selection in catalog.externalMOSSelections {
            try tick()
            guard let preparer = profiles[selection.profileID] else {
                throw CoreSpiceCLIOSDIError.invalidCatalog("Missing external MOS profile selection")
            }
            result[selection.instanceName] = preparer
        }
        return result
    }
}
