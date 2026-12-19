---
phase: 23
slug: reader-improvements
status: complete
researched: 2026-12-18
head: "5c328fd58"
design_snapshot: "1796711602-1b7f"
design_gate: pending-ui-spec
---

# Phase 23: Reader Improvements - Research

> **Requirements:** `READER-01` through `READER-13` (`.planning/REQUIREMENTS.md`)
> **Roadmap:** `.planning/ROADMAP.md` (Phase 23, `UI hint: yes`)
> **Candidate Note & Volume Spike:** `.planning/notes/2026-12-11-github-issues-next-milestone-candidates.md` (O-1, O-2, #479, #338, #467)
> **Prior Milestone Research:** `.planning/research/ARCHITECTURE.md`, `FEATURES.md`, `PITFALLS.md`, `STACK.md`
> **Design Snapshot:** `1796711602-1b7f` (from `../ehpanda-design/app/STATUS.md`, dated 2026-12-08; predates Phase 23 UI additions)

All findings below are verified against `develop` at `5c328fd58`. No source code was modified and no `xcodebuild` was run.

---

## 1. Domain & Codebase Map

### 1.1 Thumbnail Open and Reading History (`READER-01`)

`DatabaseClient` has been removed from the repository. Browsing and reading history is persisted solely in `@Shared(.galleryHistory)` (`[GalleryHistoryEntry]`, schema v2, capped at `GalleryHistoryEntry.historyCap = 1000`, pruned at launch in `AppPackage/Sources/AppFeature/DataFlow/AppDelegateReducer.swift:34-35`).

| File | Symbol / Lines | Current Role & Finding |
|---|---|---|
| `AppPackage/Sources/AppModels/Persistent/GalleryHistoryEntry.swift` | `GalleryHistoryEntry` (L14-89) | Stores `gid`, `token`, `lastOpenDate`, `readingProgress`, `isWebtoon`. Rejects blank `gid` or `token` on strict decode. |
| `AppPackage/Sources/AppModels/Persistent/GalleryHistory+Operations.swift` | `recordGalleryOpen(gid:token:date:)` (L25-35) | Rejects non-numeric `gid` or new entry with empty `token`. Removes and re-inserts at index 0, stamps `lastOpenDate`, backfills empty token, and **preserves** `readingProgress`. |
| `AppPackage/Sources/AppModels/Persistent/GalleryHistory+Operations.swift` | `updateReadingProgress(gid:token:progress:date:)` (L40-71) | Calls `updateEntry`: mutates `readingProgress` **in place** when `gid` already exists (leaving `lastOpenDate` and list position untouched). Inserts at index 0 only when no entry exists and `token` is non-empty. |
| `AppPackage/Sources/GalleryFeature/GalleryReducer+Actions.swift` | `handleOnPresented` (L136-151), `.saveGalleryHistory` (L211-216) | **The only caller of `recordGalleryOpen` in the entire codebase.** Runs when the Gallery Detail screen is presented. |
| `AppPackage/Sources/ReadingFeature/ReadingReducer.swift` | `State.init` (L111-136) | Runs `applyLocalSource` synchronously for `.local` sources before reading `galleryHistory.readingProgress(gid:)`, so `state.gallery.id` and `state.gallery.token` are finalized before `.onPresented`. |
| `AppPackage/Sources/ReadingFeature/ReadingReducer+Body.swift` | `.onPresented` (L120-143), `.onPerformDismiss` (L92-117) | `.onPresented` does **not** call `recordGalleryOpen`. `.onPerformDismiss` synchronously calls `flushReadingProgress(state)`. |
| `AppPackage/Sources/ReadingFeature/ReadingReducer+Session.swift` | `flushReadingProgress(_:)` (L102-113) | Guards `state.gallery.id.isValidGID`, then calls `updateReadingProgress` (not `recordGalleryOpen`). |
| `AppPackage/Sources/GalleryFeature/GalleryView.swift` | Read button (L115), `PreviewsSection.navigateReadingAction` (L190-194) | Read button sends `.openReading`. Inline preview thumbnail sends `.updateReadingProgress($0)` then `.openReading`. |
| `AppPackage/Sources/GalleryFeature/Previews/PreviewsView.swift` | Thumbnail button (L41-45) | Sends `.updateReadingProgress(page)` then `.openReading(page)`. |
| `AppPackage/Sources/GalleryFeature/Previews/PreviewsReducer.swift` | `.openReading` (L166-192) | `case .openReading:` ignores its `Int` payload and relies on the prior `.updateReadingProgress(page)` write. |
| `AppPackage/Sources/GalleryFeature/GalleryReading/GalleryReadingReducer.swift` | `.openDone` (L72-84) | Direct reader entry from list/grid cover tap, double tap, or VoiceOver Read (`AppComponents/GalleryReadInteraction.swift:12-55`). Bypasses `GalleryReducer` completely. |
| `AppPackage/Sources/DownloadsFeature/DownloadsReducer.swift` | `.openReadingDone` (L366-385) | Direct reader entry from Downloads. Bypasses `GalleryReducer` completely. |

#### All Five Reader Presentation Sites

Every presentation site converges on `ReadingReducer.Action.onPresented`:
1. `GalleryReducer+Actions.swift:37-42` (`.presentReading`, used by deep-link completion in `GalleryReducer+Fetch.swift:65`).
2. `GalleryReducer+Download.swift:145-171` (`.openReadingDone`, used by Read button, inline preview thumbnail, and launch automation).
3. `PreviewsReducer.swift:166-192` (`.openReadingDone`, used by Previews grid thumbnails).
4. `GalleryReadingReducer.swift:72-84` (`.openDone`, used by `FrontPage`, `Popular`, `Watched`, `Toplists`, `Search`, `GallerySearch`, `Favorites`, and `History` rows/grids).
5. `DownloadsReducer.swift:350-385` (`.openReadingDone`, used by Downloads rows/grids).

#### Exact Code-Path Comparison & Gap

- **Read button vs direct cover/list open (`GalleryReadingReducer` / `DownloadsReducer`):** Opening Gallery Detail triggers `handleOnPresented` -> `.saveGalleryHistory` -> `recordGalleryOpen`. Tapping a gallery's cover thumbnail in a list/grid (or double-tapping, or opening from Downloads) skips `GalleryReducer` entirely. Neither `GalleryReadingReducer` nor `DownloadsReducer` nor `ReadingReducer.onPresented` calls `recordGalleryOpen`. Only `flushReadingProgress` runs on dismiss or 1 s after `.pagerSettled`, and it calls `updateReadingProgress` (in-place upsert). A previously visited gallery stays stale at its old position in History with its old `lastOpenDate`, and a force-quit before settling a new page leaves no record at all.
- **Read button vs inline preview / Previews thumbnail:** Both live inside/under `GalleryReducer`, so `recordGalleryOpen` already fired when Detail opened. Neither re-runs `recordGalleryOpen` when tapping a thumbnail (only `.updateReadingProgress(page)` + `.openReading`). If history was cleared or another gallery was opened while Detail/Previews remained alive (e.g. tab switch or iPad split/sheet), the entry stays stale or unbumped; if Detail was seeded with an empty `token` on presentation, the initial `recordGalleryOpen` was rejected.
- **Minimal device trace before fix (required by `ROADMAP.md` and `REQUIREMENTS.md`):**
  1. Test a **fresh** gallery (never in History) and a **stale** gallery (already in History below newer entries) across all three thumbnail gestures: (a) list/grid cover thumbnail tap (`GalleryReadingReducer`), (b) inline preview thumbnail tap on Gallery Detail, and (c) Previews grid thumbnail tap.
  2. For each case, open the reader, check `@Shared(.galleryHistory)` (or History screen) after closing without turning a page, and also note whether an entry's `token` is non-empty.
  3. Confirm whether the bug occurs specifically on (a) cover thumbnail, (b)/(c) page thumbnail with stale/cleared history, or an empty-token deep link.
- **Single-seam fix:** Call `recordGalleryOpen(gid: state.gallery.id, token: state.gallery.token, date: date.now)` once in `ReadingReducer.onPresented` (guarded by `state.gallery.id.isValidGID`, matching `flushReadingProgress`). This preserves `readingProgress` (including the thumbnail page written just before `openReading`) and updates recency/index 0 across all five entry points.

---

### 1.2 Short Animated Pages at Edges in Vertical Reader (`READER-02`)

| File | Symbol / Lines | Current Role & Finding |
|---|---|---|
| `AppPackage/Sources/ReadingFeature/Support/AdvancedList.swift` | `AdvancedList` (L4-150) | Vertical strip: `ScrollView { LazyVStack { ForEach(...) } }` with `.scrollPosition($position, anchor: .center)` (L110) and initial programmatic placement `ScrollPosition(id: placement.page, anchor: .top)` (L92, L149). Exposes `.coordinateSpace(.advancedListContent)` (L105, L161) and uses `.onScrollGeometryChange(of: \.containerSize.width)` (L128-131). |
| `AppPackage/Sources/ReadingFeature/Support/ReaderPosition.swift` | `ReaderPosition` (L21-150) | Single source of truth for the reader's `page` and `displayedPage` (used by title indicator, slider, saved progress, and VoiceOver announcements). |
| `AppPackage/Sources/ReadingFeature/ReadingView.swift` | `imageStack(index:)` (L404-418) | Computes `activeStackIndex` from `store.position.displayedPage` and passes `isActive: index == activeStackIndex` (L417). |
| `AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift` | `ByteRoutedReaderImage.loadedImage` (L427-433) | Renders `AnimatedImage(data: data, isAnimating: .constant(isActive)).resizable()` (from `SDWebImageSwiftUI`, handling GIF/WebP/APNG). `AnimatedImageFeature` provides `isAnimatedImageData` and platform support. |
| `AppPackage/Tests/VisualSnapshotTests/ReaderListPositionTests.swift` | Direct `AdvancedList(...)` call (L713) | Directly constructs `AdvancedList`; any new initializer parameter must have a default value or update this call site. |

#### Root Cause & Design Constraints

- A short first or last page in the vertical strip can never reach the viewport's vertical `.center` anchor because scroll offset clamps at `0` (top) and `maxOffset` (bottom). `position.viewID` never reports that page, so `isActive` stays `false` and the animation remains frozen.
- **Keep "current page" unchanged (`READER-02`):** Do **not** modify `AdvancedList`'s `.scrollPosition` `.center` anchor, `positionedID`, `AboveScreenHeightLock`, or `ReaderPosition`. `AdvancedList.swift` documents multiple measured iOS 27 geometry invariants; changing the anchor or mutating layout from `onGeometryChange` can cause offset drift or resize cycles.
- **Separate "visible enough to animate" rule:**
  - Keep a view-local derived `Set<Int>` (in `@State`, never in TCA reducer state so scroll updates do not churn the store).
  - In vertical mode only, compute `isActive` as `index == activeStackIndex || animatablePages.contains(index)`. Horizontal modes keep `index == activeStackIndex`.
  - Measure visibility relative to the **page's own height** (`visibleHeight / pageHeight >= threshold`, or `onScrollVisibilityChange(threshold:)`), not relative to viewport height, so a very short animated banner (e.g. 50 pt tall) that is 100% visible at the top/bottom edge qualifies immediately.
  - Also evaluate top/bottom scroll-edge proximity via `onScrollGeometryChange` (`contentOffset`, `containerSize`, `contentSize`, `contentInsets`) using a pure, unit-testable helper so the first/last page qualifies when resting at the edge even if partially clipped.
  - Prefer `onScrollVisibilityChange` (or `onScrollGeometryChange` + pure edge helper) over per-page `onGeometryChange` layout mutations to avoid the duplicate-value resize cycle documented in `AboveScreenHeightLock` (`AdvancedList.swift:200-204`).
  - Cap concurrently animating pages (e.g., 2 or 3, prioritizing `activeStackIndex` plus nearest visible edge pages) to bound CPU/memory/battery when multiple short animated pages appear together.

---

### 1.3 Landscape Vertical Page Width (`READER-03`, `READER-04`)

| File | Symbol / Lines | Current Role & Finding |
|---|---|---|
| `AppPackage/Sources/AppModels/Persistent/Setting.swift` | `Setting` (L5-250) | `schemaVersion = 2`. Uses explicit `init(currentFrom:)` (L98-150) and `CodingKeys` (L152-159). Optional reading fields (`orientationReadingPreferences`, `webtoonVerticalReadingPreference`) use `decodeIfPresent` with public computed properties so older blobs decode without bumping `schemaVersion`. |
| `AppPackage/Sources/ReadingSettingFeature/ReadingSettingView.swift` | `Section(.readingAppearance)` (L92-120), `ScaleFactorRow` (L125-170) | Shared by both the Settings tab and the reader's `.sheet` (`ReadingView.swift:103-124`). Writes directly through `@Shared(.setting)`, so changes apply live. `pageSpacing` (L93-102) currently uses `.disabled(store.setting.readingDirection != .vertical && !store.locksDirection)`. |
| `AppPackage/Sources/ReadingSettingFeature/ReadingSettingReducer.swift` | `State` (L15-31) | State-only reducer exposing `locksDirection` (`setting.forcesVerticalReading(galleryIsWebtoon: galleryIsWebtoon)`). |
| `AppPackage/Sources/ReadingFeature/ReadingReducer.swift` | `State.readingSetting` (L175-179) | Returns `setting` with `readingDirection = .vertical` whenever `forcesVerticalReading` is true. Covers both "Match screen orientation" off and forced-vertical webtoons automatically. |
| `AppPackage/Sources/ReadingFeature/ReadingReducer+Layout.swift` | `applyReadingOrientation` (L26-34) | Switches `readingDirection` to horizontal in landscape when `readingOrientation.isEnabled` and `supportsAutomaticLayout`. |
| `AppPackage/Sources/ReadingFeature/ReadingView.swift` | `isLandscape` (L56-58), `content` (L170-189), `pages` (L280-303) | `isLandscape` is `gestureHandler.containerSize.width > gestureHandler.containerSize.height`. Applies `.scaleEffect` and `.offset` on `content`. |
| `AppPackage/Sources/ReadingFeature/Support/UnloadedPage.swift` | `StripPageFrame` / `StripPageLayout` (L94-120) | Sizes both `UnloadedPage` and `ByteRoutedReaderImage` to the **width offered** by the parent, computing proportional height on the pixel grid (`PixelGrid.row`). |
| `AppPackage/Sources/ReadingFeature/ReadingViewComponents.swift` | `ImageContainer.placeholder` (L294-309) | Uses `.containerRelativeFrame(.horizontal) { width, _ in width * 0.5 }` for `ProgressView` in strip mode. |
| `AppPackage/Sources/ReadingFeature/Support/GestureHandler.swift` | `edgeWidth(xAxis:)` (L16-21), `onSingleTapGestureEnded` (L48-68) | `edgeWidth` assumes content width equals `containerSize.width`. `onSingleTapGestureEnded` **always** calls `toggleShowsPanelAction()` when `readingDirection == .vertical` (no 20% left/right tap-to-turn zones in vertical mode). |

#### Key Implementation Details

1. **Persistence:** Add `private var landscapeVerticalPageWidthPreference: Int?` (or `Double?`) to `Setting`, decoded via `decodeIfPresent`, with a public computed property defaulting to `100` and clamped to the allowed range (e.g. `30...100` or `40...100`). Add to `Setting.init` (default `100`) and `CodingKeys`. Keep `schemaVersion = 2`.
2. **Settings UI (`READER-04`):** Unlike `pageSpacing` (which is `.disabled`), **hide** the page width control for horizontal directions (`if store.setting.readingDirection == .vertical || store.locksDirection`). Include a footer/note stating when it takes effect (vertical reading in landscape, when "Match screen orientation" is off or a webtoon is forced vertical). Reuse `ScaleFactorRow`'s AX-aware layout if using a slider, or a menu `Picker`.
3. **Centering & live re-alignment:** Keep `AdvancedList`'s `ScrollView` full-width so `backgroundColor` fills both side bands and scrolling works everywhere. Narrow each row's `HorizontalImageStack` to `narrowedWidth = containerWidth * (percent / 100)` when `store.readingSetting.readingDirection == .vertical && isLandscape && percent < 100`, centered inside `.frame(maxWidth: .infinity)` with `.contentShape(.rect)` (so taps in the side bands hit the row's and `ReadingView`'s gesture). Because `AdvancedList.swift:128-131` only re-positions `positionedID` when `containerSize.width` changes, also call `position.scrollTo(id: positionedID, anchor: .top)` when `narrowedWidth` changes live (so changing the width in the reader sheet does not drift the positioned page).
4. **Placeholder progress bar overflow risk:** In `ReadingViewComponents.swift:300-303`, `ProgressView` uses `.containerRelativeFrame(.horizontal)` (`width * 0.5`), which measures the full `ScrollView` width rather than the narrowed page width. If the user sets page width below 50%, the progress bar would extend wider than the narrowed page unless bounded/clipped to the offered row width.
5. **Tap zones in side bands:** `GestureHandler.onSingleTapGestureEnded` (`GestureHandler.swift:54-57`) currently always toggles the panel in vertical mode (never turns pages). Side-band taps with `.frame(maxWidth: .infinity)` + `.contentShape(.rect)` will toggle the panel on single tap and zoom on double tap, matching vertical mode's existing contract. (Note `READER-03` says "taps in the side bands still turn pages or toggle the panel"; confirm no new vertical tap-to-turn behavior is expected.)
6. **Zoom and pan math (`GestureHandler.edgeWidth`):** `ReadingView.content` applies `.scaleEffect(scale, anchor: scaleAnchor)` to the full-width `VStack` (`W = containerSize.width`), while the page occupies centered width `C = W * fraction` (from `(W - C) / 2` to `(W + C) / 2`). Let `a = scaleAnchor.x * W`. After scaling by `s`, the page's edges sit at `left' = a + ((W - C) / 2 - a) * s` and `right' = a + ((W + C) / 2 - a) * s`.
   - When `C * s <= W`, clamp `offset.width` so `left' + offset >= 0` and `right' + offset <= W` (or keep it centered within `[0, W]`).
   - When `C * s > W`, clamp `offset.width` so `left' + offset <= 0` and `right' + offset >= W` (no panning past the narrowed page's edges into empty background).
   - When `fraction == 1` (`C == W`), this reduces identically to the existing `edgeWidth` formula.
   - `LiveTextView` (`ReadingViewComponents.swift:326`) is an `.overlay` on `image(url:)`, so it stays aligned with the narrowed `StripPageFrame`.

---

### 1.4 Swipe-to-Close Reader (`READER-05`..`READER-11`)

| File | Symbol / Lines | Current Role & Finding |
|---|---|---|
| `AppPackage/Sources/ReadingFeature/ReadingView.swift` | `reduceMotion` (L25), `content` gestures (L180-208), `ControlPanel` overlay (L250-264) | `content` uses `.highPriorityGesture(dragGesture.simultaneously(with: tapGesture), isEnabled: gestureHandler.scale > 1)`, `.gesture(tapGesture, isEnabled: gestureHandler.scale == 1)`, and `.gesture(magnificationGesture)`. `ControlPanel` sits in `.overlay` above `content`. |
| `AppPackage/Sources/ReadingFeature/ReadingView+Gestures.swift` | `tapGesture`, `magnificationGesture`, `dragGesture`, `controlPanelDismissGesture` (L8-61) | `controlPanelDismissGesture` is a `DragGesture` on the X button calling `onControlPanelDismissGestureEnded` (`predictedEndTranslation.height > 30`). Must remain intact (`READER-09`). |
| `AppPackage/Sources/ReadingFeature/Support/ControlPanel.swift` | Close button (L172-186) | Uses `.platformGlassEffect(.regular.interactive())` and `.gesture(dismissGesture)`. Hidden on compact-landscape iPhone (`showsCloseButton: !usesHalfWidth || deviceState == .pad`), where `ReadingToolbar` provides the X button. |
| `AppPackage/Sources/ReadingFeature/Support/ReadingToolbar.swift` | Leading close button (L24-28) | High-visibility `Label(.close, systemSymbol: .xmark)` button calling `dismissAction`. |
| `AppPackage/Sources/ReadingFeature/Support/ReaderPagesAccessibility.swift` | `ReaderPagesAccessibility` (L16-62) | Collapses pages into one accessibility element with adjustable, scroll, and page actions. No `.accessibilityAction(.escape)` exists anywhere in `AppPackage/Sources`. |
| `AppPackage/Sources/HapticsClient/HapticsClient.swift` | `HapticsClient` (L3-34) | Exposes only `generateFeedback(HapticImpact)` and `generateNotificationFeedback(HapticNotification)`. No intensity or selection/prepare support yet. |
| `AppPackage/Sources/HapticsClient/Platform/HapticsClient+Live.swift` | `live` (L4-10, L32-39) | `#if os(iOS)` instantiates a fresh `UIImpactFeedbackGenerator` / `UINotificationFeedbackGenerator` per call; `#else` returns `.noop`. |
| `AppPackage/Sources/AppTools/View+PlatformGlass.swift` | `PlatformGlass`, `.platformGlassEffect`, `PlatformGlassEffectContainer` (L1-118) | Wraps iOS/macOS Liquid Glass with `.regularMaterial` fallback on visionOS. Does not yet wrap `glassEffectID(_:in:)`. |

#### Key Implementation Details

1. **Gesture recognition & multi-touch (`READER-05`, `READER-06`, `READER-07`):**
   - **Horizontal modes (`.leftToRight`, `.rightToLeft`, including dual-page):** swipe **down** on the page; bubble emerges from the finger that started the swipe.
   - **Vertical mode (`.vertical`, including forced-vertical webtoon):** swipe **in from the left or right physical screen edge** (independent of `layoutDirection`); bubble emerges from that edge at the touch's y-coordinate.
   - **Zoom guard:** Disabled whenever `gestureHandler.scale > 1` (same check as `.scrollDisabled`).
   - **SwiftUI `DragGesture` limitation:** `DragGesture` does not report `numberOfTouches`, so a second finger landing mid-drag (before triggering `MagnifyGesture`) would go undetected, and system edge-gesture cancellation is harder to distinguish cleanly. Prefer a `UIGestureRecognizerRepresentable` in `ReadingFeature/Platform/` (with `#else` no-op twin for macOS/visionOS, excluded from SwiftLint `uikit_boundary`) wrapping `UIPanGestureRecognizer` (checking `maximumNumberOfTouches = 1` / `numberOfTouches > 1` and `.cancelled`/`.failed` states, failing early if initial movement is along the scroll axis so horizontal paging and vertical scrolling are never stolen). Also cancel the state machine immediately in `magnificationGesture.onChanged` as a second layer of defense.
   - **Control panel & slider safety:** Attach the close-swipe recognizer to the `pages` / `content` layer (beneath the `ControlPanel` `.overlay`) so dragging the slider or tapping toolbar/panel controls cannot trigger it.
2. **Pure state machine (`READER-08`, `READER-09`):**
   - Place a pure, unit-testable `CloseSwipeStateMachine` in `ReadingFeature/Support/` and hold it in view-local `@State` (no TCA store churn at drag frequency).
   - States: `idle`, `tracking(origin, progress)` (`0..<1`), `armed(origin)` (threshold reached; stops growing), `popping(origin)`.
   - Events emitted for haptics/dismissal: `.appeared`, `.reshaped(progress:)` (quantized step ticks while growing or shrinking), `.reachedThreshold`, `.popped`, `.disappeared`, `.dismiss`.
   - Must support crossing below the appear threshold (`.disappeared`, no pop) and dragging forward again (`.appeared`) **any number of times within a single touch**.
   - Releasing in `armed` emits `.popped`, runs the pop animation (skipped under Reduce Motion), and calls `store.send(.onPerformDismiss)` (so synchronous progress flush and analytics run identically to tapping X).
   - The page itself never translates or scales with the drag.
3. **Haptics (`READER-10`):**
   - Add an additive, platform-neutral closure to `HapticsClient` (e.g., `generateImpactWithIntensity: @MainActor @Sendable (HapticImpact, Double) -> Void`, plus optional `prepare` / `selection`), reusing prepared `UIImpactFeedbackGenerator` instances inside `HapticsClient/Platform/HapticsClient+Live.swift` for crisp continuous reshape ticks. Update `noop` and `unimplemented`.
   - Map all five events: appears (distinct light/medium), reshapes (light ticks with intensity/cadence following size), reaches threshold (distinct medium/rigid), pops (strongest, e.g. heavy), disappears (distinct soft).
4. **Liquid bubble & Reduce Motion (`READER-08`, `READER-11`):**
   - Use an animatable custom `Shape` (edge-attached teardrop/bulge in vertical mode; rounded blob/circle emerging from the start point in horizontal modes) rendered with `.platformGlassEffect(.regular, in: shape)` inside `PlatformGlassEffectContainer` (or add a `platformGlassEffectID` wrapper in `AppTools/View+PlatformGlass.swift` if using glass morphing).
   - Render `Image(systemSymbol: .xmark)` centered inside the bubble (baseline glyph via `@ScaledMetric`, while the drag threshold distance stays geometric so Dynamic Type does not alter swipe distance).
   - When `reduceMotion` is `true`, show a plain size-scaled cue without the liquid morph or pop animation. Haptics stay active.
5. **Accessibility escape (`READER-11`):**
   - Add `.accessibilityAction(.escape) { store.send(.onPerformDismiss) }` on `ReadingView`'s `NavigationStack` root (and verify it fires when VoiceOver focus is inside `ReaderPagesAccessibility` or `ControlPanel`). Keep both the toolbar X button and the `ControlPanel` X button intact for VoiceOver, Voice Control, and Switch Control.

---

### 1.5 Volume-Button Paging (`READER-12`, `READER-13`)

#### Recorded Spike Location & Gap

- **Primary record:** `.planning/notes/2026-12-11-github-issues-next-milestone-candidates.md` (Section `8. #467 Volume buttons turn pages`, lines 168-183).
- **Cross-references:** `.planning/REQUIREMENTS.md:104-108`, `.planning/ROADMAP.md:197-203`, `.planning/research/PITFALLS.md:249-269` (Pitfall 13), `FEATURES.md:243-260`, `ARCHITECTURE.md:84,100,188,247,269`, `STACK.md:37,67,125,139`.
- **Recorded outcome:** Works on a physical test iPhone via a **private button hook** plus a **private HUD hide**, restoring system volume roughly **0.5 s** later. The public camera-button route (`AVCaptureEventInteraction`) and `MPVolumeView` / volume KVO alone failed.
- **Important finding:** **No spike source code or exact private class/selector names exist anywhere in the repository or git history.** Only the prose summary above is checked in. Exact class/selector names from the device spike must be supplied or re-verified on a physical iPhone before implementing `VolumeButtonClient+Live.swift`.

#### Owner Policy & Platform Conventions

- **Same features everywhere (`ROADMAP.md:201`):** Every build ships the same features from the same code. If a review (such as AltStore PAL notarization) rejects the private-API hook, the feature is removed from **every** build rather than compiled out of one flavor, unless the owner later decides to split.
- **Existing private-API pattern:** `ShareExtension/ShareViewController.swift:72-95` (`LSApplicationWorkspace`) uses `NSClassFromString`, `NSSelectorFromString`, `responds(to:)`, and `unsafeBitCast(method(for:), to: (@convention(c) ...).self)`. (`AppPackage/Sources/VisualSnapshotSupport/AccessibilityRuntime.swift:12-40` shows the `dlopen`/`dlsym` pattern.)
- **Phase 21 multiplatform isolation (`AppPackage/Package.swift:1338`):** Platforms are `[.iOS(.v27), .macOS(.v27), .visionOS(.v27)]`. Follow `HapticsClient` and `BackgroundProcessingClient`:
  - Add `AppPackage/Sources/VolumeButtonClient/` with:
    - `.swiftlint.yml` containing `parent_config: ../../../.swiftlint.yml` (required by `AGENTS.md`).
    - Public, platform-neutral API (`VolumeButtonEvent` `.up`/`.down`, `VolumeButtonClient` with `events` stream and `isAvailable: @Sendable () -> Bool`, `liveValue`, `previewValue = .noop`, `testValue = .unimplemented`). Zero UIKit/AppKit/AVFoundation types in public API (`Scripts/lint/public_api_check.py`).
    - `Platform/VolumeButtonClient+Live.swift`: `#if os(iOS)` runtime-resolved private hook (automatically excluded from SwiftLint `uikit_boundary` by `.*/Sources/[^/]+/(?:[^/]+/)*Platform/.*` at `.swiftlint.yml:450`), and `#else` returning `.noop` (`isAvailable = false`) on macOS and visionOS.
  - Register `.volumeButtonClient` in `AppPackage/Package.swift` and depend on it from `ReadingFeature` (and `ReadingFeatureTests`).
  - Guard every `NSClassFromString` and `responds(to:)` check before invoking; never call `perform` on an unchecked selector. On any missing symbol, fail silently (return empty/finished stream, no crash, no Sentry error).

#### Setting & Lifecycle Wiring

- **Setting:** Add optional `private var volumeButtonPagingPreference: Bool?` with public `var turnsPagesWithVolumeButtons: Bool` (default `false`) in `Setting.swift` (`decodeIfPresent`, `CodingKeys`, `Setting.init` default `false`). No `schemaVersion` bump.
- **Toggle:** Add "Turn pages with volume buttons" in `ReadingSettingView.swift` (off by default).
- **Direction mapping (`READER-12`):** Volume down -> next page (`+1`), volume up -> previous page (`-1`) in **every** reading direction (including RTL and vertical), matching the existing `turnPage(by:)` semantics (no inverted mapping).
- **Active window (`READER-13`):** Hook is installed **only** while all hold:
  1. Reader is presented (`ReadingReducer`),
  2. `setting.turnsPagesWithVolumeButtons == true`,
  3. Scene is `.active` (stop on `.inactive`, `.background`, or phone call / audio interruption),
  4. No sheet covers the reader (`state.destination == nil`, i.e. paused while `readingSetting`, `share`, or Live Text sheet is open).
- **Teardown & volume restoration:** Cancel the observation effect (`ReadingCancelID.observeVolumeButtons`) in `.onPerformDismiss`, on destination present, and on setting toggle off. Also observe `UIApplication.willResignActiveNotification` / `didEnterBackgroundNotification` / `AVAudioSession.interruptionNotification` inside `VolumeButtonClient+Live.swift` so no exit path can leak the hook. Debounce the ~0.5 s restore across rapid presses, restore volume immediately on teardown if a press occurred, and avoid overwriting a user-initiated change (e.g. Control Center slider) or interrupting background audio.

---

## 2. Existing Tests, Simulator Destination & Localization

### 2.1 Simulator Destination (`.planning/config.json`)

The simulator ID currently configured in `.planning/config.json` (`workflow.test_command`) is **not present in any runtime** on this machine (stale after the Xcode 27.3 / iOS 27.3 bump in commits `c728e708d` and `8ed20430b`).

Available project-scoped iOS 27.3 simulators on this machine:
- `EhPanda iPhone Air`
- `EhPanda Visual iPhone Air`
- `EhPanda iPad Pro 11-inch (M5)`
- `EhPanda Visual iPad Pro 11-inch (M5)`

During execution, update `.planning/config.json`'s `test_command` destination to a valid iOS 27.3 simulator (e.g. `EhPanda iPhone Air`) or pass an explicit `-destination`.

### 2.2 Test Plans & Existing Suites

- **Test plans:** `AppPackage/Tests/FeatureTests.xctestplan`, `UITests.xctestplan`, `UITests-iPad.xctestplan`, `AppPackage/Tests/VisualTests.xctestplan`, `AppPackage/Tests/SnapshotMatrix.xctestplan`.
- **Unit & reducer tests:**
  - `AppPackage/Tests/ReadingFeatureTests/` (22 test files, including `GestureHandlerTests.swift`, `ReaderPositionTests.swift`, `PageHandlerTests.swift`, `PagerSeedTests.swift`, `StripPageLayoutTests.swift`, `ContainerDataSourceTests.swift`, `ReaderPagesAccessibilityTests.swift`, `ReadingOrientationTests.swift`, `WebtoonReadingTests.swift`, `AutoPlayHandlerTests.swift`, `AnalyticsEmissionTests.swift`, `ReadingReducerImageFetchTests.swift`, `ReadingReducerPageSizeTests.swift`).
  - Note: There is **no** `ReadingSettingFeatureTests` target; `ReadingFeatureTests` already imports `ReadingSettingFeature` (`AppPackage/Package.swift:1224`).
  - `AppPackage/Tests/AppModelsTests/Persistent/` (`ReadingOrientationPreferencesTests.swift`, `WebtoonReadingPersistenceTests.swift` - model templates for optional `Setting` persistence tests).
  - `AppPackage/Tests/GalleryFeatureTests/` (`GalleryReadingSeedTests.swift`, `GalleryReadingProgressTests.swift`, `GalleryReadingReducerTests.swift`, `GalleryReadingLifecycleTests.swift`).
  - `AppPackage/Tests/FavoritesFeatureTests/ReadingEntryTests.swift`.
  - `AppPackage/Tests/DownloadsFeatureTests/` (`DownloadsReducerReadingDismissTests.swift`, `ReadingReducerFlushTests.swift`, `AppReadingFlushTests.swift`, `ReadingReducerLocalTests.swift`).
  - `AppPackage/Tests/HostedViewTests/` (e.g. `GalleryCopyAccessibilityActionsTests.swift` - template for testing `.accessibilityAction(.escape)`).
  - `AppPackage/Tests/VisualSnapshotTests/ReaderListPositionTests.swift` (directly calls `AdvancedList` at L713), `Snapshots/ReadingViewSnapshot.swift`, `Snapshots/ReadingSettingViewSnapshot.swift`.
- **UI tests (`EhPandaUITests/`):**
  - `ReaderPageSyncUITests.swift`, `ReaderRebuildUITests.swift`, `ReaderSliderPreviewUITests.swift`, `ReaderLiveTextTapUITests.swift`, `ReadingOrientationUITests.swift`, `DuoReadingPanelUITests.swift`.
- **Repository rules:** Tests run parallel by default (no `.serialized` without explicit owner approval). No test retries.

### 2.3 Localization Conventions

- **Shipped locales (6):** `en`, `de`, `ja`, `ko`, `zh-Hans`, `zh-Hant`.
- **Catalogs likely touched:**
  - `AppPackage/Sources/ReadingSettingFeature/Resources/Localizable.xcstrings` (page width title, when-it-takes-effect note, spoken accessibility value if needed, volume-button toggle label).
  - `AppPackage/Sources/ReadingSettingFeature/Resources/Constant.xcstrings` (if adding a percentage display format; follow `point_value`'s `%#@value@pt` pattern).
  - `AppPackage/Sources/ReadingFeature/Resources/Localizable.xcstrings` (only if new labels are needed; `.close` already exists).
- **Rules (`AGENTS.md`):**
  - Every numeric format argument must use a named `%#@variable@` substitution (never bare `%lld`/`%d` in the outer value). `en` and `de` plural category sets must match; `ja`/`ko`/`zh-Hans`/`zh-Hant` are `other`-only.
  - String (`%@`) arguments stay positional.
  - Non-translated keys (`"shouldTranslate": false`) must still include a `localizations` entry (`"state": "translated"`) for all 6 locales.
  - No em dashes or middle dots in localized copy.

### 2.4 Verification Gates

- `python3 Scripts/catalog/check_catalogs.py`
- `python3 Scripts/lint/lint_check.py` (includes SwiftLint `uikit_boundary`)
- `python3 Scripts/lint/public_api_check.py`
- `Build macOS` and `Build visionOS` (`Scripts/lint/platform_build_check.py`)
- Advisory visual report (`Scripts/visual/snapshot_advisory.py`) over touched reader and reading-setting screen groups during phase verification.
- Physical iPhone device checks:
  - `READER-01`: trace before fix, verify after fix.
  - `READER-10`: all five haptic events during swipe-to-close (including repeated appear/disappear in one touch).
  - `READER-13`: silent switch, wired headphones, Bluetooth headphones, battery on long reads, VoiceOver on, incoming call, sheet over reader (Reading settings, Share, Live Text), Control Center volume slider while open, rotation, Stage Manager on iPad, background/foreground, normal volume behavior after closing.

---

## 3. Design Gate Status

Snapshot `1796711602-1b7f` (`../ehpanda-design/app/STATUS.md`, 2026-12-08) covers the existing `Reader` (section 17) and `Settings Pages` / `ReadingSettingView` (section 19) boards, plus `AdvancedList`, `ControlPanel`, `ReadingToolbar`, `UnloadedPage`, `HorizontalImageStack`, and `LiveTextView`. It predates Phase 23's new UI:
- `READER-01` and `READER-02` have **no UI chrome changes** and are unblocked by the design snapshot.
- `READER-03..04` (page width row + footer note in `ReadingSettingView`), `READER-05..11` (liquid swipe-to-close bubble, edge vs finger origin, Reduce Motion cue), and `READER-12..13` (volume-button toggle in `ReadingSettingView`) require a `UI-SPEC.md` pass and an updated design snapshot before UI plans execute (per `AGENTS.local.md`).

---

## 4. Open Ambiguities / Discuss Items

Only genuine product/UX questions not settled by `REQUIREMENTS.md` or `ROADMAP.md`:

1. **`READER-01` exact reported trigger & resume-page overwrite:** Confirm via device trace whether the reported miss is a list/grid cover thumbnail tap (`GalleryReadingReducer`), a page thumbnail tap in Detail/Previews (with stale/cleared history or empty token), or both. Also confirm keeping existing behavior where tapping page thumbnail N overwrites `readingProgress` to N (no change requested by `READER-01`, since `recordGalleryOpen` only bumps recency and preserves `readingProgress`).
2. **`READER-02` visibility threshold & concurrent animation cap:** Confirm the exact "visible enough" rule (recommended: `visibleHeight / pageHeight >= 0.5` plus first/last page when scroll is at top/bottom edge) and the maximum number of simultaneously animating pages (recommended: cap at 2 or 3, prioritizing the current page).
3. **`READER-03` page width control, range, and step:** Choose `Slider` (matching `ScaleFactorRow`) vs `Picker`, minimum percentage (e.g. 30%, 40%, or 50%), and step size (e.g. 5% or 10%). Also confirm that single taps in the side bands remain panel-toggle only in vertical mode (matching existing `GestureHandler.onSingleTapGestureEnded`).
4. **`READER-04` visibility when `Match screen orientation` is enabled:** When in portrait with `readingDirection == .vertical` and `matchScreenOrientation == true` (so landscape automatically switches to horizontal), confirm whether to show the setting whenever `setting.readingDirection == .vertical || locksDirection` (relying on the footer note) or also hide it when `readingOrientation.isEnabled && !locksDirection`.
5. **`READER-05..10` swipe-to-close feel & bubble specifics:** Confirm (for design/UI-SPEC): edge trigger width in vertical mode (e.g. 24-32 pt), dismissal threshold distance (fixed pt vs container fraction), whether the horizontal-mode bubble stays anchored at the finger-down point or tracks horizontally, exact liquid bubble shape/glass treatment, haptic tick interval/strengths, and whether iPad pointer/trackpad drags trigger swipe-to-close (recommended: touch-only, with Escape key/X button for keyboard/pointer).
6. **`READER-12..13` missing spike selector details & unavailable-hook toggle UI:** Provide or re-capture the exact private class/selector names from the physical-iPhone volume spike before executing Plan 23-05. Also confirm how the `ReadingSettingView` toggle behaves when `VolumeButtonClient.isAvailable()` is `false` (broken on a future iOS version, or on macOS/visionOS): hidden, disabled with a note, or shown enabled and failing silently in the reader.
7. **AltStore PAL notarization timing:** Confirm whether a PAL notarization check should be run before closing Phase 23 given the owner policy that any private-API rejection removes the volume-button feature from all builds. *Resolved: the check is not part of Phase 23 (`D-15`).*

---

## 5. Suggested Plan Split

Follow `ROADMAP.md`'s required **single sequential order** (all five units share `ReadingFeature` files):

| Plan | Requirements | Scope | Key Files | Gate / Notes |
|---|---|---|---|---|
| **23-01: Thumbnail Open History** | `READER-01` | Run minimal device trace; record gallery open once in `ReadingReducer.onPresented` via `@Shared(.galleryHistory)`; add tests covering all 5 reader entry points (fresh, stale, empty token, progress preserved). | `ReadingReducer+Body.swift`, `ReadingFeatureTests`, `GalleryFeatureTests`, `DownloadsFeatureTests`, `FavoritesFeatureTests` | Unblocked by design snapshot. Trace on device before editing. |
| **23-02: Vertical Edge Animations** | `READER-02` | Pure visibility/edge helper; separate view-local `animatablePages` set in `AdvancedList` / `ReadingView` (leaving `scrollPosition` `.center`, `positionedID`, `AboveScreenHeightLock`, and `ReaderPosition` untouched); wire `isActive` for animated images only with concurrency cap; unit + `ReaderListPositionTests` + UI regression check. | `AdvancedList.swift`, `ReadingView.swift`, `ReadingFeature/Support/StripAnimationVisibility.swift`, `ReadingFeatureTests`, `ReaderListPositionTests.swift` | Unblocked by design snapshot. Keep new `AdvancedList` init param defaulted. |
| **23-03: Landscape Vertical Page Width** | `READER-03`, `READER-04` | Optional `Setting` field (`schemaVersion` stays 2) + persistence tests; `ReadingSettingView` control + footer note (hidden for horizontal directions) + 6-locale strings; centered narrowed strip width, side-band tap hit target, `positionedID` re-alignment on live width change, `UnloadedPage` progress bar width bound, `GestureHandler` zoom/pan bounds for narrowed width; tests + `HostedViewTests`. | `Setting.swift`, `ReadingSettingView.swift`, `ReadingSettingFeature/Resources/*.xcstrings`, `ReadingView.swift`, `AdvancedList.swift`, `ReadingViewComponents.swift`, `GestureHandler.swift`, `AppModelsTests`, `ReadingFeatureTests` | After design gate. |
| **23-04: Swipe-to-Close Reader** | `READER-05`..`READER-11` | Additive `HapticsClient` intensity/prepared-generator API + `#else` `.noop`; pure `CloseSwipeStateMachine` + unit tests; single-touch/pinch/cancel gesture bridge in `ReadingFeature/Platform/` + `#else` twin; liquid bubble overlay (`PlatformGlass` / `PlatformGlassEffectContainer`) + Reduce Motion size cue; `.accessibilityAction(.escape)` (preserving X button & existing X-button drag); tests + `HostedViewTests` + physical iPhone haptics check. | `HapticsClient/*`, `ReadingFeature/Platform/CloseSwipeGesture.swift`, `ReadingFeature/Support/CloseSwipe*.swift`, `ReadingView.swift`, `ReadingView+Gestures.swift`, `AppTools/View+PlatformGlass.swift` (if needed), `ReadingFeatureTests`, `HostedViewTests` | After design gate. Requires physical iPhone check (`READER-10`). |
| **23-05: Volume-Button Paging** | `READER-12`, `READER-13` | New `VolumeButtonClient` module (`.swiftlint.yml`, neutral public API, `Platform/VolumeButtonClient+Live.swift` with `#if os(iOS)` runtime-resolved private hook + `#else` `.noop`); optional `Setting` field (default `false`); `ReadingSettingView` toggle + 6-locale strings; `ReadingReducer` lifecycle wiring (active only when presented, enabled, scene active, `destination == nil`); synthetic-event reducer tests; cross-platform builds; full physical iPhone device checklist. | `AppPackage/Package.swift`, `AppPackage/Sources/VolumeButtonClient/**`, `Setting.swift`, `ReadingSettingView.swift`, `ReadingSettingFeature/Resources/Localizable.xcstrings`, `ReadingReducer*.swift`, `ReadingFeatureTests` | **Last in sequence.** After design gate + spike selector confirmation. Requires physical iPhone check (`READER-13`). |
