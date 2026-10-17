# OSDI DCExecution

## Purpose and Scope
Child of [CoreSpiceOSDI](../DESIGN.md); owns DCExecution.

## Responsibilities and Boundaries
Implements its parent's adapter contract without owning physics or solver policy.

## Related Designs
| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [Adapter](../DESIGN.md) | parent | DC adapter contract | Native-only | Revalidate native consumers |

## Architecture
```text
setup -> fixed projection -> consuming binding -> exclusive evaluation
```

## Contracts and Invariants
See the single authoritative [adapter contract](../DESIGN.md#contracts-and-invariants).
Preparation bounds count and adapter bytes before allocation; runtime limits bound
native storage/workspace. Foreign evaluation and stamping execute outside locks.

## State, Ownership, and Lifecycle
Prepared owners are noncopyable. Bound references share only an exclusive checkout
owner; explicit close destroys evaluator buffers before unloading its image.

## Failure, Concurrency, and Constraints
Typed failure preserves native cleanup owners and primary/secondary errors.
No candidate state is committed by DC evaluation. Cancellation closes unpublished
owners; concurrent/reentrant stamp or close returns busy.

## Verification and Change Impact
[Adapter tests](../../../Tests/CoreSpiceOSDITests) verify this child contract.
Parent NativeExecution verifies circuit composition and completed result cleanup.

### Shared-state review matrix

| Target | Storage | Isolation | Read / mutation | Shutdown / owner release |
|---|---|---|---|---|
| Native | `Mutex<State>` holding optional noncopyable Session | Exclusive checkout and busy bit | `checkout` / `restore`; foreign calls use local session outside lock | model close, then image close; retry preserves session |
| Ordinary WASM | Native adapter unavailable | No alternate implementation | No raw-state fallback | Not qualified |
| Embedded WASM | Native adapter unavailable | No alternate implementation | No raw-state fallback | Not qualified |

The immutable execution reference never publishes model/storage pointers. The
fixed previous-state buffer is read for all stamps and raw physical validation;
`nextState` is intentionally not committed in the DC-only profile.

The OSDI-specific residual protocol refines the generic device-owned
`DCPhysicalResidualContributing` contract with the same method requirement.
This preserves existing adapter callers while allowing native composition to
combine raw model equations and actual R/V/I equations through one public boundary.
