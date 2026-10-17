#ifndef CORE_SPICE_BSIM45_ENCLOSURE_INTERVAL_HPP
#define CORE_SPICE_BSIM45_ENCLOSURE_INTERVAL_HPP

#include <algorithm>
#include <bit>
#include <cfenv>
#include <cfloat>
#include <cmath>
#include <cstdint>
#include <limits>
#if defined(__APPLE__) && defined(__MACH__)
#include <TargetConditionals.h>
#endif

#if __cplusplus < 202002L
#error "EnclosureArithmetic requires C++20"
#endif
#if defined(__FAST_MATH__) || (defined(__FINITE_MATH_ONLY__) && __FINITE_MATH_ONLY__ != 0)
#error "EnclosureArithmetic forbids fast or finite-only math"
#endif
#if FLT_EVAL_METHOD != 0
#error "EnclosureArithmetic requires isolated binary64 evaluation"
#endif
#ifndef __SIZEOF_INT128__
#error "EnclosureArithmetic requires unsigned 128-bit integer constant evaluation"
#endif
#if defined(__clang__)
#pragma clang fp contract(off)
#pragma STDC FENV_ACCESS ON
#endif

namespace core_spice::bsim45::enclosure {

struct Interval { double lower{0.0}; double upper{0.0}; };
enum class Status : std::uint8_t {
    ok, invalid_interval, domain, nonfinite, overflow,
    not_certified, unsupported_environment
};

static_assert(sizeof(double) == 8 && std::numeric_limits<double>::is_iec559);
static_assert(std::numeric_limits<double>::radix == 2 && std::numeric_limits<double>::digits == 53);
static_assert(std::numeric_limits<double>::max_exponent == 1024 && std::numeric_limits<double>::min_exponent == -1021);

inline Status validate_environment() noexcept {
    // Read control state before arithmetic: even admission probes can trap under
    // unmasked denormal, underflow or inexact exceptions. No controls are changed.
#if defined(__APPLE__) && defined(__MACH__) && TARGET_OS_OSX && defined(__arm64__)
    std::fenv_t environment;
    if (std::fegetenv(&environment) != 0) return Status::unsupported_environment;
    constexpr auto traps = __fpcr_trap_invalid | __fpcr_trap_divbyzero
        | __fpcr_trap_overflow | __fpcr_trap_underflow | __fpcr_trap_inexact
        | __fpcr_trap_denormal;
    if ((environment.__fpcr & (traps | __fpcr_flush_to_zero)) != 0)
        return Status::unsupported_environment;
#elif defined(__APPLE__) && defined(__MACH__) && TARGET_OS_OSX && defined(__x86_64__)
    std::fenv_t environment;
    if (std::fegetenv(&environment) != 0) return Status::unsupported_environment;
    constexpr unsigned x87_masks = 0x003f, sse_masks = 0x1f80;
    constexpr unsigned sse_denormal_controls = 0x0040 | 0x8000;
    constexpr unsigned x87_rounding = 0x0c00, sse_rounding = 0x6000;
    if ((environment.__control & x87_masks) != x87_masks
        || (environment.__mxcsr & sse_masks) != sse_masks
        || (environment.__mxcsr & (sse_denormal_controls | sse_rounding)) != 0
        || (environment.__control & x87_rounding) != 0)
        return Status::unsupported_environment;
#else
    return Status::unsupported_environment;
#endif
    if (std::fegetround() != FE_TONEAREST) return Status::unsupported_environment;
    if (std::bit_cast<std::uint64_t>(1.0) != UINT64_C(0x3ff0000000000000)
        || std::bit_cast<std::uint64_t>(std::numeric_limits<double>::denorm_min()) != 1)
        return Status::unsupported_environment;
    volatile double normal = std::numeric_limits<double>::min();
    volatile double fraction = 0x1p-52;
    volatile double subnormal = normal * fraction;
    volatile double tiny = std::numeric_limits<double>::denorm_min();
    volatile double one = 1.0;
    volatile double retained = tiny * one;
    // Inspect result bits: a DAZ comparison must not turn both operands into zero.
    const double subnormal_result = subnormal, retained_result = retained;
    if (std::bit_cast<std::uint64_t>(subnormal_result) != 1
        || std::bit_cast<std::uint64_t>(retained_result) != 1) return Status::unsupported_environment;
    return Status::ok;
}

namespace detail {
inline Status valid(const Interval& value) noexcept {
    if (!std::isfinite(value.lower) || !std::isfinite(value.upper)) return Status::nonfinite;
    return value.lower <= value.upper ? Status::ok : Status::invalid_interval;
}
inline Status admit(const Interval& value) noexcept {
    const Status environment = validate_environment();
    return environment == Status::ok ? valid(value) : environment;
}
inline Status admit(const Interval& a, const Interval& b) noexcept {
    const Status first = admit(a);
    return first == Status::ok ? valid(b) : first;
}
inline Status publish(double lower, double upper, Interval& out) noexcept {
    if (!std::isfinite(lower) || !std::isfinite(upper)) return Status::overflow;
    if (lower > upper) return Status::not_certified;
    out = {lower == 0.0 ? -0.0 : lower, upper == 0.0 ? 0.0 : upper};
    return Status::ok;
}
inline bool zero(const Interval& a) noexcept { return a.lower == 0.0 && a.upper == 0.0; }
inline bool point_value(const Interval& a, double value) noexcept { return a.lower == value && a.upper == value; }
inline double rounded_add(double a, double b) noexcept { volatile double value = a + b; return value; }
inline double rounded_sub(double a, double b) noexcept { volatile double value = a - b; return value; }
inline double rounded_mul(double a, double b) noexcept { volatile double value = a * b; return value; }
inline double rounded_div(double a, double b) noexcept { volatile double value = a / b; return value; }
inline Status adjacent(double lower, double upper, Interval& out) noexcept {
    if (!std::isfinite(lower) || !std::isfinite(upper)) return Status::overflow;
    const double lo = std::nextafter(lower, -std::numeric_limits<double>::infinity());
    const double hi = std::nextafter(upper, std::numeric_limits<double>::infinity());
    return publish(lo, hi, out);
}
inline Status negate(const Interval& a, Interval& out) noexcept { return publish(-a.upper, -a.lower, out); }
}

inline Status make(double lower, double upper, Interval& out) noexcept {
    const Interval candidate{lower, upper};
    const Status status = detail::admit(candidate);
    return status == Status::ok ? detail::publish(lower, upper, out) : status;
}
inline Status point(double value, Interval& out) noexcept { return make(value, value, out); }
inline Status add(const Interval& a, const Interval& b, Interval& out) noexcept {
    const Status status = detail::admit(a, b); if (status != Status::ok) return status;
    if (detail::zero(a)) return detail::publish(b.lower, b.upper, out);
    if (detail::zero(b)) return detail::publish(a.lower, a.upper, out);
    if (a.lower == a.upper && b.lower == b.upper && a.lower == -b.lower)
        return detail::publish(0.0, 0.0, out);
    return detail::adjacent(detail::rounded_add(a.lower, b.lower), detail::rounded_add(a.upper, b.upper), out);
}
inline Status sub(const Interval& a, const Interval& b, Interval& out) noexcept {
    const Status status = detail::admit(a, b); if (status != Status::ok) return status;
    if (detail::zero(b)) return detail::publish(a.lower, a.upper, out);
    if (detail::zero(a)) return detail::negate(b, out);
    if (a.lower == a.upper && b.lower == b.upper && a.lower == b.lower)
        return detail::publish(0.0, 0.0, out);
    return detail::adjacent(detail::rounded_sub(a.lower, b.upper), detail::rounded_sub(a.upper, b.lower), out);
}
inline Status mul(const Interval& a, const Interval& b, Interval& out) noexcept {
    const Status status = detail::admit(a, b); if (status != Status::ok) return status;
    if (detail::zero(a) || detail::zero(b)) return detail::publish(0.0, 0.0, out);
    if (detail::point_value(a, 1.0)) return detail::publish(b.lower, b.upper, out);
    if (detail::point_value(b, 1.0)) return detail::publish(a.lower, a.upper, out);
    if (detail::point_value(a, -1.0)) return detail::negate(b, out);
    if (detail::point_value(b, -1.0)) return detail::negate(a, out);
    const double p0 = detail::rounded_mul(a.lower, b.lower), p1 = detail::rounded_mul(a.lower, b.upper);
    const double p2 = detail::rounded_mul(a.upper, b.lower), p3 = detail::rounded_mul(a.upper, b.upper);
    if (!std::isfinite(p0) || !std::isfinite(p1) || !std::isfinite(p2) || !std::isfinite(p3)) return Status::overflow;
    return detail::adjacent(std::min(std::min(p0, p1), std::min(p2, p3)),
                            std::max(std::max(p0, p1), std::max(p2, p3)), out);
}
inline Status div(const Interval& a, const Interval& b, Interval& out) noexcept {
    const Status status = detail::admit(a, b); if (status != Status::ok) return status;
    if (b.lower <= 0.0 && b.upper >= 0.0) return Status::domain;
    if (detail::zero(a)) return detail::publish(0.0, 0.0, out);
    if (detail::point_value(b, 1.0)) return detail::publish(a.lower, a.upper, out);
    if (detail::point_value(b, -1.0)) return detail::negate(a, out);
    const double p0 = detail::rounded_div(a.lower, b.lower), p1 = detail::rounded_div(a.lower, b.upper);
    const double p2 = detail::rounded_div(a.upper, b.lower), p3 = detail::rounded_div(a.upper, b.upper);
    if (!std::isfinite(p0) || !std::isfinite(p1) || !std::isfinite(p2) || !std::isfinite(p3)) return Status::overflow;
    return detail::adjacent(std::min(std::min(p0, p1), std::min(p2, p3)),
                            std::max(std::max(p0, p1), std::max(p2, p3)), out);
}
inline Status abs(const Interval& a, Interval& out) noexcept {
    const Status status = detail::admit(a); if (status != Status::ok) return status;
    if (a.lower >= 0.0) return detail::publish(a.lower, a.upper, out);
    if (a.upper <= 0.0) return detail::negate(a, out);
    return detail::publish(0.0, std::max(-a.lower, a.upper), out);
}
inline Status hull(const Interval& a, const Interval& b, Interval& out) noexcept {
    const Status status = detail::admit(a, b); if (status != Status::ok) return status;
    return detail::publish(std::min(a.lower, b.lower), std::max(a.upper, b.upper), out);
}
inline Status intersection(const Interval& a, const Interval& b, Interval& out) noexcept {
    const Status status = detail::admit(a, b); if (status != Status::ok) return status;
    const double lower = std::max(a.lower, b.lower), upper = std::min(a.upper, b.upper);
    return lower <= upper ? detail::publish(lower, upper, out) : Status::domain;
}
inline Status scale2(const Interval& a, int exponent, Interval& out) noexcept {
    const Status status = detail::admit(a); if (status != Status::ok) return status;
    if (exponent == 0 || detail::zero(a)) return detail::publish(a.lower, a.upper, out);
    volatile double lower = std::scalbn(a.lower, exponent), upper = std::scalbn(a.upper, exponent);
    if (!std::isfinite(lower) || !std::isfinite(upper)) return Status::overflow;
    const double lo = a.lower == 0.0 ? -0.0 : std::nextafter(lower, -std::numeric_limits<double>::infinity());
    const double hi = a.upper == 0.0 ? 0.0 : std::nextafter(upper, std::numeric_limits<double>::infinity());
    return detail::publish(lo, hi, out);
}

namespace detail {
using U128 = unsigned __int128;
struct Ln2Fixed { U128 lower; U128 upper; U128 next_power; };
consteval U128 ceil_ratio(U128 numerator, U128 denominator) {
    return numerator / denominator + (numerator % denominator != 0 ? 1 : 0);
}
consteval Ln2Fixed prove_ln2() {
    constexpr U128 scale = U128{1} << 112;
    U128 power = 3, lower = 0;
    for (unsigned k = 0; k < 32; ++k) {
        lower += (2 * scale) / ((2 * k + 1) * power);
        power *= 9;
    }
    const U128 tail = ceil_ratio(9 * scale, 4 * 65 * power);
    return {lower, lower + 32 + tail, power};
}
inline constexpr Ln2Fixed ln2_fixed = prove_ln2();
static_assert(ln2_fixed.next_power < (U128{1} << 104));
static_assert(ln2_fixed.lower < ln2_fixed.upper && ln2_fixed.upper < (U128{1} << 112));
inline Interval ln2() noexcept {
    constexpr U128 unit = U128{1} << 59;
    constexpr std::uint64_t lower = static_cast<std::uint64_t>(ln2_fixed.lower / unit);
    constexpr std::uint64_t upper = static_cast<std::uint64_t>(ceil_ratio(ln2_fixed.upper, unit));
    static_assert(lower >= (UINT64_C(1) << 52) && upper <= (UINT64_C(1) << 53));
    // Both integer conversions and their binary scaling are exact representable dyadics.
    return {static_cast<double>(lower) * 0x1p-53, static_cast<double>(upper) * 0x1p-53};
}

inline Status sqrt_point(double x, Interval& out) noexcept {
    if (x == 0.0) return publish(0.0, 0.0, out);
    const double candidate = std::sqrt(x);
    if (!std::isfinite(candidate) || candidate <= 0.0) return Status::not_certified;
    double lower = candidate, upper = candidate;
    bool lower_proved = false, upper_proved = false;
    for (unsigned attempt = 0; attempt <= 8; ++attempt) {
        Interval quotient;
        if (!lower_proved) {
            if (lower == 0.0) lower_proved = true;
            else {
                const Status status = div({x, x}, {lower, lower}, quotient);
                lower_proved = status == Status::ok && lower <= quotient.lower;
            }
        }
        if (!upper_proved) {
            const Status status = div({x, x}, {upper, upper}, quotient);
            upper_proved = status == Status::ok && upper >= quotient.upper;
        }
        if (lower_proved && upper_proved) return publish(lower, upper, out);
        if (attempt != 8) {
            if (!lower_proved) lower = std::nextafter(lower, 0.0);
            if (!upper_proved) upper = std::nextafter(upper, std::numeric_limits<double>::infinity());
            if (!std::isfinite(upper)) return Status::not_certified;
        }
    }
    return Status::not_certified;
}

inline Status exp_point(double x, Interval& out) noexcept {
    if (x == 0.0) return publish(1.0, 1.0, out);
    const Interval logarithm_two = ln2();
    Interval positive_limit, negative_limit;
    Status status = mul({1024.0, 1024.0}, logarithm_two, positive_limit);
    if (status != Status::ok) return status;
    if (x > positive_limit.upper) return Status::overflow;
    status = mul({-1075.0, -1075.0}, logarithm_two, negative_limit);
    if (status != Status::ok) return status;
    if (x < negative_limit.lower) return publish(0.0, std::numeric_limits<double>::denorm_min(), out);
    const double middle = logarithm_two.lower / 2 + logarithm_two.upper / 2;
    const double proposed = rounded_div(x, middle);
    if (!std::isfinite(proposed) || proposed < -1077.0 || proposed > 1025.0) return Status::not_certified;
    const int power = static_cast<int>(proposed);
    Interval shift, reduced;
    status = mul({static_cast<double>(power), static_cast<double>(power)}, logarithm_two, shift);
    if (status != Status::ok) return status;
    status = sub({x, x}, shift, reduced);
    if (status != Status::ok) return status;
    if (reduced.lower < -1.0 || reduced.upper > 1.0) return Status::not_certified;
    Interval polynomial{1.0, 1.0};
    for (int term = 32; term >= 1; --term) {
        Interval quotient, product;
        status = div(reduced, {static_cast<double>(term), static_cast<double>(term)}, quotient);
        if (status != Status::ok) return status;
        status = mul(quotient, polynomial, product);
        if (status != Status::ok) return status;
        status = add({1.0, 1.0}, product, polynomial);
        if (status != Status::ok) return status;
    }
    Interval remainder{3.0, 3.0};
    for (int divisor = 1; divisor <= 33; ++divisor) {
        status = div(remainder, {static_cast<double>(divisor), static_cast<double>(divisor)}, remainder);
        if (status != Status::ok) return status;
    }
    Interval bounded, scaled;
    status = add(polynomial, {-remainder.upper, remainder.upper}, bounded);
    if (status != Status::ok) return status;
    status = scale2(bounded, power, scaled);
    if (status != Status::ok) return status;
    return publish(std::max(0.0, scaled.lower), scaled.upper, out);
}

inline Status log_point(double x, Interval& out) noexcept {
    const std::uint64_t bits = std::bit_cast<std::uint64_t>(x);
    constexpr std::uint64_t fraction_mask = UINT64_C(0x000fffffffffffff);
    const std::uint64_t fraction = bits & fraction_mask;
    const unsigned exponent = static_cast<unsigned>((bits >> 52) & 2047);
    std::uint64_t mantissa_bits;
    int power;
    if (exponent != 0) {
        mantissa_bits = UINT64_C(0x3ff0000000000000) | fraction;
        power = static_cast<int>(exponent) - 1023;
    } else {
        const unsigned highest = 63 - std::countl_zero(fraction);
        mantissa_bits = UINT64_C(0x3ff0000000000000) | ((fraction << (52 - highest)) & fraction_mask);
        power = static_cast<int>(highest) - 1074;
    }
    const double mantissa = std::bit_cast<double>(mantissa_bits);
    Interval numerator, denominator, z, q;
    Status status = sub({mantissa, mantissa}, {1.0, 1.0}, numerator);
    if (status != Status::ok) return status;
    status = add({mantissa, mantissa}, {1.0, 1.0}, denominator);
    if (status != Status::ok) return status;
    status = div(numerator, denominator, z);
    if (status != Status::ok) return status;
    status = mul(z, z, q);
    if (status != Status::ok) return status;
    Interval polynomial;
    status = div({1.0, 1.0}, {127.0, 127.0}, polynomial);
    if (status != Status::ok) return status;
    for (int term = 62; term >= 0; --term) {
        const double odd = static_cast<double>(2 * term + 1);
        Interval coefficient, product;
        status = div({1.0, 1.0}, {odd, odd}, coefficient);
        if (status != Status::ok) return status;
        status = mul(q, polynomial, product);
        if (status != Status::ok) return status;
        status = add(coefficient, product, polynomial);
        if (status != Status::ok) return status;
    }
    Interval main;
    status = mul(z, polynomial, main);
    if (status != Status::ok) return status;
    status = mul({2.0, 2.0}, main, main);
    if (status != Status::ok) return status;
    const double rho = std::max(-z.lower, z.upper);
    if (!(rho >= 0.0 && rho < 1.0)) return Status::not_certified;
    Interval remainder_power{1.0, 1.0};
    for (unsigned i = 0; i < 129; ++i) {
        status = mul(remainder_power, {rho, rho}, remainder_power);
        if (status != Status::ok) return status;
        remainder_power.lower = std::max(0.0, remainder_power.lower);
    }
    Interval rho_square, gap, tail_denominator, tail_numerator, tail, bounded, exponent_term, result;
    status = mul({rho, rho}, {rho, rho}, rho_square);
    if (status != Status::ok) return status;
    status = sub({1.0, 1.0}, rho_square, gap);
    if (status != Status::ok) return status;
    status = mul({129.0, 129.0}, gap, tail_denominator);
    if (status != Status::ok) return status;
    if (tail_denominator.lower <= 0.0) return Status::not_certified;
    status = mul({2.0, 2.0}, remainder_power, tail_numerator);
    if (status != Status::ok) return status;
    status = div(tail_numerator, tail_denominator, tail);
    if (status != Status::ok) return status;
    status = add(main, {-tail.upper, tail.upper}, bounded);
    if (status != Status::ok) return status;
    status = mul({static_cast<double>(power), static_cast<double>(power)}, ln2(), exponent_term);
    if (status != Status::ok) return status;
    status = add(bounded, exponent_term, result);
    if (status != Status::ok) return status;
    return publish(result.lower, result.upper, out);
}
}

inline Status sqrt(const Interval& a, Interval& out) noexcept {
    const Status status = detail::admit(a); if (status != Status::ok) return status;
    if (a.lower < 0.0) return Status::domain;
    Interval lower, upper;
    Status next = detail::sqrt_point(a.lower, lower); if (next != Status::ok) return next;
    next = detail::sqrt_point(a.upper, upper); if (next != Status::ok) return next;
    return detail::publish(lower.lower, upper.upper, out);
}
inline Status exp(const Interval& a, Interval& out) noexcept {
    const Status status = detail::admit(a); if (status != Status::ok) return status;
    Interval lower, upper;
    Status next = detail::exp_point(a.lower, lower); if (next != Status::ok) return next;
    next = detail::exp_point(a.upper, upper); if (next != Status::ok) return next;
    return detail::publish(lower.lower, upper.upper, out);
}
inline Status log(const Interval& a, Interval& out) noexcept {
    const Status status = detail::admit(a); if (status != Status::ok) return status;
    if (a.lower <= 0.0) return Status::domain;
    Interval lower, upper;
    Status next = detail::log_point(a.lower, lower); if (next != Status::ok) return next;
    next = detail::log_point(a.upper, upper); if (next != Status::ok) return next;
    return detail::publish(lower.lower, upper.upper, out);
}
inline Status pow_positive(const Interval& base, const Interval& exponent, Interval& out) noexcept {
    const Status status = detail::admit(base, exponent); if (status != Status::ok) return status;
    if (base.lower <= 0.0) return Status::domain;
    Interval logarithm, product, result;
    Status next = log(base, logarithm); if (next != Status::ok) return next;
    next = mul(logarithm, exponent, product); if (next != Status::ok) return next;
    next = exp(product, result); if (next != Status::ok) return next;
    return detail::publish(result.lower, result.upper, out);
}

}
#endif
