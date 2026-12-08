# Project Retrospective

*A living document updated after each milestone. Lessons feed forward into future planning.*

## Milestone: v3.0.0 Dependency Reduction & Modernization

**Shipped:** 2026-12-09
**Phases:** 21 | **Plans:** 365 | **Sessions:** not recorded

### What Was Built
- Dependency swaps at parity: in Phase 1 SwiftyOpenCC moved to the team's fork, UIImageColors to a local `ImageColors` module, SwiftCommonMark to swift-markdown, DeprecatedAPI was inlined and Colorful became ColorfulX; native replacements followed for WaterfallGrid (Phase 2) and SwiftUIPager (a paging `ScrollView`, Phase 3), both behind spikes that closed GO.
- All 44 requests moved to typed-throws async/await with frozen transport, parse and error parity, leaving the source tree Combine-free; TCA pinned with both 2.0 deprecation traits and all 66 surfaced deprecations migrated (Phase 4).
- Container-native adaptive layout with no `DeviceUtil`, `GeometryReader` or `TouchHandler`, rotation left to iOS, one privacy mask per presentation root, injected clients in place of global helpers, a structured error surface and the SwiftLint capstone at error (Phases 5 to 11).
- Cloudflare login restoration, deep links through one `GalleryURLParser` with a UI-test target, TelemetryDeck analytics, continued background downloads through `BGContinuedProcessingTask`, and bounded Dynamic Type and assistive-technology accessibility (Phases 12 to 16).
- The screenshot capture foundation and the 192-coordinate website set (Phase 17), then the 3.0 readiness work: the first-launch age wall and analytics choice, comment moderation with a native report form and the reader page-tracking rework (Phases 18 and 18.1).
- Visual-regression checks in four parts plus a daily live-parsing check (Phase 19), and AltStore PAL distribution: the marketplace build, notarization and publishing in CI, the listing and store screenshots, the real-device checks and the final analytics revision with install source (Phase 20).

### What Worked
- Spike gates before risky swaps: both native swaps closed GO, and the reader swap passed all 16 parity rows on device before SwiftUIPager was removed.
- Freezing behavior first: fixture targets (Phase 1, Wave 0) and offline characterization of every request family (Phase 4) made the swaps and the async rewrite provable at parity.
- Recording scope changes as dated owner decisions: requirements were amended to what shipped with the earlier text kept, and moved work was recorded as moved, never as satisfied.
- Verification held up: all 21 phases verified, 45/45 v1 requirements Complete, and no open UAT scenario left at the close.

### What Was Inefficient
- Phase 15 took 77 plans (2026-07-27 to 2026-08-19); its UAT recorded 7 issues, and the gap-closure rounds kept returning to the same shapes.
- Phase 19's requirement was amended on 2026-11-06, 2026-11-07 and 2026-11-30, and the phase was reopened on 2026-11-30 for 16 more plans (19-32 to 19-47); the separate snapshot repository it had created was deleted in 19-47.
- Phase 5's July UAT passes for truths 9 and 10 were invalidated when later fixes replaced the code, so the phase needed a new check in December before the close.
- The milestone audit took three rounds, and the close still met 70 open items (12 debug sessions, 27 quick tasks, 3 UAT files and 28 deferred items) that were acknowledged rather than resolved.

### Patterns Established
- Spike-gated, all-or-nothing owner gates for swaps that touch core reading UX.
- Characterization tests first, then the rewrite against them.
- Closing gates require zero failures and zero test Repetition nodes; a retried green result is not a first-try pass.
- Requirements amended in place with dated owner decisions and the earlier text kept.
- A Release isolation scan shows that Release builds carry no capture code, fixtures or test assets.
- Human checks persist as UAT tests, and checks the owner defers become named follow-ups.

### Key Lessons
1. Re-verify a phase when later work replaces code its verification relied on; Phase 5 found this only at the milestone audit.
2. Keep each SUMMARY's requirements list complete: six requirements (DEP-04, UIARCH-02, LINT-01, CAP-17-05, MKT-18-01, ANALYTICS-02) showed as partial in the audit only because no SUMMARY listed them.
3. Pin documented inventories with tests: in Phase 15, documentation claims drifted from the code across several rounds until `DownloadSourceInventoryTests` made the drift fail the build.
4. Settle a phase's requirement before a large execution: Phase 19's three amendments cost a reopen and 16 more plans.
5. Plan human-only checks around the tools they need: Phase 19's preview render needed the owner to approve Xcode's MCP bridge and was deferred as a follow-up.

### Cost Observations
- Model mix: not recorded in the planning files
- Sessions: not recorded
- Notable: 3,423 commits on develop from the requirements commit (2026-07-09) to the close base, over 21 phases and 576 tasks.

---

## Cross-Milestone Trends

### Process Evolution

| Milestone | Sessions | Phases | Key Change |
|-----------|----------|--------|------------|
| v3.0.0 | not recorded | 21 | First GSD milestone: spike gates, characterization before rewrites, dated owner decisions as requirement amendments |

### Cumulative Quality

| Milestone | Tests | Coverage | Zero-Dep Additions |
|-----------|-------|----------|-------------------|
| v3.0.0 | not measured | not measured | not recorded |

### Top Lessons (Verified Across Milestones)

1. None yet: v3.0.0 is the first milestone recorded here.
