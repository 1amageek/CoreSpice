import CoreSpiceCompile
import CoreSpiceDevices
import CoreSpiceEvent

/// Forms b - A x in caller-admitted scratch without rounding each complex product.
enum CompensatedComplexResidual {
    static func evaluate(
        matrix: ComplexSparseMatrix, rhs: [ComplexPair], solution: [ComplexPair],
        into residual: inout [ComplexPair], cancellation: CancellationToken
    ) throws {
        let structure = matrix.structure
        for row in rhs.indices {
            if cancellation.isCancelled || Task.isCancelled { throw AnalysisError.cancelled }
            var real = try CompensatedValue(high: rhs[row].real)
            var imag = try CompensatedValue(high: rhs[row].imag)
            for i in structure.rowPointers[row]..<structure.rowPointers[row + 1] {
                let a = matrix.values[i]
                let x = solution[structure.columnIndices[i]]
                let ar = try CompensatedValue(high: a.real)
                let ai = try CompensatedValue(high: a.imag)
                let xr = try CompensatedValue(high: x.real)
                let xi = try CompensatedValue(high: x.imag)
                real = try real.subtracting(ar.multiplied(by: xr)).adding(ai.multiplied(by: xi))
                imag = try imag.subtracting(ar.multiplied(by: xi)).subtracting(ai.multiplied(by: xr))
            }
            residual[row] = ComplexPair(real: real.high + real.low, imag: imag.high + imag.low)
        }
    }
}
