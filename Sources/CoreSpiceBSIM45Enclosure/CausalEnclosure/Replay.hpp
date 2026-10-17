#ifndef CORE_SPICE_BSIM45_REPLAY_HPP
#define CORE_SPICE_BSIM45_REPLAY_HPP
#include "ReplayScalar.hpp"
#include <cmath>
#include <limits>
#include <vector>
#include <memory>
#include <algorithm>

namespace core_spice::bsim45::replay {
using Scalar = ReplayScalar;
enum class Comparison { equal, notEqual, less, lessEqual, greater, greaterEqual };

/// Checked scalar execution and deterministic branch-prefix replay for generated source.
class Replay {
public:
    using E = CausalEnclosure;
    struct Failure { E::Status status; enclosure::Status arithmetic; std::uint32_t site; };
    struct Decision { std::uint32_t site; std::uint8_t value; };
    const E::Limits& limits;
    E::Budget& budget;
    std::vector<Decision>& choices;
    std::size_t decision{0};
    void* geometryStorage{nullptr};
    std::size_t geometryBytes{0};
    bool geometryAllocated{false};

    Replay(const E::Limits& l, E::Budget& b, std::vector<Decision>& c,
           bool derivatives = false, std::size_t baseBytes = 0)
        : limits(l), budget(b), choices(c), derivativeMode(derivatives), baseStorageBytes(baseBytes) {}
    [[noreturn]] void fail(E::Status status, std::uint32_t site = UINT32_MAX,
                          enclosure::Status arithmetic = enclosure::Status::ok) const {
        throw Failure{status, arithmetic, site};
    }
    void checkpoint() {
        if (budget.checkpoint) {
            const auto status = budget.checkpoint(budget.context);
            if (status != E::Status::ok) fail(status);
        }
    }
    void charge(std::uint64_t amount = 1) {
        checkpoint();
        if (amount > limits.maximumWorkUnits || budget.workUnits > limits.maximumWorkUnits - amount)
            fail(E::Status::capacity);
        budget.workUnits += amount;
    }
    void iteration() { charge(); }
    enclosure::Interval get(Scalar value, std::uint32_t site = UINT32_MAX) const {
        if (!value.initialized) fail(E::Status::notCertified, site);
        if (value.gradientIndex != UINT32_MAX && (!derivativeMode || value.gradientIndex >= gradientCount))
            fail(E::Status::internalFailure, site);
        return value.value;
    }
    Scalar checked(enclosure::Status status, enclosure::Interval value, std::uint32_t site = UINT32_MAX) const {
        if (status != enclosure::Status::ok) {
            if (status == enclosure::Status::unsupported_environment) fail(E::Status::unsupportedEnvironment, site, status);
            fail(E::Status::arithmeticFailure, site, status);
        }
        return Scalar{value, true};
    }
    Scalar literal(double value) {
        charge(); enclosure::Interval out;
        const auto status = enclosure::point(value, out);
        return checked(status, out);
    }
    Scalar scalar(Scalar value) { (void)get(value); return value; }
    template<class T> Scalar scalar(T value) {
        static_assert(std::numeric_limits<T>::is_integer);
        if (value < -9007199254740991.0 || value > 9007199254740991.0) fail(E::Status::notCertified);
        return literal(static_cast<double>(value));
    }
    Scalar input(enclosure::Interval value) {
        charge(); enclosure::Interval out;
        const auto status = enclosure::make(value.lower, value.upper, out);
        return checked(status, out);
    }
    Scalar add(Scalar a, Scalar b, std::uint32_t site) {
        charge(); enclosure::Interval out;
        const auto status = enclosure::add(get(a, site), get(b, site), out);
        auto result = checked(status, out, site);
        return binaryJet(a, b, result, Binary::add, site);
    }
    Scalar sub(Scalar a, Scalar b, std::uint32_t site) {
        charge(); enclosure::Interval out;
        const auto status = enclosure::sub(get(a, site), get(b, site), out);
        auto result = checked(status, out, site);
        return binaryJet(a, b, result, Binary::subtract, site);
    }
    Scalar mul(Scalar a, Scalar b, std::uint32_t site) {
        charge(); enclosure::Interval out;
        const auto status = enclosure::mul(get(a, site), get(b, site), out);
        auto result = checked(status, out, site);
        return binaryJet(a, b, result, Binary::multiply, site);
    }
    Scalar div(Scalar a, Scalar b, std::uint32_t site) {
        charge(); enclosure::Interval out;
        const auto status = enclosure::div(get(a, site), get(b, site), out);
        auto result = checked(status, out, site);
        return binaryJet(a, b, result, Binary::divide, site);
    }
    Scalar exp(Scalar a, std::uint32_t site) {
        charge(); enclosure::Interval out;
        const auto status = enclosure::exp(get(a, site), out);
        auto result = checked(status, out, site);
        return unaryJet(a, result, Unary::exponential, site);
    }
    Scalar log(Scalar a, std::uint32_t site) {
        charge(); enclosure::Interval out;
        const auto status = enclosure::log(get(a, site), out);
        auto result = checked(status, out, site);
        return unaryJet(a, result, Unary::logarithm, site);
    }
    Scalar sqrt(Scalar a, std::uint32_t site) {
        charge(); enclosure::Interval out;
        const auto status = enclosure::sqrt(get(a, site), out);
        auto result = checked(status, out, site);
        return unaryJet(a, result, Unary::squareRoot, site);
    }
    Scalar abs(Scalar a, std::uint32_t site) {
        charge(); enclosure::Interval out;
        const auto status = enclosure::abs(get(a, site), out);
        auto result = checked(status, out, site);
        return unaryJet(a, result, Unary::absolute, site);
    }
    Scalar power(Scalar a, Scalar b, std::uint32_t site) {
        charge(); enclosure::Interval out;
        const auto status = enclosure::pow_positive(get(a, site), get(b, site), out);
        auto result = checked(status, out, site);
        return binaryJet(a, b, result, Binary::power, site);
    }
    Scalar atanZero(Scalar a, std::uint32_t site) {
        charge(); const auto value = get(a, site);
        if (dependent(a)) fail(E::Status::seamNotCertified, site);
        if (value.lower != 0 || value.upper != 0) fail(E::Status::unsupportedProfile, site);
        return literal(0);
    }
    int integer(Scalar a, std::uint32_t site) {
        charge(); const auto value = get(a, site);
        if (dependent(a)) fail(E::Status::seamNotCertified, site);
        if (value.lower < std::numeric_limits<int>::min() || value.upper > std::numeric_limits<int>::max())
            fail(E::Status::invalidInput, site);
        const double lower = std::trunc(value.lower), upper = std::trunc(value.upper);
        if (lower != upper) fail(E::Status::notCertified, site);
        return static_cast<int>(lower);
    }
    bool compare(Comparison operation, Scalar a, Scalar b, std::uint32_t site) {
        return compareCore(operation, a, b, site, false);
    }
    /// Only the pinned Vdseff two-formula identity admits this overlapping guard.
    bool vdseffStability(Scalar t, Scalar zero, Scalar va, Scalar delta, std::uint32_t site) {
        const auto x = get(t, site), z = get(zero, site);
        bool smoothEquivalent = false;
        if ((dependent(t) || dependent(zero)) && !(x.upper < z.lower || x.lower > z.upper)) {
            charge(2);
            const auto a = get(va, site), d = get(delta, site);
            if (z.lower != 0 || z.upper != 0 || a.lower <= 0 || d.lower <= 0
                || delta.gradientIndex != UINT32_MAX) fail(E::Status::seamNotCertified, site);
            smoothEquivalent = true;
        }
        return compareCore(Comparison::greaterEqual, t, zero, site, smoothEquivalent);
    }
    /// The pinned Vdseff source identity proves this one clamp false on its positive domain.
    bool vdseffUpperBound(Scalar value, Scalar drain, Scalar va, Scalar delta, std::uint32_t site) {
        const auto f = get(value, site), d = get(drain, site);
        if ((dependent(value) || dependent(drain)) && !(f.upper < d.lower || f.lower > d.upper)) {
            charge(4); // Three relation hypotheses and the original comparison.
            const auto a = get(va, site), parameter = get(delta, site);
            if (a.lower <= 0 || d.lower <= 0 || parameter.lower <= 0
                || delta.gradientIndex != UINT32_MAX) fail(E::Status::seamNotCertified, site);
            return false;
        }
        return compareCore(Comparison::greater, value, drain, site, false);
    }
    /// Contract only the pinned diff value; its original full jet remains intact.
    Scalar vdseffDifference(Scalar drain, Scalar effective, Scalar saturation, Scalar delta, std::uint32_t site) {
        auto result = sub(drain, effective, site);
        if (!derivativeMode) return result;
        charge(3);
        const auto a = get(saturation, site), d = get(drain, site), parameter = get(delta, site);
        if (a.lower <= 0 || d.lower <= 0 || parameter.lower <= 0
            || delta.gradientIndex != UINT32_MAX) fail(E::Status::seamNotCertified, site);
        const auto lower = differenceCorner(a.upper, d.lower, parameter.lower, site);
        const auto upper = differenceCorner(a.lower, d.upper, parameter.upper, site);
        charge();
        I contracted;
        const auto status = enclosure::intersection(get(result, site), {lower.lower, upper.upper}, contracted);
        if (status == enclosure::Status::domain) fail(E::Status::notCertified, site, status);
        result.value = intervalResult(status, contracted, site);
        return result;
    }
    /// Only the source-audited convergence subtree may borrow this value-only scope.
    class ConvergenceScope {
        friend class Replay;
        Replay& owner;
        bool previous;
        explicit ConvergenceScope(Replay& replay) noexcept
            : owner(replay), previous(replay.convergenceValuesActive) { owner.convergenceValuesActive = true; }
    public:
        ConvergenceScope(const ConvergenceScope&) = delete;
        ConvergenceScope& operator=(const ConvergenceScope&) = delete;
        ~ConvergenceScope() noexcept { owner.convergenceValuesActive = previous; }
    };
    ConvergenceScope convergenceValues() noexcept { return ConvergenceScope{*this}; }

    Scalar biasInput(enclosure::Interval value, std::size_t coordinate, bool active) {
        auto result = input(value);
        if (!derivativeMode || !active) return result;
        if (coordinate >= 13) fail(E::Status::invalidInput);
        chargeComponents(1);
        Gradient gradient{};
        gradient[coordinate] = {1, 1};
        return append(result, gradient);
    }
    enclosure::Interval partial(Scalar value, std::size_t coordinate) const {
        (void)get(value);
        if (coordinate >= 13) fail(E::Status::invalidInput);
        return value.gradientIndex == UINT32_MAX ? enclosure::Interval{0, 0}
            : gradients[value.gradientIndex][coordinate];
    }

private:
    using I = enclosure::Interval;
    using Gradient = std::array<I, 13>;
    enum class Binary { add, subtract, multiply, divide, power };
    enum class Unary { exponential, logarithm, squareRoot, absolute };
    bool derivativeMode{false}, convergenceValuesActive{false};
    std::size_t baseStorageBytes{0}, gradientCount{0}, gradientCapacity{0};
    // This replay exclusively owns all initialized tuples. Indices never escape;
    // no arena reference survives growth, and unique_ptr destroys each buffer once.
    std::unique_ptr<Gradient[]> gradients;

    bool dependent(Scalar value) const {
        return derivativeMode && !convergenceValuesActive && value.gradientIndex != UINT32_MAX;
    }
    std::size_t bytesFor(std::size_t count) const {
        if (count > std::numeric_limits<std::size_t>::max() / sizeof(Gradient)) fail(E::Status::capacity);
        return count * sizeof(Gradient);
    }
    void chargeComponents(std::size_t count) {
        if (count > std::numeric_limits<std::uint64_t>::max() / 26) fail(E::Status::capacity);
        charge(static_cast<std::uint64_t>(count) * 26);
    }
    void grow() {
        if (gradientCapacity == UINT32_MAX) fail(E::Status::capacity);
        const auto next = gradientCapacity == 0 ? std::size_t{1}
            : (gradientCapacity > UINT32_MAX / 2 ? std::size_t{UINT32_MAX} : gradientCapacity * 2);
        const auto oldBytes = bytesFor(gradientCapacity), newBytes = bytesFor(next);
        if (baseStorageBytes > limits.maximumStorageBytes
            || oldBytes > limits.maximumStorageBytes - baseStorageBytes
            || newBytes > limits.maximumStorageBytes - baseStorageBytes - oldBytes)
            fail(E::Status::capacity);
        budget.peakStorageBytes = std::max(budget.peakStorageBytes, baseStorageBytes + oldBytes + newBytes);
        chargeComponents(next); // All new interval endpoints are initialized before publication.
        auto nextBuffer = std::unique_ptr<Gradient[]>(new Gradient[next]);
        checkpoint();
        for (std::size_t start = 0; start < gradientCount;) {
            const auto count = std::min(std::size_t{256}, gradientCount - start);
            chargeComponents(count);
            for (std::size_t n = 0; n < count; ++n) nextBuffer[start + n] = gradients[start + n];
            start += count;
        }
        checkpoint();
        gradients = std::move(nextBuffer);
        gradientCapacity = next;
    }
    Scalar append(Scalar result, const Gradient& gradient) {
        if (!derivativeMode || gradientCount >= UINT32_MAX) fail(E::Status::capacity);
        if (gradientCount == gradientCapacity) grow();
        chargeComponents(1);
        gradients[gradientCount] = gradient;
        result.gradientIndex = static_cast<std::uint32_t>(gradientCount++);
        checkpoint();
        return result;
    }
    bool compareCore(Comparison operation, Scalar a, Scalar b, std::uint32_t site, bool smoothEquivalent) {
        charge(); const auto x = get(a, site), y = get(b, site);
        if (!smoothEquivalent && (dependent(a) || dependent(b)) && !(x.upper < y.lower || x.lower > y.upper))
            fail(E::Status::seamNotCertified, site);
        bool certainTrue = false, certainFalse = false;
        switch (operation) {
        case Comparison::equal:
            certainTrue = x.lower == x.upper && y.lower == y.upper && x.lower == y.lower;
            certainFalse = x.upper < y.lower || x.lower > y.upper; break;
        case Comparison::notEqual:
            certainFalse = x.lower == x.upper && y.lower == y.upper && x.lower == y.lower;
            certainTrue = x.upper < y.lower || x.lower > y.upper; break;
        case Comparison::less: certainTrue = x.upper < y.lower; certainFalse = x.lower >= y.upper; break;
        case Comparison::lessEqual: certainTrue = x.upper <= y.lower; certainFalse = x.lower > y.upper; break;
        case Comparison::greater: certainTrue = x.lower > y.upper; certainFalse = x.upper <= y.lower; break;
        case Comparison::greaterEqual: certainTrue = x.lower >= y.upper; certainFalse = x.upper < y.lower; break;
        }
        if (certainTrue) return true;
        if (certainFalse) return false;
        if (decision == choices.size()) {
            if (choices.size() >= limits.maximumBranchDecisions) fail(E::Status::capacity, site);
            choices.push_back({site, 0});
        }
        if (choices[decision].site != site) fail(E::Status::notCertified, site);
        return choices[decision++].value != 0;
    }
    I intervalResult(enclosure::Status status, I result, std::uint32_t site) const {
        return get(checked(status, result, site), site);
    }
    I iadd(I a, I b, std::uint32_t site) {
        charge(); I out; const auto status = enclosure::add(a, b, out); return intervalResult(status, out, site);
    }
    I isub(I a, I b, std::uint32_t site) {
        charge(); I out; const auto status = enclosure::sub(a, b, out); return intervalResult(status, out, site);
    }
    I imul(I a, I b, std::uint32_t site) {
        charge(); I out; const auto status = enclosure::mul(a, b, out); return intervalResult(status, out, site);
    }
    I idiv(I a, I b, std::uint32_t site) {
        charge(); I out; const auto status = enclosure::div(a, b, out); return intervalResult(status, out, site);
    }
    I ilog(I a, std::uint32_t site) {
        charge(); I out; const auto status = enclosure::log(a, out); return intervalResult(status, out, site);
    }
    I isqrt(I a, std::uint32_t site) {
        charge(); I out; const auto status = enclosure::sqrt(a, out); return intervalResult(status, out, site);
    }
    I differenceCorner(double saturation, double drain, double delta, std::uint32_t site) {
        const I a{saturation, saturation}, d{drain, drain}, parameter{delta, delta};
        const auto offset = isub(a, d, site);
        const auto t = isub(offset, parameter, site), b = iadd(offset, parameter, site);
        const auto radius = isqrt(iadd(imul(t, t, site), imul(imul({4, 4}, parameter, site), a, site), site), site);
        if (b.lower >= 0) return idiv(imul(imul({2, 2}, parameter, site), d, site), iadd(radius, b, site), site);
        return idiv(isub(radius, b, site), {2, 2}, site);
    }
    Scalar binaryJet(Scalar a, Scalar b, Scalar result, Binary operation, std::uint32_t site) {
        if (!dependent(a) && !dependent(b)) return result;
        const auto x = get(a, site), y = get(b, site), value = get(result, site);
        chargeComponents(1);
        Gradient gradient;
        I logarithm{};
        if (operation == Binary::power) logarithm = ilog(x, site);
        for (std::size_t n = 0; n < 13; ++n) {
            const auto da = partial(a, n), db = partial(b, n);
            switch (operation) {
            case Binary::add: gradient[n] = iadd(da, db, site); break;
            case Binary::subtract: gradient[n] = isub(da, db, site); break;
            case Binary::multiply:
                gradient[n] = iadd(imul(da, y, site), imul(x, db, site), site); break;
            case Binary::divide:
                gradient[n] = idiv(isub(da, imul(value, db, site), site), y, site); break;
            case Binary::power:
                gradient[n] = imul(value, iadd(imul(db, logarithm, site),
                    imul(y, idiv(da, x, site), site), site), site); break;
            }
        }
        return append(result, gradient);
    }
    Scalar unaryJet(Scalar a, Scalar result, Unary operation, std::uint32_t site) {
        if (!dependent(a)) return result;
        const auto x = get(a, site), value = get(result, site);
        if (operation == Unary::squareRoot && x.lower <= 0) fail(E::Status::seamNotCertified, site);
        if (operation == Unary::absolute && !(x.lower > 0 || x.upper < 0)) fail(E::Status::seamNotCertified, site);
        if (operation == Unary::absolute && x.lower > 0) { result.gradientIndex = a.gradientIndex; return result; }
        I denominator{};
        if (operation == Unary::squareRoot) denominator = imul({2, 2}, value, site);
        chargeComponents(1);
        Gradient gradient;
        for (std::size_t n = 0; n < 13; ++n) {
            const auto da = partial(a, n);
            switch (operation) {
            case Unary::exponential: gradient[n] = imul(value, da, site); break;
            case Unary::logarithm: gradient[n] = idiv(da, x, site); break;
            case Unary::squareRoot: gradient[n] = idiv(da, denominator, site); break;
            case Unary::absolute: gradient[n] = isub({0, 0}, da, site); break;
            }
        }
        return append(result, gradient);
    }
};
}
#endif
