---
phase: "22"
slug: "gallery-detail-copy-ipad-tag-search"
status: verified
# threats_open = count of OPEN threats at or above workflow.security_block_on severity (the blocking gate)
threats_open: 0
open_total: 0
below_threshold_open: 0
accepted: 1
asvs_level: 1
block_on: high
register_authored_at_plan_time: true
created: "2026-12-17"
audited: "2026-12-17"
audited_range: "ecd75522b..ffd7f19bb"
audited_source: "a27609ff9"
---

# Phase 22 — Security

> Per-phase security contract: threat register, accepted risks, and audit trail.

This independent, read-only security audit covers all Phase 22 code, localization, test, and test-plan changes on branch `develop` across `origin/develop..HEAD` (`ecd75522b..ffd7f19bb`, ASVS Level 1, blocking threshold `high`). The last commit modifying code or tests is `a27609ff9` (`git diff --stat a27609ff9..ffd7f19bb -- . ':!.planning'` is empty).

The threat register combines the `<threat_model>` sections authored in Plans `22-01` (`T-22-01`, `T-22-02`), `22-02` (`T-22-03`, `T-22-04`), and `22-03` (`T-22-05`, `T-22-06`), plus a supply-chain and build-surface check (`T-22-SC`). Every threat is closed (`threats_open: 0`, `open_total: 0`).

### Scope Audited

- Production files (12):
  - `AppPackage/Sources/AppFeature/View/TabBar/TabBarView.swift`
  - `AppPackage/Sources/AppModels/Gallery/GalleryState.swift`
  - `AppPackage/Sources/AppModels/Utilities/URLUtil.swift`
  - `AppPackage/Sources/GalleryFeature/GalleryReducer.swift`
  - `AppPackage/Sources/GalleryFeature/GalleryReducer+Actions.swift`
  - `AppPackage/Sources/GalleryFeature/GallerySheetReducer.swift`
  - `AppPackage/Sources/GalleryFeature/GallerySheetView.swift`
  - `AppPackage/Sources/GalleryFeature/GalleryView.swift`
  - `AppPackage/Sources/GalleryFeature/GalleryView+HeaderSection.swift`
  - `AppPackage/Sources/GalleryFeature/GalleryView+Subviews.swift`
  - `AppPackage/Sources/GalleryFeature/Platform/GallerySheetSizingBridge.swift`
  - `AppPackage/Sources/GalleryFeature/Resources/Localizable.xcstrings`
- Test and test-plan files (7):
  - `AppPackage/Tests/AppModelsTests/TagCopyTests.swift`
  - `AppPackage/Tests/GalleryFeatureTests/GalleryCopyAndSheetSearchTests.swift`
  - `AppPackage/Tests/HostedViewTests/GalleryCopyAccessibilityActionsTests.swift`
  - `AppPackage/Tests/HostedViewTests/HeaderSectionActionSpacingTests.swift`
  - `AppPackage/Tests/HostedViewTests/HeaderSectionDownloadLabelTests.swift`
  - `EhPandaUITests/GallerySheetResizePadUITests.swift`
  - `UITests-iPad.xctestplan`
- Supporting security seams read directly:
  - `AppPackage/Sources/ClipboardClient/ClipboardClient.swift`, `Platform/Pasteboard+UIKit.swift`, `Platform/Pasteboard+AppKit.swift`
  - `AppPackage/Sources/AppComponents/ViewModifiers.swift` (`PrivacyMaskModifier`)
  - `AppPackage/Sources/AppFeature/DataFlow/AppReducer.swift`, `PresentationReducer.swift`
  - `AppPackage/Sources/AppTools/Defaults.swift`, `GalleryURLParser.swift`, `Extensions.swift`
  - `AppPackage/Sources/AppModels/Persistent/Setting.swift` (`GalleryHost`), `Persistence/AppSharedKeys.swift`, `Tags/TagTranslation.swift`, `Tags/TagTranslator.swift`
  - `AppPackage/Sources/TagTranslationFeature/TagTranslator+Lookup.swift`, `TagTranslation+Markdown.swift`
  - `AppPackage/Sources/MarkdownExt/MarkdownUtil.swift`
  - `AppPackage/Sources/ParserFeature/Parser+Detail.swift`, `Parser+List.swift`
  - `AppPackage/Sources/HomeFeature/HomeSheetView.swift`

### Independent Checks Run (2026-12-17 UTC)

- `Scripts/catalog/check_catalogs.py`: passed (`0 problems in 25 catalogs, 1159 keys`).
- `Scripts/catalog` unit suite (`unittest discover`): passed (`43` tests OK).
- `Scripts/check-cookie-logging.sh`: passed (`Cookie logging audit passed.`).
- `Scripts/lint/app_storage_isolation.py check`: passed (`0 break(s) of the app-storage isolation rule.`).
- SwiftLint (`--strict --config .swiftlint.yml`) across all 17 changed/added Swift files: passed (`0 violations, 0 serious`, including `uikit_boundary`, `force_unwrapping`, `force_try`, `unchecked_subscript_index_access`, `no_serialized_test`).
- Python Unicode and format-specifier audit over all 9 added `.xcstrings` keys across 6 locales (54 entries): `0` format specifiers (`%@`, `%n`, `%d`, `%lld`, `%s`, `%%`), `0` control characters (`Cc`/`Cf`), `0` BiDi override/isolate controls (`U+202A..U+202E`, `U+2066..U+2069`, `U+200E`, `U+200F`, `U+061C`), `0` zero-width characters (`U+200B..U+200D`, `U+2060`, `U+FEFF`).
- Standalone Swift behavioral probe of `URLUtil.tagPage` / `phpURLEncoded` across 18 adversarial inputs (path traversal, dot segments, query/fragment injection, userinfo/host spoofing, scheme injection, backslash open redirect, CRLF/NUL/control chars, double-encoding, BiDi controls, UTF-8/emoji).
- Static pattern scan of all 11 changed production Swift files for `asyncAfter`, `Task.sleep`, `Timer`, `.delegate =`, `unowned`, `unsafeBitCast`, `UIPasteboard`, `NSPasteboard`, `NSSelectorFromString`, `URLSession`, `print(`, `NSLog`, `os_log`, `Logger(`: only two pre-existing `Task.sleep` lines in `GalleryReducer+Actions.swift` (`:81`, `:185`), zero matches in Phase 22 code.
- Secret and hygiene grep over `git diff origin/develop..HEAD -- AppPackage/ EhPandaUITests/ UITests-iPad.xctestplan`: zero matches for cookie names, credentials, private paths, or prohibited APIs.
- Untouched-file check (`git diff origin/develop..HEAD`): `0` changes in `AppPackage/Sources/AppModels/Tags/MyTags.swift`, `AppPackage/Sources/AppTools/GalleryURLParser.swift`, `AppPackage/Sources/HomeFeature/`, `AppPackage/Sources/AppComponents/Resources/Localizable.xcstrings`, `AppPackage/Package.swift`, `AppPackage/Package.resolved`, `.github/`, `EhPanda.xcodeproj/`.
- Commit signature check (`origin/develop..HEAD`): all 11 commits carry verified GPG signatures (`G`).

---

## Trust Boundaries

| Boundary | Description | Data Crossing |
|----------|-------------|---------------|
| Parsed site HTML → `URLUtil.tagPage` (22-01) | Untrusted site tag namespaces and tag names are encoded into a `/tag/` URL path segment | Tag namespace and text strings |
| Gallery detail / tag UI → system pasteboard (22-01, 22-02) | User-selected plain text writes to the system clipboard via `ClipboardClient.saveText` | Gallery title, Japanese title, tag name, translated tag text, or public `/tag/` URL |
| Tag translation markdown → plain-text copy (22-02) | Local tag translation entries may contain markdown image/link syntax or emoji | Translated plain text |
| User privacy setting (`translateTags`) → tag menu state (22-02) | Context menu and VoiceOver actions must respect `translateTags == false` without triggering network or DB loads | Setting boolean and in-memory lookup result |
| Localization catalog → UI / VoiceOver labels (22-02) | Static strings across 6 locales cross into SwiftUI labels and accessibility actions | Localized label strings |
| SwiftUI `NavigationStack` ↔ UIKit `UISheetPresentationController` (22-03) | Imperative sheet sizing reads `UINavigationController.transitionCoordinator` and presenter traits without taking delegate ownership | Search-presence boolean, trait horizontal size class, transition completion |
| App privacy mask ↔ resizing gallery sheet (22-03) | `.privacyMask()` must cover full sheet bounds across form size, page size, and transitions | Blur radius and hit-testing lock |

---

## Threat Register

| Plan | Threat ID | Category | Component | Severity | Disposition | Mitigation (evidence) | Status |
|------|-----------|----------|-----------|----------|-------------|-----------------------|--------|
| 22-01 | T-22-01 | Tampering | `URLUtil.tagPage` | low | mitigate | Closed `GalleryHost` enum (`Setting.swift:282-292`, `Defaults.swift:62-63`) fixes scheme and host strictly to `https://e-hentai.org/` or `https://exhentai.org/`. `phpURLEncoded` (`URLUtil.swift:162-177`) uses a strict byte allowlist (`0x30...0x39`, `0x41...0x5A`, `0x61...0x7A`, `-`, `.`, `_`), maps `0x20` to `+`, and uppercase-percent-encodes all other UTF-8 bytes (`?`, `#`, `&`, `=`, `;`, `%`, `+`, `/`, `\`, `:`, `@`, `0x00...0x1F`, `0x7F`, non-ASCII/BiDi) with `%0X` padding for `< 0x10`. Verified across 18 adversarial probe inputs (all keep `scheme == https`, fixed host, `user == nil`, `query == nil`, `fragment == nil`; `/` becomes `%2F` preventing `../` traversal). Fallback `host.url.appending(path: "tag")` avoids force-unwrapping. `GalleryURLParser.swift` is untouched, so copied `/tag/` URLs return `nil` and cannot trigger a clipboard deep-link loop. Unit-tested in `AppModelsTests/TagCopyTests.swift`. | closed |
| 22-01 | T-22-02 | Information Disclosure | `GalleryReducer.copyText` | low | accept | Every `.copyText` call (`GalleryView.swift:124,171`) fires only from explicit user `.contextMenu` or `.accessibilityActions` buttons (`GalleryView+HeaderSection.swift:476-503`, `GalleryView+Subviews.swift:611-647`) and copies only visible public metadata (title, tag name, tag translation, or public `/tag/` URL). Zero cookies, session tokens, API keys, or credentials can enter the action. No silent clipboard reads occur in `GalleryFeature` (`clipboardClient.url()` and `changeCount()` are never called). Zero analytics emissions and zero logging occur in `.copyText` (`GalleryReducer+Actions.swift:164-169`). `PrivacyMaskModifier` disables hit-testing while blurred (`ViewModifiers.swift:21`). Residual system pasteboard visibility matches existing `GalleryInfoReducer` and `TorrentsReducer` copy flows (see `AR-22-01`). | closed (accepted) |
| 22-02 | T-22-03 | Information Disclosure | `TagRow` translation copy | low | mitigate | `GalleryReducer.State.tagTranslator` (`GalleryReducer.swift:72`) reads `SharedKey.inMemory("tagTranslator")` (`AppSharedKeys.swift:174-176`), which performs no disk, database, or network I/O on read. `GalleryView.swift:168-170` calls `store.tagTranslator.lookup(word: $0, returnOriginal: !store.setting.translateTags)`; `TagTranslator.lookup` (`TagTranslator+Lookup.swift:7`) returns `translation: nil` immediately when `returnOriginal` is `true` without touching `translations`. `TagRow.tagContentView` (`GalleryView+Subviews.swift:518`) reuses the single per-chip lookup result already needed to render `TagCloudCell`. `copiedTranslation(for:)` (`:547-555`) extracts local plain text via `MarkdownUtil.parseTexts` (Apple `swift-markdown`, zero network I/O) and returns `nil` when absent or empty after trimming/emoji-stripping, disabling the menu button and omitting the VoiceOver action (`GalleryCopyAccessibilityActionsTests.swift`). | closed |
| 22-02 | T-22-04 | Tampering | `Localizable.xcstrings` catalog merge | low | mitigate | Diff of `AppPackage/Sources/GalleryFeature/Resources/Localizable.xcstrings` is append-only (+369 lines, 9 new keys across all 6 shipped locales, zero edits to existing keys; `AppComponents/Resources/Localizable.xcstrings` untouched). `Scripts/catalog/check_catalogs.py` passed (`0 problems in 25 catalogs, 1159 keys`), `Scripts/catalog` unit tests passed (43/43), and an independent Unicode/regex scan confirmed 0 format specifiers, 0 control/BiDi/zero-width characters, and 0 secrets across all 54 added entries. | closed |
| 22-03 | T-22-05 | Denial of Service | `GallerySheetSizingBridge` | medium | mitigate | `AppPackage/Sources/GalleryFeature/Platform/GallerySheetSizingBridge.swift` never replaces `UINavigationController.delegate` or `UISheetPresentationController.delegate` (0 `.delegate =` matches), uses no `asyncAfter`/`Task.sleep`/`Timer`, and uses no `unowned` references. Both `DispatchQueue.main.async` (`:136`) and `coordinator.animate(alongsideTransition: nil)` completion (`:152`) capture `[weak self, weak sheet]` (plus `weak sheetController` for async) and check a wrapping `shrinkGeneration` token (`&+= 1`), `!context.isCancelled`, `appliedLarge`, `!wantsLarge`, and `isRegularHost` before shrinking. `observedPresenter` is `weak`, the trait callback captures `[weak self]`, and `stopObservingPresenter()` unregisters `UITraitHorizontalSizeClass` observation on presenter swap, `didMove(toParent: nil)`, and `dismantleUIViewController`. `firstNavigationController(in:)` walks only UIKit child containment (acyclic tree). `resizesForSearch` defaults to `false`, leaving `HomeFeature` (`HomeSheetView`) untouched. Non-iOS `#else` twin is an internal `EmptyView` with zero UIKit imports; SwiftLint passes with 0 `uikit_boundary` violations. | closed |
| 22-03 | T-22-06 | Information Disclosure | Privacy mask during sheet resize | medium | mitigate | `TabBarView.swift:60-61` keeps `.privacyMask()` wrapped directly around `GallerySheetView(store: galleryStore, resizesForSearch: true)` at the sheet root. `PrivacyMaskModifier` (`AppComponents/ViewModifiers.swift:9-23`) applies `.blur(radius: blur)` synchronously on `.inactive` (`animation` is `nil` when `blur != 0`) and disables hit-testing (`.allowsHitTesting(blur < 1)`), scaling directly with sheet bounds rather than a fixed-frame overlay. `GallerySheetSizingBridge` sits in `.background` as a clear, 0×0, non-interactive, accessibility-hidden host view and creates no unmasked overlay or window above `.privacyMask()`. See Residual Notes for the physical-device App Switcher UAT checkpoint. | closed |
| all | T-22-SC | Tampering | Supply chain, build settings, and test isolation | low | mitigate | Zero changes to `AppPackage/Package.swift`, `AppPackage/Package.resolved`, `.github/`, `EhPanda.xcodeproj/`, `App/`, or `ShareExtension/`. All 11 commits in `ecd75522b..ffd7f19bb` have verified GPG signatures (`G`). `Scripts/check-cookie-logging.sh` passed, `app_storage_isolation.py check` reported `0` breaks, and SwiftLint reported `0` violations (including `no_serialized_test` and `uikit_boundary`) across all 17 changed Swift files. | closed |

*Status: open · closed · open — below high threshold (non-blocking)*
*Severity: critical > high > medium > low > info — only open threats at or above `block_on` (`high`) count toward `threats_open`*
*Disposition: mitigate (implementation required) · accept (documented risk) · transfer (third-party)*

---

## Security Focus Area Findings

### 1. Clipboard Handling (`ClipboardClient.saveText`)
- **Result: Pass (low accepted residual risk in `T-22-02` / `AR-22-01`).**
- `GalleryReducer+Actions.swift:164-169` handles `.copyText(let text)` by writing plain text via `clipboardClient.saveText(text)`, setting `state.toast = .copiedToClipboardSucceeded`, and firing `hapticsClient.generateNotificationFeedback(.success)` — matching `GalleryInfoReducer.swift:44-49` and `TorrentsReducer.swift:72-77`.
- All call sites (`GalleryView.swift:124,171`, `GalleryView+HeaderSection.swift:476-503`, `GalleryView+Subviews.swift:611-647`) are strictly user-initiated menu or VoiceOver custom-action taps.
- No secrets, cookies, session tokens, API keys, or account identifiers can flow into `.copyText`; no telemetry or logging records copied text; no clipboard reads exist in `GalleryFeature`.
- Copying a `/tag/` URL does not loop back through `PresentationReducer.detectClipboardURL` (`PresentationReducer.swift:137-147`) because `GalleryURLParser.parse` (`GalleryURLParser.swift:25-77`, untouched) rejects `/tag/` paths and returns `nil`.

### 2. `URLUtil.tagPage` Encoding and URL Injection
- **Result: Pass (mitigated under `T-22-01`; one `info` hardening observation below).**
- Host binding: `host` is a closed `GalleryHost` enum resolving solely to `https://e-hentai.org/` or `https://exhentai.org/`.
- Byte encoding: `phpURLEncoded` (`URLUtil.swift:162-177`) iterates UTF-8 bytes and passes only ASCII alphanumerics (`0-9`, `A-Z`, `a-z`), `-`, `.`, and `_` unencoded, maps ASCII space (`0x20`) to `+`, and percent-encodes every other byte in uppercase `%XX` (zero-padded for `< 0x10`).
- Adversarial probe verification (all 18 cases returned `scheme == "https"`, `host == "e-hentai.org"`, `user == nil`, `query == nil`, `fragment == nil`):
  - Path traversal with slash (`female` / `../../admin`, empty ns / `../g/12345/abcdef`): `/` encoded as `%2F` (`..%2F..%2Fadmin`), preventing directory traversal past `/tag/`.
  - Query and fragment injection (`x?f_search=evil&a=1`, `x#c12345`): encoded as `%3F`, `%3D`, `%26`, `%23`.
  - Userinfo/host spoofing and open redirects (`@evil.com`, `https://evil.com/`, `\\evil.com`): encoded as `%40`, `%3A%2F%2F`, `%5C%5C`.
  - Scheme injection (`javascript` / `alert(1)`): confined inside `/tag/javascript:alert%281%29` under `https://e-hentai.org`.
  - Percent/plus smuggling (`%2e%2e%2f`, `a+b` / `c+d e/f`): `%` -> `%25`, literal `+` -> `%2B`, space -> `+`.
  - Control chars and Unicode/BiDi (`\r\n`, `\0`, `0x07`, `0x1F`, `0x7F`, `U+202E`, CJK, emoji): all encoded as uppercase `%XX`.

### 3. Translation Lookup and Privacy Setting Gating
- **Result: Pass (mitigated under `T-22-03`).**
- `@SharedReader(.tagTranslator)` uses `InMemoryKey<TagTranslator>` (`AppSharedKeys.swift:174-176`) and performs zero disk, database, or network I/O on access.
- When `setting.translateTags == false`, `GalleryView.swift:169` passes `returnOriginal: true`, causing `TagTranslator.lookup` (`TagTranslator+Lookup.swift:7`) to return `translation: nil` immediately.
- `TagRow` performs no extra lookup beyond the single per-chip lookup used to render `TagCloudCell`, dims `Translation` when unavailable, and omits `Copy Translation` from VoiceOver actions.

### 4. `GallerySheetSizingBridge` and `.privacyMask()`
- **Result: Pass (mitigated under `T-22-05` and `T-22-06`).**
- UIKit safety: `#if os(iOS)` isolated under `GalleryFeature/Platform/` with an internal `#else` `EmptyView` twin; zero `.delegate =` hijacking; zero `unowned` captures; zero `asyncAfter`/`Task.sleep`/`Timer`; generation-gated `[weak self, weak sheet]` transition completion; proper `UITraitHorizontalSizeClass` unregistration across presenter swap, parent removal, and dismantle; `HomeFeature` untouched (`resizesForSearch` defaults to `false`).
- Privacy mask: `.privacyMask()` remains attached at the sheet root in `TabBarView.swift:61`, applying instant blur on `.inactive` and hit-test blocking across all sheet sizes.

### 5. String Catalog / Localization
- **Result: Pass (mitigated under `T-22-04`).**
- All 9 new keys across 6 locales (54 strings) are plain static UI/VoiceOver labels with zero format specifiers, zero control/BiDi/zero-width characters, and zero secrets, verified by `check_catalogs.py` and independent script inspection.

---

## Informational Observations & Residual Notes

- **Info (`URLUtil.tagPage` empty-namespace dot segments):** Because `0x2E` (`.`) is unencoded to match PHP `urlencode` and site tags such as `character:d.va`, an input with `rawNamespace == ""` and `text == "."` or `".."` produces `https://<host>/tag/.` or `https://<host>/tag/..`, which RFC 3986 path normalization resolves to `https://<host>/tag/` or `https://<host>/`. Security impact is negligible (`info`): the URL remains pinned to the same `https` origin, `/` is always `%2F` so no arbitrary path or sensitive endpoint can be targeted, and query/fragment/host injection remains impossible. Optional future hardening: percent-encode `.` as `%2E` if `rawNamespace.isEmpty && (text == "." || text == "..")`, and expand `TagCopyTests` with adversarial fixtures (`?`, `#`, `\r\n`, `../`, `@evil.com`, empty-namespace `..`).
- **Info (`TagTranslation` image-only markdown fallback):** In `GalleryView+Subviews.swift:549`, when a translation's `value` consists exclusively of markdown image syntax with no paragraph text, `valuePlainText` returns `nil` and falls back to `translation.value` (matching `TagTranslation.displayValue` rendered in `TagCloudCell`). Plain text only is copied with zero network fetch or HTML/script evaluation.
- **Physical iPad UAT checkpoint (D-17):** As documented in `22-03-SUMMARY.md`, simulator XCUITest cannot interactively simulate an App Switcher snapshot mid-resize, live Stage Manager / Split View regular-to-compact window drag, Reduce Motion toggle, or live VoiceOver focus retention. `.privacyMask()` architectural coverage (`T-22-06`) and live trait observation (`T-22-05`) are verified in source; physical-device UAT remains part of Phase 22 closeout.
- **Audit execution boundary:** This audit is read-only and did not execute `xcodebuild` builds or simulator test suites. Test execution counts referenced from `22-01-SUMMARY.md`, `22-02-SUMMARY.md`, and `22-03-SUMMARY.md` were cross-checked alongside independent static review, SwiftLint, catalog/isolation/cookie scripts, and the Swift URL probe.

---

## Accepted Risks Log

| Risk ID | Threat Ref | Rationale | Accepted By | Date |
|---------|------------|-----------|-------------|------|
| AR-22-01 | T-22-02 | User-initiated copy writes only visible public gallery titles, tag names, translations, or `/tag/` search links to the standard system pasteboard without `.localOnly`/expiration options so cross-app pasting and Universal Clipboard work as expected (matching existing `GalleryInfoReducer` and `TorrentsReducer`). No credentials, cookies, or private account data enter this path. | Plan 22-01 threat model | 2026-12-17 |

*Accepted risks do not resurface in future audit runs.*

---

## Security Audit Trail

| Audit Date (UTC) | Threats Total | Closed | Open | Scope & Checks |
|------------------|---------------|--------|------|----------------|
| 2026-12-17 | 7 | 7 | 0 | Independent read-only audit of `ecd75522b..ffd7f19bb` (last code commit `a27609ff9`, 19 code/test/plan files) at ASVS Level 1, `block_on: high`; `check_catalogs.py` (0 problems), `Scripts/catalog` tests (43 OK), `check-cookie-logging.sh` (pass), `app_storage_isolation.py check` (0 breaks), SwiftLint strict over 17 changed Swift files (0 violations), 54-string Unicode/format scan (0 issues), 18-case `URLUtil.tagPage` Swift probe (all safe; 1 `info` dot-segment note). |

---

## Sign-Off

- [x] All threats have a disposition (mitigate / accept / transfer)
- [x] Accepted risks documented in Accepted Risks Log (`AR-22-01`)
- [x] `threats_open: 0` confirmed
- [x] `status: verified` set in frontmatter (`ecd75522b..ffd7f19bb`, audited source `a27609ff9`)

**Approval:** verified 2026-12-17 (UTC); 7 of 7 threats closed, 0 open

## Security Audit 2026-12-17 (UTC)

| Metric | Count |
|--------|-------|
| Threats found | 7 |
| Closed | 7 |
| Open | 0 |
| Blocking open (`>= high`) | 0 |
| Accepted risks | 1 |

## Addendum: Review-Fix Delta (`ffd7f19bb..3ff264166`, 2026-12-17T17:01:00Z)

Two follow-up commits landed after the full audit of `ecd75522b..ffd7f19bb`: `bd6ea529b` (tightening `GallerySheetSizingBridge` to use `activePresentationController`, optional `presentingViewController`, `isBeingDismissed` guards, cancelled-pop suppression, and `.unspecified` size-class wait; gating `HeaderSection.japaneseTitle` on empty `galleryDetail.title`; returning `nil` from `copiedTranslation(for:)` for image-only markdown; adding 10 regression tests) and `3ff264166` (updating two commit hashes in `22-03-SUMMARY.md`). `URLUtil.tagPage`, `GalleryFeature/Resources/Localizable.xcstrings`, `TabBarView.swift` (`.privacyMask()`), and `HomeFeature` were untouched. No new threat surface was introduced; all 7 threat-register entries remain closed (`threats_open: 0`).
