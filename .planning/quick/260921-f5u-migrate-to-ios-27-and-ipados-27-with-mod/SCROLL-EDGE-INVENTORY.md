# iOS 27 page and scroll-edge inventory

All paths below are relative to `AppPackage/Sources/`. The fourth column records verified source coverage; runtime evidence is recorded separately in `260921-f5u-VERIFICATION.md`. Every row is required; multiple rows can inherit from one documented ancestor. A successful source scan alone does not prove a visible blur.

Apply `.platformScrollEdgeEffect(.soft, for: .top)` (the `AppTools` wrapper of `.scrollEdgeEffectStyle(.soft, for: .top)`, a no-op on visionOS; the call sites move to it module by module in Phase 21) directly to each app-owned page content root (inside its NavigationStack, and before presentation modifiers); native List/Form/ScrollView/TextEditor descendants inherit it. Use explicit page modifiers at presented roots because sheet/cover boundaries must not rely on ancestor propagation. Do not modify row atoms merely to satisfy a text count. The effect becomes visible only when native scrolling and edge geometry permit it. Non-scrolling states still carry the page policy. Keep horizontal carousels' other edges unchanged.

| Page | File | Actual host / required coverage | Implementation evidence |
|---|---|---|---|
| Home | `HomeFeature/HomeSectionsView.swift` | single ScrollView on iPad and ordinary iPhones; independent left/right ScrollViews on open/half-fold Duo landscape, each in its own navigation host (D91 withdraws iPad Home panes) | Each vertical ScrollView carries the modifier directly. |
| Home list sheets | `HomeFeature/HomeSheetView.swift` | Frontpage, Popular, Toplists, Watched and History NavigationStacks in HomePaneSheet-owned UIHostingControllers across the fold | Explicit modifier on the presentation content root; each child retains its own page policy. |
| Frontpage | `HomeFeature/Frontpage/FrontpageView.swift` | GalleryList wrapper; row and grid hosts inherit | GalleryList.swift shared row/grid content root; Frontpage inherits. |
| Popular | `HomeFeature/Popular/PopularView.swift` | GalleryList wrapper; both modes inherit | GalleryList.swift shared row/grid content root; Popular inherits. |
| Watched | `HomeFeature/Watched/WatchedView.swift` | GalleryList plus logged-out/empty branch | GalleryList.swift logged-in host; Watched NotLoginView has its own modifier. |
| Toplists | `HomeFeature/Toplists/ToplistsView.swift` | GalleryList; each ranking selection | GalleryList.swift shared ranking content root; Toplists inherits. |
| History | `HomeFeature/History/HistoryView.swift` | GalleryList; populated and empty | GalleryList.swift shared history content root; History inherits. |
| Search root | `SearchFeature/SearchRootView.swift` | main ScrollView; suggestions and history | SearchRootView.swift NavigationStack suggestions ScrollView; direct host. |
| Search results | `SearchFeature/SearchView.swift` | GalleryList; keyword query, focused search, and `.image` results mode (`ImageSearchHeader`, `ImageSearchNoHitsView`) | GalleryList.swift shared results content root carries `.soft` top scroll edge; `SearchView` keyword and `.image` modes inherit. |
| Image Search | `SearchFeature/ImageSearch/ImageSearchView.swift` | `Form` inside its own sheet `NavigationStack` | ImageSearchView.swift `Form` directly carries `.platformScrollEdgeEffect(.soft, for: [.top, .bottom])`. |
| Favorites | `FavoritesFeature/FavoritesView.swift` | GalleryList and login-required branch; iPhone/iPad container; soft bottom edge while selecting or when tab bar sits at bottom | GalleryList.swift logged-in host (`.soft` top); FavoritesView applies `.soft` bottom edge while selecting or on bottom-bar placement (`automatic` otherwise); Favorites NotLoginView has its own `.soft` top modifier. |
| Library | `AppFeature/View/Library/LibraryView.swift` | NavigationSplitView sidebar List, detail and empty roots; bottom-bar soft edge when tab bar sits at bottom | Direct soft/top policy on each root and soft/automatic bottom policy on `tabBarPlacement == .bottomBar`; child Favorites/Downloads pages raise `.soft` bottom edge while selecting; each presented source retains its own policy. |
| Downloads | `DownloadsFeature/DownloadsView.swift` | Row List, regular grid ScrollView and empty/loading branches; soft bottom edge while selecting or when tab bar sits at bottom | DownloadsView.swift downloadsList inside GalleryNavigationContainer (`.soft` top); iOS selection container applies `.soft` bottom edge while selecting or on bottom-bar placement (`automatic` otherwise). |
| Download inspector | `DownloadsFeature/DownloadsView+Subviews.swift` | DownloadInspectorView List and operation/error states | DownloadsView+Subviews.swift DownloadInspectorView List/Group root; direct host. |
| Historical Downloads inspector presentation — retired D88 | `DownloadsFeature/DownloadInspectionView.swift` (removed by rollback) | D87 trial hosted Details navigation or Pages NavigationStack in a native inspector | Historical root carried explicit soft top-edge policy. D88 removes the trial and restores the existing Download inspector / Gallery sheet presentation roots below; this is not a current page. |
| Gallery detail | `GalleryFeature/GalleryView.swift` | main ScrollView; push and iPad modal | GalleryView.swift main content ScrollView; modifier is inside the caller-owned navigation/presentation root. |
| Gallery sheet | `GalleryFeature/GallerySheetView.swift` | shared modal NavigationStack, hosted by HomePaneSheet for fold-aware Home presentations and SwiftUI sheets for global routing | Explicit modifier on the presentation NavigationStack; Detail and pushed destinations retain their own page policies. |
| Previews | `GalleryFeature/Previews/PreviewsView.swift` | ScrollView | PreviewsView.swift page ScrollView; direct host. |
| Comments | `GalleryFeature/Comments/CommentsView.swift` | List inside ScrollViewReader with bottom floating CommentComposer | CommentsView.swift page List/ScrollViewReader root carries soft top and bottom scroll edges (`[.top, .bottom]`). |
| Gallery information | `GalleryFeature/GalleryInfos/GalleryInfosView.swift` | List | GalleryInfosView.swift page List root; direct host. |
| Gallery search | `GalleryFeature/GallerySearch/GallerySearchView.swift` | GalleryList; both modes | GalleryList.swift shared gallery-search row/grid root; inherits. |
| Archives | `GalleryFeature/Archives/ArchivesView.swift` | both ScrollView layouts: fitting card layout and AX scroll layout | ArchivesView.swift pinned and scrolling ScrollView layouts; both direct hosts. |
| Torrents | `GalleryFeature/Torrents/TorrentsView.swift` | List in sheet NavigationStack | TorrentsView.swift List and ActivityView presentation roots; direct hosts. |
| Tag detail | `GalleryFeature/Components/TagDetailView.swift` | vertical ScrollView; horizontal image strip inherits | TagDetailView.swift vertical ScrollView inside NavigationStack; direct host. |
| Folder manager | `GalleryFeature/FolderManager/FolderManagerView.swift` | List in sheet | FolderManagerView.swift sheet List root; direct host. |
| Filters | `FiltersFeature/FiltersView.swift` | Form | FiltersView.swift Form root; direct host. |
| Date seek | `DateSeekFeature/DateSeekPickerView.swift` | Form | DateSeekPickerView.swift Form root; direct host. |
| Quick search | `QuickSearchFeature/QuickSearchView.swift` | list and scrolling suggestions branches | QuickSearchView.swift list page root; direct host. |
| Quick-search word editor | `QuickSearchFeature/QuickSearchView.swift` | EditWordView Form destination | QuickSearchView.swift EditWordView Form destination; direct host. |
| Save-search editor sheet (261123-1ep) | `QuickSearchFeature/NewSavedSearchView.swift` | Sheet from the Search and Detail search results pages; NavigationStack rooted at EditSavedSearchView's Form | QuickSearchView.swift EditSavedSearchView Form root carries the modifier inside the sheet's NavigationStack; direct host. |
| List direct reader cover (D89, D146) | `GalleryFeature/GalleryReading/View+GalleryReading.swift`, applied by every gallery list host (Front Page, Popular, Toplists, Watched, History, Search, Detail search, Favorites) | Native fullScreenCover hosting ReadingView | ReadingView page root explicitly carries the soft top-edge policy inside the presentation boundary. |
| Reader horizontal | `ReadingFeature/ReadingView.swift` | horizontalPagingList ScrollView plus reader page root | ReadingView.swift page root and horizontalPagingList ScrollView; direct hosts (Phase 30 `ReaderImageLimitView` sits inside `UnloadedPage` with zero new scroll hosts). |
| Reader vertical | `ReadingFeature/Support/AdvancedList.swift` | native vertical ScrollView; no app-owned UIScrollView bridge found | AdvancedList.swift vertical ScrollView; direct host (Phase 30 `ReaderImageLimitView` sits inside `UnloadedPage` with zero new scroll hosts). |
| Reader settings sheet | `ReadingSettingFeature/ReadingSettingView.swift` | Form; shared with Settings navigation | ReadingSettingView.swift Form root; direct host. |
| Settings | `SettingFeature/SettingView.swift` | main ScrollView; tab and iPad sheet | SettingView.swift main content ScrollView; direct host. |
| Account settings | `SettingFeature/AccountSetting/AccountSettingView.swift` | Form | AccountSettingView.swift Form; direct host (Phase 30 `AccountImageLimitSection` renders inline inside the Form without a new scroll host). |
| Filter Rules | `SettingFeature/FilterRules/FilterRulesView.swift` | List, with the empty-state overlay; Settings stack and iPad Settings sheet | FilterRulesView.swift List; direct host. |
| New Rule / Edit Rule | `SettingFeature/FilterRules/FilterRuleEditorView.swift` | Form in its own NavigationStack, presented as a sheet from Filter Rules | FilterRuleEditorView.swift Form; direct host. |
| My Tags | `SettingFeature/MyTags/MyTagsView.swift` | Form, with NotLoginView, ErrorView and LoadingView states; WebView sheet | MyTagsView.swift state Group (every branch) and WebView sheet root; direct hosts. |
| Add Tag / Edit Tag | `MyTagEditor/MyTagEditorView.swift` | Form in its own NavigationStack, a sheet from My Tags and from Detail | MyTagEditorView.swift Form; direct host. |
| Login | `SettingFeature/Login/LoginView.swift` | Login form responsive scrolling branch and fixed branch; web sheet wrappers | LoginView.swift form branches and web/challenge presentation roots; direct hosts. |
| Web login | `SettingFeature/Components/WebView.swift` | WKWebView.scrollView.topEdgeEffect.style = .soft; SwiftUI page root at presentation | WebView.swift owns the UIKit property; AccountSettingView/LoginView apply the SwiftUI presentation-root modifier. |
| Web challenge | `SettingFeature/Components/ChallengeWebView.swift` | WKWebView.scrollView.topEdgeEffect.style = .soft; SwiftUI page root at presentation | ChallengeWebView.swift owns the UIKit property; LoginView applies the SwiftUI challenge presentation-root modifier. |
| General settings | `SettingFeature/GeneralSetting/GeneralSettingView.swift` | Form; system file importer | GeneralSettingView.swift Form root; direct host. File importer internals remain system-owned. |
| Activity logs | `SettingFeature/AppActivityLogs/AppActivityLogsView.swift` | main List | AppActivityLogsView.swift main List root; direct host. |
| Activity log run picker | `SettingFeature/AppActivityLogs/AppActivityLogsView.swift` | RunPickerSheet List in NavigationStack | AppActivityLogsView.swift RunPickerSheet NavigationStack List; direct host. |
| Appearance settings | `SettingFeature/AppearanceSetting/AppearanceSettingView.swift` | Form | AppearanceSettingView.swift Form root; direct host. |
| App icon picker | `SettingFeature/AppearanceSetting/AppearanceSettingView.swift` | AppIconView Form | AppearanceSettingView.swift AppIconView Form root; direct host. |
| Reading settings | `ReadingSettingFeature/ReadingSettingView.swift` | Form; Settings presentation | ReadingSettingView.swift Form root; direct host. |
| Download settings | `SettingFeature/Components/DownloadSettingView.swift` | Form | DownloadSettingView.swift Form root; direct host. |
| Laboratory settings | `SettingFeature/Components/LaboratorySettingView.swift` | Form | LaboratorySettingView.swift Form root; direct host. |
| About | `SettingFeature/Components/AboutView.swift` | Form | AboutView.swift Form root; direct host. |
| Feedback | `FeedbackFeature/FeedbackView.swift` | Form in its own NavigationStack, presented as a sheet from About | FeedbackView.swift Form; direct host. |
| Site settings | `SettingFeature/EhSetting/EhSettingView.swift` | Form with menu/inline/segmented pickers; no additional pushed picker pages | EhSettingView.swift Form; direct host. |
| New Dawn | `AppComponents/NewDawnView.swift` | ScrollView with min-height and based-on-size bounce behavior | NewDawnView.swift single ScrollView content root; direct host. |
| Age Restricted | `AppFeature/FirstLaunch/AgeRestrictedView.swift` | ScrollView with min-height centering and based-on-size bounce behavior | AgeRestrictedView.swift single ScrollView content root with soft top and bottom edges. |
| Error information | `AppComponents/ErrorInfoView.swift` | Form in sheet | ErrorInfoView.swift sheet NavigationStack Form root; direct host. |
| Favorite category picker | `AppComponents/FavoriteCategoryPickerSheet.swift` | List in NavigationStack sheet | FavoriteCategoryPickerSheet.swift sheet NavigationStack List root; direct host. |
| System share sheet | `AppComponents/ActivityView.swift` | UIActivityViewController is system-owned; apply SwiftUI presentation-root modifier, no subview traversal | ReadingView/GalleryView/TorrentsView ActivityView presentation roots; UIKit internals remain system-owned. |

## Discovery closure

Source discovery reconciled runtime navigation and presentations with the inventory, excluding previews and row-only components. Every inventoried app-owned scrolling page has the native soft/top modifier directly or through an identified content ancestor. GalleryList covers both row List and regular grid ScrollView hosts. Settings' twelve enum-driven destinations and GalleryPath's five destinations are covered independently of their navigation containers. Site Settings pickers use menu/inline styles, with segmented controls where specified; no additional pushed picker pages exist. Library category NavigationLinks use the inventoried detail root; per-gallery confirmation popovers do not introduce another app-owned scrolling page. Native web authentication views configure their owned WKWebView scroll views. System share sheets and General Settings' file importer remain system-owned; their internal scrolling is not inspected or modified. This establishes source coverage only; visual effect, accessibility and interaction verification remain separate acceptance checks.

The App shell only hosts RootView and the inventoried tabs. The Share extension's handoff controller creates no content UI or scrolling host, so it adds no page to this inventory.

The reader currently uses native SwiftUI horizontal ScrollView and AdvancedList vertical ScrollView. The repository scan found WKWebView as the app-owned UIKit scroll-host bridge; do not invent a reader UIScrollView bridge. The existing web controllers implement cookie/clearance navigation protocols; preserve those protocols while setting their native top-edge style. UIActivityViewController owns its internal scrolling: document its system-managed effect separately and never introspect its private view hierarchy.

## Source audit

| Source | Requirement / constraint | Task | Status |
|---|---|---|---|
| GOAL | User request: iOS/iPadOS 27 modernization with behavior parity | 1–3 | COVERED |
| REQ | Minimum supported OS 27, selected Swift 6.4, CI and six READMEs consistent | 1 | COVERED |
| REQ | Latest applicable API replacements, including native overflow | 2 | COVERED |
| REQ | Soft top scroll edge on every page; AGENTS policy | 1–2 | COVERED |
| REQ | Tests run before refactoring and again after fixes on phone/tablet | 1, 3 | FeatureTests and migration UI cases passed on both devices; existing iPad W-38 remains carried. See verification record. |
| CONTEXT | No migration workarounds/bypasses; exact-plan executor checkpoint contract | all | COVERED |
| CONTEXT | Preserve inlineLarge roots, dialog anchors, localization, download invariants | 2–3 | COVERED |
| RESEARCH | Installed SDK and official docs confirm ToolbarOverflowMenu, priority, ContentBuilder, status-bar API, inherited scroll effect | 2 | COVERED |
| RESEARCH | Xcode27 dedicated CI runner exists; remote trust provisioning unverified | 1 | COVERED with explicit checkpoint |

This QUICK task has no roadmap-assigned requirement IDs, CONTEXT.md or RESEARCH.md. User requirements are identified as QUICK-27-01 through QUICK-27-05 in the plan; no existing phase requirements are claimed or changed.
