# Progress

- [x] S3A Establish exact local dependency and portable OSDI contracts; verified behavior and committed a2adc03 `depends:none` `parallel:none`
- [x] S3B Implement and independently verify four-family topology, stamping and DC qualification; committed f7709fc and 86ce240 `depends:S3A` `parallel:none`
- [x] S3C Integrate and verify Native API/CLI, thermal units, exact saved/reloaded evidence, bounded failures and optimized execution; no introduced prior-consumer regression, committed 86ce240 `depends:S3B` `parallel:none`
- [x] I3 Verify committed 86ce240 with the same exact BULK107.2.1, CMG112.1.0, IMG103.1.0 and SOI4.7.0 artifacts through API/CLI DC, complete independent 310-coordinate validation, save/reload and exact provenance; Native DC only `depends:S3A,S3B,S3C` `parallel:none`

- [x] S4A Fix dynamic OSDI contracts, exact dependency authority and ownership; committed a17cdba `depends:I3` `parallel:none`
- [x] S4B Implement and verify runtime, UIC/transient/frequency/noise contracts and independent dynamic references; committed 1eaa786 with exact swift-osdi 8369952 `depends:S4A` `parallel:none`
- [x] S4D Implement and independently verify source-faithful model-owned precision and compensated numerical state; swift-osdi 17975cb, OpenVAF 1743101, numerical kernel 37fa9df and committed independent point/assembly tools; all 116 final raw channels enclosed, full trajectory integration remains S4C.10 `depends:S4B` `parallel:none`
- [ ] S4C Connect dynamic OSDI kernels to existing Native API and CLI with correct full-operation lifecycle and persisted numerical evidence `depends:S4B` `parallel:none`
  - [x] S4C.1 Implement adapter AC/noise/transient stamps, reversible accepted Q/native state, initialization and bound-step rejection with bounded exclusive sessions `depends:S4B` `parallel:s4-adoption`
  - [x] S4C.4 Preserve exact AC/transient row layout, thermal K and V²/Hz or A²/Hz metadata through waveform/export/reload `depends:S4B` `parallel:s4-adoption`
  - [x] S4C.6 Verify complete adaptive candidates within the explicit 1000-step Native profile using a new bounded independent oracle image and exact derived provenance `depends:S4B` `parallel:s4-adoption`
  - [x] S4C.7 Verify the compensated numerical kernel is selected by Native transient composition with unchanged strict residual gates and bounded storage; actual paired/ordinary Native cases and OSDI no-fallback refusal passed `depends:S4D` `parallel:none`
  - [x] S4C.8 Connect prepared model precision capability and candidate/reference hi/lo histories to actual adapter stamps and physical validation; actual helper tests, producer-corrected IC/context case and scoped review passed `depends:S4C.1,S4C.7,S4D` `parallel:s4-precision-adoption`
  - [x] S4C.2 Migrate Native/IO precision composition, exact configuration and actual row policy; four-family paired pilots, cold rerun, strict IC/time reference, five refusal cases and four artifact lifecycle tests passed; scoped review closed `depends:S4C.7,S4D` `parallel:s4-precision-adoption`
  - [x] S4C.9 Implement a bounded typed paired CSV codec with exact component/time bits and canonical row subset/reorder mapping; scoped review findings closed and all 10 actual codec tests passed `depends:S4C.7,S4D` `parallel:s4-precision-adoption`
  - [ ] S4C.3 Implement versioned complete dynamic CLI records including precision traces and full/projection JSON/CSV save/reload, actual commands, retained rerun and structured failures `depends:S4C.2,S4C.9` `parallel:none`
    - [ ] S4C.3.1 Implement catalog v2, shared strict precision records and batch/prepared typed execution with positive and saved-record regression tests `depends:S4C.2,S4C.9` `parallel:s4-cli-artifacts`
    - [ ] S4C.3.2 Implement the shared exact precision CLI fixture and explicit measured execution budgets from the frozen model manifest `depends:S4C.2,S4C.9` `parallel:s4-cli-artifacts`
    - [ ] S4C.3.3 Implement CLI precision catalog, budget and unsupported-output refusal regressions using the shared fixture `depends:S4C.3.2` `parallel:s4-cli-artifacts`
    - [ ] S4C.3.4 Verify the stable combined CLI implementation through actual batch/prepared commands, complete save/reload/rerun and refusal behavior `depends:S4C.3.1,S4C.3.2,S4C.3.3` `parallel:none`
  - [ ] S4C.10 Compose independent complete paired-trajectory physical replay with original circuit sources, actual row tolerances, exact intervals and accepted BE/TR derivative history `depends:S4D,S4C.2,S4C.3` `parallel:none`
  - [ ] S4C.5 Review the stable complete change, close concrete findings, run focused and affected API/CLI/UIC/DC regressions, instrument ownership paths, measure steady evaluation and locally commit; remove unused builds `depends:S4C.1,S4C.2,S4C.3,S4C.4,S4C.6,S4C.7,S4C.8,S4C.9,S4C.10,S4D` `parallel:none`
- [ ] I4 Verify committed BULK107.2.1, CMG112.1.0, IMG103.1.0 and SOI4.7.0 AC/transient/noise through API and actual CLI, full independent numerical replay including compensated precision, save/reload and rerun, corrected unchanged UIC fixture and retained DC behavior; no interval/all-history or model certification claim `depends:S4A,S4B,S4D,S4C` `parallel:none`
