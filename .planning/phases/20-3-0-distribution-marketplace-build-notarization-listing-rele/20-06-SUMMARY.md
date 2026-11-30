---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
plan: "06"
subsystem: infra
tags: [app-store-connect, altstore-pal, signing, github-environment, app-privacy]

requires:
  - phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
    provides: "20-04's marketplace workflow and the secret names in its header (now marketplace-upload.yml)"
provides:
  - "20-06-ACCOUNT.md: the account and environment record, with no secret value"
  - "A confirmed App Store Connect App Privacy declaration matching App/PrivacyInfo.xcprivacy (four types)"
  - "The protected app-marketplace environment, checked live by name on 2026-11-28"
affects: [marketplace-upload.yml, the AltStore PAL notarization submission, 3.1.0 release]

actuals:
  tokens: 6000
  tasks: 3
  commits: 6

tech-stack:
  added: []
  patterns: ["account steps done outside the agent are recorded from read-only evidence (Helm, gh names-only, owner screenshots)"]

key-files:
  created:
    - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-06-ACCOUNT.md
  modified: []

key-decisions:
  - "Bundle IDs app.ehpanda.store and app.ehpanda.store.ShareExtension (owner decision 2026-11-13), not the plan's .marketplace"
  - "Environment app-marketplace (owner decision 2026-11-22), not pal-notarization; APP_STORE_CONNECT_KEY_ROLE removed (2026-11-25)"
  - "CI uses the owner's individual App Store Connect key; APP_STORE_CONNECT_ISSUER_ID removed (owner decisions 2026-11-26)"
  - "App Privacy declares four types, Crash Data (App Functionality) included, to match the manifest (owner, 2026-11-29)"
  - "PAL developerName stays EhPanda Team (D-24); the template was not changed"

patterns-established: []

requirements-completed: [DIST-18-03, DIST-18-02]

coverage:
  - id: D1
    description: "Account record: bundle IDs, app record and Apple ID 6832942312, signing secrets, agreements and marketplace, age rating, developerName"
    requirement: DIST-18-03
    verification:
      - kind: manual_procedural
        ref: "helm-asc apps 6832942312 --agent; helm-asc apps 6832942312 age-rating --agent (read only, 2026-11-25)"
        status: pass
    human_judgment: false
  - id: D2
    description: "App Privacy answers in App Store Connect match App/PrivacyInfo.xcprivacy"
    requirement: DIST-18-03
    verification:
      - kind: manual_procedural
        ref: "owner's screenshot of the published App Privacy page, 2026-11-29"
        status: pass
    human_judgment: true
    rationale: "The public App Store Connect API does not serve the App Privacy answers; only the account holder's page shows them."
  - id: D3
    description: "app-marketplace environment: required reviewer and the seven secrets marketplace-upload.yml uses"
    requirement: DIST-18-02
    verification:
      - kind: other
        ref: "gh api repos/EhPanda-Team/EhPanda/environments/app-marketplace(/secrets), names only, 2026-11-28"
        status: pass
    human_judgment: false

duration: across 2026-11-22 to 2026-11-29 (owner and collaborator steps)
completed: 2026-11-29
status: complete
---

# Phase 20 Plan 06: Account and Environment Summary

**The collaborator's App Store Connect account and the protected `app-marketplace` environment are ready for the notarization submission, and the published App Privacy answers match the app's privacy manifest.**

## Performance

- **Duration:** spread over 2026-11-22 to 2026-11-29, paced by owner and collaborator steps
- **Completed:** 2026-11-29
- **Tasks:** 3 of 3
- **Files:** 1 created (`20-06-ACCOUNT.md`)

## Accomplishments

- Task 1: the app record (Apple ID 6832942312, bundle ID `app.ehpanda.store`), the distribution certificate and both App Store profiles are recorded. The profiles and the individual API key are proven by the CI uploads of builds 164 and 169.
- Task 2: the DPLA and the AltStore PAL marketplace are implied by Apple's acceptance of build 163 and AltStore's processing of its ADP. The age rating was read through Helm. The App Privacy answers were published by the owner on 2026-11-29: four unlinked, non-tracking types, matching the manifest. `developerName` stays "EhPanda Team" (D-24).
- Task 3: the `app-marketplace` environment has the owner as required reviewer and exactly the seven secrets `marketplace-upload.yml` reads (checked by name on 2026-11-28). No secret value was read or written.

## Task Commits

1. `b3dd5bfbb` docs(20-06): record the app, signing and key
2. `d425bc632` docs(20-06): record the agreements and privacy
3. `0366a6f01` docs(20-06): record the environment check
4. `3b6b8f403` docs(20-06): drop account bookkeeping criteria (owner amendment)
5. `d352f22fd` docs(20-06): record the 11-28 environment check
6. `8ee2a7c6b` docs(20-06): record the App Privacy answers

## Deviations from Plan

The plan's amendments (owner decisions 2026-11-13 to 2026-11-26) replace its bundle IDs, environment name, key type and variable list; the record follows the amended values. App Privacy declares four types rather than the plan's three, because the manifest gained Crash Data in `de50f87c3`; the amended plan text already required matching the manifest. Trader status and the countries are not readable through Helm and are recorded as done outside the agent, not checked.

## Issues Encountered

None in this plan. Separately recorded in STATE.md: the first release-path run (46245014319, build 169) failed at `submit` with 409 `ENTITY_STATE_INVALID`. That run predates the App Privacy publication, so the next submission shows whether that was the cause.

## Self-Check: PASSED

- `20-06-ACCOUNT.md` exists and holds the bundle IDs and every Task 2 item (DPLA, AltStore, trader, age rating, App Privacy, countries, developerName).
- `actions-tool` unit tests: OK.
- Commits above are ancestors of HEAD.
