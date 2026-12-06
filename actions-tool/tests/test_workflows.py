"""The release workflows' shape: the steps a release relies on stay in place (Phase 20 D-03, D-19; REL-18-01),
deploy.yml's AltStore PAL upload job (20-04, amended 2026-11-21; D-07, D-21, D-26) and publish-pal.yml (20-05,
amended 2026-11-21; D-19, D-26).

YAML is read through Ruby's standard library (`ruby -ryaml -rjson`), because PyYAML is not installed on the
machines that run these tests. YAML 1.1 reads the `on:` key as `true`; only the PAL tests read triggers.
"""

import json
import os
import pathlib
import re
import shutil
import subprocess
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
WORKFLOWS = ROOT / ".github" / "workflows"
RUBY = shutil.which("ruby")

# Tag and release operations no workflow may run (D-03): the only tag a release makes is the one
# `softprops/action-gh-release` creates from `tag_name`. The one exception (owner request): deploy.yml's commit
# step moves that tag onto the source update commit afterwards, with exactly this command.
TAG_MOVE = (("deploy.yml", "Commit update AltStore.json and SideStore.json"), 'git tag -f "$RELEASE_VERSION" HEAD')
FORBIDDEN = [
    r"\bgit\s+tag\b",
    r"\bgit\s+push\b[^\n]*--tags\b",
    r"\bgit\s+push\b[^\n]*\s:refs/tags",
    r"\bgit\s+push\b[^\n]*--delete\b",
    r"\bgh\s+release\s+(delete|create|edit)\b",
    r"\bgh\s+api\b[^\n]*git/refs/tags",
]


# The measuring mode of the screenshot runner adjusts the committed heights, so only a local run may select it: the
# words "measure" and "measurement" stay in comments and workflow names, and never set the mode or pass the flag.
MEASURING_MODE = re.compile(r'MODE="?measure|mode=measure|measure-heights')

# The third-party actions the workflows use, each at the major it is pinned to. A new action, or a version bump that
# misses this list, fails here, so a change is a decision and never a side effect.
ALLOWED_ACTIONS = ("actions/checkout@v7", "actions/download-artifact@v8", "actions/upload-artifact@v7",
                   "nick-fields/retry@v4", "peter-evans/create-pull-request@v8", "softprops/action-gh-release@v3")


def selects_the_measuring_mode(text):
    """The non-comment lines of `text` that set the snapshot mode to the measuring mode or pass the runner's flag."""
    return [line for line in text.splitlines() if not line.lstrip().startswith("#") and MEASURING_MODE.search(line)]


def load(path):
    result = subprocess.run([RUBY, "-ryaml", "-rjson", "-e", "puts JSON.dump(YAML.load_file(ARGV[0]))", str(path)],
                            capture_output=True, text=True, check=True)
    return json.loads(result.stdout)


def steps(workflow):
    """The steps of every job of `workflow`, or of one job when given a job."""
    if "jobs" not in workflow:
        return workflow.get("steps", [])
    return [step for job in workflow["jobs"].values() for step in job.get("steps", [])]


def step_named(workflow, name):
    found = [step for step in steps(workflow) if step.get("name") == name]
    if len(found) != 1:
        raise AssertionError(f"expected one step named {name!r}, found {len(found)}")
    return found[0]


def step_index(workflow, name):
    names = [step.get("name") for step in steps(workflow)]
    return names.index(name)


def code(run):
    """The shell lines of a step's `run`, without comment lines, so a comment naming a file is not a use."""
    return "\n".join(line for line in run.splitlines() if not line.strip().startswith("#"))


def expand(text, env):
    """`text` with the workflow-level `env` values put in for `$NAME`, `${NAME}` and `${{ env.NAME }}`."""
    text = re.sub(r"\$\{\{\s*env\.(\w+)\s*\}\}", lambda m: env.get(m.group(1), m.group(0)), text)
    text = re.sub(r"\$\{(\w+)(?:[#%][^}]*)?\}", lambda m: env.get(m.group(1), m.group(0)), text)
    return re.sub(r"\$(\w+)", lambda m: env.get(m.group(1), m.group(0)), text)


@unittest.skipUnless(RUBY, "ruby is not installed")
class DeployWorkflowTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.deploy = load(WORKFLOWS / "deploy.yml")
        cls.release = cls.deploy["jobs"]["Deploy"]
        cls.env = cls.deploy.get("env", {})

    def run_text(self, name):
        return expand(code(step_named(self.release, name).get("run", "")), self.env)

    def test_the_build_number_is_checked_before_the_build(self):
        self.assertLess(step_index(self.release, "Check build number"), step_index(self.release, "Xcode archive"))

    def test_it_is_only_ever_started_by_hand(self):
        # Owner decision: merging a pull request or pushing to main never releases; the release
        # is started by hand on main. Owner decision: nothing is typed in; everything comes from the notes file.
        triggers = self.deploy.get("on", self.deploy.get("true"))
        self.assertEqual(list(triggers), ["workflow_dispatch"])
        self.assertFalse(triggers["workflow_dispatch"])
        text = code((WORKFLOWS / "deploy.yml").read_text(encoding="utf-8"))
        for word in ("push", "pull_request", "schedule", "release", "workflow_run"):
            with self.subTest(trigger=word):
                self.assertNotRegex(text, rf"(?m)^\s*{word}:")
        for word in ("pull_request", "github.event.", "inputs."):
            with self.subTest(word=word):
                self.assertNotIn(word, text)
        self.assertEqual(self.deploy["jobs"]["Deploy"]["if"], "github.event_name == 'workflow_dispatch'")

    def test_a_release_dispatched_off_main_fails_before_it_builds_anything(self):
        guard = step_named(self.release, "Refuse to run off main")
        self.assertEqual(step_index(self.release, "Refuse to run off main"), 0)
        self.assertEqual(guard["env"], {"REF_TYPE": "${{ github.ref_type }}", "REF_NAME": "${{ github.ref_name }}"})
        run = guard["run"]
        self.assertIn('"$REF_TYPE" != "branch"', run)
        self.assertIn('"$REF_NAME" != "main"', run)
        self.assertEqual(run.count("::error::"), 2)
        self.assertEqual(run.count("exit 1"), 2)

    def test_the_release_is_named_by_the_notes_files_title(self):
        self.assertIn('title="$(python3 "./actions-tool/release_notes.py" title "$notes_path")"', self.run_text("Retrieve data"))
        self.assertIn('echo "title=$title"', self.run_text("Retrieve data"))
        release = step_named(self.release, "Release to GitHub")
        self.assertEqual(release["with"]["name"], "${{ steps.retrieve-data.outputs.title }}")
        validate = step_named(self.release, "Validate data")
        self.assertEqual(validate["env"]["RELEASE_TITLE"], "${{ steps.retrieve-data.outputs.title }}")
        self.assertIn('[[ ! -z "$RELEASE_TITLE" ]] || exit 1', validate["run"])

    def test_the_sources_are_pushed_to_main_with_the_deploy_key(self):
        # Main's rule lets only deploy keys past, and GitHub refuses GitHub Actions on that list, so the checkout
        # carries the repository's deploy key and the source commit is pushed with it.
        checkout = step_named(self.release, "Checkout")
        self.assertEqual(checkout["with"], {"ssh-key": "${{ secrets.DEPLOY_KEY }}"})
        self.assertIn("git push origin HEAD", [line.strip() for line in
                                               self.run_text("Commit update AltStore.json and SideStore.json").splitlines()])

    def test_the_release_tag_is_moved_onto_the_source_update_commit(self):
        # Owner request: the tag softprops/action-gh-release creates on main's HEAD ends up on the commit that
        # updates the store sources, which is the commit users' clones and the release page point at.
        step = step_named(self.release, "Commit update AltStore.json and SideStore.json")
        self.assertEqual(step["env"]["RELEASE_VERSION"], "${{ steps.retrieve-data.outputs.version }}")
        lines = [line.strip() for line in self.run_text("Commit update AltStore.json and SideStore.json").splitlines()]
        self.assertEqual(lines[0], "set -euo pipefail")
        push, tag, push_tag = (lines.index(line) for line in (
            "git push origin HEAD", 'git tag -f "$RELEASE_VERSION" HEAD',
            'git push -f origin "refs/tags/$RELEASE_VERSION"'))
        self.assertLess(lines.index('git commit -m "Update AltStore.json and SideStore.json"'), push)
        self.assertLess(push, tag)
        self.assertLess(tag, push_tag)
        run = "\n".join(lines)
        remote = run.index('git ls-remote origin "refs/tags/$RELEASE_VERSION"')
        self.assertGreater(remote, run.index('git push -f origin "refs/tags/$RELEASE_VERSION"'))
        self.assertIn('git rev-parse HEAD', run[remote:])
        verification = run[remote:]
        self.assertIn("::error::", verification)
        self.assertIn("exit 1", verification)

    def test_the_release_step_comment_says_the_tag_is_moved_afterwards(self):
        text = (WORKFLOWS / "deploy.yml").read_text(encoding="utf-8")
        self.assertNotIn("The tag is created on main's HEAD.", text)
        self.assertRegex(text, r"moved onto the source update commit")

    def test_discord_is_posted_with_wait_and_the_message_id_is_logged(self):
        # So a later post can edit the message. The URL gets `wait=true` whether or not the secret has a query.
        run = code(step_named(self.release, "Post release notes")["run"])
        self.assertIn("*\\?*", run)
        self.assertIn('&wait=true', run)
        self.assertIn('?wait=true', run)
        self.assertIn("jq -r .id", run)
        self.assertIn('echo "Discord message id: $', run)
        self.assertIn("--fail-with-body", run[run.index("discord_payload="):])
        curl = run[run.index("curl", run.index("discord_payload=")):]
        self.assertNotIn('"$DISCORD_WEBHOOK"', curl)
        self.assertEqual(curl.count("DISCORD_WEBHOOK"), 0)
        for line in run.splitlines():
            if "echo" in line:
                self.assertNotIn("WEBHOOK", line)
                self.assertNotIn("discord_url", line)

    def test_the_release_job_needs_nothing_and_writes_only_contents(self):
        # The release job waits for no other job and calls no workflow.
        self.assertEqual(list(self.deploy["jobs"]), ["Deploy", "AltStorePAL"])
        job = self.release
        self.assertNotIn("needs", job)
        self.assertNotIn("uses", job)
        self.assertEqual([step.get("name") for step in job["steps"]][:2], ["Refuse to run off main", "Checkout"])
        # Only what the release itself needs.
        self.assertEqual(job["permissions"], {"contents": "write"})
        self.assertLess(step_index(self.release, "Check build number"), step_index(self.release, "Check release notes"))

    def test_the_build_number_check_reads_mains_classic_side_sources(self):
        run = self.run_text("Check build number")
        self.assertIn("actions-tool/check-build-number.sh", run)
        self.assertRegex(run, r"git fetch --no-tags --depth 1 origin main")
        self.assertIn("FETCH_HEAD", run)
        for source in ("AltStore.json", "SideStore.json", "AltStoreBeta.json"):
            with self.subTest(source):
                self.assertIn(f"./{source}", run)
        self.assertIn("CURRENT_PROJECT_VERSION", run)

    def test_the_build_number_check_ignores_the_pal_source(self):
        # The PAL build is versioned by App Store Connect's own rules and checked in its own job.
        self.assertNotIn("AltStorePAL", self.run_text("Check build number"))

    def test_the_release_posts_end_with_the_release_url(self):
        # Owner decision: Telegram and Discord end with the GitHub release link. A release whose notes
        # carry another link (3.0.0 ends with https://ehpanda.app, owner decision) carries it in its notes file.
        self.assertNotIn("WEBSITE_URL", self.env)
        step = step_named(self.release, "Post release notes")
        self.assertEqual(step["env"]["RELEASE_URL"], "${{ steps.release.outputs.url }}")
        run = code(step["run"])
        self.assertIn('telegram "$RELEASE_NOTES_PATH" "$RELEASE_URL"', run)
        self.assertIn('discord "$RELEASE_NOTES_PATH" "$RELEASE_URL"', run)

    def test_the_release_notes_are_checked(self):
        self.assertIn("actions-tool/release_notes.py\" check", self.run_text("Check release notes"))
        self.assertIn("release_notes.py\" check", self.run_text("Retrieve data"))

    def test_the_sources_point_at_the_releases_own_assets(self):
        update = step_named(self.release, "Update AltStore.json and SideStore.json")
        self.assertEqual(update["env"]["RELEASE_ASSETS"], "${{ steps.release.outputs.assets }}")
        run = expand(update["run"], self.env)
        self.assertIn(".browser_download_url", run)
        self.assertIn('curl -sSfIL -o /dev/null "$download_url"', update["run"])

    def test_the_sources_list_the_permissions_of_the_ipa(self):
        # AltStore refuses an install whose IPA asks for permissions the source does not list: both lists come from
        # the build (usage descriptions replace the old ones in the filter; entitlements are read from the app).
        update = step_named(self.release, "Update AltStore.json and SideStore.json")
        run = expand(update["run"], self.env)
        self.assertIn('entitlements="$(bash "./actions-tool/ipa-entitlements.sh" "/tmp/action-builds/Payload/EhPanda.app")"', run)
        self.assertIn('--argjson entitlements "$entitlements"', run)
        self.assertIn('--argjson privacy "$RELEASE_PRIVACY"', run)
        # The one call serves both sources.
        self.assertEqual(run.count("--argjson entitlements"), 1)
        self.assertIn("add_version", run)

    def test_the_sources_keep_their_history(self):
        update = step_named(self.release, "Update AltStore.json and SideStore.json")
        run = expand(update["run"], self.env)
        self.assertIn("--argjson releaseVersions null", run)
        self.assertIn('-f "./actions-tool/altstore-add-version.jq"', run)
        self.assertIn("(.apps[0].versions | length) >= 1", run)

    def test_the_release_step_is_the_only_tag_maker(self):
        release = step_named(self.release, "Release to GitHub")
        self.assertTrue(release["uses"].startswith("softprops/action-gh-release@"))
        self.assertEqual(release["id"], "release")
        self.assertEqual(release["with"]["tag_name"], "${{ steps.retrieve-data.outputs.version }}")


@unittest.skipUnless(RUBY, "ruby is not installed")
class BetaWorkflowTests(unittest.TestCase):
    def test_the_beta_still_checks_its_build_number_before_the_build(self):
        beta = load(WORKFLOWS / "deploy-beta.yml")
        self.assertLess(step_index(beta, "Check build number"), step_index(beta, "Xcode archive"))
        self.assertEqual(beta["jobs"]["Deploy"]["permissions"], {"contents": "write"})
        run = expand(step_named(beta, "Check build number")["run"], beta.get("env", {}))
        self.assertIn("actions-tool/check-build-number.sh", run)
        # The beta's own source is the checkout's ./AltStoreBeta.json, next to main's AltStore.json.
        self.assertRegex(run, r"git fetch --no-tags --depth 1 origin main")
        self.assertIn("./AltStore.json", run)
        self.assertIn('cp "./AltStoreBeta.json"', run)
        self.assertNotIn("altstore-beta branch", run)
        self.assertNotIn("ls-remote", run)

    def test_the_beta_workflow_has_no_orphan_branch_left(self):
        text = (WORKFLOWS / "deploy-beta.yml").read_text(encoding="utf-8")
        for gone in ("BETA_SOURCE_BRANCH", "git worktree", "switch --orphan", "ls-remote", "altstore-beta/altstore-beta.json"):
            with self.subTest(gone):
                self.assertNotIn(gone, text)
        self.assertIn("EhPanda/main/AltStoreBeta.json", text)

    def test_a_beta_dispatched_on_main_fails_before_it_builds_anything(self):
        beta = load(WORKFLOWS / "deploy-beta.yml")
        guard = step_named(beta, "Refuse to run on main")
        self.assertEqual(step_index(beta, "Refuse to run on main"), 0)
        self.assertLess(step_index(beta, "Refuse to run on main"), step_index(beta, "Checkout"))
        self.assertEqual(guard["env"], {"REF_TYPE": "${{ github.ref_type }}", "REF_NAME": "${{ github.ref_name }}"})
        run = guard["run"]
        self.assertIn('"$REF_TYPE" != "branch"', run)
        self.assertIn('"$REF_NAME" == "main"', run)
        self.assertEqual(run.count("::error::"), 2)
        self.assertEqual(run.count("exit 1"), 2)

    def test_the_beta_source_goes_to_the_dispatched_branch_never_to_main(self):
        step, env = self.update_step()
        self.assertEqual(step["env"]["BETA_BRANCH"], "${{ github.ref_name }}")
        run = expand(step["run"], env)
        self.assertIn('git push origin "HEAD:refs/heads/$BETA_BRANCH"', run)
        self.assertIn('git commit -m "Update AltStoreBeta.json"', run)
        self.assertIn('git add -- "./AltStoreBeta.json"', run.replace("${ALTSTORE_BETA_JSON_PATH#./}", "./AltStoreBeta.json"))
        # The only push goes to the dispatched branch, never forced, and nothing pushes main.
        pushes = re.findall(r"git push[^\n]*", run)
        self.assertEqual(len(pushes), 1)
        self.assertNotIn("--force", run)
        self.assertNotIn("refs/heads/main", run)
        # The branch may have moved during the build: every attempt starts from its latest tip, re-derives the
        # source from the tip's file, and the build number is checked against main's AltStore.json and that file.
        self.assertIn("for attempt in", run)
        self.assertIn('git fetch --no-tags --depth 1 origin "refs/heads/$BETA_BRANCH"', run)
        self.assertIn("git reset --quiet --mixed FETCH_HEAD", run)
        self.assertIn('bash "$check_build_number_path" "$build_version" "$release_json" "$beta_json"', run)
        self.assertLess(run.index("git reset --quiet --mixed FETCH_HEAD"), run.index('-f "$filter_path" "$source_json"'))
        self.assertLess(run.index('-f "$filter_path" "$source_json"'), run.index("git push"))

    def test_the_branch_is_checked_out_as_a_branch_and_may_push(self):
        beta = load(WORKFLOWS / "deploy-beta.yml")
        checkout = step_named(beta, "Checkout")
        self.assertTrue(checkout["uses"].startswith("actions/checkout@"))
        # No `ref:` override: a branch ref is checked out as that branch at the commit the run was dispatched for.
        self.assertNotIn("ref", checkout.get("with", {}))
        self.assertEqual(beta["jobs"]["Deploy"]["permissions"], {"contents": "write"})

    @classmethod
    def update_step(cls):
        beta = load(WORKFLOWS / "deploy-beta.yml")
        return step_named(beta, "Update AltStoreBeta.json on the dispatched branch"), beta.get("env", {})

    def test_the_versions_get_every_language_of_the_notes_like_the_regular_release(self):
        # The regular release passes localizedDescriptions from release_notes.py (deploy.yml); a beta version
        # used to carry English only.
        step, env = self.update_step()
        run = expand(step["run"], env)
        self.assertEqual(env["RELEASE_NOTES_TOOL_PATH"], load(WORKFLOWS / "deploy.yml")["env"]["RELEASE_NOTES_TOOL_PATH"])
        self.assertEqual(env["RELEASE_NOTES_DIR"], load(WORKFLOWS / "deploy.yml")["env"]["RELEASE_NOTES_DIR"])
        self.assertIn('notes_path="./ReleaseNotes/$version.md"', run)
        self.assertIn('python3 "./actions-tool/release_notes.py" check "$notes_path"', run)
        self.assertIn('notes="$(python3 "./actions-tool/release_notes.py" english "$notes_path")"', run)
        self.assertIn('localized_notes="$(python3 "./actions-tool/release_notes.py" altstore "$notes_path")"', run)
        self.assertIn('--arg localizedDescription "$notes"', run)
        self.assertIn('--argjson localizedDescriptions "$localized_notes"', run)
        # Without a notes file the beta keeps the release description, in English only.
        self.assertIn("localized_notes=null", run)
        self.assertIn('"${RELEASE_DESCRIPTION:-$RELEASE_TITLE}"', run)

    def test_every_beta_takes_its_metadata_from_the_template_and_only_keeps_the_published_versions(self):
        step, env = self.update_step()
        run = expand(step["run"], env)
        self.assertIn('template_path="$PWD/./actions-tool/altstore-beta.template.json"', run)
        self.assertIn('beta_json="$PWD/./AltStoreBeta.json"', run)
        # The template is the base of every run; the first beta has no published file to take versions from.
        self.assertIn('source_json="$template_path"', run)
        self.assertNotIn('source_json="$beta_json"', run)
        self.assertEqual(len(re.findall(r'-f "\$filter_path" "\$source_json"', run)), 1)

    @unittest.skipUnless(shutil.which("jq"), "jq is not installed")
    def test_a_template_fix_reaches_the_live_source_and_the_published_versions_stay(self):
        step, env = self.update_step()
        run = expand(step["run"], env)
        match = re.search(r"jq --slurpfile published \"\$beta_json\" \\\n\s*'([^']+)' \"\$template_path\"", run)
        self.assertIsNotNone(match, "the step no longer carries the versions over with jq")
        program = match.group(1)
        template = json.loads((ROOT / "actions-tool" / "altstore-beta.template.json").read_text(encoding="utf-8"))
        old_version = {"version": "3.0.0", "buildVersion": "159", "marketingVersion": "3.0.0",
                       "date": "2026-11-11T14:08:57Z", "localizedDescription": "Old.", "downloadURL": "https://example.com/a.ipa",
                       "size": 1, "sha256": "ff", "minOSVersion": "27.0"}
        live = json.loads(json.dumps(template))
        live["subtitle"] = "Stale subtitle"
        live["iconURL"] = "https://example.com/old-icon.png"
        live["apps"][0].update(beta=True, subtitle="Stale", appPermissions={"entitlements": [], "privacy": {}},
                               versions=[old_version])
        with tempfile.TemporaryDirectory() as folder:
            live_path = pathlib.Path(folder) / "live.json"
            template_path = pathlib.Path(folder) / "template.json"
            live_path.write_text(json.dumps(live), encoding="utf-8")
            template_path.write_text(json.dumps(template), encoding="utf-8")
            base = json.loads(subprocess.run(["jq", "--slurpfile", "published", str(live_path), program, str(template_path)],
                                             capture_output=True, text=True, check=True).stdout)
        expected = json.loads(json.dumps(template))
        expected["apps"][0]["versions"] = [old_version]
        self.assertEqual(base, expected)

    def test_the_beta_source_lists_the_permissions_of_the_beta_ipa(self):
        step, env = self.update_step()
        run = expand(step["run"], env)
        self.assertIn('entitlements="$(bash "./actions-tool/ipa-entitlements.sh" "$app_path")"', run)
        self.assertIn('--argjson entitlements "$entitlements"', run)
        self.assertIn('--argjson privacy "$privacy"', run)
        self.assertIn("jq -e 'type == \"array\"'", run.replace("\\\"", "\""))


@unittest.skipUnless(RUBY, "ruby is not installed")
class ReleasesDoNotTestTests(unittest.TestCase):
    """Owner decision: a release neither runs the test suite nor waits for the Test workflow. Tests are test.yml's
    job, on every branch push; a release is built from a commit the owner has already seen pass."""

    # (workflow file, release job) -> that job's permissions
    RELEASES = {("deploy.yml", "Deploy"): {"contents": "write"},
                ("deploy.yml", "AltStorePAL"): {"contents": "read"},
                ("deploy-beta.yml", "Deploy"): {"contents": "write"},
                ("publish-pal.yml", "Publish"): {"contents": "write"}}

    def test_no_release_runs_tests_or_waits_on_them(self):
        for name in sorted({name for name, _ in self.RELEASES}):
            with self.subTest(workflow=name):
                text = (WORKFLOWS / name).read_text(encoding="utf-8")
                body = code(text)
                names = [step.get("name") for step in steps(load(WORKFLOWS / name))]
                for step in ("Run tests", "Require passing tests"):
                    self.assertNotIn(step, names)
                self.assertNotRegex(body, r"xcodebuild\s+(clean\s+)?(build-for-)?test\b")
                self.assertNotIn("-testPlan", body)
                self.assertNotIn("FeatureTests", body)
                for needle in ("require-passing-tests", "test.yml", "workflow_run", "actions/workflows", "TESTED_SHA"):
                    self.assertNotIn(needle, body)
        self.assertFalse((ROOT / "actions-tool" / "require-passing-tests.sh").exists())

    def test_no_release_job_may_read_workflow_runs(self):
        for (name, job_name), permissions in self.RELEASES.items():
            with self.subTest(workflow=name, job=job_name):
                self.assertEqual(load(WORKFLOWS / name)["jobs"][job_name]["permissions"], permissions)

    def test_the_test_workflow_runs_the_feature_tests_on_every_branch_push(self):
        # `xcodebuild clean test -testPlan FeatureTests` on iPhone Air, on the pinned simulator runtime, on every push
        # to a branch.
        document = load(WORKFLOWS / "test.yml")
        run = " ".join(code(step_named(document, "Run tests")["run"]).split())
        self.assertIn("xcodebuild clean test", run)
        self.assertIn("-testPlan FeatureTests", run)
        runtime = json.loads((ROOT / "Scripts/visual/regression-environment.json").read_text())["runtime"]["version"]
        self.assertIn(f"-destination 'platform=iOS Simulator,name=iPhone Air,OS={runtime}'", run)
        # No paths filter. A tag push has no run: moving a release's tag is a push too, and must not start the suite.
        self.assertEqual(document.get("on", document.get("true")),
                         {"push": {"branches": ["**"]}, "workflow_dispatch": None})


@unittest.skipUnless(RUBY, "ruby is not installed")
class TestWorkflowSerialRunTests(unittest.TestCase):
    """test.yml runs the FeatureTests plan on one simulator, with no clones: with two the hosted runner lost a clone and
    the tests it had left failed at 0.000 seconds. Tests run in parallel unless the owner approved a serial run for the
    invocation concerned (AGENTS.md, "Test parallelism"), so the header carries one approval line, `pending` until the
    owner approves."""

    # The approval line, as prepared and once filled in.
    APPROVAL = re.compile(r"# Approval: (pending|the owner approved this on \d{4}-\d{2}-\d{2})")

    @classmethod
    def setUpClass(cls):
        cls.path = WORKFLOWS / "test.yml"
        cls.source = cls.path.read_text(encoding="utf-8")
        cls.text = code(cls.source)
        cls.document = load(cls.path)

    def test_the_tests_run_one_at_a_time_on_the_one_simulator(self):
        run = " ".join(code(step_named(self.document, "Run tests")["run"]).split())
        self.assertEqual(self.text.count("-parallel-testing-enabled"), 1)
        self.assertEqual(run.count("-parallel-testing-enabled NO "), 1)
        self.assertLess(run.index("-parallel-testing-enabled NO"), run.index("-resultBundlePath"))
        # Only that switch: no worker cap, and the plan keeps parallel testing on for every target.
        for flag in ("-parallel-testing-worker-count", "-maximum-parallel-testing-workers",
                     "-disable-concurrent-destination-testing"):
            self.assertNotIn(flag, self.text)
        plan = json.loads((ROOT / "AppPackage/Tests/FeatureTests.xctestplan").read_text(encoding="utf-8"))
        for target in plan["testTargets"]:
            with self.subTest(target=target["target"]["name"]):
                self.assertIs(target["parallelizable"], True)

    def test_the_header_gives_the_reason_and_one_approval_line(self):
        header = self.source[:self.source.index("\non:")]
        self.assertIn("The tests run one at a time on the one simulator (`-parallel-testing-enabled NO`)", header)
        self.assertIn("(AGENTS.md, \"Test parallelism\")", header)
        approvals = [line for line in self.source.splitlines() if "Approval:" in line]
        self.assertEqual(len(approvals), 1)
        self.assertIn(approvals[0] + "\n", header)
        self.assertRegex(approvals[0], rf"^{self.APPROVAL.pattern}$")

    def test_the_approval_line_takes_only_its_two_forms(self):
        for line in ("# Approval: pending", "# Approval: the owner approved this on 2026-12-05"):
            self.assertRegex(line, rf"^{self.APPROVAL.pattern}$")
        for line in ("# Approval: yes", "# Approval: pending.", "# Approval: the owner approved this"):
            self.assertNotRegex(line, rf"^{self.APPROVAL.pattern}$")

    def test_a_long_run_is_stopped_with_time_left_for_the_upload(self):
        job = self.document["jobs"]["Test"]
        self.assertEqual(step_named(job, "Run tests")["timeout-minutes"], 180)
        upload = step_named(job, "Upload test results")
        self.assertEqual(upload["if"], "always()")
        self.assertIn("timeout-minutes", upload)
        self.assertLess(sum(step.get("timeout-minutes", 0) for step in job["steps"]), job["timeout-minutes"])
        # A hosted job runs 6 hours at most; a longer limit would not hold.
        self.assertLessEqual(job["timeout-minutes"], 360)


PAL_SECRETS = ["APP_STORE_CONNECT_KEY_ID", "APP_STORE_CONNECT_ISSUER_ID", "APP_STORE_CONNECT_PRIVATE_KEY", "DISTRIBUTION_CERTIFICATE", "DISTRIBUTION_CERTIFICATE_PASSWORD", "PROVISIONING_PROFILE_APP",
               "PROVISIONING_PROFILE_SHARE_EXTENSION", "APPLE_TEAM_ID"]
PAL_VARIABLES = ["ALTSTORE_PAL_MARKETPLACE_ID", "APP_STORE_CONNECT_KEY_ROLE"]
PAL_UPLOAD_STEPS = [
    "Checkout",
    "Read the version",
    "Write App Store Connect key",
    "Check build number",
    "Install iOS 27 Platform",
    "Show Xcode version",
    "Set up signing",
    "Xcode archive",
    "Verify analytics credentials",
    "Verify marketplace build",
    "Export and upload",
    "Upload the call record",
    "Tear down signing",
]


@unittest.skipUnless(RUBY, "ruby is not installed")
class PalUploadJobTests(unittest.TestCase):
    """deploy.yml's `AltStorePAL` job (20-04, amended 2026-11-21; D-07, D-21, D-26): after the release it archives the
    marketplace build on its own, verifies and uploads it, and stops there (owner decision)."""

    @classmethod
    def setUpClass(cls):
        cls.path = WORKFLOWS / "deploy.yml"
        cls.text = cls.path.read_text(encoding="utf-8")
        cls.deploy = load(cls.path)
        cls.env = cls.deploy.get("env", {})
        cls.job = cls.deploy["jobs"]["AltStorePAL"]

    def run_text(self, name):
        return expand(code(step_named(self.job, name).get("run", "")), {**self.env, **self.job.get("env", {})})

    def test_it_runs_after_a_successful_release_in_the_protected_environment(self):
        self.assertEqual(self.job["needs"], "Deploy")
        self.assertNotIn("if", self.job)
        environment = self.job["environment"]
        name = environment["name"] if isinstance(environment, dict) else environment
        self.assertEqual(name, "pal-notarization")
        self.assertEqual(self.job["permissions"], {"contents": "read"})
        self.assertIn("timeout-minutes", self.job)
        self.assertEqual(self.job["concurrency"], {"group": "pal-upload", "cancel-in-progress": False})

    def test_the_steps_run_in_order(self):
        self.assertEqual([step.get("name") for step in self.job["steps"]], PAL_UPLOAD_STEPS)

    def test_the_checkout_cannot_push(self):
        checkout = step_named(self.job, "Checkout")
        self.assertTrue(checkout["uses"].startswith("actions/checkout@"))
        self.assertIs(checkout["with"]["persist-credentials"], False)

    def test_the_version_is_the_projects(self):
        version = step_named(self.job, "Read the version")
        self.assertEqual(version["id"], "version")
        run = self.run_text("Read the version")
        for needle in ("MARKETING_VERSION", "EhPanda.xcodeproj/project.pbxproj", "ALTSTORE_PAL_MARKETPLACE_ID",
                       'echo "version=', "GITHUB_OUTPUT"):
            with self.subTest(needle=needle):
                self.assertIn(needle, run)
        for name in ("Check build number", "Verify marketplace build", "Export and upload"):
            with self.subTest(step=name):
                self.assertEqual(step_named(self.job, name)["env"]["VERSION"], "${{ steps.version.outputs.version }}")
        self.assertNotIn("inputs.", json.dumps(self.job))

    def test_the_build_number_is_checked_against_the_pal_source_and_app_store_connect(self):
        run = self.run_text("Check build number")
        self.assertRegex(run, r"git fetch --no-tags --depth 1 origin main")
        self.assertIn("FETCH_HEAD", run)
        self.assertIn("./AltStorePAL.json", run)
        self.assertIn("actions-tool/check-build-number.sh", run)
        self.assertIn("actions-tool/asc.py\" check-build", run)
        self.assertIn("CURRENT_PROJECT_VERSION", run)
        # D-26: the PAL build carries the Classic release's build number, so the Classic sources are not compared.
        for source in ("./AltStore.json", "./SideStore.json", "./AltStoreBeta.json"):
            with self.subTest(source=source):
                self.assertNotIn(source, run)

    def test_the_build_number_is_checked_before_the_build(self):
        self.assertLess(step_index(self.job, "Check build number"), step_index(self.job, "Xcode archive"))

    def test_it_archives_the_marketplace_build_on_its_own(self):
        run = self.run_text("Xcode archive")
        self.assertIn("xcodebuild archive", run)
        self.assertIn('-xcconfig "$MARKETPLACE_XCCONFIG"', run)
        self.assertIn('-archivePath "/tmp/action-builds/EhPanda-AltStorePAL.xcarchive"', run)
        self.assertNotIn("CODE_SIGNING_ALLOWED=NO", run)
        self.assertNotIn("Config/Marketplace.xcconfig", run)
        self.assertIn("marketplace-signing.sh\" setup", self.run_text("Set up signing"))
        # Never the Classic archive: not reused, not re-signed.
        self.assertNotEqual(self.job["env"]["PAL_ARCHIVE_PATH"], self.env["ARCHIVE_PATH"])
        for step in self.job["steps"]:
            with self.subTest(step=step.get("name")):
                run = expand(code(step.get("run", "")), {**self.env, **self.job.get("env", {})})
                self.assertNotIn(self.env["ARCHIVE_PATH"], run)
                self.assertNotIn(self.env["PAYLOAD_PATH"], run)
                self.assertFalse(step.get("uses", "").startswith("actions/download-artifact@"))

    def test_nothing_asks_xcode_to_make_signing_records(self):
        # D-07: no automatic signing, so Xcode never creates or downloads a profile, certificate or App ID.
        self.assertNotIn("allowProvisioningUpdates", self.text)
        self.assertNotIn("allowProvisioningUpdates", (ROOT / "actions-tool" / "marketplace-signing.sh").read_text())

    def test_the_marketplace_build_is_verified_before_upload(self):
        run = self.run_text("Verify marketplace build")
        for needle in ("app.ehpanda.store", ".ShareExtension", "CFBundleDisplayName", "EhPanda",
                       "ehpanda-marketplace", "EhPandaURLScheme", "EhPandaDistributionChannel", "altstorePAL",
                       "PrivacyInfo.xcprivacy", "codesign --verify --deep --strict", "Authority=Apple Distribution: ",
                       "CFBundleShortVersionString", "get-task-allow", "check-build-number.sh"):
            with self.subTest(needle=needle):
                self.assertIn(needle, run)
        self.assertLess(step_index(self.job, "Verify marketplace build"), step_index(self.job, "Export and upload"))

    def test_the_upload_uses_the_export_options_and_the_api_key(self):
        run = self.run_text("Export and upload")
        self.assertIn("xcodebuild -exportArchive", run)
        self.assertIn('-exportOptionsPlist "$MARKETPLACE_EXPORT_OPTIONS"', run)
        for flag in ("-authenticationKeyPath", "-authenticationKeyID", "-authenticationKeyIssuerID"):
            with self.subTest(flag=flag):
                self.assertIn(flag, run)

    def test_it_uploads_and_stops(self):
        # Owner decision, 2026-11-21: the collaborator creates the version, attaches the build and submits it. The
        # one call the client still makes is the build-number check before the archive.
        text = "\n".join(self.run_text(step["name"]) for step in self.job["steps"] if "run" in step)
        self.assertEqual(re.findall(r'actions-tool/asc\.py" ([\w-]+)', text), ["check-build"])
        for needle in ("wait-build", "ensure-version", "attach-build", "adp-id", "reviewSubmission",
                       "appStoreVersions", "NOTARIZATION", "pal_publish.py"):
            with self.subTest(needle=needle):
                self.assertNotIn(needle, text)
        names = [step.get("name") for step in self.job["steps"]]
        for name in ("Wait for the build", "Ensure the notarization version", "Attach the build",
                     "Submit for notarization"):
            with self.subTest(step=name):
                self.assertNotIn(name, names)

    def test_the_summary_hands_over_to_the_collaborator(self):
        run = self.run_text("Export and upload")
        for needle in ("GITHUB_STEP_SUMMARY", "collaborator", "Publish AltStore PAL"):
            with self.subTest(needle=needle):
                self.assertIn(needle, run)
        self.assertLess(run.index("xcodebuild -exportArchive"), run.index("GITHUB_STEP_SUMMARY"))
        self.assertEqual(step_named(self.job, "Export and upload")["env"]["BUILD_NUMBER"],
                         "${{ steps.build-number.outputs.build }}")

    def test_the_call_record_is_kept_even_when_a_step_fails(self):
        upload = step_named(self.job, "Upload the call record")
        self.assertTrue(upload["uses"].startswith("actions/upload-artifact@"))
        self.assertEqual(upload["if"], "always()")
        self.assertIn("asc-calls.jsonl", upload["with"]["path"])
        self.assertEqual(upload["with"]["name"], "asc-call-record-${{ steps.version.outputs.version }}-upload")
        self.assertIn("asc-calls.jsonl", self.run_text("Write App Store Connect key"))

    def test_the_signing_material_is_always_removed(self):
        teardown = step_named(self.job, "Tear down signing")
        self.assertEqual(teardown["if"], "always()")
        self.assertIn("marketplace-signing.sh\" teardown", self.run_text("Tear down signing"))
        self.assertEqual(self.job["steps"][-1]["name"], "Tear down signing")

    def test_no_step_stamps_tags_or_releases(self):
        for step in self.job["steps"]:
            run = code(step.get("run", ""))
            with self.subTest(step=step.get("name")):
                self.assertNotIn("package-channel.sh", expand(run, self.env))
                self.assertNotRegex(run, r"\bgit\s+(tag|push)\b")
                self.assertNotRegex(run, r"\bgh\s+release\b")
                self.assertNotIn("action-gh-release", step.get("uses", ""))

    def test_secrets_reach_steps_only_through_env_and_are_never_echoed(self):
        for step in self.job["steps"]:
            run = step.get("run", "")
            with self.subTest(step=step.get("name")):
                self.assertNotIn("secrets.", run)
                self.assertNotRegex(run, r"set -[a-z]*x")
                for name in PAL_SECRETS:
                    self.assertNotRegex(code(run), rf"(echo|printf)[^\n|]*\$\{{?{name}\b(?![^\n]*base64)")
        self.assertNotIn("secrets.", json.dumps(self.job.get("env", {})))

    def test_the_checks_see_no_signing_secret(self):
        for name in ("Read the version", "Install iOS 27 Platform", "Verify analytics credentials"):
            with self.subTest(step=name):
                self.assertNotIn("secrets.", json.dumps(step_named(self.job, name).get("env", {})))

    def test_the_header_lists_every_secret_and_variable(self):
        header = "\n".join(line for line in self.text.splitlines() if line.startswith("#"))
        used = set(re.findall(r"(?:secrets|vars)\.(\w+)", json.dumps(self.job))) - {"GITHUB_TOKEN"}
        for name in set(PAL_SECRETS) | set(PAL_VARIABLES) | used:
            with self.subTest(name=name):
                self.assertIn(name, header)
        self.assertTrue(set(PAL_SECRETS) <= used)
        self.assertTrue(set(PAL_VARIABLES) <= used)
        for needle in ("pal-notarization", "D-07", "D-21", "D-26", "publish-pal.yml"):
            with self.subTest(needle=needle):
                self.assertIn(needle, header)


PUBLISH_STEPS = [
    "Refuse to run off main",
    "Check the ADP ID",
    "Checkout",
    "Modify git config",
    "Fetch the ADP",
    "Publish to AltStore PAL",
]
GOOD_ADP_IDS = ["453ead28-2d2b-49d1-a398-5a06ca29186b", "453EAD28-2D2B-49D1-A398-5A06CA29186B"]
BAD_ADP_IDS = ["", "https://api.altstore.io/adps/453ead28-2d2b-49d1-a398-5a06ca29186b",
               "453ead28-2d2b-49d1-a398-5a06ca29186b\n", " 453ead28-2d2b-49d1-a398-5a06ca29186b",
               "453ead28-2d2b-49d1-a398", "453ead28-2d2b-49d1-a398-5a06ca29186b-",
               "453ead28_2d2b_49d1_a398_5a06ca29186b", "../etc/passwd"]


@unittest.skipUnless(RUBY, "ruby is not installed")
class PublishWorkflowTests(unittest.TestCase):
    """publish-pal.yml (20-05, amended 2026-11-21; D-19, D-26): the ADP ID alone, the unchanged ADP as release assets
    and the PAL source on `main`, pushed with the deploy key, with the permissions from the project's files (owner
    decision, 20-08)."""

    @classmethod
    def setUpClass(cls):
        cls.path = WORKFLOWS / "publish-pal.yml"
        cls.text = cls.path.read_text(encoding="utf-8")
        cls.document = load(cls.path)
        cls.env = cls.document.get("env", {})
        cls.job = cls.document["jobs"]["Publish"]

    def run_text(self, name):
        # The workflow's paths are put in; the job's $ADP_ID and $MARKETPLACE_ID are kept, as the shell sees them.
        return expand(code(step_named(self.job, name).get("run", "")), self.env)

    def test_it_is_dispatched_by_hand_with_the_adp_id_and_dry_run_only(self):
        self.assertEqual(self.document["name"], "Publish AltStore PAL")
        # YAML 1.1 reads the `on` key as true.
        triggers = self.document.get("on", self.document.get("true"))
        self.assertEqual(list(triggers), ["workflow_dispatch"])
        inputs = triggers["workflow_dispatch"]["inputs"]
        self.assertEqual(set(inputs), {"adp_id", "dry_run"})
        self.assertIs(inputs["adp_id"]["required"], True)
        self.assertEqual(inputs["adp_id"]["type"], "string")
        self.assertEqual(inputs["dry_run"]["type"], "boolean")
        self.assertIs(inputs["dry_run"]["default"], True)
        self.assertEqual(list(self.document["jobs"]), ["Publish"])
        for word in ("push:", "pull_request", "schedule:", "release:", "workflow_run", "tags:"):
            with self.subTest(word=word):
                self.assertNotIn(word, code(self.text))

    def test_it_runs_on_main_only(self):
        guard = step_named(self.job, "Refuse to run off main")
        self.assertEqual(step_index(self.job, "Refuse to run off main"), 0)
        self.assertEqual(guard["env"], {"REF_TYPE": "${{ github.ref_type }}", "REF_NAME": "${{ github.ref_name }}"})
        run = guard["run"]
        self.assertIn('"$REF_TYPE" != "branch"', run)
        self.assertIn('"$REF_NAME" != "main"', run)
        self.assertEqual(run.count("::error::"), 2)
        self.assertEqual(run.count("exit 1"), 2)

    def test_the_steps_run_in_order(self):
        self.assertEqual([step.get("name") for step in self.job["steps"]], PUBLISH_STEPS)

    def test_the_adp_id_must_be_a_uuid_before_any_request(self):
        self.assertEqual(step_index(self.job, "Check the ADP ID"), 1)
        self.assertLess(step_index(self.job, "Check the ADP ID"), step_index(self.job, "Checkout"))
        self.assertLess(step_index(self.job, "Check the ADP ID"), step_index(self.job, "Fetch the ADP"))
        self.assertEqual(self.job["env"]["ADP_ID"], "${{ inputs.adp_id }}")
        run = step_named(self.job, "Check the ADP ID")["run"]
        self.assertNotIn("${{", run)
        for value in GOOD_ADP_IDS + BAD_ADP_IDS:
            with self.subTest(adp_id=value):
                result = subprocess.run(["bash", "-c", run], capture_output=True, text=True, timeout=30,
                                        env={"PATH": os.environ.get("PATH", ""), "ADP_ID": value})
                if value in GOOD_ADP_IDS:
                    self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                else:
                    self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
                    self.assertIn("::error::", result.stdout)

    def test_the_push_to_main_uses_the_deploy_key(self):
        # Main's ruleset (pull requests and signed commits, with only the deploy key on its bypass list; checked
        # 2026-11-21) refuses a push with the job's token.
        checkout = step_named(self.job, "Checkout")
        self.assertEqual(checkout["with"], {"ssh-key": "${{ secrets.DEPLOY_KEY }}"})
        tool = (ROOT / "actions-tool" / "pal_publish.py").read_text(encoding="utf-8")
        self.assertIn('"push", "origin", "HEAD:refs/heads/main"', tool)
        self.assertLess(step_index(self.job, "Modify git config"), step_index(self.job, "Publish to AltStore PAL"))

    def test_it_holds_no_app_store_connect_key_and_no_environment(self):
        self.assertNotIn("environment", self.job)
        self.assertNotIn("environment", self.document)
        document = json.dumps(self.document)
        for needle in ("APP_STORE_CONNECT", "asc.py", "pal-notarization", "marketplace-signing", "xcodebuild", "ASC_"):
            with self.subTest(needle=needle):
                self.assertNotIn(needle, document)
        self.assertEqual(set(re.findall(r"(?:secrets|vars)\.(\w+)", code(self.text))),
                         {"DEPLOY_KEY", "ALTSTORE_PAL_MARKETPLACE_ID"})

    def test_the_header_lists_its_secret_and_variable(self):
        header = "\n".join(line for line in self.text.splitlines() if line.startswith("#"))
        for needle in ("DEPLOY_KEY", "ALTSTORE_PAL_MARKETPLACE_ID", "D-19", "D-26"):
            with self.subTest(needle=needle):
                self.assertIn(needle, header)

    def test_the_adp_is_fetched_then_published_from_its_own_manifest(self):
        fetch = self.run_text("Fetch the ADP")
        self.assertIn('actions-tool/pal_publish.py" fetch --adp-id "$ADP_ID"', fetch)
        self.assertIn("--timeout", fetch)
        publish = self.run_text("Publish to AltStore PAL")
        for needle in ('actions-tool/pal_publish.py" publish', '--repo "$GITHUB_REPOSITORY"',
                       '--marketplace-id "$MARKETPLACE_ID"', '--notes-dir "./ReleaseNotes"', "--dry-run"):
            with self.subTest(needle=needle):
                self.assertIn(needle, publish)
        self.assertNotIn("--version", publish)
        self.assertNotIn("--notes ", publish)
        self.assertNotRegex(code(self.text), r'pal_publish\.py"?\s+process')
        self.assertEqual(self.job["env"]["MARKETPLACE_ID"], "${{ vars.ALTSTORE_PAL_MARKETPLACE_ID }}")

    def test_the_permissions_come_from_the_projects_files(self):
        # Owner decision (20-08): the PAL source lists the project's entitlements and usage descriptions, never
        # what signing adds. The files publish reads must be the ones the project builds with, and nothing may add
        # an entitlements file or a usage description outside them.
        publish = self.run_text("Publish to AltStore PAL")
        project = (ROOT / "EhPanda.xcodeproj" / "project.pbxproj").read_text(encoding="utf-8")
        self.assertEqual(set(re.findall(r"--entitlements (\S+)", publish)),
                         set(re.findall(r"(?<![A-Z_])CODE_SIGN_ENTITLEMENTS = ([^;]+);", project)))
        self.assertEqual(set(re.findall(r"--info-plist (\S+)", publish)),
                         set(re.findall(r"(?<![A-Z_])INFOPLIST_FILE = ([^;]+);", project)))
        overriders = sorted((ROOT / "Config").glob("*.xcconfig"))
        overriders.append(ROOT / "actions-tool" / "marketplace-signing.sh")
        for path in [ROOT / "EhPanda.xcodeproj" / "project.pbxproj", *overriders]:
            with self.subTest(path=path.name):
                self.assertNotRegex(path.read_text(encoding="utf-8"), r"INFOPLIST_KEY_\w*UsageDescription")
        for path in overriders:
            with self.subTest(path=path.name):
                self.assertNotIn("CODE_SIGN_ENTITLEMENTS", path.read_text(encoding="utf-8"))

    def test_dry_run_is_passed_through(self):
        step = step_named(self.job, "Publish to AltStore PAL")
        self.assertEqual(step["env"]["DRY_RUN"], "${{ inputs.dry_run }}")
        self.assertRegex(self.run_text("Publish to AltStore PAL"), r'"\$DRY_RUN" (==|!=) "?(true|false)"?')

    def test_gh_gets_the_job_token_only(self):
        step = step_named(self.job, "Publish to AltStore PAL")
        self.assertEqual(step["env"]["GH_TOKEN"], "${{ github.token }}")
        for other in self.job["steps"]:
            if other is not step:
                with self.subTest(step=other.get("name")):
                    self.assertNotIn("GH_TOKEN", json.dumps(other.get("env", {})))

    def test_the_job_never_builds_signs_or_submits(self):
        for step in self.job["steps"]:
            run = code(step.get("run", ""))
            with self.subTest(step=step.get("name")):
                for needle in ("xcodebuild", "marketplace-signing.sh", "asc.py", "package-channel.sh",
                               "check-build-number.sh"):
                    self.assertNotIn(needle, expand(run, self.env))
                self.assertNotRegex(run, r"\bgit\s+(tag|push)\b")
                self.assertNotRegex(run, r"\bgh\s+release\b")
                self.assertNotIn("action-gh-release", step.get("uses", ""))
        self.assertEqual(self.job["permissions"], {"contents": "write"})
        for name in ("DISTRIBUTION_CERTIFICATE", "DISTRIBUTION_CERTIFICATE_PASSWORD", "PROVISIONING_PROFILE_APP",
                     "PROVISIONING_PROFILE_SHARE_EXTENSION", "APPLE_TEAM_ID"):
            with self.subTest(secret=name):
                self.assertNotIn(name, json.dumps(self.job))

    def test_secrets_reach_steps_only_through_env(self):
        for step in self.job["steps"]:
            with self.subTest(step=step.get("name")):
                self.assertNotIn("secrets.", step.get("run", ""))
                self.assertNotRegex(step.get("run", ""), r"set -[a-z]*x")
        self.assertNotIn("secrets.", json.dumps(self.job.get("env", {})))


@unittest.skipUnless(RUBY, "ruby is not installed")
class TagOperationTests(unittest.TestCase):
    def test_no_workflow_runs_a_tag_or_release_command(self):
        paths = sorted(WORKFLOWS.glob("*.yml")) + sorted(WORKFLOWS.glob("*.yaml"))
        self.assertTrue(paths)
        for path in paths:
            for index, step in enumerate(steps(load(path))):
                run = code(step.get("run", ""))
                if (path.name, step.get("name")) == TAG_MOVE[0]:
                    run = "\n".join(line for line in run.splitlines() if line.strip() != TAG_MOVE[1])
                for pattern in FORBIDDEN:
                    with self.subTest(workflow=path.name, step=step.get("name", index), pattern=pattern):
                        self.assertIsNone(re.search(pattern, run))

    def test_only_the_release_action_sets_a_tag_name(self):
        for path in sorted(WORKFLOWS.glob("*.y*ml")):
            for step in steps(load(path)):
                if "tag_name" in step.get("with", {}):
                    with self.subTest(workflow=path.name, step=step.get("name")):
                        self.assertTrue(step["uses"].startswith("softprops/action-gh-release@"))

    def test_the_patterns_catch_what_they_forbid(self):
        for command in ("git tag 3.0.0", "git push origin --tags", "git push origin :refs/tags/3.0.0",
                        "git push --delete origin 3.0.0", "gh release delete 3.0.0", "gh release create 3.0.0",
                        "gh api -X DELETE repos/o/r/git/refs/tags/3.0.0"):
            with self.subTest(command):
                self.assertTrue(any(re.search(pattern, command) for pattern in FORBIDDEN))
        self.assertFalse(any(re.search(pattern, "git push origin HEAD") for pattern in FORBIDDEN))


class ActionPinTests(unittest.TestCase):
    """Owner decision: every action is pinned to its major version tag (`@v8`), never a commit hash."""

    def test_every_action_is_pinned_to_a_major_version(self):
        for path in sorted(WORKFLOWS.glob("*.y*ml")):
            for ref in re.findall(r"(?m)^\s*-?\s*uses:\s*(\S+)", path.read_text(encoding="utf-8")):
                if ref.startswith("./"):
                    continue
                with self.subTest(workflow=path.name, uses=ref):
                    self.assertRegex(ref, r"^[\w.-]+/[\w./-]+@v\d+$")

    def test_only_the_actions_already_in_use(self):
        """Every action a workflow uses is on the list, and every entry of the list is used at that major."""
        used = set()
        for path in sorted(WORKFLOWS.glob("*.y*ml")):
            used.update(
                ref for ref in re.findall(r"(?m)^\s*-?\s*uses:\s*(\S+)", path.read_text(encoding="utf-8"))
                if not ref.startswith("./")
            )
        self.assertTrue(used)
        for ref in sorted(used):
            with self.subTest(used=ref):
                self.assertIn(ref, ALLOWED_ACTIONS)
        used_majors = {}
        for ref in used:
            name, _, major = ref.partition("@")
            used_majors.setdefault(name, set()).add(major)
        for entry in ALLOWED_ACTIONS:
            name, _, major = entry.partition("@")
            with self.subTest(allowed=entry):
                self.assertIn(name, used_majors, "allowed but used by no workflow")
                self.assertEqual(used_majors[name], {major}, "the workflows use another version")


class MeasuringModeTests(unittest.TestCase):
    """No workflow runs the screenshot runner's measuring mode (19-20, T-19-47)."""

    def test_no_workflow_selects_the_measuring_mode(self):
        paths = sorted(WORKFLOWS.glob("*.y*ml"))
        self.assertGreater(len(paths), 5)
        for path in paths:
            with self.subTest(workflow=path.name):
                self.assertEqual(selects_the_measuring_mode(path.read_text(encoding="utf-8")), [])

    def test_the_measuring_mode_check_sees_a_workflow_that_selects_it(self):
        # Mutation guard: the check above must fail for each way a workflow could select the mode.
        for line in ("TEST_RUNNER_EHPANDA_SNAPSHOT_MODE=measure", 'MODE="measure"', "  mode=measure",
                     "Scripts/visual/run-snapshot-local.sh --measure-heights --out x",
                     "env EHPANDA_SNAPSHOT_MODE=measure xcodebuild test"):
            self.assertEqual(selects_the_measuring_mode(f"# comment\n{line}\n"), [line], line)
        self.assertEqual(selects_the_measuring_mode("  # MODE=measure --measure-heights\nMODE=candidate\n"), [])


@unittest.skipUnless(RUBY, "ruby is not installed")
class ScriptTestsTests(unittest.TestCase):
    """lint.yml runs the tests of every script directory on every branch push, found and not listed: a pattern
    list once left 250 tests of Scripts/visual and the 27 of Scripts/live-check running in no workflow."""

    ROOTS = ("Scripts", "actions-tool")

    @classmethod
    def setUpClass(cls):
        cls.lint = load(WORKFLOWS / "lint.yml")

    def test_every_directory_with_tests_is_found_not_listed(self):
        run = code(step_named(self.lint, "Test the scripts")["run"])
        self.assertIn(f"find {' '.join(self.ROOTS)} -name 'test_*.py' -exec dirname {{}} \\; | sort -u", run)
        self.assertIn("python3 -m unittest discover -s \"$directory\" -p 'test_*.py' || failed=1", run)
        self.assertIn('exit "$failed"', run)

    def test_no_test_file_lies_outside_the_roots_the_step_searches(self):
        listed = subprocess.run(["git", "-C", str(ROOT), "ls-files", "test_*.py", "*/test_*.py"],
                                capture_output=True, text=True, check=True).stdout.split()
        self.assertGreater(len(listed), 30)
        for path in listed:
            self.assertIn(path.split("/")[0], self.ROOTS, f"{path} is run by no workflow")

    def test_the_cookie_logging_audit_runs_after_its_own_fixtures(self):
        run = code(step_named(self.lint, "Check that no cookie is logged in the clear")["run"]).split()
        self.assertEqual(run, ["Scripts/Tests/check-cookie-logging-tests.sh", "Scripts/check-cookie-logging.sh"])

    def test_it_runs_on_every_branch_push_like_the_tests(self):
        self.assertEqual(self.lint.get("on", self.lint.get(True, self.lint.get("true"))),
                         {"push": {"branches": ["**"]}, "workflow_dispatch": None})


@unittest.skipUnless(RUBY, "ruby is not installed")
class PinnedToolchainTests(unittest.TestCase):
    """Every workflow that runs on the macOS runner selects the pinned Xcode for its whole run.

    The image's default Xcode is older than the pinned one, so a workflow that selects nothing silently builds with
    another compiler than the one the project is developed with. The set is read from the files: a new workflow on
    that runner is covered the day it is added.
    """

    RUNNER = "xcode-27"

    def macos_workflows(self):
        found = {}
        for path in sorted(WORKFLOWS.glob("*.y*ml")):
            document = load(path)
            if any(job["runs-on"] == self.RUNNER for job in document["jobs"].values()):
                found[path.name] = document
        return found

    def test_each_one_selects_the_pinned_xcode_for_its_whole_run(self):
        toolchain = json.loads((ROOT / "Scripts/visual/regression-environment.json").read_text())["toolchain"]
        version = re.fullmatch(r"Xcode (\S+)\nBuild version \S+", toolchain["xcode"].strip()).group(1)
        expected = f"/Applications/Xcode_{version}.app/Contents/Developer"
        workflows = self.macos_workflows()
        self.assertTrue({"deploy.yml", "deploy-beta.yml", "publish-pal.yml", "test.yml", "lint.yml"} <= set(workflows))
        for name, document in workflows.items():
            with self.subTest(workflow=name):
                self.assertEqual(document.get("env", {}).get("DEVELOPER_DIR"), expected)
                for job_name, job in document["jobs"].items():
                    self.assertNotIn("DEVELOPER_DIR", job.get("env", {}), job_name)

    def test_the_pin_and_the_appshot_pin_agree(self):
        pin = json.loads((ROOT / "Scripts/visual/regression-environment.json").read_text())
        appshot = json.loads((ROOT / "Scripts/visual/appshot-pin.json").read_text())
        self.assertEqual(appshot["toolchain"], pin["toolchain"])
        self.assertEqual(appshot["runtime"], pin["runtime"])
        self.assertIn(f"\"runtime\": \"{pin['runtime']['identifier']}\"", (ROOT / "appshot.json5").read_text())

    def test_a_destination_that_names_a_runtime_names_the_pinned_one(self):
        runtime = json.loads((ROOT / "Scripts/visual/regression-environment.json").read_text())["runtime"]["version"]
        for path in [*sorted(WORKFLOWS.glob("*.y*ml")), ROOT / "Scripts/live-check/run-live-check.sh"]:
            for found in re.findall(r"platform=iOS Simulator[^'\"\s]*,OS=(\d+\.\d+)", path.read_text(encoding="utf-8")):
                with self.subTest(path=path.name):
                    self.assertEqual(found, runtime)


class UITestsWorkflowTests(unittest.TestCase):
    """ui-tests.yml: the UI tests every night and by hand, on the iPhone and the iPad, reporting and blocking
    nothing."""

    @classmethod
    def setUpClass(cls):
        cls.path = WORKFLOWS / "ui-tests.yml"
        cls.document = load(cls.path)
        cls.text = code(cls.path.read_text(encoding="utf-8"))

    def test_it_starts_at_night_by_hand_and_on_its_trial_branch(self):
        triggers = self.document.get("on", self.document.get(True, self.document.get("true")))
        self.assertEqual(set(triggers), {"schedule", "workflow_dispatch", "push"})
        self.assertEqual(len(triggers["schedule"]), 1)
        self.assertRegex(triggers["schedule"][0]["cron"], r"^\d+ \d+ \* \* \*$")
        self.assertEqual(triggers["push"], {"branches": ["ci/ui-tests"]})

    def test_each_device_runs_its_own_plan_and_accounts_for_its_skips(self):
        self.assertEqual(self.document["jobs"]["run"]["strategy"]["matrix"]["include"], [
            {"family": "iphone", "plan": "UITests",
             "accounting": "--elsewhere UITests-iPad.xctestplan --local-only Scripts/ui-tests/local-only.json"},
            {"family": "ipad", "plan": "UITests-iPad", "accounting": "--expect UITests-iPad.xctestplan"},
        ])
        for word in self.document["jobs"]["run"]["strategy"]["matrix"]["include"][0]["accounting"].split():
            if not word.startswith("--"):
                self.assertTrue((ROOT / word).is_file(), word)

    def test_both_plans_are_built_once_and_run_without_building(self):
        build = code(step_named(self.document, "Build for testing")["run"])
        self.assertIn("for plan in UITests UITests-iPad; do", build)
        self.assertIn('-testPlan "$plan"', build)
        run = code(step_named(self.document, "Run the UI tests")["run"])
        self.assertIn("xcodebuild test-without-building", run)
        self.assertIn('-xctestrun "$XCTESTRUN"', run)
        create = code(step_named(self.document, "Create the simulator")["run"])
        self.assertIn('-name "${SCHEME_NAME}_${PLAN}_*.xctestrun"', create)
        # `find` succeeds when it finds nothing, so the step says that the plan's file is missing.
        self.assertIn('[ -n "$xctestrun" ] || {', create)

    def test_every_macos_job_selects_the_pinned_xcode(self):
        # The image's default Xcode moved to 27.1 and every shard of one hosted run recorded drift; the image still
        # carries the pinned Xcode, under /Applications/Xcode_<version>.app.
        toolchain = json.loads((ROOT / "Scripts/visual/regression-environment.json").read_text())["toolchain"]
        version = re.fullmatch(r"Xcode (\S+)\nBuild version \S+", toolchain["xcode"].strip()).group(1)
        self.assertEqual(toolchain["sdkVersion"], version)
        expected = f"/Applications/Xcode_{version}.app/Contents/Developer"
        macos = {name: job for name, job in self.document["jobs"].items() if job["runs-on"] != "ubuntu-latest"}
        self.assertEqual(sorted(macos), ["build", "run"])
        for name, job in macos.items():
            with self.subTest(job=name):
                selected = job.get("env", {}).get("DEVELOPER_DIR", self.document.get("env", {}).get("DEVELOPER_DIR"))
                self.assertEqual(selected, expected)

    def test_the_tests_run_one_at_a_time_as_the_owner_approved(self):
        # Tests run in parallel unless the owner approved a serial run for the invocation concerned (AGENTS.md). The
        # owner approved one simulator at a time for this workflow: two clones left the hosted runner no idle time.
        run = code(step_named(self.document, "Run the UI tests")["run"])
        self.assertEqual(self.text.count("-parallel-testing-enabled"), 1)
        self.assertEqual(run.count("-parallel-testing-enabled NO \\"), 1)
        self.assertLess(run.index("-parallel-testing-enabled NO"), run.index("-resultBundlePath"))
        # The reason and the approval are written where a reader of the workflow starts.
        source = self.path.read_text(encoding="utf-8")
        header = source[:source.index("\non:")]
        self.assertIn("The tests run one at a time on the one simulator (`-parallel-testing-enabled NO`)", header)
        self.assertIn("The owner approved this for this workflow's runs (AGENTS.md, \"Test parallelism\")", header)
        self.assertNotIn("parallel testing stays", source)
        # Only that switch: no worker cap, and the plans keep parallel testing on.
        for flag in ("-parallel-testing-worker-count", "-maximum-parallel-testing-workers",
                     "-disable-concurrent-destination-testing"):
            self.assertNotIn(flag, self.text)
        for plan in ("UITests.xctestplan", "UITests-iPad.xctestplan"):
            for target in json.loads((ROOT / plan).read_text(encoding="utf-8"))["testTargets"]:
                with self.subTest(plan=plan):
                    self.assertIs(target["parallelizable"], True)
        # One simulator makes no clones to wait for before a second attempt.
        self.assertNotIn("clear-clones", self.text)

    def test_a_lost_run_is_made_once_more(self):
        run = code(step_named(self.document, "Run the UI tests")["run"])
        self.assertEqual(run.count("attempt 1 || status=$?"), 1)
        self.assertEqual(run.count("attempt 2 || status=$?"), 1)
        self.assertIn('snapshot_infra.py --status "$status" "$RUNNER_TEMP/ui/xcodebuild-1.log"', run)
        self.assertLess(run.index("snapshot_infra.py --status"), run.index("attempt 2 || status=$?"))

    def test_a_failed_run_gets_one_lifecycle_rerun_and_never_after_a_lost_one(self):
        run = code(step_named(self.document, "Run the UI tests")["run"])
        # The three attempts, in the one place each: the first, the simulator-loss retry, the lifecycle rerun.
        self.assertEqual(re.findall(r"^\s*attempt (\S+)", run, re.MULTILINE), ["1", "2", "rerun"])
        self.assertEqual(run.count('attempt rerun "${only[@]}" || status=$?'), 1)
        # An `elif` of the loss retry's `if`: the two paths cannot both run, so one extra attempt in all.
        loss = run.index('if [ "$status" != 0 ] &&')
        lost = run.index("attempt 2 || status=$?")
        elif_ = run.index('elif [ "$status" != 0 ]; then')
        rerun = run.index('attempt rerun "${only[@]}" || status=$?')
        self.assertLess(loss, lost)
        self.assertLess(lost, elif_)
        self.assertLess(elif_, rerun)
        self.assertEqual(run.count("elif "), 2)
        self.assertEqual(run[lost:elif_].count("attempt "), 1)
        # The helper reads the first attempt's bundle and log, and picks the tests; nothing else is rerun.
        self.assertIn('xcrun xcresulttool get test-results tests --path "$RUNNER_TEMP/ui/attempt-1.xcresult"', run)
        self.assertIn('python3 Scripts/ui-tests/lifecycle_rerun.py --log "$RUNNER_TEMP/ui/xcodebuild-1.log"', run)
        self.assertIn('--selection-out "$RUNNER_TEMP/ui/lifecycle-rerun.json"', run)
        self.assertLess(elif_, run.index("lifecycle_rerun.py"))
        self.assertLess(run.index("lifecycle_rerun.py"), run.index('if [ "$lifecycle" = 0 ]; then'))
        # The simulator is set up again before the rerun, and the first attempt's bundle is named for the report.
        setup = run.index('Scripts/visual/hosted-simulator.sh settings "$UDID"', elif_)
        self.assertLess(run.index('if [ "$lifecycle" = 0 ]; then'), setup)
        self.assertLess(setup, rerun)
        self.assertIn('echo "first=$RUNNER_TEMP/ui/attempt-1.xcresult" >> "$GITHUB_OUTPUT"', run)
        # More than 3 qualifying tests is infra: said, and the job fails with the first attempt's status.
        self.assertIn('elif [ "$lifecycle" = 11 ]; then', run)
        self.assertIn("(infra)", run[run.index('"$lifecycle" = 11'):])
        self.assertLess(run.index('"$lifecycle" = 11'), run.index('kill "$health"'))
        self.assertIn('exit "$status"', run)

    def test_the_rerun_is_one_attempt_of_the_listed_tests_with_its_own_bundle(self):
        run = code(step_named(self.document, "Run the UI tests")["run"])
        # The extra arguments (`-only-testing:` for each selected test) go to the one xcodebuild invocation, which
        # keeps every option of the first: serial, the same allowances, a bundle of its own name.
        self.assertEqual(run.count("xcodebuild test-without-building"), 1)
        self.assertEqual(run.count('"${@:2}"'), 1)
        invocation = run[run.index("xcodebuild test-without-building"):run.index("| tee")]
        self.assertLess(invocation.index("-maximum-test-execution-time-allowance"), invocation.index('"${@:2}"'))
        self.assertLess(invocation.index('"${@:2}"'), invocation.index("-resultBundlePath"))
        self.assertIn('-resultBundlePath "$RUNNER_TEMP/ui/attempt-$1.xcresult"', invocation)
        self.assertIn('log="$RUNNER_TEMP/ui/xcodebuild-$1.log"', run)
        # No repetition flag, and one rerun: the selection is made once, from attempt 1 alone.
        self.assertEqual(run.count("lifecycle_rerun.py"), 1)
        self.assertNotIn("attempt rerun rerun", run)

    def test_a_rerun_that_passes_is_a_warning_and_a_summary_section_and_both_bundles_are_reported(self):
        names = [step.get("name") for step in self.document["jobs"]["run"]["steps"]]
        report = step_named(self.document, "Report")
        self.assertEqual(names.index("Report"), names.index("Stop a cancelled run") + 1)
        self.assertEqual(report["env"]["RESULT"], "${{ steps.tests.outputs.result }}")
        self.assertEqual(report["env"]["FIRST"], "${{ steps.tests.outputs.first }}")
        run = code(report["run"])
        # With a rerun: the first attempt is the account and the rerun's bundle and the selection follow it.
        self.assertIn('xcrun xcresulttool get test-results tests --path "$FIRST" > "$RUNNER_TEMP/ui/tests.json"', run)
        self.assertIn('--path "$RESULT" > "$RUNNER_TEMP/ui/tests-rerun.json"', run)
        self.assertIn('--rerun "$RUNNER_TEMP/ui/tests-rerun.json"', run)
        self.assertIn('--rerun-selection "$RUNNER_TEMP/ui/lifecycle-rerun.json"', run)
        self.assertIn('--annotations "$RUNNER_TEMP/ui/annotations.txt"', run)
        # Without one, the one bundle as before.
        self.assertIn('xcrun xcresulttool get test-results tests --path "$RESULT" > "$RUNNER_TEMP/ui/tests.json"', run)
        # The summary gets the report; the `::warning::` lines go to the log; the job takes the report's status.
        self.assertIn('| tee -a "$GITHUB_STEP_SUMMARY" || status=$?', run)
        self.assertLess(run.index('| tee -a "$GITHUB_STEP_SUMMARY"'),
                        run.index('cat "$RUNNER_TEMP/ui/annotations.txt"'))
        self.assertLess(run.index('cat "$RUNNER_TEMP/ui/annotations.txt"'), run.index('exit "$status"'))
        self.assertIn("set -euo pipefail", run)
        # An empty array is unset to bash 3.2 under `-u`.
        self.assertIn('${rerun[@]+"${rerun[@]}"}', run)

    def test_the_header_states_the_rerun_policy_and_the_exact_class(self):
        source = self.path.read_text(encoding="utf-8")
        header = source[:source.index("\non:")]
        self.assertNotIn("Every test runs once", header)
        self.assertIn("A test runs once, with one exception, which the owner approved for this workflow", header)
        self.assertIn('card answer\n# "Allow one rerun"', header)
        for message in ("`Failed to terminate <bundle id>:<pid>`",
                        "`Application '<bundle id>' does not have a process ID`",
                        "`Failed to activate application '<bundle id> ...' (current state: Running Background)`",
                        "`Failed to launch ...` and `Timed out while launching ...`",
                        "`Test crashed with signal term.`",
                        "`Restarting after unexpected exit,\n#     crash, or test timeout`"):
            with self.subTest(message=message):
                self.assertIn(message, header)
        for never in ("an assertion or probe failure", "an element-wait or query timeout",
                      "`exceeded execution time allowance`", "an app crash"):
            with self.subTest(never=never):
                self.assertIn(never, header)
        self.assertIn("no more than 3", header)
        self.assertIn("passed on its one lifecycle rerun", header)
        self.assertIn("Both result bundles are reported", header)
        self.assertIn("Scripts/ui-tests/lifecycle_rerun.py", header)
        self.assertTrue((ROOT / "Scripts/ui-tests/lifecycle_rerun.py").is_file())
        # Still no xcodebuild repetition: the rerun is the helper's selection, not `-retry-tests-on-failure`.
        for flag in NoTestRetryTests.FLAGS:
            self.assertNotIn(flag, self.text)

    def test_the_helpers_tests_run_with_the_reports(self):
        names = [step.get("name") for step in self.document["jobs"]["build"]["steps"]]
        step = step_named(self.document, "Test the report and the lifecycle rerun")
        self.assertLess(names.index("Test the report and the lifecycle rerun"), names.index("Build for testing"))
        self.assertIn("unittest discover -s Scripts/ui-tests -p 'test_*.py'", step["run"])
        for path in ("lifecycle_rerun.py", "test_lifecycle_rerun.py"):
            self.assertTrue((ROOT / "Scripts/ui-tests" / path).is_file(), path)

    def test_the_report_is_made_after_a_failed_run_too_and_can_fail_the_job(self):
        report = step_named(self.document, "Report")
        self.assertIn("always()", report["if"])
        run = code(report["run"])
        self.assertIn("python3 Scripts/ui-tests/report.py", run)
        # The summary's copy ends the pipeline, and a pipeline's status is its last command's unless told otherwise.
        self.assertLess(run.index("set -euo pipefail"), run.index('| tee -a "$GITHUB_STEP_SUMMARY"'))
        self.assertNotIn("|| true", run)
        self.assertNotIn("continue-on-error", self.text)

    def test_the_app_logs_nothing_into_xcodebuild(self):
        # The app's main thread waited on xcodebuild to read its standard error in every query the hosted runner's
        # tests made: XCTest logs each element it reads, and xcodebuild copies the app's log to that terminal.
        create = code(step_named(self.document, "Create the simulator")["run"])
        self.assertIn('app="TestConfigurations.$c.TestTargets.$t.UITargetAppEnvironmentVariables"', create)
        self.assertIn('plutil -replace "$app.OS_ACTIVITY_DT_MODE" -string NO "$xctestrun"', create)
        self.assertLess(create.index('[ -n "$xctestrun" ]'), create.index("OS_ACTIVITY_DT_MODE"))
        self.assertLess(create.index("OS_ACTIVITY_DT_MODE"), create.index('echo "XCTESTRUN=$xctestrun"'))

    def test_the_job_log_follows_each_test_and_the_runner(self):
        # A cancelled run's log held nothing after the step's start; the file is still written in full.
        run = code(step_named(self.document, "Run the UI tests")["run"])
        self.assertIn('2>&1 | tee "$log" | progress', run)
        # Into a pipe xcodebuild writes in 4 KB blocks: a run logged no test line until its end.
        self.assertIn("NSUnbufferedIO=YES xcodebuild test-without-building", run)
        self.assertIn("status=${PIPESTATUS[0]}", run)
        # One test at a time, xcodebuild prints XCTest's own lines: "Test Suite 'X' started at", "Test Case 'X' passed".
        self.assertIn(""""Test Suite '"*" started at "*|"Test Case '"*" seconds)."*)""", run)
        self.assertIn("memory_pressure -Q", run)
        self.assertIn("sysctl -n vm.swapusage", run)
        # The load average counts the simulators' idle daemons; the processor's idle share is read on its own.
        self.assertIn("top -l 2 -n 0 -s 1", run)
        self.assertIn('"read in $((SECONDS - started)) s"', run)
        # Memory: the compressor's size and its work since the previous line, and SimRenderServer's footprint.
        self.assertIn("vm_stat | awk '/page size of/ {page = $8} /occupied by compressor/ {occupied = $5}", run)
        self.assertIn("/^Compressions:/ {compressions = $2} /^Decompressions:/ {decompressions = $2}", run)
        self.assertIn('"compressor ${occupied}M, compressed +$((now_compressed - compressed)),"', run)
        self.assertIn('"decompressed +$((now_decompressed - decompressed)),"', run)
        self.assertIn("compressed=$now_compressed decompressed=$now_decompressed", run)
        # SimRenderServer's memory is one process's counter from `top`, not a walk of its address space.
        self.assertIn('top -l 1 -pid "$pid" -stats pid,command,mem', run)
        self.assertNotIn("footprint", run)
        self.assertIn('"SimRenderServer ${render},"', run)
        # The baseline is read once before the loop, so the first line counts from the step's start.
        health = run[run.index("health() {"):run.index("health &")]
        self.assertLess(health.index('read -r occupied compressed decompressed <<<"$(compressor)"'),
                        health.index("while :; do"))
        self.assertLess(health.index('"swap used'), health.index('"compressor ${occupied}M'))
        self.assertLess(health.index('"SimRenderServer ${render}'), health.index('"disk free'))
        # Each reading that starts a process is timed on its own, and the line carries the times.
        for name in ("idle", "free", "render", "largest"):
            with self.subTest(timed=name):
                self.assertLess(health.index(f"{name}=$("), health.index(f"{name}_took=$((SECONDS - began))"))
                self.assertIn(f"${{{name}_took}} s", health)
        self.assertLess(run.index("health &"), run.index("attempt 1 || status=$?"))
        self.assertLess(run.index("attempt 2 || status=$?"), run.index('kill "$health"'))
        self.assertLess(run.index('attempt rerun "${only[@]}" || status=$?'), run.index('kill "$health"'))

    def test_a_test_that_hangs_ends_and_the_run_goes_on(self):
        run = code(step_named(self.document, "Run the UI tests")["run"])
        self.assertIn("-test-timeouts-enabled YES", run)
        maximum = int(re.search(r"-maximum-test-execution-time-allowance (\d+)", run).group(1))
        self.assertLessEqual(int(re.search(r"-default-test-execution-time-allowance (\d+)", run).group(1)), maximum)
        # The maximum caps what a test asks for, so it is at least the most any test asks for.
        for path in sorted((ROOT / "EhPandaUITests").rglob("*.swift")):
            for asked in re.findall(r"executionTimeAllowance = (\d+)", path.read_text(encoding="utf-8")):
                with self.subTest(path=path.name):
                    self.assertLessEqual(int(asked), maximum)
        # And every step's own limit leaves the job time to upload what the run left.
        job = self.document["jobs"]["run"]
        self.assertLess(sum(step.get("timeout-minutes", 0) for step in job["steps"]), job["timeout-minutes"])
        # A hosted job runs 6 hours at most; a longer limit would not hold.
        self.assertLessEqual(job["timeout-minutes"], 360)

    def test_a_stopped_run_keeps_its_logs(self):
        upload = step_named(self.document, "Upload the logs and results")
        self.assertEqual(upload["if"], "always()")
        for path in ("xcodebuild-*.log", "runner.log", "simulator-exits.log", "app-route-timing.log", "tests.json", "tests-rerun.json",
                     "attempt-1-tests.json", "lifecycle-rerun.json", "attempt-*.xcresult"):
            self.assertIn("${{ runner.temp }}/ui/" + path, upload["with"]["path"].splitlines())

    def test_the_simulators_app_exit_reports_are_collected_for_the_upload(self):
        # What the simulator logged of each app exit, SpringBoard's "pending exit", "Still waiting on exit context"
        # and "Process exited" and the termination launchd reported, is read while the simulator is booted and
        # uploaded with the other logs. It is diagnostics: a log that cannot be read is a warning.
        names = [step.get("name") for step in self.document["jobs"]["run"]["steps"]]
        collect = step_named(self.document, "Collect the simulator's app-exit reports")
        self.assertEqual(collect["if"], "always()")
        self.assertLess(names.index("Report"), names.index("Collect the simulator's app-exit reports"))
        self.assertLess(names.index("Collect the simulator's app-exit reports"),
                        names.index("Upload the logs and results"))
        run = code(collect["run"])
        self.assertIn('xcrun simctl spawn "$UDID" log show', run)
        for message in ("pending exit", "Process exited", "Still waiting on exit context",
                        "termination reported by launchd"):
            self.assertIn(message, run)
        self.assertIn('>"$RUNNER_TEMP/ui/simulator-exits.log"', run)
        self.assertIn("::warning::", run)
        self.assertNotIn("exit 1", run)

    def test_the_apps_route_timing_is_collected_for_the_upload(self):
        # The app logs one line per stage of a gallery link's route; the simulator's log is the only place they keep
        # their times. Read while the simulator is booted, uploaded with the other logs; diagnostics, so a log that
        # cannot be read is a warning.
        names = [step.get("name") for step in self.document["jobs"]["run"]["steps"]]
        collect = step_named(self.document, "Collect the app's route timing")
        self.assertEqual(collect["if"], "always()")
        self.assertLess(names.index("Report"), names.index("Collect the app's route timing"))
        self.assertLess(names.index("Collect the app's route timing"), names.index("Upload the logs and results"))
        run = code(collect["run"])
        self.assertIn('xcrun simctl spawn "$UDID" log show', run)
        self.assertIn('subsystem == "app.ehpanda.AppFeature" AND category == "ColdRouteTiming"', run)
        self.assertIn('>"$RUNNER_TEMP/ui/app-route-timing.log"', run)
        self.assertIn("::warning::", run)
        self.assertNotIn("exit 1", run)
        # The subsystem and the category are the ones the app logs under.
        source = (ROOT / "AppPackage/Sources/AppFeature/DataFlow/ColdRouteTiming.swift").read_text(encoding="utf-8")
        self.assertIn('Logger(category: "ColdRouteTiming")', source)

    def test_spotlight_is_off_before_the_products_are_unpacked(self):
        # Indexing the products, the simulator's data and the result bundles took processor time from a runner that
        # read 0% idle. Only a "not supported" refusal passes; any other failure of `mdutil` fails the step.
        for name, unpacks in (("build", "Build for testing"), ("run", "Download the test products")):
            with self.subTest(job=name):
                steps_ = self.document["jobs"][name]["steps"]
                names = [step.get("name") for step in steps_]
                off = steps_[names.index("Turn Spotlight indexing off")]
                self.assertLess(names.index("Turn Spotlight indexing off"), names.index(unpacks))
                run = code(off["run"])
                self.assertIn("sudo mdutil -a -i off", run)
                self.assertIn("grep -qi 'not supported'", run)
                self.assertIn("mdutil -a -s", run)
                self.assertNotIn("|| true", run)
                self.assertNotIn("continue-on-error", off)

    def test_a_cancelled_run_closes_its_result_bundle_for_the_report(self):
        # A cancel ended the step's shell only; xcodebuild went on and the uploaded bundle could not be read.
        names = [step.get("name") for step in self.document["jobs"]["run"]["steps"]]
        self.assertEqual(names.index("Stop a cancelled run"), names.index("Run the UI tests") + 1)
        self.assertEqual(names.index("Report"), names.index("Stop a cancelled run") + 1)
        stop = step_named(self.document, "Stop a cancelled run")
        self.assertEqual(stop["if"], "always()")
        self.assertIn("pkill -INT -x xcodebuild || exit 0", code(stop["run"]))
        self.assertIn("while pgrep -x xcodebuild >/dev/null; do sleep 5; done", code(stop["run"]))
        # The report's condition reads the bundle's path, so it is written before xcodebuild starts.
        run = code(step_named(self.document, "Run the UI tests")["run"])
        self.assertLess(run.index('echo "result=$RUNNER_TEMP/ui/attempt-$1.xcresult"'),
                        run.index("xcodebuild test-without-building"))

    def test_it_reads_the_repository_and_nothing_else(self):
        self.assertEqual(self.document["permissions"], {})
        for name, job in self.document["jobs"].items():
            with self.subTest(job=name):
                self.assertEqual(job["permissions"], {"contents": "read"})
        self.assertNotIn("secrets.", self.text)

    def test_no_other_workflow_waits_for_it(self):
        for path in sorted(WORKFLOWS.glob("*.y*ml")):
            if path.name != "ui-tests.yml":
                with self.subTest(workflow=path.name):
                    self.assertNotIn("ui-tests.yml", code(path.read_text(encoding="utf-8")))


@unittest.skipUnless(RUBY, "ruby is not installed")
class DependencyChangesTests(unittest.TestCase):
    """dependencies.yml writes what changed between the lockfiles into its pull request's body
    (actions-tool/dependency_changes.py)."""

    @classmethod
    def setUpClass(cls):
        cls.document = load(WORKFLOWS / "dependencies.yml")
        cls.steps = steps(cls.document)
        cls.describe = step_named(cls.document, "Describe what changed")
        cls.run_lines = code(cls.describe["run"])

    def test_the_body_compares_the_base_lockfile_with_the_resolved_one(self):
        self.assertIn('git show HEAD:AppPackage/Package.resolved > "$RUNNER_TEMP/Package.resolved.before"',
                      self.run_lines)
        self.assertIn('python3 actions-tool/dependency_changes.py --xcode "$(xcodebuild -version)"', self.run_lines)
        self.assertIn('"$RUNNER_TEMP/Package.resolved.before" AppPackage/Package.resolved', self.run_lines)
        self.assertTrue((ROOT / "actions-tool" / "dependency_changes.py").is_file())

    def test_a_tool_that_fails_fails_the_step(self):
        # The body is piped into its file, and a pipeline's status is its last command's unless told otherwise.
        self.assertLess(self.run_lines.index("set -euo pipefail"), self.run_lines.index("| tee"))

    def test_the_body_is_written_outside_the_checkout(self):
        # create-pull-request commits every file it finds in the checkout.
        written = re.findall(r'(?:>|tee) "([^"]+)"', self.run_lines)
        self.assertEqual(len(written), 2)
        for path in written:
            self.assertTrue(path.startswith("$RUNNER_TEMP/"), path)

    def test_the_pull_request_takes_that_body(self):
        create = [step for step in self.steps if step.get("uses", "").startswith("peter-evans/create-pull-request@")]
        self.assertEqual(len(create), 1)
        self.assertEqual(create[0]["with"]["body-path"], "${{ runner.temp }}/dependency-changes.md")
        self.assertNotIn("body", create[0]["with"])
        self.assertIn('| tee "$RUNNER_TEMP/dependency-changes.md"', self.run_lines)
        # Written when, and only when, the pull request is made, and before it.
        self.assertEqual(self.describe["if"], create[0]["if"])
        self.assertLess(self.steps.index(self.describe), self.steps.index(create[0]))


class NoTestRetryTests(unittest.TestCase):
    """No workflow asks xcodebuild to run a test a second time. A test that passes on its retry is a flaky test, and
    the retry hides it: until 2026-11-16 the UI test plans ran a failing test up to three times and the screenshot
    check's policy job twice, and three of that job's four passing runs passed by it. The one rerun there is, the
    ui-tests.yml lifecycle rerun the owner approved, is a second invocation of only the tests whose every failure
    was an app-lifecycle operation (Scripts/ui-tests/lifecycle_rerun.py); it uses none of these flags. The plans'
    side of this is Scripts/ui-tests/test_report.py."""

    FLAGS = ("-retry-tests-on-failure", "-test-iterations", "-run-tests-until-failure", "-test-repetition")

    def test_no_workflow_passes_a_repetition_flag(self):
        paths = sorted(WORKFLOWS.glob("*.y*ml"))
        self.assertGreater(len(paths), 5)
        for path in paths:
            text = code(path.read_text(encoding="utf-8"))
            for flag in self.FLAGS:
                with self.subTest(workflow=path.name, flag=flag):
                    self.assertNotIn(flag, text)

    def test_the_scripts_the_workflows_run_pass_none_either(self):
        scripts = [path for folder in ("Scripts", "actions-tool") for path in sorted((ROOT / folder).rglob("*.sh"))]
        self.assertGreater(len(scripts), 3)
        for path in scripts:
            text = code(path.read_text(encoding="utf-8"))
            for flag in self.FLAGS:
                with self.subTest(script=path.name, flag=flag):
                    self.assertNotIn(flag, text)


if __name__ == "__main__":
    unittest.main()
