# Continuous Equation Structure

## Purpose and Scope

Child of [CoreSpiceDevices](../DESIGN.md), with no children. Own package-internal
structural facts about the coordinate inputs and equation outputs of actual bound
continuous F/Q laws. Native R/C/V and the actual OSDI mapping provide witnesses.
This is not a physical admission, numerical rank, source jet or root certificate.
The Native lower contract is qualified by six Devices and three OSDI focused
tests, all262 Devices and37 reported OSDI owner tests, including one optional
binding performance skip, and one closed comprehensive review.
The OSDI run includes actual four-family point/circuit checks; it does not qualify
other targets or new CoreSpice API/CLI persistence paths.

## Responsibilities and Boundaries

Facts belong to a queried bound device, not to its typeName, parameter dictionary,
referencedBranches metadata, sampled derivative or sampled zero. An unqualified
custom implementation cannot gain authority from protocol conformance alone.
The future whole-circuit consumer must admit its actual producer, join every
MNAVariable/index against the same complete compiled axis and retain that device.
Unsupported devices provide no witness. Other native devices remain unproved.

## Related Designs

| Design | Relationship | Contract Used | Caution |
|---|---|---|---|
| [Devices module](../DESIGN.md) | parent | Bound-device lifecycle | No public product/API expansion |
| [Native devices](../Devices/DESIGN.md) | used by | Actual resolved R/C/V indices and source value law | Do not reparse original parameters |
| [OSDI execution](../../CoreSpiceOSDI/DCExecution/DESIGN.md) | used by | Immutable actual raw/active/global projection | Keep aliases, internal body/thermal/flow coordinates |
| [Prescribed reduction](../../CoreSpiceAnalysis/PrescribedVoltageReduction/DESIGN.md) | future consumer | Conditional source incidence forest | No current composition or admission wrapper |

## Architecture

```text
actual bound R/C/V or OSDI device
  -> synchronous visitor: READ coordinate / WRITE F row / WRITE Q row
  -> caller's complete variable-axis join and existing resource checkpoints
  -> structural nondependence obligations for a selected source elimination
actual bound V -> immutable identity/terminal/branch/Waveform value-law fact
```

## Contracts and Invariants

Visitors enumerate conservative complete support of continuous F and Q, not of a
Newton/companion stamp or accepted history. Each visit carries the actual
MNAVariable identity and its bound global index. Duplicates are permitted; omission
is permitted only for exact ground or a structurally absent term, never a sampled
zero. R reads its two potentials and writes F there; C reads its two potentials
and writes Q there. V reads its potentials and owned current and writes F at its
potentials and constraint row, with Q identically zero. Ground has no global row;
unmapped non-ground endpoints or an absent source branch refuse explicitly.

The independent-V fact carries the actual stored Instance, positive/negative Node
and optional rows, actual claimed Branch/row and stored Waveform. Its join check
requires these identities to match the caller's complete variableMap. It declares
a value law only, without a derivative, smoothness, phase family or past history.

To use iV=-K*r, the future caller must establish that every remaining admitted
producer's READ support excludes every selected iV coordinate and both F/Q WRITE
supports exclude selected source constraint rows. Selected V contributions are
handled through their own exact incidence/value-law facts. These tests are
conditional on qualified producer facts and a complete actual-device inventory;
the component does not perform generic circuit admission or discharge a root.

## State, Ownership, and Lifecycle

All fact state is immutable. Visitors borrow already bound indices and allocate
no support array, cache or session. The queried device retains its native/OSDI
owner throughout synchronous visitation. The V fact owns immutable value copies
of Instance and Waveform; array backing follows existing COW ownership. A copied
fact cannot replace the consumer's actual-device/complete-axis join.

The caller supplies a mandatory throwing checkpoint closure backed by its existing
work/cancellation owner, called before each bounded coordinate step, including
omitted ground rows. Output sparsity cannot hide traversal work. Every support
callback and any retained projection must also follow the caller's existing
storage/admission policy. Callback errors,
including cancellation and resource refusal, propagate unchanged. A failed visit
may have delivered a prefix; callers must discard any incomplete inventory. There is no
independent budget, unsafe storage or shared mutable state.

## Failure, Concurrency, and Constraints

Invalid bound identities/indices raise a typed structural binding failure.
Unsupported/unknown devices have no protocol witness and must remain unproved.
No caller callback executes under a component lock. Package-only visibility
prevents third-party devices from implicitly opting into these internal facts.
Existing point/stamp/session methods are unchanged.

## Verification and Change Impact

Initial witness qualification is pending the central focused build/runtime and
review; the new conformance paths retain explicit qualification markers.
ContinuousEquationStructureTests owns actual R/C/V binding, ground omission,
canonical owned-branch order, full-axis identity mismatch, visitor refusal, source
law retention, unsupported CCCS feedback and unknown masquerading instances.
OSDIInitial witness qualification is pending the central focused build/runtime and
review; the new conformance paths retain explicit qualification markers.
ContinuousEquationStructureTests owns actual prepared binding plus exact
alias/ground/body/thermal/internal-flow mapping and callback refusal. These tests
prove structural observations only. Source-jet, whole-circuit range composition,
all roots/flow/history and physical qualification remain separate obligations.
