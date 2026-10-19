# Distribution licensing

Snapshot checked: 2026-10-19 working tree after removal of the native compact
models and addition of translated Reference-LAPACK QZ algorithms. This describes
source and distribution obligations, not release
readiness or permission clearance for external artifacts.

## Current boundary

```text
Original CoreSpice source (MIT)
  -> OSDIContracts / OSDIRuntime / COSDI (swift-osdi GPL-3.0-only)
  -> separately supplied official OSDI model artifacts (their own terms)
Verification tool -> copied OpenVAF OSDI ABI header (retained upstream GPL)
GeneralizedSchur -> translated Reference-LAPACK v3.12.1 algorithms (BSD-style terms)
```

The [package graph](../Package.swift) and [resolved inventory](../Package.resolved)
pin swift-osdi 1.0.1, revision
`9e321b082d71528b64c7ca69d640389c0e144cbb`. Its
[NOTICE](https://github.com/1amageek/swift-osdi/blob/9e321b082d71528b64c7ca69d640389c0e144cbb/NOTICE)
declares GPL-3.0-only. This is a direct library dependency, not merely invocation
of an external compiler. The [MIT grant](../LICENSE) remains on original
CoreSpice code; it does not make linked GPL or translated third-party material MIT.

`Sources/CoreSpiceAnalysis/GeneralizedSchur` contains Swift translations of
Reference-LAPACK v3.12.1 numerical algorithms. The [component notice](../Sources/CoreSpiceAnalysis/GeneralizedSchur/THIRD_PARTY_NOTICES.txt)
retains its BSD-style three-clause terms and additional intellectual-property
disclaimer. Its license body matches the [fixed upstream LICENSE](https://raw.githubusercontent.com/Reference-LAPACK/lapack/v3.12.1/LICENSE)
byte-for-byte: SHA-256
`978539245c405775bf347b1256c36df4daf8b69a64b099e94b1d53742201621e`.
The 1992-2023/2000-2023/2006-2023 copyrights and literal `$COPYRIGHT$` / `$HEADER$`
markers are in that upstream text and are retained. Translating the algorithms
to Pure Swift does not remove upstream rights or replace their notice with MIT.

The current working tree has removed `Sources/CoreSpiceBSIM3`,
`Sources/CoreSpiceBSIM4`, `Sources/CoreSpiceBSIM45`,
`Sources/CoreSpiceBSIM45Enclosure`, `Sources/CoreSpiceCompactModels`, their
dedicated test targets and `tools/bsim45`. Those retired native-model notices are
distinct from the retained LAPACK-derived numerical-code notice. The ECL string
in the external CMG qualification script validates an external model's license
and is retained. Absence of a header alone does not establish ownership of other
code.

The earlier proposals to obtain permission for combining retained vintage
no-charge code with GPL code are no longer needed for a distribution from which
that code and its derived artifacts have been removed. No legacy implementation
needs to be hidden behind IPC or another ABI. This conclusion does not grant
rights to external model sources, generated libraries or older copies.

## Source and binary distribution obligations

| Material distributed | Obligation |
|---|---|
| Original CoreSpice files | Retain their MIT copyright and permission notice |
| Combined product containing GPL-covered swift-osdi code | Comply with GPLv3 for the combination, preserving component notices and providing applicable license and Corresponding Source material, including required build/control files and actual dependency sources |
| Copied `tools/OSDIDCVerification/osdi_0_4.h` | Retain the upstream license and attribution even in a source-only archive; see [local GPL text](../ThirdParty/OpenVAF-Reloaded/LICENSE), [NOTICE](../ThirdParty/OpenVAF-Reloaded/NOTICE) and [exact provenance](../ThirdParty/OpenVAF-Reloaded/Source.json) |
| Translated Reference-LAPACK numerical code | Source redistribution retains copyright, conditions and disclaimers; binary redistribution reproduces them in accompanying material. Observe non-endorsement and retain the full [component notice](../Sources/CoreSpiceAnalysis/GeneralizedSchur/THIRD_PARTY_NOTICES.txt), including its additional IP disclaimer |
| Other incorporated dependency code | Retain the licenses/notices required by its actual source and linked contents |

The copied ABI header is unchanged from OpenVAF/OpenVAF-Reloaded commit
`fdf2522b70f42793f64b1c72f0195c96dea0cc19`, SHA-256
`0f3eeb9ef3c9f0bea9b3c59f34c632555e2367f6e28722e219d8c3f1d655a16f`.
The locally retained upstream license is copied verbatim from swift-osdi and has
SHA-256 `0a6210390a8ad42c031d42c911faf9495873b1dead64fe0edd350d99587850ce`.
Neither the header nor upstream-derived compiler patches are unilaterally
relicensed. Keeping original MIT file notices is compatible with conveying the
combination under the applicable GPL conditions; it is not an MIT-only binary
grant. Package.resolved identifies revisions but does not substitute for licenses
or Corresponding Source. [GPLv3 sections 4-6 and 10](https://www.gnu.org/licenses/gpl)
define the relevant source/object conveyance and recipient-rights conditions.

## Retired code, history and the release snapshot

Deletion from the working tree does not erase copyright or the terms governing
past commits, preservation archives or old binaries. A repository containing old
history is distinct from a post-removal source archive. If historical material
is conveyed, its original notices and conditions still apply; there is no
retroactive MIT or GPL relicensing of University code.

The new source distribution must be made from the committed post-removal tree,
with its contents inspected. Local `.verification` preservation archives,
`.build` output, retired standalone implementations and Git history must not be
silently included as though they were that source snapshot. Binary distribution
requires a fresh post-removal build and an inventory of the actual linked and
bundled contents; old objects or executables are not evidence of removal. No
history rewrite, archive deletion or binary publication is authorized by this
licensing document.

## External models and tools

Official model source, include files, generated OSDI libraries and foundry/PDK
data remain separately licensed artifacts. Removing the native University
implementation does not make their use or distribution rights unnecessary.
Record the exact source/model/compiler identities, applicable licenses and
required attribution for any distributed artifact; do not describe every model
as freely redistributable.

OpenVAF/OpenVAF-Reloaded and upstream-derived compiler patch material retain their
GPL terms. A compiler's license does not by itself settle the license of its
output; inspect any protected material incorporated into the actual artifact.
Separately identified compiler support material keeps its own attribution terms.
The optional external precision worker and any shipped GMP/MPFR libraries have
version-specific obligations. OSDIContracts/OSDIRuntime do not themselves link
the worker's GMP/MPFR targets. Each shipped worker/compiler/model package needs
its own accurate license and source inventory.

See [third-party notices](../THIRD_PARTY_NOTICES.md), the
[GNU GPL text](https://www.gnu.org/licenses/gpl), and
[GNU output-license guidance](https://www.gnu.org/licenses/gpl-faq.en.html#WhatCaseIsOutputGPL).
The [University agreement](https://www.bsim.berkeley.edu/agreement-for-bsim-use/)
remains relevant to historical or separately supplied materials that use it,
not a license automatically imposed on every modern model.
