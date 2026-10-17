# Progress

- [x] S3A Establish the S3 local immutable-Git exception, unified Foundation revision and portable OSDI circuit binding/stage contracts; preserve unrelated edits, S2 behavior and published-release separation `depends:none` `parallel:none`
  - [x] S3A.1 Freeze actual solver/topology/frontend ownership, F/G projection, session lifetime, unit-aware convergence, resource/failure contracts and numerical evidence `depends:none` `parallel:none`
  - [x] S3A.2 Align swift-osdi dependency and verify/commit the exact local revision for CoreSpice integration `depends:S3A.1` `parallel:s3-contracts`
  - [x] S3A.3 Implement immutable circuit binding/stage contracts and IR transport without model-parameter flattening or legacy fallback `depends:S3A.1` `parallel:s3-contracts`
  - [x] S3A.4 Verify contracts/dependency graph, review and locally commit only S3A-owned files `depends:S3A.2,S3A.3` `parallel:none`
- [ ] S3B Implement independently verified OSDI topology/preparation/binding and generalized DC equation stamping through the existing CoreSpice solver `depends:S3A` `parallel:none`
  - [ ] S3B.1 Implement setup-before-topology, private potential/flow/thermal mapping, collapse/ground sums, stable CSR indices and exclusive sessions outside Mutex callbacks `depends:S3A` `parallel:s3-numerics`
  - [ ] S3B.2 Extend existing DC convergence for explicit variable/equation units and physical final residual without changing unrelated numerical profiles `depends:S3A` `parallel:s3-numerics`
  - [ ] S3B.3 Implement independent direct-ABI dense-Newton oracle and analytic/BSIM circuit fixtures to detect sign, alias, internal-node, flow, thermal, singularity and convergence errors `depends:S3A` `parallel:s3-numerics`
  - [ ] S3B.5 Implement explicit N/osdi source admission and portable typed catalog projection with strict unsupported source-input refusal `depends:S3A` `parallel:s3-numerics`
  - [ ] S3B.4 Verify stamping/ownership and actual analytic/BSIM DC behavior, review and locally commit the complete numerical change `depends:S3B.1,S3B.2,S3B.3,S3B.5` `parallel:none`
- [ ] S3C Connect the existing native API and CLI to exact OSDI preparation, DC execution and saved/reloaded results with structured failures `depends:S3B` `parallel:none`
  - [ ] S3C.1 Integrate prepared owners, resources, cancellation, effective Kelvin and executed OSDI receipts into native composition `depends:S3B` `parallel:s3-adoption`
  - [ ] S3C.2 Implement explicit N/osdi source admission, CLI artifact catalog/intake and original batch/prepared paths, result persistence and regression evidence `depends:S3B` `parallel:s3-adoption`
  - [ ] S3C.3 Review stable execution paths, run bounded focused/API/CLI/sanitizer/allocation verification, preserve prior consumers and locally commit; delete unused build intermediates `depends:S3C.1,S3C.2` `parallel:none`
- [ ] I3 Verify committed S3 with the same real BSIM-BULK107.2.1 artifact through public API and CLI DC, independent solution/physical-residual agreement, save/reload and exact provenance; no AC/transient/noise or all-history qualification `depends:S3A,S3B,S3C` `parallel:none`
