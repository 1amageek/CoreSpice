import CoreSpiceDevices

/// Exact sign of a sum of three finite twofold times, in units of 2^-1074.
internal enum NativePrescribedVoltageTime {
    typealias Digits = InlineArray<33, Int128>
    static let workspaceBytes = MemoryLayout<Digits>.stride

    /// Returns the sign of start + duration - cut without rounding a time.
    static func compare(_ start: CompensatedValue, _ duration: CompensatedValue, _ cut: CompensatedValue) -> Int {
        var bins = Digits(repeating: 0)
        func add(_ value: Double) {
            let exponent = Int(value.exponentBitPattern)
            let shift = max(0, exponent - 1)
            let significand = value.significandBitPattern | (exponent == 0 ? 0 : 1 << 52)
            let term = Int128(significand) << (shift % 64)
            // Six 53-bit terms with at most 63 extra bits fit even with incoming carry.
            bins[shift / 64] += value.sign == .minus ? -term : term
        }
        add(start.high)
        add(start.low)
        add(duration.high)
        add(duration.low)
        add(-cut.high)
        add(-cut.low)
        var carry: Int128 = 0
        var residue: UInt64 = 0
        for index in bins.indices {
            let value = bins[index] + carry
            residue |= UInt64(truncatingIfNeeded: value)
            carry = value >> 64
        }
        return carry < 0 ? -1 : (residue == 0 && carry == 0 ? 0 : 1)
    }
}
