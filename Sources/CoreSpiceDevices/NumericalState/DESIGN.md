# Numerical State

## Purpose and Scope

This component owns the S4D compensated scalar representation and the corresponding `SolutionState` views. Parent: [CoreSpiceDevices](../DESIGN.md). No children. This document defines the numerical-state side of D1; D1 is frozen; S4D.7 owns implementation and focused evidence.

## Responsibilities and Boundaries

The state represents an unknown without losing an update smaller than the spacing of its absolute value. It does not evaluate a model, infer a charge law from a Jacobian, choose tolerances, or certify an equation. Analysis owns mutable trial/history vectors; a device receives an immutable view. Model evaluation owns the meaning and error enclosure of its response at that represented state.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [Devices](../DESIGN.md) | parent | SolutionState and bound-device lifecycle | Public state boundary | Existing Double access remains a rounded view |
| [Compensated transient](../../CoreSpiceAnalysis/CompensatedTransient/DESIGN.md) | used by | Normalized pairs and immutable accepted references | Newton and integration retain low components | A low component must survive every history wrapper |
| [Transient lifecycle](../TransientLifecycle/DESIGN.md) | coordinates with | Session initialization and accepted commit | State is published only on acceptance | A trial view never changes accepted native history |
| [Prepared execution](../../CoreSpiceAnalysis/PreparedExecution/DESIGN.md) | used by | Proposed sealed frames and scoped state composition | Owns trial/accepted rotation and resource adapters | Numerical validity is not step acceptance or full-history proof |

## Architecture

```text
Analysis-owned high[] + low[]
  -> immutable SolutionState (one compiled variable map)
  -> checked compensated scalar access
  -> model-owned precision evaluation

Existing voltage/current/value access -> rounded high component
```

## Contracts and Invariants

A represented scalar is the real sum `high + low` of two finite binary64 values, not the binary64 evaluation of that addition. A pair is normalized by error-free addition followed by renormalization: `high` is the nearest representable projection of the pair and `low` retains its residual. Zero uses canonical positive zero components. Overflow, unsupported underflow handling, nonfinite values, invalid dimensions, and nonnormalized externally supplied pairs fail explicitly. Implementations must verify the arithmetic assumptions used by error-free transformations; fast-math reassociation is incompatible with this contract.

The proposed compatible `SolutionState` extension carries optional current, previous, and two-previous low-component arrays alongside its existing high arrays. Absence means the exact zero low vector, preserving legacy callers without allocating zero storage. A present low vector has exactly the corresponding high-vector dimension and the same variable map. No history low vector may exist without its high vector. Precise initialization validates finite normalized pairs before device evaluation.

Existing scalar accessors return the rounded high projection. New checked compensated access returns both components; ground is exactly `(0, 0)`. A precision-admitted device must use the compensated accessor for every state-dependent contribution. It may use the rounded projection only under a model-owned enclosure covering the discarded low value. In particular, `F(high) + G(high)*low` alone is not evaluation of the original nonlinear model.

`checkedPreviousSnapshot` and every reconstructed history view preserve both arrays and the exact compiled identities. A checked difference computes the expansion of two represented scalars without first rounding either absolute scalar or their difference. Adding a Newton correction, scaling it by damping, subtracting two histories, and forming LTE linear combinations preserve the low residual through normalized expansion operations.

## State, Ownership, and Lifecycle

The mutable arrays belong to one numerical run/solve. `SolutionState` is an immutable Sendable snapshot/view using the existing Swift array ownership mechanism. It does not acquire a second synchronization domain or own foreign memory. Current and accepted arrays cannot alias mutable candidate storage. A callback cannot retain a borrowed pointer past its documented call scope.

| State | Owner | Mutation boundary | Lifetime |
|---|---|---|---|
| Current high/low vectors | Analysis run | Accepted rotation only | Run |
| Trial high/low vectors | One Newton solve | Compensated update/limiting | Trial |
| SolutionState | Caller value | Immutable | Evaluation call or retained immutable snapshot |
| Native history | Device/session owner | Accepted commit | Acquired session |

Native, WASM and Embedded use identical value/storage declarations. This state introduces no shared mutable singleton. Existing budget/session `Mutex` owners remain unchanged across targets.

## Failure, Concurrency, and Constraints

Legacy devices are not silently admitted to a precision-requested operation. Composition must prove all requested contributions either consume the pairs or supply a sound error enclosure. Missing capability is a typed failure before sessions/stamps. Invalid pair input is not Newton nonconvergence and must not trigger timestep retry. Pair storage has two scalar slots per coordinate and is admitted before allocation; no pair materialization is allocated per coordinate or iteration.

## Verification and Change Impact

Planned component tests reconstruct exact represented sums with an independent higher-precision oracle, detect lost sub-ULP increments and nonnormalized input, preserve previous/two-previous low arrays, test ground/private variable identity, and falsify rounded-only device access in a precision-admitted fixture. Cross-target compile/link and arithmetic runtime evidence must be scoped to the fixed toolchain/platform. Analysis and model/runtime owners must revalidate when representation, normalization, or access changes.

## S4D C7 API Seam

The proposed concrete public value is `CompensatedValue`, with immutable `high: Double` and `low: Double`, checked `init(high:low:) throws`, and `.zero`. Construction validates the normalized pair; arithmetic helpers normalize their output without collapsing the represented real sum. Its arithmetic implementation owns no model evaluation or numerical tolerance.

`SolutionState` retains its existing high-array names and adds trailing optional initializer inputs/properties `variableLowComponents`, `previousVariableLowComponents`, and `twoPreviousVariableLowComponents`, each `[Double]? = nil`. Nil is an exact zero low vector. New checked accessors are `checkedCompensatedValue(at:)`, `checkedCompensatedVoltage(at:)`, and `checkedCompensatedCurrent(through:)`, returning `CompensatedValue`. Existing checked/unchecked Double accessors retain their rounded projection semantics. Precise run admission performs whole-vector validation once; element access still validates identity/index as required by the existing checked boundary. `checkedPreviousSnapshot` preserves its corresponding low array.

`IntegrationState` gains trailing `timeStepLowComponent: Double = 0` and `previousTimeStepLowComponent: Double? = nil`; a nonnil previous high with nil previous low denotes zero low. Its new `compensatedTimeStep` and optional `compensatedPreviousTimeStep` views retain both components. Existing `coefficient` remains a rounded ordinary-lane convenience and must not implement the precise residual denominator.

The scheduler selects existing binary64 absolute endpoints, represented exactly as `(time, 0)` in precision requests. There is no accumulated low absolute clock or arbitrary sub-ULP scheduling. The precise interval is the exact expansion difference of the selected candidate and accepted endpoints. Thus `timeStep + timeStepLowComponent` is the actual interval used for DeltaQ division, while `currentTime` remains the selected exact binary64 endpoint. Model adapter requests provide explicit zero endpoint lows and preserve original endpoint contexts. The ordinary scheduler/IntegrationState construction remains unchanged outside the precision lane.

## Bound Adapter Identity Read

`SolutionState.checkedBoundCompensatedValue(at:for:)` exposes the existing private
binding-identity check together with the checked paired read. A consumer supplies
both its prebound index and the original `MNAVariable`; same-width row swaps,
node/branch substitution, missing identities and out-of-range storage fail through
`SolutionStateAccessError`. The operation then validates low-array dimensions,
finite components and normalization through `checkedCompensatedValue(at:)`.
Missing lows remain exact zero. It never infers identity from equal sample values
or exposes the private variable map. Ground is read through
`checkedCompensatedVoltage(at: .ground)` without an implicit bound row.

[BoundCompensatedStateTests](../../../Tests/CoreSpiceDevicesTests/BoundCompensatedStateTests.swift)
owns wrong-row, node/branch, same-width swap, ground, finite/pair/dimension and
zero-low behavior. The OSDI adapter's precise gather must retain its admitted
typed identities and use this operation for every non-ground active input.

## Arithmetic Error Ownership

Compensated iterate arithmetic may round a new iterate to two components; its original equations are independently evaluated at that represented point. Physical arithmetic uses `CompensatedEnclosure`. Addition retains large cancellation with a TwoSum expansion and bounds only discarded tails. Multiplication sums all four high/low FMA TwoProducts; one least-subnormal per nonzero product encloses FMA residual underflow, and input radii propagate outward. Division computes a twofold quotient q and encloses its error from `(A-B*q)/B` using a proven nonzero denominator lower magnitude. Nonnegative radius additions/products and final bounds use outward `nextUp`; nonfinite/overflow/domain failures are typed. Absolute-coordinate pairs are never projected to binary64 intervals before subtraction. `bounds` is used only for final magnitude bounds and denominator nonzero proofs, where its conservative projection does not discard a small coordinate difference.

The arithmetic assumes IEEE binary64 round-to-nearest with gradual underflow and an actual fused `addingProduct`. Focused runtime tests exercise subnormal loss and the exact `.5 + 2^-56` charge-difference counterexample; unsupported arithmetic environments cannot claim this contract from syntax alone.

## Validated History Reference Design

Status: E1 implements the sealed representation path. Consumer migration and
run-level preparation are separate work items. The legacy raw
`SolutionState.checkedPreviousSnapshot` continues to scan the previous high
vector; sealed composition selects its retained previous frame without a scan.
DA2 measured approximately dimension-times-read-count work in the legacy path;
increasing both by four increased time 15.85 times. Its scoped backing observation
also showed existing Array sharing followed by correct COW isolation. Remove
repeated validation before considering a new unsafe allocator.

### Values and interfaces

The following additive APIs are implemented. Focused native Swift 6.4.0 tests
exercise publication, identity, paired history, lifetime, and refusal behavior;
this is not cross-target or full numerical-analysis qualification.

```swift
public protocol NumericalStateValidationControlling: Sendable {
    func checkpoint(workUnits: Int) throws
    func reserveStorage(byteCount: Int) throws -> any Sendable
}

public struct ValidatedSolutionLayout: Sendable {
    public static func validate(
        variableMap: [MNAVariable: Int],
        dimension: Int,
        control: any NumericalStateValidationControlling
    ) throws -> Self

    public func validateFrame(
        high: [Double], low: [Double]?,
        control: any NumericalStateValidationControlling
    ) throws -> ValidatedSolutionFrame
}

public struct ValidatedSolutionFrame: Sendable {
    public var count: Int { get }
    public var hasLowComponents: Bool { get }
    public borrowing func withHighValues<Result>(
        _ body: (borrowing Span<Double>) throws -> Result
    ) rethrows -> Result
    public borrowing func withLowValues<Result>(
        _ body: (borrowing Span<Double>?) throws -> Result
    ) rethrows -> Result
}

extension SolutionState {
    public init(
        current: ValidatedSolutionFrame,
        previous: ValidatedSolutionFrame? = nil,
        twoPrevious: ValidatedSolutionFrame? = nil
    ) throws
}
```

Validation is a concrete, non-overridable factory. The control protocol supplies
only accounting/cancellation, never a validity decision. No public memberwise
initializer, mutable array, boolean certificate, decoded token or independently
attachable validation receipt can construct a frame. A private immutable final
storage owner retains its layout, high/optional-low arrays and storage leases.
Layout construction checks dimension, unique dense indices and typed variable
identity; ground retains the existing implicit exact-zero rule. A frame checks
dimensions, finite components and every normalized pair before publication.
Nil low means exactly zero; it is not an uninitialized low vector.

Frames composed into one `SolutionState` must retain the same validated layout
owner; two-previous history also requires previous history. Equal dimensions or
a caller-selected string ID do not establish that
identity. A separately constructed layout is explicitly incompatible with this
fast composition even if its map is equal; callers validate frames under the
prepared layout. Raw legacy construction remains available with its existing
checks and failure behavior. It never acquires the sealed fast path implicitly.
No device protocol signature changes: its existing `SolutionState` argument
retains the private frames. `checkedPreviousSnapshot` selects the retained
previous frame in O(1); current identity/index and scalar reads remain checked.
Reconstruction helpers in Analysis and Native must preserve these owners instead
of unpacking arrays and rebuilding unvalidated wrappers.

The whole-frame proof covers representation only. It proves neither that a frame
is accepted, that it is the latest frame, that the equations hold, nor that it
covers all admissible physical histories. Those decisions remain with Analysis
and the numerical proof owners.

### Ownership and lifetime

| Object | Owner and lifetime | Mutation or replacement |
|---|---|---|
| Validated layout | Prepared run, retained by each frame | Rebinding topology creates a new owner |
| Validated frame | Immutable value retaining private backing and lease | New coordinates require a new validated frame |
| Trial vector | One Newton iteration | Mutable only before publication or after obtaining separately admitted COW storage |
| Accepted/two-previous references | Analysis run | Rotate only after all acceptance and device commit operations succeed |
| Borrowed Span | Frame method closure; strong local storage/array retained through callback | Cannot escape, be saved or cross `await` |

An old frame remains valid while retained; replacing the run's current reference
does not invalidate the old data. Failed or rejected trials do not replace
accepted references. Analysis owns a monotonic acceptance sequence independently
of the frame's representation validity. It does not use an Array address or
floating-value hash as generation identity.

Array arguments initially share backing through Swift value semantics. Mutation
of a caller alias must detach without changing the frame. No per-device array
conversion is allowed on this path. The implementation must measure detachment,
allocation and reference-retention costs; sharing alone is not a zero-copy claim.
Owned frame leases cover retained buffers, map and metadata; aliases under the
same admitted owner are charged once. Old frame, new trial and any COW replacement
coexistence are admitted before allocation. Existing raw Array exports are
caller-owned compatibility storage, not scoped borrowed views; product paths
must keep the frame/lease rather than export an unaccounted backing reference.
The public raw constructor does not claim bounded ownership of caller storage.

For already admitted Analysis vectors, publication transfers the existing
storage retention into the frame through a package-only construction path after
the same validation. That path takes the existing owned buffer/lease together,
not a public free-standing receipt that can be attached to arbitrary arrays.
The public array-taking factory admits newly retained caller storage. Both paths
admit frame metadata, and neither reserves the same backing again merely because
it becomes previous or two-previous history. Analysis must not release a vector's
reservation while a frame still retains that vector. Conservative preallocation
or COW reservations are reported separately from measured allocated payload.

The implemented package primitive is `NumericalStateOwnedVector`. Its concrete
`retaining(high:low:control:)` factory admits the retained Array capacities before
retaining them. The immutable owner keeps its backing lease; it is not a validity
certificate. `ValidatedSolutionLayout.validateFrame(owned:control:)` checks the
same dimensions and every pair, reserves frame metadata, and retains that owner
without reserving its payload again. This path never accepts an independent
receipt beside arbitrary arrays. Run adapters must replace overlapping aggregate
vector reservations when moving their actual storage into this owner.

Managed storage means language-visible buffer capacity times element stride plus
the explicit owner metadata charged by each factory. Incoming Array retention
uses its actual capacity, including uninitialized spare slots. Allocator-internal
headers/alignment slack and process RSS are separate measurements; unrelated
Analysis workspace/COW headroom cannot substitute for this owner's reservation.
The component provides no package Array-allocating factory: Swift Array may
expose more capacity than its requested count, so a count-only reservation cannot
prove admission before allocation.

Layout uniqueness tracking uses public `UniqueArray<Bool>(repeating:count:)` after
admitting exactly `dimension` Bool slots and its metadata. The fixed Swift 6.4.0
implementation initializes through exact-capacity storage, and UniqueArray owns
initialization, Bool alignment, bounds, initialized-count destruction and scoped
deallocation. The local buffer never grows, escapes, crosses an await, or becomes
shared state. No manual pointer/unsafe implementation is introduced. The owner
lease remains alive through buffer destruction on success and throw. Native
capacity probes distinguish this exact managed capacity from Swift Array's
allocator-rounded capacity; they do not establish physical heap/RSS limits or
other-platform runtime evidence.

`SolutionState` exposes package-only retained frame/layout accessors and
`replacingCurrent(with:)` / `replacingCurrent(high:low:control:)`. The latter
validates new current backing under the retained layout and preserves accepted
history owners. Raw input remains on the checked raw path. The public Array
properties remain compatibility exports; keeping an exported Array beyond the
frame's lifetime does not extend its accounting lease, so owned product paths
must retain the frame or use its scoped spans.

All state declarations and Sendable contracts are common across Native, WASM and
Embedded. Immutable owners need no mutable validation cache. Run counters and
session state retain their existing Mutex owners. No lazy shared validation flag
or target-specific lock removal is permitted.

### Failure and validation cost

Add typed layout/dimension incompatibility cases to `SolutionStateAccessError`;
retain existing `NumericalStateError` pair failures and legacy missing-history
failure identity. Do not manufacture missing previous/two-previous history.
Cancellation, work and storage refusal propagate their original typed causes;
the control requirements use `throws` to preserve those distinct owner errors.
A failed factory publishes no frame, and a failed composition changes no owner.

Let N be dimension, F newly published frames and R scalar/history reads.
The target is O(N * F + R) validation work, plus one layout validation per prepared
binding, rather than O(N * R). This is an operation-count goal, not a speed claim.
Full validation charges work in bounded batches with cancellation checks, reserves
retained metadata/storage before allocation, and performs a final checkpoint
before publishing. O(1) reads retain bounds/identity checks and do not poll or
scan entire history arrays on each access; the enclosing execution loop still
owns its bounded cancellation checkpoints.

### Falsification and migration

| Requirement | Component evidence and affected consumers |
|---|---|
| Sealed validation | Refuse NaN/Inf high or low, unnormalized pairs, missing history, wrong lengths, duplicate/out-of-range layout and same-width swapped bindings |
| Exact paired history | Previous and two-previous sub-ULP differences survive native and OSDI residual/decomposition paths; nil lows remain exact zero |
| Immutable lifetime | Mutate original arrays after construction, retain old frames across accepted rotation, throw from a borrow, release caller/layout before frame |
| Failed trial isolation | Retry/cancel/commit failure leaves accepted reference unchanged and releases candidate leases; Native cleanup ends sessions |
| Bounded cost | Instrument full-vector visits; N/F/R sweeps must fit the stated count, including compatibility bridges and Native validators |
| Resource accounting | Capacity failure before retention/COW, work refusal inside validation, final checkpoint cancellation and final-owner lease release |

Tests belong to `CoreSpiceDevicesTests` (NumericalState), with consumer regressions
in `CoreSpiceAnalysisTests` and Native/OSDI tests. Revisit all raw reconstruction
sites in `TransientAnalysis`, `TransientStepPhysicalResidualEvaluator`,
`TransientStepPhysicalResidualEncloser`, and Native transient validators. Preserve
their independent physical checks; replacing representation scans must not remove
original-equation evaluation or turn an unvalidated raw argument into a fast one.

[`ValidatedSolutionHistoryTests`](../../../Tests/CoreSpiceDevicesTests/ValidatedSolutionHistoryTests.swift)
contains focused native tests. They reject malformed maps/pairs/history,
preserve sub-ULP previous/two-previous components, isolate caller COW mutation,
retain backing across throwing borrows and layout release, detect controller
work/storage/final-checkpoint failures with reservation release, and verify that
10,000 repeated reads add neither validation work nor reservations after three
1,025-coordinate admission passes. Owned publication adds only metadata admission;
all leases release with their final owners. These checks cover representation
and scoped accounting, not accepted-step physics, full-phase/history/corner
proofs, allocation performance, or WASM/Embedded runtime semantics.

The capacity regression gives caller-owned high/low Arrays deliberate spare
capacity, refuses a limit below their combined capacity payload before ownership
publication, then admits the same arrays and verifies scoped reads and final
lease release. This rejects count-only retention accounting without depending on
one allocator bucket size.
