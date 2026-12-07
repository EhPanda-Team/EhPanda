# Phase 19: Visual Regression & Daily Live-Parsing Check - Context

**Gathered:** 2026-11-07 (owner decisions from the Phase 18 discussion and an owner decision;
the capture spike; the runner-IP desk check). Replaces the 2026-11-05 context and its 2026-11-06 scope-change notes,
and absorbs the uncommitted 2026-11-06 discussion prep, which predated the scope change.
**Amended:** 2026-11-07, three times the same day. First, one picture per screen and state on one setup (owner
 decision; lead decision; team decision). Then, superseding that, the matrix in D-04 (owner decision; product lead
decision; team decision), which resolves OQ-1. Then the baseline store and parallel runs (owner decision),
which resolve OQ-2 (D-13 to D-15). OQ-4 (review format) stays open at low priority. A fourth amendment the same
day, at planning: 20 smaller shards with retries and error handling (owner decision, D-15), and planning notes on
D-14 (push size), D-21 (GET only) and OQ-4 (the planning default). A fifth on 2026-11-15, from the hosted runs: one
simulator per shard instead of clones (the owner's decision; D-15, with notes on D-11 and D-13). A sixth on
2026-11-30 (owner decision, after a second opinion from a separate reviewer agent): the stored-baseline screenshot gate is
dropped and replaced by deterministic PR checks, nightly native policy tests, an advisory base-versus-head report and
a one-off acceptance pass per new language (D-29 to D-41). The owner asked for the context to be written without a
discussion, so the open choices took the recommended option, marked `[auto]` (D-36 to D-38; 19-DISCUSSION-LOG.md).
**Status:** Amended 2026-11-30; needs replanning (`/gsd-plan-phase 19`). Plans 19-12 and 19-13, the remaining tasks
of 19-28 and all of 19-29 are superseded by D-29 and D-30 and stay as history. Open: OQ-7 (serial capture for the
advisory and acceptance runs), asked at the plan that builds that runner. The live check's items (OQ-3, OQ-5) are
unchanged. The directory name is unchanged.
**Sources:** ROADMAP.md Phase 19 (scope items 1 to 9); REQUIREMENTS.md VIS-18-01, VIS-19-01; the owner decisions
recorded during the Phase 18 discussion (owner decision); owner decision;
lead decision; team decision; the snapshot spike (worktree
the `snap-spike` worktree, branch `spike/snapshot-testing`, uncommitted). For the 2026-11-30 amendment: the
owner's discussion of the language roadmap and the gate's cost, hosted runs A (46152492425) and B (`19-27-VARIATION.md`),
and the reviewer's report, whose claims were checked against these records before they were used.

<domain>
## Phase Boundary

This phase delivers two checks against the settled 3.0 UI:

1. **The screenshot check (VIS-18-01)**, moved from Phase 17: one picture of every real screen and state, Phase 18
   and 18.1 included, across the D-04 matrix; real-app scenario dispatch (17-11); strict never-record comparison and a
   review report (17-08 to 17-12); one owner-approved baseline (17-13, with 17-20 folded in); the CI gate on every PR
   and release (17-14 T1/T3) with the native visual policy tests (17-09-T2); preview review documentation (17-15);
   and the `Scripts/visual/README.md` rewrite.
2. **The daily live-parsing check (VIS-19-01)**: a scheduled GitHub Actions workflow that runs the app's own parsers
   on the live pages EhPanda reads, read-only, and reports a break through a GitHub issue that closes itself on the
   next clean run.

*Amended 2026-11-30 (owner decision; D-29 to D-41):* item 1 is no longer a gate that compares every coordinate with
an approved baseline. It becomes four parts: deterministic checks that gate every PR (D-31, D-32); the native
visual policy tests, nightly on iPhone and iPad (D-33); an advisory base-versus-head screenshot report that never
blocks (D-34 to D-36); and a one-off acceptance pass when a language is added (D-37). No pictures are kept between
runs, so there is no approved baseline, no fingerprints and no snapshot repository. The scenario inventory, the
capture method and the comparison tolerance stay (D-07 to D-10, D-12). Item 2 is unchanged. The reason is the
roadmap: support for every language Apple's platforms offer (App Store Connect lists 50) is coming, and the D-04
matrix grows with each language (about 158,000 pictures and about 5 days per full run at 50, scaled from run A).

Requirements: VIS-18-01, VIS-19-01; moved from Phase 17: CAP-17-02, CAP-17-03 and the moved parts of CAP-17-01
(17-11) and CAP-17-06 (17-09-T2, 17-15).

**Not in this phase:**

- **Dropped (owner decision; lead decision; restated by the product lead):** all marketing pictures. No
  regenerated iPhone marketing set, no iPad marketing set, no 384-coordinate export tooling or handoff validator
  (17-07), no final gallery selection and no 384 regeneration (17-21). MKT-18-01's Phase 19 part and CAP-17-04's
  moved 384 export go with them. The "six galleries per Toplists period" fixture rule existed only for those pictures
  and is dropped; the fixtures keep three per period.
- **Phase 20:** the AltStore promotional images and store screenshots (17-22, CAP-17-05; non-adult pictures only on
  the AltStore listing, guideline 2.3.8; store screenshots are the website screenshots plus the designer's
  decorations, owner decision) and the final Release isolation scan.
- **No phase:** tagging and release order (owner decision).

</domain>

<decisions>
## Implementation Decisions

### Phase organisation and order

- **D-01:** This phase runs after all in-app work, so the baseline is approved once, against final UI (owner
 decision). No baseline is recorded while any Phase 18 or 18.1 UI is still changing.
  *Superseded in part 2026-11-30 (D-29):* no baseline is recorded or approved at all.
- **D-02:** The screenshot check goes first; the daily live-parsing check follows, except its runner-IP probe (D-25),
  which runs early because its answer may need an owner decision (owner decision; ROADMAP scope item 9).

### Coverage

- **D-03:** Every screen and state of the app is covered, including every Phase 18 and 18.1 screen: the age wall
  (Continue dimmed and enabled); the analytics choice (nothing selected, then Minimal, Basic and Full); the Settings
  analytics picker with its Privacy Policy row; the native Report form (Phase 18.1, which replaced the report
  confirmation); the posting warning; the blocked-comment row, collapsed and shown; Blocked Users, filled and empty.
  All six languages use the approved copy (18-COPY-FIRST-LAUNCH.md, 18-COPY-MINIMAL.md, 18-COPY-COMMENTS.md).
  Blocked comments in fixtures use member IDs (18-12, owner decision).
- **D-04 (owner decision; lead decision; team decision):** every scenario is captured across **six
  languages × iPhone and iPad × portrait and landscape × light and dark × three text sizes: the smallest (xSmall),
  the default (Large) and the largest accessibility size (AX5)**, which is 144 pictures per scenario. This supersedes
  both Phase 17's axes (17-CONTEXT D-07, all 12 text sizes) and the one-setup reading of owner decision. ROADMAP
  success criterion 1 and VIS-18-01 were amended to match on 2026-11-07.
  Other sizes were offered (about 4,900, 23,900 and 78,300 pictures) and not chosen. Every coordinate ends as
  captured, failed, or not applicable with a written reason in the manifest.
  *Superseded as the gate's matrix 2026-11-30 (D-29, D-35, D-37):* these axes stay as the menu that advisory slices
  and acceptance passes pick from, with their not-applicable rules; no run captures the whole matrix.
- **D-05:** States the snapshot library cannot render are skipped and recorded as not applicable with that reason;
  there is no simulator-screenshot fallback (owner decision). Known members: the keyboard (a separate system window;
  search-focus states are captured without it), live web content (sign-in web page, the Cloudflare check page, site
  pages opened in a web view), the system share sheet, and the system file importer.
- **D-06:** Regression content is the public, synthetic fixture set (`PublicVisualFixtures`, `FixtureArtwork`): no
  real gallery covers or titles, so every baseline picture can be published (CAP-17-03).

### Capture method (owner decision; spike; lead's call)

- **D-07:** Tool: swift-snapshot-testing, in process, already a dependency through `VisualSnapshotSupport` (pinned
  exactly at 1.19.6) (owner decision). No XCUITest screenshot path for the matrix.
- **D-08 (lead's call after the spike, "Path B"):** each scenario's real view, with its real reducer and preview
  dependencies, is hosted in the app-hosted test's real key window; the test waits until the window has settled
  (unchanged for at least 500 ms), draws it with `window.drawHierarchy(afterScreenUpdates: true)`, and compares the
  image with the library's `.image` strategy under `record: .never`. Recording happens only in an explicit candidate
  run (D-17). This replaces the 17-11 XCUITest dispatcher for the matrix; "real-app dispatch" now means real
  feature views and stores in the real app process.
  - *Amended 2026-11-22 (owner decision C4, design approved in `19-FULL-PAGE-CAPTURE-DESIGN.md`):* after rotation the
    key window is resized to the scene's width and the committed height of the coordinate (at least the device
    height), with the Phase 17 remedies: the status bar companion window, size classes pinned to the scene's, the
    viewport sampling frozen and verified, and pictures above 8191 device pixels composed from native-size reads. A
    page whose scroll content needs more than the committed height fails with `page-height: needs <n> pt, committed
    <m> pt` and keeps its picture; nothing grows at run time. The heights are committed per view, one value per
    device, orientation and text size (the tallest of six languages and both themes), in the `heights:` argument of
    the state in its `*ViewSnapshot.swift` file. They come from the measuring mode
    (`Scripts/visual/run-snapshot-local.sh --measure-heights`, then `Scripts/visual/snapshot_heights.py`), which the
    gate never runs (`test_snapshot_gate.py` fails if the workflow or `run-shard.sh` can set it).
  - *Amended 2026-11-23 (owner decision 「把步驟拆成兩種」, split the steps into two kinds):* each scenario's steps are
    of two kinds, marked by their argument label in its `*ViewSnapshot.swift` file. Stillness steps (`still:`: stop
    spinners, hold the caret, wait for the glass shadow) run at screen size right after hosting, before the native
    settle; operating steps (`interact:`: taps, menus and confirmation dialogs, scrolling) run after the window grows,
    so popovers anchor on their controls. On the screen-sized path the two run back to back, still first (host,
    `still`, `interact`, settle, capture, check); on the tall path the order is host, `still`, native settle, freeze
    and verify, grow, `interact`, settle, capture, check. The measuring mode takes each taller height in a fresh
    hosting in that order (the window's own height in a screen-sized hosting first). A page that needs more than its
    window while its scroll view avoids a keyboard that is up is `cannot-cover:keyboard` in the measuring mode and in
    the check's reason, a classification only; whether keyboard states keep the screen height is decided in 19-26.
  - *Amended 2026-11-23 (owner decisions 「改成拉高後由步驟點開」, 「還是照做，規則一致」 and 「標出來，19-26 逐頁決定」):*
    no state is built with a dialog, confirmation, popover, menu or alert already open: the state's operating step
    opens it after the window grows (the held tap `RevealStep.tap`, performed by `RevealStep.reveal`), so a popover's
    arrow points at its control; the dialog's content does not change, and a toast, which has no control, is still
    built by `make`. A centred alert card centres in the grown window (a finding for 19-26). In a window taller than
    the screen the scene's bounds stay at the screen's size and UIKit draws an arrowed popover only within them (the
    diagnosis: a source rect at y 620.7 to 641 in an 884 pt landscape window gets no arrow, while at y 629.7 to 650 in
    a 939 pt portrait window, inside the 912 pt screen, the arrow points at it), so a popover whose control lies below
    the first screen is `cannot-cover:popover` in the check's reason and in the measuring mode, a classification
    only; 19-26 decides those pages one by one.
    The posting warning's step is ordered as a user acts (orchestrator decision 2026-11-23: the editor is focused and the
    keyboard up before Post is tapped; the warning takes the focus and the keyboard goes down), so
    `comments-posting-warning` is no keyboard state and carries no `cannot-cover:keyboard`; the owner's B1 decision of
    2026-11-22 (keep as is, the system keyboard is a separate window) was given on the keyboard picture for this one
    state.
    The popover proof after the conversion (19-30-STAGES `## Popover proof after the conversion`): the cache confirmation's
    arrow points at the Clear Image Cache row in portrait (939 pt, light and dark), and in landscape (884 pt) the check
    ends `page-height: needs 884 pt, committed 884 pt, cannot-cover:popover`, the popover drawn without an arrow.
  - *Amended 2026-11-28 (19-26 Task 2, the owner's decisions, an amendment of C4 「這個適用於所有頁面」):* 29 states
    keep the device height and the `page-height` check skips them, declared `heights: .viewport(reason:)` with the
    owner's words as the reason. The reader's eight (`reader-controls`, `reader-horizontal`, `reader-live-text`,
    `reader-loading`, `reader-page-failed`, `reader-slider-scrub`, `reader-two-page-spread`, `reader-vertical`):
    「對於閱讀器這種一個螢幕高就可以測量完 UI 的頁面，可以維持螢幕高」. The seventeen alerts and confirmation dialogs
    (`app-wide-app-alert`, `comments-block-confirmation`, `comments-posting-warning`,
    `detail-pages-folder-delete-confirmation`, `downloads-delete-confirmation`, `downloads-move-confirmation`,
    `gallery-detail-delete-download-confirmation`, `gallery-detail-retry-confirmation`, `history-clear-confirmation`,
    `quick-search-delete-confirmation`, `quick-search-filters-reset-confirmation`, `report-form-error-alert`,
    `search-clear-confirmation`, `settings-account-logout-confirmation`, `settings-pages-general-cache-confirmation`,
    `settings-pages-general-translations-confirmation`, `settings-pages-site-settings-confirmation`):
    「alert 組件不需要測量，所以只確認到存在 alert 就足夠」, for the popover ones also 「第四類已經拍到 popover 存在，為什麼還要拉高？」,
    and for `app-wide-app-alert` 「當 alert，維持螢幕高（建議）」. The four menus (`comments-menu`,
    `favorites-category-menu`, `toplists-period-menu`, `settings-pages-activity-logs-run-picker`):
    「選單可以按你推薦處理」, the recommendation being the screen height, the menu's presence being enough. The four
    keyboard states (`search-typing-suggestions`, `front-page-search`, `comments-post-empty`, `comments-post-filled`)
    leave the matrix: 「第三類拍不到鍵盤的話可以不拍這個狀態」. A sheet state's page is its sheet, fitted to its content
    on the iPad: 「sheet 的狀況應當測量 sheet 內容」, 「貼合內容（建議）」, and `reader-settings-sheet` is taken whole
    like the other sheets: 「當 sheet，整個內容都拍（建議）」. Every other state, the first-launch covers among them,
    keeps C4 and takes its measured height.
  - *Amended 2026-11-28 (19-26 Task 2, the owner's decisions on the check's role):* the `page-height` check runs only
    when a baseline or a new snapshot is taken (candidate mode, 19-27 and 19-28's hosted runs A and B among them);
    compare mode compares the pictures and nothing else: 「page height check 應該是用來在制定 baseline 時輔助判斷的工具，而不是
    gate 本身。baseline 確定以後就只有在拍攝新 snapshot 時才會用到了」, 「snapshot testing 很單純，就是比較 snapshot diffs」, and
    「但 baseline 必須覆蓋整頁 這樣才能捕捉到變化」.
- **D-09: spike findings** (25 cases × 3 scales, one record and three compare runs, iPhone Air simulator):
  - Path B renders Liquid Glass (`.glass`, `.glassProminent`), materials, menus, alerts, sheets, confirmation
    dialogs and the soft scroll edge, which package-only tests could not. The glass backdrop blur is weaker than on
    a device but identical between runs.
  - The library's own `drawHierarchyInKeyWindow` strategy ("Path A") flaked on glass and scrolled-edge cases across
    runs; it is not used.
  - Path B at 1x: 0 mismatches in 75 compares at exact precision. At 3x one glass case flaked; precision 0.9999 with
    perceptual precision 1 absorbs it and still fails a deliberate 1-point layout shift.
  - Cost: about 1.2 s per image including the settle wait (median 1.18 s at 1x).
  - Size at 1x on iPhone Air (420 × 912 px): median about 120 KB, mean about 147 KB; real app screens 46 to 374 KB;
    AX5 about 2.5× the default size. iPad sizes were not measured.
- **D-10:** Baselines are 1x (lead's recommendation from the spike; smallest files, and the 1-point shift is still
  caught). Comparison: precision 0.9999, perceptual precision 1, applied uniformly; any other tolerance needs a
  measured justification recorded in the manifest.
- **D-11:** Capture is serial within each simulator: each simulator clone captures one picture at a time, while
  several clones per CI job and several jobs run in parallel (D-15; owner decision). This is allowed for the
  screenshot runs only. The approval is documented above each narrow
  `// swiftlint:disable:next no_serialized_test`, as AGENTS.md requires. All other tests stay parallel. Locally,
  `xcodebuild` invocations never overlap (`.planning/codebase/TESTING.md`).
  *Amended 2026-11-15:* a CI job runs no clones; each shard captures on its one simulator (D-15's amendment of that
  day). Several jobs still run in parallel.
  *Amended 2026-11-30:* the approval's recorded scope is "the gate's capture invocations only"
  (`Scripts/visual/run-shard.sh`), so it ends with the gate. Advisory and acceptance captures need their own owner
  approval before they run serially (OQ-7).

### Matrix, run time and storage (owner decision)

- **D-12: scenario inventory and matrix.** From the views, presentations and states in `AppPackage/Sources` and the
  scroll-edge page inventory, the check has about **136 scenarios** (plan 1 confirms the exact list in
  `scenarios.json`; expected range 130 to 150). With D-04's 144 coordinates each, that is **136 × 144 = 19,584
  pictures** before not-applicable reductions:

  | Group | Scenarios (states) | Count |
  |---|---|---|
  | First launch (Phase 18) | age wall unticked, ticked; analytics choice none selected, Minimal, Basic, Full | 6 |
  | Shell | Library title menu open; Library sidebar with empty detail (regular width) | 2 |
  | Home | populated, loading, error | 3 |
  | Front Page | list, grid, loading, empty, error, search with query | 6 |
  | Popular | list, grid, loading, error | 4 |
  | Watched | list, grid, signed out, empty, error | 5 |
  | Toplists | list, grid, period menu open, error | 4 |
  | History | list, grid, empty, clear confirmation | 4 |
  | Search | root with history, root empty, typing with tag suggestions, clear confirmation; results list, grid, empty, error | 8 |
  | Quick Search, Filters, Date Seek | list, empty, word editor, delete confirmation; Filters form, reset confirmation; Date Seek | 7 |
  | Favorites | list, grid, signed out, empty, category menu | 5 |
  | Downloads | list, grid, empty, active and failed items, delete confirmation, retry confirmation; inspector details, error | 8 |
  | Gallery detail | loaded, loading, error, downloading, delete-download confirmation, retry confirmation, rating; iPad gallery sheet | 8 |
  | Detail pages | Previews loaded, loading; Gallery Info; Detail Search list, grid; Archives, Archives insufficient funds; Torrents, empty; Tag Detail; New Dawn; Folder Manager, delete confirmation | 13 |
  | Comments (Phase 18) | list, comment menu, block confirmation, blocked row collapsed, blocked row shown; post empty, post filled, posting warning | 8 |
  | Report form (Phase 18.1) | loading, ready, reason chosen and filled, sending, sent, unavailable, error alert | 7 |
  | Reader | horizontal, vertical, two-page spread, controls shown, slider scrub, page failed, loading, Live Text; reader settings sheet | 9 |
  | Settings | root; Account signed in, signed out, logout confirmation; Blocked Users filled, empty; Login empty, filled, error | 9 |
  | Settings pages | General with Minimal, Basic, Full footers, cache confirmation; Activity Logs list, empty, run picker; Appearance, app icon picker; Reading; Download; Laboratory; About; Site settings loaded, loading/error, confirmation | 16 |
  | App-wide | Error Info sheet; success and failure toasts; app alert | 4 |
  | **Total** | | **136** |

  Not applicable by design, with reasons in the manifest (Claude's call): the Library sidebar and the iPad gallery
  sheet where the width is compact, the compact-only Library title menu where it is regular, the two-page spread
  outside landscape or iPad, and the D-05 skips. These remove a few hundred coordinates at most.
  *Amended 2026-11-30:* the inventory (134 scenarios in `scenarios.json` today) stays, as the list advisory slices and
  acceptance passes choose from (D-35, D-37).
- **D-13: run time (owner decision: "test in parallel to reduce test time"; estimate is Claude's call).** At 1.2 s
  per picture (spike, this machine) up to 2.4 s (an assumed 2× slowdown on GitHub's runners, not yet measured), the
  pictures take about 6.5 to 13 simulator-hours. They run on five hosted Macs at once, each running parallel
  simulator clones (D-15). **Assumption:** two clones per Mac, giving about 1.7× one simulator's throughput (the
  500 ms settle wait leaves the CPU partly idle), so about 8.5 simulators' worth in total. Capture then takes about
  45 to 95 minutes, plus about 30 minutes for the shared build and about 10 minutes per shard to boot and fetch its
  baseline slice: **about 1½ to 2¼ hours per PR**. With three clones per Mac (about 2.4×), if plan 1 shows the
  runner sustains them, about 1¼ to 1¾ hours. Both are well inside the 2-day limit (D-16).
  *Amended 2026-11-15:* the two-clone assumption did not hold on the hosted runner (D-15's amendment of that day).
  On one simulator per shard the ten shards of run 43681082788 took 216 runner minutes, which puts the 72 at about
  26 runner hours, a little over 5 hours at five jobs at once (an estimate from those ten; inside D-16's limit).
  *Superseded 2026-11-30 (D-29):* run A took about 15 hours at four to five jobs at once; no full run is planned any
  more.
- **D-14: storage (owner decision; resolves OQ-2).** At 1x the spike measured 46 to 374 KB for real app screens on
  the iPhone Air (median about 120 KB) and AX5 at about 2.5× the default; iPad pictures are assumed about 2.5× the
  iPhone's area. The baseline is therefore about **5 to 10 GB**, so it is kept out of the app repository:
  - The approved pictures live in **a separate public repository in the EhPanda-Team organisation**, named
    `EhPanda-Team/ehpanda-snapshot` to mirror the existing `ehpanda-fixture` repository (lowercase, singular; the
    fixture repository is private, this one is public by the owner's choice). We create it at execution time with
    the owner's own GitHub sign-in on this machine (owner decision); each push still needs the owner's go-ahead.
  - Claude's calls: the pictures are laid out by device and language so each shard fetches only its slice with a
    shallow, sparse checkout; each owner approval is one commit there; if its history nears 5 GB, a cleanup is
    proposed to the owner rather than done silently.
  - *Planning note (2026-11-07, Claude's call):* GitHub refuses a single push above 2 GB, so one approval is
    pushed as a short series of commits, one per device and language slice, each under 2 GB, ending with an
    approval commit and tag that names the whole set. The owner's go-ahead covers the whole series of that one
    approval. The measured candidate size is shown to him before the first push; GitHub recommends keeping a
    repository under 5 GB, so if the first set already exceeds that, the developer proposes the storage choice
    to him then (19-RESEARCH §6).
  - The approved set's fingerprints (one hash per picture), the snapshot repository commit they came from, and the
    manifest are committed with the test source in the app repository, which is how CAP-17-03's "committed with
    the test source" is met. A run fails if the fetched pictures do not match the committed fingerprints.
  - Each run's actual images are kept only for that run's report; failures upload their baseline, actual and diff
    as a run artifact.
  - *Superseded 2026-11-30 (D-29, D-30, D-40):* no picture is stored between runs, so there is no baseline
    repository, no fingerprints and no storage question. The repository created for it never received a picture.

### CI gate

- **D-15: correction found during this context pass.** The `xcode-27` label used by every workflow is a
  GitHub-hosted runner (job records show runner group "GitHub Actions"), not a self-hosted Mac as the 2026-11-05
  developer default and the discussion prep assumed. Consequences, all Claude's calls:
  - GitHub-hosted jobs stop at 6 hours, so the matrix is split into shards (by device and language, for example)
    that each finish well inside that, five at a time (the free plan's macOS job limit); one build-for-testing job
    feeds them.
  - Inside each shard, one `xcodebuild test-without-building` runs XCTest's parallel testing on simulator clones
    (`-parallel-testing-enabled YES` with a fixed worker count), so there is never more than one `xcodebuild` per
    host. Scenarios are split across enough test classes for the clones to share the work. Plan 1 picks the worker
    count: the largest (starting at 2, trying 3 and 4) that the runner sustains without slowing each clone by more
    than about a quarter, without memory pressure, and without changing any picture between runs. The chosen
    number and its measurement go in the manifest. Memory pressure means the `critical` level; `warn` is recorded
    but does not exclude a count (lead's technical call after run 42455556948, where every hosted run sat at `warn`
    under two clones already).
  - The runners keep nothing between runs, so each shard fetches its slice from `ehpanda-snapshot` (D-14).
  - Baselines are recorded and compared on the same runner image and simulator pins (iPhone Air and the pinned iPad
    model, iOS 27.0, the Xcode build in the manifest; drift fails the run); local runs are advisory. Plan 1 measures
    the per-picture time and run-to-run identity on the hosted runner before the full matrix is recorded.
  - Standard hosted runners are free for public repositories; plan 1 confirms `xcode-27` is a standard one.
  - **Amended 2026-11-07 (owner decision: "We can make it 10 or 20 Macs, just consider retrying and error
    handling").** GitHub's standard hosted runners on the Free, Pro and Team plans run at most 5 macOS jobs at once
    (Enterprise 50); further jobs queue. Claude's calls under that message:
    - The matrix is split into **20 smaller shards**: 5 run at once and the rest queue automatically, so one
      failure costs little. Running more than 5 at once needs GitHub Enterprise or a limit increase through
      GitHub support; the capture time estimate in D-13 is therefore unchanged by the extra shards, which add
      only their own boot and fetch time.
    - **Per-picture retry:** a picture that differs or times out is captured and compared once more before it
      counts as failed; every retry goes into a flake log that the report shows.
    - **Per-shard retry:** a shard that crashes, times out or loses its runner is re-run automatically once, then
      reported. Only such infrastructure errors trigger the re-run; picture changes are counted by the aggregate
      job, so they never do. *Planning note (Claude's call):* the re-run is a retry job in the same workflow run
      that repeats only the shards with an infrastructure error, not GitHub's "re-run failed jobs", whose
      `workflow_run` trigger works only from the default branch and so could not be proven before merge.
    - **Fail-fast off:** one shard can never cancel the others.
    - **Aggregate job:** a final job merges the per-shard results, separates real picture changes from
      infrastructure errors (and environment drift) in the report, and fails with a clear summary of each.
    - **Timeouts:** each shard has its own timeout well under GitHub's 6-hour cap, set from the measured cost.
    - **Assignment:** shards are assigned deterministically and balanced by measured cost, so the same commit
      always gives the same shards.
  - **Amended 2026-11-15 (the owner's decision, after the ten-shard proof run 43681082788).** The gate runs each
    shard on its one prepared simulator, with XCTest's parallel testing off: worker count 1 in `snapshot-cost.json`
    and `snapshot-shards.json`. This replaces the worker-count rule above and D-13's two-clone assumption.
    - **Measured on the hosted runner:** two clones gave no gain (run 42577585956, speed-up 0.82) and overloaded it.
      Run 43670819839, ten shards on two clones: load average 320 or more when the tests began and 570 to 1,000
      after, the app's main thread stalled about 7,400 s, two jobs cancelled, three tests cut at their time
      allowance. Run 43681082788, the same ten on one simulator each: every shard passed at its first attempt,
      835 s of stalls, 216 runner minutes instead of 379.
    - **Scope of the approval:** the gate's capture invocations only, documented in `Scripts/visual/run-shard.sh`
      and above `SnapshotMatrixCase`. Every other test stays parallel, and several gate jobs still run at once.
    - **Plan:** still one process per shard, 72 shards (owner decision: a shorter shard loses less to a cut), with
      the cost table re-measured for one simulator: about 24 estimated minutes for an iPhone shard and about 26 for
      an iPad shard. The iPad shard IDs swapped halves (landscape `s37` to `s54`, portrait `s55` to `s72`).
    - **Measuring clones again:** a dispatched candidate run may name more workers (input `workers`); the plan
      stays that of one simulator.
  - *Superseded 2026-11-30 (D-29, D-30):* there is no PR gate and no 72-shard plan. If a dispatched advisory run
    reuses the hosted shard machinery, its measured lessons carry over: one simulator per job, retries only for
    infrastructure errors, fail-fast off.
- **D-16: run limits (owner decision).** One full check may take up to 2 days before options go back to the owner.
  The check runs on every PR and every release (17-CONTEXT D-13); weekly dependency-update PRs wait for it too.
  Superseded runs of the same PR are cancelled.
  *Superseded 2026-11-30 (D-29):* the owner judged even a weekly full run too heavy, and nothing runs the full
  matrix any more.
- **D-17: approval.** Candidates are recorded only by an explicit candidate run. Agents pre-check every picture first
  and record their findings; the owner then reviews and approves the whole set once. How he reviews about 19,600
  pictures is OQ-4 (low priority; recommendation: a short packet). Approval is tied to the committed fingerprints.
  *Superseded 2026-11-30 (D-29, D-37):* there is no baseline approval. The agent pre-check (`snapshot_precheck.py`)
  moves to the acceptance pass, where the owner reviews the flagged pictures of a new language.
- **D-18:** The report is a static, offline HTML page (no remote scripts or fonts), grouped by screen, with
  baseline/actual/diff and filters for language, text size, device, orientation and appearance. A controlled
  regression (a one-point change to one token) is proven red, then restored green; both runs are kept (17-CONTEXT
  D-14).
  *Amended 2026-11-30 (D-34):* the report compares base with head instead of baseline with actual, shows only
  changed pictures sorted by size of change, and keeps the filters. The controlled regression is shown as a change
  the report surfaces, since the report never fails a run.
- **D-19:** The native visual policy tests (17-09-T2: cold entry and live text-size changes, rotation, title and
  search behaviour at standard, AX1, AX3, AX5) stay XCUITests and run in the gate as their own job; they test
  transitions, which snapshots do not.
  *Amended 2026-11-30 (D-33):* they leave the gate and run nightly on both devices.

### Daily live-parsing check (VIS-19-01; owner decision; lead decision)

- **D-20:** A scheduled GitHub Actions workflow runs once a day (plus manual dispatch). It fetches, as a guest, the
  pages EhPanda reads and runs the app's own parsers on them through the app's own request types: Home front page,
  search results, Popular, Toplists, a gallery page with comments, the reader page and its image data, the tag
  suggestion data, and the native Report form page.
- **D-21: read-only.** It never sends a report, comment, vote, favourite, rating, setting change or sign-in. Claude's
  call: read queries that the site's API takes as JSON POST (`gdata` metadata, and `imagedispatch` where the reader
  path needs it) count as reads and are allowed; an allowlist of request types enforces this, and a test fails if a
  state-changing request type is reachable from the check.
  *Narrowed at planning (2026-11-07, within Claude's call):* the check sends **GET requests only** and never a POST.
  None of the D-20 pages needs `gdata` or `imagedispatch` (the guest reader path reads each page's image URL by
  GET), so the allowlist admits GET request types only and the test fails if any POST is reachable.
- **D-22: reporting.** On a failure it opens or updates one GitHub issue per page, naming the page and what the
  parser expected; the next clean run closes it. Issues and logs never carry page content, images, gallery titles,
  gallery IDs, cookies or account details, because the repository is public. Claude's call: one issue per page with a
  stable title and a label; logs print only page name, HTTP status and the failed expectation.
- **D-23:** A Cloudflare challenge, an E-Hentai IP ban page, a timeout or a 5xx is "could not reach the page", never a
  parser failure, so a block never opens a false "parser broken" issue. Claude's call: after three such days in a row
  the check opens one "live check cannot reach the site" issue, which closes on the next reached run.
- **D-24:** Signed-in pages (Watched, Favorites, ExHentai) are covered by saved fixtures until the owner supplies a
  sign-in kept as a GitHub secret; the workflow skips them while the secret is absent (which account, OQ-5).
- **D-25: runner-IP probe, first task.** A one-off manually dispatched job on the hosted runner fetches the front
  page, Popular and one gallery page (three GETs, normal delays) and records only status codes, whether Cloudflare
  challenged (`cf-mitigated`), and whether the parser succeeded. It needs a push, so it waits for the owner's OK to
  push (OQ-6). If GitHub's machines are blocked, OQ-3 is asked.
- **D-26: desk check (2026-11-07), recorded for the probe.**
  - `e-hentai.org` (guest gallery pages) and `exhentai.org` now resolve to Cloudflare addresses and answer with
    `server: cloudflare`; Phase 12 had seen only the forum host behind Cloudflare. `api.e-hentai.org` (the JSON API)
    and the thumbnail and image hosts are not behind Cloudflare.
  - Three guest GETs from the development machine (front page with an app-like `CFNetwork` user agent, Popular,
    front page with curl's user agent) all returned 200 listing pages with no challenge, so the site does not filter
    by user agent today.
  - The app sends no custom user agent: every request uses URLSession's default (`EhPanda/<build> CFNetwork/…
    Darwin/…`); only the sign-in replay sends the challenge web view's agent (Phase 12). Running the real request
    types in the check gives it the app's own identity.
  - Whether Cloudflare challenges cloud-datacenter addresses is a per-site setting that only a probe from the runner
    reveals. Public bug reports from other open-source E-Hentai clients (2023 to 2026) show Cloudflare 403
    challenges on the forum sign-in and on ExHentai, ExHentai requiring a "clean" address, and E-Hentai's own
    temporary IP bans after heavy use; none found was about GitHub runners and guest pages. Risk: medium.

### Carried project rules

- **D-27:** SwiftLint as error, no suppressions without permission; every `.xcstrings` key filled for six locales;
  tests parallel by default (AGENTS.md); agent-run UAT where no hardware or owner judgement is needed; closing gates
  need zero failures and zero Repetition nodes. Release builds contain no capture code, fixtures, test assets or
  SnapshotTesting linkage (success criterion 8; 17-14 T2's scan stays green).
- **D-28:** Rewrite `Scripts/visual/README.md`: drop the removed "Visual capture" workflow and the per-coordinate
  `run-regression.py` flow, describe this phase's in-process runner, sharded CI gate and report, and point at the
  current fixture index `website-capture-20261104.json` (11 fixture versions). The fixture repository's commits
  `8ee4fc2` and `f71d108` were pushed on 2026-11-05, so R4-3 is resolved; with the marketing export dropped, nothing
  in this phase needs it.
  *Amended 2026-11-30 (D-31 to D-37):* the rewrite describes the deterministic PR checks, the nightly policy tests,
  the advisory report and the acceptance pass, not a sharded gate.

### Screenshot check redesign (owner decision, 2026-11-30)

- **D-29:** The stored-baseline screenshot gate is dropped. The owner's words: "even the pr gate, ~6,300 to 7,400 pics, is a huge number for snapshot tests because it became flaky after adopting liquid glass design language. and even running it weekly should be considered a heavy task", and "the result will be unreliable because i assume it will fail every week". The records add that the cost is upkeep more than random flakiness. Hosted runs A and B of one commit gave byte-identical pictures for 18,651 of 18,828 keys (99.06%), with 106 of 134 scenarios fully identical and 129 of the 177 differences in eight scenarios (`reader-controls`, `reader-slider-scrub` and the six first-launch pages on the iPad). But every UI change would need a new approval of the whole set, the baseline drifts with the hosted runner image, local runs (iOS 27.2) cannot reproduce hosted ones (iOS 27.0), and no full hosted run has ended green (run A failed; run B was cancelled and hit the gate's `--attempt 4` defect, leaving 22 coordinates with no result). Supersedes D-13 to D-17 and the gate parts of D-04, D-14 and D-15.
- **D-30:** What goes with the gate. The `pull_request` trigger of `.github/workflows/snapshot-gate.yml`, which today fails at once without `fingerprints.json`; the compare mode and the approved-baseline path (`fingerprints.json`, `Scripts/visual/snapshot_publish.py`, `Scripts/visual/snapshot_fetch.py`, their tests and `Scripts/visual/snapshot-repo-README.md`); the 72-shard every-PR plan as a gate input; `actions-tool/require-snapshot-gate.sh` and its tests; `GateOffTests` and the other gate-only workflow tests. Records that assume the gate are updated: `20-11-GATE.md` and the four accepted-deferred threats in `19-SECURITY.md`. The planner confirms the list by search at planning time and keeps anything the advisory report (D-34) or the acceptance pass (D-37) reuses; the `--attempt 4` defect is fixed only if the advisory runner keeps that retry path. Plans 19-12 and 19-13, the remaining tasks of 19-28 (the A-to-B classification and fixes) and all of 19-29 are superseded, not executed; their records stay as history.
- **D-31:** Every PR is gated by deterministic checks only, all blocking: the existing reducer and feature tests; the string catalog checks (every key filled for every locale, format arguments); the catalog text-measurement check (D-32); and the hosted layout tests in `AppPackage/Tests/HostedViewTests` as regression pins for defects already found. No PR check compares pixels or reads a stored picture. The hosted tests are not full-matrix coverage: they cost about 1.1 s per case (144 cases in 158 s, 19-31), so every scenario in every language and text size would take tens of hours; the locales a pin runs in come from D-32, not a hardcoded list.
- **D-32:** A catalog text-measurement check is added: a fast test, with no hosted view, that measures each string's rendered width per shipped locale at the text style its view uses, and picks for each key the widest locale and, once such languages ship, one right-to-left and one tall-script locale. The hosted pins and the advisory slices use those picks. How a key maps to its text style and how width is measured are for research and planning.
- **D-33:** The native visual policy tests (D-19) leave the gate and run nightly, non-blocking, in `.github/workflows/ui-tests.yml` on both iPhone and iPad, so AGENTS.md's standard, AX1, AX3 and AX5 checks keep running on both devices. `UITests-iPad.xctestplan` selects nine tests today and none of this class, so the class is added there. The gate job's single retry for a runner hang classed as the simulator's (`Scripts/visual/snapshot_infra.py`) moves with them; a real failure still fails the nightly run.
- **D-34:** Pixel capture becomes an advisory base-versus-head report that never blocks. One run builds the base commit (by default the merge base with `develop`) and the head commit, captures the same slice of both on the same simulator, discards a warm-up capture, captures head twice to measure the noise floor, and compares key by key under D-10. Keys present on only one side (added or removed scenarios) are listed as their own class, and the report warns when test-target sources differ between the two commits. The D-18 report shows only changed pictures, sorted by size of change. Nothing is stored between runs: no baseline, no approval, no fingerprints, and no environment pin across runs, because both sides share the run. `Scripts/visual/snapshot_variation.py` grows from its one-commit form, which exits 1 on a one-sided key and writes JSON only. It runs locally through `Scripts/visual/run-snapshot-local.sh` or by dispatch; it has no PR trigger. The full-page heights and the `page-height` check (D-08) carry over to these captures.
- **D-35:** An advisory slice is chosen per run by screen group. The default per scenario is English, Large, light, portrait on iPhone and on iPad, plus one stress coordinate that stacks the risky settings: German, AX5, dark, on iPhone. A run adds coordinates when the change needs them, such as a right-to-left language for a mirroring fix or landscape for a rotation fix. A change that can reach any screen takes every scenario at the default, about 391 coordinates per side.
- **D-36:** `[auto]` The advisory report runs on request, and the verification of every phase or quick task that changes UI must include one run over the screen groups it touched, with the report linked from that verification record. It is not triggered automatically on PRs. The alternative, an automatic run on every PR that touches views or catalogs (about 2 hours each), was not chosen because the owner ruled out heavy recurring runs (19-DISCUSSION-LOG.md).
- **D-37:** `[auto]` Before a new language ships, a one-off acceptance pass captures every scenario in that language at Large and AX5 (about 500 pictures; the devices and orientations are the planner's call), runs them through `Scripts/visual/snapshot_precheck.py`'s machine checks (truncated and untranslated text, `19-13-PRECHECK.md`), and the owner reviews the flagged pictures and decides whether the language ships. The pass for the first right-to-left language also checks mirrored layout. No picture is kept; the set lives only as that run's artifact. Adding languages is roadmap work outside this phase; this phase delivers the pass and its documented procedure.
- **D-38:** `[auto]` VIS-18-01, CAP-17-02 and CAP-17-03 are amended within v3, not moved out: they describe deterministic PR checks, nightly policy tests, the advisory report and the acceptance pass instead of a committed baseline and a full matrix on every PR and release. ROADMAP success criteria 1 to 4 are replaced by four that match D-31 to D-37 (the PR checks; the nightly policy tests on both devices; the advisory report with its noise floor, one-sided keys, test-code warning, a controlled one-point change it surfaces, and the UI-verification rule; the acceptance pass with the owner's recorded review). Criteria 5, 6 and 8 stay, and criterion 7 follows D-28's amendment. A Phase 19 plan edits ROADMAP.md and REQUIREMENTS.md.
- **D-39:** Phase 20's records are amended to match. Step (f) item 1's PAL store screenshots cannot come from a Phase 19 reference set: the baseline was 1x (420 by 912 on the iPhone, D-10), below App Store Connect's sizes (1179 by 2556 or 1206 by 2622 for the iPhone, 2064 by 2752 for a 13-inch iPad, a device this phase never captured). They are captured at store size through Phase 17's capture harness and kept in `ehpanda-assets`. Step (f) item 2 (the release relying on Phase 19's screenshot check) is removed, and Phase 20's "Depends on" line is relaxed accordingly. A Phase 19 plan edits the records only; the capture stays Phase 20 work.
- **D-40:** `EhPanda-Team/ehpanda-snapshot` is deleted after the gate and its publish and fetch scripts are gone (owner decision 2026-11-30, "Delete it later"). It never received a picture: three commits holding only its README, AGENTS, CLAUDE and `.gitignore` files. Deleting it is the phase's last step, with the owner's confirmation at that time, through the owner's own organisation-admin sign-in; the local checkout beside this repository goes with it.
- **D-41:** Not part of the redesign and unchanged: the daily live-parsing check (D-20 to D-26), the capture method and tolerance (D-07 to D-10), the scenario inventory (D-12), preview review (17-15) and Release isolation (D-27, success criterion 8). The fixes for the eight unstable scenarios named in D-29 are not planned for their own sake; they are taken up only if the advisory noise floor shows them getting in the way.
- **D-42:** V-11 (the hosted proof of the nightly UI tests) is closed by making the tests stable on the hosted runner, not by accepting their failures: each recorded failure is diagnosed to a class (load timing in a test, an app defect, a runner or simulator lost under CPU starvation, a lost runner machine) and fixed at its root. No test gets a retry, no wait or limit is raised, and the lifecycle rerun already allowed for the UI tests workflow (a failed XCTest app-lifecycle operation, one rerun, at most 3 tests) stays as it is. The work is 19-48 to 19-50. The phase stays open until a hosted run shows the result (V-11, V-19).
- **D-43:** The daily live check (D-20 to D-26) stays as decided, and a run that does not finish names why. The test writes `results.json` after each page; the script reads one fixed failure class from the result bundle (D-22: no URL, page text or response body is printed or uploaded) and fails the run without touching an issue. No retry is added. 19-48.

### Claude's Discretion

Within the decisions above: scenario file layout and naming; how a scenario declares its state; shard boundaries;
whether orientation, text size and appearance change in process or per test configuration (language changes per
process); the iPad model (pinned with the iPhone Air, runtime and Xcode build in the manifest; drift fails the run);
the manifest and report formats; the live check's schedule time, request pacing and issue wording within D-22.
Added 2026-11-30, within D-31 to D-37: whether the advisory run is a local script, a dispatched workflow or both;
how the report ranks a change by size; the text-measurement method of D-32; the devices and orientations of the
acceptance pass; and the order of the new plans, except that the repository deletion (D-40) comes last.

### Open questions for the owner

Plain-language versions with options are in the owner handoff.

- **OQ-1, matrix size: resolved** (D-04; owner decision).
- **OQ-2, where the approved pictures are kept: resolved** (D-14; owner decision): a separate public repository,
  `EhPanda-Team/ehpanda-snapshot`.
- **OQ-6, the runner-IP probe's go-ahead** (D-25): next open item; asked, the owner's answer is pending.
- **OQ-4, how the owner reviews about 19,600 pictures** (low priority; *planning default, 2026-11-07:* the short
  packet below, which the owner may change at the approval checkpoint): a short packet (each screen and state once,
  plus everything agents flagged and the not-applicable list), the full report, or the designer first.
  Recommendation: the short packet. *Moot 2026-11-30 (D-29):* there is no baseline approval.
- **OQ-7, serial capture for the advisory and acceptance runs** (asked at the plan that builds the runner): AGENTS.md *Resolved 2026-11-30 (owner decision): `serial`*
  requires the owner's explicit approval for serialized tests, and D-11's approval covers the gate's captures only.
  Options: approve serial capture for these runs, scoped and documented the same way; or capture them with the
  default parallel testing and accept the measured overload risk (D-15's 2026-11-15 amendment). Recommendation:
  approve the scoped serial capture. Auto mode did not decide this, because only the owner can grant it. The owner's words: "One at a time".
- **OQ-3, if E-Hentai blocks GitHub's machines** (asked only if the probe shows a block): run the daily check on the
  owner's Mac on a timer, register that Mac as a GitHub runner, or keep only saved fixtures. Recommendation: the Mac
  timer.
- **OQ-5, which account the later sign-in secret uses** (later): a separate account made for the check, the owner's
  own account, or none. Recommendation: a separate account.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Scope and requirements

- `.planning/ROADMAP.md`: Phase 19 (scope items 1 to 9, success criteria 1 to 8, plan outline) and the split map at
  the end of the Phase 18 section.
- `.planning/REQUIREMENTS.md`: VIS-18-01 (with its 2026-11-06 amendment), VIS-19-01, CAP-17-01 to CAP-17-06,
  MKT-18-01 (what was dropped).

### Screens to cover and their copy

- `.planning/phases/18-in-app-3-0-readiness-age-wall-analytics-choice-comment-moder/18-CONTEXT.md` and `18-UI-SPEC.md`
  (frames 01 to 22).
- `18-COPY-FIRST-LAUNCH.md`, `18-COPY-MINIMAL.md` (its revision precedence), `18-COPY-COMMENTS.md` in the same
  directory.
- `.planning/phases/18.1-native-report-form/`: the native Report form and its states.
- `.planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md`: the page inventory
  the scenario list is checked against.

### Phase 17 decisions and moved plans

- `.planning/phases/17-localized-screenshot-capture-harness/17-CONTEXT.md` (D-07, D-11 to D-14), `17-RESEARCH.md`
  ("Complete Coverage Inventory"), and the superseded plans 17-08 to 17-15 and 17-20.

### Rules

- `AGENTS.md`: test parallelism, simulators, accessibility navigation and search, scroll-edge policy, dialog
  placement.
- `.planning/codebase/TESTING.md`: no overlapping `xcodebuild` on one host.

### Code and tooling

- `AppPackage/Sources/VisualSnapshotSupport/`, `AppPackage/Tests/VisualSnapshotTests/` (`scenarios.json` holds only
  the `home-populated` tracer today), `AppPackage/Tests/VisualTests.xctestplan`.
- The spike: `AppPackage/Tests/VisualSnapshotTests/HostedSnapshotSpikeTests.swift` in the `snap-spike` worktree
  (throwaway; its host-window, settle and capture helpers are the reference for D-08); data in
  `/tmp/ehp19-snapspike/hosted/` while it lasts.
- `AppPackage/Sources/NetworkingFeature/` (request types, `isCloudflareChallenge`), `AppPackage/Sources/ParserFeature/`.
- `.github/workflows/test.yml`, `deploy.yml`, `deploy-beta.yml`, `dependencies.yml`, `.github/dependabot.yml`.
- `Scripts/visual/README.md`, `Scripts/visual/verify-release.py`.

### Added for the 2026-11-30 amendment

- `19-27-VARIATION.md` (runs A and B, their counts, the gate's `--attempt 4` defect), `19-27-SUMMARY.md`,
  `19-31-INVESTIGATION.md` and `19-31-SUMMARY.md` (a defect a picture found, then pinned by a hosted test),
  `19-13-PRECHECK.md` (the machine checks the acceptance pass reuses), `19-FULL-PAGE-CAPTURE-DESIGN.md` (heights),
  all in this directory.
- `.github/workflows/snapshot-gate.yml` (the `pull_request` trigger and compare mode D-30 removes),
  `.github/workflows/ui-tests.yml` (nightly, the policy tests' new home), `UITests-iPad.xctestplan`.
- `Scripts/visual/snapshot_variation.py`, `Scripts/visual/snapshot_precheck.py`, `Scripts/visual/run-snapshot-local.sh`,
  `Scripts/visual/snapshot_infra.py`, `Scripts/visual/snapshot_publish.py`, `Scripts/visual/snapshot_fetch.py`,
  `actions-tool/require-snapshot-gate.sh`, `Scripts/visual/test_snapshot_gate.py`.
- `AppPackage/Tests/HostedViewTests/` (the pins of D-31; `FrontPageCellPageCountTests.swift` is the largest example).
- `.planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-CONTEXT.md` (D-04 and step (f))
  and `20-11-GATE.md` in the same directory, for D-39 and D-30.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets

- `VisualSnapshotSupport`: `PublicVisualFixtures` (synthetic galleries, fixed date `1_735_689_600`, fixture IDs
  `home-finite`, `comments-finite`, `downloads-finite`, `reader-vertical-finite`), `RenderSettlement`,
  `FullContentHost`, `RenderedContentInspection`.
- The spike's `withDependencies` setup (`context = .preview`, `cookieClient = .previewLoggedIn`, fixed date,
  incrementing UUIDs) and its host/settle/capture helpers.
- `GalleryLayoutPicker` (`GalleryListDisplayMode.row` / `.grid` per scope): one setting gives every list page its
  list and grid scenarios.
- `AppError` cases (`networkingFailed`, `parseFailed`, `notFound`, `loginRequired`, `ipBanned`, …) drive the error
  scenarios and the live check's "could not reach" classification (D-23), with `isCloudflareChallenge`.
- Request types for the live check: `FrontPageGalleriesRequest`, `SearchGalleriesRequest`, `PopularGalleriesRequest`,
  `ToplistsGalleriesRequest`, `GalleryDetailRequest`, `GalleryPreviewURLsRequest`, `ThumbnailURLsRequest`,
  `GalleryNormalImageURLsRequest`, `GalleriesMetadataRequest`, `TagTranslatorRequest`, `ReportFormRequest`.

### Established Patterns

- The package is iOS 27 only, so the parsers run in an iOS simulator on a macOS runner, like `test.yml`.
- `test.yml` installs the iOS platform with retries, pins `iPhone Air` on iOS 27.0, and uploads the result bundle.
- Persisted settings are `@Shared` v1 models edited in place; scenarios set them through dependencies, not
  migrations.

### Integration Points

- New workflows: the sharded screenshot gate (PRs and releases) and the scheduled live check; both separate from
  `test.yml`.
- `scenarios.json` grows from one tracer to the D-12 inventory, with not-applicable reasons per coordinate.

### Added 2026-11-30, for the redesign

- The hosted layout tests are not locale-neutral yet: `LaidOutElements.swift` pins `en_US`, no test sets a layout
  direction, `FrontPageCellPageCountTests.swift` lists its six locales by hand and assumes left-to-right, and
  `HostedView.swift` settles for a fixed 0.2 s. `AccessibilityElements.swift` turns on the accessibility tree through
  a private symbol and silently does nothing if it is missing. A few tests read pixels (ink) as well as geometry.
  D-31 and D-32 need these points handled where a pin runs in more than one locale.
- `snapshot_variation.py` already pairs two runs key by key and compares them with the matrix's own comparison
  (`VariationComparisonTests`, `HostedWindowCapture.compare`); D-34 extends it to two commits.
- The gate's native policy job and its hang retry live in `snapshot-gate.yml`; `ui-tests.yml` is already nightly
  and non-blocking.

</code_context>

<specifics>
## Specific Ideas

- The owner expected "hundreds of reference pictures" and said "swift-snapshot-testing snapshots won't take so much
  space": the size options are given in pictures and gigabytes so he can pick against that.
- The public issue must be useful without content: "Toplists: expected a gallery table with at least one row, found
  none" is the shape; never a title or link to a gallery.
- 2026-11-30: the owner first rejected a two-tier gate (about 6,300 to 7,400 pictures per PR, a thin slice per
  language at release) for the reasons quoted in D-29, then asked whether the base-versus-head review needs a
  baseline that would bring the large number back. It does not: both sides are rendered fresh in one run (D-34).

</specifics>

<deferred>
## Deferred Ideas

- The 384 marketing export, the final gallery selection, the iPad marketing set and the six-per-period Toplists
  fixtures (dropped, owner decision).
- The live check for signed-in pages, until the owner supplies the secret (D-24).
- Native tag management and tag context menus are future milestones (TAG-01, TAG-02), not covered until they exist.
- Added 2026-11-30: an automatic advisory run on every PR that touches views or catalogs (not chosen, D-36); a
  small pixel canary over the byte-stable scenarios as a later option only, since it would bring back baseline
  upkeep; adding new languages themselves (roadmap work after this phase).

</deferred>

---

*Phase: 19-visual-regression-marketing-export*
*Context gathered: 2026-11-07; matrix and baseline store decided (owner decision); OQ-6 next, OQ-4 low
priority, OQ-3 conditional, OQ-5 later*
*Amended 2026-11-30: stored-baseline gate dropped, D-29 to D-41 (owner decision); needs replanning; OQ-7 open*
