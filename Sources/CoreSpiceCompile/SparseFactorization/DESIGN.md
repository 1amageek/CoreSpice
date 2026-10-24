# Sparse Factorization

## Purpose and Scope

Own numerical real/complex sparse LU and its control/statistics contract. Parent:
[CoreSpiceCompile](../DESIGN.md). No children. Public SparseLUSolver and
ComplexSparseLUSolver are module composition entries over this component.

## Responsibilities and Boundaries

Own CSC preparation, active graph reach, numerical row pivoting, complete fill,
reusable numeric buffers and normal solves. Do not own nonlinear convergence,
waveform/history, model equations, application resource policy or I/O. No dense
factor buffer, size crossover, implicit drop tolerance or dense fallback exists.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [Compile](../DESIGN.md) | parent | Validated CSR, solver protocols | Numerical implementation boundary | Preserve original CSR for residuals |
| [Ordering](../SparseOrdering/DESIGN.md) | depends on | Controlled deterministic permutation | Reduce fill before numeric LU | Ordering is not a pivot/fill proof |
| [Sparse execution](../../CoreSpiceAnalysis/SparseExecution/DESIGN.md) | used by | Run control and temporary-storage leases | Compose caller limits | Exceptions retain their typed cause |

## Architecture

```mermaid
flowchart LR
 CSR[Validated CSR and borrowed values] --> CSC[Cached CSC positions and column ordering]
 CSC --> Reach[Active reach through existing L columns]
 Reach --> Pivot[Updated Schur column and partial row pivot]
 Pivot --> Factors[Contiguous sparse L and U with actual fill]
 Factors --> Solve[Forward and backward substitution]
 Control[Work, cancellation and storage admission] --> CSC
 Control --> Reach
 Control --> Factors
```

## Contracts and Invariants

The independent Swift implementation uses column-oriented left-looking Gaussian
elimination and iterative graph reach. The mathematical algorithm is also
explained by Davis' sparse LU work; the upstream CXSparse implementation is an
external reference, not a linked backend or copied source dependency:
https://github.com/DrTimothyAldenDavis/SuiteSparse/tree/dev/CXSparse/Source .

Input structure and ordering mode key structural caching. The default disabled policy recomputes numeric pivots and fill for every
factorization. The opt-in reuse policies below preserve the same numerical rules.
Pivot candidates are updated Schur-column
values, with deterministic maximum-magnitude row selection and diagonal tie
preference. Singularity means no nonzero finite candidate, not a fixed absolute
1e-15 threshold. Complex comparison/division avoids unnecessary square overflow.
Only exact numeric zero may be omitted. Every retained intermediate/result must
be finite, otherwise a typed numerical failure is returned. Begin factorization
by invalidating the previous factors; failure cannot leave a usable stale solve.

Storage is O(n + nnz(A) + nnz(L) + nnz(U)) including capacity slack and active
workspace. Fill may itself become dense; no O(nnz(A)) general guarantee is made.
No pivot step scans the entire dimension unless all those rows are reached.
Normal solves preserve original row/column order and support multiple RHS values
without refactorization. The inout solve uses caller-owned output as its working
vector and cached permutation cycles, without a new dimension-sized temporary.
The allocating solve remains explicitly allocating; callers own returned storage.

`LinearSolverExecutionControlling` owns the original fallible requirements:
`checkpoint(workUnits: Int)` and `reserveStorage(byteCount: Int) -> any Sendable`.
Additional protocol requirements accept `cancellation: CancellationToken` for
checkpoint and temporary reservation. That token supplements the retained run
token; it never replaces the cumulative work/storage owner. Supporting controls
must check both tokens and Task cancellation before and after each external
accounting callback, before later work/admission. The default witnesses throw
`SparseSolverError.executionControlUnsupported` without invoking old methods.
An outer pre/post check cannot establish this capability. These are requirements,
not extension-only methods, so existential dispatch selects qualified witnesses.
Old requirements retain their existing admission and accounting contract.

The returned immutable lease must retain its release owner. Solvers retain leases
while admitted buffers remain live. `configureExecution(_:)` is a solver protocol
requirement; a bounded custom solver must implement it or refuse explicitly.
The default cannot silently ignore a nonnil controller. Existing unbounded calls
remain available and do not claim caller resource guarantees.

Before allocating/growing buffers, request checked managed payload capacity.
Fixed-count Array storage and geometrically enlarged factor buffers keep capacity
explicit; retain old and replacement leases through their coexistence. Before a
mutating refactor, admit a complete replacement payload while old leases remain
alive, covering copy-on-write when a solver value was copied. No ownership or
threading contract is weakened. Managed payload includes scalar/index buffers and
array slots; it is distinguished from allocator overhead and measured process RSS.
Work is charged before bounded batches of numeric/graph operations. Polls remain
bounded independently of precharged library allocation work. Fixed-count Array
initialization is admitted as a library primitive; explicit validation, reset,
copy, reach, renumber and substitution loops poll at most every 256 operations,
and success has a final cancellation checkpoint. Structural cache authority is
invalidated before a fallible rebuild, so partial workspace replacement cannot
reuse an old shape after refusal. Replaced workspace buffers, their permutation
and retained base-capacity estimate agree before the next fallible operation;
an interrupted rebuild therefore retains accurate admission through a refused
retry, including dimension shrink and copy-on-write ownership. The structural
cache key is published only after preparation completes. Checkpoints also check
cancellation. Resource refusal must not become singularity/recovery.
Statistics expose actual input/factor counts, buffer capacity, admitted managed
bytes, work and cache/pivot activity; they do not claim measured heap allocations.

The run-local work meter retains its strong controller for its entire lifetime.
Check credit and polling eligibility before binding the controller existential:
ordinary credited operations must not copy/destroy that owner. This changes no
checkpoint sequence: positive precharge still precedes work, every 256th explicit
operation (including a zero-work spend) still polls, and failures retain their
original propagation and state-update order. Numerical arithmetic, work charges,
storage leases and final checkpoints remain unchanged. Inspect optimized code and
measure the complete original PEX API/CLI path to establish the performance effect;
unchanged output bytes alone do not prove an acceleration.

## State, Ownership, and Lifecycle

Solver structs exclusively mutate their run-local Array buffers. Copies retain
Swift value semantics and existing leases; mutation receives replacement admission
before possible COW. Factors are read-only during solve. Closure borrows do not
escape. The controller is Sendable; shared counters stay behind the existing
Mutex and no external callback or I/O runs under that lock. Dropping the final
solver/buffer owner releases leases. No unsafe Sendable or target-specific raw
state is introduced.

## Failure, Concurrency, and Constraints

Preserve CompileError shape/structure/singularity failures. Sparse numerical,
capacity-overflow and unsupported-control failures remain typed. Check finite
matrix/RHS and finite arithmetic, checked count/byte growth and result dimensions.
Separate instances may run concurrently; sharing a mutable solver still requires
exclusive ownership. This task qualifies Native CPU only, not Metal/WASM/Embedded.

## Verification and Change Impact

Tests own Schur-pivot counterexamples across old 499/500/501 crossover, nonsymmetric
fill and multiple swaps, scale extremes, singular/nonfinite failures, stale-factor
refusal, repeated-value/structure/ordering changes, controlled work/storage/cancel
refusal, COW copies and lease release. SparseWorkspaceAdmissionTests covers
post-allocation preparation cancellation, refused retry without premature lease
release, real/complex workspace growth, natural/AMD shrink, recovery to either
shape and final-owner release. Compare original-system residuals and small
systems against an independently implemented dense partial-pivot reference.
Large diagonal/chain/mesh and actual extracted PEX measurements report cold/warm
work, factor counts, managed bytes, RSS and time separately. Analysis retains its
FMA-compensated original CSR residual and physical equation gate unchanged.
SparseBatchPollingTests fixes positive/zero checkpoint boundaries, admission and
poll failures, unbounded/overflow behavior and final-controller-owner release.

[AdditionalCancellationControlTests](../../../Tests/CoreSpiceCompileTests/AdditionalCancellationControlTests.swift)
verifies existential default refusal before legacy work/reservation callbacks.
Native owns its callback-level supporting witness verification.

## Checked LU Reuse Design

Status: implemented as an opt-in policy; default remains disabled pending the
whole-run qualification gate. DA2 reproduced
both changed pivots with identical CSR and changed numeric fill with identical
pivots. Its actual PEX-derived G + alpha*C sequence also changed fill at the
DC/capacitive transition while preserving pivots. Neither CSR nor last pivot
order alone authorizes numerical-plan reuse.

### Interface and cache layers

Keep the existing `LinearSolver` and `ComplexLinearSolver` requirements and their
fallible `factorize`, `solve`, and `configureExecution` calls. Real and complex
solvers share the generic scalar kernel. Add a concrete initializer policy and
read-only statistics, not a second solver facade or a caller-supplied factor plan.

```swift
public enum SparseLUReusePolicy: Sendable {
    case disabled
    case identicalValues
    case checkedRefactorization
}
```

`disabled` executes the current dynamic numeric path; structural caching remains.
`identicalValues` may additionally reuse completed factors for bit-identical
entries. `checkedRefactorization` also attempts the guarded plan below. A miss is
an explicit, recorded transition to the same dynamic algorithm, not a numerical
fallback to weaker precision. The initial implementation keeps the current
default until the parent qualification gate passes. Policy is fixed for a solver
execution epoch. Only one latest plan/value snapshot is retained, not an
unbounded cache of timesteps, corners or previous matrices.

| Layer | Exact validity conditions | Owner / invalidation |
|---|---|---|
| Structural preparation | Dimension, all CSR indices/positions, ordering policy and resulting permutation | Existing solver; invalidate before a fallible structure rebuild |
| Checked numeric plan | Structural key, scalar/arithmetic policy, recorded reach order and complete earlier pivot/L/U pattern guards | Private immutable plan; no externally forgeable receipt |
| Completed factors | Structural/numeric policy key and every matrix scalar bit identical to the completed input | Solver's last successful factor generation; no solve after failed factorization |

Exact-value lookup validates finite entries first, compares all scalar bits with
bounded work and checks the structural key. Complex comparison includes both
components; signed zeros are distinct keys. Hashes, timestamps, buffer addresses,
small relative matrix changes and unchanged RHS do not substitute for comparison.
An exact hit skips numerical elimination, but not RHS validation, substitution,
original-system residual/refinement or the physical equation checks above it.

### Complete reach proof by guarded prefixes

Do not reuse only last L/U nonzeros as a scatter schedule. The private plan must
retain each dynamic column's complete `post` reach list in original row IDs,
including reached rows whose Schur value was zero. It also retains pivot choice
and ordered emitted L/U row patterns. Numeric factors remain separate values.
Capture these before final pivot-row renumbering or reconstruct with an exactly
checked inverse; finalized L row indices are not original graph node IDs.

The following induction is the reuse authority:

1. The input CSC positions and column permutation exactly match. The baseline
   starts reach from every structural input position, including numeric zeros.
2. Before column k, all earlier pivot choices and ordered L patterns have been
   checked equal to the recorded plan. Therefore the graph and traversal used by
   the existing `reach` operation are identical for column k, regardless of the
   new numerical entries. Its stored complete reach order is valid.
3. Restore the current generation mark for every reached row, then zero/scatter
   those rows and execute the existing reverse-postorder Schur updates with
   current L values and the same FMA/scalar operations. The diagonal tie check
   depends on that mark, not only the cached row list. Test
   every unpivoted candidate in that complete reach, including previously zero
   candidates. Reapply the existing maximum-magnitude, row-ID and diagonal-tie
   rules; checking only a nonzero or threshold-acceptable old pivot is invalid.
4. Compare the selected pivot and the complete emitted ordered L/U patterns,
   omitting only exact zeros, before authorizing column k+1. New or disappearing
   fill is a miss even when the pivot is unchanged. No numerical drop tolerance
   or forced old pivot is allowed.
5. A successful final checkpoint publishes the entire factor generation and
   its exact input snapshot. Until then no partial factor is solvable.

This saves repeated graph traversal where the guards succeed; it does not skip
numerical updates or pivot-quality checks. Reusing the recorded traversal also
preserves accumulation order. The first implementation requires bit-identical
factor/solution behavior to the dynamic path on the fixed arithmetic platform,
in addition to independent residual checks. A different arithmetic schedule or
parallel elimination is a separate design change.

On the first guard mismatch, discard the candidate numeric factorization and
restart at column zero with the existing dynamic algorithm and the same matrix.
First-version restart does not reuse a partially checked suffix or resume an
unfinished column. Record miss reason/column, completed guard work and restart
work. If dynamic factorization completes, replace the plan from that completed
run. A fault in private plan bounds/invariants is a typed internal numerical
failure, not an ordinary cache miss that conceals corruption.

### State, control and admission

```mermaid
stateDiagram-v2
    [*] --> Unready
    Unready --> Checking: validated factorize input
    Checking --> Ready: exact-value hit and final checkpoint
    Checking --> Guarded: matching plan
    Checking --> Dynamic: no reusable plan
    Guarded --> Dynamic: explicit pivot or pattern miss; discard candidate
    Guarded --> Ready: all columns and final checkpoint pass
    Dynamic --> Ready: full dynamic completion and final checkpoint
    Ready --> Checking: next factorize invalidates readiness
    Checking --> Unready: failure or cancellation
    Guarded --> Unready: failure or cancellation
    Dynamic --> Unready: failure or cancellation
    Ready --> Unready: execution reconfiguration
```

At factorize entry retain the old completed-generation identity privately for a
possible exact hit, but revoke public solve readiness immediately. Any failure
leaves this solver unready. An independently copied solver keeps its unchanged
old factors and leases under Swift COW. Publish cache keys only with complete
matching data; an aborted rebuild cannot match a previously published key.

`configureExecution` is an epoch boundary for the new policies: clear reusable
authority and retire this value's cached buffers/leases before using the new
control, including nil/unbounded changes. Never charge new work to one invocation
while retaining buffers admitted by an unrelated invocation. The Analysis bridge
installs control once per root invocation and threads that prepared solver through
nested DC/recovery/Newton paths. Reconfiguration inside a step must not silently
destroy the intended reuse; its call-count regression belongs to SparseExecution.
Standalone callers can deliberately reconfigure and obtain a fresh epoch.

The plan is immutable; candidate factors and counters are exclusively run-local.
All retained plan indices, scalar snapshots, factor capacity, old copied buffers,
new buffers, scratch and COW coexistence count toward admission. Plan storage is
O(sum of complete reached-column lengths), which can be much larger than final
numeric nnz because cancellation may produce zeros. No O(nnz(A)) plan-storage
guarantee is made. Checked integer arithmetic precedes each capacity computation.
Sharing a retained immutable plan does not create a second physical allocation;
replacement while copies remain alive needs a separate lease.

Plan capture/comparison, exact-value comparison and restart charge actual bounded
work to the same controller. Failed speculation is not refunded and a restart
does not reset work/deadline. Keep the existing bounded cancellation polling and
final checkpoint on every branch, including hits. Required plan storage refused
under a selected checked policy is a typed capacity failure, not silent policy
disablement. Users may explicitly select `disabled` for a separate run. Default
policy selection depends on measured whole-run benefit and resource behavior,
not an assumed cache-hit rate.

Statistics add exact-factor hits, checked-plan attempts/completions, dynamic
restarts by reason, compared scalar count, guard/restart work, retained plan bytes
and numeric-factor generations. Collection is bounded and does not allocate a
record per column/iteration. Buffer capacity, leases and RSS remain distinct from
measured allocator calls and bytes copied.

### Verification and adoption

| Contract | Required counterexample or comparison |
|---|---|
| Exact-value hit | Repeated identical matrices, one changed bit, signed zero, complex component change, nonfinite input and new ordering/control epoch |
| Complete pivot guard | DA2 same-CSR A-B-A, changed maximum, diagonal ties with generation marks, subnormal/scaled inputs; baseline pivot and result agree |
| Fill guard and completeness | Same pivot but activated/deactivated numeric zeros; reach contains rows omitted from old numeric factors; exact cancellation and nonsymmetric fill |
| Plan lifetime | Structure/ordering/scalar-policy changes, copy then refactor, dimension shrink/grow, corrupt private-plan fixtures and final-owner release |
| Failure state | Inject refusal/cancellation before comparison, mid-column, on guard miss, during restart and before final publication; solve stays unavailable; fresh retry succeeds |
| Numeric accuracy | Real/complex small dense independent oracle plus original CSR compensated residual; identical dynamic/checked arithmetic and unchanged refinement/physical gates |
| Useful acceleration | Captured actual Newton matrices and unchanged PEX/BSIM API/CLI runs; report hit/miss distribution, guard/restart cost, fill, managed/RSS peak and full persistence time |

Tests belong to `CoreSpiceCompileTests`; parent Analysis/Native suites verify
actual control installation, recovery, matrix/RHS use and saved results. The DA2
manufactured G+alpha*C sequence is a regression fixture, not a substitute for
actual nonlinear execution. Existing ordering remains the baseline: measured
fill was 22,558 with it versus 483,769 without it in the capacity-active fixture.
Quotient-graph AMD, triangular parallelization, ILU and GPU solving are not part
of this implementation contract.

A checked point factorization is never a proof of interval matrix regularity,
root existence, branch completeness or all-history continuation. It may supply
a proposed preconditioner only when the independent numerical proof checker
revalidates its own original interval/equation premises. No LU cache flag can
be serialized or promoted as full-phase/history/corner proof evidence.

[SparseLUExactReuseTests](../../../Tests/CoreSpiceCompileTests/SparseLUExactReuseTests.swift)
checks bit keys, final publication refusal, copied factor generations and epoch release.
[SparseLUCheckedReuseTests](../../../Tests/CoreSpiceCompileTests/SparseLUCheckedReuseTests.swift)
checks pivot/fill misses, complete reach, generation-mark ties, bit-identical dynamic
factors, original-system residuals, control faults, restart accounting and plan bounds.
