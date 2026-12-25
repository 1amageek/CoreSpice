import Testing
@testable import CoreSpiceOSDI

@Suite("Unbounded source-law checks", .timeLimit(.minutes(1)))
struct OSDIExteriorRangeTests {
    typealias R = OSDIExteriorRange

    @Test func nonlinearTailsAndHiddenRoot() throws {
        for ray in [R(-.infinity, -2), R(2, .infinity)] {
            let quadratic = ray * ray + R(-1, -1)
            #expect(quadratic.lower > 0)
            let cubic = quadratic * (ray + R(-100, -100))
            #expect(cubic.excludesZero == (ray.upper < 0))
        }
        #expect(!(R.whole * R.whole).excludesZero)
        #expect((R.whole * .zero) == .zero)
    }

    @Test func rationalAndTranscendentalDomains() throws {
        let ray = R(2, .infinity)
        #expect(R.apply(47, .one, .whole, nil) == nil)
        #expect(try #require(R.apply(47, ray, R(2, 4), nil)).lower > 0)
        #expect(try #require(R.apply(14, ray, nil, nil)).lower > 2)
        #expect(try #require(R.apply(16, ray, nil, nil)).lower >= 0)
        #expect(R.apply(16, R(0, 1), nil, nil) == nil)
        #expect(R.apply(67, R(-2, -1), R(0.5, 0.5), nil) == nil)
        #expect(try #require(R.apply(67, R(-3, -2), R(2, 2), nil)).lower > 0)
        #expect(R.apply(13, .whole, nil, nil) == nil)
    }

    @Test func integerControlUsesCheckedWorkerSemantics() {
        let negative = R(-1, -1), high = R(2147483647, 2147483647)
        #expect(R.apply(34, high, .one, nil) == R(-2147483648, -2147483648))
        #expect(R.apply(40, negative, .one, nil) == high)
        #expect(R.apply(38, negative, .zero, nil) == nil)
        #expect(R.apply(39, negative, R(32, 32), nil) == nil)
        #expect(R.apply(5, R(-0.5, -0.5), nil, nil) == negative)
        #expect(R.apply(6, R(0.5, 1), nil, nil) == nil)
        #expect(R.apply(19, R(8, 8), nil, nil) == R(4, 4))
    }

    @Test func guardsKeepEqualityAndDiscardOnlyUnselectedPoison() throws {
        #expect(R.apply(53, .one, .one, nil) == .zero)
        #expect(R.apply(56, .one, .one, nil) == .one)
        #expect(R.apply(58, R(1, 2), .one, nil) == nil)
        #expect(R.apply(74, .zero, nil, .one) == .one)
        #expect(R.apply(74, .one, nil, .one) == nil)
        #expect(R.apply(74, R(0, 1), .one, .zero) == nil)
    }

    @Test func exactPoolBytesSurviveSelectionAndRejectInvalidSlices() throws {
        typealias P = OSDIExteriorProgram
        typealias V = P.Value
        func pool(_ text: [UInt8]) -> P.Records {
            var header = [UInt8](repeating: 0, count: 16)
            header[0] = 16
            header[8] = UInt8(text.count)
            header[12] = 1
            return P.Records(bytes: header + text, directory: 0)
        }
        let program = pool([65,0,66]), setup = pool([65,0,98])
        let key: UInt64 = 3 << 32
        let x = try P.scalar(4, key, pool: program, table: 0)
        let y = try P.scalar(4, key, pool: setup, table: 0)
        var units = 0
        func tick(_ count: Int) { units += count }
        let chosen = try V.apply(74, .one, x, nil, tick: tick)
        let forwarded = try V.apply(12, chosen, nil, nil, tick: tick)
        #expect(try V.apply(59, forwarded, x, nil, tick: tick)?.interval == .one)
        #expect(try V.apply(63, forwarded, y, nil, tick: tick)?.interval == .one)
        #expect(units == 6)
        let empty = try P.scalar(4, 0, pool: setup, table: 0)
        #expect(try V.apply(59, empty, x, nil, tick: tick)?.interval == .zero)
        #expect(try V.apply(59, empty, nil, nil, tick: tick)?.interval == nil)
        #expect(throws: OSDIExteriorFailure.invalidBinding) { try P.scalar(4, key+1, pool: setup, table: 0) }
    }

    @Test func checkedPowerDomainsAndLogarithmicSigns() throws {
        #expect(R.apply(67, .whole, .zero, nil) == .one)
        #expect(R.apply(67, .zero, R(0.5, 1), nil) == .zero)
        #expect(R.apply(67, R(0, 1), R(0.5, 1), nil) == R(0, 1))
        #expect(R.apply(67, R(0, 1), R(-1, 0), nil) == nil)
        #expect(R.apply(67, .whole, R(-2, -2), nil) == nil)
        #expect(R.apply(67, R(-1, 1), R(2, 2), nil)?.lower == 0)
        let huge = Double(Int64.min)
        #expect(R.apply(67, .one, R(huge, huge), nil) == .one)
        #expect(R.apply(67, R(2, .infinity), R(0.5, 1), nil)?.lower == 1)
        #expect(R.apply(67, R(2, .infinity), R(-0.5, -0.1), nil)?.upper == 1)
        for op in [16, 18] {
            let positive = try #require(R.apply(op, R(2, .infinity), nil, nil))
            let negative = try #require(R.apply(op, R(0.1, 0.5), nil, nil))
            let limit = op == 16 ? 0.694 : 0.302
            #expect(positive.lower > 0 && positive.lower <= limit)
            #expect(negative.upper < 0 && negative.upper >= -limit)
            #expect(R.apply(op, .one, nil, nil) == .zero)
        }
    }

    @Test func onlyDefinedIdenticalRegistersJustifyDiagonalGuards() throws {
        typealias V = OSDIExteriorProgram.Value
        func evaluate(_ op: Int, _ x: R?, same: Bool) throws -> R? {
            let a = x.map(V.range)
            let result = try V.apply(op, a, a, nil, sameRegister: same, tick: { _ in })
            return result?.interval
        }
        for op in [45, 53, 54, 55, 56, 58, 62] {
            let expected = [55, 56, 58].contains(op) ? R.one : R.zero
            #expect(try evaluate(op, .whole, same: true) == expected)
            #expect(try evaluate(op, .whole, same: false) != expected)
            #expect(try evaluate(op, nil, same: true) == nil)
        }
        #expect(try evaluate(46, .whole, same: true)?.lower == 0)
        #expect(try evaluate(46, .whole, same: false)?.lower == -.infinity)
        #expect(try evaluate(47, .whole, same: true) == nil)
        #expect(try evaluate(47, R(2, .infinity), same: true) == .one)
    }

    @Test func tangentChecksTranslatedPoleFacesBeforeTakingASign() throws {
        #expect(R.apply(24, .zero, nil, nil) == .zero)
        for x in [R(1.1, 1.2), R(3.3, 4), R(-3, -2)] {
            #expect(try #require(R.apply(24, x, nil, nil)).lower > 0)
            #expect(try #require(R.apply(24, -x, nil, nil)).upper < 0)
        }
        #expect(R.apply(24, R(3, 3.5), nil, nil)?.excludesZero == false)
        let half = 0x1.921fb54442d18p0
        for x in [R(half, half.nextUp), R(4.7, 4.8), R(-8, 8), R(3, .infinity), .whole] {
            #expect(R.apply(24, x, nil, nil) == nil)
        }
    }
}
