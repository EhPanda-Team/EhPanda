# Roadmap: EhPanda

## Milestones

- ✅ **v3.0.0 Dependency Reduction & Modernization** - Phases 1-20, with 18.1 inserted (shipped 2026-12-09)

## Phases

<details>
<summary>✅ v3.0.0 Dependency Reduction & Modernization (Phases 1-20, 18.1) - SHIPPED 2026-12-09</summary>

- [x] Phase 1: Isolated Dependency Modernization (9/9 plans), completed 2026-07-10
- [x] Phase 2: Native Masonry Grid Swap (spike-gated) (4/4 plans), completed 2026-07-11
- [x] Phase 3: Native Reader Paging Swap (spike-gated) (5/5 plans), completed 2026-07-12
- [x] Phase 4: Concurrency & Framework Migration (14/14 plans), completed 2026-07-12
- [x] Phase 5: Adaptive Layout & Universal Orientation (18/18 plans), completed 2026-07-13
- [x] Phase 6: GalleryList Rename (0/0 plans), completed 2026-07-13
- [x] Phase 7: Root Privacy Mask & Auto-Lock Removal (12/12 plans), completed 2026-07-14
- [x] Phase 8: Architecture Hygiene & Client Seams (18/18 plans), completed 2026-07-14
- [x] Phase 9: Correctness & Structured Error Handling (13/13 plans), completed 2026-07-16
- [x] Phase 10: UI Polish (12/12 plans), completed 2026-07-20
- [x] Phase 11: Infra Refactor & Lint Capstone (32/32 plans), completed 2026-07-22
- [x] Phase 12: Cloudflare Login Restoration (6/6 plans), completed 2026-07-23
- [x] Phase 13: Deep Link Hardening (10/10 plans), completed 2026-07-23
- [x] Phase 14: Analytics Instrumentation (TelemetryDeck) (18/18 plans), completed 2026-07-27
- [x] Phase 15: Continued Background Downloads (77/77 plans), completed 2026-08-19
- [x] Phase 16: Accessibility (Dynamic Type + Assistive Technology) (26/26 plans), completed 2026-09-23
- [x] Phase 17: Screenshot Automation, Visual Regression & OS 27 Modernization (13/13 plans), completed 2026-11-05
- [x] Phase 18: In-App 3.0 Readiness: Age Wall, Analytics Choice, Comment Moderation & Reader Rework (12/12 plans), completed 2026-11-06
- [x] Phase 18.1: Native report form (INSERTED) (5/5 plans), completed 2026-11-07
- [x] Phase 19: Visual Regression & Daily Live-Parsing Check (46/46 plans), completed 2026-12-08
- [x] Phase 20: 3.0 Distribution: Marketplace Build, Notarization, Listing & Release Checks (15/15 plans), completed 2026-12-05

Full phase details: [milestones/v3.0.0-ROADMAP.md](milestones/v3.0.0-ROADMAP.md). Requirements: [milestones/v3.0.0-REQUIREMENTS.md](milestones/v3.0.0-REQUIREMENTS.md). Phase records: `milestones/v3.0.0-phases/`.

</details>

## Future milestones (after 3.0)

Recorded 2026-11-06 (owner decision; product lead decision). These items do not change the 3.0 scope and have no phase yet; they are TAG-01 and TAG-02 under v2 Requirements in `milestones/v3.0.0-REQUIREMENTS.md`.

- **Native tag management page**: EhPanda's own screen for watched and hidden tags, replacing the E-Hentai My Tags web page that Account settings opens today. This closes the last feature reachable only through the website; the remaining web pages (the sign-in and E-Hentai settings globe shortcuts, the Cloudflare check page, the report page fallback) are optional or required by the site.
- **Tag context menu actions**: long-pressing a tag on a gallery page offers its actions in a menu; today voting is only through the buttons on the tag.
- **Loading skeletons everywhere** (recorded 2026-11-12, owner decision; product lead decision): every page that loads shows a skeleton of its content while it waits, Live Text included, instead of a spinner or an empty page. Deferred: it never blocks 3.0. It is LOAD-01 under v2 Requirements.

## Progress

| Phase | Milestone | Plans Complete | Status | Completed |
|-------|-----------|----------------|--------|-----------|
| 1. Isolated Dependency Modernization | v3.0.0 | 9/9 | Complete | 2026-07-10 |
| 2. Native Masonry Grid Swap (spike-gated) | v3.0.0 | 4/4 | Complete | 2026-07-11 |
| 3. Native Reader Paging Swap (spike-gated) | v3.0.0 | 5/5 | Complete | 2026-07-12 |
| 4. Concurrency & Framework Migration | v3.0.0 | 14/14 | Complete | 2026-07-12 |
| 5. Adaptive Layout & Universal Orientation | v3.0.0 | 18/18 | Complete | 2026-07-13 |
| 6. GalleryList Rename | v3.0.0 | 0/0 | Complete | 2026-07-13 |
| 7. Root Privacy Mask & Auto-Lock Removal | v3.0.0 | 12/12 | Complete | 2026-07-14 |
| 8. Architecture Hygiene & Client Seams | v3.0.0 | 18/18 | Complete | 2026-07-14 |
| 9. Correctness & Structured Error Handling | v3.0.0 | 13/13 | Complete | 2026-07-16 |
| 10. UI Polish | v3.0.0 | 12/12 | Complete | 2026-07-20 |
| 11. Infra Refactor & Lint Capstone | v3.0.0 | 32/32 | Complete | 2026-07-22 |
| 12. Cloudflare Login Restoration | v3.0.0 | 6/6 | Complete | 2026-07-23 |
| 13. Deep Link Hardening | v3.0.0 | 10/10 | Complete | 2026-07-23 |
| 14. Analytics Instrumentation (TelemetryDeck) | v3.0.0 | 18/18 | Complete | 2026-07-27 |
| 15. Continued Background Downloads | v3.0.0 | 77/77 | Complete | 2026-08-19 |
| 16. Accessibility (Dynamic Type + Assistive Technology) | v3.0.0 | 26/26 | Complete | 2026-09-23 |
| 17. Screenshot Automation, Visual Regression & OS 27 Modernization | v3.0.0 | 13/13 | Complete | 2026-11-05 |
| 18. In-App 3.0 Readiness: Age Wall, Analytics Choice, Comment Moderation & Reader Rework | v3.0.0 | 12/12 | Complete | 2026-11-06 |
| 18.1. Native report form (INSERTED) | v3.0.0 | 5/5 | Complete | 2026-11-07 |
| 19. Visual Regression & Daily Live-Parsing Check | v3.0.0 | 46/46 | Complete | 2026-12-08 |
| 20. 3.0 Distribution: Marketplace Build, Notarization, Listing & Release Checks | v3.0.0 | 15/15 | Complete | 2026-12-05 |
