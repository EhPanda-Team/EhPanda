---
phase: 261130-epk-find-and-process-the-pal-adp-from-the-ve
plan: 01
type: execute
wave: 1
depends_on: []
files_modified:
  - actions-tool/asc.py
  - actions-tool/tests/test_asc.py
  - actions-tool/pal_publish.py
  - actions-tool/tests/test_pal_publish.py
  - .github/workflows/publish-pal.yml
  - .github/workflows/marketplace-upload.yml
  - actions-tool/marketplace-signing.sh
  - actions-tool/tests/test_workflows.py
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-08-SUBMISSION.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-COVERAGE.md
  - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-CONTEXT.md
  - .planning/REQUIREMENTS.md
autonomous: true
requirements: [DIST-18-03]

estimate:
  tokens: 140000
  raw_tokens: 140000
  tasks: 3
  confidence: low

must_haves:
  truths:
    - "Publish AltStore PAL is dispatched by hand with exactly two inputs, `version` (required string) and `dry_run` (boolean, default true); the `adp_id` input is gone and there is no ADP ID fallback (owner decision 1)."
    - "Its first job, ProcessADP, runs in the `app-marketplace` environment with `contents: read`: it refuses to run off main, checks the version against ^[0-9]+(\\.[0-9]+){1,2}$ and the app ID before the key is written, writes the owner's individual key, runs `asc.py adp-id --app $ALTSTORE_PAL_MARKETPLACE_ID --version <version>`, removes the key right after (always), uploads the call record (always), checks the ADP ID is a bare UUID and asks AltStore to process it with `pal_publish.py process` (owner decision 2; D-07, D-21)."
    - "`asc.py adp-id` finds the iOS version by its exact version string, reads `GET /v1/appStoreVersions/{id}/alternativeDistributionPackage` (the one new ALLOWED entry), prints only a bare UUID, and on a 404 or `data: null` fails with `Apple has not accepted version X yet (no ADP); dispatch again after the acceptance email.`; any other refusal names its HTTP status (owner decision 2)."
    - "The Publish job needs ProcessADP, runs in no environment and holds no App Store Connect secret or path; it takes ADP_ID and VERSION from ProcessADP's outputs and otherwise fetches, attaches and pushes with the deploy key exactly as before (owner decision 3; D-19, D-26)."
    - "`pal_publish.py process` sends `POST /adps` with body {\"adpID\": <id>}, Content-Type application/json and no Authorization header, to https://api.altstore.io; ALTSTORE_API_URL is accepted only when it names a loopback fake, and any other value is refused before a request."
    - "No workflow or tool says the collaborator shares the ADP ID; 20-08-SUBMISSION.md, REQUIREMENTS.md and 20-CONTEXT.md carry dated 2026-11-30 owner-decision amendments; 20-COVERAGE.md rows 23 and 31 are INTEGRATE and the api-coverage gate still passes."
  artifacts:
    - path: "actions-tool/asc.py"
      provides: "The App Store Connect client, now with the ADP read"
      contains: "\"adp-id\": adp_id"
    - path: "actions-tool/pal_publish.py"
      provides: "The AltStore PAL publish tool, with the AltStore processing request restored"
      contains: "add_parser(\"process\")"
    - path: ".github/workflows/publish-pal.yml"
      provides: "The two-job publish workflow: ProcessADP in app-marketplace, then the keyless Publish"
      contains: "ProcessADP:"
    - path: "actions-tool/tests/test_workflows.py"
      provides: "Shape tests of both publish jobs, including runs of their check steps"
      contains: "PUBLISH_PROCESS_STEPS"
    - path: ".planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-COVERAGE.md"
      provides: "The API coverage matrix with the ADP read and the processing request integrated"
      contains: "quick 261130-epk"
  key_links:
    - from: ".github/workflows/publish-pal.yml"
      to: "actions-tool/asc.py"
      via: "ProcessADP's `Read the ADP ID` step runs adp-id with the checked version and the repository variable"
      pattern: "adp-id --app \"$ASC_APP_ID\" --version \"$VERSION\""
    - from: ".github/workflows/publish-pal.yml"
      to: "actions-tool/pal_publish.py"
      via: "ProcessADP's `Ask AltStore to process the ADP` step runs process with the checked ADP ID"
      pattern: "process --adp-id \"$ADP_ID\""
    - from: ".github/workflows/publish-pal.yml"
      to: ".github/workflows/publish-pal.yml"
      via: "the Publish job's `needs: ProcessADP` and its env from `needs.ProcessADP.outputs`"
      pattern: "needs.ProcessADP.outputs.adp_id"
    - from: ".github/workflows/publish-pal.yml"
      to: "actions-tool/marketplace-signing.sh"
      via: "`api-key` right before the read, `teardown` right after it (`if: always()`)"
      pattern: "SIGNING_SCRIPT_PATH\" api-key"
---

<objective>
Make Publish AltStore PAL (`.github/workflows/publish-pal.yml`) find and process the ADP itself from the version, so
the collaborator no longer has to share the ADP ID. The owner decisions of 2026-11-30 are locked and cited below as
"owner decision N":

1. The owner starts the workflow by hand with the **version** (for example `3.1.0`) once Apple's notarization
   acceptance arrives. The `adp_id` input is removed; there is no ADP ID fallback. `dry_run` stays as it is.
2. A **first job** runs in the GitHub environment `app-marketplace` (required reviewer: the owner, one OK per run,
   D-07), because reading the ADP takes the owner's individual App Store Connect key, which lives only there. It uses
   `asc.py` to find the iOS version by version string and read its ADP ID
   (`GET /v1/appStoreVersions/{id}/alternativeDistributionPackage`, added to `ALLOWED`), then asks AltStore to
   process that ADP (`POST https://api.altstore.io/adps` with `{"adpID": <id>}`, no token). The key is on disk only
   for the step that calls App Store Connect, written and removed with `marketplace-signing.sh` as
   `marketplace-upload.yml` does. The call record (D-21) is kept for this job.
3. The **existing publish job** runs after the first job, stays keyless and outside any environment, takes the ADP
   ID from the first job's output, and is otherwise unchanged (D-19, D-26).
4. Cancelling or editing a review submission, the account records (apps, bundle IDs, certificates, profiles, users,
   keys) and version metadata besides What's New stay outside the pipeline. Already recorded in 20-COVERAGE.md;
   nothing to build.

The restored code comes from history, adapted to today's client: `asc.py`'s `adp_id` from
`git show c2a7809ca^:actions-tool/asc.py` (lines 326-340), `pal_publish.py`'s `request_json(method, url, body)` and
`process` from `git show d6a906880:actions-tool/pal_publish.py` (lines 108-133), the old two steps from
`git show 26aebba8d^:.github/workflows/deploy-pal.yml` (lines 316-329), and the fake's `do_POST` and process test from
`git show d6a906880:actions-tool/tests/test_pal_publish.py` (lines 97-101, 147-150).

Purpose: one dispatch with the version, one approval, and the package is published; nobody has to read the ADP ID
out of App Store Connect and paste it.

Output: three tasks, three signed commits.
1. `ci: find the PAL ADP from the version` (Task 1, the tracer: `adp-id`, `process`, the two-job workflow and every
   statement outside `.planning/` that described the old shape, end to end against the fakes and the shape tests).
2. `ci: guard the PAL ADP read and AltStore host` (Task 2, the expansion: the 404 answer, the HTTP status on every
   refusal, and AltStore's address fixed unless a loopback fake).
3. `docs(20): record the ADP lookup from the version` (Task 3: the dated records and the coverage matrix).

Why Task 1 spans eight files: each tool and its test change in the same commit so every commit leaves the 420-test
suite green; the workflow calls commands (`adp-id`, `process`) that must exist in the same commit, and its shape tests
(`test_workflows.py`) change with it. `marketplace-upload.yml` and `marketplace-signing.sh` change only in comments
and two summary sentences that describe how publishing starts.

Out of scope, untouched: `.planning/STATE.md` (the quick workflow updates it), `.planning/ROADMAP.md`,
`20-VERIFICATION.md` (a dated verdict; the next `/gsd-verify-work` re-reads the workflow), `20-RESEARCH.md`, and
earlier plans and summaries (history). Owner decision 4 builds nothing. No job's behavior outside the two publish
jobs changes.

Execution rule: follow this plan exactly. If any step cannot be done as written (ambiguity, a contradiction with the
source, a test outcome the plan does not foresee, missing information, unexpected repository state, a needed
deviation), stop and ask the orchestrator. Do not choose or invent a workaround. Do not dispatch any workflow, do not
push, and do not call App Store Connect, AltStore or the GitHub API: every check is offline (the local fakes, the
workflow shape tests, actionlint). The live confirmation, including whether the owner's App Manager user may read the
ADP, is the first real run's call record.
</objective>

<assumption_delta_decision>
noun: the publish input (what the owner hands Publish AltStore PAL)
transition: chosen to derived (a pasted ADP ID becomes a version from which the workflow derives the ADP ID)
decision: promote
rationale: owner decision 1 replaces `adp_id` with `version` and keeps no fallback; the ADP ID becomes a value
ProcessADP produces and checks before anything uses it.
</assumption_delta_decision>

<execution_context>
@$HOME/.claude/gsd-core/workflows/execute-plan.md
@$HOME/.claude/gsd-core/templates/summary.md
</execution_context>

<context>
@AGENTS.md
@.github/workflows/publish-pal.yml
@.github/workflows/marketplace-upload.yml
@actions-tool/asc.py
@actions-tool/pal_publish.py
@actions-tool/marketplace-signing.sh

- Locked phase decisions cited here
  (`.planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-CONTEXT.md`): D-07 (Apple
  account actions only with the owner's OK at the time; the `app-marketplace` environment's required reviewer gives
  it per run), D-19 (the PAL package goes unchanged onto the version's existing GitHub release), D-21 (the call
  record: which key made each App Store Connect call, `asc-calls.jsonl`, uploaded as an `asc-call-record-*`
  artifact), D-26 (the PAL build carries the Classic release's version and build number).
- Facts established before planning (cite, do not re-research):
  - Apple, "Creating API Keys for App Store Connect API": an individual key has "the access and roles of the
    associated user"; individual keys cannot use the provisioning endpoints, Sales and Finance, or `notaryTool`.
    Reading a version's ADP is not among those. The owner's user is App Manager; 20-RESEARCH §6 lists App Manager
    among the roles that may read the ADP ID.
  - AltStore REST API, "Process ADP": `POST https://api.altstore.io/adps`, `Content-Type: application/json`, body
    `{"adpID": "..."}`, no token; it requires a notarized ADP ID. 20-RESEARCH §5: the call is harmless when AltStore
    has already processed the ADP.
  - Apple's answer for a version without an ADP is not documented: both a 404 and a 200 with `data: null` mean
    "not accepted yet"; anything else is an error naming its status.
- Facts checked while planning (2026-11-30, HEAD `f38984edb` on develop):
  - `python3 -m unittest discover -s actions-tool/tests` runs 420 tests, all OK (test_asc.py 96, test_pal_publish.py
    36, test_workflows.py 107). `python3 -m unittest discover -s Scripts/visual -p 'test_snapshot_gate.py'` runs 47,
    OK. `actionlint` 1.7.12 exits 0 on `.github/workflows/publish-pal.yml` and `.github/workflows/marketplace-upload.yml`.
    `ruby`, `openssl` and `bash` are installed. `python3` is 3.10; `/usr/bin/python3` is 3.9.6 and runs
    `actions-tool/asc.py --help` and `actions-tool/pal_publish.py --help` (exit 0).
  - `asc.ALLOWED` has 16 entries; `asc.COMMANDS` has 7 (no `adp-id`). `asc.Client.request` raises
    `AscError`/`AscTransientError` with the text "{method} {path} returned {status}: ..." on any status of 400 or
    more and carries no status attribute. `FakeASC` (test_asc.py) answers an unrouted path with 404.
  - `pal_publish.py` `api_url()` takes any `ALTSTORE_API_URL`; `main()` refuses an `--adp-id` outside
    `[A-Za-z0-9-]+` before any request. `test_pal_publish.py`'s `ADP_ID` is `1a2b3c4d-0000-4000-8000-00000000adp1`
    (not hex), so the bare-UUID check stays in `asc.py` and the workflow, not in `pal_publish.py`.
    `SourceTextTests.test_the_tool_only_reads_from_altstore` forbids "POST" and the process subparser today.
  - `marketplace-signing.sh api-key` writes `$RUNNER_TEMP/marketplace-signing/private_keys/AuthKey_<id>.p8` and hands
    its path only as the step output `key_path`; `teardown` removes that folder and exits 0 even when nothing exists.
  - Statements to change (whole-file counts over publish-pal.yml, marketplace-upload.yml, pal_publish.py and
    asc.py): "collaborator shares" 5, "with the ADP ID" 4. marketplace-upload.yml line 34 says publish-pal.yml "runs
    in no environment".
  - The api-coverage gate (`node "$HOME/.claude/gsd-core/bin/gsd-tools.cjs" check api-coverage-verify-pre
    .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele --raw`) reports `passed: true`,
    counts surface 35, integrate 23, optout 12.
- Writing rules: comments and docstrings in plain, short sentences like the surrounding ones, wrapped at 120 columns
  like the rest of each file; no em dashes in any file outside `.planning/`; never write an absolute home path into
  any file; `asc.py` and `pal_publish.py` stay Python 3.9 compatible (no `match`, no parenthesized context managers,
  no `X | Y` type unions).
- Commits (one per task): run `python3 -m unittest discover -s actions-tool/tests` (all OK) and `actionlint` on the
  changed workflows first. Stage files by explicit path only, never anything this plan does not list. Commit with the
  configured identity and signing key (never bypass signing or hooks; if the key is locked, unlock it as the local
  instructions say), with no attribution or Co-Authored-By lines, as
  `T=$(TZ=Asia/Taipei date +%Y-%m-%dT%H:%M:%S+08:00); GIT_COMMITTER_DATE="$T" git commit --date="$T" -m "<subject>"`.
  Verify each with `git log -1 --format='%G? %aI %cI'`: `G`, and both dates end in `+08:00`.
</context>

<source_coverage_audit>
| Source | Item | Plan coverage |
|--------|------|---------------|
| GOAL | Publish finds and processes the ADP from the version; nobody shares the ADP ID | Tasks 1, 2, 3 |
| CONTEXT (owner) | Decision 1: `version` input, `adp_id` removed, no fallback, `dry_run` unchanged | Task 1 (e), (h) |
| CONTEXT (owner) | Decision 2: ProcessADP in app-marketplace, `adp-id`, `ALLOWED`, `POST /adps`, key for one step, call record | Task 1 (a)-(e), (h); Task 2 |
| CONTEXT (owner) | Decision 3: Publish after ProcessADP, keyless, no environment, ADP ID from the output, otherwise unchanged | Task 1 (e), (h) |
| CONTEXT (owner) | Decision 4: owner-handled App Store Connect actions stay outside | Nothing to build; recorded in Task 3 (1) |
| CONTEXT (phase) | D-07, D-19, D-21, D-26 | Task 1 (e) environment, Publish unchanged, call record |
| REQ | DIST-18-03 | Tasks 1-3; Task 3 (3) amends its record |
| RESEARCH | §5 POST harmless, §6 App Manager reads the ADP ID | Task 1 (c), (e) comments; Task 3 records |
| Facts | 404 and `data: null` both mean not accepted; other statuses named | Task 1 (a) null; Task 2 (a) 404 and status |
| Facts | Every ADP ID / collaborator statement matches the new shape | Task 1 (c), (e), (f), (g); Task 3 |
| API coverage | Rows "ASC: read a version's ADP" and "AltStore: ask AltStore to process an ADP" become INTEGRATE | Task 3 (4) |
| Assumption delta | publish input: chosen to derived | `<assumption_delta_decision>` above |
| Schema | No ORM schema | Nothing to push |
| Security | key exposure, ADP ID flow, version input, AltStore POST | `<threat_model>`; Tasks 1, 2 |
</source_coverage_audit>

<tasks>

<!-- planner-discipline-allow: collaborator shares -->
<!-- planner-discipline-allow: with the ADP ID -->

<task type="tracer">
  <name>Task 1: Dispatch by version, read the ADP ID, have AltStore process it, publish (owner decisions 1-3; D-07, D-19, D-21, D-26)</name>
  <files>actions-tool/asc.py, actions-tool/tests/test_asc.py, actions-tool/pal_publish.py, actions-tool/tests/test_pal_publish.py, .github/workflows/publish-pal.yml, .github/workflows/marketplace-upload.yml, actions-tool/marketplace-signing.sh, actions-tool/tests/test_workflows.py</files>
  <precondition>`command -v ruby openssl actionlint` finds all three and `/usr/bin/python3 --version` prints Python 3.9.</precondition>
  <read_first>
    - actions-tool/asc.py (whole) and `git show c2a7809ca^:actions-tool/asc.py` lines 326-340 (`adp_id` as it was)
    - actions-tool/tests/test_asc.py lines 1-60 (docstring, constants), 214-244 (helpers), 320-434 (`AllowListTests`), 1045-1100 (`CommandTests` setup and helpers), 1485-1520 (a submit test, for the style), 1618-1712 (the record and log tests)
    - actions-tool/pal_publish.py lines 1-160 and 575-619, and `git show d6a906880:actions-tool/pal_publish.py` lines 1-10, 108-133 and 543-580
    - actions-tool/tests/test_pal_publish.py lines 1-220 and 582-596, and `git show d6a906880:actions-tool/tests/test_pal_publish.py` lines 86-150
    - .github/workflows/publish-pal.yml (whole) and .github/workflows/marketplace-upload.yml lines 1-45, 94-154, 284-380
    - `git show 26aebba8d^:.github/workflows/deploy-pal.yml` lines 281-376 (the old publish job)
    - actions-tool/marketplace-signing.sh lines 1-30, 163-175, 223-256
    - actions-tool/tests/test_workflows.py lines 1-95 (docstring, helpers), 458-492 (`ReleasesDoNotTestTests`), 562-620 and 802-945 (`PalUploadJobTests`, for the key-handling assertions this plan mirrors), 1015-1194 (the publish constants and `PublishWorkflowTests`)
  </read_first>
  <behavior>
    - `asc.py adp-id --app 1234567890 --version 3.1.0` against the fake reads the version list (filter[platform] IOS, filter[versionString] 3.1.0), then the version's ADP, and prints only `453ead28-2d2b-49d1-a398-5a06ca29186b`; a listed "3.1" is never taken for "3.1.0".
    - No exactly matching version: exit 1 with "App Store Connect lists no iOS version 3.1.0 for app 1234567890. Check the version and dispatch again." and no ADP read. `data: null`: exit 1 with "Apple has not accepted version 3.1.0 yet (no ADP); dispatch again after the acceptance email." and nothing on stdout. An ID that is not a bare UUID (a URL, a short ID, a trailing newline, none, a list, no `data`): exit 1, nothing on stdout, the ID not in the message.
    - `asc.ALLOWED` is the 16 entries of today plus the ADP read; PATCH or DELETE on the ADP path, an extra segment or a query is refused; every adp-id call is in the call record.
    - `pal_publish.py process --adp-id <id>` sends one `POST /adps` with {"adpID": <id>}, Content-Type application/json and no Authorization header; a 500 fails naming "HTTP 500" without a second POST; an ID such as `../adps` is refused before any request.
    - publish-pal.yml has the inputs `version` and `dry_run` only and the jobs ProcessADP (app-marketplace, contents: read) and Publish (`needs: ProcessADP`, no environment, contents: write); the version check accepts 3.1.0, 3.1 and 10.0.12 and refuses the BAD_VERSIONS list; the ADP ID check accepts the GOOD_ADP_IDS and refuses the BAD_ADP_IDS; the key exists only between `Write the key for the ADP read` and `Remove the API key`.
    - No workflow or tool file contains "collaborator shares" or "with the ADP ID"; marketplace-upload.yml's two summaries say "run Publish AltStore PAL with version $VERSION."
  </behavior>
  <action>
Work in this order: (a) asc.py, (b) test_asc.py, (c) pal_publish.py, (d) test_pal_publish.py, (e) publish-pal.yml,
(f) marketplace-upload.yml, (g) marketplace-signing.sh, (h) test_workflows.py. Then run the verify and commit.

(a) actions-tool/asc.py (owner decision 2; D-07, D-21)
1. Docstring:
   - The opening sentence becomes "A small App Store Connect API client for the AltStore PAL build (the `AltStorePAL`
     job of `marketplace-upload.yml`) and its publication (the `ProcessADP` job of `publish-pal.yml`)." wrapped after
     "`marketplace-upload.yml`)".
   - Second paragraph: "It makes the calls that job needs and nothing else" becomes "It makes the calls those jobs
     need and nothing else"; directly before its last sentence ("The standard library and `openssl` are all it
     uses, ...") insert "Once Apple has accepted a version for notarization, `publish-pal.yml` reads the ID of the
     alternative distribution package (ADP) Apple made for it (owner decisions, 2026-11-30)." Rewrap the paragraph.
   - Usage: after the `submit` entry and its description lines, add the entry
     `  asc.py adp-id --app <id> --version <x.y.z>` with the description lines "prints the ID of the alternative
     distribution package (ADP) of iOS version <x.y.z>, a bare UUID; fails, naming the version, while Apple has not
     accepted it yet (no ADP)", indented six spaces like the others.
   - Last paragraph: after the sentence ending "those are account actions for the collaborator (D-07)." insert "It
     reads a version's ADP and can never create one: Apple makes it when it accepts the version." Rewrap.
2. `ALLOWED`: append, as the last entry,
   ("GET", r"^/v1/appStoreVersions/[A-Za-z0-9-]+/alternativeDistributionPackage$"). Nothing else in the list changes.
3. After `IPA_UTI = "com.apple.ipa"` add the comment "# An ADP ID as App Store Connect and AltStore give it: a bare
   UUID. adp-id prints nothing else, so nothing else can reach the workflow's outputs or AltStore." (two lines) and
   `ADP_ID_PATTERN = re.compile(r"[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}")`.
4. After `submit` and before `parse` (two blank lines around each top-level function, as the file does), add:
   - `not_accepted(version)` with the docstring "The error for a version without an ADP: Apple has not accepted it
     yet (owner decision, 2026-11-30)." It returns
     `AscError(f"Apple has not accepted version {version} yet (no ADP); dispatch again after the acceptance email.")`.
   - `adp_id(client, args)` with the docstring "Owner decision 2 (2026-11-30): prints the ID of the alternative
     distribution package (ADP) that Apple made for iOS version `--version` when it accepted it for notarization. A
     version Apple has not accepted yet has no ADP; an answer of `data: null` stops the run with `not_accepted`,
     before anything is published. Only a bare UUID is ever printed." Its body, in this order:
     1. `versions` = the items of `find_versions(client, args.app, args.version)` whose
        `attributes_of(item).get("versionString")` equals `args.version` exactly.
     2. When `versions` is empty, raise `AscError(f"App Store Connect lists no iOS version {args.version} for app
        {args.app}. Check the version and dispatch again.")` (one f-string).
     3. `version_id = versions[0].get("id")`; when it is not a non-empty `str`, raise
        `AscError(f"App Store Connect lists iOS version {args.version} without an ID.")`.
     4. `package = client.request("GET", f"/v1/appStoreVersions/{version_id}/alternativeDistributionPackage")`.
     5. When `package` is a dict that has the key "data" and `package["data"] is None`, raise
        `not_accepted(args.version)`.
     6. `data` is `package.get("data")` when `package` is a dict, else None; `package_id` is `data.get("id")` when
        `data` is a dict, else None. When `package_id` is not a `str` or `ADP_ID_PATTERN.fullmatch(package_id)` is
        None, raise `AscError(f"App Store Connect's answer for the ADP of version {args.version} has no ID that is a
        bare UUID, so nothing was printed.")` (one f-string; the answer's ID is never put in a message).
     7. Print `f"Version {args.version} has ADP {package_id}."` to stderr, then `package_id` to stdout.
5. `parse`: the description becomes "App Store Connect calls for the AltStore PAL upload, its notarization submission
   and its ADP."; after the `submit` subparser add `command = commands.add_parser("adp-id")` with
   `--app` (required, `type=number`) and `--version` (required, `type=version`).
6. `COMMANDS` gains `"adp-id": adp_id` after `"submit": submit`, wrapped like the existing dict. `main` is unchanged.

(b) actions-tool/tests/test_asc.py
1. Module docstring: append the sentence "Since 2026-11-30 (owner decisions) it also reads a version's ADP ID for
   `publish-pal.yml`." Rewrap.
2. After `APP_ID = "1234567890"` add `ADP_ID = "453ead28-2d2b-49d1-a398-5a06ca29186b"`. After `localization(...)` add
   the helper `package(package_id)` returning {"type": "alternativeDistributionPackages", "id": package_id}.
3. `AllowListTests`:
   - `test_the_allow_list_is_exactly_what_the_commands_call`: the literal list gains, as its last entry,
     ("GET", r"^/v1/appStoreVersions/[A-Za-z0-9-]+/alternativeDistributionPackage$").
   - `test_the_paths_the_client_uses_are_allowed`: add ("GET", "/v1/appStoreVersions/v-1/alternativeDistributionPackage").
   - `test_paths_no_command_calls_are_refused`: remove ("GET", "/v1/appStoreVersions/1/alternativeDistributionPackage");
     add ("PATCH", "/v1/appStoreVersions/1/alternativeDistributionPackage"),
     ("DELETE", "/v1/appStoreVersions/1/alternativeDistributionPackage"),
     ("GET", "/v1/appStoreVersions/a/b/alternativeDistributionPackage"),
     ("GET", "/v1/appStoreVersions/1/alternativeDistributionPackage?x=1"),
     ("GET", "/v1/appStoreVersions/1/alternativeDistributionPackage/versions") and
     ("GET", "/v1/alternativeDistributionPackages/p-1").
   - Rename `test_the_commands_are_the_build_check_and_the_submission` to
     `test_the_commands_are_the_upload_the_submission_and_the_adp_read`: `set(asc.COMMANDS)` == {"check-build",
     "upload", "wait-build", "ensure-version", "whats-new", "attach-build", "submit", "adp-id"}; replace the
     invalid-choice run with `[sys.executable, str(ASC), "adp-id", "--help"]` (capture_output, text, timeout 60):
     return code 0 and "--version" in stdout.
   - Add `test_adp_id_takes_only_an_app_number_and_a_version`: for ("adp-id", "--app", "app-1", "--version", "3.1.0")
     expect "is not a whole number"; for ("adp-id", "--app", APP_ID, "--version", "3.1.0\n") and
     ("adp-id", "--app", APP_ID, "--version", "../1") expect "is not a version like 3.0.0"; each (one subTest) run as
     `[sys.executable, str(ASC), *args]` (capture_output, text, timeout 60) returns 2 with the text in stderr.
   - Keep every other AllowListTests test unchanged (`test_the_allow_list_has_no_record_making_endpoint` passes as is).
4. `CommandTests`: a "# adp-id" section after the submit tests and before "# the call record (D-21) and the logs".
   The version list route is ("GET", f"/v1/apps/{APP_ID}/appStoreVersions"), the ADP route
   ("GET", "/v1/appStoreVersions/v-7/alternativeDistributionPackage"); every run is
   `self.run_asc("adp-id", "--app", APP_ID, "--version", "3.1.0")`; `self.reset_calls()` before each subTest:
   - `test_adp_id_prints_the_versions_adp_id`: list [(200, {"data": [version("v-7", "3.1.0", "PENDING_DEVELOPER_RELEASE")]})],
     ADP [(200, {"data": package(ADP_ID)})]; return code 0; stdout == ADP_ID + "\n"; "Version 3.1.0 has ADP" in
     stderr; the first call's query has filter[platform] == ["IOS"] and filter[versionString] == ["3.1.0"]; the
     calls' paths are exactly [f"/v1/apps/{APP_ID}/appStoreVersions", "/v1/appStoreVersions/v-7/alternativeDistributionPackage"].
   - `test_adp_id_reads_the_exact_version_only`: list [version("v-1", "3.1", "READY_FOR_DISTRIBUTION"),
     version("v-7", "3.1.0", "PENDING_DEVELOPER_RELEASE")], ADP route for v-7 as above; return code 0; stdout ==
     ADP_ID + "\n"; the second call's path is v-7's.
   - `test_adp_id_refuses_a_version_app_store_connect_does_not_list`: subTests "none" (data []) and "another version"
     (data [version("v-1", "3.1", "READY_FOR_DISTRIBUTION")]); each returns 1, stderr contains "App Store Connect lists
     no iOS version 3.1.0 for app 1234567890. Check the version and dispatch again.", stdout == "" and exactly one
     call was made.
   - `test_adp_id_refuses_a_listed_version_without_an_id`: list data [{"type": "appStoreVersions", "attributes":
     {"versionString": "3.1.0"}}]; return code 1; "without an ID" in stderr; exactly one call.
   - `test_adp_id_says_apple_has_not_accepted_a_version_without_an_adp`: cases {"null": (200, {"data": None})} (one
     subTest per case; Task 2 adds a second case), with the v-7 list above; each returns 1, stderr contains "Apple has
     not accepted version 3.1.0 yet (no ADP); dispatch again after the acceptance email.", stdout == "", and the
     calls' paths are the two of the first test.
   - `test_adp_id_refuses_an_id_that_is_not_a_bare_uuid`: subTests "a URL" (data package("https://api.altstore.io/adps/" + ADP_ID)),
     "a short ID" (package("453ead28")), "a trailing newline" (package(ADP_ID + "\n")), "no ID"
     ({"type": "alternativeDistributionPackages"}), "a list" ([package(ADP_ID)]), each answered (200, {"data": <it>}),
     and "no data" answered (200, {}); each returns 1, "has no ID that is a bare UUID" in stderr, stdout == "", and
     "https://api.altstore.io" not in stderr.
5. `run_whole_sequence`: the list route becomes [(200, {"data": []}), (200, {"data": [version("v-1", "3.0.0",
   "PENDING_DEVELOPER_RELEASE")]})] (ensure-version sees none, adp-id sees v-1); add the route
   ("GET", "/v1/appStoreVersions/v-1/alternativeDistributionPackage") → [(200, {"data": package(ADP_ID)})]; run
   ("adp-id", "--app", APP_ID, "--version", "3.0.0") last, return code 0. The record test's statuses become
   [200, 201, 201, 200, 200, 200, 200, 200, 200, 201, 200, 200, 204, 200, 201, 201, 200, 200, 200].

(c) actions-tool/pal_publish.py (owner decision 2)
1. Docstring: the sentence "`.github/workflows/publish-pal.yml` runs it with the ADP ID the collaborator shares once
   Apple has accepted the version (owner decision, 2026-11-21)." becomes "`.github/workflows/publish-pal.yml` runs it
   once Apple has accepted the version: its `ProcessADP` job asks AltStore to process the ADP whose ID it read from
   App Store Connect, and its `Publish` job fetches and publishes it (owner decisions, 2026-11-30)." Rewrap. In
   Usage, before the first `fetch` entry, add `  pal_publish.py process --adp-id <id>` with the description lines
   "asks AltStore to process the ADP (`POST /adps` with `{"adpID": <id>}` and no token). Harmless when AltStore has
   processed it already (marketplace notifications on)." The closing "Nothing here talks to App Store Connect." stays.
2. Replace `request_json(url)` with the historical `request_json(method, url, body=None)`
   (`git show d6a906880:actions-tool/pal_publish.py` lines 108-126), verbatim.
3. After it add the historical `process(args)` (lines 129-132 there), verbatim.
4. `wait_for_download_url` calls `request_json("GET", ...)` with the same URL as today.
5. `parse`: before the `fetch` subparser add `command = commands.add_parser("process")` and
   `command.add_argument("--adp-id", required=True)`, followed by a blank line like the other blocks.
6. `main`'s dispatch becomes `{"process": process, "fetch": fetch, "publish": publish}`. The `--adp-id` check in
   `main` stays as it is and so covers `process` too.

(d) actions-tool/tests/test_pal_publish.py
1. Docstring: "(Phase 20 plan 20-05, amended 2026-11-21; D-19, D-26; Research §4, §5)" becomes "(Phase 20 plan 20-05,
   amended 2026-11-21 and 2026-11-30; D-19, D-26; Research §4, §5)"; "answers `GET /adps/<id>` and serves the ADP
   zip" becomes "answers `POST /adps` and `GET /adps/<id>` and serves the ADP zip". Add `import re` after
   `import plistlib`.
2. `FakeAltStore`: the docstring gains the sentence "`POST /adps` is kept in `requests` with its JSON body and
   answered with `post_reply`; its Content-Type and Authorization headers go to `post_headers`." `__init__` sets
   `self.post_reply = (200, b'{"status":"processing"}')` and `self.post_headers = []`. The handler gains `do_POST`:
   read `Content-Length` bytes, `body = json.loads(raw or b"null")`, append ("POST", self.path, body) to
   `fake.requests`, append (self.headers.get("Content-Type"), self.headers.get("Authorization")) to
   `fake.post_headers`, then `self.reply(*fake.post_reply)`.
3. New `class ProcessTests(ToolTestCase)` before `FetchTests`, whose `setUp` starts a `FakeAltStore`, registers its
   `close` with `addCleanup` and sets `self.env["ALTSTORE_API_URL"]` to its `base_url`:
   - `test_process_asks_altstore_to_process_the_adp_without_a_token`: `self.run_tool("process", "--adp-id", ADP_ID)`
     returns 0; `self.altstore.requests` == [("POST", "/adps", {"adpID": ADP_ID})]; `self.altstore.post_headers` ==
     [("application/json", None)]; "processing" in `self.output`.
   - `test_a_refused_process_request_fails_with_altstores_status`: `post_reply` = (500, b'{"error":"boom"}'); return
     code 1; "POST /adps" and "HTTP 500" in `self.output`; exactly one request.
   - `test_an_adp_id_that_could_change_the_request_is_refused`: for "../adps", "a/b" and "x?y=1" (one subTest each)
     return code 1, "is not an ADP ID" in `self.output`, and `self.altstore.requests` == [].
4. `SourceTextTests`: replace `test_the_tool_only_reads_from_altstore` with
   `test_the_tool_asks_altstore_to_process_and_otherwise_only_reads`: `re.findall(r'request_json\("([A-Z]+)"', text)`
   == ["POST", "GET"]; `assertNotRegex(text, r'"(PUT|PATCH|DELETE)"')`; "Authorization" not in text;
   'add_parser("process")' in text.

(e) .github/workflows/publish-pal.yml (owner decisions 1-3; D-07, D-19, D-21, D-26): replace the whole file with,
in this order (YAML indentation as today, two spaces per level):
1. The header comment, every line starting "# " (blank comment lines "#"), wrapped at 120 columns, holding these
   paragraphs:
   - "Publish AltStore PAL: puts an accepted AltStore PAL build on the PAL source (Phase 20, DIST-18-02, DIST-18-03;
     owner decisions, 2026-11-21 and 2026-11-30)."
   - "Started by hand on main only, with the version (such as 3.1.0), once Apple's email says it has accepted that
     version for notarization (owner decision, 2026-11-30). There is no ADP ID input. Two jobs:"
   - "ProcessADP runs in the GitHub environment `app-marketplace`, whose required reviewer gives the owner's OK for
     each run (D-07), because reading the ADP takes the owner's individual App Store Connect key, which only that
     environment holds. actions-tool/asc.py finds the iOS version by its version string and reads the ID of the
     alternative distribution package (ADP) Apple made when it accepted it. A version Apple has not accepted yet has
     no ADP, and the run stops there, before anything is published. The key is on disk only for that read: written
     just before it and removed right after it. The call record (D-21) holds each App Store Connect call with the
     key's ID and is uploaded as an artifact. Then actions-tool/pal_publish.py asks AltStore to process the ADP
     (`POST /adps`, with no token), which is harmless when AltStore has processed it already."
   - "Publish holds no App Store Connect key and runs in no GitHub environment. It takes the ADP ID and the version
     from ProcessADP, fetches the ADP from AltStore, takes the version, build, bundle ID and Apple ID from its
     manifest.json, refuses unless AltStore.json on main lists that version with the same build (D-26), attaches the
     ADP unchanged to that version's existing GitHub release (D-19; it never creates one) and adds the version to
     AltStorePAL.json on main."
   - "It can be dispatched again. `dry_run` (default true) stops Publish before any upload or commit; ProcessADP runs
     in full either way, since its AltStore request publishes nothing. It reads:" followed by the aligned list
     "  APP_STORE_CONNECT_KEY_ID       app-marketplace secret, ProcessADP only: the ID of the owner's individual API
     key", "  APP_STORE_CONNECT_PRIVATE_KEY  app-marketplace secret, ProcessADP only: the key's .p8 file, as text",
     "  DEPLOY_KEY                     secret, Publish only: the repository's deploy key. Main's ruleset lets only
     deploy keys push, so pal_publish.py pushes AltStorePAL.json through it, as deploy.yml's Deploy job pushes its
     sources" and "  ALTSTORE_PAL_MARKETPLACE_ID    variable: the app's Apple ID in App Store Connect, the PAL
     source's marketplaceID", each entry's continuation lines aligned under its description as today.
2. `name: Publish AltStore PAL`.
3. `on:` / `workflow_dispatch:` / `inputs:` with `version:` (`description: 'The version Apple accepted for
   notarization, such as 3.1.0'` on one line, `required: true`, `type: string`) and then `dry_run:` exactly as today.
4. `concurrency:` and the workflow `env:` exactly as today (nothing added to the workflow `env:`).
5. `jobs:` with `ProcessADP` first. Above it the comment "# Reads the version's ADP ID with the owner's individual key
   and asks AltStore to process the ADP (owner decision, 2026-11-30)." Keys, in this order: `runs-on: xcode-27`;
   `environment: app-marketplace`; the comment "# Two App Store Connect reads and one AltStore request." and
   `timeout-minutes: 15`; `permissions:` with `contents: read`; `outputs:` with
   `adp_id: ${{ steps.adp.outputs.adp_id }}` and `version: ${{ steps.version.outputs.version }}`; `env:` with
   `ASC_APP_ID: ${{ vars.ALTSTORE_PAL_MARKETPLACE_ID }}`, `ASC_TOOL_PATH: './actions-tool/asc.py'` and
   `SIGNING_SCRIPT_PATH: './actions-tool/marketplace-signing.sh'`; `steps:`, in this order:
   1. "Checkout": the comment above it "# First, so that the key's removal below always finds its script. This job
      pushes nothing."; `uses: actions/checkout@v7`; `with:` `persist-credentials: false`.
   2. "Refuse to run off main": identical to the Publish job's step of that name (same `env`, same `run`).
   3. "Check the version and the app ID": `id: version`; `env:` `VERSION: ${{ inputs.version }}`; `run: |` with
      `set -euo pipefail`; the comment "# The dispatch input reaches the shell only through env, and only a version
      passes: two or three numbers with dots, as asc.py takes it, checked before the key is written (owner decision,
      2026-11-30)." (wrapped); then the one-line test
      `[[ "$VERSION" =~ ^[0-9]+(\.[0-9]+){1,2}$ ]] || { echo "::error::The version must be a version such as 3.1.0, as App Store Connect shows it."; exit 1; }`;
      then
      `[[ "$ASC_APP_ID" =~ ^[0-9]+$ ]] || { echo "::error::The ALTSTORE_PAL_MARKETPLACE_ID variable is not set to the app's Apple ID."; exit 1; }`;
      then `echo "version=$VERSION" >> "$GITHUB_OUTPUT"`. Neither message prints the value it checked.
   4. "Write the key for the ADP read": `id: key`; `env:` `APP_STORE_CONNECT_KEY_ID: ${{ secrets.APP_STORE_CONNECT_KEY_ID }}`
      and `APP_STORE_CONNECT_PRIVATE_KEY: ${{ secrets.APP_STORE_CONNECT_PRIVATE_KEY }}`; `run: |` with
      `set -euo pipefail`, `bash "$SIGNING_SCRIPT_PATH" api-key`, the comment "# D-21: the job's App Store Connect
      calls are appended here and uploaded as an artifact. The record is not the key; it stays when the key is
      removed." (wrapped) and `echo "ASC_CALL_RECORD=$RUNNER_TEMP/asc-calls.jsonl" >> "$GITHUB_ENV"`.
   5. "Read the ADP ID": `id: adp`; `env:` `APP_STORE_CONNECT_KEY_ID: ${{ secrets.APP_STORE_CONNECT_KEY_ID }}`,
      `ASC_KEY_PATH: ${{ steps.key.outputs.key_path }}` and `VERSION: ${{ steps.version.outputs.version }}`;
      `run: |` with `set -euo pipefail`; the comment "# Apple makes the package when it accepts the version for
      notarization; this only reads its ID. A version Apple has not accepted yet has none, and the run stops here,
      before anything is published (owner decision, 2026-11-30)." (wrapped); then
      `adp_id="$(python3 "$ASC_TOOL_PATH" adp-id --app "$ASC_APP_ID" --version "$VERSION")"` and
      `echo "adp_id=$adp_id" >> "$GITHUB_OUTPUT"`.
   6. "Remove the API key": the comment above it "# Right after the read: the key is not on disk while the record is
      uploaded or AltStore is called."; `if: always()`; `run: bash "$SIGNING_SCRIPT_PATH" teardown`; no `env`.
   7. "Upload the call record": `if: always()`; `uses: actions/upload-artifact@v7`; `with:`
      `name: asc-call-record-${{ steps.version.outputs.version }}-publish`,
      `path: ${{ runner.temp }}/asc-calls.jsonl`, `if-no-files-found: ignore`.
   8. "Check the ADP ID": `env:` `ADP_ID: ${{ steps.adp.outputs.adp_id }}`; `run: |` with the comment "# A bare UUID,
      as App Store Connect and AltStore show it, checked before it reaches AltStore or the Publish job (owner
      decisions, 2026-11-21 and 2026-11-30)." (wrapped), then today's `if [[ ! "$ADP_ID" =~ ... ]]; then` block with
      the same UUID pattern, its message replaced by
      `echo "::error::App Store Connect gave an ADP ID that is not a bare UUID, so nothing was sent to AltStore or published."`
      and `exit 1`.
   9. "Ask AltStore to process the ADP": `env:` `ADP_ID: ${{ steps.adp.outputs.adp_id }}`; `run: |` with the comment
      "# Harmless when AltStore has processed the ADP already (marketplace notifications on; Research §5). The
      request carries the ADP ID only, with no token." (wrapped) and
      `python3 "$PAL_PUBLISH_TOOL_PATH" process --adp-id "$ADP_ID"`.
6. Then `Publish`. Above it the comment "# Holds no App Store Connect key and runs in no GitHub environment: it takes
   only the version and the ADP ID that ProcessADP checked (owner decision, 2026-11-30)." Keys: `needs: ProcessADP`
   first, then `runs-on`, `timeout-minutes: 60`, the permissions comment and `permissions` exactly as today; `env:`
   `ADP_ID: ${{ needs.ProcessADP.outputs.adp_id }}`, `VERSION: ${{ needs.ProcessADP.outputs.version }}`,
   `MARKETPLACE_ID: ${{ vars.ALTSTORE_PAL_MARKETPLACE_ID }}`. Steps: today's "Refuse to run off main", "Checkout"
   (with its comment and `ssh-key`), "Modify git config", "Fetch the ADP" and "Publish to AltStore PAL", with today's
   "Check the ADP ID" step gone, and only these changes:
   - "Fetch the ADP": the comment becomes "# ProcessADP has asked AltStore to process the ADP. AltStore took about
     three minutes for the 3.0.0 ADP (20-08); the wait allows ten." The command line stays exactly as today.
   - "Publish to AltStore PAL": the summary block's dry-run lines become
     `echo "### AltStore PAL $VERSION: dry run"`, `echo ""` and
     `echo "ADP \`$ADP_ID\`: nothing was uploaded or committed. Run Publish AltStore PAL again with version $VERSION and dry_run off to publish."`;
     the other branch becomes `echo "### AltStore PAL $VERSION published"`, `echo ""` and
     `echo "ADP \`$ADP_ID\` is on version $VERSION's GitHub release, and AltStorePAL.json on main lists it."`.
     Everything else in the step stays.
   No `run` anywhere in the file holds `${{`; the only `inputs.` references are `inputs.version` (step 3 of
   ProcessADP) and `inputs.dry_run` (Publish).

(f) .github/workflows/marketplace-upload.yml (statements only; no step changes behavior)
1. Header, first paragraph: "Once Apple accepts it, publish-pal.yml publishes the package with the ADP ID the
   collaborator shares." becomes "Once Apple accepts it, the owner starts publish-pal.yml with the version, and it
   finds the package and publishes it (owner decision, 2026-11-30)." Rewrap the paragraph at 120.
2. Header: "kept at repository level because publish-pal.yml, which runs in no environment, reads it too." becomes
   "kept at repository level because the Publish job of publish-pal.yml, which runs in no environment, reads it
   too." Rewrap the paragraph.
3. "Upload to App Store Connect": in the submit-off `echo`, the closing sentence "Once Apple accepts it, run Publish
   AltStore PAL with the ADP ID." becomes "Once Apple accepts it, run Publish AltStore PAL with version $VERSION."
4. "Submit for notarization": the `echo` becomes
   `echo "Review submission \`$submission_id\`. Once Apple accepts it, run Publish AltStore PAL with version $VERSION."`.

(g) actions-tool/marketplace-signing.sh: after the header line "# Signing for the AltStore PAL build (the
`AltStorePAL` job of `.github/workflows/marketplace-upload.yml`, Phase 20 plan 20-04)." add "# Its `api-key` and
`teardown` also serve the `ProcessADP` job of `.github/workflows/publish-pal.yml`, which reads the ADP ID (owner
decisions, 2026-11-30)." wrapped at 120. Nothing else changes.

(h) actions-tool/tests/test_workflows.py
1. Module docstring: "and publish-pal.yml (20-05, amended 2026-11-21; D-19, D-26)" becomes "and publish-pal.yml
   (20-05, amended 2026-11-21 and 2026-11-30: dispatched with the version, its ProcessADP job reads the ADP ID in
   app-marketplace; D-07, D-19, D-21, D-26)". Rewrap.
2. `ReleasesDoNotTestTests.RELEASES`: add ("publish-pal.yml", "ProcessADP"): {"contents": "read"} before the
   Publish entry.
3. Replace `PUBLISH_STEPS` (keep `GOOD_ADP_IDS` and `BAD_ADP_IDS` as they are) with:
   `PUBLISH_PROCESS_STEPS` = ["Checkout", "Refuse to run off main", "Check the version and the app ID",
   "Write the key for the ADP read", "Read the ADP ID", "Remove the API key", "Upload the call record",
   "Check the ADP ID", "Ask AltStore to process the ADP"];
   `PUBLISH_STEPS` = ["Refuse to run off main", "Checkout", "Modify git config", "Fetch the ADP", "Publish to AltStore PAL"];
   `GOOD_VERSIONS` = ["3.1.0", "3.1", "10.0.12"];
   `BAD_VERSIONS` = ["", "3", "3.1.0.1", "v3.1.0", "3.1.0\n", " 3.1.0", "3.1.0 ", "3.1.0-beta", "3..1", "../3.1.0", '3.1.0"; echo x'];
   `PUBLISH_STATEMENT_FILES` = [".github/workflows/publish-pal.yml", ".github/workflows/marketplace-upload.yml",
   "actions-tool/pal_publish.py", "actions-tool/asc.py"], with the comment "# The files that describe how publishing
   starts (owner decision, 2026-11-30)."
4. `PublishWorkflowTests`: the docstring becomes "publish-pal.yml (20-05, amended 2026-11-21 and 2026-11-30; D-07,
   D-19, D-21, D-26): dispatched with the version, a ProcessADP job in the protected environment reads the
   version's ADP ID with the owner's individual key and asks AltStore to process it, and the keyless Publish job puts
   the unchanged ADP on the release and the PAL source on `main`, pushed with the deploy key, with the permissions
   from the project's files (owner decision, 20-08)." `setUpClass` adds `cls.process =
   cls.document["jobs"]["ProcessADP"]` (keeps `cls.job` as the Publish job) and `cls.upload =
   load(WORKFLOWS / "marketplace-upload.yml")`. `run_text` becomes `run_text(self, job, name)` returning
   `expand(code(step_named(job, name).get("run", "")), self.env)`; add `run_step(self, job, name, **env)` that runs
   `["bash", "-c", step_named(job, name)["run"]]` (capture_output, text, timeout 30) with the environment
   {"PATH": os.environ.get("PATH", ""), **env}. Every existing call of `run_text(name)` becomes
   `run_text(self.job, name)`. The tests, replacing all of today's:
   - `test_it_is_dispatched_by_hand_with_the_version_and_dry_run_only`: name "Publish AltStore PAL"; triggers keys
     == ["workflow_dispatch"]; `inputs` == {"version": {"description": "The version Apple accepted for notarization,
     such as 3.1.0", "required": True, "type": "string"}, "dry_run": {"description": "Check everything and print the
     plan, but upload and commit nothing", "required": False, "type": "boolean", "default": True}};
     `list(self.document["jobs"])` == ["ProcessADP", "Publish"]; today's forbidden-word loop.
   - `test_both_jobs_refuse_to_run_off_main`: for each job (subTest) today's guard assertions on its "Refuse to run
     off main"; the two steps are equal; in Publish it is step 0; in ProcessADP it comes before "Check the version
     and the app ID" and "Write the key for the ADP read".
   - `test_the_steps_run_in_order`: both step-name lists.
   - `test_the_version_and_the_app_id_are_checked_before_the_key_is_written`: the step has `id` "version", `env` ==
     {"VERSION": "${{ inputs.version }}"}, no "${{" in its run, and comes before "Write the key for the ADP read".
     With a temporary GITHUB_OUTPUT file emptied before each subTest and ASC_APP_ID "6448401697": every value of
     GOOD_VERSIONS returns 0 and the file reads f"version={value}\n"; every value of BAD_VERSIONS returns 1 with
     "::error::" in stdout and an empty file. With VERSION "3.1.0", ASC_APP_ID "", "app-1" and "6448401697\n" each
     return 1 with "ALTSTORE_PAL_MARKETPLACE_ID" in stdout and an empty file.
     `re.findall(r"inputs\.(\w+)", json.dumps(self.process))` == ["version"] and the same over `self.job` ==
     ["dry_run"]; "github.event." not in `self.text`.
   - `test_only_the_first_job_runs_in_the_protected_environment`: ProcessADP's environment name (string, or a dict's
     "name") is "app-marketplace", its permissions == {"contents": "read"}, timeout-minutes == 15, no "needs" and no
     "if"; its Checkout uses "actions/checkout@" with `with` == {"persist-credentials": False}. Publish has no
     "environment", `needs` == "ProcessADP", no "if", permissions == {"contents": "write"}; the document has no
     top-level "environment".
   - `test_the_key_is_on_disk_only_for_the_adp_read`: "Write the key for the ADP read" has `id` "key", `env` ==
     {"APP_STORE_CONNECT_KEY_ID": "${{ secrets.APP_STORE_CONNECT_KEY_ID }}", "APP_STORE_CONNECT_PRIVATE_KEY":
     "${{ secrets.APP_STORE_CONNECT_PRIVATE_KEY }}"}, and its code contains 'bash "$SIGNING_SCRIPT_PATH" api-key' and
     'echo "ASC_CALL_RECORD=$RUNNER_TEMP/asc-calls.jsonl" >> "$GITHUB_ENV"'; "Read the ADP ID" is the next step and
     "Remove the API key" the one after; the removal has `if` "always()", no `env`, and code == 'bash
     "$SIGNING_SCRIPT_PATH" teardown'. Only "Read the ADP ID" has ASC_KEY_PATH in its env (==
     "${{ steps.key.outputs.key_path }}"); no run matches r"ASC_KEY_PATH[^\n]*GITHUB_ENV"; the job env has no
     ASC_KEY_PATH. The steps whose env names a secret are exactly those two, and "Read the ADP ID"'s secret env names
     are {"APP_STORE_CONNECT_KEY_ID"}. No step after the removal has "APP_STORE_CONNECT" or "ASC_KEY_PATH" in
     `json.dumps(step)`.
   - `test_the_adp_id_is_read_from_the_version_with_the_apps_apple_id`: ProcessADP's env == {"ASC_APP_ID":
     "${{ vars.ALTSTORE_PAL_MARKETPLACE_ID }}", "ASC_TOOL_PATH": "./actions-tool/asc.py", "SIGNING_SCRIPT_PATH":
     "./actions-tool/marketplace-signing.sh"}; "Read the ADP ID" has `id` "adp", env VERSION ==
     "${{ steps.version.outputs.version }}", and its code contains "set -euo pipefail",
     'adp_id="$(python3 "$ASC_TOOL_PATH" adp-id --app "$ASC_APP_ID" --version "$VERSION")"' and
     'echo "adp_id=$adp_id" >> "$GITHUB_OUTPUT"'; over the code of all ProcessADP runs,
     `re.findall(r'"\$ASC_TOOL_PATH" ([\w-]+)', text)` == ["adp-id"]; ProcessADP's outputs == {"adp_id":
     "${{ steps.adp.outputs.adp_id }}", "version": "${{ steps.version.outputs.version }}"}.
   - `test_the_adp_id_must_be_a_uuid_before_it_reaches_altstore_or_the_publish_job`: "Check the ADP ID" has env ==
     {"ADP_ID": "${{ steps.adp.outputs.adp_id }}"}, no "${{" in its run, comes after "Read the ADP ID" and before
     "Ask AltStore to process the ADP"; today's GOOD_ADP_IDS / BAD_ADP_IDS run loop through `run_step`; Publish has no
     step of that name.
   - `test_altstore_is_asked_to_process_the_adp_without_a_token`: "Ask AltStore to process the ADP" is ProcessADP's
     last step, has env == {"ADP_ID": "${{ steps.adp.outputs.adp_id }}"} and no "if", and its run_text contains
     'actions-tool/pal_publish.py" process --adp-id "$ADP_ID"'; "ALTSTORE_API_URL" not in `self.text`; "GH_TOKEN"
     and "github.token" not in `json.dumps(self.process)`; the Publish job's run code does not match
     r'pal_publish\.py"?\s+process'.
   - `test_the_call_record_is_kept_even_when_the_read_fails`: "Upload the call record" uses
     "actions/upload-artifact@", `if` "always()", `with` == {"name": "asc-call-record-${{ steps.version.outputs.version }}-publish",
     "path": "${{ runner.temp }}/asc-calls.jsonl", "if-no-files-found": "ignore"}, after "Read the ADP ID".
   - `test_the_publish_job_takes_the_checked_adp_id_and_version_from_the_first_job`: Publish's env == {"ADP_ID":
     "${{ needs.ProcessADP.outputs.adp_id }}", "VERSION": "${{ needs.ProcessADP.outputs.version }}",
     "MARKETPLACE_ID": "${{ vars.ALTSTORE_PAL_MARKETPLACE_ID }}"}.
   - `test_the_push_to_main_uses_the_deploy_key`: as today, plus "DEPLOY_KEY" not in `json.dumps(self.process)`.
   - `test_the_publish_job_holds_no_app_store_connect_key`: none of "APP_STORE_CONNECT", "asc.py", "ASC_",
     "app-marketplace", "marketplace-signing", "SIGNING_SCRIPT_PATH", "xcodebuild" in `json.dumps(self.job)`;
     `set(re.findall(r"(?:secrets|vars)\.(\w+)", json.dumps(self.job)))` == {"DEPLOY_KEY", "ALTSTORE_PAL_MARKETPLACE_ID"};
     the same over `self.process` == {"APP_STORE_CONNECT_KEY_ID", "APP_STORE_CONNECT_PRIVATE_KEY",
     "ALTSTORE_PAL_MARKETPLACE_ID"}; `self.env` == {"PAL_PUBLISH_TOOL_PATH": "./actions-tool/pal_publish.py",
     "RELEASE_NOTES_DIR": "./ReleaseNotes"}.
   - `test_the_header_lists_its_secrets_and_variable`: the header (lines starting "#") contains each of
     "APP_STORE_CONNECT_KEY_ID", "APP_STORE_CONNECT_PRIVATE_KEY", "DEPLOY_KEY", "ALTSTORE_PAL_MARKETPLACE_ID",
     "app-marketplace", "ProcessADP", "D-07", "D-19", "D-21", "D-26", and not "collaborator".
   - `test_the_adp_is_fetched_then_published_from_its_own_manifest`, `test_the_permissions_come_from_the_projects_files`,
     `test_dry_run_is_passed_through` and `test_gh_gets_the_job_token_only`: today's assertions over the Publish job
     through `run_text(self.job, ...)`, minus the MARKETPLACE_ID env assertion and the `process` regex (both moved
     above); `test_dry_run_is_passed_through` adds "dry_run" not in `json.dumps(self.process)`;
     `test_gh_gets_the_job_token_only` adds that no ProcessADP step env holds "GH_TOKEN".
   - `test_no_job_builds_signs_or_submits`: for every step of both jobs (subTest), the run expanded with `self.env`
     has none of "xcodebuild", "package-channel.sh", "check-build-number.sh", no r"\bgit\s+(tag|push)\b", no
     r"\bgh\s+release\b", and its `uses` has no "action-gh-release"; Publish steps also have no
     "marketplace-signing.sh" and no "asc.py"; none of DISTRIBUTION_CERTIFICATE, DISTRIBUTION_CERTIFICATE_PASSWORD,
     PROVISIONING_PROFILE_APP, PROVISIONING_PROFILE_SHARE_EXTENSION, APPLE_TEAM_ID in `json.dumps` of either job.
   - `test_secrets_reach_steps_only_through_env`: today's assertions over both jobs.
   - `test_the_summary_names_the_version_and_the_adp`: Publish's "Publish to AltStore PAL" run_text contains
     "GITHUB_STEP_SUMMARY", "### AltStore PAL $VERSION: dry run", "### AltStore PAL $VERSION published", "$ADP_ID"
     and "with version $VERSION and dry_run off".
   - `test_no_workflow_or_tool_says_the_collaborator_shares_the_adp_id`: add the module-level helper `prose(text)`
     (after `expand`, with the docstring "`text` as one line: each line without its leading spaces and `#` comment
     marker, joined by single spaces, so a phrase wrapped across comment lines is still found."), returning
     `" ".join(re.sub(r"^\s*#?\s*", "", line) for line in text.splitlines())`. For each path of
     PUBLISH_STATEMENT_FILES (subTest; read from ROOT), "collaborator shares" and "with the ADP ID" are in neither
     its text nor `prose(text)`; in marketplace-upload.yml the code of "Upload to App Store Connect" and of "Submit
     for notarization" each contain "run Publish AltStore PAL with version $VERSION."; `prose` of its header (its
     lines starting "#") contains "starts publish-pal.yml with the version" and "the Publish job of publish-pal.yml,
     which runs in no environment", and not "because publish-pal.yml, which runs in no environment".
Commit (signed, +0800, the eight paths staged explicitly): `ci: find the PAL ADP from the version`.
  </action>
  <verify>
    <automated>python3 -m unittest discover -s actions-tool/tests && python3 -m unittest discover -s Scripts/visual -p 'test_snapshot_gate.py' && actionlint .github/workflows/publish-pal.yml .github/workflows/marketplace-upload.yml && /usr/bin/python3 actions-tool/asc.py adp-id --help >/dev/null && /usr/bin/python3 actions-tool/pal_publish.py process --help >/dev/null && ruby -ryaml -e 'w = YAML.load_file(ARGV[0]); i = w[true]["workflow_dispatch"]["inputs"].keys.sort; j = w["jobs"]; exit((i == ["dry_run", "version"] && j.keys == ["ProcessADP", "Publish"] && j["ProcessADP"]["environment"] == "app-marketplace" && !j["Publish"].key?("environment") && j["Publish"]["needs"] == "ProcessADP") ? 0 : 1)' .github/workflows/publish-pal.yml && python3 -c 'import sys; sys.path.insert(0, "actions-tool"); import asc; sys.exit(0 if len(asc.ALLOWED) == 17 and "adp-id" in asc.COMMANDS else 1)' && test "$(cat .github/workflows/publish-pal.yml .github/workflows/marketplace-upload.yml actions-tool/pal_publish.py actions-tool/asc.py | grep -c 'collaborator shares')" = 0 && test "$(cat .github/workflows/publish-pal.yml .github/workflows/marketplace-upload.yml actions-tool/pal_publish.py actions-tool/asc.py | grep -c 'with the ADP ID')" = 0</automated>
    Baselines (HEAD = `f38984edb`): actions-tool/tests tests run, all OK [HEAD=420 EXPECT>420]; test_snapshot_gate.py and actionlint stay green [HEAD=pass EXPECT==pass GUARD MUTATION: a marketplace-upload.yml edit that changes a release step, or a workflow actionlint rejects]; `/usr/bin/python3 actions-tool/asc.py adp-id --help` exit [HEAD=2 EXPECT==0]; `/usr/bin/python3 actions-tool/pal_publish.py process --help` exit [HEAD=2 EXPECT==0]; the Ruby shape check's exit [HEAD=1 EXPECT==0]; `len(asc.ALLOWED)` [HEAD=16 EXPECT==17]; "collaborator shares" over the four files [HEAD=5 EXPECT==0]; "with the ADP ID" over the four files [HEAD=4 EXPECT==0]. Then `git log -1 --format='%G? %aI %cI'` shows `G` and two `+08:00` dates.
  </verify>
  <done>publish-pal.yml takes `version` and `dry_run` only; ProcessADP (app-marketplace, contents: read) checks the version and app ID, writes the key, reads the ADP ID with `asc.py adp-id`, removes the key, keeps the call record, checks the UUID and asks AltStore to process it; Publish needs ProcessADP, holds no key and takes its two outputs; asc.py has 17 allow-list entries and eight commands; pal_publish.py has `process`; no workflow or tool says the collaborator shares the ADP ID; all tests and actionlint pass; one signed +0800 commit.</done>
</task>

<task type="auto" tdd="true">
  <name>Task 2: Refuse a version without an ADP on a 404 too, name every refusal's status, fix AltStore's address (owner decision 2; D-21)</name>
  <files>actions-tool/asc.py, actions-tool/tests/test_asc.py, actions-tool/pal_publish.py, actions-tool/tests/test_pal_publish.py</files>
  <read_first>
    - actions-tool/asc.py and actions-tool/tests/test_asc.py as committed by Task 1 (`AscError`, `Client.request`'s `status >= 400` branch, `adp_id`, `TransportTests`, the adp-id section)
    - actions-tool/pal_publish.py and actions-tool/tests/test_pal_publish.py as committed by Task 1 (docstring Environment block, `api_url`, `download`, `ToolTestCase`, `ProcessTests`)
  </read_first>
  <behavior>
    - A 404 on the ADP read fails adp-id with "Apple has not accepted version 3.1.0 yet (no ADP); dispatch again after the acceptance email." and nothing on stdout, as `data: null` does.
    - A 403 on the ADP read fails with "returned 403" and Apple's detail in stderr and without the not-accepted text.
    - `AscError.status` is the HTTP status of the answer that refused a call (502, 404) and None for a lost connection; `asc.AscError("x").status` is None.
    - `pal_publish.api_url()` is "https://api.altstore.io" without ALTSTORE_API_URL and the override (trailing slash removed) on 127.0.0.1, localhost or ::1; https://altstore.invalid, http://api.altstore.io, ftp://127.0.0.1 and http://127.0.0.1.invalid raise PublishError; `process` and `fetch` with such a value exit 1 naming "local fake" before any request.
  </behavior>
  <action>
Write the tests first (b) and (d), run them and see the new ones fail, then (a) and (c). Then run the verify and
commit.

(a) actions-tool/asc.py
1. `AscError` gains the docstring "A call or check that failed. `status` is the HTTP status of the answer that
   refused a call, or None when no answer did (a lost connection, a path off the allow-list, a check of this
   client's own)." and `__init__(self, message, status=None)` calling `super().__init__(message)` and setting
   `self.status = status`. `AscTransientError` is unchanged and inherits it.
2. `Client.request`: the `status >= 400` raise passes `status=status` to the error it makes; nothing else changes.
3. `adp_id`: wrap step 4 (the ADP read) in `try` / `except AscError as error`: when `error.status == 404`, raise
   `not_accepted(args.version) from None`; otherwise re-raise. The docstring's sentence "an answer of `data: null`
   stops the run with `not_accepted`, before anything is published." becomes "App Store Connect's answer for that is
   not documented, so a 404 and an answer of `data: null` both stop the run with `not_accepted`, before anything is
   published; any other refusal names its status."

(b) actions-tool/tests/test_asc.py
1. `TransportTests.test_a_read_that_keeps_losing_the_connection_fails_as_an_asc_error`: add
   `self.assertIsNone(raised.exception.status)`. `test_a_proxys_error_page_keeps_the_status_in_the_error`: add
   `self.assertEqual(raised.exception.status, 502)` after the first block and
   `self.assertEqual(raised.exception.status, 404)` after the second.
2. `test_adp_id_says_apple_has_not_accepted_a_version_without_an_adp`: its cases gain
   "404": (404, {"errors": [{"status": "404", "code": "NOT_FOUND", "title": "Not found"}]}).
3. Add `test_adp_id_names_any_other_refusal_with_its_status` after it: the v-7 list, the ADP route answering
   (403, {"errors": [{"status": "403", "code": "FORBIDDEN_ERROR", "title": "Forbidden", "detail": "The API key in use
   does not allow this request."}]}); return code 1; "returned 403" and "The API key in use does not allow this
   request." in stderr; "has not accepted" not in stderr; stdout == "".

(c) actions-tool/pal_publish.py
1. After `DEFAULT_API_URL` add the comment "# The only hosts ALTSTORE_API_URL may name: a local fake (the tests).
   Every other run talks to DEFAULT_API_URL, over https." and `LOCAL_HOSTS = ("127.0.0.1", "localhost", "::1")`.
2. `api_url()`: without ALTSTORE_API_URL (unset or empty) return DEFAULT_API_URL. Otherwise split it with
   `urllib.parse.urlsplit`; when its scheme is not "http" or "https", or its hostname is not in LOCAL_HOSTS, raise
   `PublishError("ALTSTORE_API_URL may name only a local fake on a loopback host; unset it to reach AltStore at https://api.altstore.io.")`;
   else return it with the trailing "/" removed.
3. Docstring, Environment: the ALTSTORE_API_URL entry becomes "tests only: a local fake of AltStore's API on a
   loopback host; any other value is refused, so every real run talks to https://api.altstore.io", its continuation
   aligned under the description.

(d) actions-tool/tests/test_pal_publish.py
1. Add `from unittest import mock` after `import zipfile`, and `import pal_publish  # noqa: E402` after
   `import altstore_languages as languages  # noqa: E402`.
2. New `class AltStoreAddressTests(ToolTestCase)` after `ProcessTests`:
   - `test_only_a_local_fake_may_replace_altstores_address`: inside `mock.patch.dict(os.environ)` with
     ALTSTORE_API_URL removed, `pal_publish.api_url()` == "https://api.altstore.io"; set to "http://127.0.0.1:8080/",
     "https://localhost:8443" and "http://[::1]:8080" (one subTest each) it returns the value without a trailing
     "/"; set to "https://altstore.invalid", "http://api.altstore.io", "ftp://127.0.0.1" and
     "http://127.0.0.1.invalid" (one subTest each) it raises `pal_publish.PublishError`.
   - `test_a_request_to_another_address_is_refused_before_it_is_sent`: with `self.env["ALTSTORE_API_URL"] =
     "https://altstore.invalid"`, both `self.run_tool("process", "--adp-id", ADP_ID)` and
     `self.run_tool("fetch", "--adp-id", ADP_ID, "--out", str(self.tmp / "fetched"), "--interval", "0", "--timeout", "1")`
     (one subTest each) return 1 with "local fake" in `self.output`. The host is under `.invalid`, which never
     resolves, so the failing run before (c) sends nothing anywhere.
Commit (signed, +0800, the four paths staged explicitly): `ci: guard the PAL ADP read and AltStore host`.
  </action>
  <verify>
    <automated>python3 -m unittest discover -s actions-tool/tests && /usr/bin/python3 actions-tool/asc.py adp-id --help >/dev/null && /usr/bin/python3 actions-tool/pal_publish.py process --help >/dev/null && python3 -c 'import sys; sys.path.insert(0, "actions-tool"); import asc; sys.exit(0 if asc.AscError("x", status=404).status == 404 and asc.AscError("y").status is None else 1)' && python3 -c 'import os, sys; sys.path.insert(0, "actions-tool"); os.environ.pop("ALTSTORE_API_URL", None); import pal_publish; sys.exit(0 if pal_publish.api_url() == "https://api.altstore.io" and pal_publish.LOCAL_HOSTS == ("127.0.0.1", "localhost", "::1") else 1)'</automated>
    Baselines (HEAD = Task 1's commit): tests run, all OK [HEAD=Task 1's count EXPECT>Task 1's count]; `asc.AscError` takes `status` [HEAD=absent EXPECT==present]; `pal_publish.LOCAL_HOSTS` [HEAD=absent EXPECT==present]. Then `git log -1 --format='%G? %aI %cI'` shows `G` and two `+08:00` dates.
  </verify>
  <done>A 404 or `data: null` on the ADP read fails adp-id with the not-accepted message; any other refusal names its status; every HTTP refusal carries `status`; ALTSTORE_API_URL other than a loopback fake is refused before a request; all tests pass; one signed +0800 commit.</done>
</task>

<task type="auto">
  <name>Task 3: Record the 2026-11-30 decisions and update the coverage matrix (owner decisions 1-4; D-07, D-21)</name>
  <files>.planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-08-SUBMISSION.md, .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-COVERAGE.md, .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-CONTEXT.md, .planning/REQUIREMENTS.md</files>
  <read_first>
    - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-08-SUBMISSION.md lines 140-171 (Open)
    - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-COVERAGE.md (whole)
    - .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-CONTEXT.md lines 310-318 and 384-405
    - .planning/REQUIREMENTS.md lines 165-171 (DIST-18-03) and 258-264 (footer)
  </read_first>
  <action>
Add dated amendments only; change no existing sentence except the coverage rows, the coverage group list and the
REQUIREMENTS footer named below. Wrap amendment paragraphs like the surrounding lines (never inside a backtick
span), keeping on each amendment's first line its opening words as far as the verify greps them: "takes the version"
(20-08), "publishing takes the version;" and "is dispatched with the version once" (20-CONTEXT). Do not touch STATE.md, ROADMAP.md, 20-VERIFICATION.md or any other file.
1. 20-08-SUBMISSION.md, Open section: directly after the line "  is the next release (quick 261126-0b9)." (the end
   of the 2026-11-26 amendment), add, indented two spaces like it:
   "*Amended 2026-11-30 (owner decisions):* `publish-pal.yml` takes the version instead of the ADP ID. The owner
   dispatches it with the version (for example 3.1.0) once Apple's acceptance email arrives; the `adp_id` input is
   gone, with no fallback, and `dry_run` stays. Its first job, `ProcessADP`, runs in the `app-marketplace`
   environment (one OK per run, D-07), because reading the ADP takes the owner's individual key: `asc.py adp-id`
   finds the iOS version by its version string and reads its ADP ID
   (`GET /v1/appStoreVersions/{id}/alternativeDistributionPackage`), with the key on disk only for that call and the
   call record kept (D-21); then `pal_publish.py process` asks AltStore to process the ADP (`POST /adps`, no token).
   A version Apple has not accepted yet has no ADP (a 404 or `data: null`), and the run stops before anything is
   published. The `Publish` job takes the ADP ID and the version from `ProcessADP` and is otherwise unchanged: no
   key, no environment, the deploy key for `main`. The collaborator no longer shares the ADP ID. Cancelling or
   editing a review submission, the account records (apps, bundle IDs, certificates, profiles, users, keys) and
   version metadata besides What's New stay with the owner by hand (20-COVERAGE.md). Whether the owner's App Manager
   user may read the ADP is first shown by the first real run's call record (quick 261130-epk)."
2. 20-COVERAGE.md:
   - After the line starting "**Written:** 2026-11-30," add the line
     "**Amended:** 2026-11-30, quick 261130-epk (owner decisions): rows 23 and 31 became INTEGRATE."
   - In the group list, replace "- Rows 23–28: App Store Connect surface left to the collaborator" with the two lines
     "- Row 23: reading a version's ADP" and "- Rows 24–28: App Store Connect surface left to the collaborator".
   - Row "| ASC: read a version's ADP (`.../alternativeDistributionPackage`) | OPT-OUT | ... |" becomes
     "| ASC: read a version's ADP (`.../alternativeDistributionPackage`) | INTEGRATE | `asc.py adp-id`, run by
     `publish-pal.yml`'s ProcessADP job with the version (owner decision 2026-11-30, quick 261130-epk); a 404 or
     `data: null` means Apple has not accepted it yet. |" on one line (reason 181 characters).
   - Row "| AltStore: ask AltStore to process an ADP (`POST /adps`) | OPT-OUT | ... |" becomes
     "| AltStore: ask AltStore to process an ADP (`POST /adps`) | INTEGRATE | `pal_publish.py process`, run by
     ProcessADP after the ADP read, with no token (owner decision 2026-11-30, quick 261130-epk); harmless when
     AltStore has processed it (Research §5). |" on one line (reason 179 characters).
   - The capability cells stay exactly as they are.
3. REQUIREMENTS.md:
   - Under DIST-18-03, directly after its "  - *Amended 2026-11-26 (owner decisions):* ..." line, add one line:
     "  - *Amended 2026-11-30 (owner decisions):* `publish-pal.yml` is dispatched with the version, not the ADP ID (the
     `adp_id` input is gone, with no fallback): its first job, in the `app-marketplace` environment, reads the
     version's ADP ID from App Store Connect with the owner's individual key and asks AltStore to process the ADP,
     and its keyless `Publish` job then publishes it as before. A version Apple has not accepted yet stops the run
     before anything is published; the job's App Store Connect calls are in its call record (D-21). Stays Complete
     (quick 261130-epk)."
   - Footer: the line starting "*Last updated: 2026-11-26 — quick 261126-0b9:" becomes "*Previously updated:
     2026-11-26 — quick 261126-0b9:" with the rest unchanged, and directly above it add "*Last updated: 2026-11-30 —
     quick 261130-epk: DIST-18-03 amended (owner decisions): `publish-pal.yml` takes the version and reads the ADP ID
     from App Store Connect itself; it stays Complete.*" (one line each).
   - Leave the `- [x] **DIST-18-03**` line and its traceability row as they are.
4. 20-CONTEXT.md:
   - Directly after the line "    Connect, and publishing takes only the ADP ID (Developer defaults, Notarization CI;
     D-21)." add "  - *Amended 2026-11-30 (owner decisions):* publishing takes the version; the workflow reads the
     version's ADP ID from App Store Connect itself, in the `app-marketplace` environment, and asks AltStore to
     process it (quick 261130-epk)." with four-space continuation lines.
   - Directly after the line "    is deleted." (the end of the Notarization CI block's 2026-11-21 amendment) add
     "  - *Amended 2026-11-30 (owner decisions):* `publish-pal.yml` is dispatched with the version once Apple's
     acceptance email arrives; the `adp_id` input is gone, with no fallback. A first job, `ProcessADP`, runs in the
     `app-marketplace` environment, whose required reviewer is the per-run OK (D-07): `asc.py adp-id` reads the
     version's ADP ID with the owner's individual key, which is on disk only for that call, and
     `pal_publish.py process` asks AltStore to process the ADP (`POST /adps`, harmless when it already has). The
     `Publish` job takes the ADP ID from it and is otherwise as above: no key, no environment, the deploy key for
     `main`. The collaborator no longer shares the ADP ID (quick 261130-epk)." with four-space continuation lines.
Commit (signed, +0800, the four paths staged explicitly): `docs(20): record the ADP lookup from the version`.
  </action>
  <verify>
    <automated>P=.planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele; grep -qF '*Amended 2026-11-30 (owner decisions):* `publish-pal.yml` takes the version' $P/20-08-SUBMISSION.md && grep -qF '**Amended:** 2026-11-30, quick 261130-epk' $P/20-COVERAGE.md && python3 -c 'import pathlib, sys; t = pathlib.Path(sys.argv[1]).read_text(encoding="utf-8"); rows = [l for l in t.splitlines() if l.startswith(("| ASC: read a version", "| AltStore: ask AltStore to process"))]; sys.exit(0 if len(rows) == 2 and all("| INTEGRATE |" in r and "261130-epk" in r for r in rows) else 1)' $P/20-COVERAGE.md && grep -qF '  - *Amended 2026-11-30 (owner decisions):* `publish-pal.yml` is dispatched with the version, not the ADP ID' .planning/REQUIREMENTS.md && grep -q '^\*Last updated: 2026-11-30 — quick 261130-epk:' .planning/REQUIREMENTS.md && grep -q '^\*Previously updated: 2026-11-26 — quick 261126-0b9:' .planning/REQUIREMENTS.md && grep -qF '  - *Amended 2026-11-30 (owner decisions):* publishing takes the version;' $P/20-CONTEXT.md && grep -qF '  - *Amended 2026-11-30 (owner decisions):* `publish-pal.yml` is dispatched with the version once' $P/20-CONTEXT.md && node "$HOME/.claude/gsd-core/bin/gsd-tools.cjs" check api-coverage-verify-pre $P --raw | python3 -c 'import json, sys; r = json.load(sys.stdin); sys.exit(0 if r["passed"] and r["counts"] == {"surface": 35, "integrate": 25, "optout": 10} else 1)'</automated>
    Baselines (HEAD = `f38984edb`): the 20-08 amendment, the coverage Amended line, the two INTEGRATE rows, the REQUIREMENTS amendment and its new footer line, and the 2026-11-26 footer line turned "Previously updated" [HEAD=absent EXPECT==present]; the two 2026-11-30 amendments in 20-CONTEXT.md [HEAD=absent EXPECT==present]; coverage gate counts [HEAD=35/23/12 EXPECT==35/25/10, passed true]; the ticked DIST-18-03 line [HEAD=present EXPECT==present GUARD MUTATION: unticking DIST-18-03 or writing anything but Complete in its traceability row]. Then `git log -1 --format='%G? %aI %cI'` shows `G` and two `+08:00` dates.
  </verify>
  <done>20-08-SUBMISSION.md, REQUIREMENTS.md and 20-CONTEXT.md carry the dated 2026-11-30 amendments; 20-COVERAGE.md has the two rows as INTEGRATE with reasons under 200 characters and the gate passes with 25 integrate and 10 opt-out; DIST-18-03 stays ticked and Complete; one signed +0800 commit.</done>
</task>

</tasks>

<threat_model>
## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| Dispatch input → shell and App Store Connect | The `version` the owner types reaches a `run` script and an API query |
| GitHub environment → runner disk | The owner's individual key (the App Manager user's full access) is written to `$RUNNER_TEMP` |
| App Store Connect → workflow | The ADP ID Apple returns flows into a step output, the next job, a request body and a URL |
| Runner → AltStore | An unauthenticated `POST /adps` and the later `GET /adps/<id>` leave the runner |
| ProcessADP → Publish | The keyless job with the deploy key acts on what the keyed job hands it |

## STRIDE Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-261130-epk-01 | Information disclosure | The owner's individual key in ProcessADP | high | mitigate | Secrets only in `app-marketplace` (required reviewer, one OK per run, D-07); `api-key` writes the .p8 with umask 077 and hands its path only as the step output `key_path`; only "Read the ADP ID" takes it as ASC_KEY_PATH; "Remove the API key" (`teardown`, `if: always()`) runs right after the read, before the artifact upload and the AltStore call; tests pin the order, every step's env and that no step after the removal names the key (Task 1) |
| T-261130-epk-02 | Elevation of privilege | `asc.py` `ALLOWED` | high | mitigate | One new GET entry, matched with `re.fullmatch` and an ID of letters, digits and hyphens; no create, change or delete of an ADP; tests pin the exact 17-entry list and refuse PATCH and DELETE, extra segments and queries on the ADP path (Task 1) |
| T-261130-epk-03 | Tampering | `version` dispatch input | high | mitigate | It reaches the shell only through step env (no `${{` in any `run`), is checked against `^[0-9]+(\.[0-9]+){1,2}$` before the key is written and is never echoed; later steps and Publish use the checked step output; `asc.py`'s argparse `version` type checks it again and `urlencode` quotes it in the query (Task 1) |
| T-261130-epk-04 | Tampering | ADP ID from App Store Connect into `GITHUB_OUTPUT`, the AltStore body, Publish and the `GET /adps/<id>` URL | high | mitigate | `adp-id` prints only an ID that fully matches a bare UUID and otherwise fails without printing or quoting it; "Check the ADP ID" checks it again before AltStore is asked and before Publish can start; `pal_publish.py` keeps its `[A-Za-z0-9-]+` check and `quote(..., safe='')` in the URL (Tasks 1, 2) |
| T-261130-epk-05 | Spoofing | AltStore `POST /adps` (unauthenticated) | medium | mitigate | https to the fixed host `https://api.altstore.io`; `ALTSTORE_API_URL` is refused unless it names a loopback fake, and the workflow never sets it; the body is the ADP ID only, with no token; Publish still checks the fetched ADP's hashes, manifest and the Classic build before it publishes (Tasks 1, 2) |
| T-261130-epk-06 | Repudiation | D-21 call record of ProcessADP | medium | mitigate | `ASC_CALL_RECORD` is set when the key is written; "Upload the call record" runs `if: always()` after the read as `asc-call-record-<version>-publish`; `check_every_call_was_recorded` runs after every adp-id test and the record test covers both adp-id reads (Task 1) |
| T-261130-epk-07 | Elevation of privilege | Publish (deploy key, contents: write) | high | mitigate | `needs: ProcessADP`, no environment, no App Store Connect secret, path or tool, only the two checked outputs and the repository variable; tests pin its env and secrets (Task 1) |
| T-261130-epk-08 | Denial of service | Publishing a version Apple has not accepted | low | mitigate | A 404 or `data: null` fails ProcessADP with the not-accepted message, so Publish never starts; any other refusal names its status (Tasks 1, 2) |
| T-261130-epk-09 | Information disclosure | ADP ID in logs and the step summary | low | accept | An identifier AltStore shows and the 20-08 record already lists; it carries no credential |
| T-261130-epk-SC | Tampering | npm/pip/cargo installs | low | accept | Nothing is installed: the tools use the standard library and `openssl`; the tests use `ruby`, `openssl` and `bash` already on the machine |
</threat_model>

<verification>
- After each task: its `<automated>` command passes and `git log -1 --format='%G? %aI %cI'` shows `G` and two
  `+08:00` dates.
- After Task 3: `python3 -m unittest discover -s actions-tool/tests` passes; `python3 -m unittest discover -s
  Scripts/visual -p 'test_snapshot_gate.py'` passes; `actionlint .github/workflows/publish-pal.yml
  .github/workflows/marketplace-upload.yml` exits 0; the api-coverage gate reports `passed: true`; `git status
  --short` lists nothing this plan touched.
- `git diff f38984edb --stat -- .github/workflows/deploy.yml .github/workflows/deploy-beta.yml` prints nothing, and
  `git diff f38984edb -- .github/workflows/marketplace-upload.yml` changes only header comment lines and the two
  `echo` sentences of Task 1 (f).
</verification>

<success_criteria>
- The owner publishes an accepted AltStore PAL version by dispatching Publish AltStore PAL with the version and
  approving one `app-marketplace` run; nobody shares or pastes the ADP ID.
- A version Apple has not accepted stops the run with a message saying to dispatch again after the acceptance email,
  before anything is published.
- The key exists on the runner only around the one App Store Connect read; Publish never sees it.
- The records and the coverage matrix match the new shape; three signed +0800 commits with subjects of 50 characters
  or fewer.
</success_criteria>

<output>
Create `.planning/quick/261130-epk-find-and-process-the-pal-adp-from-the-ve/261130-epk-SUMMARY.md` when done
</output>
