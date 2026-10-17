# Progress

- [x] S3A Establish exact local dependency and portable OSDI contracts; verified behavior and committed a2adc03 `depends:none` `parallel:none`
- [ ] S3B Implement independently verified OSDI topology/preparation/binding and generalized DC equation stamping through the existing CoreSpice solver `depends:S3A` `parallel:none`
  - [x] S3B.1 Implement setup-before-topology, private potential/flow/thermal mapping, collapse/ground sums, stable CSR indices and exclusive sessions outside Mutex callbacks `depends:S3A` `parallel:s3-numerics`
  - [x] S3B.2 Extend existing DC convergence for explicit variable/equation units and physical final residual without changing unrelated numerical profiles `depends:S3A` `parallel:s3-numerics`
  - [x] S3B.3 Implement independent direct-ABI dense-Newton oracle and analytic/BSIM circuit fixtures to detect sign, alias, internal-node, flow, thermal, singularity and convergence errors `depends:S3A` `parallel:s3-numerics`
  - [x] S3B.5 Implement explicit N/osdi source admission and portable typed catalog projection with strict unsupported source-input refusal `depends:S3A` `parallel:s3-numerics`
  - [x] S3B.6 Qualify official unchanged CMG112.1.0 source, full-residuals artifact and independent DC requests `depends:S3A` `parallel:s3-numerics`
  - [x] S3B.7 Qualify official unchanged IMG103.1.0 source, full-residuals artifact and independent DC requests `depends:S3A` `parallel:s3-numerics`
  - [ ] S3B.8 Resolve SOI100.1.1 official-download/source100.1.0 mismatch with the user, then qualify the selected exact source/artifact and DC requests `depends:S3A` `parallel:s3-numerics`
  - [x] S3B.9 Implement common exact model-family capture/replay composition without duplicating model equations or the independent ABI oracle `depends:S3A` `parallel:s3-numerics`
  - [x] S3B.4 Verify stamping/ownership and actual analytic/BSIM DC behavior, review and locally commit the complete numerical change `depends:S3B.1,S3B.2,S3B.3,S3B.5,S3B.6,S3B.7,S3B.9` `parallel:none`
- [ ] S3C Connect the existing native API and CLI to exact OSDI preparation, DC execution and saved/reloaded results with structured failures `depends:S3B.4` `parallel:none`
  - [ ] S3C.1 Integrate prepared owners, resources, cancellation, effective Kelvin and executed OSDI receipts into native composition `depends:S3B.4` `parallel:s3-adoption`
  - [ ] S3C.2 Reuse admitted source input with CLI artifact catalog/intake and original batch/prepared paths, result persistence and regression evidence `depends:S3B.4` `parallel:s3-adoption`
  - [ ] S3C.4 Preserve thermal temperature-rise Kelvin metadata through validated waveform conversion and export/reload without changing electrical defaults `depends:S3B.4` `parallel:s3-adoption`
  - [ ] S3C.3 Review stable execution paths, run bounded focused/API/CLI/sanitizer/allocation verification, preserve prior consumers and locally commit; delete unused build intermediates `depends:S3C.1,S3C.2,S3C.4` `parallel:none`
- [ ] I3 Verify committed S3 with the same exact BSIM-BULK107.2.1, CMG112.1.0, IMG103.1.0 and explicitly resolved SOI artifacts through public API and CLI DC, independent solution/physical-residual agreement, save/reload and exact provenance; no AC/transient/noise or all-history qualification `depends:S3A,S3B,S3C` `parallel:none`
