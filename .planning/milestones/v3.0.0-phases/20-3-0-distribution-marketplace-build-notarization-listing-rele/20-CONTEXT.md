# Phase 20: 3.0 Distribution: Marketplace Build, Notarization, Listing & Release Checks - Context

**Gathered:** 2026-11-09 (discussion refresh; owner decisions first recorded 2026-11-05 during the Phase 18 discussion)
**Status:** Discussion done. No owner question is open: OQ-1 (the marketplace build's primary icon) was resolved
on 2026-11-09 by a product lead decision (D-22). Research questions OQ-C, OQ-D and OQ-G were answered by product lead
decision (D-23 to D-25). Owner decision set the channel order (D-26): GitHub and AltStore Classic first, then the
AltStore PAL submission.
**Branch:** `feature/gsd-phase-20`, from `3ca34f2be` (the `feature/gsd-phase-19` tip), in parallel with Phase 19
(D-13).

<domain>
## Phase Boundary

This phase makes 3.0 distributable on the GitHub, AltStore Classic and SideStore channels and on AltStore PAL. It
covers:

- the marketplace build flavor (DIST-18-01, flavor part) and the remaining release mechanics fixes (REL-18-01);
- the PAL source JSON (DIST-18-02);
- the notarization pipeline through the collaborator's App Store Connect account (DIST-18-03);
- the website dependencies: privacy policy, support page, the published contact link (UGC-18-01, contact part; *the contact link and support page are dropped, 2026-11-11, owner decision, see D-05*) and
  the PAL source's public URL;
- the real-device checks (DEV-18-01);
- the PAL listing assets and store screenshots built from Phase 19's approved reference set (*amended 2026-11-30, D-39*)
  (MKT-18-01 remaining part, CAP-17-05, from 17-22), and the release's reliance on Phase 19's screenshot check;
  *Amended 2026-11-30 (Phase 19 D-39; owner decision):* the screenshots are captured at App Store Connect sizes through
  Phase 17's capture harness and kept in `ehpanda-assets`; the release no longer relies on a Phase 19 screenshot check,
  which does not exist; the capture stays Phase 20 work;
- the analytics revision (ANALYTICS-02);
- last, the Release isolation scan on the final build.

**Not here:** in-app features (Phases 18 and 18.1) and the screenshot check itself (Phase 19). Tag creation and
release order are in no phase (D-03), apart from the one ordering the owner has set: Classic before PAL (D-26).

**Already landed before this discussion** (on `feature/gsd-phase-18`, merged in `dd827f671` and `ec9f2fd4d`, so on
this branch): one IPA per channel with the `EhPandaDistributionChannel` stamp, the distribution channel in the install
signal, the beta flavor and its source, `SideStore.json`'s template, per-language release notes files, the website
copy in the sources and the seven decorated iPhone screenshots (D-11, D-12, D-15 to D-17). Phase 20 builds on them and
does not redo them.

</domain>

<decisions>
## Implementation Decisions

### Owner decisions recorded 2026-11-05 (kept; amendments marked)

- **D-01 [informational]:** Three phases, with all waiting on outside parties in this one: the App Store Connect collaborator, the
  website and Apple (owner decision).
- **D-02:** **The marketplace build has the same features as the GitHub IPA and is listed on AltStore PAL only**
  (owner decision). Something is hidden only if Apple objects. The ADP pipeline stays generic, so other marketplaces
  can be added later (prep L2; owner decision).
- **D-03:** **"Tagging is not your business"** (owner decision). No tag-style decision, no plan to remove or rename
  the existing `3.0.0` tag, no tag creation and no release-order planning. Prep L22 and L23 and GA-7 are dropped. The
  AltStore download URL must still resolve to the release's actual asset.
  *Amended 2026-11-09:* answered by D-19; for Classic, SideStore and the beta it is already true in the workflows.
  *Amended by D-27:* the workflows' tag naming and placement are now set (UAT test 3); existing tags stay as they are.
- **D-04:** **Store screenshots** are the website screenshots plus extra decorations (owner decision). An AltStore
  listing can use only non-adult pictures (the compliance advisor, guideline 2.3.8). These are the AltStore promotional
  images moved from Phase 17 (17-22). The listing icon is all-ages (prep L28), and no "Apple-approved" wording
  appears anywhere (prep L8).
  *Partly superseded 2026-11-09:*
  - The Classic and SideStore screenshots are done (D-17). The designer no longer makes them: the
    owner stopped that (owner decision) and had an outside designer do the decorated set (owner decision).
  - Still open for the **PAL listing**, all in step (f) and none decided here:
    - **Sizes.** App Store Connect requires at least one iPhone screenshot in the "iPhone with Dynamic Island (medium
      display)" class (1179 x 2556 or 1206 x 2622), with scaled fallbacks from the larger classes, and, because
      EhPanda runs on iPad, at least one iPad 13-inch screenshot (2064 x 2752 or 2048 x 2732). The existing
      1260 x 2736 set is an accepted "Dynamic Island (large display)" size. Whether it alone satisfies the iPhone
      requirement through scaling is confirmed at the first upload. No iPad set exists. The PAL source itself can
      list iPhone screenshots only; any iPad screenshot there needs an explicit width and height.
    - **The all-ages icon:** resolved by D-22: the current icon is kept.
    - **The PAL listing screenshot set:** built from Phase 19's approved reference set (D-14; *amended 2026-11-30, D-39*).
      *Amended 2026-11-30 (Phase 19 D-39; owner decision):* Phase 19 keeps no reference set (its baseline was 1x, 420 by 912
      on the iPhone); the set is captured at store size through Phase 17's capture harness and kept in `ehpanda-assets`.
      Who decorates it and
      which screens it shows are decided at step (f)'s owner checkpoint. Notarization data, screenshots included,
      feeds iOS's install sheet, so App Store Connect's screenshots must also be all-ages. The current Classic
      set's first picture is headed "Over a million adult comics and doujinshi"; whether that wording suits an
      all-ages listing is for the same checkpoint.
- **D-05:** **Published contact link:** there is no in-app contact option for now (the compliance advisor, after the
  owner's question). A published contact link, GitHub Issues on the website, is needed before the AltStore build
  goes to Apple. The webmaster owns the website. The privacy policy and support URLs are website work too (prep L7).
  *Amended 2026-11-11 (owner decision; product lead decision):* The website gets no GitHub Issues link: its existing GitHub link is
  enough, and installation questions are not answered (owner decision; product lead decision). The published contact link
  is out of the 3.0 plan. The App Store Connect Support URL is the GitHub repository page,
  https://github.com/EhPanda-Team/EhPanda; its Issues tab is the contact route, and no website change is needed for it.
  Guideline 1.5 (Developer Information: "Make sure your app and its Support URL include an easy way to contact you") is
  one of the Notarization Review Guidelines; guideline 1.2 (UGC, "published contact information") is not (checked
  2026-11-11 at https://developer.apple.com/app-store/review/guidelines/). The earlier support URL, the website home page
  (owner decision), is replaced.
- **D-06:** **The analytics revision is the last plan before the closing scan** (ANALYTICS-02; owner decision). It adds the signals for every 3.0 flow under the consent levels, within ANALYTICS-01's rules.
  *Amended 2026-11-09:* the install-source part is done. Owner decision replaced the install source with the
  distribution channel. The install signal, sent once at every level (Minimal, Basic and Full), carries
  `App.distributionChannel` (`a4d3680c8`). `altstorePAL` is already on the closed list. So the revision no longer
  waits for a PAL build to exist (D-20). What remains: the signal vocabulary for the 3.0 flows (age wall,
  analytics choice, comment moderation, the native Report form, the marketplace build) and keeping the approved
  level descriptions true (`18-COPY-MINIMAL.md` Revision 7).
- **D-07:** **Apple-service actions** (App IDs, the app record, certificates, API keys, marketplace registration,
  trader status) happen in the collaborator's App Store Connect account. The collaborator does them, or the owner OKs
  them explicitly at the time. Agents never create them on their own (prep L6). Product lead decision restates this
  for Phase 20: anything that touches Apple accounts waits for the owner's OK at that time.
- **D-08:** The real-device checks on owner hardware (prep L43): the iPad Gallery Detail stall on a Release build, and
  continued background downloads on an iPhone.
- **D-09:** The closing gate repeats the Release isolation scan on the final build, which includes the analytics
  revision (prep L41). IN-02 and IN-03 were closed in Phase 18 (18-01).
- **D-10:** The website privacy page is rewritten for the three analytics levels when 3.0 ships, not before (Phase 18
  copy file, "Knock-on for the website").
- **D-11:** **The beta is a separate install** (owner decision). Pre-releases are built as a beta flavor
  with its own bundle IDs, `app.ehpanda.beta` and `app.ehpanda.beta.shareExtension` (`BUNDLE_ID_SUFFIX = .beta`), the
  Home Screen name "EhPanda Beta", the regular icon and its own URL scheme `ehpanda-beta`, all from
  `Config/Beta.xcconfig`, which only `deploy-beta.yml` passes to `xcodebuild`. The workflow publishes one file,
  `EhPanda-Beta.ipa`, stamped `beta` (D-12). The beta's AltStore Classic source is `altstore-beta.json` on `main`,
  created by that workflow from `actions-tool/altstore-beta.template.json` on its first run. It lists only betas newer
  than the latest regular release, and always at least the newest beta. Each beta needs a build number above every
  build in both sources; the workflow fails otherwise.
  *Landed:* `835855e4e`, `55563b12c` (rename to `deploy-beta.yml`, owner decision).
- **D-12:** **One file per channel** (owner decision; the channel in each file name, website owner decision).
  - **The stamp.** The app's Info.plist key `EhPandaDistributionChannel` names the channel, from a closed allow-list:
    `github`, `altstore`, `sidestore`, `altstorePAL`, `beta`, `source`. The committed `App/Info.plist` says `source`,
    so any build no release workflow made says so. The workflows build once, unsigned, and
    `actions-tool/package-channel.sh` copies the app once per channel and overwrites the value in each copy, so the
    copies differ only in the stamp and no channel needs its own build. Only the app is stamped; the share extension
    sends nothing.
  - **The files.** `deploy.yml` publishes `EhPanda-GitHub.ipa`, `EhPanda-AltStore.ipa` and `EhPanda-SideStore.ipa` on
    the GitHub release. `AltStore.json` (repo root, where ehpanda.app/AltStore.json redirects) points at
    `EhPanda-AltStore.ipa`, and the new `SideStore.json` (repo root) at `EhPanda-SideStore.ipa`, each with that
    file's own size and SHA-256. Both are updated by the same filter, `actions-tool/altstore-add-version.jq`, newest
    first with history kept. `SideStore.json` is created by the first 3.0 release from
    `actions-tool/sidestore.template.json` (the same wording, structure and `nsfw: true` as `AltStore.json`, its own
    `identifier`), so it is never written with zero versions. `deploy-beta.yml` publishes `EhPanda-Beta.ipa`
    (D-11).
  - **AltStore PAL** is not built yet. *Amended 2026-11-09:* the PAL build cannot be stamped by `package-channel.sh`.
    The script refuses a signed app, and the PAL build must be signed before it is uploaded to Apple; editing the
    Info.plist after signing would break the signature. So the marketplace flavor sets `altstorePAL` at build time
    (developer defaults below). The script and the unsigned channels stay as they are.
  - **Distribution channel** (owner decision; replaces the install source). The install signal reports the stamp as
    is under the payload key `App.distributionChannel`: `github`, `altstore`, `sidestore`, `altstorePAL`, `beta` or
    `source`. A missing stamp, a value that is not a string, or a string not on the list (compared exactly) reports
    `source`. MarketplaceKit is not used, so `appStore`, `testFlight`, `marketplace:<id>`, `web`, `other` and
    `unknown` are no longer sent; the enum is `DistributionChannel` in AppModels, and the `InstallSourceClient`
    module is gone. Raw values are dashboard values: a channel may be added, never respelled.
  - **SideStore source format.** SideStore reads AltStore sources ("SideStore is fully compatible with AltStore
    Sources", docs.sidestore.io/docs/advanced/app-sources). Checked against the SideStore source at 4f3d18d (Nov 2026):
    an app with `marketplaceID` is rejected as notarized (`SourceError.marketplaceNotSupported`), so none is set;
    `identifier` is read as a group ID and the source's identity is its normalized URL; `marketingVersion` is not read;
    a source with no versions is rejected (`MergeError.noVersions`); a download is checked against the listed bundle
    ID, `size`, `sha256`, `version` and `buildVersion` (`VerifyAppOperation`), and every entitlement and usage
    description in the app must be declared in `appPermissions`; an update is offered when the listed version is
    semantically newer (`InstalledApp.hasUpdate`), where AltStore Classic only compares for equality.
  - *Landed:* `fae801eef` (one IPA per channel), `9c77cff41` (stamp key name, owner decision), `a4d3680c8` (channel in
    the install signal), `5e8b1a4ed` (share extension keeps its name, owner decision).

### New decisions since 2026-11-05

- **D-13:** **Phase 20 runs now, without waiting for Phase 19** (owner decision, 2026-11-09). It runs on its own
  branch, `feature/gsd-phase-20`, created from `3ca34f2be`. Phase 19 work continues on `feature/gsd-phase-19` in the
  main checkout and is not touched from here.
- **D-14:** **"Depends on Phase 19" is relaxed by an owner decision** (the product lead). Only two parts
  truly need Phase 19 finished:
  1. the store screenshots built from Phase 19's approved reference set; *(amended 2026-11-30, D-39: captured at store
     size through Phase 17's capture harness and kept in `ehpanda-assets`)*
  2. a release that relies on Phase 19's screenshot check. *(Removed 2026-11-30, D-39: Phase 19 has no screenshot check.)*

  *Amended 2026-11-30 (Phase 19 D-39; owner decision):* neither part waits for Phase 19 any more.

  Both go last in Phase 20's order, before only the analytics revision and the closing scan. The phase starts with
  the marketplace build, the release fixes, the PAL source and the notarization job. Anything that touches Apple
  accounts waits for the owner's OK at that time (D-07). The plan order is fixed below.
- **D-15:** **Release notes come from a committed file per release** (owner decision).
  The file is `ReleaseNotes/<version>.md`, with one section per language (English, Deutsch, 日本語, 한국어, 简体中文,
  繁體中文). Items are plain lines, with no numbers or bullets (owner decision). The `Release Notes` PR check
  (`release-notes.yml`) and `deploy.yml` both run `actions-tool/release_notes.py check`. The PR description is no
  longer read. *Landed:* `029aa00d3`, `0ca03cb2f`, `80d6431e7`, `6a69c20c8`.
- **D-16:** **The sources' metadata matches the website** (owner decision). The subtitle and description are the
  website copy from the webmaster's, in six languages, with English in the plain fields (`023fb27b2`, `ae8410d9f`).
  The website link is https://ehpanda.app (`63b64fc5e`). The tint color is `#557F72` (designer, owner
 decision; `be379478a`, `95cf1987c`, `b679dc731`). The PAL source reuses all of this (developer defaults).
- **D-17:** **Classic and SideStore screenshots** (owner decision).
  - **Content.** Non-explicit, English, iPhone (owner decision), and decorated, not plain (owner decision). An
    outside designer, dispatched by the owner, made the decorated set (owner decision). The light originals came
    first (owner decision); owner decision asked for the dark originals, and the delivered set is dark (owner
 decision).
  - **Format.** Seven 1260 x 2736 PNGs: home, detail, reading, comments, downloads, filters, more. `AltStore.json`
    and the SideStore and beta templates list them in order, as `{imageURL, width, height}`, by their raw URLs in
    `EhPanda-Team/ehpanda-assets` (`2611e86bd`). `check_source` checks them (`a0331632e`). The repository name is
    the owner's choice (owner decision).
  - **Where they live.** That repository exists only as a local checkout (commit `d69b30a`) and is not on GitHub. So
    the seven screenshot URLs do not resolve yet. Creating the GitHub repository and pushing to it need the owner's
    OK (step (a) checkpoint).

### Answers to the discussion's open questions (developer research, 2026-11-09; sources in canonical refs)

- **D-18:** **Privacy manifest: required. Add `PrivacyInfo.xcprivacy` to the app, in every build.**
  - **Why it is required.** Notarization runs through App Store Connect: the build is uploaded there and submitted
    with the review type "Notarization" (Apple, "Submit for Notarization"; "Changes for apps in the EU"). App Store
    Connect has not accepted apps that use required-reason APIs without declaring them since May 1, 2024 (Apple,
    "Describing use of required reason API").
  - **What the app uses.** Its own code uses `UserDefaults` (`AppTools/AppUserDefaults.swift`,
    `UserDefaultsClient`) and file timestamps (`contentModificationDateKey` in `AppComponents/PreviewImageView.swift`,
    creation and modification dates in `AppTools/DataCache.swift`).
  - **What the dependencies ship.** Kingfisher and SDWebImage are on Apple's list of SDKs that need their own
    privacy manifest. They, TelemetryDeck, Kanna, SDWebImageSwiftUI, swift-composable-architecture and
    swift-sharing ship one (checked in a local package checkout). All are source dependencies, so no SDK signature
    is needed.
  - **Every build, not only the marketplace one.** This keeps every channel's app identical apart from the stamp,
    and AltStore Classic and SideStore ignore the file.
  - **Scope.** The manifest declares the app's own required-reason uses and the data collected through
    TelemetryDeck, as the README's Analytics section describes it, with `NSPrivacyTracking` false. The share
    extension (`ShareViewController.swift`) uses no required-reason API, so it gets none unless research finds one.
  - **Phase 14.** This amends Phase 14 D-04 ("No `PrivacyInfo.xcprivacy`"), whose own revisit condition, "if
    distribution changes", is now met.
- **D-19:** **The download URL is whatever the release really has, whatever the tag (D-03).**
  - **Classic, SideStore and beta: already true.** `deploy.yml` and `deploy-beta.yml` take the named file's
    `browser_download_url` from the release's asset list (`steps.release.outputs.assets`), check that it resolves
    (`curl -sSfIL`) and only then write it into the source (`fae801eef`). The old `v<version>` link pattern is gone.
  - **PAL.** An ADP is a folder (`manifest.json`, `signature` and one IPA per variant) that must be served unchanged.
    AltStore's `downloadURL` for PAL is the manifest's URL, and its `assetURLs` field maps each ADP file to its own
    URL, which "allows you to host ADPs using GitHub Releases" (AltStore, "Make a Source"). So the PAL job uploads
    the ADP's files as assets of the GitHub release that `deploy.yml` already made for that version. It writes the
    URLs the upload returns into `assetURLs`, with `downloadURL` set to the manifest's asset URL.
  - **No tags.** The PAL job never creates, moves or renames a tag or a release. If no release exists for the
    version, it fails.
- **D-20:** **Order of the analytics revision and notarization: the pipeline first, the analytics revision before
  the final submission.**
  - The notarization job (step (c)) is built and proven first. Its first live submission is an owner checkpoint
    (D-07). It may use a build without the analytics revision; that gets Apple's first verdict early.
  - The analytics revision (step (g)) does not depend on PAL existing: `altstorePAL` is already a channel value
    (D-06 amended).
  - Every code change after a notarized build needs a new submission. So the build that becomes 3.0 on PAL is the
    final one: it contains (g) and passes (h).
  - When that final submission and the Classic release happen is release order, which no plan sets (D-03).
  - *Amended by D-26 (owner decision):* there is no early submission. The first live submission is the final 3.0
    build, made after the Classic release, so Apple's first verdict comes then.
- **D-21:** **App Manager API key: yes on paper; the live test stays a step (c) checkpoint** (DIST-18-03 asks to test
  and record it).
  - **The paper case.** Apple lists "Account Holder, Admin, or App Manager" as the roles that can submit for
    notarization, and Account Holder, Admin, App Manager or Marketing for reading the ADP ID. A team API key carries
    one of the same roles as a user. The App Store Connect API (OpenAPI spec 4.6) lets a client create or update an
    App Store version with `reviewType: NOTARIZATION`, create review submissions and their items, and read
    `/v1/appStoreVersions/{id}/alternativeDistributionPackage`.
  - **What a key cannot do.** Adding AltStore PAL as a marketplace (Users and Access → Integrations → Marketplace)
    needs the Account Holder or an Admin, in the web UI. Agreeing to the Developer Program License Agreement needs
    the Account Holder. Individual keys cannot call the provisioning endpoints. These stay with the collaborator
    (D-07).
  - **Recorded at the test.** The test records which key type and role made each call, and whether creating the
    version, attaching the build and submitting worked with an App Manager key alone.
  - *Amended 2026-11-21 (owner decision):* the workflow now only uploads the build. Its call record carries the key's
    ID and role on the build-number check, and the upload uses the same key in the same job, so a run shows which key
    uploaded the build. Creating the version, attaching the build and submitting are the collaborator's steps by hand,
    so no run records whether an App Manager key alone can do them. DIST-18-03 stays Pending.

- **D-22:** **The marketplace build keeps the current primary icon** (product lead decision, 2026-11-09; OQ-1
  option A). The panda holding a rose (`App/EhPanda.icon`, and `docs/altstore/appicon-512.png` for the listing) is
  judged to meet guideline 2.3.8's 4+ rule, so every build and every listing uses it, and the marketplace flavor
  does not set `ASSETCATALOG_COMPILER_APPICON_NAME`. No icon task is planned. It changes only if Apple's review
  objects: if the notarization review rejects the icon under 2.3.8, step (c) pauses and the owner asks the designer
  for an all-ages variant; the flavor then points at it and the build is submitted again.
- **D-23:** **The website check, the device checks and the analytics proposal may start now** (product lead
 decision, 2026-11-09; OQ-G answered yes). 20-07 (step (d)), 20-09 (step (e)) and 20-12 (step (g), the vocabulary
  proposal) run in wave 1, in parallel with the build steps, instead of waiting for 20-08 and the steps before it;
  none of them needs code from an earlier step. Everything that depends on them keeps its place: 20-08 still waits
  for 20-07 (the privacy pages and the support URL are live before the first submission, D-05 amended), 20-10, 20-11 and 20-14 for 20-09, and
  20-13 for 20-12's sign-off. 20-09 checks the branch head as it is when it runs; the final build is still checked
  by the closing scan (D-09).
- **D-24:** **The PAL source's `developerName` is "EhPanda Team"**, the same as the Classic source (product lead
 decision, 2026-11-09; OQ-C).
- **D-25:** **The PAL listing gets its own subtitle and description** (product lead decision, 2026-11-09; OQ-D). The
  copywriter writes them from the website's neutral line, for guideline 2.3.8 (the listing suits all audiences).
  The owner approves them at the listing step (step (f), 20-10). The "adult comics" caption on the first decorated
  screenshot is checked in that same approval (D-04).
- **D-26:** **3.0 ships on GitHub Releases and AltStore Classic first, and ehpanda.app goes live with that release.
  The AltStore PAL submission comes after it** (owner decision, 2026-11-09). The consequences:
  - **No early submission (D-20 amended).** The first live submission (20-08) is the final 3.0 build: it contains
    (g), it passed (h), and it is made after the Classic release. So 20-08 moves to the last wave, after 20-10, 20-11
    and 20-14, and 20-10 and 20-11 no longer wait for it.
  - **OQ-A is answered:** the first submission uses (f)'s set (20-10). No interim set is made.
  - **OQ-B is moot:** no early version uses up 3.0.0, so manual release and Developer Reject are not needed. The PAL
    upload carries the Classic release's version and build number, which App Store Connect has not seen.
  - **Website (D-05, 20-07 Task 2):** the site goes live with the Classic release, before the PAL build goes to
    Apple, so the privacy pages are live in time. 20-07's live check runs when the site goes live. *Amended 2026-11-11 (owner
    decision):* there is no contact link to be live (D-05).
  - **D-17 holds by order:** the GitHub release for the version exists before the PAL job uploads to it. The job
    still fails cleanly if it does not.
  - **D-22:** an icon rejection now pauses only the PAL submission. The Classic 3.0 release is already out.
  - **Unchanged:** no plan creates a tag or dispatches the Classic release (D-03). When the accepted PAL build is
    published is still the owner's call.
- **D-27:** **Each beta gets its own tag, and a release tag is created once, on the commit the release was built
  from, and is never moved or force-pushed** (UAT test 3; amends D-03 for the workflows' tags). The consequences:
  - **Beta tags.** A beta of version `x.y.z` is tagged `x.y.z-beta.<n>` (for example `3.1.0-beta.1`), so a beta
    never takes the release's plain `x.y.z` tag. `<n>` counts the betas of that version; a rerun of the same commit
    keeps its tag.
  - **Release tags.** A release keeps the plain `x.y.z` tag, created by the release step on the commit the IPA was
    built from (`github.sha`, main's HEAD when Deploy was started). The source update commit that follows is not
    tagged. A run whose tag already exists on another commit stops before it publishes anything.
  - **Existing tags stay.** `3.0.0`, the `3.1.0` beta pre-release and every `v*` tag are not moved, renamed or
    deleted by any plan; only future runs change (20-15).

### Resolved owner question

- **OQ-1 (GA-6 Q3): RESOLVED 2026-11-09 by D-22 (product lead decision: option A).** Must the marketplace build's
  own primary icon be all-ages, or only the listing icon? The research and options are kept below as the record.
  - **What the research found.** Guideline 2.3.8 is in the notarization subset: "make sure your app and in-app
    purchase icons, screenshots, and previews adhere to a 4+ age rating even if your app is rated higher". Apple
    takes the app's store icon from the build's asset catalog, and notarization data feeds the install sheet. So the
    marketplace build's primary icon *is* the icon Apple reviews and shows. In practice the question becomes: is
    the current primary icon all-ages?
  - **The icons today.** `App/EhPanda.icon` is the panda holding a rose, with light and dark variants. The listing
    icon `docs/altstore/appicon-512.png` is the same picture.
  - **Options:**
    - A. Keep the current primary icon in every build and on every listing, if the owner judges it all-ages. No
      new asset; the alternate icons stay as they are (D-02).
    - B. Have a designer make an all-ages primary icon for the marketplace build only, set by the marketplace
      flavor. Safest if the owner has doubts, but it is a second icon to keep in sync.
  - **Recommendation: A.** The icon shows a cartoon panda and a flower and nothing adult, and one icon everywhere
    needs no flavor-specific asset.
  - **Answer: A** (D-22). Option B is not planned; it returns only if Apple's review rejects the icon.

### Plan order (D-14; product lead decision)

*Amended 2026-11-09 (D-23, product lead decision):* (d), (e) and the vocabulary proposal of (g) may start now, in
parallel with (a) to (c); the order below still holds for everything else. *Amended again (D-26, owner decision):*
(c)'s first submission (20-08) comes last, after (h) and the Classic release.

- **(a) Marketplace build flavor and release mechanics fixes** (DIST-18-01 flavor part, REL-18-01).
  - The `Config/Marketplace.xcconfig` flavor with the channel stamp set at build time (D-12 amended).
  - `PrivacyInfo.xcprivacy` (D-18).
  - The build-number check in `deploy.yml`, and the bump above 158.
  - Checks that the Classic history and download URLs stay as they are.
  - **Checkpoint (owner):** creating `EhPanda-Team/ehpanda-assets` on GitHub and pushing it (D-17).
- **(b) PAL source JSON** (DIST-18-02): the template, the filter's `assetURLs` support and the checks, with no live
  ADP yet.
- **(c) Notarization CI job** (DIST-18-03): signed marketplace archive, upload, version with
  `reviewType: NOTARIZATION`, submit, poll, ADP, AltStore processing, release assets, PAL source update.
  - *Amended 2026-11-21 (owner decision):* the CI uploads the signed build and stops. Creating the version with
    `reviewType: NOTARIZATION`, attaching the build and submitting are the collaborator's steps by hand in App Store
    Connect, and publishing takes only the ADP ID (Developer defaults, Notarization CI; D-21).
  - *Amended 2026-11-30 (owner decisions):* publishing takes the version; the workflow reads the version's ADP ID
    from App Store Connect itself, in the `app-marketplace` environment, and asks AltStore to process it (quick
    261130-epk).
  - **Checkpoints (collaborator and owner, D-07), each at its own time:**
    - the App IDs, with the suffix confirmed;
    - the certificate and profiles;
    - the API key, with its type and role;
    - agreeing to the DPLA and adding AltStore PAL as a marketplace;
    - the trader-status declaration;
    - the age-rating answers and the App Privacy answers;
    - the countries or regions the app is offered in (AltStore PAL serves the EU, Japan and Brazil);
    - the GitHub environment secrets;
    - the first submission, including the App Manager key test (D-21), made after the Classic release (D-26). If
      the review rejects the icon under guideline 2.3.8, this step pauses for a design request to the designer (D-22).
- **(d) Website dependencies check** (the webmaster):
  - the privacy policy URL (each language's own page, `/<language>/privacy/`; owner decision);
  - the support URL: the GitHub repository page, https://github.com/EhPanda-Team/EhPanda (D-05 amended, owner decision);
  - ~~the published contact link (GitHub Issues), live before the build goes to Apple (D-05)~~ dropped, owner decision
    (*amended 2026-11-11*);
  - the PAL source's public URL.
  The privacy page rewrite stays at 3.0 ship (D-10).
- **(e) Real-device checks** (DEV-18-01). **Checkpoint (owner hardware).**
- **(f) The parts that need Phase 19** (D-14; *amended 2026-11-30, D-39: neither part needs Phase 19 now*):
  1. the PAL listing assets and store screenshots from Phase 19's approved reference set (amended 2026-11-30, see the
     note below): sizes, iPad 13-inch,
     all-ages content (D-04 amended); the icon is the current one (D-22); *(amended 2026-11-30, Phase 19 D-39, owner
     decision: captured at App Store Connect sizes, 1179 by 2556 or 1206 by 2622 for the iPhone and 2064 by 2752 for a
     13-inch iPad, through Phase 17's capture harness and kept in `ehpanda-assets`; the capture is this step's work)*
  2. the release relying on Phase 19's screenshot check. *(Removed 2026-11-30, Phase 19 D-39, owner decision.)*
  - **Checkpoint (owner):** the screenshots and listing assets.
- **(g) Analytics revision** (ANALYTICS-02; D-06 amended).
- **(h) Closing Release isolation scan** on the final build (D-09), with `Scripts/visual/verify-release.py`.

### Developer defaults (changeable; updated 2026-11-09 with evidence)

These were not put to the owner (prep section 3).

- **Marketplace bundle suffix:** `.marketplace` (channel-neutral), for the app and the share extension through
  `BUNDLE_ID_SUFFIX`: `app.ehpanda.marketplace` and `app.ehpanda.marketplace.shareExtension`. The owner sees it again
  at the App ID checkpoint (D-07). — **Reversibility:** one-way — once a build is uploaded, the explicit App ID in the
  collaborator's account cannot be deleted, and moving PAL users to another ID means a reinstall and lost data.
- **Marketplace flavor:** `Config/Marketplace.xcconfig`, passed with `-xcconfig` by the notarization job only, like
  `Config/Beta.xcconfig`.
  - **What it sets:** `BUNDLE_ID_SUFFIX = .marketplace`, the Home Screen name "EhPanda", the regular icon (D-22)
    and its own URL scheme, so its share extension never hands a link to another installed flavor
    (D-11's reason). The planner checks that nothing public links with the `ehpanda://` scheme; if something does,
    the flavor registers both schemes.
  - **The stamp:** a build setting, for example `EHPANDA_DISTRIBUTION_CHANNEL`, defaulting to `source` in
    `Config/Flavor.xcconfig` and set to `altstorePAL` by the marketplace flavor. `App/Info.plist` reads its
    `EhPandaDistributionChannel` value from that setting. `package-channel.sh` keeps working unchanged, because
    unsigned builds still say `source`.
  - **Unchanged:** the unsigned IPA build and private local signing. No compilation condition is needed, because
    there is no feature difference (D-02).
- **Build number (REL-18-01):**
  - **The gap.** The project is still at `CURRENT_PROJECT_VERSION = 158`. That is the build of 2.8.1 in
    `AltStore.json`, and the published 3.0.0 beta used it too. `deploy-beta.yml` runs
    `actions-tool/check-build-number.sh`; `deploy.yml` does not.
  - **The fix.** Add the same check to `deploy.yml`, against `AltStore.json`, `SideStore.json` and
    `altstore-beta.json` as published on `main`, and bump with `Scripts/bump-version.sh` to above 158 in step (a).
    The notarization job runs the same check against the PAL source.
- **Classic `AltStore.json` history:** done. `actions-tool/altstore-add-version.jq` prepends each version and keeps
  the older ones (`ad8b4525b`); an entry with the same version and build, or the same URL, is replaced. Step (a)
  only keeps tests on it.
- **PAL source:**
  - **The file.** `AltStorePAL.json` in the repo root, next to `AltStore.json` and `SideStore.json`. The first PAL
    run creates it from `actions-tool/altstore-pal.template.json`, so it is never written with zero versions.
  - **The template.** It carries D-16's metadata, `nsfw: true` and `marketplaceID`: the App Store Connect app's
    Apple ID, from the collaborator, kept as a repository variable.
  - **The entries.** `appPermissions` are read from the signed build, not copied from `AltStore.json`. Each version
    entry has `downloadURL` (the manifest), `assetURLs` and `size` (one variant's size, as AltStore advises) and no
    single-IPA `sha256`. `altstore-add-version.jq` is extended for that rather than forked.
  - **Not yet.** Screenshots are added in step (f). The public URL (an ehpanda.app redirect like `AltStore.json`'s)
    is agreed with the webmaster in step (d). Making the source discoverable is deferred.
- **Notarization CI:**
  - **The workflow.** A separate `workflow_dispatch` workflow behind a protected GitHub environment with a
    required reviewer. The collaborator's signing material and API key live only in that environment's secrets.
  - **Two jobs.** Notarization includes human review that can take hours, so the workflow has a *submit* job (signed
    archive, upload, version, review type, submission) and a *publish* job that can be re-dispatched for a version.
    The publish job reads the ADP ID, asks AltStore to process it (`POST api.altstore.io/adps` when marketplace
    notifications are off), waits for AltStore's `downloadURL`, downloads the ADP unchanged, uploads it to the
    release (D-19) and commits the PAL source to `main`.
  - **The key test.** The workflow records D-21's App Manager key test result.
  - *Amended 2026-11-21 (owner decision):* the split is now different. `deploy.yml` (Deploy) has a second job,
    `AltStorePAL`, that runs after the release (`needs: Deploy`) in the `pal-notarization` environment, whose required
    reviewer is the per-run OK (D-07). It builds its own archive with `Config/Marketplace.xcconfig` and the generated
    signing xcconfig, signed by Xcode (the Classic archive is not reused or re-signed), checks that App Store Connect
    has not seen the build number, verifies the build, uploads it and stops. The collaborator creates the version,
    attaches the build and submits it by hand. A separate dispatch-only workflow, `publish-pal.yml` (Publish AltStore
    PAL), takes only the ADP ID the collaborator shares (a bare UUID) and `dry_run`. It uses no App Store Connect key
    and no environment, fetches the ADP from AltStore, takes the version and build from its manifest, refuses unless
    `AltStore.json` on `main` lists the same build (D-26), attaches the ADP unchanged to that version's existing
    GitHub release (D-19) and adds it to `AltStorePAL.json` on `main`, pushing with the repository's deploy key. It no
    longer asks AltStore to process the ADP: AltStore has processed it by the time the ID is shared. `deploy-pal.yml`
    is deleted.
  - *Amended 2026-11-30 (owner decisions):* `publish-pal.yml` is dispatched with the version once Apple's acceptance
    email arrives; the `adp_id` input is gone, with no fallback. A first job, `ProcessADP`, runs in the
    `app-marketplace` environment, whose required reviewer is the per-run OK (D-07): `asc.py adp-id` reads the
    version's ADP ID with the owner's individual key, which is on disk only for that call, and
    `pal_publish.py process` asks AltStore to process the ADP (`POST /adps`, harmless when it already has). The
    `Publish` job takes the ADP ID from it and is otherwise as above: no key, no environment, the deploy key for
    `main`. The collaborator no longer shares the ADP ID (quick 261130-epk).
- **App Store Connect metadata** (description, screenshots, privacy policy URL, support URL, age rating, App Privacy):
  entered by hand by the collaborator, or with the owner's OK at the first submission. Later versions may set it
  through the API once the D-21 test shows the key can.

### Claude's Discretion

- The exact required-reason codes and the collected-data entries in `PrivacyInfo.xcprivacy`, checked against
  Xcode's privacy report for the archive.
- The names of the marketplace URL scheme, the build setting and the PAL workflow file.
- How the PAL job's asset names avoid confusing GitHub-release visitors, for example an `EhPanda-AltStorePAL-`
  prefix. `assetURLs` maps file names to any URL, so the uploaded names are free.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Roadmap and requirements
- `.planning/ROADMAP.md`: Phase 20, and the split map at the end of the Phase 18 section.
- `.planning/REQUIREMENTS.md`: REL-18-01, DIST-18-01, DIST-18-02, DIST-18-03, DEV-18-01, MKT-18-01, UGC-18-01,
  ANALYTICS-02 and CAP-17-05, with their amendments.

### Earlier phase decisions
- `.planning/phases/18-in-app-3-0-readiness-age-wall-analytics-choice-comment-moder/18-DISCUSSION-PREP.md`: L2, L6 to
  L8, L22 to L29, L35, L41, L43, GA-6, GA-7 (dropped), GA-8, section 3 (defaults) and section 4 (outside parties).
- `.planning/phases/18-in-app-3-0-readiness-age-wall-analytics-choice-comment-moder/18-COPY-FIRST-LAUNCH.md` and
  `18-COPY-MINIMAL.md` (Revision 7): the level descriptions ANALYTICS-02 must keep true, and the website knock-on.
- `.planning/phases/14-analytics-instrumentation-with-telemetrydeck-add-privacy-fir/14-CONTEXT.md`: D-04 (amended by
  D-18) and D-06 to D-14.
- `.planning/phases/19-visual-regression-marketing-export/19-CONTEXT.md`: the screenshot check and the approved
  reference set that step (f) waits for. *Amended 2026-11-30 (Phase 19 D-39; owner decision):* Phase 19 now delivers
  deterministic PR checks, nightly policy tests, an advisory report and an acceptance pass; step (f) waits for none of them.

### Code and workflows
- `.github/workflows/deploy.yml`, `.github/workflows/deploy-beta.yml`, `.github/workflows/release-notes.yml`.
- `actions-tool/package-channel.sh`, `actions-tool/check-build-number.sh`, `actions-tool/altstore-add-version.jq`,
  `actions-tool/release_notes.py`, `actions-tool/altstore_languages.py`, `actions-tool/sidestore.template.json`,
  `actions-tool/altstore-beta.template.json`, `actions-tool/tests/`.
- `AltStore.json`, `ReleaseNotes/README.md`, `docs/altstore/appicon-512.png`, `App/EhPanda.icon`.
- `Config/Signing.xcconfig`, `Config/Flavor.xcconfig`, `Config/Beta.xcconfig`, `Config/Analytics.xcconfig`.
- `App/Info.plist` (`EhPandaDistributionChannel`, `MKSellsDigitalGoods`, `CFBundleAlternateIcons`).
- `AppPackage/Sources/AppModels/Utilities/DistributionChannel.swift`,
  `AppPackage/Sources/AnalyticsClient/InstallSignalSender.swift`.
- `Scripts/bump-version.sh`, `Scripts/visual/verify-release.py`.

### External sources (read 2026-11-09)
- Apple, Changes for apps in the EU (notarization goes through App Store Connect's alternative distribution option):
  https://developer.apple.com/support/dma-and-apps-in-the-eu/
- App Store Connect Help, Submit for Notarization (roles; steps; ADP generated on acceptance; required properties):
  https://developer.apple.com/help/app-store-connect/managing-alternative-distribution/submit-for-notarization
- App Store Connect Help, Get an alternative distribution package ID:
  https://developer.apple.com/help/app-store-connect/managing-alternative-distribution/get-an-alternative-distribution-package-id
- App Store Connect Help, Manage distribution on an alternative app marketplace (Account Holder or Admin):
  https://developer.apple.com/help/app-store-connect/managing-alternative-distribution/manage-distribution-on-an-alternative-app-marketplace
- Apple, Describing use of required reason API (not accepted by App Store Connect since May 1, 2024):
  https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api
- Apple, Third-party SDK requirements (Kingfisher and SDWebImage listed):
  https://developer.apple.com/support/third-party-SDK-requirements/
- Apple, Creating API keys for the App Store Connect API (team keys carry roles; individual keys' limits):
  https://developer.apple.com/documentation/appstoreconnectapi/creating-api-keys-for-app-store-connect-api
- App Store Connect API OpenAPI specification 4.6 (`reviewType` `APP_STORE` / `NOTARIZATION`; alternative
  distribution package endpoints):
  https://developer.apple.com/sample-code/app-store-connect/app-store-connect-openapi-specification.zip
- App Store Connect Help, Screenshot specifications:
  https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications
- App Review Guidelines, 2.3.8 and 2.3.6 (marked as Notarization guidelines):
  https://developer.apple.com/app-store/review/guidelines/
- Apple, Configuring your app icon (the store icon comes from the asset catalog):
  https://developer.apple.com/documentation/xcode/configuring-your-app-icon
- AltStore, Distribute with AltStore PAL: https://faq.altstore.io/developers/distribute-with-altstore-pal
- AltStore, Make a Source (`marketplaceID`, PAL `downloadURL`, `assetURLs`, screenshots, `appPermissions`):
  https://faq.altstore.io/developers/make-a-source
- AltStore, REST API (register, process and download ADPs): https://faq.altstore.io/developers/rest-api
- AltStore, Updating Apps: https://faq.altstore.io/developers/updating-apps
- AltStore, App Guidelines: https://faq.altstore.io/developers/app-guidelines

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `actions-tool/package-channel.sh`: stamps unsigned copies; reused unchanged for the unsigned channels, not usable
  for the signed PAL build (D-12 amended).
- `actions-tool/check-build-number.sh`: already used by `deploy-beta.yml`; reused in `deploy.yml` and the PAL job.
- `actions-tool/altstore-add-version.jq`: newest-first history with replacement rules; extend for PAL `assetURLs`.
- `actions-tool/release_notes.py`: produces the English and per-language notes for every source; the PAL source
  takes the same `localizedDescriptions` as `AltStore.json`.
- `actions-tool/altstore_languages.py` and `actions-tool/tests/`: the source checks (`check_source`, screenshots,
  languages) to extend to the PAL source.
- `Config/Beta.xcconfig`: the pattern for `Config/Marketplace.xcconfig`.

### Established Patterns
- One unsigned build, one stamped copy per channel. Release URLs come from the release's asset list and are checked
  before they are written.
- Sources on `main` are created from a template by their first run, never with zero versions.
- Workflows fail fast on any mismatch (bundle ID, build number, missing notes, unresolved URL).

### Integration Points
- `App/Info.plist`: the stamp's value becomes a build setting.
- `deploy.yml`: the build-number check; later, the reliance on Phase 19's screenshot check (step (f)). *Amended 2026-11-30 (Phase 19 D-39; owner decision):* this reliance is removed.
- The new PAL workflow's publish job attaches to the GitHub release that `deploy.yml` made for the same version.
- `ReleaseNotes/3.0.0.md` does not exist yet, so a 3.0.0 release PR fails its notes check until it is added.

</code_context>

<specifics>
## Specific Ideas

- AltStore PAL reads ADPs byte for byte: never reformat `manifest.json` (AltStore, "Distribute with AltStore PAL").
- Apple's EU terms changed on 1 Oct 2026 (Attachment 14 of the DPLA and a 5% Core Technology Commission on
  digital-goods sales). EhPanda sells nothing (`MKSellsDigitalGoods = NO`), so nothing is owed. AltStore charges 0%
  (AltStore, "Fees").
- The AltStore PAL listing's `developerName` is free text in the source, but it must be accurate (guideline 5.6.2;
  AltStore guideline 2). iOS's install sheet shows the developer name from the collaborator's account.

</specifics>

<deferred>
## Deferred Ideas

- **Hiding features in the marketplace build:** only if Apple objects (D-02).
- **A second marketplace listing:** not for 3.0 (PAL only).
- **Making the PAL source discoverable** on explore.alt.store: optional, and its `fediUsername` cannot be changed
  later; not planned for 3.0.

</deferred>

---

*Phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele*
*Owner decisions first recorded: 2026-11-05; context gathered: 2026-11-09*
