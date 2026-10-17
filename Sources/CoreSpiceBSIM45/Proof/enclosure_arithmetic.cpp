#include "../EnclosureArithmetic/Interval.hpp"
#include <bit>
#include <cfenv>
#include <cstdint>
#include <cstdlib>
#include <iomanip>
#include <iostream>
#include <new>
#include <string>
#include <utility>

namespace {
bool arithmetic_active = false;
void* allocate(std::size_t bytes) {
    if (arithmetic_active) std::abort();
    if (void* value = std::malloc(bytes == 0 ? 1 : bytes)) return value;
    throw std::bad_alloc();
}
}
void* operator new(std::size_t bytes) { return allocate(bytes); }
void* operator new[](std::size_t bytes) { return allocate(bytes); }
void operator delete(void* value) noexcept { std::free(value); }
void operator delete[](void* value) noexcept { std::free(value); }
void operator delete(void* value, std::size_t) noexcept { std::free(value); }
void operator delete[](void* value, std::size_t) noexcept { std::free(value); }

namespace e = core_spice::bsim45::enclosure;
static_assert(noexcept(e::exp(e::Interval{}, std::declval<e::Interval&>())));
static_assert(noexcept(e::add(e::Interval{}, e::Interval{}, std::declval<e::Interval&>())));

bool same_environment(const std::fenv_t& a, const std::fenv_t& b, bool include_flags) {
#if defined(__APPLE__) && defined(__arm64__)
    return a.__fpcr == b.__fpcr && (!include_flags || a.__fpsr == b.__fpsr);
#elif defined(__APPLE__) && defined(__x86_64__)
    return a.__control == b.__control && (a.__mxcsr & ~0x3fu) == (b.__mxcsr & ~0x3fu)
        && (!include_flags || (a.__status == b.__status && a.__mxcsr == b.__mxcsr));
#else
    return false;
#endif
}

bool install_control(int mode) {
    if (mode <= 3) {
        const int selected = mode == 1 ? FE_DOWNWARD : mode == 2 ? FE_UPWARD
            : mode == 3 ? FE_TOWARDZERO : FE_TONEAREST;
        return std::fesetround(selected) == 0;
    }
    std::fenv_t environment{};
    if (std::fegetenv(&environment) != 0) return false;
#if defined(__APPLE__) && defined(__arm64__)
    // Only the seven FPCR controls documented as writable by the selected Darwin SDK are changed.
    constexpr unsigned long long controls[] = {__fpcr_trap_invalid, __fpcr_trap_divbyzero,
        __fpcr_trap_overflow, __fpcr_trap_underflow, __fpcr_trap_inexact,
        __fpcr_trap_denormal, __fpcr_flush_to_zero};
    if (mode < 4 || mode > 10) return false;
    environment.__fpsr &= ~static_cast<unsigned long long>(FE_ALL_EXCEPT);
    environment.__fpcr |= controls[mode - 4];
#elif defined(__APPLE__) && defined(__x86_64__)
    if (mode < 4 || mode > 17) return false;
    environment.__status &= ~0x3fu;
    environment.__mxcsr &= ~0x3fu;
    if (mode <= 9) environment.__control &= ~(1u << (mode - 4));
    else if (mode <= 15) environment.__mxcsr &= ~(1u << (mode - 10 + 7));
    else environment.__mxcsr |= mode == 16 ? 0x8000u : 0x0040u;
#else
    return false;
#endif
    return std::fesetenv(&environment) == 0;
}

e::Status invoke(const std::string& op, const e::Interval& a, const e::Interval& b,
                 int exponent, e::Interval& out) {
    if (op == "environment") return e::validate_environment();
    if (op == "make") return e::make(a.lower, a.upper, out);
    if (op == "point") return e::point(a.lower, out);
    if (op == "add") return e::add(a, b, out);
    if (op == "sub") return e::sub(a, b, out);
    if (op == "mul") return e::mul(a, b, out);
    if (op == "div") return e::div(a, b, out);
    if (op == "hull") return e::hull(a, b, out);
    if (op == "intersection") return e::intersection(a, b, out);
    if (op == "abs") return e::abs(a, out);
    if (op == "sqrt") return e::sqrt(a, out);
    if (op == "exp") return e::exp(a, out);
    if (op == "log") return e::log(a, out);
    if (op == "scale2") return e::scale2(a, exponent, out);
    if (op == "pow_positive") return e::pow_positive(a, b, out);
    e::Interval intermediate;
    e::Status status;
    if (op == "exp_log") {
        status = e::log(a, intermediate);
        return status == e::Status::ok ? e::exp(intermediate, out) : status;
    }
    if (op == "log_exp") {
        status = e::exp(a, intermediate);
        return status == e::Status::ok ? e::log(intermediate, out) : status;
    }
    if (op == "multiply_divide") {
        status = e::mul(a, b, intermediate);
        return status == e::Status::ok ? e::div(intermediate, b, out) : status;
    }
    std::abort();
}

int main() {
    std::size_t id;
    std::string op;
    int alias, mode, exponent;
    std::uint64_t al, au, bl, bu;
    while (std::cin >> id >> op >> alias >> mode >> std::hex >> al >> au >> bl >> bu >> std::dec >> exponent) {
        e::Interval a{std::bit_cast<double>(al), std::bit_cast<double>(au)};
        e::Interval b{std::bit_cast<double>(bl), std::bit_cast<double>(bu)};
        e::Interval result{123.25, 456.5};
        e::Interval& out = alias == 1 ? a : alias == 2 ? b : result;
        const e::Interval old = out;
        std::fenv_t original{}, before{}, after{}, restored{};
        if (std::fegetenv(&original) != 0 || !install_control(mode) || std::fegetenv(&before) != 0) return 3;
        arithmetic_active = true;
        const auto status = invoke(op, a, b, exponent, out);
        arithmetic_active = false;
        if (std::fegetenv(&after) != 0) return 4;
        const bool unchanged_mode = same_environment(before, after, mode != 0);
        if (std::fesetenv(&original) != 0 || std::fegetenv(&restored) != 0) return 4;
        const bool restored_environment = same_environment(original, restored, true);
        const bool unchanged_out = std::bit_cast<std::uint64_t>(old.lower) == std::bit_cast<std::uint64_t>(out.lower)
            && std::bit_cast<std::uint64_t>(old.upper) == std::bit_cast<std::uint64_t>(out.upper);
        std::cout << id << ' ' << static_cast<unsigned>(status) << ' ' << std::hex
                  << std::bit_cast<std::uint64_t>(out.lower) << ' ' << std::bit_cast<std::uint64_t>(out.upper)
                  << std::dec << ' ' << unchanged_mode << ' ' << unchanged_out << ' '
                  << restored_environment << '\n';
    }
    return std::cin.eof() ? 0 : 2;
}
