---
phase: 261130-epk-find-and-process-the-pal-adp-from-the-ve
plan: 01
status: complete
subsystem: infra
tags: [github-actions, app-store-connect, altstore-pal, python]
provides:
  - "Publish AltStore PAL dispatched with the version; ProcessADP (app-marketplace) reads the ADP ID and asks AltStore to process it; the keyless Publish job takes its outputs"
  - "asc.py adp-id (17th ALLOWED entry), AscError.status, a 404 or data: null read as not accepted"
  - "pal_publish.py process (POST /adps, no token); ALTSTORE_API_URL accepted only on a loopback host"
affects: [publish-pal.yml, marketplace-upload.yml, DIST-18-03, 20-COVERAGE.md]
actuals:
  tasks: 3 of 3 committed
  commits: 3
key-files:
  modified:
    - actions-tool/asc.py
    - actions-tool/tests/test_asc.py
    - actions-tool/pal_publish.py
    - actions-tool/tests/test_pal_publish.py
    - .github/workflows/publish-pal.yml
    - .github/workflows/marketplace-upload.yml
    - actions-tool/marketplace-signing.sh
    - actions-tool/tests/test_workflows.py
    - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-08-SUBMISSION.md
    - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-COVERAGE.md
    - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-CONTEXT.md
    - .planning/REQUIREMENTS.md
requirements-completed: [DIST-18-03]
plan_head_before: f1c38e55d23ad98a51b09888c701aa4aa363aad9
commits:
  - "f7ee0c440 ci: find the PAL ADP from the version"
  - "58cef0c70 ci: guard the PAL ADP read and AltStore host"
  - "e8da200f2 docs(20): record the ADP lookup from the version"
---

# Quick 261130-epk: find and process the PAL ADP from the version

## Accomplishments

- Task 1 (`f7ee0c440`, signed G, both dates +08:00): `asc.py adp-id`, `pal_publish.py process`, the two-job
  `publish-pal.yml` (ProcessADP in `app-marketplace`, then the keyless Publish with `needs: ProcessADP`), the
  statement changes in `marketplace-upload.yml` and `marketplace-signing.sh`, and the rewritten `PublishWorkflowTests`.
- Task 2 (`58cef0c70`, signed G, both dates +08:00): `AscError.status`, a 404 on the ADP read reported as "not
  accepted", every other refusal named by status, and AltStore's address fixed unless it is a loopback fake. Tests
  were written first and seen failing (6 pal_publish, 3 asc), then passed.
- Task 3 (`e8da200f2`, signed G, both dates +08:00): the 20-08 amendment, the coverage Amended line and both rows
  INTEGRATE, the REQUIREMENTS amendment and footer, and both 20-CONTEXT amendments.

## Verification

- Task 1 verify: `python3 -m unittest discover -s actions-tool/tests` ran 439 tests, OK (420 at HEAD);
  `test_snapshot_gate.py` 47 OK; actionlint exit 0 on both workflows; `/usr/bin/python3` (3.9) runs `asc.py adp-id
  --help` and `pal_publish.py process --help` with exit 0; the Ruby shape check exit 0; `len(asc.ALLOWED)` is 17;
  "collaborator shares" and "with the ADP ID" counts are 0.
- Task 2 verify: 442 tests OK; the `AscError` status check and the `api_url`/`LOCAL_HOSTS` check both exit 0.
- Task 3 verify passed: the 20-08 amendment, the coverage Amended line, both INTEGRATE rows,
  the REQUIREMENTS amendment and both 20-CONTEXT amendments are present; the api-coverage gate reports
  `passed: true`, counts surface 35, integrate 25, optout 10; DIST-18-03 is still ticked and its traceability row
  still says Complete.
- `git diff f38984edb` on deploy.yml and deploy-beta.yml is empty; `marketplace-upload.yml` changes only header comment
  lines and the two `echo` sentences.

## Deviations

1. **Task 3 footer.** The executor stopped before the REQUIREMENTS footer because the plan's line uses the em dash
   every footer line in that file uses, against a stricter rule it was given. The orchestrator kept the file's own
   footer form (the plan bans the em dash only outside `.planning/`), wrote both footer lines as planned, ran the
   Task 3 verify (passed) and committed `e8da200f2`.
2. **Test environment.** In the agent shell's default PATH, `python3` is `/usr/bin/python3` (LibreSSL 2.8.3), and
   three `CertificateFailureTests` fail there at HEAD too, so the cause is the environment, not this change. All runs
   above used the PATH the task gave (mise's Python 3.10 first), where all tests pass.
3. **Wrapping.** Messages the plan calls "one f-string" are split across lines as adjacent f-string literals (which
   Python joins into one string) to keep lines within 120 columns, as the rest of `asc.py` does. The adp-id tests use
   two small helpers (`adp_routes`, `run_adp_id`) and two class constants for the routes. The tests are the ones the
   plan lists.

## Next

- The live check is still open: whether the owner's App Manager user may read the ADP shows up in the first real
  run's call record.
