import OSDIRuntime

/// Proof rules over SDK-validated, stateless OSDIPR1 records from a completed capture.
enum OSDIExteriorProgram {
    typealias R = OSDIExteriorRange
    typealias Failure = OSDIExteriorFailure
    static let none = Int(UInt32.max)

    /// Little-endian public format. No SDK layout, live storage or pointers are borrowed.
    struct Records {
        let bytes: [UInt8]
        let directory: Int
        func word(_ offset: Int) throws -> Int {
            guard offset >= 0, offset <= bytes.count - 4 else { throw Failure.invalidBinding }
            return Int(bytes[offset]) | Int(bytes[offset+1]) << 8 |
                Int(bytes[offset+2]) << 16 | Int(bytes[offset+3]) << 24
        }
        func bits(_ offset: Int) throws -> UInt64 {
            try UInt64(word(offset)) | UInt64(word(offset + 4)) << 32
        }
        func count(_ table: Int) throws -> Int { try word(directory + table * 16 + 8) }
        func row(_ table: Int, _ index: Int) throws -> Int {
            let header = directory + table * 16
            guard index >= 0, try index < count(table),
                  let offset = try Int(exactly: bits(header)), offset <= bytes.count else {
                throw Failure.invalidBinding
            }
            let stride = try word(header + 12)
            guard stride > 0, index < (bytes.count - offset) / stride else { throw Failure.invalidBinding }
            return offset + index * stride
        }
        func stringBytes(_ table: Int, _ start: Int, _ length: Int) throws -> ArraySlice<UInt8> {
            let count = try count(table)
            guard start >= 0, length >= 0, start <= count - length else { throw Failure.invalidBinding }
            if length == 0 { return bytes[0..<0] }
            let offset = try row(table, start)
            return bytes[offset..<(offset + length)]
        }
        func read(_ table: Int, _ index: Int, _ field: Int) throws -> Int {
            try word(row(table, index) + field * 4)
        }
    }

    static func scalar(_ kind: Int, _ bits: UInt64) -> R? {
        switch kind {
        case 1:
            let value = Double(bitPattern: bits)
            return value.isFinite ? R(value, value) : nil
        case 2:
            let value = Double(Int32(truncatingIfNeeded: bits))
            return R(value, value)
        case 3: return bits == 0 ? .zero : .one
        default: return nil
        }
    }

    /// Derives input facts in the same precedence as the SDK. Resolved defaults are prior roots.
    // FIXME(INCOMPLETE_IMPLEMENTATION): Unsupported string values
    // in cold exterior replay must not certify a demanded root or a control choice.
    // Full model qualification requires their original SDK input semantics.
    static func input(_ p: Records, _ u: Records, _ row: Int, initializing: Bool, roots: borrowing [R?],
        raw: (Int) throws -> R, tick: (Int) throws -> Void) throws -> R? {
        let kind = try p.word(row+8), index = try p.word(row+12), aux = try p.word(row+16)
        switch kind {
        case 1, 2, 15:
            let parameter = try p.row(8, index)
            let id = try p.word(parameter), scope = try p.word(parameter + 4)
            let type = try p.word(parameter + 8), flags = try p.word(parameter + 20)
            var own: UInt64?, model: UInt64?
            for j in 0..<(try u.count(0)) {
                try tick(1)
                let fact = try u.row(0, j)
                guard try u.word(fact + 4) == 1 else { continue }
                let key = try u.word(fact)
                if key == index { own = try u.bits(fact+8) }
                if scope == 2, try p.read(8, key, 0) == id, try p.read(8, key, 1) == 1 {
                    model = try u.bits(fact+8)
                }
            }
            if kind == 15 { return own == nil ? .zero : .one }
            if kind == 2 {
                let stage = try p.word(row)
                return own != nil || (stage != 0 && model != nil) ? .one : .zero
            }
            if let own { return scalar(type, own) }
            if flags == 1 {
                let bits = try model ?? p.bits(parameter + 24)
                return scalar(type, bits)
            }
            if aux == none { return scalar(type, 0) }
            return roots.indices.contains(aux) ? roots[aux] : nil
        case 3: return try scalar(1, u.bits(16))
        case 4: return .whole
        case 5: return initializing ? .zero : .one
        case 6: return .zero
        case 8, 12, 13, 14:
            let name = try p.stringBytes(10, index, aux)
            let type = try p.read(0, p.word(row + 4), 0)
            for j in 0..<(try u.count(1)) {
                try tick(1)
                let fact = try u.row(1, j)
                guard try u.word(fact + 4) == aux else { continue }
                try tick(aux)
                let key = try u.stringBytes(3, u.word(fact), aux)
                guard name.elementsEqual(key) else { continue }
                if kind >= 13, try u.word(fact + 8) != 1 { continue }
                guard try u.word(fact + 12) == 1 else { break }
                if kind == 12 || kind == 14 { return .one }
                return try scalar(type, u.bits(fact + 16))
            }
            return scalar(type, 0)
        case 9:
            try tick(aux)
            let name = try p.stringBytes(10, index, aux)
            if name.elementsEqual("tran".utf8) { return .one }
            if initializing && (name.elementsEqual("ic".utf8) || name.elementsEqual("static".utf8)) { return .one }
            return .zero
        case 7: return try index < u.word(24) ? .one : .zero
        case 10:
            if index == aux { return .zero }
            let a = try index == none ? R.zero : raw(index)
            let b = try aux == none ? R.zero : raw(aux)
            return a + (-b)
        case 11: return roots.indices.contains(index) ? roots[index] : nil
        default: return nil
        }
    }

    /// Checks all three stages, with simultaneous phi transfer and bounded control flow.
    static func check(program p: Records, setup u: Records, initializing: Bool, maxSteps: UInt64,
        workspace: Int, raw: (Int) throws -> R, tick: (Int) throws -> Void,
        emit: (Int, Int, R) throws -> Void) throws {
        let registers = try p.count(0), rootCount = try p.count(7)
        guard try p.word(8) == 1, try p.count(3) == 3, try u.word(0) == 1 else { throw Failure.invalidBinding }
        let slots = 2 * registers + rootCount
        guard slots <= workspace / MemoryLayout<R?>.stride else { throw Failure.capacityExceeded }
        try tick(slots)
        var values = [R?](repeating: nil, count: registers)
        var transfers = [R?](repeating: nil, count: registers)
        var roots = [R?](repeating: nil, count: rootCount)
        func get(_ index: Int) -> R? { values.indices.contains(index) ? values[index] : nil }
        func set(_ index: Int, _ value: R?) throws {
            guard values.indices.contains(index) else { throw Failure.invalidBinding }
            values[index] = value
        }
        for j in 0..<(try p.count(1)) {
            try tick(1)
            let offset = try p.row(1, j)
            try set(p.word(offset), scalar(p.word(offset+4), p.bits(offset+8)))
        }
        var remaining = maxSteps
        for stage in 0..<3 {
            guard try p.read(3, stage, 0) == stage + 1 else { throw Failure.invalidBinding }
            for j in 0..<(try p.count(2)) {
                try tick(1)
                let offset = try p.row(2, j)
                if try p.word(offset) != stage { continue }
                let value = try input(p, u, offset, initializing: initializing, roots: roots, raw: raw, tick: tick)
                try set(p.word(offset+4), value)
            }
            var block = try p.read(3, stage, 1), previous = none
            while true {
                guard remaining > 0 else { throw Failure.stepLimit }
                remaining -= 1
                try tick(1)
                let b = try p.row(4, block)
                guard try p.word(b) == stage else { throw Failure.invalidBinding }
                let first = try p.word(b+4), count = try p.word(b+8)
                let phi = try p.word(b+12), edges = try p.word(b+16)
                for pass in 0...1 {
                    for j in phi..<(phi + edges) {
                        try tick(1)
                        let edge = try p.row(6, j)
                        guard try p.word(edge+4) == previous else { continue }
                        let dest = try p.word(edge)
                        guard transfers.indices.contains(dest) else { throw Failure.invalidBinding }
                        if pass == 0 { transfers[dest] = try get(p.word(edge+8)) }
                        else { try set(dest, transfers[dest]) }
                    }
                }
                for j in first..<(first + count) {
                    guard remaining > 0 else { throw Failure.stepLimit }
                    remaining -= 1
                    let ins = try p.row(5, j)
                    let op = try p.word(ins)
                    try tick(op == 67 ? 65 : 1)
                    guard op != 73 else { throw Failure.modelStatus }
                    let a = try p.word(ins+8), b = try p.word(ins+12), c = try p.word(ins+16)
                    let result = R.apply(op, get(a), get(b), get(c))
                    try set(p.word(ins+4), result)
                }
                let terminator = try p.word(b+20)
                if terminator == 0 { break }
                previous = block
                if terminator == 1 { block = try p.word(b+28) }
                else {
                    guard terminator == 2, let guardValue = try get(p.word(b+24)),
                          guardValue == .one || guardValue == .zero else { throw Failure.unprovedGuard }
                    block = try p.word(b + (guardValue == .one ? 28 : 32))
                }
            }
            for j in roots.indices {
                try tick(1)
                let root = try p.row(7, j)
                guard try p.word(root) == stage else { continue }
                let kind = try p.word(root+4)
                let value = try get(p.word(root+8))
                roots[j] = value
                if kind == 5 { continue }
                guard let value, value.valid else { throw Failure.unprovedDomain }
                switch kind {
                case 1, 2: try emit(kind, p.word(root+12), value)
                case 3, 4: break
                case 7 where value.lower > 0: break
                default: throw Failure.unprovedDomain
                }
            }
        }
    }
}
