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
}
