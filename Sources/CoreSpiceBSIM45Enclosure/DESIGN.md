# BSIM45 Native Enclosure Module

## Purpose and Scope

This optional Native C++20 module owns rigorously bounded replay of the pinned
BSIM4.5 constitutive source. Parent: [CoreSpice](../../DESIGN.md). Its only child
is [CausalEnclosure](CausalEnclosure/DESIGN.md). The initial supported profile is
the original Sky130 TT `nfet_01v8` and `pfet_01v8_hvt` raw model input, including
body resistance and junction charges. Source generation and implementation are
in progress; this document does not establish numerical qualification.

## Responsibilities and Boundaries

Own the optional module's dependency boundary and capability composition. Its
child owns source generation, preparation, I/Q enclosure, branches, resources and
failure. Do not replace the existing point model or transfer an enclosure claim
to ordinary point, transient, WASM or Embedded execution.

No C++ source or runtime dependency enters `CoreSpiceBSIM45`, its public C header,
portable schema, existing Swift point owner or default products. Package manifest
integration has a separate owner and follows successful standalone lower proof.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [CoreSpice](../../DESIGN.md) | parent | Optional module composition | Package dependency boundary | Manifest registration is not numerical evidence |
| [CausalEnclosure](CausalEnclosure/DESIGN.md) | child | Raw source replay and typed capabilities | Sole implementation component | Derivative capability remains separate from I/Q inclusion |
| [Original kernel](../CoreSpiceBSIM45/Kernel/DESIGN.md) | depends on | Exact adapted source and constants | Physics provenance | Point outputs are proposals only |
| [Arithmetic](../CoreSpiceBSIM45/EnclosureArithmetic/DESIGN.md) | depends on | Checked finite outward intervals | Private header-only Native dependency | Scalar qualification does not establish BSIM inclusion |

## Architecture

```text
mathematical raw inputs under an explicit numeric profile and budgets
  -> CausalEnclosure: generated source replay
  -> full local I/Q enclosures + explicit derivative/seam capability
  -> host source-binding receipt and separate descriptor/trajectory proof
```

## Contracts and Invariants

The existing point target remains unchanged and independently usable. A bare
`enclose` output is a conditional mathematical I/Q enclosure for its supplied
assignments, profile and conditions; it is not source-qualified Sky130 evidence,
a checked derivative or a model/causal-response proof. The separate J1 derivative
entry supplies smooth-box first-order partials only; unproved equality faces and
global seam continuity remain explicit refusals. It does not upgrade that output
to descriptor regularity or history/crossing authority. The host proof record must
bind the exact input JSON, deck/include/bin and resolver provenance, raw parameter
bits, generated-source/generator/arithmetic/runtime code hashes, conditions and
output. Actual-TT proof receipts supply this binding. The numeric kernel neither
parses those source identities nor upgrades them through a caller Boolean.

## Failure, Concurrency, and Constraints

All values and scratch belong to one synchronous invocation or immutable prepared
enclosure. No mutable global owner, cached bias, point-context alias or shared
native scratch is introduced. The child owns bounded work/storage and atomic
failure. Native build flags and arithmetic environment are checked explicitly.

## Verification and Change Impact

Standalone proof first establishes generator determinism, raw preparation and I/Q
inclusion under the actual profile. Only then may the package owner register an
optional Native target. Changed arithmetic/source/control policy invalidates the
corresponding lower proof and any dependent descriptor certificate. Existing
portable point-target evidence is neither replaced nor generalized.
