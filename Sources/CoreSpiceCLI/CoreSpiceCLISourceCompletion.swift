import CoreSpice
import CoreSpiceIO
import CircuiteFoundation
import CircuiteFoundationCrypto
import Foundation

/// One exact encoded source completion shared by batch and case publication.
struct CoreSpiceCLISourceCompletion: Sendable {
    let json: String
    let artifact: ArtifactReference
    private let resources: any SPICESourceResourceAccounting
    private let reservation: SPICESourceStorageReservation
    init(_ output: SPICENativeSimulationOutput) throws {
        let resources = output.prepared.input.resources
        self.resources = resources
        let record = try CoreSpiceCLIPreparedRunRecord(output)
        let upper = try CoreSpiceCLIJSONUpperBound.count(record, maximumBytes: 16 * 1024 * 1024, resources: resources)
        let scratch = try resources.reserveStorage(kind: .temporaryBytes, byteCount: CoreSpiceCLIPrecisionExecution.multiply(upper, 4))
        reservation = try resources.reserveStorage(kind: .liveOwnedBytes, byteCount: upper)
        json = try CoreSpiceCLIJSON.encode(record)
        guard UInt64(json.utf8.count) <= upper else { throw CoreSpiceCLICaseError.incompleteOutput("Source completion exceeds admitted serialization") }
        let bytes = Data(json.utf8)
        _ = try JSONDecoder().decode(CoreSpiceCLIPreparedRunRecord.self, from: bytes)
        try resources.chargeHashedBytes(UInt64(bytes.count))
        artifact = try Self.reference(bytes)
        withExtendedLifetime(scratch) { }
    }
    func withJSONBytes<Result>(_ body: (Data) throws -> Result) throws -> Result {
        let bytes = UInt64(json.utf8.count)
        let scratch = try resources.reserveStorage(kind: .temporaryBytes,
            byteCount: CoreSpiceCLIPrecisionExecution.multiply(bytes, 2))
        try resources.charge(.projectedBytes, units: bytes)
        let result = try body(Data(json.utf8))
        withExtendedLifetime(scratch) { }
        return result
    }
    static func reference(_ bytes: Data) throws -> ArtifactReference {
        let digest = try SHA256ContentDigester().digest(data: bytes, using: .sha256)
        return try .init(digest: digest, byteCount: UInt64(bytes.count), descriptor: .init(role: .output, kind: .report, format: .json))
    }
}
