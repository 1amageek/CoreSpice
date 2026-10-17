# CoreSpiceExporterCSV

## Purpose and Scope

Parent: [CoreSpice package](../../DESIGN.md). No children. Own the existing waveform
CSV export dialect and its reload behavior.

## Responsibilities and Boundaries

Serialize waveform descriptors and samples; parse that dialect back into waveform
values. Composition supplies physical variable meaning. This module does not
infer thermal physics, add ambient temperature or change numerical values.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [Package](../../DESIGN.md) | parent | Exporter composition | CSV module | No analysis qualification |
| [Waveform](../CoreSpiceWaveform/DESIGN.md) | depends on | Descriptors, SI symbols, samples | Physical values | Preserve temperature rise and compiled column order |

## Architecture

```text
WaveformReadable -> CSVExporter -> names + optional unit suffixes + numeric rows
                              -> CSVWaveformReader -> WaveformData
```

## Contracts and Invariants

The unit suffix is a declared `SIUnit` symbol. `dT(...)` names identify temperature
rise columns, reloaded as `.temperature` with default `.kelvin` when no explicit
unit is present. Explicit units are preserved. `V(...)` and `I(...)` retain their
existing voltage/current interpretation. Numeric samples and column order remain
unchanged; unknown declared units and malformed CSV throw existing typed failures.
CSV lacks analysis metadata, so reload continues inferring analysis from the
sweep name and does not promise operating-point metadata roundtrip.

## State, Ownership, and Lifecycle

Export sessions retain the existing shared helper and Mutex-protected local state.
The reader owns local parsing arrays only. Descriptor inference adds no mutable
shared state, conditional platform path or new resource lifetime.

## Verification and Change Impact

[TemperatureRiseExportTests](../../Tests/CoreSpiceExporterTests/TemperatureRiseExportTests.swift)
verifies mixed V/A/K export and CSV reload, including a header without units.
Waveform descriptor/unit changes require checking this reader; existing exporter
tests own ordinary CSV formatting and failure behavior. RAW unit output is checked
by the same focused regression through the existing RAW exporter.
