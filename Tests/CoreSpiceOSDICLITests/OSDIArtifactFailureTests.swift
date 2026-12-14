import CircuiteFoundation
import Foundation
import OSDIRuntime
import Testing
@testable import CoreSpiceCLICore

struct OSDIArtifactFailureTests {
    @Test func preservesExpectedAndObservedIdentity() throws {
        let expected = try ContentDigest(algorithm: .sha256, hexadecimalValue: String(repeating: "a", count: 64))
        let actual = try ContentDigest(algorithm: .sha256, hexadecimalValue: String(repeating: "b", count: 64))
        let digest = OSDIError.artifact(.contentDigestMismatch(expected: expected, actual: actual))
        let size = OSDIError.artifact(.byteCountMismatch(expected: 42, actual: 41))
        let cases = [
            (digest, "osdi.artifact-digest", "expected sha256:" + expected.hexadecimalValue + ", observed sha256:" + actual.hexadecimalValue),
            (size, "osdi.artifact-size", "expected 42 bytes, observed 41 bytes")
        ]
        for (error, code, detail) in cases {
            let encoded = try JSONEncoder().encode(CoreSpiceCLIFailure(error: error))
            let record = try JSONDecoder().decode(CoreSpiceCLIFailure.self, from: encoded)
            #expect(record.status == "failed")
            #expect(record.code == code)
            #expect(record.stage == "load")
            #expect(record.message.contains(detail))
            #expect(record.suggestedActions == ["restore the exact model artifact identified by the catalog"])
        }
    }

    @Test func retainsCleanupFailureAlongsideArtifactFailure() {
        let primary = OSDIError.artifact(.byteCountMismatch(expected: 42, actual: 41))
        let failure = OSDIError.cleanup(primary: primary, secondary: .io(operation: "unlink", code: 13))
        let record = CoreSpiceCLIFailure(error: failure)
        #expect(record.code != "osdi.artifact-size")
        #expect(record.message.contains("byteCountMismatch"))
        #expect(record.message.contains("unlink"))
    }
}
