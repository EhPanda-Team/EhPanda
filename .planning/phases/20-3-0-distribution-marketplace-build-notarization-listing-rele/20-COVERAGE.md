# API Coverage — Phase 20 distribution services

> Full coverage by default. Opt-outs are explicit, reasoned decisions.

**Services:** the App Store Connect API (OpenAPI 4.6, `https://api.appstoreconnect.apple.com`), AltStore's ADP API
(`https://api.altstore.io`) and GitHub Releases (through `gh`).
**Surface enumerated from:** the code as it stands on `develop` (2026-11-30): `actions-tool/asc.py` and its
`ALLOWED` list, `actions-tool/pal_publish.py`, `.github/workflows/marketplace-upload.yml` and
`.github/workflows/publish-pal.yml`; decisions from `20-CONTEXT.md` (D-02, D-07, D-11, D-21, D-26) and the dated
owner decisions recorded in `20-08-SUBMISSION.md` (2026-11-21, 2026-11-25, 2026-11-26).
**Written:** 2026-11-30, at `/gsd-verify-work 20`, because the `api-coverage.verify-pre` gate found no matrix.
**Amended:** 2026-11-30, quick 261130-epk (owner decisions): rows 23 and 31 became INTEGRATE.

The matrix validator reads one header row per file, so the three services share one table. Group boundaries, by row:

- Rows 1–2: App Store Connect authentication
- Rows 3–10: builds and the Build Upload API
- Rows 11–16: App Store versions and What's New
- Rows 17–22: review submissions
- Row 23: reading a version's ADP
- Rows 24–28: App Store Connect surface left to the collaborator
- Rows 29–31: AltStore's ADP API
- Rows 32–35: GitHub Releases

| capability | decision | reason |
|---|---|---|
| ASC: individual API key token (ES256, `sub: user`) | INTEGRATE | 18-minute lifetime, refreshed after 15 minutes (owner decision 2026-11-26, quick 261126-dkv). |
| ASC: token for a team API key (`iss` = issuer ID) | OPT-OUT | Owner decision 2026-11-26 (quick 261126-dkv): the pipeline uses the owner's individual key, so no team key or issuer ID is configured. |
| ASC: list builds by app, version and build number (`GET /v1/builds`) | INTEGRATE |  |
| ASC: build processing state (`processingState` on `GET /v1/builds`) | INTEGRATE |  |
| ASC: create a build upload (`POST /v1/buildUploads`) | INTEGRATE |  |
| ASC: create a build upload file (`POST /v1/buildUploadFiles`) | INTEGRATE |  |
| ASC: send the parts to the storage URLs the upload operations give | INTEGRATE |  |
| ASC: mark a build upload file uploaded with MD5 checksums | INTEGRATE | `PATCH /v1/buildUploadFiles/{id}`. |
| ASC: build upload state (`GET /v1/buildUploads/{id}`) | INTEGRATE |  |
| ASC: TestFlight (beta groups, testers, beta build details, beta review) | OPT-OUT | D-02 and D-11: the marketplace build is listed on AltStore PAL only, and the beta is its own AltStore build, so no build goes to TestFlight. |
| ASC: list an app's iOS versions by version string | INTEGRATE | `GET /v1/apps/{id}/appStoreVersions`. |
| ASC: create a Notarization version with manual release | INTEGRATE | `POST /v1/appStoreVersions`, `reviewType: NOTARIZATION`, `releaseType: MANUAL`. |
| ASC: change an existing version's attributes (`PATCH /v1/appStoreVersions/{id}`) | OPT-OUT | `ensure-version` refuses a version with another review type instead of changing it; fixing or removing it is an App Store Connect action for the collaborator (D-07). |
| ASC: list a version's localizations | INTEGRATE | `GET /v1/appStoreVersions/{id}/appStoreVersionLocalizations`. |
| ASC: write What's New for each localization | INTEGRATE | `PATCH /v1/appStoreVersionLocalizations/{id}`, `whatsNew` only. Owner decision 2026-11-26: each localization takes its language's section of `ReleaseNotes/<version>.md`, with no fallback. |
| ASC: attach the build to the version | INTEGRATE | `PATCH /v1/appStoreVersions/{id}/relationships/build`. |
| ASC: list open and busy review submissions (`GET /v1/reviewSubmissions`) | INTEGRATE |  |
| ASC: create a review submission (`POST /v1/reviewSubmissions`) | INTEGRATE |  |
| ASC: read a review submission and its items | INTEGRATE | `GET /v1/reviewSubmissions/{id}` and `/items`. |
| ASC: add the version to the submission (`POST /v1/reviewSubmissionItems`) | INTEGRATE |  |
| ASC: submit for notarization | INTEGRATE | `PATCH /v1/reviewSubmissions/{id}`, `submitted: true`. Owner decision 2026-11-26: the release path submits again (`submit: true`), reversing the upload-only split of 2026-11-21. |
| ASC: cancel a submission or remove an item from it | OPT-OUT | `submit` refuses a busy or mixed submission rather than changing it; the owner resolves it by hand in App Store Connect (owner decision 2026-11-30). |
| ASC: read a version's ADP (`.../alternativeDistributionPackage`) | INTEGRATE | `asc.py adp-id`, run by `publish-pal.yml`'s ProcessADP job with the version (owner decision 2026-11-30, quick 261130-epk); a 404 or `data: null` means Apple has not accepted it yet. |
| ASC: create an ADP (`POST /v1/alternativeDistributionPackages`) | OPT-OUT | Apple creates the ADP for a notarized version; a create would be an account action outside D-07. |
| ASC: marketplace registration, alternative distribution keys and domains | OPT-OUT | D-21 and D-07: adding AltStore PAL as a marketplace needs the Account Holder or an Admin in the web UI, and stays with the collaborator. |
| ASC: apps, bundle IDs, certificates, profiles, users and API keys | OPT-OUT | The owner does these by hand (owner decision 2026-11-30); an individual key cannot call the provisioning endpoints (Apple), and `asc.py` refuses them. |
| ASC: version metadata besides What's New, and screenshots | OPT-OUT | The owner enters these by hand in App Store Connect (owner decision 2026-11-30); the AltStore listing copy lives in the PAL source. |
| ASC: release requests, phased release, pricing, age rating, privacy | OPT-OUT | A notarized PAL build reaches users through AltStore with the ADP (D-02), not through an App Store release; the app record's settings are the collaborator's (D-07). |
| AltStore: ADP status until it has a `downloadURL` (`GET /adps/{id}`) | INTEGRATE |  |
| AltStore: download the ADP from that `downloadURL` | INTEGRATE |  |
| AltStore: ask AltStore to process an ADP (`POST /adps`) | INTEGRATE | `pal_publish.py process`, run by ProcessADP after the ADP read, with no token (owner decision 2026-11-30, quick 261130-epk); harmless when AltStore has processed it (Research §5). |
| GitHub: find the release tagged with the version | INTEGRATE | `gh api repos/{repo}/releases/tags/{version}`. |
| GitHub: upload the ADP files as release assets (`gh release upload`) | INTEGRATE |  |
| GitHub: download the uploaded assets again to compare hashes | INTEGRATE | `gh release download`. |
| GitHub: create a release | OPT-OUT | D-26: the Classic release exists first; `pal_publish.py` only finds the release and never creates one. |

## Outside this matrix

- **Sentry dSYM upload** (`actions-tool/upload-dsyms.sh`, called by `marketplace-upload.yml`): added by quick task
  261123-3wz (`dfc70f707`), not by a Phase 20 plan.
- **Telegram notice** in `deploy.yml`: there since 2021 (`c2d653ba9`), not part of this phase.
