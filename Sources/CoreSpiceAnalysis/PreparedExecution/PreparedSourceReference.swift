import CoreSpiceDevices

/// An immutable original source value with admission preceding owner allocation.
package final class PreparedSourceReference<Source: BoundDevice>: Sendable {
    let source: Source
    private let lease: any Sendable

    private init(source: Source, lease: any Sendable) {
        self.source = source
        self.lease = lease
    }

    package static func retainedByteCount() throws -> Int {
        let alignment = max(MemoryLayout<Source>.alignment, MemoryLayout<any Sendable>.alignment)
        let sourceStart = try rounded(16, to: MemoryLayout<Source>.alignment)
        let sourceEnd = try TransientExecutionBudget.add(sourceStart, MemoryLayout<Source>.stride,
            "prepared source payload")
        let leaseStart = try rounded(sourceEnd, to: MemoryLayout<any Sendable>.alignment)
        let fieldsEnd = try TransientExecutionBudget.add(leaseStart, MemoryLayout<any Sendable>.stride,
            "prepared source lease")
        let paddedEnd = try rounded(fieldsEnd, to: alignment)
        return try TransientExecutionBudget.add(paddedEnd, MemoryLayout<Self>.stride,
            "prepared source reference")
    }

    private static func rounded(_ value: Int, to alignment: Int) throws -> Int {
        try TransientExecutionBudget.add(value, alignment - 1,
            "prepared source alignment") / alignment * alignment
    }

    package static func retaining(_ source: Source,
        control: any NumericalStateValidationControlling) throws -> PreparedSourceReference {
        try control.checkpoint(workUnits: 0)
        let lease = try control.reserveStorage(byteCount: retainedByteCount())
        let reference = PreparedSourceReference(source: source, lease: lease)
        try control.checkpoint(workUnits: 0)
        return reference
    }
}
