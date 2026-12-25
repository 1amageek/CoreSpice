# Prescribed Voltage Continuation

## Purpose and Scope

Child of [NativeExecution](../DESIGN.md), with no children. Own multi-slab
continuation joins over checked `NativePrescribedVoltageFlow` slabs on an actual
exclusively prepared Native circuit.

This component verifies that a finite sequence of checked conditional flow slabs
`[t_0, t_1], [t_1, t_2], ..., [t_{N-1}, t_N]` forms a gap-free, same-branch
continuation chain. Global initial-set inclusion and exterior algebraic exclusion
remain owned by [PrescribedVoltageInitialCover](../PrescribedVoltageInitialCover/DESIGN.md).

## Responsibilities and Boundaries

Own exact slab-boundary time matching, whole-coordinate containment (not
charge-overlap alone), endpoint-charge containment, source-law continuity,
same-branch algebraic/dynamic row matching, optional nonempty source-family
enforcement, cumulative admission control, and immutable result retention.

Do not duplicate Picard, Chart, or Values numerical kernels. Do not fabricate
initial-set coverage or global all-history authority from a finite slab chain.

## Contracts and Invariants

For every adjacent slab pair `(prev, next)` in `slabs`:

1. **Same owner & topology**: Both slabs share the exact `PreparedNativeCircuit`
   preparation control, dimension `n`, dynamic/algebraic row partitions `L`/`B`,
   and selected source device indices, rails, and affine time laws.
2. **Gap-free time boundary**: The exact real sum
   `prev.startTime + prev.duration` equals `next.startTime`.
3. **Whole-coordinate inclusion**: For every reduced coordinate `r`,
   `prev`'s certified window box `[checkedLower[r], checkedUpper[r]]` is
   contained in `next`'s certified initial root box
   `[checkedLower[r], checkedUpper[r]]`. Charge overlap alone is insufficient.
4. **Endpoint-charge inclusion**: For every dynamic charge coordinate `i`,
   `prev.endpointCharge(at: i)` is contained in `next`'s certified charge box
   `[chargeLower[i], chargeUpper[i]]`.
5. **Source-range continuity**: For every selected source `s`, `prev`'s window
   normalized range is contained in `next`'s initial normalized range.
6. **Optional source-family enforcement**: When `requireAdmittedSourceFamilies`
   is `true`, every slab must have `hasAdmittedSourceFamilies == true`.

## State, Ownership, and Lifecycle

`NativePrescribedVoltageContinuation` is a public final immutable `Sendable`
class with a private initializer. It retains all joined `NativePrescribedVoltageFlow`
slabs and its own pre-admitted `liveOwnedBytes` storage lease on the original
preparation control.


## Input history at a cut

Require identical optional admitted descriptors, source binding and time law
on each edge. Thus each member of the family restricts to each slab under
the same history. A chain does not license a Cartesian product of independent
slab choices. The global clock fixes every phase. For linear transitions the
join relation on concrete one-sided phases is inspectable on the chain.
An interior ramp carries its exact start time, direction and full duration.
At a rail allow the corresponding plateau or the opposite ramp, including
zero dwell. A constant history is a separate global choice. The relation
checks one cut only and grants no circuit or full-history certificate.

Compare binary64 expansions in units of 2^-1074. A nonzero normal exponent
field e shifts its significand by e-1. Six signed significands shifted by at
most 63 bits per bin fit in Int128 with carry. The maximum magnitude of their
sum is below 2^2101. Propagate in 33 base-2^64 bins. A zero residual requires
zero digits and zero final carry. Admit scratch and charge bounded arithmetic
before use. A cancellation during a reservation or its release aborts publication.
The formal model covers join admission, refusal and release. The Lean lemmas
cover exact integer residual and same-history restriction, independently of
the runtime conversion and circuit solver.
