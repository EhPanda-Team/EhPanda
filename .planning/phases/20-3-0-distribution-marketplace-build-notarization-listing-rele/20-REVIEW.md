---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
reviewed: 2026-11-30T00:00:00Z
depth: standard
iteration: 7
files_reviewed: 14
files_reviewed_list:
  - .github/workflows/deploy.yml
  - .github/workflows/deploy-beta.yml
  - .github/workflows/marketplace-upload.yml
  - .github/workflows/publish-pal.yml
  - actions-tool/release-tag.sh
  - actions-tool/marketplace-signing.sh
  - actions-tool/asc.py
  - actions-tool/pal_publish.py
  - actions-tool/tests/test_release_tag.py
  - actions-tool/tests/test_workflows.py
  - actions-tool/tests/test_asc.py
  - actions-tool/tests/test_pal_publish.py
  - AppPackage/Sources/AppFeature/FirstLaunch/AnalyticsChoiceView.swift
  - AltStoreBeta.json
findings:
  critical: 0
  warning: 0
  info: 0
  total: 0
  necessity: 0
status: clean
---

# Phase 20: Code Review Report (iteration 7)

**Reviewed:** 2026-11-30
**Depth:** standard
**Files Reviewed:** 14
**Status:** clean

## Summary

Iteration 6 closed the review at `e59a18f76`. This iteration covers what the phase changed after it: the ADP lookup
from the version (quick 261130-epk: `e7d170eea`, `9ce766497`), the consent crash-report sentence (`80eac0204`), the
`Reducer` suffix rename (`4d0b465c0`, `1c72fd592`) and plan 20-15 (`e860c5f2c`, `c8933c616`, `8e41239ae`) with the
3.1.0 beta link (`de96f4e4a`). The scope came from `git diff e59a18f76..HEAD` over non-planning files, because the
SUMMARY file lists of those later changes are spread over a plan and a quick task.

The reviewer is the verifying agent itself, working inline because no subagent could be spawned. I changed no source file.

What I checked, and found correct:

- **`release-tag.sh`.** Read the script whole and ran it against the real remote (read-only `git ls-remote`): `beta
  3.1.0` on the beta's commit prints `3.1.0-beta.1`, on another commit `3.1.0-beta.2`; `release 3.1.0` reports the tag
  free; `release 3.0.0` on another commit fails with the "never moved" message and exit 1; `verify` fails for a tag that
  is not on origin. Diagnostics go to stderr, so the beta step's `$(...)` capture holds only the tag. The multi-line
  version check in the workflows cannot pass two versions, because bash `=~` anchors against the whole string. The
  script has no command that writes a tag.
- **`deploy.yml` and `deploy-beta.yml`.** The tag lookup runs before the archive; `Validate data` ties the project's
  version to the built one; the release step carries `target_commitish: ${{ github.sha }}`; `verify` runs before the
  sources name the release's files; the commit step is add, commit and push only. The PAL job is called from the same
  `github.sha`, so the tag, the IPA and the PAL build name one commit. `FORBIDDEN` in `test_workflows.py` was widened
  (any `refs/tags` push, any `gh api` on `refs/tags`), not narrowed; its self-test covers the new shapes. The removed
  tests describe the removed tag move and the removed `adp_id` input only.
- **`publish-pal.yml`, `asc.py`, `pal_publish.py`.** `ProcessADP` is the only job in the `app-marketplace`
  environment and the only one that names the key; the key is written, read once, removed under `if: always()`, and only
  then are the record uploaded and AltStore called. `Publish` names only `DEPLOY_KEY` and the repository variable. The
  version reaches the shell through `env` and is checked before the key is written. `adp_id` prints only a bare UUID;
  a 404 or `data: null` stops as "not accepted"; the one new allow-list entry (17 in all) is matched with `fullmatch`.
  `ALTSTORE_API_URL` is refused unless it names a loopback host.
- **`AnalyticsChoiceView.swift`.** The crash-report sentence is last, is left out when the build has no DSN, and has all
  six locales; `FirstLaunchGateTests` covers both cases.
- **Reducer rename.** A rename and a symbol replacement only; the diff adds no capture, automation or launch-argument
  line, and no project, config or plist file changed since the Release scan.
- **Runs.** `actions-tool` 475 tests OK; `Scripts/visual` OK; `actionlint` on the four workflows clean; `shellcheck`
  on `release-tag.sh` clean; `plutil -lint` on the privacy manifest OK; strict SwiftLint 0 violations over the 1009
  tracked Swift files.

No finding.

---

_Reviewed: 2026-11-30_
_Reviewer: Claude (gsd-code-reviewer, run inline)_
_Depth: standard_
