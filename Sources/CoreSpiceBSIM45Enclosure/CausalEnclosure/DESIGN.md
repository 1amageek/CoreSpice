# BSIM45 Causal Constitutive Enclosure

## Purpose and Scope

Own source-specific deterministic generation and bounded interval replay of raw
BSIM4.5 preparation and full local nodal I/Q. Parent:
[BSIM45Enclosure](../DESIGN.md). No children. The first coherent implementation
boundary is raw setup/temperature/geometry through I/Q inclusion. Derivative
authority is explicitly separate and remains unimplemented until its full
chain-rule and seam contracts are proved.

The first profile admits exact release 4.5.0 and the original Sky130 TT
`nfet_01v8` and `pfet_01v8_hvt` declarations, with source-owned resolved numeric
input enclosures, Given flags, selected geometry, polarity and temperatures.
The numeric entry point also accepts other assignments satisfying this sealed
profile; it does not itself qualify them as a Sky130 model. This is no independent
simplified MOS equation or sampled point wrapper.

## Responsibilities and Boundaries

Own generated source/field provenance, interval preparation, full I/Q projection,
branch completeness, scratch and all local quotas. The source owner supplies raw
input intervals under the explicitly named `resolved-binary64-parameters-v1`
numeric premise. The existing public MOS resolver's finite evaluated SI binary64
parameter bits, selected declaration/bin, Given setter presence, geometry/scale
and frozen temperature bits are the mathematical inputs of this new causal model;
their exact singleton intervals are admissible. Retain the original deck/include
closure and expression/source provenance alongside those bits. This premise follows
the existing BSIM45 setter's supplied-bit boundary and changes neither resolver nor
point physics. It does not claim to enclose distinct unrounded SPICE expressions or
establish foundry accuracy. Another numeric premise requires its own explicit
source-owned input enclosure contract.

Do not own parser/model selection, whole-circuit assembly, descriptor regularity,
invariance, response/crossing certificates or foundry accuracy. Existing point
prepared coefficients, currents and analytic G/C are proposals and differential
references, never interval authority.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [Module](../DESIGN.md) | parent | Optional Native dependency boundary | Isolates C++ from portable point products | No default target dependency |
| [Kernel](../../CoreSpiceBSIM45/Kernel/DESIGN.md) | depends on | Exact source, preparation semantics and corrections | One constitutive physics source | Preserve limiter and zero-bias branches |
| [Arithmetic](../../CoreSpiceBSIM45/EnclosureArithmetic/DESIGN.md) | depends on | Interval/status operations | Every real operation is checked | No libm error assumption |
| [MOS resolution](../../CoreSpiceMOSResolution/DESIGN.md) | coordinates with | Immutable resolved declaration/parameter identity | Supplies input provenance | Point resolution alone does not prove unrounded expression bounds |

## Architecture

```text
hash-pinned b4set/temp/geo/check/load + definitions and static projection
  -> deterministic Clang C AST admission and source-specific C++ generation
  -> exact selectors/Given flags + checked interval numeric fields
mathematical raw input box under the explicit numeric profile
  -> fresh fixed local owner -> setup -> temperature/geometry/check
  -> sealed prepared interval coefficients and exact topology
bias box -> complete bounded branch replay -> I/Q projection -> atomic hull
  -> value inclusion
  -> derivative request: explicit incomplete refusal until separately qualified
```

## Contracts and Invariants

### Exact Source and Generation

`GenerateReplay.py` consumes the adapted canonical `b4set.c`, `b4temp.c`,
`b4geo.c`, `b4check.c`, `b4ld.c`, parameter setters/tables, `bsim4def.h`,
`compat.h` and `static_evaluation.inc`. A generated manifest fixes their bytes,
the Clang identity/arguments, accepted AST grammar and generator bytes. Capture
all pinned local C/header/include bytes once into a private temporary source tree
with the original Kernel/include layout; verify those captured bytes against the
lock before invoking Clang. Every AST command reads only that read-only captured
tree. Literal local include closure must remain within its pinned files, and
external include-search environment overrides are removed. The receipt retains
both original source paths and the captured file-map identity. Installed compiler
and system headers belong to the recorded toolchain boundary. Its output is
deterministic and direct source, not a general expression interpreter.
Unknown AST nodes, calls, pointer operations or unverified source transformations
fail generation. Generated numeric operations propagate every arithmetic failure.

Preserve numeric literal bits, selector/Given semantics, defaults, clamps,
diagnostic/fatal decisions, topology aliases, polarity and full static projection.
Normalize legacy K&R function declarations without changing expressions. Numeric
fields/temporaries/state/matrix elements use checked scalar replay; original
integer selectors, flags, indices and aliases remain exact. Owner-local pointers
are rebound to fixed admitted storage on every replay, never copied from a live
point context. Simulator services implement the same bounded fixed geometry,
node and matrix semantics. No original equation is replaced by hand-written
independent physics.

### Raw Preparation and Initial Profile

Replay setter admission, initialization, setup, geometry, temperature and model
checks from the original immutable raw input and conditions. Never initialize
coefficient intervals from a rounded prepared snapshot. Interval arithmetic
contains preparation roundoff instead of treating rounded coefficients as a new
model definition. Every possible admitted input must prepare successfully; a
fatal or undefined subdomain cannot be dropped while returning a partial hull.

The initial sealed selector profile is MOBMOD=0, CAPMOD=2, DIOMOD=1,
RBODYMOD=1, RDSMOD=0, RGATEMOD=0, IGCMOD=0, IGBMOD=0, TRNQSMOD=0,
ACNQSMOD=0, TEMPMOD=0, GEOMOD=0, PERMOD=1 and XPART=0. The actual raw
assignments and defaults must prove this profile. Retain all three internal body
voltages, body resistors, diode/impact-ionization currents, poly depletion,
charge-thickness, overlap and junction charge expressions. Coefficient-dependent
branches remain executable even if one inspected point disables them.

Original preparation uses `atan(minv)`. This profile must prove the complete
geometry-adjusted MINV is exactly zero, including L/W/cross terms; only then may
the exact identity atan(0)=0 apply. Otherwise return explicit unsupported status.
Positive-base powers use the arithmetic owner's checked exp/log composition.

### Branch Completeness and Domains

A comparison is certainly true, certainly false or ambiguous. For each ambiguous
decision, queue both branch prefixes and replay from fresh initial scratch.
Retain every successful feasible result, then hull only after all required paths
complete. A selected path alone is never authority. Exact equality faces and
forward orientation at signed VDS=0 retain their source meaning.

If a chosen branch cannot prove a sqrt/log/division domain over its input box,
do not clamp, omit it or choose a midpoint. Subdivide an independent input interval
deterministically at a representable interior midpoint, replay all closed children
and cover shared boundaries. Explicit zero/known threshold faces may be split
first. Prefer the largest normalized independent width, breaking ties by canonical
input order. If no strict finite split or no admitted resources remain, refuse.
Prefix replay may conservatively explore an infeasible branch; inability to prove
its domain yields refusal, never favorable elimination.

### I/Q and Derivative Capabilities

Successful value output contains full local nodal I and Q, including aliases,
body nodes and all retained charges. The static current projection remains the
same source expression; no fake capacitance, smoothing or hidden circuit change
is permitted. Ground/unused slot rules and conservation follow original mapping.

Derivative requests remain explicit incomplete refusals in this sprint. Future
authority must derive first-order interval jets from the same I/Q expression
graph on open smooth cells, with preprocessed coefficient enclosures independent
of bias. Existing manual analytic G/C may challenge a result but cannot establish
it. An equality branch assigning q=0 does not establish zero derivative: source
and drain junction zero-bias faces require neighboring limiting derivatives.

Release exponential limit constants do not exactly equal exp(+/-34). Therefore
neither value inclusion nor analytic G/C implies global continuity. A later
descriptor consumer must admit a proved continuous face or explicitly justified
jump treatment, or receive a seam-not-certified refusal. No source smoothing is
introduced to satisfy a consumer's theorem.

## Runtime Flows

The first internal boundary is one `CausalEnclosure::enclose` operation. It borrows
qualified raw assignments and local bias intervals and replays preparation plus
static evaluation together for every branch. This preserves preparation/bias
correlations and avoids publishing copied native pointer graphs or a rounded
snapshot. Its successful output is one complete I/Q hull with exact topology, conditional
on the supplied mathematical assignments. This output contains no deck/bin or
resolver qualification. A host proof record must bind exact input JSON, original
deck/include/bin and resolver evidence, raw bits, conditions, generated-source,
generator, arithmetic and runtime code hashes, and output. The actual-TT proof
receipt owns that binding; bare output is neither source-qualified Sky130 evidence
nor checked derivative/model proof.
An explicit derivative request refuses before evaluation until that capability
is implemented. Public Swift, a prepared-cache API and whole-circuit integration
are later consumers, not prerequisites silently simulated here.

## State, Ownership, and Lifecycle

One operation owns all mutable state. Fixed model/instance/geometry/circuit/state
and matrix storage is initialized before use, and every internal pointer borrows
that owner. Branch replay resets scratch from immutable qualified inputs. Queue
and output buffers are separately preadmitted and released exactly once on every
return. No native pointer, live context alias or mutable global cache escapes.
All output publication is atomic after successful completion.

## Failure, Concurrency, and Constraints

Caller-owned limits bound raw records, branch replays, input children, diagnostic
records, total work and retained/scratch bytes. Checked arithmetic precedes every
count/product/allocation. Every path and child uses the same cumulative budget;
no retries reset it. Source structure provides finite per-replay operation bounds;
activated stress loops retain the original ceil(NF) admission. Check caller
cancellation/deadline/source ownership before and after each bounded replay and
allocation boundary. Resource, environment, invalid input, fatal preparation,
unsupported source/profile, unresolved domain and incomplete derivative/seam
failures remain distinct; no partial result becomes success.

## Verification and Change Impact

Standalone proof owns generator determinism/source mismatch/AST refusal, actual
TT raw preparation and full-node I/Q inclusion, n/p reverse orientation, body
aliases/conservation, exact-zero and ambiguous branch faces, domain subdivision
and exhaustion, Given/temperature/bin/scale bindings, atomic failure, shared work
and storage, cancellation and cleanup. Independent high-precision and original
point references are differential tests, not all-box authority. Primitive and
branch-composition inclusion establish the latter. Derivative and descriptor
completion require separate behavioral evidence before removing incomplete
markers. No point-target, WASM or Embedded qualification follows from this Native
proof, and no actual causal-response success is claimed by an I/Q box alone.
