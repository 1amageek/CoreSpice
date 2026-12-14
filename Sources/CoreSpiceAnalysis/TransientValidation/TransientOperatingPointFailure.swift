/// Preserves a convergence failure thrown by the initial DC subanalysis.
package struct TransientOperatingPointFailure: Error {
    package let cause: AnalysisError
}
