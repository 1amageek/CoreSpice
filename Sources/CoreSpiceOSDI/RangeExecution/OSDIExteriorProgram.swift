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
            guard length <= bytes.count - offset, try word(directory + table * 16 + 12) == 1 else {
                throw Failure.invalidBinding
            }
            return bytes[offset..<(offset + length)]
        }
        func read(_ table: Int, _ index: Int, _ field: Int) throws -> Int {
            try word(row(table, index) + field * 4)
        }
    }

    /// Text is a borrow of the retained program or setup pool, never a Swift string.
    enum Value {
        case range(R)
        case text(ArraySlice<UInt8>)

        static let zero = Value.range(.zero)
        static let one = Value.range(.one)
        var interval: R? {
            guard case .range(let value) = self else { return nil }
            return value
        }

        static func apply(_ op: Int, _ a: Value?, _ b: Value?, _ c: Value?,
            sameRegister: Bool = false, tick: (Int) throws -> Void) throws -> Value? {
            if op == 12 { return a }
            if op == 74 {
                guard let condition = a?.interval else { return nil }
                return condition == .one ? b : (condition == .zero ? c : nil)
            }
            if op == 59 || op == 63 {
                guard case .text(let x) = a, case .text(let y) = b else { return nil }
                try tick(x.count == y.count ? x.count : 1)
                let equal = x.count == y.count && x.elementsEqual(y)
                return equal == (op == 59) ? .one : .zero
            }
            if sameRegister {
                return R.diagonal(op, a?.interval).map(Value.range)
            }
            return R.apply(op, a?.interval, b?.interval, c?.interval).map(Value.range)
        }
    }

    static func scalar(_ kind: Int, _ bits: UInt64, pool: Records, table: Int) throws -> Value? {
        switch kind {
        case 1:
            let value = Double(bitPattern: bits)
            return value.isFinite ? .range(R(value, value)) : nil
        case 2:
            let value = Double(Int32(truncatingIfNeeded: bits))
            return .range(R(value, value))
        case 3: return bits == 0 ? .zero : .one
        case 4:
            let offset = Int(UInt32(truncatingIfNeeded: bits))
            return try .text(pool.stringBytes(table, offset, Int(bits >> 32)))
        default: return nil
        }
    }

    /// Derives input facts in the same precedence as the SDK. Resolved defaults are prior roots.
    static func input(_ p: Records, _ u: Records, _ row: Int, initializing: Bool, roots: borrowing [Value?],
        raw: (Int) throws -> R, tick: (Int) throws -> Void) throws -> Value? {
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
            if let own { return try scalar(type, own, pool: u, table: 3) }
            if flags == 1 {
                if let model { return try scalar(type, model, pool: u, table: 3) }
                return try scalar(type, p.bits(parameter + 24), pool: p, table: 10)
            }
            if aux == none { return try scalar(type, 0, pool: u, table: 3) }
            return roots.indices.contains(aux) ? roots[aux] : nil
        case 3: return try scalar(1, u.bits(16), pool: u, table: 3)
        case 4: return .range(.whole)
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
                return try scalar(type, u.bits(fact + 16), pool: u, table: 3)
            }
            return try scalar(type, 0, pool: u, table: 3)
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
            return .range(a + (-b))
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
        guard slots <= workspace / MemoryLayout<Value?>.stride else { throw Failure.capacityExceeded }
        try tick(slots)
        var values = [Value?](repeating: nil, count: registers)
        var transfers = [Value?](repeating: nil, count: registers)
        var roots = [Value?](repeating: nil, count: rootCount)
        func get(_ index: Int) -> Value? { values.indices.contains(index) ? values[index] : nil }
        func set(_ index: Int, _ value: Value?) throws {
            guard values.indices.contains(index) else { throw Failure.invalidBinding }
            values[index] = value
        }
        for j in 0..<(try p.count(1)) {
            try tick(1)
            let offset = try p.row(1, j)
            try set(p.word(offset), scalar(p.word(offset+4), p.bits(offset+8), pool: p, table: 10))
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
                    try tick(op == 67 ? 128 : 1)
                    guard op != 73 else { throw Failure.modelStatus }
                    let a = try p.word(ins+8), b = try p.word(ins+12), c = try p.word(ins+16)
                    let result = try Value.apply(op, get(a), get(b), get(c), sameRegister: a == b, tick: tick)
                    try set(p.word(ins+4), result)
                }
                let terminator = try p.word(b+20)
                if terminator == 0 { break }
                previous = block
                if terminator == 1 { block = try p.word(b+28) }
                else {
                    guard terminator == 2, let guardValue = try get(p.word(b+24))?.interval,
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
                guard let value = value?.interval, value.valid else { throw Failure.unprovedDomain }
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
