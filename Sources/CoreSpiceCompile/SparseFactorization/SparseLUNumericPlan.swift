/// Completed immutable plan and its admitted array storage, shared by copied solver values.
struct SparseLUNumericPlan: Sendable {
    let columns: [SparseLUColumnPlan]
    let storageLease: (any Sendable)?
}
