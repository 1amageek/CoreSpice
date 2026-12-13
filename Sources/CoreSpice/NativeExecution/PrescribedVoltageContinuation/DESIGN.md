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
2. **Gap-free time boundary**: The exact outward sum
   `prev.startTime + prev.duration` encloses `next.startTime`.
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
