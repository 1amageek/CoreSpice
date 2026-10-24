# Prescribed Voltage Input Family

## Purpose and Scope

Child of [NativeExecution](../DESIGN.md), without children. Own the numerical
semantics and nonempty admission of finite-slab prescribed-source families.

## Responsibilities and Boundaries

The descriptor is untrusted input. Only checked construction creates an admission,
bound to the actual voltage-source fact, rails, affine source time and exact SI
slab. Admission establishes neither an initial state over an infinite history nor
initial-state coverage, slab continuation, Physical correspondence or signoff.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [NativeExecution](../DESIGN.md) | parent | Actual preparation and shared admission control | Immutable source binding | No callback grants authority |
| [PrescribedVoltageFlow](../PrescribedVoltageFlow/DESIGN.md) | used by | Conditional source projections and charge flow | Admission precedes numerical composition | Initial/history obligations remain separate |

## Architecture

```text
untrusted family descriptor + actual source fact + rails + SI slab
    -> validate constructive witness and positive full-rail durations
    -> complete U0/U/AE-U' projections + finite external corner ceiling
    -> require retained conditional assumptions contain every projection
    -> private-init immutable admission retaining original source/storage owner
```

## Contracts and Invariants

`allPhaseLinearTransitions` contains every continuous [0,1] history made of
nonoverlapping full-rail linear transitions and plateaus. Each direction's
full-rail duration belongs to its positive finite closed interval. Plateaus may
have any nonnegative duration, including infinity, subject to continuity at
transition joins. Every phase and number of transitions is allowed. Every
constant normalized U in [0,1] is also a member; constant-zero and constant-one
histories are constructive witnesses. No rail-only restriction is imposed on
constant histories.
Independent selection of each source is a conservative product enlargement and
does not infer inter-source correlation.

`rootRelativeClock` denotes one exact periodic piecewise-linear function: at
`source.timeOrigin + riseStart` a rise of `riseDuration` SI seconds starts,
followed by a high plateau, a fall, and a low plateau, repeating in both time
directions. Every supplied scalar denotes its exact represented binary value;
the period is their real sum. Rise/fall durations are strictly positive and
plateaus nonnegative. This explicit function is the nonempty witness; no phase
selection or adjustment is performed.

Both profiles conservatively project U0 and U to [0,1]. AE SI derivative is
[-1/minFallDuration, 1/minRiseDuration], including zero and outward rounding.
The complete phase-independent hull deliberately trades tightness for bounded
constant work; a clock's exact waveform descriptor remains retained. Independent
U/U' intervals never create an admission. An identically 0.5 value projection
with derivative identically one therefore cannot pass family admission.

For slab length h and positive minimum full-rail duration d, at most
`2*ceil(h/d)+4` ramp boundaries intersect the slab. Only an initial/final partial
ramp can avoid consuming its full duration inside the slab. Coincident boundaries
may be counted twice, preserving an upper bound. This says nothing about internal
model branch events. Checked integer arithmetic rejects overflow; the existing
`maximumNativeTerms` ceiling bounds the aggregate external-corner count.

## State, Ownership, and Lifecycle

Admissions are immutable Sendable values, retaining the original checked source
fact and its preparation/storage lease. Temporary arithmetic is fixed size.
Flow's result reservation admits admission payload bytes before construction.
There is no platform-dependent mutable storage or synchronization branch.

## Failure, Concurrency, and Constraints

Invalid durations, nonfinite period/slab arithmetic, incomplete projection hulls,
corner-limit exhaustion and cancellation refuse before publication. All work is
charged to the actual preparation's cumulative control; no work refund occurs.
Decoded descriptors/inspection values are data and must undergo fresh admission.

## Verification and Change Impact

`Tests/CoreSpiceOSDINativeTests/NativePrescribedVoltageInputFamilyTests.swift`
owns nonempty witnesses, full-phase hulls, impossible projections, SI conversion,
source/rail/time/family identity, quota/cancellation, persistence/fresh replay and
final-release checks. Flow integration must keep conditional-only callers
conditional and must not promote source-family admission to history authority.
