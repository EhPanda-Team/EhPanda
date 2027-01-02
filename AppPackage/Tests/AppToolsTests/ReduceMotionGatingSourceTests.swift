import CustomDump
import Foundation
import Testing

/// Pins the Reduce Motion gating inventory that Phase 16 D-29 settled.
///
/// D-29 is a judgement made once: motion that changes position or size — slides, scale, rotation,
/// implicit list diffs, height changes — is gated on `accessibilityReduceMotion` and degrades to a
/// dissolve or to nothing, while opacity crossfades, colour changes and `.contentTransition(.numericText)`
/// digit rolls stay ungated, because they are not vestibular triggers and flattening them would remove
/// motion Apple never asked to remove. Nothing in the build enforces that line: an animation added
/// without a gate compiles, and so does a well-meaning gate on a crossfade. Both land silently, and
/// the next person reading the site cannot tell a deliberate omission from an oversight.
///
/// This suite freezes the call as equalities over the live source (plans 16-20 and 16-21): the files
/// that read the environment value and how many times, the ternary predicates per file, the two
/// `withAnimation` gates, every executable line that mentions the gate value at all, and the repo-wide
/// count of `numericText` sites with a check that none of those lines carries the gate. Each table is
/// exact and two-directional — a file that gains or loses a gate fails, and so does a file outside the
/// table that acquires one — so a regression and an over-gate both fail here instead of shipping.
///
/// The pattern is `DownloadSourceInventoryTests`: a repository-root walk (shared `RepositoryWalk`),
/// known members so an enumerator that walked nothing cannot pass vacuously, detection tokens assembled
/// from fragments so a repository grep gate cannot match the suite that pins it, comment lines
/// excluded so a doc that describes a gate is not counted as one, and per-file tables asserted beside
/// separately counted totals.
///
/// Three gate shapes exist in the tree that the ternary token does not see, and the mention census is
/// what pins them: the toast transition's ternary is broken across lines (`reduceMotion` alone, then
/// `? .opacity`), the privacy mask composes the value with `||` before its `?`, and the Detail
/// header composes it with `&&` into `spinsDownloadIcon` and the pulse's `isActive:`. A new gate of
/// any shape still moves its file's mention count, which is the equality that catches it.
///
/// One gate is a deliberate exception to D-29: the Home card gradient applies a palette that arrives
/// after the card appears at once under Reduce Motion, a colour change D-29 would leave ungated. The
/// card already skipped its first fade under Reduce Motion, and the owner approved extending that to
/// a late palette (17-05-PLAN.md, 2026-10-08).
///
/// The first launch (Phase 18 UI-SPEC C-1) is another: its step change slides and its handover to the
/// app crossfades, and under Reduce Motion the spec turns the slide into a dissolve and shortens both
/// crossfades from 0.35s and 0.3s to 0.2s. The crossfades still run; only their length reads the value.
///
/// The Detail header's download ring is a third: while a download waits its turn the ring's track is twelve dashes,
/// and when the download starts they cross-fade into the solid track over 0.3s, an opacity change D-29 would leave
/// ungated. The owner's design for the ring switches the track at once under Reduce Motion (2026-11-21).
///
/// Comment moderation (Phase 18 UI-SPEC C-4, C-6, C-8) animates a Block or Unblock with `.default` and with none
/// under Reduce Motion: in the comments list every row of the author collapses or expands, a height change D-29
/// gates anyway; in the Detail strip a card turns into its collapsed card of the same size, gated because the
/// spec gives the strip the list's rule.
///
/// The Login backdrop (19-10) is two waves that slide sideways from the wall clock for as long as the page is open, a
/// position change D-29 gates: under Reduce Motion they stand still at a fixed phase.
///
/// The Read button's progress ring (Port #462) grows its arc to the new page once the reader's cover has finished
/// closing, a length change D-29 gates: the growth is a programmatic change from the cover's dismissal, so it is a
/// gated `withAnimation`, and under Reduce Motion the arc takes its new length at once, as the design asks.
///
/// The Gallery Detail favorite heart (Phase 24 UI-SPEC) gates both of its visibility animations
/// (`!isFavorited` and `isFavorited`) with `reduceMotion ? nil : .default` so heart state and tint switch at once
/// under Reduce Motion.
///
/// The Favorites list (Phase 24 UI-SPEC) gates its gallery-membership removal animation with
/// `reduceMotion ? nil : .default` so rows remove immediately with no animation under Reduce Motion.
///
/// The macOS Filters popover gates the Advanced disclosure's top slide and height animation, and the macOS
/// Gallery Hero Header gates its inline rating strip disclosure, cover-tinted wash fade (matching the Home
/// card palette rule), download preparation pulse, and scroll-reveal toolbar title fade on `reduceMotion`.
///
/// The Phase 35 skeleton kit centralizes its Reduce Motion handling in `SkeletonContainer.swift`:
/// under Reduce Motion the diagonal shimmer sweep pauses to a static fill (`TimelineView` stops ticking) and
/// skeleton-to-content swaps become instantaneous (`animation: nil` instead of the `0.2 s` `.easeOut` crossfade).
///
/// Phase 35 Hero Transitions (35-09, 35-10) also disable zoom scale/morphing on `GalleryView`,
/// `GallerySheetView`, `PreviewsView`, `View+GalleryReading`, and `DownloadsView` under Reduce Motion
/// (`isZoomEnabled: !reduceMotion && resolvedSource != nil`), falling back to standard non-zooming navigation.
@Suite
struct ReduceMotionGatingSourceTests {
    private struct ScannedFile {
        /// Path relative to `sourcesDirectory`, unique across modules.
        let relativePath: String
        let contents: String
    }

    private static let sourcesDirectory = "AppPackage/Sources"

    /// One file from each of three modules the inventory spans, so a walk that silently returned an
    /// empty or partial tree cannot let a table pass vacuously.
    private static let knownMembers = [
        "DownloadsFeature/DownloadsView.swift",
        "ReadingFeature/ReadingView.swift",
        "SystemNotification/View+Toast.swift"
    ]

    // MARK: - Detection tokens, assembled so this file matches none of them

    /// The environment key path's property name.
    private static var environmentReadToken: String { "accessibility" + "ReduceMotion" }
    /// The house predicate shape `reduceMotion ? gated : ungated`.
    private static var ternaryPredicateToken: String { "reduce" + "Motion ?" }
    /// The programmatic-change shape `withAnimation(reduceMotion ? nil : …)`.
    private static var withAnimationGateToken: String { "with" + "Animation(reduce" + "Motion" }
    /// The gate value's name, whatever expression it sits in.
    private static var gateValueToken: String { "reduce" + "Motion" }
    /// The digit-roll transition D-29 keeps ungated.
    private static var numericTextToken: String { ".content" + "Transition(.numeric" + "Text" }

    // Duo integration: Home owns its existing gate in HomeNavigationView; moving the reader controls
    // adds one position-animation predicate in ControlPanel, consistent with D-29.
    // MARK: - Pinned inventory

    /// Files reading `\.accessibilityReduceMotion`, with how many views in each read it.
    private static let expectedEnvironmentReads: [String: Int] = [
        // The first-launch checkbox and choice cards drop their glyph's replace effect (UI-SPEC C-2, C-3).
        "AppComponents/CheckboxToggleStyle.swift": 1,
        "AppComponents/ChoiceCard.swift": 1,
        // Skeleton container shimmer pause + skeleton-to-content swap (Phase 35 LOAD-01).
        "AppComponents/Skeleton/SkeletonContainer.swift": 3,
        "AppComponents/ViewModifiers.swift": 1,
        "AppFeature/FirstLaunch/FirstLaunchGateView.swift": 1,
        "AppFeature/RootView.swift": 1,
        "AppFeature/View/Mac/MacWindowBridge.swift": 1,
        "GalleryFeature/Comments/CommentsView.swift": 1,
        "GalleryFeature/Components/CommentComposer.swift": 1,
        "GalleryFeature/GallerySheetView.swift": 1,
        "GalleryFeature/GalleryView+HeaderSection.swift": 1,
        // Hero Header (header + extracted ambient wash + scroll-reveal toolbar title).
        "GalleryFeature/GalleryView+MacHeroHeader.swift": 3,
        // The comments strip's Block and Show animations (UI-SPEC C-8).
        "GalleryFeature/GalleryView+Subviews.swift": 1,
        "GalleryFeature/GalleryView.swift": 1,
        "GalleryFeature/FolderManager/FolderManagerView.swift": 1,
        "GalleryFeature/GalleryReading/View+GalleryReading.swift": 1,
        // The Report form's sent checkmark bounce and its animated footers (UI-SPEC C-13).
        "GalleryFeature/Moderation/ReportFormView.swift": 1,
        "GalleryFeature/Previews/PreviewsView.swift": 1,
        "GalleryFeature/Torrents/TorrentsView.swift": 1,
        "GalleryListComponents/GalleryList.swift": 1,
        // The one gate of select mode's motion, which every selecting page uses (G-11).
        "GalleryListComponents/Selection/GalleryListSelection.swift": 1,
        "DownloadsFeature/DownloadsView+Subviews.swift": 2,
        "DownloadsFeature/DownloadsView.swift": 1,
        "FavoritesFeature/FavoritesView.swift": 1,
        "FiltersFeature/FiltersView.swift": 1,
        "HomeFeature/GalleryCardCell.swift": 1,
        "HomeFeature/HomeNavigationView.swift": 1,
        "ImageLimitFeature/Views/AccountImageLimitSection.swift": 1,
        "ImageLimitFeature/Views/ReaderImageLimitView.swift": 1,
        "QuickSearchFeature/QuickSearchView.swift": 1,
        // The reader view gates its zoom and drag; its horizontal pager, a separate view since 18-07, reads the
        // value itself to gate the page slide (the same gate the reader's jump carried before).
        "ReadingFeature/ReadingView.swift": 2,
        "ReadingFeature/Support/AdvancedList.swift": 1,
        "ReadingFeature/Support/ControlPanel.swift": 1,
        "ReadingFeature/Support/LiveTextScanCapsuleView.swift": 1,
        // The macOS thumbnail strip jumps directly to the active page without slide animation under Reduce Motion.
        "ReadingFeature/Support/MacReaderThumbnailStrip.swift": 1,
        "ReadingFeature/Support/SwipeCloseBubbleView.swift": 1,
        "ReadingFeature/Support/VisionReaderOrnament.swift": 1,
        // The Image Search entry sheet gates preview, banner, and progress transitions (29-UI-SPEC).
        "SearchFeature/ImageSearch/ImageSearchView.swift": 1,
        "SearchFeature/SearchRootView.swift": 1,
        "SettingFeature/FilterRules/FilterRuleEditorView.swift": 1,
        "SettingFeature/FilterRules/FilterRulesView.swift": 1,
        "SettingFeature/GeneralSetting/GeneralSettingView.swift": 1,
        // The Login backdrop's waves slide from the wall clock; under Reduce Motion they stand still (19-10).
        "SettingFeature/WaveForm.swift": 1,
        "SystemNotification/View+Toast.swift": 1
    ]
    // Raised by ImageSearchView (+1), ImageLimitFeature/Views (+2), VisionReaderOrnament (+1),
    // SkeletonContainer (+3), LiveTextScanCapsuleView (+1), GallerySheetView (+1),
    // PreviewsView (+1), and View+GalleryReading (+1).
    private static let expectedEnvironmentReadTotal = 50

    /// Executable lines carrying the ternary predicate, per file.
    private static let expectedTernaryPredicates: [String: Int] = [
        "AppComponents/CheckboxToggleStyle.swift": 1,
        "AppComponents/ChoiceCard.swift": 1,
        "AppComponents/Skeleton/SkeletonContainer.swift": 2,
        "AppFeature/FirstLaunch/FirstLaunchGateView.swift": 2,
        "AppFeature/RootView.swift": 1,
        "AppFeature/View/Mac/MacWindowBridge.swift": 1,
        "GalleryFeature/Comments/CommentsView.swift": 2,
        "GalleryFeature/Components/CommentComposer.swift": 1,
        // The download ring's dashed track switches at once under Reduce Motion (owner decision, 2026-11-21),
        // the Read button's ring grows its arc once the reader has closed (Port #462), and the favorite heart's
        // filled/unfilled visibility pair switches at once under Reduce Motion (Phase 24 UI-SPEC).
        "GalleryFeature/GalleryView+HeaderSection.swift": 4,
        "GalleryFeature/GalleryView+MacHeroHeader.swift": 3,
        "GalleryFeature/GalleryView+Subviews.swift": 2,
        "GalleryFeature/GalleryView.swift": 4,
        "GalleryFeature/FolderManager/FolderManagerView.swift": 1,
        "GalleryFeature/Moderation/ReportFormView.swift": 2,
        "GalleryFeature/Torrents/TorrentsView.swift": 1,
        "GalleryListComponents/GalleryList.swift": 1,
        "GalleryListComponents/Selection/GalleryListSelection.swift": 1,
        "DownloadsFeature/DownloadsView+Subviews.swift": 3,
        "DownloadsFeature/DownloadsView.swift": 1,
        "FavoritesFeature/FavoritesView.swift": 1,
        "FiltersFeature/FiltersView.swift": 2,
        "HomeFeature/GalleryCardCell.swift": 4,
        "HomeFeature/HomeNavigationView.swift": 1,
        "ImageLimitFeature/Views/AccountImageLimitSection.swift": 1,
        "ImageLimitFeature/Views/ReaderImageLimitView.swift": 1,
        "QuickSearchFeature/QuickSearchView.swift": 1,
        "ReadingFeature/ReadingView.swift": 4,
        "ReadingFeature/Support/ControlPanel.swift": 3,
        "ReadingFeature/Support/VisionReaderOrnament.swift": 1,
        "SearchFeature/ImageSearch/ImageSearchView.swift": 1,
        "SearchFeature/SearchRootView.swift": 1,
        "SettingFeature/FilterRules/FilterRuleEditorView.swift": 1,
        "SettingFeature/FilterRules/FilterRulesView.swift": 1,
        "SettingFeature/GeneralSetting/GeneralSettingView.swift": 1,
        "SettingFeature/WaveForm.swift": 1,
        "SystemNotification/View+Toast.swift": 1
    ]
    // Raised by ImageSearchView (+1), ImageLimitFeature/Views (+2), Phase 33 visionOS views (+3), and
    // SkeletonContainer (+2).
    private static let expectedTernaryPredicateTotal = 60

    /// The deep-linked comment scroll, the reader's page jump, and the Read button's ring growing once the
    /// reader has closed.
    private static let expectedWithAnimationGateTotal = 3

    /// Executable lines mentioning the gate value at all — reads, predicates, compositions, and the
    /// parameter plumbing that hands it to a child — per file.
    private static let expectedGateMentions: [String: Int] = [
        "AppComponents/CheckboxToggleStyle.swift": 2,
        "AppComponents/ChoiceCard.swift": 2,
        "AppComponents/Skeleton/SkeletonContainer.swift": 6,
        "AppComponents/ViewModifiers.swift": 2,
        "AppFeature/FirstLaunch/FirstLaunchGateView.swift": 3,
        "AppFeature/RootView.swift": 2,
        "AppFeature/View/Mac/MacWindowBridge.swift": 2,
        "GalleryFeature/Comments/CommentsView.swift": 3,
        "GalleryFeature/Components/CommentComposer.swift": 2,
        "GalleryFeature/GallerySheetView.swift": 2,
        // The read, the spin and the pulse it composes, the download ring track's ternary, the Read ring's,
        // and the favorite heart visibility pair.
        "GalleryFeature/GalleryView+HeaderSection.swift": 7,
        "GalleryFeature/GalleryView+MacHeroHeader.swift": 7,
        "GalleryFeature/GalleryView+Subviews.swift": 3,
        "GalleryFeature/GalleryView.swift": 7,
        "GalleryFeature/FolderManager/FolderManagerView.swift": 2,
        "GalleryFeature/GalleryReading/View+GalleryReading.swift": 2,
        "GalleryFeature/Moderation/ReportFormView.swift": 4,
        "GalleryFeature/Previews/PreviewsView.swift": 2,
        "GalleryFeature/Torrents/TorrentsView.swift": 2,
        "GalleryListComponents/GalleryList.swift": 2,
        "GalleryListComponents/Selection/GalleryListSelection.swift": 2,
        "DownloadsFeature/DownloadsView+Subviews.swift": 8,
        "DownloadsFeature/DownloadsView.swift": 3,
        "FavoritesFeature/FavoritesView.swift": 2,
        "FiltersFeature/FiltersView.swift": 3,
        "HomeFeature/GalleryCardCell.swift": 12,
        "HomeFeature/HomeNavigationView.swift": 2,
        "ImageLimitFeature/Views/AccountImageLimitSection.swift": 2,
        "ImageLimitFeature/Views/ReaderImageLimitView.swift": 2,
        "QuickSearchFeature/QuickSearchView.swift": 2,
        "ReadingFeature/ReadingView.swift": 7,
        "ReadingFeature/Support/AdvancedList.swift": 2,
        "ReadingFeature/Support/ControlPanel.swift": 4,
        "ReadingFeature/Support/LiveTextScanCapsuleView.swift": 2,
        "ReadingFeature/Support/MacReaderThumbnailStrip.swift": 2,
        "ReadingFeature/Support/SwipeCloseBubbleView.swift": 2,
        "ReadingFeature/Support/VisionReaderOrnament.swift": 2,
        "SearchFeature/ImageSearch/ImageSearchView.swift": 2,
        "SearchFeature/SearchRootView.swift": 2,
        "SettingFeature/FilterRules/FilterRuleEditorView.swift": 2,
        "SettingFeature/FilterRules/FilterRulesView.swift": 2,
        "SettingFeature/GeneralSetting/GeneralSettingView.swift": 2,
        // The read, the paused timeline, the phase call's argument and parameter, and its ternary.
        "SettingFeature/WaveForm.swift": 6,
        "SystemNotification/View+Toast.swift": 3
    ]
    // Raised by ImageSearchView (+2), ImageLimitFeature/Views (+4), Phase 33 visionOS views (+4),
    // SkeletonContainer (+6), LiveTextScanCapsuleView (+2), and Phase 35 hero transition views (+9).
    private static let expectedGateMentionTotal = 142

    /// `.contentTransition(.numericText…)` sites across the tree; every one stays ungated (D-29).
    private static let expectedNumericTextTotal = 16

    // MARK: - Environment reads

    @Test
    func environmentReadsMatchTheRecordedInventory() throws {
        let files = try Self.scannedFiles()

        let reads = Self.census(of: Self.environmentReadToken, in: files)
        #expect(
            reads == Self.expectedEnvironmentReads,
            """
            The set of views reading accessibilityReduceMotion moved. Re-derive the D-29 inventory \
            (position / size motion in, opacity / colour / digits out), then update this table.
            """
        )
        expectNoDifference(
            Self.occurrences(of: Self.environmentReadToken, in: Self.joinedExecutableLines(of: files)),
            Self.expectedEnvironmentReadTotal
        )
    }

    // MARK: - Gate predicates

    @Test
    func ternaryPredicatesMatchTheRecordedInventory() throws {
        let files = try Self.scannedFiles()

        let predicates = Self.census(of: Self.ternaryPredicateToken, in: files)
        #expect(
            predicates == Self.expectedTernaryPredicates,
            """
            The per-file count of `reduceMotion ?` predicates moved. A new gate must be position or \
            size motion and a removed one must have been re-judged; re-derive, then update this table.
            """
        )
        expectNoDifference(
            Self.occurrences(of: Self.ternaryPredicateToken, in: Self.joinedExecutableLines(of: files)),
            Self.expectedTernaryPredicateTotal
        )

        for file in predicates.keys {
            #expect(
                Self.expectedEnvironmentReads[file] != nil,
                "\(file) gates on the value without reading the environment in that file."
            )
        }
    }

    @Test
    func withAnimationGatesMatchTheRecordedTotal() throws {
        let files = try Self.scannedFiles()

        let gates = Self.census(of: Self.withAnimationGateToken, in: files)
        expectNoDifference(gates.values.reduce(0, +), Self.expectedWithAnimationGateTotal)

        for file in gates.keys {
            #expect(
                Self.expectedEnvironmentReads[file] != nil,
                "\(file) wraps a change in a gated withAnimation without reading the environment."
            )
        }
    }

    @Test
    func gateMentionsMatchTheRecordedInventory() throws {
        let files = try Self.scannedFiles()

        let mentions = Self.census(of: Self.gateValueToken, in: files)
        #expect(
            mentions == Self.expectedGateMentions,
            """
            The executable lines mentioning the gate value moved somewhere. This census sees every \
            gate shape, including the composed and line-broken ones the ternary token misses; \
            re-derive the site, judge it under D-29, then update this table.
            """
        )
        expectNoDifference(
            Self.occurrences(of: Self.gateValueToken, in: Self.joinedExecutableLines(of: files)),
            Self.expectedGateMentionTotal
        )
        expectNoDifference(Set(mentions.keys), Set(Self.expectedEnvironmentReads.keys))
    }

    // MARK: - Sites that stay ungated

    @Test
    func numericTextSitesStayUngated() throws {
        let files = try Self.scannedFiles()

        let numericTextLines = files.flatMap({ file in
            Self.executableLines(in: file.contents)
                .filter({ $0.contains(Self.numericTextToken) })
                .map({ (file: file.relativePath, line: $0) })
        })
        expectNoDifference(numericTextLines.count, Self.expectedNumericTextTotal)
        expectNoDifference(
            Self.occurrences(of: Self.numericTextToken, in: Self.joinedExecutableLines(of: files)),
            Self.expectedNumericTextTotal
        )

        for site in numericTextLines {
            #expect(
                site.line.contains(Self.gateValueToken) == false,
                "\(site.file) gates a numericText digit roll on Reduce Motion; D-29 keeps those ungated."
            )
        }
    }
}

// MARK: - Counting

private extension ReduceMotionGatingSourceTests {
    /// Per-file occurrences of `token` on executable lines, listing only the files that carry it.
    ///
    /// Comment lines are skipped because the gates are described BY comments: counting those
    /// mentions would make the doc that explains a gate part of the gate count, so rewording a
    /// sentence would move the number it stands for.
    private static func census(of token: String, in files: [ScannedFile]) -> [String: Int] {
        var counts = [String: Int]()
        for file in files {
            let count = occurrences(of: token, in: executableLines(in: file.contents).joined(separator: "\n"))
            guard count > 0 else { continue }
            counts[file.relativePath] = count
        }
        return counts
    }

    static func executableLines(in contents: String) -> [String] {
        contents
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map(String.init)
            .filter({ $0.trimmingCharacters(in: .whitespaces).hasPrefix("//") == false })
    }

    private static func joinedExecutableLines(of files: [ScannedFile]) -> String {
        files.map({ executableLines(in: $0.contents).joined(separator: "\n") }).joined(separator: "\n")
    }

    static func occurrences(of token: String, in text: String) -> Int {
        text.components(separatedBy: token).count - 1
    }
}

// MARK: - Scanning

private extension ReduceMotionGatingSourceTests {
    /// Every Swift file under `AppPackage/Sources`, keyed relative to it.
    ///
    /// The walk is scoped to production source: the tokens are assembled from fragments so this
    /// suite would not match itself, but the test trees hold view doubles and fixtures whose gates
    /// are not D-29 sites, and counting them would re-base every table the moment one appeared.
    private static func scannedFiles() throws -> [ScannedFile] {
        let sources = try RepositoryWalk.repositoryRoot().appending(path: sourcesDirectory)
        let enumerator = try #require(
            FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil)
        )
        var files = [ScannedFile]()

        for case let url as URL in enumerator where url.pathExtension == "swift" {
            files.append(
                ScannedFile(
                    relativePath: RepositoryWalk.relativePath(of: url, under: sources),
                    contents: try String(contentsOf: url, encoding: .utf8)
                )
            )
        }

        try #require(files.isEmpty == false)
        for knownMember in knownMembers {
            try #require(
                files.contains(where: { $0.relativePath == knownMember }),
                "The scan lost its known member \(knownMember); it refuses a vacuous walk."
            )
        }
        return files
    }
}
