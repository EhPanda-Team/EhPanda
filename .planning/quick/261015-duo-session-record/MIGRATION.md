---
type: integration-record
status: validating
recorded: 2026-10-15
---

# Worktree and commit migration

> **Image evidence availability:** Image files were removed from this repository history at the owner's request. Screenshot descriptions, filenames and earlier visual checks below are historical records, not currently available image evidence. Written findings, measurements and source artifacts remain; visual review requires fresh captures.

Owner authorized local replay onto `feature/gsd-phase-17`, SHA correction, a new worktree/branch,
and removal of the old checkout/branch. No push or PR.

- Integration base: `61b0d9d310b4e3b63212e194285f4f9a6a245ae2` (Phase 17).
- New branch: `agent/iphone-duo-support`.
- New worktree: `$HOME/.codex/worktrees/iphone-duo-support/EhPanda`.
- Old branch: `claude/iphone-duo-support-c0b23d`.
- Old worktree: `$HOME/Fork/EhPanda/.claude/worktrees/iphone-duo-support-c0b23d`.
- Original implementation tip: `5c9ecc8e7b314621ee5833c45bd38efe7c0b2530`.
- Original documentation recovery: `a76fa2867`.

## Rewritten implementation commits

Operational references in this session record point to the new IDs. Historical test claims
remain evidence from the original trees; the mapping preserves that distinction.

| Original tested source | Replayed implementation |
|---|---|
| `fee44887785a37ceb019daed1cbf4ef7c324e35f` | `f810722f079d0c80b6bbda340e9d75caa100c4d3` |
| `04e61ee4ec08ca5d836c4d800440755d94762c64` | `36c38fdea54e7cf112ada140d03f9459909cd4c0` |
| `bcdb00220d410425d0d64e0e4006e2a66dde744d` | `2be928b78470a0e5dd9143daac151cb2e850e189` |
| `9f572d03d516de59e5cc759764751438faf871a1` | `71cb454fe6e44b9bf69cc46776686ae00b26308f` |
| `3b8ad8cec2d682a8e3bf5dd293de861aba8a3397` | `4d81131e4a49f6399fcca21575f5be3aff2b2293` |
| `ab671eb4afa3b5a77b7ee32728a9481dfd9ad449` | `ba8b6a106fac38899352286c76f9fa9f8fdd5705` |
| `899bd820a3e7767762fd64607ecd9d94330fd97d` | `647001f6da2265ed2327e9afdff049de8998013f` |
| `29971da6e8053e890d9dcb00397a34e6cb7a0202` | `ef28217e2dd2b047bf191b0ed04c782f91a16721` |
| `433aa031f9272f34dca18ab872f0c1a22b5afc0a` | `65d133c7df219f1d4ec7d39fc4bad3e93b07786a` |
| `9d0fa8e7e9426934294c868267e6979f0d2ec307` | `999057ff9074ce3447d004cef9834a20e2addd5d` |
| `d6f5fa54cc6f063527c4c69ea4b396a42b4ec2a5` | `bf8ec061755008b8ebe17815632ffe6bf7717de5` |
| `5973b8013f041b7b745d44ffa63f50dc0b4eaaa0` | `1dc71b132c3fc1152d0bcc50daedb27cbcecb3c5` |
| `a6210b8280106ac82738a2c2bab7a4c304256358` | `bff5b0d8ca577434d12e0d689c406f230cd7c90f` |
| `8fb9490fb13dc89aa6de6dac1534366e513c7aee` | `2eb2b97b5f2afd2b0fcf157bf0733c068dd0b9fb` |
| `4ae474d93b73d327e5cd91825db42ed895caa33d` | `eb7c29ab70d6b9926d18ae7379a70247cb8bf86c` |
| `8de27c700ed48d52be7e289b9ba6d18e439ee903` | `3ee6f53dbe64cd3fc9358a64bfd3f3581924616e` |
| `f221c6e6a09a8484aa7aebba69df4e3489225763` | `e0c578e222ecb287eb6e3b0488b61bd4bd2630c5` |
| `c58ddb0f55ee4ffa2525e7c427b06904e1700e47` | `780b121d9d0a2c98e3eba6cd1626224d36b5b50d` |
| `647c5d7ba120e1b203bce4e44b5e30f40c1e4bad` | `18391dda95762eaa8578eb9fff3aa65cd49530f1` |
| `7f14dd15462b08d108c2d1853ef8ac36eb2c84ea` | `cbdc3b2cf4685ba5205362076fb081186e0ed2fc` |
| `5c9ecc8e7b314621ee5833c45bd38efe7c0b2530` | `c7abd101776ed60b5709840e8b97a47bdd2f6698` |

## Integration handling

Import conflicts retained Phase 17 Swift 6.4 explicit/public module imports while removing obsolete
DeviceClient dependencies. Home extraction retained the split-aware hierarchy and the modern
scroll-indicator modifier. Newer Phase 17 Live Text and capture integration remain present.

## Evidence and preview preservation

Useful ignored `.build` evidence was copied to `$HOME/Fork/EhPanda/.build/duo-session-20261014-15/`.
Derived build/index/module/dependency caches were excluded; diagnostic logs/results and review
artifacts were retained. The preview now serves the preserved `wide-screen-proposals` directory
at the unchanged `http://127.0.0.1:55920/index.html`; page and screenshot HTTP 200 checks passed.

## Integrated build review

The FeatureTests and UITests generic arm64 simulator builds passed without compiler/lint warnings
(`.build/integration/build-feature-10.log`, 16.006 s; `build-ui.log`, 10.265 s). Strict SwiftLint
passed all 79 changed Swift files. The compatibility edits after replay are import-only in 17 files,
required by Phase 17 InternalImportsByDefault/MemberImportVisibility. Earlier compiler failures
are retained in the numbered build logs; no rule or diagnostic was suppressed.

The preserved original history bundle `source-history.bundle` passed `git bundle verify`.
A checksum-based dry-run comparison found no missing/changed archived evidence (excluding
rebuildable caches and the intentionally relocated preview server PID/log).

## Remaining steps

Execute simulator regressions when the existing test slot is free or parallel execution is approved;
then record results, fast-forward the target while preserving
its unrelated staged/unstaged work, and remove the old worktree/branch only after preservation.
The primary checkout is concurrently active; its branch must never move behind its index.
