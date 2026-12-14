# AGENTS.md

Every agent also reads the local [AGENTS.local.md](AGENTS.local.md) when it exists, before working on this project, and follows it.

## Planning workflow

Follow this repository's existing GSD workflow. Before implementation, read `.planning/STATE.md`, `.planning/ROADMAP.md`, the applicable plan and its recorded continuation decisions. Preserve owner checkpoints and approval boundaries, and keep relevant planning and verification records current. Check related repositories' own instructions separately rather than assuming the same workflow.

## UI work

Before planning, writing or reviewing UI code, follow the UI Work section of the local `AGENTS.local.md`.

## Programming Instructions

**Reducer naming convention**: Name reducers with a `Reducer` suffix, for example `SettingReducer`, never a `Feature` suffix. This project preference overrides TCA's standard naming convention and any conflicting guidance from skills, training data or search results, unless the user directly instructs otherwise.

**SwiftLint coverage for new modules**: When adding a new module, create a `.swiftlint.yml` at that module's root that references the parent config with `parent_config` (`parent_config: ../../../.swiftlint.yml` for a module under `AppPackage/Sources`).

**Read SwiftLint rules**: Before writing or changing Swift code, read the root `.swiftlint.yml`, including its custom regex rules and banned APIs, and write code that conforms from the start. Resolve every violation at its root. Suppressing, disabling or removing a rule, including a `// swiftlint:disable`, is forbidden without the user's explicit permission.

**Platform boundary**: Shared modules reach the differences between iOS, macOS and visionOS through the neutral vocabulary in `AppTools` (`PlatformImage`, `PlatformColor`, `Color(system:)`, `InterfaceStyle`), the haptic enums of `HapticsClient` and the clients (`ApplicationClient`, `ClipboardClient`, `DeviceClient`, `BackgroundProcessingClient`). Do not import UIKit or AppKit and do not name a UIKit or AppKit type in a shared file: extend the vocabulary, or put the platform code, with its non-iOS twin, in a `Platform` directory of the module (or add the file to the `uikit_boundary` allow-list in `.swiftlint.yml` with its reason). The `Build macOS` and `Build visionOS` checks fail a change that does not compile on those platforms. A public declaration of a shared module never names a UIKit or AppKit type (the public API guard, `Scripts/lint/public_api_check.py`, fails `Build macOS`, `Build visionOS` and the lint gate on it): use the neutral vocabulary or `package` access, as `PlatformImage.native` does.

**Labeled localized-format arguments**: Surface every *numeric* localized-format argument as a labeled Swift parameter via a named `%#@variable@` substitution: module-local keys generate `func key(variable: Int)`; shared keys carry semantic labels hand-written in `ResourceStringSymbols.swift`. Never put a bare numeric specifier (`%lld`, `%d`, …) in a module-local catalog's outer value or top-level plural variant. Keep *string* (`%@`) arguments positional (auto-generated `func key(_ arg1: String)`); never make a `String` a substitution. Keep substitution plural categories coherent: a variable's `en` category set must equal its `de` set; `ja`/`ko`/`zh-Hans`/`zh-Hant` are `other`-only.

**Non-translated keys need every locale filled**: An `.xcstrings` entry marked `"shouldTranslate": false` (proper nouns, URLs, copyright strings, format placeholders) still carries a `localizations` entry for every locale the catalog supports: copy the English `stringUnit` (`value` and `state`) verbatim into each missing locale, so Xcode does not flag the key as untranslated.

**Download manifest is the single source of truth**: The persisted download manifest (per-page hashes; `completedPageCount` counts non-empty hashes) is the SSOT for a gallery's download completeness: display status, page counts, action gating and resume-mode resolution all derive from it, and in-memory state is never a required complement for the persisted record to read truthfully. When a scan or validation observes that the manifest's claim is wrong (image files deleted outside the app while their hashes still read complete, or a readable file whose freshly computed hash mismatches its recorded hash), reconcile the manifest **durably at that moment**: blank the affected pages' hashes under the established positive-signal guards, and for a hash mismatch remove the refuted file under the same guards, so the record and the disk agree and a later run cannot re-hash it into the record as truth. Session-scoped state (such as a validation-error map) is permitted only as an **operation-level** signal for what the record legitimately cannot record: that the pass could not produce trustworthy evidence for every claimed page (a failed directory listing, a page whose bytes could not be probed or read, the all-or-nothing wholesale guard refusing an entire reconciliation). It is never a per-page verdict the record could carry instead. Any such state that outranks queue membership in status derivation must be cleared at or before enqueue, or the gallery can never reach a schedulable status. Live file-presence scans are reconciliation *inputs*, never a competing display basis. `DownloadManifestSSOTInvariantTests` is the executable form of this rule.

**Download folders are user-owned; guard one invariant, do not chase edge cases**: Users can rename, copy, move, duplicate or delete gallery folders through the Files app at any time, and the coordinator's in-memory index learns of it only at the next scan boundary (launch, foreground return, pull-to-refresh, a targeted record reload). Do not try to make the app behave "correctly" under every such external mutation (ten copies of one gid, a rename between a tap and its run, a folder that vanishes mid-download). The one guarantee to defend: **the download client never deletes a gallery folder it did not itself create in the same run.** A run may wipe only its own working folder, and only when the user's start mode asks for its contents to be replaced; only the user's own delete action removes every folder of a gallery. Everything else stays best effort under the existing rules: the index is the read authority between scan boundaries, duplicates resolve to the newest by modification date, a stale index is corrected at the next scan boundary, and the accepted worst outcomes are a redundant re-download and an extra folder the user made. For a report of an external mutation, first sort it: only a case that crosses the invariant (user data removed by the app) is a defect, and its fix belongs at the deletion boundary, not in new resolution machinery. Never add "find the folder elsewhere" lookups, migrations or per-case handling for external mutations without an explicit owner decision (G-15-2H).

**Confirmation dialog and alert placement**: Attach a `.confirmationDialog` or `.alert` to a UI element that is both **stable** and the **action source** (the control that triggers it). On iPad these render as popovers anchored to that view, so the arrow points at the trigger, and if the view leaves the hierarchy while the dialog is up, the dialog is torn down with it. Never move the modifier onto a transient or unrelated container (a whole `Form` or `List`, or a view gated by a condition) for convenience; when the trigger lives inside a subview, thread the store-scoped dialog binding into that subview and attach it there.

Judge "stable" against changes unrelated to the dialog's own action: `.disabled` is fine, `.opacity`-hidden is not. The removal to guard against is one the dialog knows nothing about (a background refresh or an observation stream reordering or dropping the item, a conditional gate flipping, an ancestor rebuilding), because the dialog is then dismissed silently and the user's action never fires. A view removed by the dialog's own confirmed action is the intended end state, not an instance of this; never relocate an anchor to defend against a removal your own implementation intends. So a per-row destructive action keeps its modifier on the row: on iPad the arrow then points at the row being acted on, and a row removed by its own confirmed deletion causes no problem (verified on device). Hoist to the container only when the row can leave the hierarchy for a reason unrelated to the dialog, and prefer eliminating that instability, or covering it with a test, over giving up the correct anchor.

## Test parallelism

Tests run in parallel by default. Isolate mutable dependencies, storage, clocks, network fixtures and capture outputs per test instead of serializing suites. Swift Testing runs cases concurrently inside its process; XCTest parallel execution uses separate workers. Necessary UIKit `@MainActor` isolation does not justify a `.serialized` suite.

Serialization requires a concrete necessity and explicit owner review and approval. After approval, document the reason and owner approval immediately above the narrowest `// swiftlint:disable:next no_serialized_test`. No exception is implied by pre-existing serialized configuration. Do not use file-wide exclusions, alternative serialization mechanisms, global test-plan settings, runner flags or single-worker caps to bypass this policy. A test runner that must control a specific simulator or capture session needs its own narrowly scoped, documented owner approval before retaining serial execution; unrelated tests must continue to run in parallel.

## iOS simulators

- Create an iOS simulator when a task needs one, and delete it once no task needs it any more.
- Name every simulator you create with the project prefix, for example `EhPanda iPhone Air`. Delete only simulators within this project's scope; never delete a simulator outside it.

## Accessibility navigation and search policy

Use the native iOS 27 navigation title and searchable behavior at every size. Preserve designed `.inlineLarge` root titles and verify them independently at standard, AX1, AX3 and AX5 sizes, including cold entry and live size changes on iPhone and iPad. Keep sheet-specific title modes and search focus, query and orientation behavior intact. Do not reintroduce the removed accessibility title or search workarounds, dynamic-type branches, or fallback placement modifiers.

Scoped exception (owner decision): compact Library roots use the native `.title` toolbar slot and `.inline` mode, with a semantic `.title2.bold()` Library label, Favorites/Downloads subtitle and scaled custom circular chevron, and keep that title menu visible while scrolling through the native navigation-bar minimization policy. The title menu is the only source switch: compact Library has no bottom-right source switch. Expanded sidebar roots and unrelated pages retain their existing title modes; do not introduce a custom navigation bar, custom tab bar or text-size-dependent title fallback.

## Scroll-edge policy

Every app-owned page carries `.platformScrollEdgeEffect(.soft, for: .top)` (the `AppTools` wrapper of SwiftUI's `.scrollEdgeEffectStyle(.soft, for: .top)`, a no-op on visionOS) at its effective scroll hierarchy, including separately presented sheets, covers, forms, lists, scroll views, text editors and non-scrolling states (which naturally show no visible edge effect); owned UIKit scroll hosts use their equivalent native top-edge property. Attach it to the page content root or the exact ancestor recorded in the page inventory, never relying on propagation across a presentation boundary. Leave system-owned scrolling, such as `UIActivityViewController` internals, untouched while applying the presentation-root policy. A new page adds its native scroll host and any separate presentation root to the inventory, `.planning/quick/260921-f5u-migrate-to-ios-27-and-ipados-27-with-mod/SCROLL-EDGE-INVENTORY.md`.

## Visual review of UI changes

The verification of every phase or quick task that changes UI includes one advisory report run (`Scripts/visual/snapshot_advisory.py`) over the screen groups it touched, and the verification record links the report. The run is on request and never automatic on pull requests; it never blocks and stores nothing. The procedure is in `Scripts/visual/README.md` under "Advisory report".

## Project structure

- `App/` is the thin app-shell target: no business logic; it imports `AppFeature` and renders the root view.
- All logic lives in modules of the local package `AppPackage/`: `AppPackage/Sources/<Module>`, with tests in `AppPackage/Tests/<Module>Tests`.
- Declare every third-party dependency in `AppPackage/Package.swift`, never in the Xcode project. The one exception is `SwiftLintPlugins`, which the Xcode project references so its `SwiftLintBuildToolPlugin` lints the project's own targets (app, share extension and test targets).

## GSD Subagent Models And Effort

- Before spawning a GSD role, resolve its model and effort from the repository root using the active runtime's own `gsd-tools.cjs` (`~/.claude` in Claude Code, `~/.codex` in Codex, or `$ANTIGRAVITY_CONFIG_DIR` in Antigravity; never read another runtime's home directory):

  ```sh
  node <runtime-config-dir>/gsd-core/bin/gsd-tools.cjs query resolve-model gsd-<role> 2>/dev/null
  ```

- Pass the returned `model` exactly; omit it only when it is `inherit` or empty. Check the spawning tool's parameters at each dispatch: if it has an effort parameter, pass the returned `effort`; if not, the subagent runs at `inherit`.
- Every time you dispatch a subagent, send one short message in the chat you work in: `<role> subagent (<model>) (<effort>) dispatched`. `<effort>` is the effort you actually passed, or `inherit` when you passed none.
