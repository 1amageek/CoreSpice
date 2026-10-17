# CoreSpiceWaveform

## Purpose and Scope

Parent: [CoreSpice package](../../DESIGN.md). No children. Own waveform values,
read-only views and numerical-result conversion for export and presentation.

## Responsibilities and Boundaries

Waveform samples and immutable metadata belong here. Native composition owns
resource policy and admission; Analysis owns numerical results. Conversions
transport an existing opaque Sendable storage lease and never reinterpret limits,
reserve the preparation envelope again or retain an obsolete numerical payload.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [Package](../../DESIGN.md) | parent | Waveform module composition | Exportable results | No physics qualification |
| [Analysis](../CoreSpiceAnalysis/DESIGN.md) | depends on | Result storage retention | Existing lease transport | Native limits remain opaque |
| [Native execution](../CoreSpice/NativeExecution/DESIGN.md) | coordinates with | Incremental capacity owner | Result lifetime | No duplicate byte charge |
| [IO](../CoreSpiceIO/DESIGN.md) | used by | Waveform output projection | Selected output values | Projection must preserve the lease |

## Architecture

```text
Analysis result + opaque lease -> WaveformData -> projection / borrowed view
                                 -> exporter / retained waveform copies
```

## Contracts and Invariants

Every supported numerical conversion retains only the result's opaque storage
owner. Waveform copies and views retain that same owner; IO output projection
transports it into the projected header. Final header release drops the lease.
Array/Dictionary extraction and unrelated materialization remain caller-owned
value boundaries. Unaccounted input waveforms have no lease. No new native
resource dependency, mutable shared state or target-specific ownership is added.

The validated MNA layout accepts an explicit `temperatureRiseNodes: Set<Node>`
from composition. Every supplied node must be a non-ground node-voltage unknown
in the exact compiled variable map. It changes only that row's descriptor to
`dT(name)`, `VariableType.temperature`, `SIUnit.kelvin`; values remain temperature
rises, without adding ambient temperature. All other descriptors retain their
existing electrical names and units. The layout retains the map and the checked
DC, AC and transient converters require exact map equality and solution width, preserving compiled
row indices. Invalid maps, thermal identities and dimensions throw typed failures.

```text
Compiled map + explicit thermal node identities -> validated variable layout
DC result + exact same map/layout -> shared COW numerical buffer + V/A/K descriptors
                                 -> CSV/RAW unit metadata and CSV reload
AC/transient + exact same map/layout -> complex/real solver rows + V/A/K descriptors
Noise result + input quantity -> output V²/Hz + input V²/Hz or A²/Hz + integrated V
```

`from(dcResult:variableLayout:title:)` stores the existing solution array directly
as one row-major point and transports the existing storage lease. It performs no
numeric reorder, intermediate numeric row creation or sample copy. The existing
topology-only conversion remains source-compatible and electrical by default.

The checked AC overload preserves every complex solver column in its original
order. Conversion materializes tuple rows at the existing complex waveform
storage boundary because Analysis owns `ComplexPair` rows. Transient conversion
retains the existing row-major COW buffer. A same-width layout with a different
MNA map is rejected for both. Noise PSD values are already validated by Analysis;
conversion preserves them without rescaling. `voltSquaredPerHertz` and
`ampereSquaredPerHertz` declare power spectral density, while integrated output
noise remains volts. Actual OP phases, accepted-step records and per-source noise
evidence remain owned by Analysis and Native/CLI results, not display waveforms.

## State, Ownership, and Lifecycle

The private lease field is initialized empty and assigned only on a new value
copy during conversion. Its Sendable owner protects mutable accounting through
the existing native Mutex. Samples remain existing immutable/COW storage. This
transport does not keep discarded numerical payload arrays alive.

## Verification and Change Impact

CoreSpiceNativeExecutionTests.NativeStorageAdmissionTests checks actual native
execution, conversion, SPICE selection, copy retention and final lease release.
Full Waveform/IO/CLI suites verify sample shape, projection and export behavior.
Changes to result ownership require rechecking native resource lifetime and the
ordinary and prepared CLI consumers. Native CPU evidence does not qualify GPU
or portable waveform execution.
Temperature-rise tests verify mixed V/A/K compiled row order, exact-map and width
refusal, explicit missing thermal identity refusal and shared numerical storage.
Exporter regression verifies Kelvin output and thermal descriptor preservation
across CSV reload; CSV descriptor inference is the consumer change boundary.
`DynamicWaveformConversionTests` checks exact-map/width refusals, complex mixed
V/A/K rows, shared transient storage and voltage/current input PSD units.
