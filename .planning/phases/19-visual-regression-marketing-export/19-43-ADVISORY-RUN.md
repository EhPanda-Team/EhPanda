# 19-43 advisory run: settings-pages with a controlled one-point change

## Command

```
Scripts/visual/snapshot_advisory.py --groups settings-pages --base 572a9139437be077f4a80a5f7eb2f174339b8c4f \
    --shift settings-pages-about --phone 'EhPanda iPhone Air (phase19)' \
    --pad 'EhPanda iPad Pro 11-inch (M5) (phase19)' --out .capture/agent-work/phase19-43/t3
```

- Base: `572a9139437b`, the parent of the `point_value` fix commit (`467396beb`, 19-33). Head: `b00c6d4b2df4` (the
  driver's own commit; the checkout was clean, `dirty: no`). Both trees were exported with `git archive`.
- Slice: 17 scenarios of the group `settings-pages` at iPhone `en-large` portrait light, iPad `en-large` portrait
  light and iPhone `de-accessibility5` portrait dark.
- Passes: warm-up (head, first scenario, once per device, discarded), base, head 1, head 2, in that order. The
  controlled shift is on both head passes only.
- Workers: serial, one simulator per device (OQ-7, 19-42). Xcode 27.2 (27B52), the two phase simulators.

## Result

Counts: `identical-digest` 48, `beyond-tolerance` 1, `noise-floor` 0, `noisy` 0, `added` 0, `removed` 0,
`unrecorded` 4 (2 keys, in each of the two head passes), `notApplicable` 0.

- Changed (1): `settings-pages-about__en__large__portrait__ipad__light`, `beyond-tolerance`, 810,349 differing
  bytes, region `pixels:0,0,834x1826`. The difference picture shows every text line doubled with a vertical offset,
  the one-point shift.
- Unrecorded (2 keys, the same message in head 1 and head 2; none is unrecorded at base): `settings-pages-about__en__large__portrait__iphone__light`
  (`page-height: needs 1895 pt, committed 1893 pt`) and
  `settings-pages-about__de__accessibility5__portrait__iphone__dark` (`page-height: needs 4332 pt, committed 4321
  pt`). The shift makes the page taller than its committed full-page height, so the capture's own `page-height`
  check refuses the picture (D-08), and the report lists the key as unrecorded, not as changed.
- No other key is changed, noisy, added, removed or unrecorded. In particular no `settings-pages-reading` key
  differs: the `point_value` fix renders the same pixels.
- Noise floor: 0 keys differ between head 1 and head 2.
- Test-target files that differ between the commits (the report's warning banner): `SnapshotResultWriter.swift`,
  `SnapshotMatrixCase.swift`, `StepBudget.swift` and `EhPanda.xcodeproj/project.pbxproj`.

## Report

`.capture/agent-work/phase19-43/t3/report/index.html` (local only, never pushed or attached).

## Check

The plan's Task 3 check, as amended on 2026-12-01 (the changed keys plus the keys unrecorded in a head pass and not
unrecorded at base): `about-only 1`, `about-count 3`, `reading-unchanged 1`, `warning 1`. The 3 keys are the 3
applicable `settings-pages-about` coordinates of the slice (the inventory marks none of them not applicable): 1
changed and 2 unrecorded. The unrecorded pair is expected, not a defect of the run: the controlled one-point shift
makes the two iPhone pages taller than their committed full-page height, and the capture's own `page-height` check
(D-08) records an `error` line for such a page, which the advisory report lists as unrecorded and never as a failed
run. The iPad page stayed within its committed height and was recorded, so it is the one picture compared and changed.

This run is Phase 19's D-36 verification for the `point_value` change (no `settings-pages-reading` key differs, so
the fix renders the same pixels) and V-13's evidence for the controlled one-point change.
