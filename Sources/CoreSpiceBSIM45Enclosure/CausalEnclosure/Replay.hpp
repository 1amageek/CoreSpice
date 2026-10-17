#ifndef CORE_SPICE_BSIM45_REPLAY_HPP
#define CORE_SPICE_BSIM45_REPLAY_HPP
#include "ReplayScalar.hpp"
#include <cmath>
#include <limits>
#include <vector>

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

    Replay(const E::Limits& l, E::Budget& b, std::vector<Decision>& c) : limits(l), budget(b), choices(c) {}
    [[noreturn]] void fail(E::Status status, std::uint32_t site = 0,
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
    enclosure::Interval get(Scalar value, std::uint32_t site = 0) const {
        if (!value.initialized) fail(E::Status::notCertified, site);
        return value.value;
    }
    Scalar checked(enclosure::Status status, enclosure::Interval value, std::uint32_t site = 0) const {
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
        return checked(status, out, site);
    }
    Scalar sub(Scalar a, Scalar b, std::uint32_t site) {
        charge(); enclosure::Interval out;
        const auto status = enclosure::sub(get(a, site), get(b, site), out);
        return checked(status, out, site);
    }
    Scalar mul(Scalar a, Scalar b, std::uint32_t site) {
        charge(); enclosure::Interval out;
        const auto status = enclosure::mul(get(a, site), get(b, site), out);
        return checked(status, out, site);
    }
    Scalar div(Scalar a, Scalar b, std::uint32_t site) {
        charge(); enclosure::Interval out;
        const auto status = enclosure::div(get(a, site), get(b, site), out);
        return checked(status, out, site);
    }
    Scalar exp(Scalar a, std::uint32_t site) {
        charge(); enclosure::Interval out;
        const auto status = enclosure::exp(get(a, site), out);
        return checked(status, out, site);
    }
    Scalar log(Scalar a, std::uint32_t site) {
        charge(); enclosure::Interval out;
        const auto status = enclosure::log(get(a, site), out);
        return checked(status, out, site);
    }
    Scalar sqrt(Scalar a, std::uint32_t site) {
        charge(); enclosure::Interval out;
        const auto status = enclosure::sqrt(get(a, site), out);
        return checked(status, out, site);
    }
    Scalar abs(Scalar a, std::uint32_t site) {
        charge(); enclosure::Interval out;
        const auto status = enclosure::abs(get(a, site), out);
        return checked(status, out, site);
    }
    Scalar power(Scalar a, Scalar b, std::uint32_t site) {
        charge(); enclosure::Interval out;
        const auto status = enclosure::pow_positive(get(a, site), get(b, site), out);
        return checked(status, out, site);
    }
    Scalar atanZero(Scalar a, std::uint32_t site) {
        charge(); const auto value = get(a, site);
        if (value.lower != 0 || value.upper != 0) fail(E::Status::unsupportedProfile, site);
        return literal(0);
    }
    int integer(Scalar a, std::uint32_t site) {
        charge(); const auto value = get(a, site);
        if (value.lower < std::numeric_limits<int>::min() || value.upper > std::numeric_limits<int>::max())
            fail(E::Status::invalidInput, site);
        const double lower = std::trunc(value.lower), upper = std::trunc(value.upper);
        if (lower != upper) fail(E::Status::notCertified, site);
        return static_cast<int>(lower);
    }
    bool compare(Comparison operation, Scalar a, Scalar b, std::uint32_t site) {
        charge(); const auto x = get(a, site), y = get(b, site);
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
};
}
#endif
