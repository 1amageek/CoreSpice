import CoreSpiceDevices

/// Immutable views share one exactly sized buffer and its invocation reservation.
package struct PreparedExecutionTable<Element: Sendable>: RandomAccessCollection, Sendable {
    private final class Storage: Sendable {
        let values: UniqueArray<Element>
        let lease: any Sendable

        init(values: consuming UniqueArray<Element>, lease: any Sendable) {
            self.values = values
            self.lease = lease
        }
    }

    private let storage: Storage

    package static func retainedByteCount(capacity: Int) throws -> Int {
        guard capacity >= 0 else {
            throw TransientExecutionError.invalidLimit(name: "preparedTableCapacity", value: capacity)
        }
        let payload = try TransientExecutionBudget.multiply(capacity, MemoryLayout<Element>.stride,
            "prepared table payload")
        let metadata = MemoryLayout<UniqueArray<Element>>.stride + MemoryLayout<any Sendable>.stride
            + MemoryLayout<Self>.stride + 16
        return try TransientExecutionBudget.add(payload, metadata, "prepared table storage")
    }

    package init(capacity: Int, control: any NumericalStateValidationControlling,
                 initialize: (inout OutputSpan<Element>) throws -> Void) throws {
        try control.checkpoint(workUnits: 0)
        let lease = try control.reserveStorage(byteCount: Self.retainedByteCount(capacity: capacity))
        let values = try UniqueArray<Element>(capacity: capacity, initializingWith: initialize)
        try control.checkpoint(workUnits: 0)
        storage = Storage(values: consume values, lease: lease)
    }

    package var startIndex: Int { 0 }
    package var endIndex: Int { storage.values.count }
    package var capacity: Int { storage.values.capacity }
    package subscript(index: Int) -> Element { storage.values[index] }

    package func forEachBorrowing(_ body: (borrowing Element) throws -> Void) rethrows {
        try Self.traverse(storage.values, body)
    }

    private static func traverse(_ values: borrowing UniqueArray<Element>,
        _ body: (borrowing Element) throws -> Void) rethrows {
        let span = values.span
        for index in span.indices { try body(span[index]) }
    }

    package func withElement<Result>(at index: Int,
        _ body: (borrowing Element) throws -> Result) rethrows -> Result {
        try Self.read(storage.values, at: index, body)
    }

    private static func read<Result>(_ values: borrowing UniqueArray<Element>, at index: Int,
        _ body: (borrowing Element) throws -> Result) rethrows -> Result {
        try body(values.span[index])
    }
}
