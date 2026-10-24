# Conditional Flow CLI

## Purpose and Scope

Child of [CoreSpiceCLICore](../DESIGN.md). Own the dedicated finite conditional
flow command, explicit request, saved inspection and fresh replay adapter.

## Responsibilities and Boundaries

Reuse the public CoreSpice flow kernel, prepared source pipeline, resource ledger
and no-replace publication. Core owns all numerical semantics. This adapter
never imports saved numerical evidence as checked authority.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [CLI](../DESIGN.md) | parent | Exact source capture and publication | Host adapter | No partial publication |
| [Flow](../../CoreSpice/NativeExecution/PrescribedVoltageFlow/DESIGN.md) | depends on | Controlled certification and value inspection | Existing kernel | Conditional result only |

## Architecture

```text
explicit request + exact source catalog + optional exact OSDI worker catalog
  -> bounded decode/capture -> fresh controlled SPICE preparation
  -> same-owner initial root/chart/evolution/Picard
  -> value inspection + SPICE identities -> optional complete replay comparison
  -> successful close -> bounded serialization -> no-replace publication
```

## Contracts and Invariants

`conditional-flow <deck> --request <json> --output <json>` accepts explicit source
routes, optional OSDI catalog and replay record. Every request supplies numerical
phase ceilings, finite input/output byte ceilings and OSDI cover/identity ceilings
when needed. JSON transport is bounded before decoding; admitted decoded storage
and serialization remain on the invocation ledger. Counts and multiplication are
checked. Exact CV/CE bits, all source/configuration identities and actual binding
projections survive save/reload. Status is always `conditional`. Optional typed
source-family descriptors pass unchanged into the numerical owner; complete
selected-source admission is retained in inspection alongside constructive
witnesses and finite external-corner ceilings. Descriptor kind and exact binary
scalars survive replay; unknown/malformed kinds refuse decoding. This finite-slab
input evidence leaves full initial-set, continuation, global history and downstream
qualification open. A forged replay, identity drift, resource refusal or
cancellation fails without output.

## State, Ownership, and Lifecycle

A single invocation owns source resources and a fresh exclusive Native owner.
The flow retains its actual proof storage only until value inspection completes.
The record retains the complete inspection materialization owner through JSON
serialization. Exported DTO field copies belong to the caller's transport budget;
no all-escaped-buffer tracking guarantee is made. Explicit close precedes output publication. Any primary and cleanup errors are
reported together; staging cleanup uses the existing publication owner.

## Verification and Change Impact

`ConditionalFlowCommandTests` exercises real native RC certification through
SPICE, bit-exact JSON roundtrip/replay, input/configuration/output forgery, finite
admission, cancellation and no partial output. Existing Flow tests own kernel
mathematics. OSDI execution is separately covered by existing actual model Flow
tests; catalog conversion must use the sealed concrete public preparer.
