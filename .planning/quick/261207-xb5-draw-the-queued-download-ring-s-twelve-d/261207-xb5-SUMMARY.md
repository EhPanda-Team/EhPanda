---
quick_id: 261207-xb5
status: complete
commits:
  - ea86d6b6f
---

# Quick 261207-xb5: draw the queued download ring's twelve dashes apart

The Detail download button in its queued style drew one ring with a single gap before 12 o'clock instead of the design's
twelve dashes. `DownloadRingDashes` joined the dashes with `Path.addPath`, and SwiftUI continued the previous dash with a
line into each appended arc, which closed 11 of the 12 gaps. The dashes are now collected in a `CGMutablePath`, where
each keeps its own move. The fix was made outside the quick workflow; these records were added afterwards. It is merged
into develop as `42f85c039`.

## Changes

- `DetailView+HeaderSection.swift`: `DownloadRingDashes.path(in:)` builds the dashes in a `CGMutablePath` and returns
  `Path(dashes)`; the struct is internal instead of private so the test can reach it. No colour, size, opacity or cap
  changed.
- `DownloadRingDashesTests.swift` (new, 25 cases): every dash is drawn (12), every gap is open (12), each dash is a
  subpath of its own (1: 12 moves, no line).

## Decisions

- The queued ring stays twelve faint dashes with a bright arc over them for the saved pages; it is not made a full
  circle, because the design (`261121-neo-PLAN.md`, the Detail behavior notes, the doc comments) says dashes. The drawing
  contradicted the design, so the drawing was fixed.
- No contrast change. After the fix the dashes are faint but visible in dark mode, and the designer approved the fix as
  drawn.
- The saved fraction was ruled out as the cause: the report shows no bright arc, a new queued download starts at 0
  saved, and develop at queued 0 of 114 reproduces the report pixel for pixel (ring 55-56, 63-64, 45-46 over the
  button's 31, 31, 31; glyph 163, 210, 110; one gap from -12 to 0 degrees). Develop at queued 108 of 114 draws a bright
  arc, unlike the report.

## Verification

- New test on the previous code (a temporary copy with the struct made internal, not committed): fails as it should, 11
  of 12 gap cases and the subpath check (1 subpath, 11 lines); the dash-drawn cases pass.
- `DetailFeatureTests`, `HostedViewTests` and `ReduceMotionGatingSourceTests` on an iPhone Air simulator (iOS 27.2),
  with the fix: 321 of 321 passed (DetailFeatureTests 262 Swift Testing tests and 3 XCTest, including the 25 new cases;
  HostedViewTests 51; ReduceMotionGatingSourceTests 5).
- `VisualSnapshotTests/GalleryDetailSnapshotTests`, en-large, iPhone, light and dark: develop recorded 28, all 28 match
  on the fix, 4 do not apply to iPhone, 0 flaky, 0 retries. No scenario shows a queued download and the repository keeps
  no reference images, so this proves only that nothing else in the Detail pictures moved.
- `python3 Scripts/lint/lint_check.py` (run with `--cloned-packages`, its option for local runs): all 7 plans built, no
  compiler warning or error, no SwiftLint finding, app-storage rule clean, exit 0.
- Warnings: 0 in the fix's test build and 0 in the 7 lint plan builds.
- Pictures before and after (develop against the fix, dark and light, iPhone Air): queued at 0, 57 and 108 of 114,
  downloading at 0 and 57, paused at 57. Active and paused buttons are identical before and after (largest difference
  1 of 255 in the button area at 0, 5, 57, 108 and 112 saved). The queued ring differs only on the track: one ring with a
  gap becomes twelve dashes. The rest of the header differs only in the preview cover, which loads differently on each
  run. The pictures are not committed.

## Not proven

- Nothing was checked on a real device; the reproduction and the fix were drawn on the simulator only.
- No `snapshot_advisory.py` report was produced. It needs two device simulators and a machine with a single build
  running; the Detail snapshot suite was run directly instead.
- No snapshot scenario shows a queued download, so no snapshot would catch this drawing regressing. The new unit test is
  the only pin.
- How the saved-page count of a download that is already running behaves while it is queued was not audited.
