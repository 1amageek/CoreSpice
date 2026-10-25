# CoreSpiceEvent

## Purpose and Scope

This SwiftPM module owns analysis event values, observer protocols and bounded observer implementations. Parent: [CoreSpice](../../DESIGN.md). Children: [EventInfo](EventInfo/DESIGN.md).

## Responsibilities and Boundaries

Event values describe actual producer observations. Numerical decisions, state, work admission and model evaluation belong to the analysis/device owners. Optional Newton failure diagnostics do not authorize a different convergence result.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [CoreSpice](../../DESIGN.md) | parent | Package composition | Event vocabulary | No solver ownership |
| [Analysis](../CoreSpiceAnalysis/DESIGN.md#newton-failure-diagnostics) | used by | Immutable failure diagnostics | Producer owns meaning and admission | Missing values retain typed availability |

## Architecture

```text
analysis producer -> Sendable value -> EventDispatcher -> observer / EventEnvelope
```

## Contracts and Invariants

[EventInfo](EventInfo/DESIGN.md) owns typed event values and optional failure diagnostics. This module owns dispatcher/observer composition and serialization transport. Existing initializer calls and events without diagnostics retain their prior payload shape.

## Runtime Flows

Existing observer dispatch order is unchanged. Only an actual Newton convergence-failure event receives diagnostics; successful iteration events retain their existing semantics. JSON conversion reads values without re-running any numerical algorithm.

## State, Ownership, and Lifecycle

Immutable diagnostic owners retain failure-only scalar snapshots and their admitted lease; existing observer storage owns retained event references under its capacity and actual event stride. EventDispatcher remains an actor, BufferingObserver retains its existing Mutex. Platform synchronization is unchanged.

## Failure, Concurrency, and Constraints

An unavailable diagnostic never replaces a primary numerical failure. Strings/numeric formatting belong to the existing observer conversion boundary. Analysis owns diagnostic work/cancellation admission and all numerical failure priorities.

## Verification and Change Impact

CoreSpiceAnalysisTests/NewtonFailureDiagnosticsTests verifies exact update/refinement facts, unchanged result/iteration/failure behavior, expected admission refusal and optional EventEnvelope propagation. Analysis consumers and event serializers must retain typed absence and avoid treating stage residuals as final physical validation.
