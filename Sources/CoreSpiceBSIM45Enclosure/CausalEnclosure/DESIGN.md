# BSIM45 Causal Constitutive Enclosure

## Purpose and Scope

Own source-specific deterministic generation and bounded interval replay of raw
BSIM4.5 preparation and full local nodal I/Q. Parent:
[BSIM45Enclosure](../DESIGN.md). No children. The first coherent implementation
boundary is raw setup/temperature/geometry through I/Q inclusion. Derivative
authority is explicitly separate. J1 adds same-source first-order jets only on
strictly smooth bias boxes; equality faces, global seam continuity and descriptor
composition remain separate obligations.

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
numeric premise. The existing public MOS resolver's finite evaluated binary64 parameter bits,
in each original native setter's declared units, selected declaration/bin, Given
setter presence, geometry/scale
and frozen temperature bits are the mathematical inputs of this new causal model;
their exact singleton intervals are admissible. Retain the original deck/include
closure and expression/source provenance alongside those bits. This premise follows
the existing BSIM45 setter's supplied-bit boundary and changes neither resolver nor
point physics. Raw parameters are not universally SI: for example, native TNOM
receives Celsius and the original setter adds CONSTCtoK. Explicit ambient/nominal
condition fields remain Kelvin. Geometry and output I/Q retain their declared SI
units; no extra host conversion is inserted. It does not claim to enclose distinct
unrounded SPICE expressions or establish foundry accuracy. Another numeric premise requires its own explicit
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
  -> same-source J1 smooth-box interval jets
  -> unproved equality/seam or descriptor request: explicit refusal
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

Each process-corner input retains its exact primitive source/include closure,
selected bin and original native setter units. An explicitly named Liberty
condition source reference binds ambient temperature and supply; the caller's
nominal Kelvin and the model TNOM setter remain independent inputs. TT input
cannot serve as SS/FF authority merely because selectors or a numeric `process=1`
coincide. The proof exporter's optional `--corner` path captures the three process
corners with their exact Liberty sources. These captures establish input authority
only, not characterization, STA or constitutive/derivative qualification.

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

The value API and derivative API have distinct outputs. J1 derives first-order
interval jets from the same generated I/Q expression graph on strictly smooth
bias boxes, with preparation coefficient enclosures independent of bias. Existing
manual analytic G/C may challenge a result but cannot establish it. An equality
branch assigning q=0 does not establish zero derivative: source and drain junction
zero-bias faces require neighboring limiting derivatives and are refused by J1.

Release exponential limit constants do not exactly equal exp(+/-34). Therefore
neither value inclusion nor analytic G/C implies global continuity. A later
descriptor consumer must admit a proved continuous face or explicitly justified
jump treatment, or receive a seam-not-certified refusal. No source smoothing is
introduced to satisfy a consumer's theorem.

### J1 Indexed First-Order Jet Contract

The private `ReplayScalar` retains its interval, initialized bit and existing
24-byte layout on the qualified ABI; its padding holds a private UInt32 gradient
index. `UINT32_MAX` means structurally independent of every bias coordinate.
It does not mean merely that a computed derivative is zero: a saturated branch
can have zero local derivative and still depend on bias at its seam. Constants,
raw assignments, temperatures, geometry, multiplier and gmin use this sentinel.
No derivative is taken with respect to a model parameter or preparation input.

One `Replay` owns its gradient arena, whose immutable entries each contain exactly
13 interval partials. Copies of scalar values copy only an index. The index is
validated against that replay's live arena, never returned or retained outside
its invocation, and never reused across branch-prefix replays. Operand component
values are obtained before any append or growth; no pointer or reference into
an arena buffer survives its reallocation. No mutable global context or general
expression graph/interpreter is introduced. Value mode creates no arena entries,
performs no gradient arithmetic or gradient copies, and preserves the original
value-operation order, cumulative work and admitted value-storage size.

Preparation executes first with all coefficients structurally bias-independent.
Only after setup, temperature/geometry and exact topology admission does bias
seeding create unit coordinate derivatives for active local nodal voltages.
Ground, unused slots and the excluded charge node remain exact constant zero.
Both original load passes and the original current/charge projection carry jets;
there is no promotion of manually coded conductance/capacitance to authority.
In particular, differentiate the actual `-rhs + matrix*bias` current expression
and the full original static charge projection, including aliases and polarity.

For every coordinate, checked interval operations implement add/sub, product,
quotient, exp, log, sqrt and positive-base power chain rules. Quotient uses
`(da - (a/b)*db)/b`; log uses `da/a`; sqrt uses `da/(2*sqrt(a))` and requires a
strictly positive argument in a bias-dependent expression. Power uses
`exp(b*log(a)) * (db*log(a) + b*da/a)` with positive base. Bias-independent
expressions need only their existing value-domain admission and retain zero
partials. `abs` of a bias-dependent expression requires a strict sign. The sealed
`atan(0)` shortcut requires structural bias independence as well as exact zero.
Integer conversions and topology/selector decisions must remain bias independent.
All primitive arithmetic/environment failures retain the original typed cause.

Coefficient-only ambiguous branches retain the existing complete prefix replay.
Apart from the exact source-specific smooth-equivalence certificate below, a
bias-dependent comparison is admitted for J1 only when interval bounds prove
strict separation from equality; equality, touching or overlapping bounds return
`seamNotCertified`. This applies even when the value comparison would be certainly
true or false through a non-strict inequality. J1 never treats hulls of adjacent
branch gradients as proof of a classical derivative or continuous charge law.
Input subdivision may resolve an ordinary arithmetic domain, but cannot delete
an equality face. Unproved junction-zero, drain/source orientation, VdseffCV zero
assignment and release exp-limiter faces remain explicit seam refusals.

The sole source-specific observable-slice exception is the original
`cs_bsim45_load` convergence subtree (`b4ld.c` check-convergence block). Its
only writes are local `Idtot`, `Ibtot`, `tol0` through `tol6`, and integer
`ckt->CKTnoncon` increments. Its only calls are `fabs`. The generator checks the
exact allowed local/member read set, local assignment set/counts, calls and four
counter increments; it rejects unknown writes, calls, declarations, pointer effects
or escaping control. It also proves no later lexical use of the written locals,
and no `CKTnoncon` use anywhere else in the load function. The sealed replay owns
exactly one model/instance, each load has fresh C locals, and the outer static
projection does not consume `CKTnoncon`; neither values nor derivatives of these
writes can affect the observable I/Q result. This is a pinned-source audit, not a
generic slicer or permission to ignore physical branches.

Generation surrounds only this audited subtree with
`auto scope = replayContext.convergenceValues()`. The scope retains every original
value arithmetic operation, comparison, prefix alternative, arithmetic failure and
counter write. Only jet propagation and strict derivative seam admission are
masked: diagnostic abs-at-zero and equal MAX operands do not imply a physical
I/Q seam. Existing arena indices remain valid and checked while masked. A
noncopyable automatic scope restores the previous mask on normal exit or throw;
it allocates nothing and charges no extra value work. All physical guards outside
this exact source slice retain the strict J1 rule. Missing, ambiguous or changed
side-effect/read contracts fail generation before output publication. Generated
site ordinals remain unchanged, and value-only bits/work/replays/storage must
match the qualified value path.

One physical guard has a separate exact smooth-equivalence certificate: the
source-locked Vdseff numerical-stability choice. Write `a=Vdsat`, `t=T1`,
`s=sqrt(t*t+4*delta*a)`, with `a>0` and bias-independent `delta>0`. Then
`q=s-t>0`, `q*(s+t)=4*delta*a`, and the source alternatives
`a-(t+s)/2` and `a*(1-2*delta/q)` are the same analytic function. For each of the
three source coefficient directions the preceding source assignments establish
`ds=(t/s)*dt+(2*delta/s)*da`. The difference between the two source dVdseff
formulas is `(s*ds-t*dt-2*delta*da)/q=0`. This proves equality of the actual
source coefficient functions without assuming that hand-written G/C are correct
derivatives. Full I/Q AD, including differentiation through these expressions,
remains the sole derivative authority.

The generator admits exactly one matching IfStmt and validates semantic AST
fingerprints of the immediately preceding eleven definition statements, the
complete two-branch subtree and its enclosing compound's subsequent tail. The
normalization removes identity/location fields and binds goto targets to source
label names. The pinned tail was audited to kill T4/T5/T6 before every later read;
its fingerprint rejects a new live scratch use or any changed downstream control.
The definition and branch fingerprints pin all four observable assignments and
all scratch expressions. The original source lock remains required; this is not
a general identity finder, SSA analysis or permissive guard list.

Only this condition is emitted as `vdseffStability(T1, zero, Vdsat, delta, site)`.
Strictly separated and value-only comparisons retain the existing path. When a
bias-dependent guard touches/overlaps equality, the runtime additionally requires
strictly positive interval lower bounds for Vdsat/delta and a structurally
bias-independent delta. Otherwise it returns `seamNotCertified`. Successful
admission replays every original value branch with full jets; it does not mask
derivatives, choose a favorable branch or remove any sqrt/division domain failure.
The Vds=0 override and every other physical guard remain strict, apart from the
following separately proved upper-bound relation at the immediately next clamp.

The same pinned definition/branch/tail also identifies the unique immediately
following Vdseff upper clamp. Its tail begins with the exact Vds=0 override and
then this clamp; no other Vdseff assignment intervenes. With `d=Vds>0`, the zero
override cannot execute. For the same positive a/delta domain and `t=a-d-delta`,
`r*r-(t+2*delta)^2=4*delta*d>0`, so `r>|t+2*delta|` and
`F-d=(t+2*delta-r)/2<0`. The original real function therefore cannot activate
this clamp. This relation resolves interval dependency overlap without changing
the source function or relying on rounded point values.

`audit_vdseff_upper_bound` first requires the unchanged complete Vdseff audit and
then selects only this pinned tail condition; source ordinal alone grants no
authority. Generation emits `vdseffUpperBound(Vdseff,Vds,Vdsat,delta,site)`.
Only a bias-dependent overlapping comparison admits the relation, after fixed
work/checkpoint admission and strictly positive interval lower bounds for a, d,
delta plus structurally bias-independent delta. It returns false by the proved
source identity, without masking jets. Failure of these hypotheses returns
`seamNotCertified` with the original site. Value mode and strictly separated
comparisons retain the original operation and prefix behavior. Derivative work
and replay counters still charge the actually executed operations without reset.
All retained branches and sqrt/division domains remain checked; this excludes
only a rigorously impossible clamp alternative. The Vds=0 physical face and
unrelated clamps retain their original strict J1 admission.

A single source-bound range contraction applies to the immediately following
`diffVds=Vds-Vdseff` subtraction, not to individual downstream physical guards.
Let `Delta=d-F`, `b=a-d+delta`, `s=a+d+delta` and the same positive-domain r/t.
The exact derivatives are
`Delta_a=(b/r-1)/2<0`, `Delta_d=(1-t/r)/2>0` and
`Delta_delta=(s/r-1)/2>0`. Their strict signs follow respectively from
`r*r-b*b=4*delta*d`, `r*r-t*t=4*delta*a`, and `s*s-r*r=4*a*d`.
Thus the minimum is at `(a.upper,d.lower,delta.lower)` and maximum at
`(a.lower,d.upper,delta.upper)`. Existing outward interval primitives evaluate
these singleton corners. If a corner's b interval is nonnegative use
`2*delta*d/(r+b)`; otherwise use `(r-b)/2`, including a b enclosure straddling
zero. Both are exact identities on the proved domain; there is no midpoint,
epsilon or assumed libm accuracy.

`audit_vdseff_difference` reuses the full pinned prelude/branch/tail verification
and identifies only the tail's exact subtraction AST node. Generation emits
`vdseffDifference(drain,effective,saturation,delta,site)` there. It computes the
original subtraction and its complete gradient first. Value mode returns that
result unchanged, with no additional arithmetic, arena entry or work. Derivative
mode requires finite strictly positive a/d/delta enclosures and structurally
bias-independent delta, otherwise `seamNotCertified`. It intersects the original
value interval with the two outward corner endpoints, retaining the exact same
gradient index and all 13 original partial intervals. This is a rigorous jet range
contraction, not differentiation of a bound formula. Empty intersection explicitly
returns `notCertified` and retains the intersection primitive cause/site; it is
never ignored, widened or repaired. Other primitive/environment/owner/resource
failures retain their original causes. Corner operations and intersection share
fixed checked work/checkpoint admission with the original replay; fixed temporary
storage is included in derivative scratch. No per-CLM/SCBE branch exemption,
physical-face reinterpretation or change of bias box is introduced.

The proposed internal entry is
`encloseDerivatives(const Input&, const Limits&, Budget&, DerivativeOutput&)`.
`DerivativeOutput` owns the ordinary `Output values` plus row-major 13-by-13
`dCurrent_dBias` and `dCharge_dBias` interval arrays. It has no escaped arena
indices. This entry requires `Input.capability == constitutiveDerivatives`;
the ordinary value entry requires `values`. A capability/output mismatch is
`invalidInput`. Successful derivative output certifies all partials on the admitted
smooth box only, uniformly over admitted bias-independent coefficient enclosures.
It certifies neither equality-face continuity nor a complete descriptor/history.
Every output remains unchanged until all paths/children and all partials succeed.

Arena entry count and byte arithmetic are checked before growth, including the
UInt32 sentinel bound. Deterministic growth admits old and new backing buffers
simultaneously against the existing `maximumStorageBytes`; no new public limit or
unbounded allocator is introduced. Allocation/copy/initialization, fixed 13-way
arithmetic and output merging use the same cumulative work and checkpoints.
Fixed derivative outputs and scratch are admitted before evaluation. Capacity,
allocation, cancellation, owner and arithmetic failures propagate without a
value-only fallback, partial derivative publication or budget reset.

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
The separate J1 derivative entry follows the same preparation and replay path
with the smooth-box restrictions above. Public Swift, a prepared-cache API and
whole-circuit integration are later consumers, not prerequisites silently
simulated here.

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

Each public entry records its last failure in the caller-owned progress budget:
`Budget::FailureContext { status, arithmeticStatus, sourceOrdinal } lastFailure`.
Entry clears only this fixed context to ok/ok/unknown; cumulative work, replay and
input-box counters are preserved. Replay failures retain the original interval
primitive status and generated source ordinal rather than erasing them at the
noexcept boundary. Unknown locations are `UINT32_MAX`, including owner/capacity
failures outside generated operations and manual composition operations; they
are never reported as a fabricated source site zero. Success leaves the context
ok/ok/unknown. Allocation/unknown exceptions retain their existing status with
unknown ordinal. This record is progress state, outside atomic numerical output;
it introduces no callback, global state, schema, numerical work or value-storage
change. Reusing a budget must replace stale failure context without resetting its
resource consumption.

## Verification and Change Impact

Standalone proof owns generator determinism/source mismatch/AST refusal, actual
TT raw preparation and full-node I/Q inclusion, n/p reverse orientation, body
aliases/conservation, exact-zero and ambiguous branch faces, domain subdivision
and exhaustion, Given/temperature/bin/scale bindings, atomic failure, shared work
and storage, cancellation and cleanup. Independent high-precision and original
point references are differential tests, not all-box authority. Primitive and
branch-composition inclusion establish the latter. Derivative and descriptor
completion require separate behavioral evidence before removing incomplete
markers. J1 proof independently challenges primitive derivatives and the actual
NFET98/PFETHVT89 smooth forward/reverse full 13-by-13 outputs (including their
actual NOFF 3.4037/4 rather than an assumed one). It checks constant preparation,
active/unused seeding, aliases, conservation/gauge behavior, deterministic fresh
arena replay, unchanged value results/work/storage, seam refusal, arena growth
capacity/cancellation and atomic output. Original analytic G/C and finite
differences are differential challenges, not the inclusion proof. No point-target, WASM or Embedded qualification follows from this Native
proof, and no actual causal-response success is claimed by an I/Q box alone.
