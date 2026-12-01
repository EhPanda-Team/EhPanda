# 19-44 acceptance rehearsal: Japanese at Large and AX5 on iPhone and iPad

The acceptance pass of D-37, rehearsed on an existing language (`ja`): iPhone portrait and iPad portrait, Large and
AX5, light and dark, every scenario. Local only; no picture is committed, pushed or attached, and the run directory
is deleted after the owner's decision.

## Command

`W` is `.capture/agent-work/phase19-44` (ignored by git). `CLASSES` is every class of `snapshot_matrix.classes()`
joined by commas (21 classes). Capture is serial, one class at a time on one simulator (OQ-7, 19-42), with no
`--workers`. Xcode 27.2, iOS 27.2, the two phase simulators.

```
Scripts/visual/run-snapshot-local.sh --device phone --simulator 'EhPanda iPhone Air (phase19)' \
    --config ja-large,ja-accessibility5 --classes "$CLASSES" --orientation portrait --mode candidate \
    --out "$W/rehearsal/iphone"
Scripts/visual/run-snapshot-local.sh --device pad --simulator 'EhPanda iPad Pro 11-inch (M5) (phase19)' \
    --config ja-large,ja-accessibility5 --classes "$CLASSES" --orientation portrait --mode candidate \
    --out "$W/rehearsal/ipad"
python3 Scripts/visual/snapshot_precheck.py --run "$W/rehearsal/iphone" --run "$W/rehearsal/ipad" \
    --out "$W/rehearsal/check"
python3 Scripts/visual/snapshot_report.py --run "$W/rehearsal/iphone" --run "$W/rehearsal/ipad" \
    --flags "$W/rehearsal/check/flags.json" --flagged-only --out "$W/rehearsal/report"
```

The first pre-check run aborted: the probe read each picture at twice its size, and the two iPhone AX5
`settings-pages-site-settings` pictures (420 x 44,243 px) exceed the GPU texture limit. The probe now reads a
picture taller than its device's screen in screen-high bands (`picture-probe.swift`, commit `01942b2b3`, 19-44
deviation), and the pre-check above ran with it. Nothing was re-captured.

## Counts

| Device | Expected | Recorded | Error | Timeout | Not applicable | Flaky (passed on attempt 2) | Runner exit |
|--------|---------:|---------:|------:|--------:|---------------:|-----------------------------:|------------:|
| iPhone | 524 | 524 (262 Large, 262 AX5) | 0 | 0 | 12 | 1 | 0 |
| iPad | 524 | 520 (260 Large, 260 AX5) | 4 | 0 | 12 | 0 | 1 |
| Total | 1,048 | 1,044 | 4 | 0 | 24 | 1 | |

The counts match `results.jsonl` of each run (536 lines each: recorded, error and not-applicable lines).

- The 4 missing iPad coordinates are `app-wide-app-alert` at Large and AX5, light and dark. Each recorded
  `interaction:no-keyboard:never-announced` (the alert's focus never moved; attempt 1 of two of them ended
  `announced-hidden`). They were recorded and not retried.
- The flaky iPhone coordinate is `reader-slider-scrub` at AX5, light.
- Not applicable on iPhone (12): `gallery-detail-sheet`, `reader-two-page-spread` (portrait window) and
  `shell-library-sidebar`, in each of the two sizes and themes (the sheet and the sidebar exist only on iPad).
- Not applicable on iPad (12): `favorites-category-menu`, `reader-two-page-spread` and `shell-library-title-menu`, in
  each of the two sizes and themes.
- 388 of the 1,044 pictures are taller than one screen of their device (246 iPhone, 142 iPad, up to 44,243 px).

## Flags

The pre-check read 1,044 pictures and flagged 92, each by one check only (6 + 69 + 8 + 9). The checks `unreadable`,
`size-outlier`, `same-as`, `untranslated` and `real-content` flagged nothing, and `committed-height` was not run (the
command takes no `--heights`).

- `uniform` (6): `gallery-detail-loading` (iPad, iPhone), `home-loading` (iPad), `reader-loading` (iPad at Large and
  AX5) and `reader-page-failed` (iPad), all light, all Large except one AX5 `reader-loading`.
- `placeholder` (69): 60 are dark pictures, where the raised background has the placeholder's colour (the check's
  known false positive; `detail-pages-previews-loading` dark, a loading state by design, is among them); 9 are light:
  `detail-pages-previews-loading` (iPad and iPhone, Large and AX5), `gallery-detail-loaded`,
  `gallery-detail-downloading` and `gallery-detail-rating` (iPhone AX5), `settings-pages-activity-logs` (iPhone AX5)
  and `settings-pages-laboratory` (iPhone AX5).
- `same-in-both-themes` (8): `reader-vertical`, all four device and size combinations, light and dark.
- `truncated` (9): the text `Home…` (`home-populated`, iPhone AX5, light); the Japanese "sending" label ending in an
  ellipsis (`report-form-sending`, iPad and iPhone, Large, light); a Japanese place name ending in an ellipsis
  (`search-results-grid` iPad AX5 dark, `watched-grid` iPad Large light and AX5 dark); and three short fragments
  (`…=`, `… ` plus one character) in `history-empty`, `popular-error` and `toplists-error` (iPhone Large, dark).

The flagged keys are in `check/flags.json` and `check/checks.json` beside the report (local, deleted with the run).

## Report

`.capture/agent-work/phase19-44/rehearsal/report/index.html` (local only, never pushed or attached): the 92 flagged
pictures with their flag notes, filterable by language, text size, device, orientation and appearance.

## Owner review

The owner was asked, with the report's path and the counts above, three questions: whether he would let Japanese ship
if it were the new language, which pictures need a fix, and whether the review procedure itself needs a change. He
answered on 2026-12-01 (16:44 JST), verbatim:

> 「they look good to me.」

This is one answer covering all three questions. It is recorded as given: no per-question answers are written here,
and the answer names no picture, so there are no follow-up fix items from this review.

Cleanup: after the answer, `rehearsal`, `t1`, `t1-check` and `t1-report` under `.capture/agent-work/phase19-44` were
deleted, so no picture of the run is kept, and the helper scripts and probe scratch directories of the pass were
removed with them. Nothing was pushed, attached or committed from the run.
