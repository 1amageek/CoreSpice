# Event Values

## Purpose and Scope

Own immutable typed analysis event payloads. Parent: [CoreSpiceEvent](../DESIGN.md). Children: none.

## Responsibilities and Boundaries

Describe actual producer observations and distinguish unavailable diagnostics. Analysis owns numerical state, work/storage admission, decisions and error priority. Event values never certify convergence.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [Event](../DESIGN.md) | parent | Dispatcher/observer transport | Event value composition | No numerical algorithm |
| [Analysis](../../CoreSpiceAnalysis/DESIGN.md#newton-failure-diagnostics) | used by | Failure-only scalar snapshot | Actual Newton observations | Same owner admits work and retained storage |

## Architecture

```text
Newton failed attempt -> immutable diagnostic owner + lease -> failure event reference -> observers
```

## Contracts and Invariants

NewtonFailureInfo.diagnostics defaults to nil. The immutable owner avoids growing every AnalysisEvent: fixed arm64 layout probe found old event160bytes, inline candidate216, reference candidate160. This is target-specific layout evidence, not a universal zero-cost claim. Optional small status and retained unexpected Error distinguish unsupported storage, capacity/cancellation refusal and unknown diagnostic-admission failure without replacing the primary Newton error.

The update sample records global index, actual previous/candidate, absolute change, exact variable tolerance and normalized change. Its availability distinguishes measured, compensated/not-applicable, unfinished update, cancelled, invalid tolerance and refused work. The existing worstVariable is a residual row, not this update index. IEEE infinity is an observation, serialized as a string and bit pattern, never success.

Refinement qBefore is the first existing normalized linear residual quality; qTrial is the last evaluated trial or nil when none was evaluated; qAccepted is the retained best quality. RHS count excludes the primary solve. Stop reasons zeroResidual/unchanged/noImprovement/limit identify actual exits. zeroResidual means every computed residual coordinate was zero, not normalized quality0 or a mathematical exactness certificate. The former unreleased threshold case is removed; successful residual quality alone does not stop further material refinement. EventEnvelope adds scalar fields only for diagnostics/status; unknown diagnostic errors are separately retained on the typed event. JSON reports their presence with a static unsupported-serialization description; it never interpolates arbitrary Error text.

## State, Ownership, and Lifecycle

NewtonFailureDiagnostics is a final immutable Sendable owner with no shared mutable state or vectors. Admission precedes allocation. retainedByteCount covers its typed scalar payload, retained lease, native object header and one event reference. The last event/owner reference releases its strong lease reference; the lease owner performs its existing exactly-once refund. Public retaining accepts a Sendable lifetime anchor, does not validate admission, transfer exclusive ownership or call an arbitrary release operation; producers own those meanings. Copying events shares this immutable owner. BufferingObserver uses a typed [AnalysisEvent?] array and capacity count, not a stale byte stride. The event producer/observer own their normal storage; no platform synchronization is changed.

## Failure, Concurrency, and Constraints

A failure observer can retain diagnostics beyond numerical execution; its lease must survive equally long. If storage cannot be admitted, the event contains only small status/error fields and no diagnostic owner. Diagnostic error context never replaces the existing numerical failure or changes recovery eligibility. The package admission result preserves unexpected errors explicitly. No diagnostics are produced on ordinary success or without an observer.

## Verification and Change Impact

NewtonFailureDiagnosticsTests covers exact dyadic facts, original observed/unobserved outcomes, optional propagation, work/storage refusal and unknown error context. NativeStorageAdmissionTests covers nonpoisoning refusal/retry and retained-event lease release. Actual final Event/Failure stride is part of focused validation for the fixed target.


### Proposed State-Capture Transport Boundary (GQ.3.5.2.2.2)

Status: implementing. The
[Analysis capture](../../CoreSpiceAnalysis/DCFailureDiagnostics/DESIGN.md)
and [Native borrowed observation](../../CoreSpice/NativeExecution/DCFailureObservation/DESIGN.md)
do not extend AnalysisEvent, NewtonFailureInfo, NewtonFailureDiagnostics or
EventEnvelope with arrays, frames, a state token or an arbitrary payload. Existing
scalar diagnostics, default-nil behavior, event layout, serialization, observer
ordering, retention and availability remain authoritative. Event has no dependency
on Devices/Analysis and does not acquire ownership of numerical state or models.

The Native observer is a separate explicit terminal-failure inspection boundary;
it does not turn scalar events into vector transport. Full capture is unavailable
unless that Native opt-in is present. Existing event tests must continue to observe
the same scalar values and cases; no new Event production file or event-layout
claim is required. This section owns only the transport boundary, not the capture
byte/work formulas or Native physical evaluation contract.
