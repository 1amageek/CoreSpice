import CoreSpiceIO
import Darwin
import Foundation

/// Private sibling staging and no-replace publication for one precision command.
struct CoreSpiceCLIPrecisionPublication {
    private struct Entry {
        let destination: String
        let staged: String
    }
    private var entries: [Entry] = []
    private var published: [String] = []

    init(inputs: [String], outputs: [String]) throws {
        struct Identity: Equatable {
            let path: String
            let device: UInt64?
            let inode: UInt64?
            func aliases(_ other: Self) -> Bool {
                path == other.path || (device != nil && device == other.device && inode != nil && inode == other.inode)
            }
        }
        func identity(_ path: String) throws -> Identity {
            let url = URL(fileURLWithPath: path).standardizedFileURL.resolvingSymlinksInPath()
            if FileManager.default.fileExists(atPath: url.path) {
                let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
                return .init(path: url.path, device: (attributes[.systemNumber] as? NSNumber)?.uint64Value,
                    inode: (attributes[.systemFileNumber] as? NSNumber)?.uint64Value)
            }
            return .init(path: url.path, device: nil, inode: nil)
        }
        let protected = try inputs.map(identity)
        var selected: [Identity] = []
        for path in outputs {
            let value = try identity(path)
            guard !protected.contains(where: { $0.aliases(value) }), !selected.contains(where: { $0.aliases(value) }) else {
                throw CoreSpiceCLIOSDIError.incompleteReceipt("Precision output aliases an input or another output")
            }
            guard !FileManager.default.fileExists(atPath: path) else {
                throw CoreSpiceCLIOSDIError.incompleteReceipt("Precision output already exists; choose a fresh immutable destination")
            }
            selected.append(value)
        }
    }

    mutating func stage(for destination: String) throws -> String {
        let parent = URL(fileURLWithPath: destination).deletingLastPathComponent()
        let path = parent.appendingPathComponent(".corespice-precision-" + UUID().uuidString).path
        let descriptor = Darwin.open(path, O_WRONLY | O_CREAT | O_EXCL, mode_t(0o600))
        guard descriptor >= 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
        entries.append(.init(destination: destination, staged: path))
        guard Darwin.close(descriptor) == 0 else { throw POSIXError(.init(rawValue: errno) ?? .EIO) }
        return path
    }

    func chargeHash(path: String, maximumBytes: UInt64, resources: any SPICESourceResourceAccounting) throws {
        try resources.checkCancellation()
        let attributes = try FileManager.default.attributesOfItem(atPath: path)
        guard let size = (attributes[.size] as? NSNumber)?.uint64Value, size <= maximumBytes else {
            throw CoreSpiceCLIOSDIError.incompleteReceipt("Staged precision output exceeds evidence ceiling")
        }
        try resources.chargeHashedBytes(size)
    }

    mutating func publish() throws {
        for entry in entries {
            // linkItem fails if the destination already exists, including a raced alias.
            try FileManager.default.linkItem(atPath: entry.staged, toPath: entry.destination)
            published.append(entry.destination)
        }
        for entry in entries { try FileManager.default.removeItem(atPath: entry.staged) }
        entries = []; published = []
    }

    mutating func failed(_ primary: any Error) throws -> Never {
        var failures: [String] = []
        for path in entries.map(\.staged) + published where FileManager.default.fileExists(atPath: path) {
            do { try FileManager.default.removeItem(atPath: path) }
            catch { failures.append("\(path): \(error)") }
        }
        entries = []; published = []
        guard failures.isEmpty else {
            throw CoreSpiceCLIOSDIError.incompleteReceipt("Precision publication failed: \(primary); cleanup failed: \(failures.joined(separator: "; "))")
        }
        throw primary
    }
}
