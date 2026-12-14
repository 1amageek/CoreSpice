import Foundation
import Testing

enum WorkspaceCLIExecutable {
    static func path(in environment: [String: String]) throws -> String? {
        guard let path = environment["LSI_CORESPICE_EXECUTABLE"] else { return nil }
        try #require(path.hasPrefix("/"), "Workspace CLI path must be absolute: \(path)")
        try #require(FileManager.default.isExecutableFile(atPath: path), "Workspace CLI is unavailable: \(path)")
        let metadata = try URL(fileURLWithPath: path).resourceValues(forKeys: [.isRegularFileKey])
        try #require(metadata.isRegularFile == true, "Workspace CLI is not a regular file: \(path)")
        return path
    }
}
