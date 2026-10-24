# CoreSpice

CoreSpice uses public **swift-osdi 2.0.0** (`OSDIContracts` and `OSDIRuntime`),
with compatible exact CircuiteFoundation and ToolQualification **26.1021.1**.
SignoffToolSupport remains **26.1018.0**. The internal COSDI product and former
SDK CLI executables are not CoreSpice dependencies; the `corespice` CLI is unchanged.
Historical model/worker qualification retains its original exact input identities.

CoreSpice is an independently usable SPICE parser, in-process circuit simulator,
waveform library, and bounded external-simulator adapter.

## Responsibility

| CoreSpice owns | CoreSpice does not own |
|---|---|
| SPICE parsing, lowering, circuit IR, and supported device models | DesignDatabase persistence or workspace state |
| DC, AC, transient, noise, transfer, sweep, and Monte Carlo analysis | Flow scheduling, review, or release policy |
| Waveform data, measurements, metric reports, and simulation diagnostics | PDK discovery or tool qualification |
| Bounded external simulator invocation and raw execution evidence | Silent fallback from unsupported compact models |

Native elementary MOS paths provide explicit Level 1/2/3. BSIM compact-model
physics uses swift-osdi; in-tree BSIM kernels, custom Swift physics wrappers and
the former independent BSIM-BULK-swift implementation are retired. The OSDI path connects compiled official BSIM-BULK 107.2.1, BSIM-CMG
112.1.0, BSIM-IMG 103.1.0 and BSIM-SOI 101.0.0 models. Exact model artifacts,
parameters, analysis capabilities and operating conditions are checked; unsupported
configurations fail explicitly. No simpler-model fallback is used.

CoreSpice owns circuit equations, sparse solvers, Newton vector kernels and
generalized Schur pole-zero analysis in Swift. The electrical API and CLI do not
depend on Accelerate/LAPACK algorithms or the optional Metal backend. Compiled
OSDI models and their compiler are external to this Pure Swift simulator boundary.
Pole-zero classification is numerical: unresolved roundoff-scale homogeneous
eigenvalues fail explicitly rather than returning a guessed finite/infinite root.

The toolchain baseline is **Swift 6.4.0 release on macOS 27 or later**. Native
finite-fixture qualification and performance evidence are recorded in the
[design and production gates](DESIGN.md#released-osdi-adoption-and-semiconductor-production-gates).
The complete production release is in progress: all-history enclosure and other
open gates are not certified by ordinary successful simulation traces.

## Public products

| Product | Role |
|---|---|
| `CoreSpice` | Circuit construction and analysis API |
| `CoreSpiceOSDIContracts` | Portable exact model bindings, typed assignments and setup receipts |
| `CoreSpiceOSDI` | Native OSDI setup and equation contributions to the circuit solver |
| `CoreSpiceIR` | Circuit and analysis values |
| `CoreSpiceEvaluationContracts` | Portable scalar evaluation conditions and temperature identity |
| `CoreSpiceDiodeContracts` | Checked diode inputs, resolution and preparation values |
| `CoreSpiceMOSContracts` | Portable MOS input profiles, schemas and preparation values |
| `CoreSpiceMOSResolution` | MOS expression evaluation, normalization and model selection |
| `CoreSpiceIO` | SPICE and waveform parsing/serialization |
| `CoreSpiceProcessBackend` | Isolated external-simulator boundary |
| `CoreSpiceBackend` | Explicit optional Metal compute product; import it directly when used |
| `PluginsPhotonic` | Optional photonic device models |
| `corespice` | Headless CLI |

These are the 13 public products declared by [Package.swift](Package.swift).
Input qualification covers the completed mixed-capacitor, family-specific
hierarchical multiplicity and independent-source paths in the finite Native CPU
profile. Source serialization preserves separate DC/AC and transient waveform
conditions, standard SIN damping/phase, and transient initialization controls.
The [standalone completion contract](DESIGN.md#standalone-production-completion-contract)
keeps the remaining package capability inventory and final-candidate qualification
separate from these results.

## Start here

```bash
swift build
swift run corespice --help
```

## Documentation

- [CLI reference](Sources/CoreSpiceCLI/README.md)
- [Design](DESIGN.md)
- [Requirements](REQUIREMENTS.md)
- [Current work](REMAINING_TASKS.md)
- [Execution reuse qualification and remaining proof limits](docs/execution-reuse-qualification.md)

## License

Original CoreSpice code uses [MIT](LICENSE). The directly linked swift-osdi
dependency and the incorporated OSDI verification header use GPL-3.0-only. See
[third-party notices](THIRD_PARTY_NOTICES.md) and the
[distribution boundary](docs/distribution-licensing.md) for combined-distribution
obligations and separately licensed external model artifacts. The translated
generalized Schur algorithms retain their [Reference-LAPACK BSD-style notice](Sources/CoreSpiceAnalysis/GeneralizedSchur/THIRD_PARTY_NOTICES.txt).

The current candidate reconciles public CoreSpice
`2b22cd478a03e2d119587d583b3e8e8a870f3de8` with the current standalone
implementation and SDK 2.0 dependency. Canonical simulation inputs and package-only
finite initial covers retain their [owning contracts](DESIGN.md#public-revision-reconciliation).
Qualification of this merged candidate remains separate from the historical
public source prerequisite and its older dependency graph.
