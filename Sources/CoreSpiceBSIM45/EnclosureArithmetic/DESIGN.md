# BSIM45 Enclosure Arithmetic

## Purpose and Scope

This private Native C++20 component supplies rigorous finite binary64 scalar
intervals for a later causal BSIM enclosure. Parent:
[CoreSpiceBSIM45](../DESIGN.md). No children. It owns no BSIM current, charge,
Jacobian, history, device or simulation entrypoint. Scalar inclusion establishes
none of those higher-level results. The existing C target, public header, point
model, Swift API and portable/WASM/Embedded graph remain unchanged.

The implementation is header-only (`Interval.hpp`), included by the independent
standalone proof executable. No production `.cpp`, C++ runtime or Package change
is introduced into the current C target. A later consuming Native causal module
must establish its own integration and full numerical contract before use.

## Responsibilities and Boundaries

Own finite closed interval validity, outward arithmetic, rigorously bounded
transcendental functions, explicit failures and the floating-point environment
admission. Do not infer physical correctness, a source-history domain, accuracy
qualification of the existing point model, or a successful causal response.

All functions are synchronous, allocation-free and bounded. They retain no input,
output pointer, cache, global counter, environment setting or mutable shared state.
The caller owns all values. Failed calls preserve the output byte-for-byte.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [BSIM45 target](../DESIGN.md) | parent | Private child and untouched point graph | Scalar prerequisite only | No C/Swift model API yet |
| [BSIM45 Kernel](../Kernel/DESIGN.md) | coordinates with | Exact point-law provenance only | Future consumer must enclose that law | Existing derivatives are not interval evidence |

## Architecture

```text
finite input endpoints + admitted IEEE environment
  -> isolated rounded primitive + outward adjacent bounds
  -> finite closed result OR typed status, output unchanged
  -> bounded exp/log/sqrt proof composition
  -> standalone rational/high-precision enclosure checks
```

## Contracts and Invariants

Namespace `core_spice::bsim45::enclosure`; private header `Interval.hpp`:

```cpp
struct Interval { double lower{0.0}; double upper{0.0}; };
enum class Status : std::uint8_t {
    ok, invalid_interval, domain, nonfinite, overflow,
    not_certified, unsupported_environment
};
Status validate_environment() noexcept;
Status make(double lower, double upper, Interval& out) noexcept;
Status point(double value, Interval& out) noexcept;
// Binary inputs followed by output: add, sub, mul, div, hull, intersection.
// Unary input followed by output: abs, sqrt, exp, log.
Status scale2(const Interval&, int exponent, Interval& out) noexcept;
Status pow_positive(const Interval& base, const Interval& exponent, Interval& out) noexcept;
```

Every entry validates the environment and finite ordered inputs, even if a caller
constructs the simple value directly. Success encloses every exact real value of
the specified scalar operation over the Cartesian product of input intervals.
No correlation is invented between equal nonpoint intervals. Zero endpoints are
canonicalized to lower -0 and upper +0; the real zero remains exact. Safe exact
zero and neutral identities may preserve exact bounds. Aliased input/output
references are supported: publication occurs only after complete local success.

Nonfinite supplied endpoints report `nonfinite`; finite reversed endpoints report
`invalid_interval`. A denominator containing zero, a negative square-root domain,
a nonpositive logarithm/base, or an empty intersection reports `domain`. A required
outward bound that cannot remain finite reports `overflow`, including conservative
outward overflow at a finite rounded extreme. Proof/candidate limits report
`not_certified`; an unsupported floating environment has its own status. No status
is silently replaced by a finite point or an unbounded interval.

### Floating-Point Environment and Primitive Bounds

Require binary64 (`sizeof(double)==8`, radix 2, 53 significand bits, IEC 559),
strict binary64 evaluation, no fast/finite-only math, no FMA contraction and no
reassociation. Standalone compilation uses C++20, `-fno-fast-math`,
`-ffp-contract=off`, `-frounding-math`. Compiler pragmas also isolate primitive
operations. Each rounded operation is stored through a volatile binary64 value
before `nextafter` supplies its outward adjacent bound. IEEE correctly rounded
basic operations with gradual underflow therefore remain enclosed, including
zero/subnormal rounding. Unrepresentable outward bounds fail explicitly.

Admission is explicitly limited to Darwin macOS arm64/x86_64; every other target
returns `unsupported_environment` before floating-point probes. Each public
operation first reads a `fenv_t` snapshot without changing it. On arm64 it rejects
all six SDK-documented FPCR trap-enable bits and flush-to-zero. On x86_64 it
requires all six x87/SSE exception masks, rejects SSE DAZ/FZ, and requires both
x87/SSE rounding controls to be nearest. This control inspection precedes even
the gradual-underflow probes: an enabled underflow, inexact or denormal trap must
not make admission itself trap. It then reads FE_TONEAREST and verifies exact
gradual-underflow products at the minimum normal and subnormal boundaries using
the computed result bits. Unsupported controls fail without floating arithmetic,
preserving the supplied environment and output. The component never changes
rounding modes or floating control registers. The Native compiler/platform build
and runtime proof, rather than a C++ syntax-only check, qualify this environment.
Unsupported compile assumptions fail compilation; unsupported runtime controls
return `unsupported_environment`. `scale2` uses binary scaling and outward
adjacent bounds; underflow remains a nonzero-width enclosure when the exact
result is nonzero. No flush-to-zero success is allowed.

### Independently Proved Ln2 Bracket

Use `ln(2)=2 atanh(1/3)`. At scale Q=2^112, constexpr unsigned-128 arithmetic
sums 32 floors of `2Q / ((2k+1) * 3^(2k+1))`. The real omitted tail is at most
`9 / (4 * 65 * 3^65)`: all subsequent denominators exceed 65 and the power ratio
is 1/9. Add 32 fixed-point units for the individual floor losses, and a ceiling
of that exact rational tail times Q. Every integer numerator, denominator and sum
fits unsigned 128 bits; static assertions check their bounds. No decimal ln2 or
libm logarithm is used. Divide the lower fixed integer downward and the upper
integer upward by 2^59, obtaining exactly representable 53-bit mantissas scaled
by 2^-53. This proves the finite binary64 ln2 bracket independently of floating
transcendental accuracy.

### Exponential, Logarithm and Positive-Base Power

For exp, an ordinary integer range-reduction proposal k is accepted only after
outward `r=x-k*ln2` is contained in [-1,1]. Its Taylor polynomial has degree 32;
the independently bounded absolute remainder is at most `3/33!`, since
`exp(|r|) <= exp(1) < 3`. The latter follows from the factorial-series geometric
majorant. Horner evaluation and the factorial remainder use outward arithmetic,
then binary scaling by 2^k encloses the result. Positive overflow is refused.
Sufficiently negative finite arguments return [0, minimum-subnormal], justified
by the ln2 bracket, rather than an exact zero exponential. Integer conversion and
range reduction have finite explicit admission bounds.

For log, IEEE bits decompose each positive endpoint exactly as `m*2^k`, with
m in [1,2), including subnormals. Let z=(m-1)/(m+1). Evaluate 64 terms of
`2*sum(z^(2j+1)/(2j+1))`; with an outward upper rho >= abs(z), rho<1, the
remaining absolute tail is at most
`2*rho^129 / (129*(1-rho^2))`. Add k times the independent ln2 bracket.
No libm exp/log accuracy assumption occurs. Monotonic endpoint evaluation
provides interval exp/log. Positive-base power is exp(exponent * log(base));
all intermediate domain/overflow/refusal statuses propagate.

### Square Root Certification

A libm square root is a point proposal only. For positive x, a positive lower
candidate l is admitted only when `l <= lower(x/l)`; upper u only when
`u >= upper(x/u)`. These outward division inequalities prove l^2 <= x <= u^2
without overflowing a square. At most eight adjacent representable widenings
are attempted; failure returns `not_certified`. Zero is exact, and interval
square root uses monotonic endpoints. No assumed libm ulp error grants authority.

## State, Ownership, and Lifecycle

All numeric state is automatic fixed-size values. Compile-time immutable integer
proof constants are permitted; mutable global state and per-call allocation are
absent. No C boundary, raw owner, mutex, task, callback or retained pointer is added.
Calls may execute concurrently under each thread's admitted floating environment.
Arithmetic may raise the ordinary masked IEEE status flags; it does not alter
control settings or clear flags. Rejected control-state admission changes neither
controls nor flags. Native evidence qualifies only the platform actually tested;
a compiled x86_64 branch alone does not establish runtime qualification there.

## Failure, Concurrency, and Constraints

Every loop has a fixed compile-time bound: 32 ln2 rational terms, 32 exp Taylor
terms plus 33 factorial steps, 64 log-series terms plus 129 remainder products,
and at most eight sqrt widenings. No data-dependent unbounded refinement or hidden
precision increase exists. Composite failures preserve the caller output. The
caller owns higher-level work/cancellation admission at these bounded boundaries.

## Verification and Change Impact

Independent proof owner: `../Proof/enclosure_arithmetic*` and
`../Proof/verify_enclosure*`. The Native standalone driver includes the actual
header with the fixed flags; it executes success and exact status/unchanged-output
failures, signed zeros, all exponent regimes, subnormal/underflow boundaries,
nonfinite/overflow/domain, environment rejection, sqrt certification and composed
pow. Fraction references independently enclose basic endpoint arithmetic;
high-precision exp/log references and exact rational sqrt inequalities challenge
the transcendental bounds at fixed-seed and adversarial inputs. Allocation guards
and sanitizers check the numeric hotpath and value lifetime. Supported,
well-conditioned operations must actually succeed; refusal alone is not evidence.

Only this scalar Native layer is qualified by these checks. Any consumer or
compiler/control-policy change must revalidate inclusion and the parent boundary;
no BSIM I/Q, derivative, crossing or complete-history proof is claimed here.
