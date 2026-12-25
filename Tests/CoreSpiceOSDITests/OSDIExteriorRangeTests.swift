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
}
