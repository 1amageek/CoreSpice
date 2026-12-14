# Fixed-Bias Network Parameters

## Purpose and Scope

This component owns fixed-operating-point multiport Y, real-reference power-wave S,
conditionally defined Z, and pointwise two-port algebraic stability observations.
Parent: [CoreSpiceAnalysis](../DESIGN.md). It has no child components.

## Responsibilities and Boundaries

The existing DC analysis owns operating-point convergence. Bound devices own model
equations and OSDI storage. This component owns small-signal excitation, signed port
observation, matrix conversion and original-equation numerical checks. File codecs
and native source preparation remain outside this component.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [Analysis](../DESIGN.md) | parent | Analysis, DC physical validation, completion | Existing analysis composition | Native CPU evidence does not qualify WASM or Embedded |
| [Sparse execution](../SparseExecution/DESIGN.md) | depends on | Controlled complex sparse factorization | Swift factorization and repeated RHS substitution | Actual fill/work/storage are admitted by the solver |
| [Native execution](../../CoreSpice/NativeExecution/DESIGN.md) | used by | Injected cumulative budget and storage | Source-backed public composition | No second invocation allowance |

## Architecture

```text
Original prepared circuit -> unchanged DC solve -> fixed linearization state
 -> original AC matrix (all stamped RHS discarded), once per frequency
 -> one factorization -> one unit voltage RHS per selected source
 -> inward current = negative source branch current -> Y
 -> normalized Y -> S; invertible Y -> Z
 -> two-port sampled algebraic observations
```

## Contracts and Invariants

Ports name distinct, concrete independent voltage sources with explicit unique
branch ownership. Voltage is positive-terminal minus negative-terminal potential;
current enters the network at that positive terminal. Coincident endpoints and
cycles in selected ideal-source constraints are refused before DC. Unowned legacy
branch numbering is not inferred. Existing DC source values are preserved.

Frequencies are finite, positive and strictly increasing. Reference impedances are
finite positive real values and may differ by port. Matrices are immutable finite
row-major arrays: row is response port, column is excited port. For R=diag(z0),
A=sqrt(R)Ysqrt(R), S=(I+A)^-1(I-A); the factors commute algebraically. Z=Y^-1 is
undefined for a singular Y, while a singular I+A refuses S publication. No NaN or
infinite matrix is a successful result.

Every solve is checked against its original unmodified matrix using a rowwise
componentwise backward residual. The caller supplies the admissible tolerance;
overflow or nonfinite residual arithmetic refuses the result. This is a numerical
backward-error observation, not a forward-error or global-model certificate.

### Original-equation complex refinement

A pivoted complex substitution can retain a small nonzero in an exactly homogeneous
row. A componentwise relative residual can then be one even when normwise error is
small. The unilateral transform `[[1.25,0],[2,1.5]] x = [0,0.5]` exhibits this:
fused substitution retains `x[0]=2^-56` after rounding `x[1]` to binary64 `1/3`.
The source stamp and sparsity pattern are correct; accepting this vector would
violate the original row's backward-residual contract.

Network circuit and port-transform solves therefore reuse their existing complex
LU factors for standard correction `A delta = rhs - A x`, then update `x+delta`
and recheck the unchanged original matrix. The two correction buffers are allocated
once per solve owner and reused across RHS and iterations. Correction attempts,
matrix products, vector work, solver work, cancellation and live storage share the
same caller budget. No new iteration ceiling or tolerance is inferred: the existing
finite solve/work ceilings bound the complete loop. An unchanged vector after a failed check,
nonfinite arithmetic, cancellation or quota failure refuses publication.

Row equilibration was considered, but the counterexample has modest conditioning
and avoiding its particular pivot would not repair a general rounded substitution.
Exact-zero thresholding would alter observations. Same-factor refinement corrects
the original equation defect directly and leaves every publication gate intact.
For the stated dyadic counterexample the first correction has `delta[0]=-2^-56`;
its represented sum is exactly zero and the unchanged residual gate succeeds.
This does not assert convergence for every matrix; uncorrectable systems retain
their explicit residual/resource failure.

Two-port delta, Rollett K, mu and reverse mu are pointwise formulas. Zero divisors
and nonfinite formula arithmetic produce explicit undefined observations. Their
inequality results do not establish internal, pole, broadband, periodic, nonlinear,
or PR20 stability. Formula basis: [Keysight measurement expressions](https://edadownload.software.keysight.com/eedl/ads/2011/pdf/expmeas.pdf)
and [scikit-rf network conversions](https://scikit-rf.readthedocs.io/en/latest/api/network.html).

### Saved-point internal consistency

`NetworkParameterLimits.validate()` is the shared policy admission owner for native
composition, IO and analysis. `NetworkParameterPoint.validatingSaved` re-executes
the same normalized-Y transforms and two-port formulas under caller-owned cumulative
work, cancellation and live-storage admission. It compares S, Z availability/reason,
every matrix component and every stability field by exact binary64 bit pattern.
The producer and validator use the same deterministic CSR order, ordering-disabled
port LU, RHS order and expression order. No new tolerance is introduced for saved
value comparison; replay after an arithmetic change must be versioned by the upper
artifact owner rather than silently accepting approximate values.

The supplied cumulative resource owner or package budget must have exactly the
declared `executionLimits`. A mismatch is rejected before creating a budget or
reserving scratch; one policy cannot silently replace another. Matching owners
retain cumulative usage across saved points and never reset work on replay.

The saved frequency is finite and positive, all port references are supplied,
matrix dimensions match those ports and stored backward residual lies in
`[recomputedTransformResidual, limits.residualTolerance]`. The residual includes
an original circuit solve that this model-free check cannot reproduce: the upper
bound validates the saved observation's allowed class, not its source authenticity.
For N other than two, stability must be absent (not applicable).

This operation establishes network mathematics' internal consistency only. It does
not recreate an operating point, execute devices, authenticate source/equation
authority, or recover actual port endpoints. Native persistence must retain those
endpoints and branch identities from the same compiled IR and bind them to the
source-backed result independently. An imported matrix cannot become execution
evidence through this operation. True singular-Y classification is obtained only
from the same LU refusal; a caller's replacement of finite Z by undefined is rejected.

## Runtime Flows

Validate admission -> reserve owned storage -> run DC -> stamp/factor/solve each
frequency -> validate transforms -> append complete point -> finalize -> publish.
Failure and cancellation propagate; no partial successful sweep is returned.

## State, Ownership, and Lifecycle

One run retains its fixed DC result and reused matrix/RHS/solution buffers.
Completed headers retain the injected result-storage owner. A local Mutex-owned
scratch ledger admits live bytes before allocation; lease destruction refunds them
on success, failure and cancellation. Upstream storage leases share the same scope.
No callback, model operation, or I/O occurs under that ledger lock.

| Target | Storage | Isolation | Mutation / release |
|---|---|---|---|
| Native | Same byte ledger | Mutex | Reserve / lease destruction |
| WASM | Same byte ledger | Mutex | Same entry points; runtime unverified |
| Embedded | Same byte ledger | Mutex | Same entry points; runtime unverified |

## Failure, Concurrency, and Constraints

Explicit limits bound ports, frequencies, retained scalar count, temporary bytes,
matrix dimensions, solve/Newton attempts and weighted work. Integer products are
checked before allocation. The existing cumulative budget is propagated into DC
and sparse work; direct calls create one budget from their required explicit
limits. Sparse allocations retain individual leases. Scratch floors cover owned
vectors, original matrices, port transforms and validation metadata; factor fill
is admitted separately. Arrays use existing owned storage and nonescaping access;
the component introduces no unsafe pointer boundary.

Cancellation is checked before admission, DC, stamps, each RHS, residual rows,
transform work and completion; solver checkpoints also inspect cancellation.
One complex circuit factorization serves all port RHS at each frequency. Dense
port conversion uses the existing Swift sparse solver on a dense CSR pattern;
no external equations, solver or automatic numerical fallback is introduced.

## Verification and Change Impact

[NetworkParametersTests](../../../Tests/CoreSpiceAnalysisTests/NetworkParametersTests.swift)
owns analytic resistor/RC/passive/controlled-source fixtures, nonuniform reference
normalization, orientation, reciprocity, singular/open cases, invalid ports and
frequency plans, nonfinite arithmetic, numerical/resource refusal, cancellation,
and storage refund. Native composition and Touchstone tests own their boundaries.
Saved-point tests alter finite Z, its availability, S, references, metrics and
residual class, and verify exact replay, singular replay and shared work/refund.
Any excitation sign, matrix ordering, source owner or result lifetime change
requires rechecking those direct consumers. Build/runtime evidence is supplied by
the task owner; this document alone is not completion evidence.

### Exact homogeneous circuit constraints

A loaded SOI 101 circuit at 1 MHz has a stamped row x[3] = 0. Successive
corrections changed the represented solution without ever satisfying this
row before the work ceiling. In the smaller matrix [[1,0],[3,7]] with RHS
[0,1], the pivoted solution also retains a nonzero first component through
twelve ordinary corrections. Its backward residual is exactly one.

For each circuit correction, perform the admitted substitution
and form the corrected candidate in the now disposable residual scratch.
For an original row with zero RHS and just one finite nonzero complex
coefficient a in column j, a*x[j] = 0 implies x[j] = 0 because a has a
multiplicative inverse. Stored zero entries do not contribute. No magnitude
threshold applies. All other rows retain their computed candidates. Check
for stagnation after projection and run the complete original residual
gate again. The scan is linear in rows and stored entries and uses constant
additional space. Charge the existing work owner before scanning and poll
cancellation per row. The analysis owns scratch per run. No shared storage
changes. Matrix conversion and saved-point replay keep their original
substitution path to preserve existing transform bits.

### Small inward currents

An acceptable backward residual can hide cancellation in a branch
current that is small relative to opposing conductance terms. Inverting
the resulting admittance can magnify that error. For every circuit RHS,
use one compensated original-equation correction before the first gate.
Reuse that defect calculation for further circuit corrections. Charge
256 work units per stored entry plus vector and constraint work and one
solve attempt per correction. A first correction rounding to the original
solution still requires checking all equations. Transform solves keep
their prior correction policy. This adds no factorization or vector.

For a series feed of conductance g with a shunt, let d be the stamped
diagonal of the intermediate node. Elimination gives inward current
g*(d-g)/d for unit drive, hence Z = 1/g + 1/(d-g). Check this represented
circuit in NetworkParametersTests and retain failure on exhausted quotas.

### Port independence on reload

Execution and inspection share a run-local forest of node identifiers.
An edge between components joins them. An edge within a component closes
a loop in which voltage differences must sum to zero, contradicting unit
excitation of that edge with all other drives zero. Refuse either
orientation, including parallel sources. The forest stores at most one
link per port and requires at most a quadratic number of parent visits.

### Near-unit reflection

With diagonal 1-e, coupling e/2 and e = 2^-30, direct subtraction of
squared magnitudes returns K = 0. Expansion gives 7 - 6e + 9e²/8 and
|delta| < 1. The rounded determinant is adequate as an observation but
its squared magnitude loses the small second-order terms needed by K.

Let x = S11, y = S22, p = S12 S21, a = 1 - |x|², b = 1 - |y|².
Expanding |xy-p|² gives K numerator ab + |p|² - 2 Re(xy conj(p)).
The mu denominator uses |ay + p conj(x)| + |p|, by substituting xy-p
before subtracting. Exchange x and y for reverse mu. Compute a and b
with compensated products and differences. Retain the existing determinant
and strict comparisons. Nonfinite metric arithmetic remains unavailable.
This fixed-size calculation uses no additional vectors. Charge the same
work schedule on execution and exact replay, including compensated
operations. Historical replay alone uses the original order and charge.

Use the expansion for |p| < 1 where the denominator amplifies errors in
the near-unit subtraction. For |p| >= 1 use the determinant directly
with the compensated reflection deficits. Squaring the separate products
can lose the entire result for large matched products. With all entries
equal to t, delta is exactly zero and K = 1/(2t²) - 1. The expansion
returned zero for t = 1e12 and overflowed at 1e100. Test the transition
at unity and its two adjacent binary64 values.
