# Progress

- [x] S3A Establish exact local dependency and portable OSDI contracts; verified behavior and committed a2adc03 `depends:none` `parallel:none`
- [x] S3B Implement and independently verify four-family topology, stamping and DC qualification; committed f7709fc and 86ce240 `depends:S3A` `parallel:none`
- [x] S3C Integrate and verify Native API/CLI, thermal units, exact saved/reloaded evidence, bounded failures and optimized execution; no introduced prior-consumer regression, committed 86ce240 `depends:S3B` `parallel:none`
- [x] I3 Verify committed 86ce240 with the same exact BULK107.2.1, CMG112.1.0, IMG103.1.0 and SOI4.7.0 artifacts through API/CLI DC, complete independent 310-coordinate validation, save/reload and exact provenance; Native DC only `depends:S3A,S3B,S3C` `parallel:none`

- [x] S4A Fix dynamic OSDI contracts, exact dependency authority and ownership; committed a17cdba `depends:I3` `parallel:none`
- [x] S4B Implement and verify lower runtime and generic numerical contracts plus independent dynamic reference calculations `depends:S4A` `parallel:none`
  - [x] S4B.1 Extend swift-osdi typed mode/time/IC/noise/bound-step evaluation with scoped reusable buffers and unchanged exclusive ownership; verify and commit its exact revision `depends:S4A` `parallel:s4-foundations`
  - [x] S4B.2 Correct UIC bootstrap LTE and generic transient policies, accepted-step audit, initialization/step-bound/physical/finalization contracts with analytic and failure tests `depends:S4A` `parallel:s4-foundations`
  - [x] S4B.3 Implement generic AC/noise unit policies, CSR stamps, residual-noise injection, actual OP evidence and strict PSD/input-source handling `depends:S4A` `parallel:s4-foundations`
  - [x] S4B.4 Implement independent direct-ABI AC/transient/noise references, analytic positive controls and twelve real four-family circuits with complete candidate replay, explicit native-negative-PSD rejection and separate valid noise controls `depends:S4A` `parallel:s4-foundations`
  - [x] S4B.5 Review and verify the stable lower contracts, adopt the immutable runtime revision and locally commit coherent CoreSpice numerical/reference changes `depends:S4B.1,S4B.2,S4B.3,S4B.4` `parallel:none`
- [ ] S4C Connect dynamic OSDI kernels to existing Native API and CLI with correct full-operation lifecycle and persisted numerical evidence `depends:S4B` `parallel:none`
  - [ ] S4C.1 Implement adapter AC/noise/transient stamps, reversible accepted Q/native state, initialization and bound-step rejection with bounded exclusive sessions `depends:S4B` `parallel:s4-adoption`
  - [ ] S4C.2 Migrate existing Native/IO schedules, direct mixed RLCVI residuals, phase/results, allocation and cleanup/finalization composition `depends:S4B` `parallel:s4-adoption`
  - [ ] S4C.3 Implement versioned complete dynamic CLI records and full/projection JSON/CSV save/reload, actual commands, retained rerun and structured failures `depends:S4B` `parallel:s4-adoption`
  - [ ] S4C.4 Preserve exact AC/transient row layout, thermal K and V²/Hz or A²/Hz metadata through waveform/export/reload `depends:S4B` `parallel:s4-adoption`
  - [ ] S4C.5 Review the stable complete change, close concrete findings, run focused and affected API/CLI/UIC/DC regressions, instrument ownership paths, measure steady evaluation and locally commit; remove unused builds `depends:S4C.1,S4C.2,S4C.3,S4C.4` `parallel:none`
- [ ] I4 Verify committed BULK107.2.1, CMG112.1.0, IMG103.1.0 and SOI4.7.0 AC/transient/noise through API and actual CLI, full independent numerical replay, save/reload and rerun, corrected unchanged UIC fixture and retained DC behavior; no interval/all-history or model certification claim `depends:S4A,S4B,S4C` `parallel:none`
