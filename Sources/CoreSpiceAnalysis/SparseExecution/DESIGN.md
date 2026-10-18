# Sparse Execution

## Purpose and Scope

Own the Analysis bridge from solver work/storage/cancellation to existing run
owners. Parent: [CoreSpiceAnalysis](../DESIGN.md). No children.

## Responsibilities and Boundaries

Compose one cumulative TransientExecutionBudget, CancellationToken and optional
AnalysisResultStorageAccounting with Compile's solver control requirements.
Do not duplicate factorization, choose allocation policy or change convergence,
physical residuals, accepted/rejected histories or output meaning.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [Analysis](../DESIGN.md) | parent | Numerical lifecycle and quotas | Run composition | Share owner across DC/recovery/transient/frequency |
| [Factorization](../../CoreSpiceCompile/SparseFactorization/DESIGN.md) | depends on | LinearSolverExecutionControlling | Actual sparse work/capacity | Preserve typed refusal |
| [Native](../../CoreSpice/NativeExecution/DESIGN.md) | used by | Existing capacity lease | Complete preparation/execution peak | Do not double count retained topology |

## Architecture

```mermaid
flowchart LR
 Native[Native storage and limits] --> Bridge[Analysis solver control]
 Budget[One Mutex-protected run budget] --> Bridge
 Cancel[CancellationToken and Task] --> Bridge
 Bridge --> Kernel[Controlled real and complex LU]
 Kernel --> Leases[Capacity leases retained with buffers]
```

## Contracts and Invariants

Remove dense n-squared/cubic assumptions from sparse factorization admission.
Iteration admission retains stamping/vector/device work; numeric factorization,
reach, ordering and substitutions separately charge actual bounded work batches.
Factor reuse charges substitutions, not another factorization. Dense generalized
pencil/eigen algorithms, where still used, retain their explicit dense envelope;
this task must not advertise sparse pole-zero eigensolving.

Configure the actual solver through a declared protocol requirement before bounded
execution. Custom bounded solvers must forward control or explicitly refuse it.
All preparation and Analysis paths pass the same cumulative budget and capacity
owner to embedded DC, recovery, transient, AC and noise. Temporary solver leases
are included in the existing Native peak together with preparation/output. Nested
runs cannot reset budgets. Controller checks cancellation before and after resource
admission; long factorization observes it at bounded graph/numeric checkpoints.

Singularity alone maps to AnalysisError.singularMatrix. Capacity, work, cancellation
and numerical failures preserve their typed cause and do not enter convergence
recovery or publish partial success. Existing FMA original-CSR residual, iterative
refinement, compensated coordinates and physical equation certificates retain
unchanged tolerances and acceptance semantics.

## State, Ownership, and Lifecycle

The bridge holds immutable Sendable references. Budget counters use the same
Mutex<State>; no I/O, external callback or resource admission runs under the counter
lock. Native's existing temporary reservation lease releases its own capacity once
after the final reference, including failures and cancellation. Solver copies keep
old leases until their owned buffers are gone.

## Failure, Concurrency, and Constraints

Checked integer arithmetic covers work/capacity and augmented dimensions. A storage
failure cannot be coerced into singularity. Cancellation remains cancellation in
terminal events and Native/CLI structured results. No new global mutable state.
Native CPU is the qualified path; no new GPU/other-platform numerical claim.

## Verification and Change Impact

Consumer tests cover low-work and low-capacity refusal, mid-factor cancellation,
retry/new-run independence, final-owner release, repeated factor solves and exact
resource ownership. Preserve strict Newton and compensated DC regression tests.
Execute DC/AC/transient/noise for original device models and large PEX through
source/API/CLI, then verify saved/reloaded values and solver identity. Solver
identity becomes CoreSpice.SparseLU.SwiftCSC.v2; old persisted results retain their
old identity and cannot be silently upgraded to new execution evidence.
