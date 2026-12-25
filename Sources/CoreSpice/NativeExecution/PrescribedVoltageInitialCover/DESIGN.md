# Conditional Prescribed-Voltage Initial Cover

## Purpose and Scope

Parent: [NativeExecution](../DESIGN.md). No children. Check a finite cover of all
initial algebraic states in an explicit reduced-coordinate/source domain. The
result is conditional on that domain. The separate exterior proof below derives reduced initial containment only
under its checked hypotheses. General PR20 completion remains separate.

The package-only implementation follows this contract. Qualification is required
before any successful runtime path is treated as complete.

## Responsibilities and Boundaries

Own exact tree coverage, strict actual-H component exclusion, matching of existing
checked initial-root inclusions, explicit unresolved leaves and retained evidence.
Do not search for roots, implement model equations, accept H/J callbacks, construct
a global InitialSetScope or claim source-family/history completeness.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [NativeExecution](../DESIGN.md) | parent | Exclusive preparation/control | Actual owner | No replacement ledger |
| [PrescribedVoltageChart](../PrescribedVoltageChart/DESIGN.md) | depends on | Strong B P Q=0 and checked InitialRoot | Root witnesses | Failed root is not exclusion |
| [PrescribedVoltageValues](../PrescribedVoltageValues/DESIGN.md) | depends on | Complete actual F0/Q and original inventory | Exclusion values | Preserve all guard leaves/aliases |
| [ValidatedParametricRoot](../../../CoreSpiceAnalysis/ValidatedParametricRoot/DESIGN.md) | indirect dependency | Strict Krawczyk inclusion/q<1 | Existing numerical lemma | No domain/global-root authority |
| [RangeExecution](../../../CoreSpiceOSDI/RangeExecution/DESIGN.md) | indirect dependency | Source/setup/domain/cleanup | Actual source conditions | Finite queries do not prove tails |

## Architecture

```text
actual owner + checked strong B/L plane + original D/exact initial context
  + explicit Z0/initial U0 + untrusted split tree
  + actual Values / existing InitialRoot witness references
      -> exact geometry / owner / source / condition checks
      -> excluded | included | unresolved leaves
      -> immutable conditional cover; complete iff unresolved count == 0
upper global initial-set inclusion remains separate
```

## Contracts and Invariants

### Target

The target is the ENTIRE exact endpoint product Z0 times the ENTIRE initial
normalized source product U0, intersected with the actual prescribed-source
constraints and original D. Z endpoints are finite normalized CompensatedValue
pairs in the actual forest reduced order. U endpoints are finite Double values
in the original source laws' normalized ranges. Initial time is the same exact
represented singleton context required by InitialRoot. Actual source device,
rail/time law, program/setup/topology, worker/profile and query conditions retain
the existing lower contracts. No internal, thermal, flow or formal source-current
section is silently removed or given a new ground.

B is a checked strong-null-charge row selector and L its canonical complement.
For a target point d0 IS z_L; a leaf derives its d0 parameter box by projecting
its Z endpoints onto L. No additional initial-coordinate restriction or q0 is
introduced. The target equations are the existing
Hinit=(z_L-d0, B P F0(Az+E phi0)). A root witness may cover larger d0/U ranges,
but must cover every leaf tuple. Actual Q remains the existing post-root query.

### Exact Split Tree

One rooted finite binary tree starts at exactly Z0 times U0. A split uses one
axis and an exact represented point strictly inside its interval. Children keep
all other endpoints and share that SAME split endpoint, so their CLOSED boxes
union to the parent and overlap only on its face. U splits must be representable
by the existing Double source API; no rounded replacement is accepted. Rebuild
child domains rather than trusting caller leaf boxes. Reject cycles, shared or
missing children, unreachable records and missing/duplicate leaf evidence.

Shared faces are not dropped. A face root is accounted for by a matched larger
checked-root box or remains unresolved. Overlapping root certificates do not
imply distinct roots; this operation certifies a covering union, not a root count
or branch-continuation identity.

### Leaf Evidence

| Classification | Required independent check |
|---|---|
| Excluded | Build Hcell from actual Values enclosing the WHOLE leaf image and derived d0 box, summing all original F0 rows through P before B selection. Some finite outward component has lower>0 OR upper<0. Retain the row, enclosure and actual Values/source condition. No differentiability or new solver is needed for this sign theorem. |
| Included | Existing private-init InitialRoot has the same owner/control, source conditions, B/L/order and initial time. WHOLE leaf Z is contained in its retained checkedLower/checkedUpper, and WHOLE leaf d0/U projection in its parameter ranges. Use checked Z, never proposal or clipped Krawczyk image. Its uniqueness then accounts for every root in the leaf. Root-box-subset-leaf is insufficient. |
| Unresolved | No accepted witness. No success/absence claim. Zero touch, root .uncertified, singular Y, unsupported source or an unproved domain lift must not be treated as exclusion. |

Witness domains must cover the leaf, not merely overlap it. Query OriginalD is a
checked subdomain of the declared original D and contains the whole relevant
lift; source/context identity is checked, not inferred from similar scalar
images. A partially escaping lift is never clipped. A finite complete cover
proves only that every target Hinit root belongs to a retained checked-root box.
It does not prove existence for every parameter tuple. An all-excluded target is
empty only by strict component proofs, not by a failed source or root query.

### Package Boundary

The existing prepared owner can expose this package-only operation through an
extension located in this component:

```swift
package borrowing func checkPrescribedVoltageInitialCover(
    structure: NativePrescribedVoltageInitialStructure,
    originalLower: [CompensatedValue], originalUpper: [CompensatedValue],
    initialNormalized: [ClosedRange<Double>],
    proposal: NativePrescribedVoltageInitialCoverProposal,
    limits: NativePrescribedVoltageInitialCoverLimits,
    cancellation: CancellationToken
) throws -> NativePrescribedVoltageInitialCover
```

The proposal contains finite tree topology, exact
splits and typed existing Values/InitialRoot references, never executable proof
callbacks. Limits explicitly bound axes, nodes/depth, witness references and
logical temporary/result bytes. The result is final, immutable and private-init,
retaining original target/source scope, counts, isComplete and indexed or scoped
borrow inspection of leaves. There is no public/global InitialSetScope factory.

### Independent Strong-Plane Access

Current InitialRootAssembly checks strong BQ and full-domain source identities
before Krawczyk, but exposes them only after root success. Values alone does not
prove BQ=0; PreparedNativeCircuit.devices is private. Requiring a successful root
to attest excluded/empty domains is circular.

The minimum shared check produces an immutable internal initial-plane witness containing the same
record/control, Values, B/L/forest mapping and existing checked full-domain source
identities. Factor only the existing strong-BQ/source-binding part out of
InitialRoot; retain its arithmetic, failure order and cumulative control. Both
InitialRoot and the independent Cover witness factory invoke the same checked-plane routine. No arbitrary caller can create it.
The package factory follows the actual prepared-owner path; callers cannot
substitute devices. No model equations or existing root checks are duplicated.

## Runtime Flows

The checker is synchronous and performs no model query. The existing actual-owner
operations first produce Values and InitialRoot witnesses; their source failure
and cleanup behavior is unchanged. Reusing a witness for several leaves requires
each leaf's complete containment check. Explicit unresolved leaves may preserve
unrefined parents; no automatic solver/search is introduced.

## State, Ownership, and Lifecycle

Borrow caller-owned immutable proposals. Admit fixed scratch, result metadata and
witness-reference arrays BEFORE initialization/copy, with checked capacity and
old/new coexistence. Existing Values/root/source/program backing retains its
original leases; no physical duplicate charge is claimed. The immutable result
holds its own metadata lease and all referenced owners until final-copy release.
No Span escapes inspection or crosses await.

All cells share the ORIGINAL mandatory preparation control: no per-cell reset,
work refund or new controller. Traversal scratch is exclusive local state; no
new mutable cache or target-conditional synchronization is introduced.

## Failure, Concurrency, and Constraints

Malformed geometry, foreign owner/source/context/plane and insufficient or forged
witnesses are typed failures. Explicit unresolved leaves are valid partial-cover
evidence. Resource/cancellation failures propagate without publishing a partial
result or manufacturing an unresolved success. Check supplied/Task cancellation
before and after fallible control callbacks and in bounded traversal/copy loops.
No callback runs under a Mutex. Concurrent calls use separate scratch and the
same existing synchronized cumulative control.

## Verification and Change Impact

New disjoint Native pure and actual-source cover test files own the following:

- Separate algebraic branches: one witness cannot hide the other; both branches
  plus excluded remainder close only the explicit finite target. Full parameter
  ranges are preserved, not replaced by midpoint values.
- Root on a shared split face, leaf/checked-root containment direction, omitted
  child/leaf, changed endpoint, shared/cyclic child and duplicate evidence.
- Strict positive/negative actual-H exclusion versus zero touch, failed/singular
  Krawczyk and explicit unresolved. Source, B/L, d0/U, context, OriginalD, owner
  and raw/global inventory mismatch refusal.
- Pre-spent cumulative work, every reservation/cancellation refusal, no partial
  publication, temporary refund, owner reuse and last copied result refund.
- Existing isolated-C initial-coordinate and actual SDK fixtures keep original
  source bytes and execute without skipping. No invented DC/zero-charge rule.

Existing InitialRoot/Chart test bodies and numerical contracts remain unchanged.
The lower factoring requires their affected focused regression once
at the stable boundary. Global initial-set inclusion, continuation and all-history
proof remain separate open obligations even after a complete finite result.

### Reproducible actual-source fixture identity

The polynomial test image is generated from the tracked analytic Verilog-A
source and an exact compiler/profile command. Mach-O `LC_ID_DYLIB` contains the
output path, so a clean generation can have a different image digest while
retaining the same source-bound numerical program. The test-only environment
`CORESPICE_INITIAL_COVER_POLYNOMIAL_LIBRARY_SHA256` declares that run's exact
image identity; omission retains the historical `566f89175f9b59ee572b7243db48331f3657f80c54f36dd3118738a09782ae7a`.
The fixture compares the actual copied image digest against the declaration
before model acquisition and cleans failed staging. A mismatched declaration
refuses. The isolated image-identity test exercises this gate before constructing
any other model fixture, so the explicit bad-hash run acquires no model owner.
The runner must bind source/compiler/profile/command/output identities
in its immutable receipt before injecting the new hash.

For each tracked source under `Tests/CoreSpiceOSDITests/Fixtures`, use
the qualified external OpenVAF image with SHA-256
`64632e38a4d4581e43f67c46c4e2ea06f046f7afab62c9995b4e294d35105ee5`
and semantic profile `a85f38191b22ccf3b084f0892ee0fa51752d37f0defa6b62dee929935be35104`.

```sh
timeout 30 "$compiler" --full-residuals --precision-v1 "$CORESPICE_GLOBAL_CHARGE_SEMANTIC_SHA256" -o "$output" "$source"
```

| Source suffix after `initial_cover_` | Environment key | Source SHA-256 | OSDIPR1 SHA-256 |
|---|---|---|---|
| polynomial.va | POLYNOMIAL | b5b2aa11fd3eaa04f0f64aaddd3a1a25665199b0d6a24d2549cf90239472f433 | c914f4a82cb431ddebc715c7b0f9686b17de9d6c5916bc3d249f413a3d5f04b4 |
| hidden_root.va | HIDDEN | 0ca9eefe9014765c4e08afd88d58e8c72a566b9bc10fac64a5545bf12569e234 | f7a09462e44721e06c46339a4359de70b3338e21c2f9a163ff2fb27cfda0bdfb |
| charge.va | CHARGE | 78304aa58b69e93d8bcce29419f7ba6002a1010acc5886829f4a388cf7588760 | 166c502b35824193efa8ded778295b152c32c35316af1e0f5d2f81bc3d2bda55 |

Bind each generated image path and its receipt digest using
`CORESPICE_INITIAL_COVER_<KEY>_LIBRARY` and the corresponding
`_LIBRARY_SHA256` variable. The digest is over the image, not the
receipt JSON. Require the matching descriptor and pinned program on the
actual prepared owner. The charge fixture has no historical image default.

For the polynomial fixture the expected descriptor, single raw/active node, fixed source-bound program
`c914f4a82cb431ddebc715c7b0f9686b17de9d6c5916bc3d249f413a3d5f04b4`, exact worker
and all numerical/negative assertions remain unchanged. A newly generated image
is recorded as new availability, never as reproduction of the historical image
or new qualification of the compiler/worker/model families.

### Exterior proof authority

The separate package operation binds the checked structure, original domain D
and singleton time, actual prepared model/PVT, source laws, reduced forest and
B/L selectors. Its target Z has exact reduced endpoints. A finite D is a query
domain, never a physical clamp. Only the private result constructor can retain
the input evidence, exact target, method and checked conclusion together.
There is no scalar certificate initializer or unscoped success Boolean.

| Request | Antecedent | Guarantee |
|---|---|---|
| Affine root | Same retained Values identity and selectors, no foreign model, checked box inside Z | For every retained d0,U, every root is in Z |
| Row dominance | Actual projected affine terms and explicit enclosed d0 inside Z | Conditional containment over precisely these d0,U, without an existence claim |
| Bounded history | Actual passive graph and entire bounded responses | Every initial reduced voltage is in Z for the complete source class below, or proved noncompact, or inconclusive |

An affine proof uses the exhaustive concrete linear producer check already
performed by InitialStructure and InitialRoot. Affine native terms and the
forest lift hold globally, including all DC offsets. For fixed p=(d0,U) and
two roots of Hinit, their difference v satisfies v=(I-YJ)v. The checked
infinity norm q<1 implies v=0. Strict Krawczyk inclusion supplies existence
inside the checked box. Require checked box inside Z, independently of the
opposite leaf-inside-checked-box test in finite coverage. Neither a local
OSDI derivative nor failure to find a root proves exclusion.

The independent sufficient row test projects every static term through P,A
and forms the offset using the actual lifted source contributions, DC rows
and dynamic intervals. For each algebraic row subtract an upper bound on
absolute off-diagonal terms from a lower bound on the absolute diagonal.
Only a strictly positive margin permits division. The coordinate of maximum
absolute magnitude gives R = max_i upper(abs(offset_i)/margin_i). Use
CompensatedEnclosure throughout, including division residuals and nonzero
subnormal upper bounds. Require [-R,R] inside each algebraic target and
all d0 intervals inside their dynamic targets. A missing margin or insufficient
box is inconclusive. Overflow is a numerical failure. No approximate zero test.

#### Entire bounded passive responses

Apply the [bounded entire contract](../../../CoreSpiceOSDI/RangeExecution/DESIGN.md#bounded-entire-response-contract)
to the actual positive resistor graph with positive grounded capacitances
exactly on L, grounded independent prescribed inputs and free voltage axes.
Use the full normalized [0,1] input range in both time directions even if a
finite Values query covers one phase. This includes every allowed continuous
piecewise-linear input and constant, independently per source. Other topologies
need independent evidence. A query domain, sample, DC initialization, or
invented initial charge cannot restrict the family.

For each free resistor component with a path to a boundary, the Dirichlet
Laplacian is positive definite by its sum of positive edge energies. Harmonic
elimination of zero-charge nodes preserves nonnegative boundary weights and
gives a positive definite Schur complement S with nonpositive off-diagonals.
For positive diagonal C, -C^-1 S generates a positive exponentially stable
flow by similarity to a symmetric negative definite matrix. The bounded
entire solution is the past convolution since every bounded homogeneous
term vanishes from the infinite past. Its nonnegative weights sum to one
by the constant-one boundary solution. Harmonic reconstruction preserves
the same bounds. This proves voltage containment from the checked network.
An unanchored component instead admits every constant common voltage K
with zero branch drops, also for isolated grounded C. The anchored components
admit the bounded solution above, so this is constructive noncompactness.
Neither conclusion grants complete original-current, continuation or release
authority. Foreign OSDI tails without independent evidence are inconclusive.

A checked join requires a complete finite cover of exactly the same Z,
Values and B/L. History composition additionally requires full normalized
source coverage. It establishes only the intersection with the cover's
original D and source assumptions. The caller still owns original-state
containment, branch continuation, seams and existence for every history.

#### Failure, lifetime and bounds

Validate before allocation. Bound axes, retained result/target and scratch
with checked byte arithmetic. Reuse already charged immutable Values, root and
optional cover. The same preparation control checks original, call and Task
cancellation around every accounting callback and before publication. Abort
after observed cancellation, preserve an external callback's thrown failure,
roll back pending and temporary tickets, and retain result storage only through
the last reference. Work remains cumulative. No callback runs under the mutex.
Malformed scope, owner mismatch, capacity, arithmetic and cancellation are
distinct from absence of proof. The component tests are mapped in [SPEC](../../../../SPEC.md#initial-exterior-proof-acceptance).

Consumers obtain distinct non-forgeable Conditional, Uniform and Noncompact
values from the checked result. Only enclosure evidence can expose a joined
finite cover. A diagnostic status cannot satisfy a typed evidence requirement.
Use n original axes for the local axis limit, k reduced endpoints and m sources.
The passive check uses O(n) graph storage, union by size, a direct L mask and
the source branch axis for selection. The sparse row test uses O(n+t) scratch
for t retained native terms, including the lower lift leases and both sort
buffers. All coordinates use unit scaling in their own SI unit.

## Exterior composition and full initial relations

Use the union of both closed outer half-spaces of each algebraic axis.
All other algebraic axes remain unbounded. Keep the actual dynamic box and
the full retained source intervals. Lift source offsets by the retained
reduction. Project native terms and each raw F row, including aliases, before
testing a strict sign in an algebraic row. Admit no caller-supplied slope
as a global law. An unexcluded cell retains the unreduced equation obligation.
A complete finite cover joins only on the existing exact structure and target.
The mathematical proof uses the independently metered cold exterior operation
in RangeExecution. The original finite worker does not accept infinite inputs.
No solver state is modified. Proof publication follows the final accounting
check. All temporary storage is local to each invocation.

## Original linear rows and entire DC initial sets

Prepared circuit → opt-in original-axis inspection → checked device
coefficients and one-sided source jets → full passive descriptor relation
in [Analysis](../../../CoreSpiceAnalysis/PrescribedVoltageReduction/DESIGN.md#full-passive-descriptor-relation).
The old conditional producer set is unchanged. Only concrete native devices
can enter this path. Check the prepared variable map, both node positions,
all branch identities and the actual effective conductance, capacitance,
inductance and source waveform. E stores signed charge and negative flux.
Keep the prepared record, cut, side and immutable result under the same
cumulative accounting control. Validate witnesses against every original
axis, including free currents. Never turn an omitted coordinate into zero.
A local side has no infinite-past authority. Entire DC queries require
constant source laws. Preserve cancellation and the original refusal cause.
Nonlinear and unsupported sources must remain explicit obligations.
NativeLinearInitialRelationTests owns this composition and its rollback.

## Algebraic history from a complete cover

With no selected source, every reduced coordinate is an original axis.
Require every row algebraic, the original strong zero native charge plane,
constant unselected sources and the autonomous all-space OSDI check from
[RangeExecution](../../../CoreSpiceOSDI/RangeExecution/DESIGN.md#cold-exterior-proof-boundary).
A finite target alone is insufficient. Require the joined complete partition,
including no unresolved leaf, and strict exclusion on the full complement.
At every cut the history is a root. Each retained root in turn gives a bounded
constant solution with zero signed storage. Overlapping root certificates
can refer to the same response. Expose the actual leaf witnesses without
inferring a count of distinct solutions. The finite proof can prove absence
only when every leaf is excluded and the exterior is checked as well.

## Fixed input history at the origin

The prepared waveform owns its exact ordered PWL points and constant
extensions. Scan all producers for each next distinct positive knot under
the preparation's cumulative work control and maximum breakpoint count.
Check zero explicitly, even when the first knot is later. A constant source
is valid throughout. Retain the bounded-past relation immediately before
zero. The joined right relation consists of all right-side states accepted
by the same owner and one shared storage vector. Check local consistency
and total successor coverage at each knot, and equilibrium existence at
the last constant segment before publication. Keep at most two additional
descriptor relations and a joint elimination workspace, independent of
the number of knots. No finite run or selected initial voltage is used.

## Coupled passive voltage enclosure

For k free voltages x, ground and independently grounded voltage inputs u,
let G and C be the free conductance and capacitance blocks and B and D
their respective free-to-boundary blocks. Require actual positive resistor
and capacitor edges and an anchored resistor path for each free vertex.
Then G is positive definite and C is positive semidefinite, possibly singular.
Let h extend the instantaneous boundary values harmonically on the capacitor
graph. Choose zero on components without a boundary. This linear extension
stays in the global rail interval [l,r] including ground and satisfies
C h + D u = 0. With z = x - h the full free charge is C z, so the equation
is C z' + G z = f with f = -(G h + B u). This handles corners without
differentiating a source slope. At a corner charge continuity preserves
every positive storage mode. The zero modes obey the algebraic equation.

Write S for the sum of all edge conductances, m for their positive minimum
and W = r - l. Testing against any free vector with zero boundary and
applying weighted Cauchy-Schwarz on edges gives
|vᵀ f| ≤ √(vᵀ G v) √S W. Diagonalize G^(-1/2) C G^(-1/2) orthogonally.
In these coordinates w of G^(1/2) z, each input component has magnitude
at most √S W. Every positive eigenvalue gives a stable scalar filter with
unit integral from the infinite past. A zero eigenvalue gives the input
directly. Thus zᵀ G z ≤ k S W² for every bounded entire response. Along a
simple path of at most k resistor edges to a boundary,
|z_i|² ≤ (k/m) zᵀ G z. Each x_i therefore belongs to
[l - k W √(S/m), r + k W √(S/m)]. Round every arithmetic upper bound
outward. A zero rail span forces zero exactly. No array beyond the existing
graph workspace is needed. This bound governs voltage containment only.
An unanchored component still admits arbitrary constant shifts at constant
inputs. Its capacitive edges carry no current along such solutions.

## Nonlinear diagonal storage

Admit only grounded voltage selections, unchanged free coordinates,
time-independent memoryless foreign programs with identically zero raw Q
and positive constant diagonal native charge terms exactly on dynamic
coordinates. Verify each coefficient and use the complete rail interval for
each selected voltage, irrespective of the retained finite phase. All
remaining external sources must be DC. No selected current is read.
Partition each original unbounded axis at the requested cuts while all
other free coordinates remain unconstrained. On each exterior half-space
prove either an algebraic row impossible or the corresponding dynamic row
F strictly separated from zero by a uniform margin.

In the dynamic case Q_i = c_i x_i is continuous, c_i > 0. On an exterior
ray the derivative has fixed sign and magnitude at least the checked margin
divided by c_i. In one of the two time directions it points farther out.
Continuity prevents departure in that direction. Integration over arbitrary
duration contradicts individual boundedness. This argument applies to
locally absolutely continuous physical charge, including corners, and
requires no monotone model or guessed initial condition. It yields
containment, without asserting that every interior point is reachable.
Retain the original terms and proof for an exact signed storage replay.
Use checked descriptor fractions on supplied represented samples. Keep
storage consistency distinct from original F or full trajectory validity.

## Charge separation on original rows

The charge history method uses each original free coordinate, unchanged
by grounded independent voltage elimination. Each remaining source is DC.
Read the full signed rails on every pass, with every other free coordinate
unbounded. Selected currents stay unconstrained. Only original equations
unaffected by elimination can witness separation. Rebuild signed row sums
including native terms and autonomous, stateless foreign F and Q roots.
Inputs to the proof are two finite inner cuts per axis inside the target.
These are proposals, with no asserted signs, Jacobians or bounds.

For each upper tail x ≥ b and inner cut a < b, evaluate Q on x ≥ b, Q on
x ≤ a and F on x ≥ a. Reverse inequalities on a lower tail. Find a single
original row with disjoint closed charge ranges and F uniformly separated
from zero. Require this for both sides of every axis. If the tail occurs,
orient q = ±Q so that its value exceeds the complementary upper bound.
Whenever it exceeds that bound, the state is in the larger ray. There
q' = ∓F has fixed sign and magnitude at least δ > 0. Choose the time
direction of increasing q. On the connected open interval above the
bound, integration of the locally absolutely continuous physical charge
gives q(t) ≥ q(0) + δt. Continuity precludes a finite exit. This contradicts
individual boundedness of the physical storage over the entire axis. The
argument allows voltage jumps that conserve charge and changes of rank.
It proves a necessary enclosure only, with no assertion of existence,
reachability, regularity or pointwise charge reconstruction.

The method retains the two cut vectors with the proof and uses a global
input vector, three original row vectors and one cold replay workspace
for six sequential passes per coordinate. Release all scratch before
publishing the result. Charge every pass and use the invocation's existing
work, cancellation and byte limits. Check a generated nonlinear charge
fixture, overlapping ranges and a residual root at a cut through
NativePrescribedVoltageInitialCoverOSDITests.
