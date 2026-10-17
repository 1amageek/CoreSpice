# CoreSpiceOSDI

## Purpose and Scope
Native-only OSDI DC adapter. Parent: [CoreSpice](../../DESIGN.md). Children:
[Preparation](Preparation/DESIGN.md), [Topology](Topology/DESIGN.md),
[DCExecution](DCExecution/DESIGN.md).

## Responsibilities and Boundaries
Owns setup-to-IR projection and F/G contribution to the existing solver.
Artifact acquisition is injected; filesystem policy and numerical solving belong
to host composition and Analysis respectively. No model equations are copied.

## Related Designs
| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [Runtime](../../../swift-osdi/Sources/OSDIRuntime/DESIGN.md) | depends on | Exclusive point session | ABI owner | One isolated image per instance |
| [Devices](../CoreSpiceDevices/DESIGN.md) | depends on | BoundDevice, BindingContext | Existing stamp path | Foreign evaluation runs outside Mutex |
| [Values](../CoreSpiceOSDIContracts/DESIGN.md) | depends on | Exact binding and receipt | Immutable inspection | Receipt is not execution authority |

## Architecture
```text
injected exact artifact provider -> setup/collapse -> private IR coordinates
 -> compiler CSR -> consuming bind -> checkout session -> F/G -> existing stamp
```

## Contracts and Invariants
DC-only; fixed previous state through every restamp. Collapse sums raw rows and
columns, ground is omitted, distinct external nets cannot collapse together.
V/A, A/V and K/W are admitted; all other natures fail. Library/storage lifetime
outlasts pointers, buffers close before image, and concurrent/reentrant use fails.

## Verification and Change Impact
Tests own nonlinear full-solution stamps, collapse/ground/flow projections,
identity/mapping/nature/limits refusal, fixed state and exclusive cleanup.
Native composition owns complete solver and exact-artifact API/CLI tests.
