"""The release workflows' shape: the steps a release relies on stay in place (Phase 20 D-03, D-19; REL-18-01),
the AltStore PAL upload and submission (20-04, amended 2026-11-21, 2026-11-25 and 2026-11-26: marketplace-upload.yml,
called by deploy.yml after each release with `submit` on, or started by hand; D-07, D-21, D-26) and publish-pal.yml
(20-05, amended 2026-11-21 and 2026-11-30: dispatched with the version, its ProcessADP job reads the ADP ID in
app-marketplace; D-07, D-19, D-21, D-26).

YAML is read through Ruby's standard library (`ruby -ryaml -rjson`), because PyYAML is not installed on the
machines that run these tests. YAML 1.1 reads the `on:` key as `true`; only the PAL tests read triggers.
"""

import json
import os
import pathlib
import plistlib
import re
import shutil
import subprocess
import tempfile
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))

import release_notes

ROOT = pathlib.Path(__file__).resolve().parents[2]

WORKFLOWS = ROOT / ".github" / "workflows"
RUBY = shutil.which("ruby")

# Tag and release operations no workflow may run (D-03, D-27): the only tags are the ones `softprops/action-gh-release`
# creates from `tag_name`, on the commit the run built (`target_commitish: ${{ github.sha }}`), and no step creates,
# moves, deletes or force-pushes a tag. There is no exception.
FORBIDDEN = [
    r"\bgit\s+tag\b",
    r"\bgit\s+push\b[^\n]*--tags\b",
    r"\bgit\s+push\b[^\n]*refs/tags",
    r"\bgit\s+push\b[^\n]*--delete\b",
    r"\bgh\s+release\s+(delete|create|edit)\b",
    r"\bgh\s+api\b[^\n]*refs/tags",
]


# The screenshot check and its gate script are gone and no release workflow calls it or reads
# its `aggregate` check: neither deploy.yml, nor marketplace-upload.yml (its AltStore PAL upload), nor deploy-beta.yml.
RELEASE_WORKFLOWS = ("deploy.yml", "marketplace-upload.yml", "deploy-beta.yml", "mac-release.yml")
GATE_MENTIONS = ("snapshot-gate.yml", "require-snapshot-gate",  # v1-absence-guard
                 "REQUIRE_SNAPSHOT_GATE", "SNAPSHOT_GATE_CHECK", "Require the screenshot check")
# The one job a release job waits for: deploy.yml's announcements, AltStore PAL, and Mac jobs run after the release
# (owner decision, 2026-11-21) and none waits for the others.
RELEASE_NEEDS = {
    ("deploy.yml", "Announce"): "Deploy",
    ("deploy.yml", "AltStorePAL"): "Deploy",
    ("deploy.yml", "Mac"): "Deploy",
    ("mac-release.yml", "PublishMac"): "BuildMac",
}
RELEASE_USES = {
    ("deploy.yml", "AltStorePAL"): "./.github/workflows/marketplace-upload.yml",
    ("deploy.yml", "Mac"): "./.github/workflows/mac-release.yml",
}

# The measuring mode of the screenshot runner adjusts the committed heights, so only a local run may select it: the
# words "measure" and "measurement" stay in comments and workflow names, and never set the mode or pass the flag.
MEASURING_MODE = re.compile(r'MODE="?measure|mode=measure|measure-heights')

# The third-party actions the workflows use, each at its major version. A workflow names the exact release of that
# major that .github/workflows/actions.lock records (`@v7.0.1`), and the lockfile holds its commit. A new action, or a
# major bump that misses this list, fails here, so a change is a decision and never a side effect.
ALLOWED_ACTIONS = ("actions/checkout@v7", "actions/download-artifact@v8", "actions/upload-artifact@v7",
                   "nick-fields/retry@v4", "peter-evans/create-pull-request@v8", "softprops/action-gh-release@v3")


def action_major(ref):
    """`owner/action@v7.0.1` as `owner/action@v7`: the list above names majors, a workflow names a release of one."""
    return re.sub(r"^([^@]+@v\d+)(?:\.\d+){0,2}$", r"\1", ref)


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


def prose(text):
    """`text` as one line: each line without its leading spaces and `#` comment marker, joined by single spaces, so a
    phrase wrapped across comment lines is still found."""
    return " ".join(re.sub(r"^\s*#?\s*", "", line) for line in text.splitlines())


@unittest.skipUnless(RUBY, "ruby is not installed")
class DeployWorkflowTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.deploy = load(WORKFLOWS / "deploy.yml")
        cls.release = cls.deploy["jobs"]["Deploy"]
        cls.announce = cls.deploy["jobs"]["Announce"]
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
        # The only trigger is the dispatch, so no job carries a condition on the event.
        for name, job in self.deploy["jobs"].items():
            with self.subTest(job=name):
                self.assertNotIn("if", job)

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
        self.assertIn('title="$(python3 "./actions-tool/release_notes.py" title "$notes_path")"',
                      self.run_text("Retrieve data"))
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
        commit = self.run_text("Commit update AltStore.json and SideStore.json")
        self.assertIn("git push origin HEAD", [line.strip() for line in commit.splitlines()])

    # D-27: the release's tag is created once, on the commit this run built (the IPA's commit, which the AltStore PAL
    # build shares), and never moved; the source update commit made afterwards is not tagged.
    def test_the_release_is_tagged_once_on_the_built_commit(self):
        self.assertEqual(self.env["RELEASE_TAG_SCRIPT_PATH"], "./actions-tool/release-tag.sh")
        names = [step.get("name") for step in self.release["steps"]]
        for earlier, later in (("Check release notes", "Check the release tag"),
                               ("Check the release tag", "Xcode archive"),
                               ("Release to GitHub", "Check the release tag on the built commit"),
                               ("Check the release tag on the built commit",
                                "Update AltStore.json and SideStore.json")):
            with self.subTest(earlier=earlier, later=later):
                self.assertLess(names.index(earlier), names.index(later))
        self.assertEqual(step_named(self.release, "Check release notes")["run"],
                         'python3 "$RELEASE_NOTES_TOOL_PATH" check')

        check = step_named(self.release, "Check the release tag")
        self.assertEqual(check["id"], "release-tag")
        run = code(check["run"])
        self.assertIn("set -euo pipefail", run)
        self.assertIn("MARKETING_VERSION = [0-9]+\\.[0-9]+\\.[0-9]+;", run)
        self.assertIn("EhPanda.xcodeproj/project.pbxproj", run)
        self.assertIn("::error::", run)
        self.assertIn('bash "$RELEASE_TAG_SCRIPT_PATH" release "$version" "$GITHUB_SHA"', run)
        self.assertIn('echo "version=$version"', run)
        self.assertIn('"$GITHUB_OUTPUT"', run)

        validate = step_named(self.release, "Validate data")
        self.assertEqual(validate["env"]["RELEASE_TAG_VERSION"], "${{ steps.release-tag.outputs.version }}")
        self.assertRegex(validate["run"],
                         r'\[\[ "\$RELEASE_VERSION" == "\$RELEASE_TAG_VERSION" \]\] \|\| \{[^\n]*::error::[^\n]*exit 1')

        release = step_named(self.release, "Release to GitHub")
        self.assertEqual(release["with"]["tag_name"], "${{ steps.retrieve-data.outputs.version }}")
        self.assertEqual(release["with"]["target_commitish"], "${{ github.sha }}")
        self.assertIs(release["with"]["prerelease"], False)
        self.assertEqual(release["with"]["make_latest"], "true")

        verify = step_named(self.release, "Check the release tag on the built commit")
        self.assertEqual(verify["env"], {"RELEASE_VERSION": "${{ steps.retrieve-data.outputs.version }}"})
        self.assertIn('bash "$RELEASE_TAG_SCRIPT_PATH" verify "$RELEASE_VERSION" "$GITHUB_SHA"', code(verify["run"]))

        commit = step_named(self.release, "Commit update AltStore.json and SideStore.json")
        self.assertNotIn("env", commit)
        self.assertEqual([line.strip() for line in code(commit["run"]).splitlines()],
                         ["set -euo pipefail", 'git add "$ALTSTORE_JSON_PATH" "$SIDESTORE_JSON_PATH"',
                          'git commit -m "Update AltStore.json and SideStore.json"', "git push origin HEAD"])
        text = (WORKFLOWS / "deploy.yml").read_text(encoding="utf-8")
        for gone in ("git tag", "git push -f", "--force", "refs/tags", "ls-remote"):
            with self.subTest(gone=gone):
                self.assertNotIn(gone, code(commit["run"]))
        self.assertRegex(prose(text), r"tagged once on the commit this run built and never moved")
        self.assertRegex(prose(text), r"names the commit it was built from, and the source update commit is not tagged")

    def test_no_comment_says_the_tag_is_moved(self):
        text = (WORKFLOWS / "deploy.yml").read_text(encoding="utf-8")
        for phrase in ("moved onto the source update commit", "belongs on the source update commit",
                       "The tag is created on main's HEAD."):
            with self.subTest(phrase=phrase):
                self.assertNotIn(phrase, prose(text))

    def test_discord_is_posted_with_wait_and_the_message_id_is_logged(self):
        # So a later post can edit the message. The URL gets `wait=true` whether or not the secret has a query.
        run = code(step_named(self.announce, "Post release notes")["run"])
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
        # The release job waits for no other job and calls no workflow; the announcements, PAL, and Mac jobs follow it.
        self.assertEqual(list(self.deploy["jobs"]), ["Deploy", "Announce", "AltStorePAL", "Mac"])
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
        step = step_named(self.announce, "Post release notes")
        self.assertEqual(step["env"]["RELEASE_URL"], "${{ needs.Deploy.outputs.release_url }}")
        self.assertEqual(self.release["outputs"]["release_url"], "${{ steps.release.outputs.url }}")
        run = code(step["run"])
        self.assertIn('telegram "$language" "$RELEASE_NOTES_PATH" "$RELEASE_URL"', run)
        self.assertNotIn('telegram "$RELEASE_NOTES_PATH"', run)
        self.assertIn('discord "$RELEASE_NOTES_PATH" "$RELEASE_URL"', run)

    def telegram_loop(self):
        run = code(step_named(self.announce, "Post release notes")["run"])
        match = re.search(r"^for language in (.*); do\n(.*?)^done$", run, re.M | re.S)
        self.assertIsNotNone(match, "the Telegram posts are one loop over the languages")
        return match

    def test_telegram_gets_two_posts_traditional_chinese_first_then_english(self):
        match = self.telegram_loop()
        self.assertEqual(match.group(1).split(), ["zh-Hant", "en"])
        body = match.group(2)
        self.assertEqual(body.count("api.telegram.org"), 1)
        self.assertEqual(body.count("--fail-with-body"), 1)
        self.assertIn('--data-urlencode "text@$telegram_text"', body)
        # Each post has its own file, so the second does not overwrite what the first sent.
        self.assertIn('telegram_text="$BUILDS_PATH/telegram-$language.txt"', body)
        # The step stops on the first failure, and Discord follows both Telegram posts.
        run = step_named(self.announce, "Post release notes")["run"]
        self.assertIn("set -euo pipefail", run)
        self.assertLess(run.index("api.telegram.org"), run.index("\ndone\n"))
        self.assertLess(run.index("\ndone\n"), run.index("discord_url"))
        self.assertNotIn("English, then 繁體中文", run)

    def test_a_failed_first_telegram_post_stops_before_the_second(self):
        # The loop as the step runs it, with a curl that records each post's text and fails on one chosen post.
        match = self.telegram_loop()
        fixture = pathlib.Path(__file__).parent / "fixtures" / "release-notes" / "9.9.9.md"
        tool = pathlib.Path(__file__).resolve().parents[1] / "release_notes.py"
        url = "https://example.com/releases/9.9.9"
        notes = release_notes.parse(fixture.read_text(encoding="utf-8"))
        # (the post that fails, 0 for none; the languages posted; whether the step succeeds)
        for failing, posted, succeeds in [(0, ["zh-Hant", "en"], True), (1, ["zh-Hant"], False),
                                          (2, ["zh-Hant", "en"], False)]:
            with self.subTest(failing_post=failing), tempfile.TemporaryDirectory() as directory:
                directory = pathlib.Path(directory)
                bin_dir = directory / "bin"
                bin_dir.mkdir()
                curl = bin_dir / "curl"
                curl.write_text(
                    '#!/bin/sh\n'
                    'n=$(($(cat "$STUB_DIR/count" 2>/dev/null || echo 0) + 1))\n'
                    'echo "$n" > "$STUB_DIR/count"\n'
                    'for argument in "$@"; do\n'
                    '  case "$argument" in text@*) cat "${argument#text@}" > "$STUB_DIR/post-$n.txt";; esac\n'
                    'done\n'
                    '[ "$n" != "$FAIL_POST" ]\n', encoding="utf-8")
                curl.chmod(0o755)
                script = directory / "step.sh"
                script.write_text("set -euo pipefail\n" + match.group(0) + "\n", encoding="utf-8")
                env = dict(os.environ, PATH=f"{bin_dir}:{os.environ['PATH']}", STUB_DIR=str(directory),
                           FAIL_POST=str(failing), BUILDS_PATH=str(directory), RELEASE_NOTES_TOOL_PATH=str(tool),
                           RELEASE_NOTES_PATH=str(fixture), RELEASE_URL=url, TELEGRAM_BOT_TOKEN="token",
                           TELEGRAM_CHANNEL_ID="channel")
                result = subprocess.run(["bash", str(script)], env=env, capture_output=True, text=True,
                                        encoding="utf-8")
                self.assertEqual(result.returncode == 0, succeeds, result.stderr)
                sent = [path.read_text(encoding="utf-8") for path in sorted(directory.glob("post-*.txt"))]
                self.assertEqual(sent, [release_notes.telegram(notes, language, url) for language in posted])

    def test_a_failed_post_cannot_stop_the_pal_upload(self):
        # The posts are the last thing a release does and nothing depends on them. In the release job a failed post
        # fails `Deploy`, which skips the PAL upload, and a rerun of `Deploy` cannot recover it because the published
        # build number is refused. So the posts live in their own job, and the PAL job waits for the release only.
        for name, job in self.deploy["jobs"].items():
            if name != "Announce":
                with self.subTest(job=name):
                    self.assertNotIn("Post release notes", [step.get("name") for step in job.get("steps", [])])
                    text = json.dumps(job)
                    for word in ("TELEGRAM", "DISCORD", "telegram", "discord"):
                        self.assertNotIn(word, text)
        self.assertEqual(self.announce["needs"], "Deploy")
        self.assertEqual(self.deploy["jobs"]["AltStorePAL"]["needs"], "Deploy")
        self.assertEqual(self.announce["permissions"], {"contents": "read"})
        self.assertEqual([step.get("name") for step in self.announce["steps"]], ["Checkout", "Post release notes"])
        self.assertIs(step_named(self.announce, "Checkout")["with"]["persist-credentials"], False)
        # Each job a post reads is named by `needs`, and every value it reads from the release comes from the outputs.
        step = step_named(self.announce, "Post release notes")
        self.assertEqual(step["env"]["RELEASE_NOTES_PATH"], "${{ needs.Deploy.outputs.notes_path }}")
        self.assertEqual(self.release["outputs"], {"notes_path": "${{ steps.retrieve-data.outputs.notes_path }}",
                                                   "release_url": "${{ steps.release.outputs.url }}",
                                                   "version": "${{ steps.retrieve-data.outputs.version }}"})
        self.assertNotIn("steps.", json.dumps(step))
        # The secrets of the posts reach no other job.
        self.assertEqual(set(re.findall(r"secrets\.(\w+)", json.dumps(self.announce))),
                         {"TELEGRAM_BOT_TOKEN", "TELEGRAM_CHANNEL_ID", "DISCORD_WEBHOOK"})
        # Telegram first, then Discord.
        run = step["run"]
        self.assertLess(run.index("api.telegram.org"), run.index("discord_url"))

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
        self.assertIn('entitlements="$(bash "./actions-tool/ipa-entitlements.sh" '
                      '"/tmp/action-builds/Payload/EhPanda.app")"', run)
        self.assertIn('--argjson entitlements "$target_entitlements"', run)
        self.assertIn('--argjson privacy "$target_privacy"', run)
        # The one helper serves both sources and both platforms.
        self.assertEqual(run.count("--argjson entitlements"), 1)
        self.assertIn("add_version", run)

    def test_the_sources_keep_their_history(self):
        update = step_named(self.release, "Update AltStore.json and SideStore.json")
        run = expand(update["run"], self.env)
        self.assertIn("--argjson releaseVersions null", run)
        self.assertIn('-f "./actions-tool/altstore-add-version.jq"', run)
        self.assertIn('[.apps[] | select(.bundleIdentifier == $bundleIdentifier) | (.versions | length) >= 1] '
                      '| all and length == 1', run)

    def test_the_release_step_is_the_only_tag_maker(self):
        release = step_named(self.release, "Release to GitHub")
        self.assertTrue(release["uses"].startswith("softprops/action-gh-release@"))
        self.assertEqual(release["id"], "release")
        self.assertEqual(release["with"]["tag_name"], "${{ steps.retrieve-data.outputs.version }}")
        self.assertEqual(release["with"]["target_commitish"], "${{ github.sha }}")

    def test_visionos_is_archived_from_the_same_commit_and_verified(self):
        self.assertEqual(self.env["VISION_BUNDLE_ID"], "app.ehpanda.visionos")
        self.assertEqual(self.env["VISION_IPA_PATH"], "/tmp/action-builds/EhPanda-VisionOS.ipa")
        install = step_named(self.release, "Install visionOS 27 Platform")
        self.assertEqual(action_major(install["uses"]), "nick-fields/retry@v4")
        self.assertEqual(install["with"]["command"], "xcodebuild -downloadPlatform visionOS -buildVersion 27.3")

        archive = step_named(self.release, "Xcode archive (visionOS)")
        self.assertEqual(archive["env"], {
            "TELEMETRYDECK_APP_ID": "${{ secrets.TELEMETRYDECK_APP_ID }}",
            "TELEMETRYDECK_SALT": "${{ secrets.TELEMETRYDECK_SALT }}",
            "SENTRY_DSN": "${{ secrets.SENTRY_DSN }}",
            "AIRFEEDBACK_APP_KEY": "${{ secrets.AIRFEEDBACK_APP_KEY }}",
        })
        archive_run = archive["run"]
        self.assertIn("-destination 'generic/platform=visionOS'", archive_run)
        self.assertIn("-archivePath ${{ env.VISION_ARCHIVE_PATH }}", archive_run)
        self.assertIn('PRODUCT_BUNDLE_IDENTIFIER="${{ env.VISION_BUNDLE_ID }}"', archive_run)
        self.assertIn("CODE_SIGNING_ALLOWED=NO", archive_run)

        names = [step.get("name") for step in self.release["steps"]]
        for earlier, later in (
            ("Check build number", "Xcode archive (visionOS)"),
            ("Check the release tag", "Xcode archive (visionOS)"),
            ("Install visionOS 27 Platform", "Xcode archive (visionOS)"),
            ("Xcode archive (visionOS)", "Verify analytics credentials (visionOS)"),
            ("Verify analytics credentials (visionOS)", "Verify crash reporting DSN (visionOS)"),
            ("Verify crash reporting DSN (visionOS)", "Verify AirFeedback App Key (visionOS)"),
            ("Verify AirFeedback App Key (visionOS)", "Upload dSYMs (visionOS)"),
            ("Upload dSYMs (visionOS)", "Keep the visionOS dSYMs"),
            ("Keep the visionOS dSYMs", "Export .ipa files"),
        ):
            self.assertLess(names.index(earlier), names.index(later))

        upload = step_named(self.release, "Upload dSYMs (visionOS)")
        self.assertEqual(code(upload["run"]).strip(), 'bash "$UPLOAD_DSYMS_SCRIPT_PATH" "$VISION_ARCHIVE_PATH"')
        keep = step_named(self.release, "Keep the visionOS dSYMs")
        self.assertEqual(action_major(keep["uses"]), "actions/upload-artifact@v7")
        self.assertEqual(keep["with"], {
            "name": "EhPanda-visionOS-dSYMs",
            "path": "${{ env.VISION_ARCHIVE_PATH }}/dSYMs",
        })

    def test_visionos_ipa_is_thinned_with_xros_packaged_and_attached_to_release(self):
        export_run = expand(code(step_named(self.release, "Export .ipa files")["run"]), self.env)
        self.assertIn('sh "./actions-tool/thin-payload.sh" "$vision_app_path" xros', export_run)
        self.assertIn('bash "./actions-tool/package-channel.sh" "$vision_app_path" altstore '
                      '"/tmp/action-builds/EhPanda-VisionOS.ipa"', export_run)
        for ios_ipa in ("EhPanda-GitHub.ipa", "EhPanda-AltStore.ipa", "EhPanda-SideStore.ipa"):
            self.assertIn(ios_ipa, export_run)

        validate_run = code(step_named(self.release, "Validate data")["run"])
        self.assertIn('[[ "$vision_version" == "$RELEASE_VERSION" ]]', validate_run)
        self.assertIn('[[ "$vision_build_version" == "$RELEASE_BUILD_VERSION" ]]', validate_run)
        self.assertIn('[[ "$vision_bundle_id" == "$VISION_BUNDLE_ID" ]]', validate_run)

        release_files = step_named(self.release, "Release to GitHub")["with"]["files"]
        for var in ("GITHUB_IPA_PATH", "ALTSTORE_IPA_PATH", "SIDESTORE_IPA_PATH", "VISION_IPA_PATH"):
            self.assertIn(f"${{{{ env.{var} }}}}", release_files)

    def test_visionos_updates_altstore_json_second_entry_and_leaves_sidestore_ios_only(self):
        update_run = expand(code(step_named(self.release, "Update AltStore.json and SideStore.json")["run"]), self.env)
        self.assertIn('vision_app_path="/tmp/action-builds/visionOS-Payload/EhPanda.app"', update_run)
        self.assertIn('vision_entitlements="$(bash "./actions-tool/ipa-entitlements.sh" "$vision_app_path")"',
                      update_run)
        self.assertIn('add_version "./AltStore.json" "./AltStore.json" "/tmp/action-builds/EhPanda-AltStore.ipa" '
                      '"$localized_notes"', update_run)
        self.assertIn('add_version "./AltStore.json" "./AltStore.json" "/tmp/action-builds/EhPanda-VisionOS.ipa" '
                      '"$localized_notes"', update_run)
        self.assertIn('"$vision_bundle_id" "$vision_min_os_version" "$vision_privacy" "$vision_entitlements"',
                      update_run)
        self.assertEqual(update_run.count("EhPanda-SideStore.ipa"), 1)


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

    def test_the_beta_source_is_pushed_with_the_deploy_key(self):
        # Develop's rule lets only admins and deploy keys past (owner decision, 2026-11-26), so the checkout carries
        # the repository's deploy key and AltStoreBeta.json is pushed with it, to the dispatched branch only.
        beta = load(WORKFLOWS / "deploy-beta.yml")
        self.assertEqual(step_named(beta, "Checkout")["with"], {"ssh-key": "${{ secrets.DEPLOY_KEY }}"})
        self.assertLess(step_index(beta, "Refuse to run on main"), step_index(beta, "Checkout"))
        run = step_named(beta, "Update AltStoreBeta.json on the dispatched branch")["run"]
        self.assertIn('git push origin "HEAD:refs/heads/$BETA_BRANCH"', run)

    def test_the_beta_workflow_has_no_orphan_branch_left(self):
        text = (WORKFLOWS / "deploy-beta.yml").read_text(encoding="utf-8")
        for gone in ("BETA_SOURCE_BRANCH", "git worktree", "switch --orphan", "ls-remote",
                     "altstore-beta/altstore-beta.json"):
            with self.subTest(gone):
                self.assertNotIn(gone, text)
        self.assertIn("EhPanda/main/AltStoreBeta.json", text)

    # D-27: a beta is released under its own tag x.y.z-beta.<n>, on the commit this run built, and never under the
    # plain version, which is the regular release's tag.
    def test_the_beta_tag_is_chosen_before_the_build_from_the_projects_one_version(self):
        beta = load(WORKFLOWS / "deploy-beta.yml")
        self.assertEqual(beta["env"]["RELEASE_TAG_SCRIPT_PATH"], "./actions-tool/release-tag.sh")
        self.assertLess(step_index(beta, "Check build number"), step_index(beta, "Choose the beta tag"))
        self.assertLess(step_index(beta, "Choose the beta tag"), step_index(beta, "Xcode archive"))
        step = step_named(beta, "Choose the beta tag")
        self.assertEqual(step["id"], "beta-tag")
        run = code(step["run"])
        self.assertIn("set -euo pipefail", run)
        self.assertIn("MARKETING_VERSION = [0-9]+\\.[0-9]+\\.[0-9]+;", run)
        self.assertIn("EhPanda.xcodeproj/project.pbxproj", run)
        self.assertIn("::error::", run)
        self.assertIn('bash "$RELEASE_TAG_SCRIPT_PATH" beta "$version" "$GITHUB_SHA"', run)
        self.assertIn('echo "version=$version"', run)
        self.assertIn('echo "tag=$tag"', run)
        self.assertIn('"$GITHUB_OUTPUT"', run)

    def test_the_tag_version_must_be_the_built_version(self):
        beta = load(WORKFLOWS / "deploy-beta.yml")
        validate = step_named(beta, "Validate data")
        self.assertEqual(validate["env"]["BETA_TAG_VERSION"], "${{ steps.beta-tag.outputs.version }}")
        self.assertEqual(validate["env"]["RELEASE_VERSION"], "${{ steps.retrieve-data.outputs.version }}")
        run = validate["run"]
        self.assertRegex(run,
                         r'\[\[ "\$RELEASE_VERSION" == "\$BETA_TAG_VERSION" \]\] \|\| \{[^\n]*::error::[^\n]*exit 1')

    def test_a_beta_is_released_under_its_own_tag_on_the_built_commit(self):
        beta = load(WORKFLOWS / "deploy-beta.yml")
        release = step_named(beta, "Release to GitHub")
        self.assertEqual(release["with"]["tag_name"], "${{ steps.beta-tag.outputs.tag }}")
        self.assertIs(release["with"]["prerelease"], True)
        self.assertEqual(release["with"]["target_commitish"], "${{ github.sha }}")
        text = (WORKFLOWS / "deploy-beta.yml").read_text(encoding="utf-8")
        self.assertNotIn("tag_name: ${{ steps.retrieve-data.outputs.version }}", text)
        self.assertRegex(prose(text), r"Each beta has its own tag x\.y\.z-beta\.<n>, created once on the commit "
                                      r"this run built and never moved")

    def test_the_beta_tag_is_checked_after_the_release_and_before_the_source_is_written(self):
        beta = load(WORKFLOWS / "deploy-beta.yml")
        self.assertLess(step_index(beta, "Release to GitHub"), step_index(beta, "Check the beta tag"))
        self.assertLess(step_index(beta, "Check the beta tag"),
                        step_index(beta, "Update AltStoreBeta.json on the dispatched branch"))
        step = step_named(beta, "Check the beta tag")
        self.assertEqual(step["env"], {"BETA_TAG": "${{ steps.beta-tag.outputs.tag }}"})
        self.assertIn('bash "$RELEASE_TAG_SCRIPT_PATH" verify "$BETA_TAG" "$GITHUB_SHA"', code(step["run"]))

    def test_the_tag_suffix_never_reaches_altstore(self):
        beta = load(WORKFLOWS / "deploy-beta.yml")
        step = step_named(beta, "Update AltStoreBeta.json on the dispatched branch")
        run = code(step["run"])
        self.assertIn('version="$(plutil -extract CFBundleShortVersionString raw -o - "$app_info_plist")"', run)
        self.assertIn('--arg version "$version"', run)
        self.assertIn('--arg marketingVersion "$version"', run)
        self.assertIn('select(.name == "EhPanda-Beta.ipa") | .browser_download_url', run)
        self.assertEqual(step["env"]["RELEASE_ASSETS"], "${{ steps.release.outputs.assets }}")
        self.assertNotIn("-beta.", run)
        self.assertNotIn("beta-tag", run)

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
        self.assertIn('git add -- "./AltStoreBeta.json"',
                      run.replace("${ALTSTORE_BETA_JSON_PATH#./}", "./AltStoreBeta.json"))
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
        self.assertLess(run.index("git reset --quiet --mixed FETCH_HEAD"),
                        run.index('-f "$filter_path" "$source_json"'))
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
        self.assertEqual(env["RELEASE_NOTES_TOOL_PATH"],
                         load(WORKFLOWS / "deploy.yml")["env"]["RELEASE_NOTES_TOOL_PATH"])
        self.assertEqual(env["RELEASE_NOTES_DIR"], load(WORKFLOWS / "deploy.yml")["env"]["RELEASE_NOTES_DIR"])
        self.assertIn('notes_path="./ReleaseNotes/$version.md"', run)
        self.assertIn('python3 "./actions-tool/release_notes.py" check "$notes_path"', run)
        self.assertIn('notes="$(python3 "./actions-tool/release_notes.py" english "$notes_path")"', run)
        self.assertIn('localized_notes="$(python3 "./actions-tool/release_notes.py" altstore "$notes_path")"', run)
        self.assertIn('--arg localizedDescription "$notes"', run)
        self.assertIn('--argjson localizedDescriptions "$localized_notes"', run)
        # Without a notes file the beta keeps the release description, in English only, as plain paragraphs like
        # the notes: release_notes.py refuses bullets and drops none of the text.
        self.assertIn("localized_notes=null", run)
        self.assertIn('notes="$(printf \'%s\' "$RELEASE_DESCRIPTION" | python3 "./actions-tool/release_notes.py" '
                      'description altstore)"', run)
        self.assertIn('notes="$RELEASE_TITLE"', run)

    def test_the_description_is_checked_before_the_build_and_bulleted_only_on_github(self):
        beta = load(WORKFLOWS / "deploy-beta.yml")
        self.assertLess(step_index(beta, "Check the release description"), step_index(beta, "Xcode archive"))
        check = step_named(beta, "Check the release description")
        self.assertEqual(check["env"], {"RELEASE_DESCRIPTION": "${{ inputs.releaseDescription }}"})
        self.assertIn('description altstore > /dev/null', check["run"])
        body = step_named(beta, "Write the release body")
        self.assertLess(step_index(beta, "Write the release body"), step_index(beta, "Release to GitHub"))
        self.assertIn('description github > "$body_path"', body["run"])
        release = step_named(beta, "Release to GitHub")["with"]
        self.assertEqual(release["body_path"], "${{ env.BETA_RELEASE_BODY_PATH }}")
        self.assertNotIn("body", release)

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
            command = ["jq", "--slurpfile", "published", str(live_path), program, str(template_path)]
            base = json.loads(subprocess.run(command, capture_output=True, text=True, check=True).stdout)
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
                ("deploy.yml", "Announce"): {"contents": "read"},
                ("deploy.yml", "AltStorePAL"): {"contents": "read"},
                ("deploy.yml", "Mac"): {"contents": "write"},
                ("marketplace-upload.yml", "AltStorePAL"): {"contents": "read"},
                ("mac-release.yml", "BuildMac"): {"contents": "read"},
                ("mac-release.yml", "PublishMac"): {"contents": "write"},
                ("deploy-beta.yml", "Deploy"): {"contents": "write"},
                ("publish-pal.yml", "ProcessADP"): {"contents": "read"},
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
class FeatureTestRerunTests(unittest.TestCase):
    """test.yml's one rerun of a test whose runner never started (Scripts/ui-tests/lifecycle_rerun.py, class
    runner-start): only that class of failure, once, on the first attempt's build products, with its own bundle."""

    HELPER = "Scripts/ui-tests/lifecycle_rerun.py"
    MESSAGES = ("The test runner hung before establishing connection.",
                "The test runner exited with code <n> before establishing connection.",
                "Failed to establish communication with the test runner")

    def setUp(self):
        self.text = (WORKFLOWS / "test.yml").read_text(encoding="utf-8")
        self.document = load(WORKFLOWS / "test.yml")
        self.run = step_named(self.document, "Run tests")["run"]
        self.body = code(self.run)

    def test_the_header_states_the_policy(self):
        header = prose(self.text.split("\non:", 1)[0])
        for phrase in ("one rerun of a test that failed because its test runner never started",
                       "which the owner approved for this workflow",
                       "no `-retry-tests-on-failure` and no `-test-iterations`",
                       "only when EVERY failure message it has is one of these, each matched whole",
                       "the `runner-start` class of Scripts/ui-tests/lifecycle_rerun.py",
                       "no more than 3 do (more than 3 is an environment that broke, reported as infra, and the job "
                       "fails)",
                       "`test-without-building`", "its own result bundle", "is a `::warning::` and a section of the "
                       "job summary", "fails the job. Both result bundles are uploaded",
                       "lost communication with the server is not covered"):
            self.assertIn(phrase, header)
        for message in self.MESSAGES:
            self.assertIn(f"`{message}`", header)

    def test_the_header_lists_the_messages_the_helper_matches(self):
        sys.path.insert(0, str(ROOT / "Scripts" / "ui-tests"))
        try:
            import lifecycle_rerun
        finally:
            sys.path.remove(str(ROOT / "Scripts" / "ui-tests"))
        patterns = lifecycle_rerun.RUNNER_START.messages
        self.assertEqual(len(patterns), len(self.MESSAGES))
        for message in self.MESSAGES:
            with self.subTest(message=message):
                self.assertTrue(any(pattern.fullmatch(message.replace("<n>", "1")) for pattern in patterns))

    def test_no_blanket_retry_or_worker_cap_is_passed(self):
        # The one switch there is, `-parallel-testing-enabled NO`, is the owner-approved serial run
        # (TestWorkflowSerialRunTests); it sits in the options both attempts share.
        for flag in ("-retry-tests-on-failure", "-test-iterations", "-run-tests-until-failure",
                     "-parallel-testing-worker-count", "-maximum-concurrent-test"):
            with self.subTest(flag=flag):
                self.assertNotIn(flag, self.body)

    def test_the_rerun_rules_are_tested_before_the_build(self):
        step = step_named(self.document, "Test the rerun rules")
        self.assertEqual(step["run"], "python3 -m unittest discover -s Scripts/ui-tests -p 'test_*rerun.py'")
        self.assertLess(step_index(self.document, "Test the rerun rules"), step_index(self.document, "Run tests"))
        self.assertTrue(list((ROOT / "Scripts" / "ui-tests").glob("test_*rerun.py")))

    def test_the_first_attempt_builds_into_the_derived_data_the_rerun_tests_without_building(self):
        self.assertEqual(len(re.findall(r"\bxcodebuild\s", self.body)), 2)
        self.assertEqual(len(re.findall(r"\bxcodebuild clean test\b", self.body)), 1)
        self.assertEqual(len(re.findall(r"\bxcodebuild test-without-building\b", self.body)), 1)
        common = re.search(r"common=\((.*?)\n\s*\)", self.body, re.S).group(1)
        self.assertIn("-testPlan FeatureTests", " ".join(common.split()))
        runtime = json.loads((ROOT / "Scripts/visual/regression-environment.json").read_text())["runtime"]["version"]
        self.assertIn(f"-destination 'platform=iOS Simulator,name=iPhone Air,OS={runtime}'", " ".join(common.split()))
        # Both attempts run one at a time, the first on the build the second reuses.
        self.assertEqual(" ".join(common.split()).count("-parallel-testing-enabled NO "), 1)
        self.assertIn('-derivedDataPath "$derived"', common)
        for command in ("xcodebuild clean test", "xcodebuild test-without-building"):
            line = next(each for each in self.body.splitlines() if command in each)
            self.assertIn('"${common[@]}"', line)
        self.assertIn('xcodebuild test-without-building "${common[@]}" "${only[@]}" -resultBundlePath "$rerun"',
                      " ".join(self.body.split()))
        self.assertIn('xcodebuild clean test "${common[@]}" -resultBundlePath "$first"', " ".join(self.body.split()))
        self.assertIn('first="$RUNNER_TEMP/FeatureTests.xcresult"', self.body)
        self.assertIn('rerun="$RUNNER_TEMP/FeatureTests-rerun.xcresult"', self.body)

    def test_the_rerun_is_made_only_after_a_failure_and_only_for_the_helpers_selection(self):
        body = " ".join(self.body.split())
        self.assertIn('if [ "$status" != 0 ]; then', body)
        self.assertLess(body.index('if [ "$status" != 0 ]; then'), body.index("xcodebuild test-without-building"))
        # Both helper calls name the one class; the rerun's tests are what the helper printed, nothing else.
        calls = re.findall(r"python3 " + re.escape(self.HELPER) + r" ([^|]*)", body)
        self.assertEqual(len(calls), 2)
        for call in calls:
            self.assertTrue(call.startswith("--class runner-start "), call)
        self.assertIn("--selection-out", calls[0])
        self.assertIn('--check-rerun "$selection"', calls[1])
        self.assertIn('done <<<"$selected"', body)
        self.assertNotIn("-only-testing:", body)

    def test_a_pass_needs_the_rerun_to_exit_zero_and_every_selected_test_to_have_passed(self):
        body = " ".join(self.body.split())
        self.assertIn('if [ "$rerun_status" = 0 ] && [ "$checked" = 0 ]; then', body)
        passing = body.split('if [ "$rerun_status" = 0 ] && [ "$checked" = 0 ]; then', 1)[1].split("else", 1)[0]
        self.assertIn("::warning::Passed on its one runner-start rerun", passing)
        self.assertIn("status=0", passing)
        failing = body.split('if [ "$rerun_status" = 0 ] && [ "$checked" = 0 ]; then', 1)[1].split("else", 1)[1]
        self.assertIn("::error::", failing.split("fi", 1)[0])
        self.assertNotIn("status=0", failing.split("elif", 1)[0])
        self.assertIn("tee -a \"$GITHUB_STEP_SUMMARY\"", body)
        self.assertEqual(step_named(self.document, "Run tests").get("shell"), "bash")

    def test_no_rerun_is_made_for_infra_or_when_nothing_is_selected(self):
        body = " ".join(self.body.split())
        self.assertIn('elif [ "$decision" = 11 ]; then', body)
        infra = body.split('elif [ "$decision" = 11 ]; then', 1)[1]
        self.assertIn("::error::More than 3 tests failed because their test runner never started", infra)
        self.assertNotIn("xcodebuild", infra)
        self.assertTrue(body.rstrip().endswith('exit "$status"'))
        self.assertEqual(len(re.findall(r"\bsleep\b|\bwhile true\b", body)), 0)

    def test_both_result_bundles_are_uploaded_under_their_own_artifacts(self):
        first = step_named(self.document, "Upload test results")
        self.assertEqual(first["with"], {"name": "feature-test-results",
                                         "path": "${{ runner.temp }}/FeatureTests.xcresult",
                                         "if-no-files-found": "ignore"})
        second = step_named(self.document, "Upload rerun test results")
        self.assertEqual(second["with"]["name"], "feature-test-rerun-results")
        self.assertIn("${{ runner.temp }}/FeatureTests-rerun.xcresult", second["with"]["path"].split("\n"))
        self.assertEqual(second["with"]["if-no-files-found"], "ignore")
        for step in (first, second):
            self.assertEqual(step["if"], "always()")
            self.assertTrue(step["uses"].startswith("actions/upload-artifact@"))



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


PAL_SECRETS = ["APP_STORE_CONNECT_KEY_ID", "APP_STORE_CONNECT_PRIVATE_KEY", "DISTRIBUTION_CERTIFICATE",
               "DISTRIBUTION_CERTIFICATE_PASSWORD", "PROVISIONING_PROFILE_APP", "PROVISIONING_PROFILE_SHARE_EXTENSION",
               "APPLE_TEAM_ID"]
PAL_VARIABLES = ["ALTSTORE_PAL_MARKETPLACE_ID"]
# The repository secrets the archive and the dSYM upload read. deploy.yml passes these and PAL_SECRETS by name, and no
# other secret.
PAL_REPOSITORY_SECRETS = ["TELEMETRYDECK_APP_ID", "TELEMETRYDECK_SALT", "SENTRY_DSN", "SENTRY_AUTH_TOKEN",
                          "AIRFEEDBACK_APP_KEY"]
PAL_UPLOAD_STEPS = [
    "Checkout",
    "Check the reuse request",
    "Read the version",
    "Check the release notes",
    "Write the key for the build number check",
    "Check build number",
    "Remove the key before the build",
    "Install iOS 27 Platform",
    "Show Xcode version",
    "Set up signing",
    "Xcode archive",
    "Verify analytics credentials",
    "Verify crash reporting DSN",
    "Verify AirFeedback App Key",
    "Verify marketplace build",
    "Upload dSYMs",
    "Keep the dSYMs",
    "Export .ipa file",
    "Tear down signing",
    "Write the key for the upload",
    "Upload to App Store Connect",
    "Wait for the build",
    "Ensure the notarization version",
    "Fill What's New",
    "Attach the build",
    "Submit for notarization",
    "Upload the call record",
    "Remove the API key",
]
# The steps after the signing teardown that run only with `submit` on (owner decisions, 2026-11-26).
PAL_SUBMIT_STEPS = ["Wait for the build", "Ensure the notarization version", "Fill What's New",
                    "Attach the build", "Submit for notarization"]
# The check before the build that runs only with `submit` on.
PAL_SUBMIT_CHECKS = ["Check the release notes"]
# The steps that only build, verify, sign and upload the .ipa: a reuse run (`build` set) skips them (owner decision,
# 2026-11-30). Tearing down the signing is one of them, and still always runs for a run that builds.
PAL_BUILD_ONLY_STEPS = ["Install iOS 27 Platform", "Show Xcode version", "Set up signing", "Xcode archive",
                        "Verify analytics credentials", "Verify crash reporting DSN", "Verify AirFeedback App Key",
                        "Verify marketplace build", "Upload dSYMs", "Keep the dSYMs", "Export .ipa file",
                        "Upload to App Store Connect"]
PAL_SKIPPED_FOR_REUSE = "${{ inputs.build == '' }}"
PAL_ALWAYS_STEPS = ["Remove the key before the build", "Tear down signing", "Upload the call record",
                    "Remove the API key"]
# The steps that write the API key, and the steps that make an App Store Connect call (each takes the key's path from
# the writing step's output into its own `env:`).
PAL_KEY_WRITES = {"Write the key for the build number check": "check-key", "Write the key for the upload": "upload-key"}
PAL_CALL_STEPS = {"Check build number": "check-key", "Upload to App Store Connect": "upload-key",
                  "Wait for the build": "upload-key", "Ensure the notarization version": "upload-key",
                  "Fill What's New": "upload-key", "Attach the build": "upload-key",
                  "Submit for notarization": "upload-key"}
# What no step after the signing teardown may name.
PAL_SIGNING_NAMES = ["DISTRIBUTION_CERTIFICATE", "DISTRIBUTION_CERTIFICATE_PASSWORD", "PROVISIONING_PROFILE_APP",
                     "PROVISIONING_PROFILE_SHARE_EXTENSION", "APPLE_TEAM_ID", "APP_STORE_CONNECT_PRIVATE_KEY",
                     "MARKETPLACE_KEYCHAIN", "MARKETPLACE_XCCONFIG", "MARKETPLACE_EXPORT_OPTIONS"]
PAL_SUBMIT_INPUT = {"description": "Submit the uploaded build for notarization", "required": False,
                    "type": "boolean", "default": False}
# The hand dispatch's own input (owner decision, 2026-11-30): a build already in App Store Connect to submit again.
PAL_BUILD_INPUT = {"description": "Reuse this build number of the project's version, already uploaded to App Store "
                                  "Connect: build and upload nothing, and submit it (needs submit)",
                   "required": False, "type": "string", "default": ""}


@unittest.skipUnless(RUBY, "ruby is not installed")
class PalUploadJobTests(unittest.TestCase):
    """marketplace-upload.yml's `AltStorePAL` job (20-04, amended 2026-11-21, 2026-11-25 and 2026-11-26; D-07, D-21,
    D-26): it archives the marketplace build on its own, verifies it, exports the .ipa and uploads it through the Build
    Upload API with the owner's individual key, and with `submit` on submits it for notarization in the same job
    (owner decisions, 2026-11-26). deploy.yml calls it after each release with `submit`
    on; a hand dispatch submits only when asked."""

    @classmethod
    def setUpClass(cls):
        cls.path = WORKFLOWS / "marketplace-upload.yml"
        cls.text = cls.path.read_text(encoding="utf-8")
        cls.upload = load(cls.path)
        cls.env = cls.upload.get("env", {})
        cls.job = cls.upload["jobs"]["AltStorePAL"]
        cls.deploy = load(WORKFLOWS / "deploy.yml")
        cls.deploy_env = cls.deploy.get("env", {})

    def run_text(self, name):
        return expand(code(step_named(self.job, name).get("run", "")), {**self.env, **self.job.get("env", {})})

    def test_it_is_the_only_job_and_is_called_by_deploy_or_started_by_hand(self):
        self.assertEqual(list(self.upload["jobs"]), ["AltStorePAL"])
        triggers = self.upload.get("on", self.upload.get("true"))
        # The version and build number come from the checked-out project; the input is `submit`, off unless set
        # (owner decisions, 2026-11-26), and for a hand dispatch only, `build` (owner decision, 2026-11-30). No push
        # starts it, and deploy.yml's call has no `build`.
        self.assertEqual(triggers, {
            "workflow_call": {"inputs": {"submit": PAL_SUBMIT_INPUT},
                              "secrets": {name: {"required": False}
                                          for name in PAL_SECRETS + PAL_REPOSITORY_SECRETS}},
            "workflow_dispatch": {"inputs": {"submit": PAL_SUBMIT_INPUT, "build": PAL_BUILD_INPUT}}})
        text = code(self.text)
        for word in ("push", "pull_request", "schedule", "release", "workflow_run"):
            with self.subTest(trigger=word):
                self.assertNotRegex(text, rf"(?m)^\s*{word}:")

    def test_deploy_calls_it_after_a_successful_release_to_submit(self):
        self.assertEqual(self.deploy["jobs"]["AltStorePAL"], {
            "needs": "Deploy",
            "permissions": {"contents": "read"},
            "uses": "./.github/workflows/marketplace-upload.yml",
            "with": {"submit": True},
            # By name: the deploy key and the announcement secrets stay in deploy.yml. An environment secret reaches a
            # called workflow only when the caller passes it, so PAL_SECRETS are passed too.
            "secrets": {name: f"${{{{ secrets.{name} }}}}" for name in PAL_SECRETS + PAL_REPOSITORY_SECRETS},
        })

    def test_it_runs_in_the_protected_environment(self):
        self.assertNotIn("needs", self.job)
        self.assertNotIn("if", self.job)
        environment = self.job["environment"]
        name = environment["name"] if isinstance(environment, dict) else environment
        self.assertEqual(name, "app-marketplace")
        self.assertEqual(self.job["permissions"], {"contents": "read"})
        self.assertEqual(self.job["timeout-minutes"], 240)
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
        for name in ("Check build number", "Verify marketplace build", "Upload to App Store Connect",
                     "Wait for the build",
                     "Ensure the notarization version", "Submit for notarization", "Check the release notes",
                     "Fill What's New"):
            with self.subTest(step=name):
                self.assertEqual(step_named(self.job, name)["env"]["VERSION"], "${{ steps.version.outputs.version }}")
        self.assertEqual(set(re.findall(r"inputs\.(\w+)", json.dumps(self.job))), {"submit", "build"})
        self.assertNotIn("github.event.", json.dumps(self.job))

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
        self.assertNotEqual(self.job["env"]["PAL_ARCHIVE_PATH"], self.deploy_env["ARCHIVE_PATH"])
        for step in self.job["steps"]:
            with self.subTest(step=step.get("name")):
                run = expand(code(step.get("run", "")), {**self.env, **self.job.get("env", {})})
                self.assertNotIn(self.deploy_env["ARCHIVE_PATH"], run)
                self.assertNotIn(self.deploy_env["PAYLOAD_PATH"], run)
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
        self.assertLess(step_index(self.job, "Verify marketplace build"), step_index(self.job, "Export .ipa file"))

    def test_the_export_only_signs_and_writes_the_ipa(self):
        self.assertNotIn("env", step_named(self.job, "Export .ipa file"))
        run = self.run_text("Export .ipa file")
        for needle in ("xcodebuild -exportArchive", '-archivePath "/tmp/action-builds/EhPanda-AltStorePAL.xcarchive"',
                       '-exportOptionsPlist "$MARKETPLACE_EXPORT_OPTIONS"',
                       '-exportPath "/tmp/action-builds/EhPanda-AltStorePAL-export"',
                       '[[ -f "/tmp/action-builds/EhPanda-AltStorePAL-export/EhPanda.ipa" ]]'):
            with self.subTest(needle=needle):
                self.assertIn(needle, run)
        for word in ("-authentication", "altool"):
            with self.subTest(word=word):
                self.assertNotIn(word, run)
        with open(ROOT / "actions-tool" / "ExportOptions-marketplace.plist", "rb") as handle:
            options = plistlib.load(handle)
        self.assertEqual(options, {"destination": "export", "manageAppVersionAndBuildNumber": False,
                                   "method": "app-store-connect", "provisioningProfiles": {},
                                   "signingCertificate": "Apple Distribution", "signingStyle": "manual",
                                   "teamID": "", "uploadSymbols": True})

    def test_the_upload_goes_through_the_build_upload_api_with_the_key(self):
        upload = step_named(self.job, "Upload to App Store Connect")
        self.assertEqual(upload["if"], PAL_SKIPPED_FOR_REUSE)
        self.assertEqual(upload["env"], {
            "APP_STORE_CONNECT_KEY_ID": "${{ secrets.APP_STORE_CONNECT_KEY_ID }}",
            "ASC_KEY_PATH": "${{ steps.upload-key.outputs.key_path }}",
            "VERSION": "${{ steps.version.outputs.version }}",
            "BUILD_NUMBER": "${{ steps.build-number.outputs.build }}",
            "SUBMIT": "${{ inputs.submit }}",
        })
        self.assertIn('upload_id="$(python3 "$ASC_TOOL_PATH" upload --app "$ASC_APP_ID" --version "$VERSION" '
                      '--build "$BUILD_NUMBER" --ipa "$PAL_EXPORT_PATH/$SCHEME_NAME.ipa" --timeout ',
                      code(upload["run"]))
        self.assertEqual(expand("$PAL_EXPORT_PATH/$SCHEME_NAME.ipa", {**self.env, **self.job["env"]}),
                         "/tmp/action-builds/EhPanda-AltStorePAL-export/EhPanda.ipa")
        self.assertEqual(step_index(self.job, "Write the key for the upload"),
                         step_index(self.job, "Tear down signing") + 1)
        self.assertEqual(step_index(self.job, "Upload to App Store Connect"),
                         step_index(self.job, "Write the key for the upload") + 1)
        run = self.run_text("Upload to App Store Connect")
        for word in ("xcodebuild", "altool", "-authentication"):
            with self.subTest(word=word):
                self.assertNotIn(word, run)

    def test_only_the_submission_steps_wait_for_submit(self):
        for step in self.job["steps"]:
            name = step.get("name")
            with self.subTest(step=name):
                if name in PAL_SUBMIT_CHECKS + PAL_SUBMIT_STEPS:
                    self.assertEqual(step.get("if"), "inputs.submit")
                elif name == "Check the reuse request":
                    self.assertEqual(step.get("if"), "${{ inputs.build != '' }}")
                elif name in PAL_BUILD_ONLY_STEPS:
                    self.assertEqual(step.get("if"), PAL_SKIPPED_FOR_REUSE)
                elif name == "Tear down signing":
                    self.assertEqual(step.get("if"), "${{ always() && inputs.build == '' }}")
                elif name in PAL_ALWAYS_STEPS:
                    self.assertEqual(step.get("if"), "always()")
                else:
                    self.assertNotIn("if", step)

    def test_a_reuse_run_submits_an_uploaded_build_and_builds_nothing(self):
        # Owner decision, 2026-11-30: `build` names a build already in App Store Connect; the run builds and uploads
        # nothing, and submits it. Every step that exists only to produce and upload the .ipa is skipped, and every
        # step the submission needs still runs.
        for step in self.job["steps"]:
            name = step.get("name")
            with self.subTest(step=name):
                condition = str(step.get("if", ""))
                if "xcodebuild" in json.dumps(step) or "signing.sh\" setup" in json.dumps(step) or name in (
                        "Keep the dSYMs", "Upload dSYMs", "Upload to App Store Connect"):
                    self.assertIn("inputs.build ==", condition)
                if name in ("Checkout", "Read the version", "Check the release notes", "Check build number",
                            "Write the key for the build number check", "Write the key for the upload",
                            "Wait for the build", "Ensure the notarization version", "Fill What's New",
                            "Attach the build", "Submit for notarization", "Upload the call record",
                            "Remove the API key"):
                    self.assertNotIn("inputs.build ==", condition)
        check = step_named(self.job, "Check the reuse request")
        self.assertEqual(check["env"], {"BUILD_INPUT": "${{ inputs.build }}", "SUBMIT": "${{ inputs.submit }}"})
        run = self.run_text("Check the reuse request")
        for needle in ('"$SUBMIT" == "true"', "^[0-9]+$", "::error::", "GITHUB_STEP_SUMMARY", "uploaded nothing"):
            with self.subTest(needle=needle):
                self.assertIn(needle, run)
        self.assertLess(run.index('"$SUBMIT" == "true"'), run.index("GITHUB_STEP_SUMMARY"))
        self.assertLess(step_index(self.job, "Check the reuse request"), step_index(self.job, "Read the version"))
        # The build number step passes the input on without checking it, and the later steps read it from there.
        number = step_named(self.job, "Check build number")
        self.assertEqual(number["env"]["BUILD_INPUT"], "${{ inputs.build }}")
        run = self.run_text("Check build number")
        self.assertIn('if [[ -n "$BUILD_INPUT" ]]; then\n  echo "build=$BUILD_INPUT" >> "$GITHUB_OUTPUT"\n  exit 0\n'
                      "fi", run)
        self.assertLess(run.index('exit 0'), run.index("check-build"))
        self.assertLess(run.index('exit 0'), run.index("git fetch"))

    def test_the_client_calls_are_the_check_the_upload_then_the_submission(self):
        text = "\n".join(self.run_text(step["name"]) for step in self.job["steps"] if "run" in step)
        self.assertEqual(re.findall(r'actions-tool/asc\.py" ([\w-]+)', text),
                         ["check-build", "upload", "wait-build", "ensure-version", "whats-new", "attach-build",
                          "submit"])
        for needle in ("adp-id", "pal_publish.py"):
            with self.subTest(needle=needle):
                self.assertNotIn(needle, text)

    def test_the_signing_material_is_gone_before_the_upload(self):
        teardown = step_index(self.job, "Tear down signing")
        self.assertEqual(teardown, step_index(self.job, "Export .ipa file") + 1)
        self.assertEqual(code(step_named(self.job, "Tear down signing")["run"]).strip(),
                         'bash "$SIGNING_SCRIPT_PATH" teardown')
        self.assertLess(teardown, step_index(self.job, "Upload to App Store Connect"))
        for name in PAL_SUBMIT_STEPS:
            self.assertLess(teardown, step_index(self.job, name))
        for step in self.job["steps"][teardown + 1:]:
            with self.subTest(step=step.get("name")):
                # Only the step that writes the key again holds the .p8; no step holds the signing material.
                allowed_names = {"APP_STORE_CONNECT_PRIVATE_KEY"} if step.get("name") in PAL_KEY_WRITES else set()
                for secret in set(PAL_SIGNING_NAMES) - allowed_names:
                    self.assertNotIn(secret, json.dumps(step))
                secret_names = {name for name, value in step.get("env", {}).items() if "secrets." in str(value)}
                self.assertLessEqual(secret_names, {"APP_STORE_CONNECT_KEY_ID"} | allowed_names)
                self.assertNotIn("xcodebuild", expand(code(step.get("run", "")),
                                                      {**self.env, **self.job.get("env", {})}))

    def test_the_submission_waits_for_the_build_and_chains_its_ids(self):
        wait = step_named(self.job, "Wait for the build")
        self.assertEqual(wait["id"], "wait-build")
        self.assertEqual(wait["env"]["BUILD_NUMBER"], "${{ steps.build-number.outputs.build }}")
        run = code(wait["run"])
        self.assertIn('wait-build --app "$ASC_APP_ID" --version "$VERSION" --build "$BUILD_NUMBER" --timeout ', run)
        self.assertIn('echo "build_id=', run)
        # The wait leaves two hours for the build and upload.
        timeout = int(re.search(r"--timeout (\d+)", run).group(1))
        self.assertLessEqual(timeout, (self.job["timeout-minutes"] - 120) * 60)
        # The upload's wait and the build's wait together leave an hour for the build and the export.
        upload_run = code(step_named(self.job, "Upload to App Store Connect")["run"])
        upload_timeout = int(re.search(r"--timeout (\d+)", upload_run).group(1))
        self.assertLessEqual(upload_timeout + timeout, (self.job["timeout-minutes"] - 60) * 60)
        ensure = step_named(self.job, "Ensure the notarization version")
        self.assertEqual(ensure["id"], "ensure-version")
        self.assertIn('ensure-version --app "$ASC_APP_ID" --version "$VERSION"', code(ensure["run"]))
        self.assertIn('echo "version_id=', code(ensure["run"]))
        attach = step_named(self.job, "Attach the build")
        self.assertEqual(attach["env"]["VERSION_ID"], "${{ steps.ensure-version.outputs.version_id }}")
        self.assertEqual(attach["env"]["BUILD_ID"], "${{ steps.wait-build.outputs.build_id }}")
        self.assertIn('attach-build --version-id "$VERSION_ID" --build-id "$BUILD_ID"', code(attach["run"]))
        submit = step_named(self.job, "Submit for notarization")
        self.assertEqual(submit["env"]["VERSION_ID"], "${{ steps.ensure-version.outputs.version_id }}")
        for needle in ('submit --app "$ASC_APP_ID" --version-id "$VERSION_ID"', "GITHUB_STEP_SUMMARY",
                       "Publish AltStore PAL"):
            with self.subTest(needle=needle):
                self.assertIn(needle, code(submit["run"]))
        for name in PAL_SUBMIT_STEPS:
            with self.subTest(step=name):
                env = step_named(self.job, name)["env"]
                self.assertEqual(env["APP_STORE_CONNECT_KEY_ID"], "${{ secrets.APP_STORE_CONNECT_KEY_ID }}")
                self.assertEqual(env["ASC_KEY_PATH"], "${{ steps.upload-key.outputs.key_path }}")

    def test_the_summary_says_whether_the_run_submits(self):
        upload = step_named(self.job, "Upload to App Store Connect")
        self.assertEqual(upload["env"]["SUBMIT"], "${{ inputs.submit }}")
        self.assertEqual(upload["env"]["BUILD_NUMBER"], "${{ steps.build-number.outputs.build }}")
        run = self.run_text("Upload to App Store Connect")
        for needle in ("GITHUB_STEP_SUMMARY", '"$SUBMIT" == "true"', "collaborator", "Publish AltStore PAL",
                       "Build upload"):
            with self.subTest(needle=needle):
                self.assertIn(needle, run)
        self.assertLess(run.index('asc.py" upload'), run.index("GITHUB_STEP_SUMMARY"))

    def test_the_call_record_is_kept_even_when_a_step_fails(self):
        upload = step_named(self.job, "Upload the call record")
        self.assertTrue(upload["uses"].startswith("actions/upload-artifact@"))
        self.assertEqual(upload["if"], "always()")
        self.assertIn("asc-calls.jsonl", upload["with"]["path"])
        self.assertEqual(upload["with"]["name"], "asc-call-record-${{ steps.version.outputs.version }}-upload")
        self.assertIn("asc-calls.jsonl", self.run_text("Write the key for the build number check"))
        # It follows every call the client makes, and only the key's removal comes after it.
        self.assertEqual(step_index(self.job, "Upload the call record"), len(self.job["steps"]) - 2)
        for name in PAL_SUBMIT_STEPS:
            self.assertLess(step_index(self.job, name), step_index(self.job, "Upload the call record"))

    def test_whats_new_comes_from_the_release_notes(self):
        self.assertEqual(self.env["RELEASE_NOTES_DIR"], "./ReleaseNotes")
        self.assertEqual(self.env["RELEASE_NOTES_TOOL_PATH"], "./actions-tool/release_notes.py")
        self.assertLess(step_index(self.job, "Check the release notes"),
                        step_index(self.job, "Write the key for the build number check"))
        self.assertIn('./actions-tool/release_notes.py" check "./ReleaseNotes/$VERSION.md"',
                      self.run_text("Check the release notes"))
        fill = step_named(self.job, "Fill What's New")
        self.assertEqual(fill["env"]["VERSION_ID"], "${{ steps.ensure-version.outputs.version_id }}")
        self.assertIn('./actions-tool/asc.py" whats-new --version-id "$VERSION_ID" '
                      '--notes "./ReleaseNotes/$VERSION.md"', self.run_text("Fill What's New"))
        self.assertLess(step_index(self.job, "Ensure the notarization version"),
                        step_index(self.job, "Fill What's New"))
        self.assertLess(step_index(self.job, "Fill What's New"), step_index(self.job, "Attach the build"))

    def test_the_api_key_is_on_disk_only_while_app_store_connect_is_called(self):
        # WR-02: the archive runs build-time code of the project's dependencies (macros and package plugins), and that
        # code could read the individual key. So no step that runs or downloads for xcodebuild may run while the key is
        # on disk: it is written for the build number check, removed before the build, and written again after the
        # signing teardown.
        present = False
        written = []
        for step in self.job["steps"]:
            name = step.get("name")
            run = code(step.get("run", ""))
            if 'signing.sh" api-key' in expand(run, {**self.env, **self.job.get("env", {})}):
                present = True
                written.append(name)
            elif 'signing.sh" teardown' in expand(run, {**self.env, **self.job.get("env", {})}):
                present = False
            with self.subTest(step=name):
                if present and name not in PAL_KEY_WRITES:
                    self.assertNotIn("xcodebuild", json.dumps(step))
                    self.assertNotIn("nick-fields/retry", step.get("uses", ""))
        self.assertEqual(written, list(PAL_KEY_WRITES))
        self.assertLess(step_index(self.job, "Check build number"),
                        step_index(self.job, "Remove the key before the build"))
        self.assertLess(step_index(self.job, "Remove the key before the build"), step_index(self.job, "Set up signing"))
        self.assertLess(step_index(self.job, "Remove the key before the build"), step_index(self.job, "Xcode archive"))
        self.assertLess(step_index(self.job, "Tear down signing"), step_index(self.job, "Write the key for the upload"))
        removal = step_named(self.job, "Remove the key before the build")
        self.assertEqual(removal["if"], "always()")
        self.assertEqual(code(removal["run"]).strip(), 'bash "$SIGNING_SCRIPT_PATH" teardown')
        self.assertNotIn("env", removal)

    def test_the_keys_path_travels_through_step_env_and_never_through_the_job_environment(self):
        for name, key_step in PAL_KEY_WRITES.items():
            with self.subTest(step=name):
                step = step_named(self.job, name)
                self.assertEqual(step["id"], key_step)
                self.assertEqual(set(step["env"]), {"APP_STORE_CONNECT_KEY_ID", "APP_STORE_CONNECT_PRIVATE_KEY"})
                self.assertNotIn("ASC_KEY_PATH", step["run"])
        # Nothing writes ASC_KEY_PATH to GITHUB_ENV: not a step, not the signing script.
        for step in self.job["steps"]:
            with self.subTest(step=step.get("name")):
                self.assertNotRegex(step.get("run", ""), r"ASC_KEY_PATH[^\n]*GITHUB_ENV")
        self.assertNotIn("ASC_KEY_PATH", json.dumps(self.job.get("env", {})))
        script = (ROOT / "actions-tool" / "marketplace-signing.sh").read_text(encoding="utf-8")
        self.assertNotRegex(script, r"export_env\s+ASC_KEY_PATH")
        self.assertRegex(script, r"export_output\s+key_path\s")
        # Each step that calls App Store Connect takes the path of the key written for it, and only those steps do.
        for step in self.job["steps"]:
            name = step.get("name")
            with self.subTest(step=name):
                if name in PAL_CALL_STEPS:
                    self.assertEqual(step["env"]["ASC_KEY_PATH"],
                                     f"${{{{ steps.{PAL_CALL_STEPS[name]}.outputs.key_path }}}}")
                    self.assertIn("asc.py", self.run_text(name))
                else:
                    self.assertNotIn("ASC_KEY_PATH", json.dumps(step.get("env", {})))
                    self.assertNotIn("asc.py", self.run_text(name) if "run" in step else "")

    def test_the_api_key_is_removed_last_whatever_happens(self):
        last = self.job["steps"][-1]
        self.assertEqual(last["name"], "Remove the API key")
        self.assertEqual(last["if"], "always()")
        self.assertEqual(code(last["run"]).strip(), 'bash "$SIGNING_SCRIPT_PATH" teardown')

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
        for name in ("Read the version", "Check the release notes", "Install iOS 27 Platform",
                     "Verify analytics credentials", "Verify crash reporting DSN", "Verify AirFeedback App Key"):
            with self.subTest(step=name):
                self.assertNotIn("secrets.", json.dumps(step_named(self.job, name).get("env", {})))

    def test_the_job_uses_exactly_the_documented_secrets(self):
        # An individual key (owner decision, 2026-11-26): its ID and its .p8 are the only App Store Connect secrets.
        self.assertEqual(set(re.findall(r"secrets\.(\w+)", json.dumps(self.job))),
                         set(PAL_SECRETS) | set(PAL_REPOSITORY_SECRETS))

    def test_the_header_lists_every_secret_and_variable(self):
        header = "\n".join(line for line in self.text.splitlines() if line.startswith("#"))
        used = set(re.findall(r"(?:secrets|vars)\.(\w+)", json.dumps(self.job))) - {"GITHUB_TOKEN"}
        for name in set(PAL_SECRETS) | set(PAL_VARIABLES) | used:
            with self.subTest(name=name):
                self.assertIn(name, header)
        self.assertTrue(set(PAL_SECRETS) <= used)
        self.assertTrue(set(PAL_VARIABLES) <= used)
        for needle in ("app-marketplace", "D-07", "D-21", "D-26", "publish-pal.yml", "submit", "individual",
                       "Build Upload API"):
            with self.subTest(needle=needle):
                self.assertIn(needle, header)


class SigningTeardownTests(unittest.TestCase):
    """actions-tool/marketplace-signing.sh: `api-key` hands the key's path to the workflow as a step output, never
    through the job's environment, and `teardown` removes the signing material and the key (WR-02; owner decision,
    2026-11-26). A stand-in `security` on PATH records the keychain calls, so the test never touches a real keychain."""

    def test_the_key_path_is_a_step_output_and_teardown_removes_everything(self):
        script = ROOT / "actions-tool" / "marketplace-signing.sh"
        with tempfile.TemporaryDirectory() as directory:
            tmp = pathlib.Path(directory)
            (tmp / "bin").mkdir()
            (tmp / "home").mkdir()
            runner = tmp / "runner"
            runner.mkdir()
            stand_in = tmp / "bin" / "security"
            stand_in.write_text('#!/bin/sh\necho "$*" >> "$SECURITY_LOG"\n', encoding="utf-8")
            stand_in.chmod(0o755)
            env = {"PATH": f"{tmp / 'bin'}{os.pathsep}{os.environ['PATH']}", "HOME": str(tmp / "home"),
                   "RUNNER_TEMP": str(runner), "SECURITY_LOG": str(tmp / "security.log"),
                   "GITHUB_ENV": str(tmp / "github_env"), "GITHUB_OUTPUT": str(tmp / "github_output")}
            self.assertEqual(shutil.which("security", path=env["PATH"]), str(stand_in))

            def run(command, **extra):
                return subprocess.run(["bash", str(script), command], capture_output=True, text=True, timeout=60,
                                      env={**env, **extra})

            made = run("api-key", APP_STORE_CONNECT_KEY_ID="FAKEKEY123",
                       APP_STORE_CONNECT_PRIVATE_KEY="-----BEGIN PRIVATE KEY-----\nAAAA\n-----END PRIVATE KEY-----")
            self.assertEqual(made.returncode, 0, made.stderr)
            work = runner / "marketplace-signing"
            key = work / "private_keys" / "AuthKey_FAKEKEY123.p8"
            self.assertTrue(key.is_file())
            self.assertEqual((tmp / "github_output").read_text(encoding="utf-8").splitlines(), [f"key_path={key}"])
            # The key's path is never in the job's environment, where every later step, the archive included, would
            # see it.
            self.assertFalse((tmp / "github_env").exists())
            self.assertEqual(oct(key.stat().st_mode & 0o777), "0o600")

            # What setup leaves behind.
            keychain = runner / "marketplace-signing.keychain-db"
            keychain.write_text("keychain", encoding="utf-8")
            (work / "keychain").write_text(f"{keychain}\n", encoding="utf-8")
            (work / "keychains").write_text(f"{runner}/login.keychain-db\n{keychain}\n", encoding="utf-8")
            (tmp / "profiles").mkdir()
            profiles = [tmp / "profiles" / "one.mobileprovision", tmp / "profiles" / "two.mobileprovision"]
            for profile in profiles:
                profile.write_text("profile", encoding="utf-8")
            (work / "installed-profiles").write_text("".join(f"{profile}\n" for profile in profiles), encoding="utf-8")
            leftovers = [work / "PROVISIONING_PROFILE_APP.plist", runner / "marketplace-signing.xcconfig",
                         runner / "ExportOptions-marketplace.plist"]
            for leftover in leftovers:
                leftover.write_text("generated", encoding="utf-8")

            full = run("teardown")
            self.assertEqual(full.returncode, 0, full.stderr)
            self.assertFalse(work.exists())
            self.assertFalse(key.exists())
            for gone in [keychain, *profiles, *leftovers]:
                with self.subTest(gone=gone.name):
                    self.assertFalse(gone.exists())
            self.assertEqual((tmp / "security.log").read_text(encoding="utf-8").splitlines(),
                             [f"list-keychains -d user -s {runner}/login.keychain-db",
                              f"delete-keychain {keychain}"])
            # Safe to run again, and before anything was written (the workflow removes the key before the build).
            self.assertEqual(run("teardown").returncode, 0)

            # The key can be written again after a teardown (the workflow writes it for the upload).
            again = run("api-key", APP_STORE_CONNECT_KEY_ID="FAKEKEY123",
                        APP_STORE_CONNECT_PRIVATE_KEY="-----BEGIN PRIVATE KEY-----\nAAAA\n-----END PRIVATE KEY-----")
            self.assertEqual(again.returncode, 0, again.stderr)
            self.assertTrue(key.is_file())
            self.assertEqual(run("teardown").returncode, 0)
            self.assertFalse(work.exists())

            # The retired command is refused rather than silently doing less.
            self.assertNotEqual(run("teardown-signing").returncode, 0)


PUBLISH_PROCESS_STEPS = [
    "Checkout",
    "Refuse to run off main",
    "Check the version and the app ID",
    "Write the key for the ADP read",
    "Read the ADP ID",
    "Remove the API key",
    "Upload the call record",
    "Check the ADP ID",
    "Ask AltStore to process the ADP",
]
PUBLISH_STEPS = [
    "Refuse to run off main",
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
GOOD_VERSIONS = ["3.1.0", "3.1", "10.0.12"]
BAD_VERSIONS = ["", "3", "3.1.0.1", "v3.1.0", "3.1.0\n", " 3.1.0", "3.1.0 ", "3.1.0-beta", "3..1", "../3.1.0",
                '3.1.0"; echo x']
# The files that describe how publishing starts (owner decision, 2026-11-30).
PUBLISH_STATEMENT_FILES = [".github/workflows/publish-pal.yml", ".github/workflows/marketplace-upload.yml",
                           "actions-tool/pal_publish.py", "actions-tool/asc.py"]


@unittest.skipUnless(RUBY, "ruby is not installed")
class PublishWorkflowTests(unittest.TestCase):
    """publish-pal.yml (20-05, amended 2026-11-21 and 2026-11-30; D-07, D-19, D-21, D-26): dispatched with the version,
    a ProcessADP job in the protected environment reads the version's ADP ID with the owner's individual key and asks
    AltStore to process it, and the keyless Publish job puts the unchanged ADP on the release and the PAL source on
    `main`, pushed with the deploy key, with the permissions from the project's files (owner decision, 20-08)."""

    @classmethod
    def setUpClass(cls):
        cls.path = WORKFLOWS / "publish-pal.yml"
        cls.text = cls.path.read_text(encoding="utf-8")
        cls.document = load(cls.path)
        cls.env = cls.document.get("env", {})
        cls.process = cls.document["jobs"]["ProcessADP"]
        cls.job = cls.document["jobs"]["Publish"]
        cls.upload = load(WORKFLOWS / "marketplace-upload.yml")

    def run_text(self, job, name):
        # The workflow's paths are put in; the job's $ADP_ID and $MARKETPLACE_ID are kept, as the shell sees them.
        return expand(code(step_named(job, name).get("run", "")), self.env)

    def run_step(self, job, name, **env):
        return subprocess.run(["bash", "-c", step_named(job, name)["run"]], capture_output=True, text=True,
                              timeout=30, env={"PATH": os.environ.get("PATH", ""), **env})

    def test_it_is_dispatched_by_hand_with_the_version_and_dry_run_only(self):
        self.assertEqual(self.document["name"], "Publish AltStore PAL")
        # YAML 1.1 reads the `on` key as true.
        triggers = self.document.get("on", self.document.get("true"))
        self.assertEqual(list(triggers), ["workflow_dispatch"])
        self.assertEqual(triggers["workflow_dispatch"]["inputs"], {
            "version": {"description": "The version Apple accepted for notarization, such as 3.1.0", "required": True,
                        "type": "string"},
            "dry_run": {"description": "Check everything and print the plan, but upload and commit nothing",
                        "required": False, "type": "boolean", "default": True}})
        self.assertEqual(list(self.document["jobs"]), ["ProcessADP", "Publish"])
        for word in ("push:", "pull_request", "schedule:", "release:", "workflow_run", "tags:"):
            with self.subTest(word=word):
                self.assertNotIn(word, code(self.text))

    def test_both_jobs_refuse_to_run_off_main(self):
        for name, job in (("ProcessADP", self.process), ("Publish", self.job)):
            with self.subTest(job=name):
                guard = step_named(job, "Refuse to run off main")
                self.assertEqual(guard["env"], {"REF_TYPE": "${{ github.ref_type }}",
                                                "REF_NAME": "${{ github.ref_name }}"})
                run = guard["run"]
                self.assertIn('"$REF_TYPE" != "branch"', run)
                self.assertIn('"$REF_NAME" != "main"', run)
                self.assertEqual(run.count("::error::"), 2)
                self.assertEqual(run.count("exit 1"), 2)
        self.assertEqual(step_named(self.process, "Refuse to run off main"),
                         step_named(self.job, "Refuse to run off main"))
        self.assertEqual(step_index(self.job, "Refuse to run off main"), 0)
        guard = step_index(self.process, "Refuse to run off main")
        self.assertLess(guard, step_index(self.process, "Check the version and the app ID"))
        self.assertLess(guard, step_index(self.process, "Write the key for the ADP read"))

    def test_the_steps_run_in_order(self):
        self.assertEqual([step.get("name") for step in self.process["steps"]], PUBLISH_PROCESS_STEPS)
        self.assertEqual([step.get("name") for step in self.job["steps"]], PUBLISH_STEPS)

    def test_the_version_and_the_app_id_are_checked_before_the_key_is_written(self):
        name = "Check the version and the app ID"
        step = step_named(self.process, name)
        self.assertEqual(step["id"], "version")
        self.assertEqual(step["env"], {"VERSION": "${{ inputs.version }}"})
        self.assertNotIn("${{", step["run"])
        self.assertLess(step_index(self.process, name), step_index(self.process, "Write the key for the ADP read"))
        with tempfile.TemporaryDirectory() as directory:
            output = pathlib.Path(directory) / "output"
            for value in GOOD_VERSIONS + BAD_VERSIONS:
                with self.subTest(version=value):
                    output.write_text("")
                    result = self.run_step(self.process, name, VERSION=value, ASC_APP_ID="6448401697",
                                           GITHUB_OUTPUT=str(output))
                    if value in GOOD_VERSIONS:
                        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                        self.assertEqual(output.read_text(), f"version={value}\n")
                    else:
                        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
                        self.assertIn("::error::", result.stdout)
                        self.assertEqual(output.read_text(), "")
            for app_id in ("", "app-1", "6448401697\n"):
                with self.subTest(app_id=app_id):
                    output.write_text("")
                    result = self.run_step(self.process, name, VERSION="3.1.0", ASC_APP_ID=app_id,
                                           GITHUB_OUTPUT=str(output))
                    self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
                    self.assertIn("ALTSTORE_PAL_MARKETPLACE_ID", result.stdout)
                    self.assertEqual(output.read_text(), "")
        self.assertEqual(re.findall(r"inputs\.(\w+)", json.dumps(self.process)), ["version"])
        self.assertEqual(re.findall(r"inputs\.(\w+)", json.dumps(self.job)), ["dry_run"])
        self.assertNotIn("github.event.", self.text)

    def test_only_the_first_job_runs_in_the_protected_environment(self):
        environment = self.process["environment"]
        self.assertEqual(environment["name"] if isinstance(environment, dict) else environment, "app-marketplace")
        self.assertEqual(self.process["permissions"], {"contents": "read"})
        self.assertEqual(self.process["timeout-minutes"], 15)
        self.assertNotIn("needs", self.process)
        self.assertNotIn("if", self.process)
        checkout = step_named(self.process, "Checkout")
        self.assertIn("actions/checkout@", checkout["uses"])
        self.assertEqual(checkout["with"], {"persist-credentials": False})
        self.assertNotIn("environment", self.job)
        self.assertEqual(self.job["needs"], "ProcessADP")
        self.assertNotIn("if", self.job)
        self.assertEqual(self.job["permissions"], {"contents": "write"})
        self.assertNotIn("environment", self.document)

    def test_the_key_is_on_disk_only_for_the_adp_read(self):
        write = step_named(self.process, "Write the key for the ADP read")
        self.assertEqual(write["id"], "key")
        self.assertEqual(write["env"], {
            "APP_STORE_CONNECT_KEY_ID": "${{ secrets.APP_STORE_CONNECT_KEY_ID }}",
            "APP_STORE_CONNECT_PRIVATE_KEY": "${{ secrets.APP_STORE_CONNECT_PRIVATE_KEY }}"})
        self.assertIn('bash "$SIGNING_SCRIPT_PATH" api-key', code(write["run"]))
        self.assertIn('echo "ASC_CALL_RECORD=$RUNNER_TEMP/asc-calls.jsonl" >> "$GITHUB_ENV"', code(write["run"]))
        written = step_index(self.process, "Write the key for the ADP read")
        self.assertEqual(step_index(self.process, "Read the ADP ID"), written + 1)
        self.assertEqual(step_index(self.process, "Remove the API key"), written + 2)
        removal = step_named(self.process, "Remove the API key")
        self.assertEqual(removal["if"], "always()")
        self.assertNotIn("env", removal)
        self.assertEqual(code(removal["run"]), 'bash "$SIGNING_SCRIPT_PATH" teardown')
        for step in self.process["steps"]:
            with self.subTest(step=step.get("name")):
                env = step.get("env", {})
                if step.get("name") == "Read the ADP ID":
                    self.assertEqual(env["ASC_KEY_PATH"], "${{ steps.key.outputs.key_path }}")
                else:
                    self.assertNotIn("ASC_KEY_PATH", env)
                self.assertNotRegex(step.get("run", ""), r"ASC_KEY_PATH[^\n]*GITHUB_ENV")
        self.assertNotIn("ASC_KEY_PATH", self.process["env"])
        with_secrets = [step.get("name") for step in self.process["steps"]
                        if "secrets." in json.dumps(step.get("env", {}))]
        self.assertEqual(with_secrets, ["Write the key for the ADP read", "Read the ADP ID"])
        read = step_named(self.process, "Read the ADP ID")
        self.assertEqual({name for name, value in read["env"].items() if "secrets." in value},
                         {"APP_STORE_CONNECT_KEY_ID"})
        for step in self.process["steps"][written + 3:]:
            with self.subTest(after_removal=step.get("name")):
                self.assertNotIn("APP_STORE_CONNECT", json.dumps(step))
                self.assertNotIn("ASC_KEY_PATH", json.dumps(step))

    def test_the_adp_id_is_read_from_the_version_with_the_apps_apple_id(self):
        self.assertEqual(self.process["env"], {"ASC_APP_ID": "${{ vars.ALTSTORE_PAL_MARKETPLACE_ID }}",
                                               "ASC_TOOL_PATH": "./actions-tool/asc.py",
                                               "SIGNING_SCRIPT_PATH": "./actions-tool/marketplace-signing.sh"})
        read = step_named(self.process, "Read the ADP ID")
        self.assertEqual(read["id"], "adp")
        self.assertEqual(read["env"]["VERSION"], "${{ steps.version.outputs.version }}")
        run = code(read["run"])
        self.assertIn("set -euo pipefail", run)
        self.assertIn('adp_id="$(python3 "$ASC_TOOL_PATH" adp-id --app "$ASC_APP_ID" --version "$VERSION")"', run)
        self.assertIn('echo "adp_id=$adp_id" >> "$GITHUB_OUTPUT"', run)
        text = "\n".join(code(step.get("run", "")) for step in self.process["steps"])
        self.assertEqual(re.findall(r'"\$ASC_TOOL_PATH" ([\w-]+)', text), ["adp-id"])
        self.assertEqual(self.process["outputs"], {"adp_id": "${{ steps.adp.outputs.adp_id }}",
                                                   "version": "${{ steps.version.outputs.version }}"})

    def test_the_adp_id_must_be_a_uuid_before_it_reaches_altstore_or_the_publish_job(self):
        name = "Check the ADP ID"
        step = step_named(self.process, name)
        self.assertEqual(step["env"], {"ADP_ID": "${{ steps.adp.outputs.adp_id }}"})
        self.assertNotIn("${{", step["run"])
        self.assertLess(step_index(self.process, "Read the ADP ID"), step_index(self.process, name))
        self.assertLess(step_index(self.process, name), step_index(self.process, "Ask AltStore to process the ADP"))
        for value in GOOD_ADP_IDS + BAD_ADP_IDS:
            with self.subTest(adp_id=value):
                result = self.run_step(self.process, name, ADP_ID=value)
                if value in GOOD_ADP_IDS:
                    self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                else:
                    self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
                    self.assertIn("::error::", result.stdout)
        self.assertNotIn(name, [step.get("name") for step in self.job["steps"]])

    def test_altstore_is_asked_to_process_the_adp_without_a_token(self):
        name = "Ask AltStore to process the ADP"
        step = step_named(self.process, name)
        self.assertEqual(self.process["steps"][-1], step)
        self.assertEqual(step["env"], {"ADP_ID": "${{ steps.adp.outputs.adp_id }}"})
        self.assertNotIn("if", step)
        self.assertIn('actions-tool/pal_publish.py" process --adp-id "$ADP_ID"', self.run_text(self.process, name))
        self.assertNotIn("ALTSTORE_API_URL", self.text)
        self.assertNotIn("GH_TOKEN", json.dumps(self.process))
        self.assertNotIn("github.token", json.dumps(self.process))
        publish_code = "\n".join(code(step.get("run", "")) for step in self.job["steps"])
        self.assertNotRegex(publish_code, r'pal_publish\.py"?\s+process')

    def test_the_call_record_is_kept_even_when_the_read_fails(self):
        step = step_named(self.process, "Upload the call record")
        self.assertIn("actions/upload-artifact@", step["uses"])
        self.assertEqual(step["if"], "always()")
        self.assertEqual(step["with"], {"name": "asc-call-record-${{ steps.version.outputs.version }}-publish",
                                        "path": "${{ runner.temp }}/asc-calls.jsonl", "if-no-files-found": "ignore"})
        self.assertLess(step_index(self.process, "Read the ADP ID"), step_index(self.process, "Upload the call record"))

    def test_the_publish_job_takes_the_checked_adp_id_and_version_from_the_first_job(self):
        self.assertEqual(self.job["env"], {"ADP_ID": "${{ needs.ProcessADP.outputs.adp_id }}",
                                           "VERSION": "${{ needs.ProcessADP.outputs.version }}",
                                           "MARKETPLACE_ID": "${{ vars.ALTSTORE_PAL_MARKETPLACE_ID }}"})

    def test_the_push_to_main_uses_the_deploy_key(self):
        # Main's ruleset (pull requests and signed commits, with only the deploy key on its bypass list; checked
        # 2026-11-21) refuses a push with the job's token.
        checkout = step_named(self.job, "Checkout")
        self.assertEqual(checkout["with"], {"ssh-key": "${{ secrets.DEPLOY_KEY }}"})
        tool = (ROOT / "actions-tool" / "pal_publish.py").read_text(encoding="utf-8")
        self.assertIn('"push", "origin", "HEAD:refs/heads/main"', tool)
        self.assertLess(step_index(self.job, "Modify git config"), step_index(self.job, "Publish to AltStore PAL"))
        self.assertNotIn("DEPLOY_KEY", json.dumps(self.process))

    def test_the_publish_job_holds_no_app_store_connect_key(self):
        job = json.dumps(self.job)
        for needle in ("APP_STORE_CONNECT", "asc.py", "ASC_", "app-marketplace", "marketplace-signing",
                       "SIGNING_SCRIPT_PATH", "xcodebuild"):
            with self.subTest(needle=needle):
                self.assertNotIn(needle, job)
        self.assertEqual(set(re.findall(r"(?:secrets|vars)\.(\w+)", job)),
                         {"DEPLOY_KEY", "ALTSTORE_PAL_MARKETPLACE_ID"})
        self.assertEqual(set(re.findall(r"(?:secrets|vars)\.(\w+)", json.dumps(self.process))),
                         {"APP_STORE_CONNECT_KEY_ID", "APP_STORE_CONNECT_PRIVATE_KEY", "ALTSTORE_PAL_MARKETPLACE_ID"})
        # The toolchain selection is PinnedToolchainTests' to check; nothing else is in the workflow's environment.
        self.assertEqual({name: value for name, value in self.env.items() if name != "DEVELOPER_DIR"},
                         {"PAL_PUBLISH_TOOL_PATH": "./actions-tool/pal_publish.py",
                          "RELEASE_NOTES_DIR": "./ReleaseNotes"})

    def test_the_header_lists_its_secrets_and_variable(self):
        header = "\n".join(line for line in self.text.splitlines() if line.startswith("#"))
        for needle in ("APP_STORE_CONNECT_KEY_ID", "APP_STORE_CONNECT_PRIVATE_KEY", "DEPLOY_KEY",
                       "ALTSTORE_PAL_MARKETPLACE_ID", "app-marketplace", "ProcessADP", "D-07", "D-19", "D-21", "D-26"):
            with self.subTest(needle=needle):
                self.assertIn(needle, header)
        self.assertNotIn("collaborator", header)

    def test_the_adp_is_fetched_then_published_from_its_own_manifest(self):
        fetch = self.run_text(self.job, "Fetch the ADP")
        self.assertIn('actions-tool/pal_publish.py" fetch --adp-id "$ADP_ID"', fetch)
        self.assertIn("--timeout", fetch)
        publish = self.run_text(self.job, "Publish to AltStore PAL")
        for needle in ('actions-tool/pal_publish.py" publish', '--repo "$GITHUB_REPOSITORY"',
                       '--marketplace-id "$MARKETPLACE_ID"', '--notes-dir "./ReleaseNotes"', "--dry-run"):
            with self.subTest(needle=needle):
                self.assertIn(needle, publish)
        self.assertNotIn("--version", publish)
        self.assertNotIn("--notes ", publish)

    def test_the_permissions_come_from_the_projects_files(self):
        # Owner decision (20-08): the PAL source lists the project's entitlements and usage descriptions, never
        # what signing adds. The files publish reads must be the ones the project builds with, and nothing may add
        # an entitlements file or a usage description outside them.
        publish = self.run_text(self.job, "Publish to AltStore PAL")
        project = (ROOT / "EhPanda.xcodeproj" / "project.pbxproj").read_text(encoding="utf-8")
        marketplace = (ROOT / "Config" / "Marketplace.xcconfig").read_text(encoding="utf-8")
        pal_entitlements = set(re.findall(r"EHPANDA_ENTITLEMENTS_EhPanda\s*=\s*(\S+)", marketplace))
        self.assertEqual(pal_entitlements, {"App/EhPanda-PAL.entitlements"})
        self.assertIn("CODE_SIGN_ENTITLEMENTS[sdk=iphoneos*] = $(EHPANDA_ENTITLEMENTS_$(TARGET_NAME))", marketplace)
        self.assertEqual(set(re.findall(r"--entitlements (\S+)", publish)), pal_entitlements)
        self.assertEqual(set(re.findall(r"(?<![A-Z_])CODE_SIGN_ENTITLEMENTS = ([^;]+);", project)),
                         {"App/EhPanda.entitlements"})
        self.assertEqual(set(re.findall(r"--info-plist (\S+)", publish)),
                         set(re.findall(r"(?<![A-Z_])INFOPLIST_FILE = ([^;]+);", project)))
        overriders = [path for path in sorted((ROOT / "Config").glob("*.xcconfig"))
                      if path.name != "Marketplace.xcconfig"]
        overriders.append(ROOT / "actions-tool" / "marketplace-signing.sh")
        for path in [ROOT / "EhPanda.xcodeproj" / "project.pbxproj",
                     ROOT / "Config" / "Marketplace.xcconfig", *overriders]:
            with self.subTest(path=path.name):
                self.assertNotRegex(path.read_text(encoding="utf-8"), r"INFOPLIST_KEY_\w*UsageDescription")
        for path in overriders:
            with self.subTest(path=path.name):
                self.assertNotIn("CODE_SIGN_ENTITLEMENTS", path.read_text(encoding="utf-8"))

    def test_dry_run_is_passed_through(self):
        step = step_named(self.job, "Publish to AltStore PAL")
        self.assertEqual(step["env"]["DRY_RUN"], "${{ inputs.dry_run }}")
        self.assertRegex(self.run_text(self.job, "Publish to AltStore PAL"), r'"\$DRY_RUN" (==|!=) "?(true|false)"?')
        self.assertNotIn("dry_run", json.dumps(self.process))

    def test_the_publish_step_runs_in_the_runners_bash_with_and_without_dry_run(self):
        # The macOS runner's /bin/bash is 3.2, where "${array[@]}" of an empty array under `set -u` stops the step
        # with "unbound variable" before the tool runs: the 3.1.0 publish with dry_run off failed that way.
        step = step_named(self.job, "Publish to AltStore PAL")
        bash = "/bin/bash" if pathlib.Path("/bin/bash").exists() else shutil.which("bash")
        with tempfile.TemporaryDirectory() as directory:
            folder = pathlib.Path(directory)
            tool = folder / "pal_publish.py"
            arguments = folder / "arguments.json"
            tool.write_text("import json, sys\n"
                            f"open({str(arguments)!r}, 'w').write(json.dumps(sys.argv[1:]))\n", encoding="utf-8")
            for dry_run, expected in (("false", False), ("true", True)):
                with self.subTest(dry_run=dry_run):
                    summary = folder / f"summary-{dry_run}.md"
                    result = subprocess.run(
                        [bash, "-e", "-c", step["run"]], capture_output=True, text=True, timeout=30,
                        env={"PATH": os.environ.get("PATH", ""), "PAL_PUBLISH_TOOL_PATH": str(tool),
                             "RUNNER_TEMP": str(folder), "GITHUB_REPOSITORY": "EhPanda-Team/EhPanda",
                             "RELEASE_NOTES_DIR": "./ReleaseNotes", "MARKETPLACE_ID": "1", "ADP_ID": "adp",
                             "VERSION": "3.1.0", "DRY_RUN": dry_run, "GITHUB_STEP_SUMMARY": str(summary)})
                    self.assertEqual(result.returncode, 0, result.stderr)
                    passed = json.loads(arguments.read_text(encoding="utf-8"))
                    self.assertEqual(passed[0], "publish")
                    self.assertEqual("--dry-run" in passed, expected)
                    self.assertIn("dry run" if expected else "published", summary.read_text(encoding="utf-8"))

    def test_gh_gets_the_job_token_only(self):
        step = step_named(self.job, "Publish to AltStore PAL")
        self.assertEqual(step["env"]["GH_TOKEN"], "${{ github.token }}")
        for other in self.job["steps"]:
            if other is not step:
                with self.subTest(step=other.get("name")):
                    self.assertNotIn("GH_TOKEN", json.dumps(other.get("env", {})))
        for other in self.process["steps"]:
            with self.subTest(process_step=other.get("name")):
                self.assertNotIn("GH_TOKEN", json.dumps(other.get("env", {})))

    def test_no_job_builds_signs_or_submits(self):
        for job_name, job in (("ProcessADP", self.process), ("Publish", self.job)):
            for step in job["steps"]:
                run = expand(code(step.get("run", "")), self.env)
                with self.subTest(job=job_name, step=step.get("name")):
                    for needle in ("xcodebuild", "package-channel.sh", "check-build-number.sh"):
                        self.assertNotIn(needle, run)
                    self.assertNotRegex(run, r"\bgit\s+(tag|push)\b")
                    self.assertNotRegex(run, r"\bgh\s+release\b")
                    self.assertNotIn("action-gh-release", step.get("uses", ""))
                    if job is self.job:
                        self.assertNotIn("marketplace-signing.sh", run)
                        self.assertNotIn("asc.py", run)
        for name in ("DISTRIBUTION_CERTIFICATE", "DISTRIBUTION_CERTIFICATE_PASSWORD", "PROVISIONING_PROFILE_APP",
                     "PROVISIONING_PROFILE_SHARE_EXTENSION", "APPLE_TEAM_ID"):
            for job_name, job in (("ProcessADP", self.process), ("Publish", self.job)):
                with self.subTest(secret=name, job=job_name):
                    self.assertNotIn(name, json.dumps(job))

    def test_secrets_reach_steps_only_through_env(self):
        for job_name, job in (("ProcessADP", self.process), ("Publish", self.job)):
            for step in job["steps"]:
                with self.subTest(job=job_name, step=step.get("name")):
                    self.assertNotIn("secrets.", step.get("run", ""))
                    self.assertNotRegex(step.get("run", ""), r"set -[a-z]*x")
            with self.subTest(job=job_name):
                self.assertNotIn("secrets.", json.dumps(job.get("env", {})))

    def test_the_summary_names_the_version_and_the_adp(self):
        run = self.run_text(self.job, "Publish to AltStore PAL")
        for needle in ("GITHUB_STEP_SUMMARY", "### AltStore PAL $VERSION: dry run",
                       "### AltStore PAL $VERSION published", "$ADP_ID", "with version $VERSION and dry_run off"):
            with self.subTest(needle=needle):
                self.assertIn(needle, run)

    def test_no_workflow_or_tool_says_the_collaborator_shares_the_adp_id(self):
        for path in PUBLISH_STATEMENT_FILES:
            text = (ROOT / path).read_text(encoding="utf-8")
            for phrase in ("collaborator shares", "with the ADP ID"):
                with self.subTest(path=path, phrase=phrase):
                    self.assertNotIn(phrase, text)
                    self.assertNotIn(phrase, prose(text))
        for name in ("Upload to App Store Connect", "Submit for notarization"):
            with self.subTest(step=name):
                self.assertIn("run Publish AltStore PAL with version $VERSION.",
                              code(step_named(self.upload, name)["run"]))
        upload_text = (WORKFLOWS / "marketplace-upload.yml").read_text(encoding="utf-8")
        header = prose("\n".join(line for line in upload_text.splitlines() if line.startswith("#")))
        self.assertIn("starts publish-pal.yml with the version", header)
        self.assertIn("the Publish job of publish-pal.yml, which runs in no environment", header)
        self.assertNotIn("because publish-pal.yml, which runs in no environment", header)


@unittest.skipUnless(RUBY, "ruby is not installed")
class CrashReportingWorkflowTests(unittest.TestCase):
    """Quick task 261123-3wz: each release archive carries the crash reporting DSN, a release without one fails, and
    the archive's dSYMs go to Sentry (never failing the release) and stay as a run artifact for `--reupload`."""

    # (workflow file, job, its archive path variable, the step that moves the .app out of the archive or exports
    # it, the dSYMs artifact)
    RELEASES = (
        ("deploy.yml", "Deploy", "ARCHIVE_PATH", "Export .ipa files", "EhPanda-dSYMs"),
        ("marketplace-upload.yml", "AltStorePAL", "PAL_ARCHIVE_PATH", "Export .ipa file", "EhPanda-AltStorePAL-dSYMs"),
        ("deploy-beta.yml", "Deploy", "ARCHIVE_PATH", "Export .ipa file", "EhPanda-Beta-dSYMs"),
    )
    UPLOAD_ENV = {
        "SENTRY_AUTH_TOKEN": "${{ secrets.SENTRY_AUTH_TOKEN }}",
        "SENTRY_ORGANIZATION": "${{ vars.SENTRY_ORGANIZATION }}",
        "SENTRY_PROJECT": "${{ vars.SENTRY_PROJECT }}",
        "SENTRY_URL": "${{ vars.SENTRY_URL }}",
    }
    SENTRY_NAMES = {"SENTRY_DSN", "SENTRY_AUTH_TOKEN", "SENTRY_ORGANIZATION", "SENTRY_PROJECT", "SENTRY_URL"}

    def each_release(self):
        for name, job_name, archive, export_step, artifact in self.RELEASES:
            document = load(WORKFLOWS / name)
            with self.subTest(workflow=name, job=job_name):
                yield name, document, document["jobs"][job_name], archive, export_step, artifact

    def test_the_archive_gets_the_dsn_as_a_build_setting(self):
        for _, _, job, _, _, _ in self.each_release():
            archive = step_named(job, "Xcode archive")
            self.assertEqual(archive["env"]["SENTRY_DSN"], "${{ secrets.SENTRY_DSN }}")
            self.assertIn('SENTRY_DSN="$SENTRY_DSN"', archive["run"])
            self.assertNotIn("secrets.", archive["run"])

    def test_a_release_without_a_dsn_fails(self):
        for _, _, job, archive, _, _ in self.each_release():
            names = [step.get("name") for step in steps(job)]
            self.assertEqual(names.index("Verify crash reporting DSN"), names.index("Verify analytics credentials") + 1)
            step = step_named(job, "Verify crash reporting DSN")
            run = code(step["run"])
            self.assertIn(f"${archive}/Products/Applications/$SCHEME_NAME.app/Info.plist", run)
            self.assertIn("plutil -extract SentryDSN raw", run)
            self.assertIn("https://", run)
            self.assertIn("::error::", run)
            self.assertIn("SENTRY_DSN", run)
            self.assertIn("exit 1", run)
            # The value is never printed, and the step holds no secret (D-02).
            self.assertNotRegex(run, r"(echo|printf)[^\n]*\$\{?dsn\b")
            self.assertNotIn("env", step)
            self.assertNotIn("secrets.", step["run"])

    def test_the_dsyms_are_uploaded_after_every_verification_and_before_the_app_leaves_the_archive(self):
        for _, _, job, archive, export_step, _ in self.each_release():
            names = [step.get("name") for step in steps(job)]
            upload = names.index("Upload dSYMs")
            for verify in [step_name for step_name in names if step_name and step_name.startswith("Verify")]:
                self.assertLess(names.index(verify), upload, verify)
            self.assertLess(upload, names.index(export_step))
            step = step_named(job, "Upload dSYMs")
            self.assertEqual(step["env"], self.UPLOAD_ENV)
            self.assertEqual(code(step["run"]).strip(), f'bash "$UPLOAD_DSYMS_SCRIPT_PATH" "${archive}"')
            self.assertNotIn("secrets.", step["run"])
            # The script's exit-0 contract is what keeps the release going: nothing here suppresses an error.
            self.assertNotIn("continue-on-error", step)

    def test_the_dsyms_are_kept_as_an_artifact_for_a_later_reupload(self):
        for _, _, job, archive, _, artifact in self.each_release():
            names = [step.get("name") for step in steps(job)]
            self.assertEqual(names.index("Keep the dSYMs"), names.index("Upload dSYMs") + 1)
            step = step_named(job, "Keep the dSYMs")
            self.assertEqual(action_major(step["uses"]), "actions/upload-artifact@v7")
            self.assertEqual(step["with"], {"name": artifact, "path": f"${{{{ env.{archive} }}}}/dSYMs"})

    def test_the_script_is_named_by_the_workflow_env_and_exists(self):
        for _, document, _, _, _, _ in self.each_release():
            self.assertEqual(document["env"]["UPLOAD_DSYMS_SCRIPT_PATH"], "./actions-tool/upload-dsyms.sh")
        self.assertTrue((ROOT / "actions-tool" / "upload-dsyms.sh").is_file())

    def test_only_the_five_documented_names_are_used(self):
        for name, _, _, _, _, _ in self.each_release():
            text = (WORKFLOWS / name).read_text(encoding="utf-8")
            self.assertEqual(set(re.findall(r"SENTRY_\w+", text)), self.SENTRY_NAMES)

    def test_the_dsn_reaches_only_the_archive_and_the_token_only_the_upload(self):
        for name, _, job, _, _, _ in self.each_release():
            archive_steps = {"Xcode archive", "Xcode archive (visionOS)"} if name == "deploy.yml" else {"Xcode archive"}
            upload_steps = {"Upload dSYMs", "Upload dSYMs (visionOS)"} if name == "deploy.yml" else {"Upload dSYMs"}
            for step in steps(job):
                step_name = step.get("name")
                text = json.dumps(step)
                if step_name in archive_steps:
                    self.assertIn("SENTRY_DSN", text)
                else:
                    self.assertNotIn("secrets.SENTRY_DSN", text, step_name)
                if step_name in upload_steps:
                    self.assertIn("secrets.SENTRY_AUTH_TOKEN", text)
                else:
                    self.assertNotIn("SENTRY_AUTH_TOKEN", text, step_name)
            self.assertNotIn("SENTRY_", json.dumps(job.get("env", {})))


@unittest.skipUnless(RUBY, "ruby is not installed")
class AppKeyWorkflowTests(unittest.TestCase):
    STEP = "Verify AirFeedback App Key"
    INVENTED_KEY = "invented-app-key"

    def each_release(self):
        for name, job_name, archive, _, _ in CrashReportingWorkflowTests.RELEASES:
            document = load(WORKFLOWS / name)
            with self.subTest(workflow=name, job=job_name):
                yield name, document["jobs"][job_name], archive

    def test_the_archive_gets_the_app_key_as_a_build_setting(self):
        for _, job, _ in self.each_release():
            archive = step_named(job, "Xcode archive")
            self.assertEqual(archive["env"]["AIRFEEDBACK_APP_KEY"], "${{ secrets.AIRFEEDBACK_APP_KEY }}")
            self.assertIn('AIRFEEDBACK_APP_KEY="$AIRFEEDBACK_APP_KEY"', archive["run"])
            self.assertNotIn("secrets.", archive["run"])

    def test_the_app_key_secret_reaches_only_the_archive(self):
        for name, job, _ in self.each_release():
            archive_steps = {"Xcode archive", "Xcode archive (visionOS)"} if name == "deploy.yml" else {"Xcode archive"}
            for step in steps(job):
                if step.get("name") not in archive_steps:
                    self.assertNotIn("secrets.AIRFEEDBACK_APP_KEY", json.dumps(step), step.get("name"))
            self.assertNotIn("AIRFEEDBACK_", json.dumps(job.get("env", {})))

    def test_the_archive_is_checked_right_after_the_dsn_and_before_the_dsym_upload(self):
        for _, job, archive in self.each_release():
            names = [step.get("name") for step in steps(job)]
            step = step_named(job, self.STEP)
            self.assertEqual(names.index(self.STEP), names.index("Verify crash reporting DSN") + 1)
            self.assertLess(names.index(self.STEP), names.index("Upload dSYMs"))
            self.assertEqual(step.get("if"), step_named(job, "Verify crash reporting DSN").get("if"))
            self.assertIn(f"${archive}/Products/Applications/$SCHEME_NAME.app/Info.plist", code(step["run"]))
            self.assertNotIn("env", step)
            self.assertNotIn("secrets.", step["run"])

    @unittest.skipUnless(shutil.which("plutil"), "plutil is not installed")
    def test_a_release_without_an_app_key_fails_and_no_run_prints_one(self):
        for _, job, archive in self.each_release():
            run = step_named(job, self.STEP)["run"]
            for key, status in ((None, 1), ("", 1), (self.INVENTED_KEY, 0)):
                with self.subTest(key=key), tempfile.TemporaryDirectory() as directory:
                    app = pathlib.Path(directory) / "Products" / "Applications" / "EhPanda.app"
                    app.mkdir(parents=True)
                    with (app / "Info.plist").open("wb") as handle:
                        plistlib.dump({} if key is None else {"AirFeedbackAppKey": key}, handle)
                    env = {"PATH": os.environ.get("PATH", ""), "SCHEME_NAME": "EhPanda", archive: directory}
                    result = subprocess.run(["bash", "-e", "-c", run], capture_output=True, text=True, timeout=30,
                                            env=env)
                    output = result.stdout + result.stderr
                    self.assertEqual(result.returncode, status, output)
                    self.assertNotIn(self.INVENTED_KEY, output)
                    if status:
                        self.assertIn("::error::", output)
                        self.assertIn("repository secret AIRFEEDBACK_APP_KEY", output)

    def test_both_info_plists_take_the_app_key_from_the_build_setting(self):
        for name in ("Info.plist", "Info-macOS.plist"):
            with self.subTest(plist=name), (ROOT / "App" / name).open("rb") as handle:
                self.assertEqual(plistlib.load(handle)["AirFeedbackAppKey"], "$(AIRFEEDBACK_APP_KEY)")


@unittest.skipUnless(RUBY, "ruby is not installed")
class ReleaseJobGraphTests(unittest.TestCase):
    """No release workflow calls or reads the screenshot check, which is gone along with its gate script, and each
    release job waits for, or calls, only what the release design names."""

    def test_no_release_workflow_calls_or_reads_the_gate(self):
        for workflow in RELEASE_WORKFLOWS:
            text = (WORKFLOWS / workflow).read_text(encoding="utf-8")
            body = "\n".join(line for line in text.splitlines() if not line.strip().startswith("#"))
            for needle in GATE_MENTIONS:
                with self.subTest(workflow=workflow, needle=needle):
                    self.assertNotIn(needle, body)
            document = load(WORKFLOWS / workflow)
            for name, job in document["jobs"].items():
                with self.subTest(workflow=workflow, job=name):
                    self.assertEqual(job.get("uses"), RELEASE_USES.get((workflow, name)))
                    self.assertEqual(job.get("needs"), RELEASE_NEEDS.get((workflow, name)))
                    for step in job.get("steps", []):
                        self.assertNotIn("require-snapshot-gate", step.get("run", ""))  # v1-absence-guard

    def test_the_upload_workflow_has_the_one_job(self):
        # marketplace-upload.yml runs no gate either: its one job is the AltStore PAL upload.
        self.assertEqual(list(load(WORKFLOWS / "marketplace-upload.yml")["jobs"]), ["AltStorePAL"])

    def test_the_gate_and_its_script_are_gone(self):
        self.assertFalse((WORKFLOWS / "snapshot-gate.yml").exists())  # v1-absence-guard
        self.assertFalse((ROOT / "actions-tool" / "require-snapshot-gate.sh").exists())  # v1-absence-guard


@unittest.skipUnless(RUBY, "ruby is not installed")
class TagOperationTests(unittest.TestCase):
    def test_no_workflow_runs_a_tag_or_release_command(self):
        paths = sorted(WORKFLOWS.glob("*.yml")) + sorted(WORKFLOWS.glob("*.yaml"))
        self.assertTrue(paths)
        for path in paths:
            for index, step in enumerate(steps(load(path))):
                run = code(step.get("run", ""))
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
                        "gh api -X DELETE repos/o/r/git/refs/tags/3.0.0", 'git push -f origin "refs/tags/3.0.0"',
                        "git push origin HEAD:refs/tags/3.0.0",
                        "gh api repos/o/r/git/refs -f ref=refs/tags/3.0.0 -f sha=x"):
            with self.subTest(command):
                self.assertTrue(any(re.search(pattern, command) for pattern in FORBIDDEN))
        self.assertFalse(any(re.search(pattern, "git push origin HEAD") for pattern in FORBIDDEN))


class ActionPinTests(unittest.TestCase):
    """Owner decision: every action is named by a version tag, never a commit hash. The tag is the exact release of the
    major (`@v8.0.2`) that .github/workflows/actions.lock records with its commit."""

    def test_every_action_is_pinned_to_a_major_version(self):
        for path in sorted(WORKFLOWS.glob("*.y*ml")):
            for ref in re.findall(r"(?m)^\s*-?\s*uses:\s*(\S+)", path.read_text(encoding="utf-8")):
                if ref.startswith("./"):
                    continue
                with self.subTest(workflow=path.name, uses=ref):
                    self.assertRegex(ref, r"^[\w.-]+/[\w./-]+@v\d+(\.\d+){0,2}$")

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
                self.assertIn(action_major(ref), ALLOWED_ACTIONS)
        used_majors = {}
        for ref in used:
            name, _, major = action_major(ref).partition("@")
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
        phone = "--elsewhere UITests-iPad.xctestplan --local-only Scripts/ui-tests/local-only.json"
        self.assertEqual(self.document["jobs"]["run"]["strategy"]["matrix"]["include"], [
            {"name": "iphone 1 of 3", "family": "iphone", "shard": 1, "shards": 3, "plan": "UITests",
             "accounting": phone},
            {"name": "iphone 2 of 3", "family": "iphone", "shard": 2, "shards": 3, "plan": "UITests",
             "accounting": phone},
            {"name": "iphone 3 of 3", "family": "iphone", "shard": 3, "shards": 3, "plan": "UITests",
             "accounting": phone},
            {"name": "ipad", "family": "ipad", "shard": 1, "shards": 1, "plan": "UITests-iPad",
             "accounting": "--expect UITests-iPad.xctestplan"},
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
        self.assertEqual(run.count('attempt 1 ${shard_arguments[@]+"${shard_arguments[@]}"} || status=$?'), 1)
        self.assertEqual(run.count('attempt 2 ${shard_arguments[@]+"${shard_arguments[@]}"} || status=$?'), 1)
        self.assertIn('snapshot_infra.py --status "$status" "$RUNNER_TEMP/ui/xcodebuild-1.log"', run)
        self.assertLess(run.index("snapshot_infra.py --status"), run.index("attempt 2 "))

    def test_a_failed_run_gets_one_lifecycle_rerun_and_never_after_a_lost_one(self):
        run = code(step_named(self.document, "Run the UI tests")["run"])
        # The three attempts, in the one place each: the first, the simulator-loss retry, the lifecycle rerun.
        self.assertEqual(re.findall(r"^\s*attempt (\S+)", run, re.MULTILINE), ["1", "2", "rerun"])
        self.assertEqual(run.count('attempt rerun "${only[@]}" || status=$?'), 1)
        # An `elif` of the loss retry's `if`: the two paths cannot both run, so one extra attempt in all.
        loss = run.index('if [ "$status" != 0 ] &&')
        lost = run.index("attempt 2 ")
        elif_ = run.index('elif [ "$status" != 0 ]; then')
        rerun = run.index('attempt rerun "${only[@]}" || status=$?')
        self.assertLess(loss, lost)
        self.assertLess(lost, elif_)
        self.assertLess(elif_, rerun)
        self.assertEqual(run.count("elif "), 2)
        self.assertEqual(run[lost:elif_].count("attempt 2 "), 1)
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
        self.assertEqual(run.count("--selection-out"), 1)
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
        # The load average counts the simulators' idle daemons; the processor's idle share is read on its own, with
        # the three busiest processes from the same `top` (19-50), which the memory-largest list could not name.
        self.assertIn("top -l 2 -n 3 -o cpu -s 1 -stats command,cpu", run)
        self.assertIn('"busiest ${busiest}"', run)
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
        for name, reading in (("idle", "reading"), ("free", "free"), ("render", "render"), ("largest", "largest")):
            with self.subTest(timed=name):
                self.assertLess(health.index(f"{reading}=$("), health.index(f"{name}_took=$((SECONDS - began))"))
                self.assertIn(f"${{{name}_took}} s", health)
        self.assertLess(health.index("idle=${reading%%|*}"), health.index("busiest=${reading#*|}"))
        self.assertLess(run.index("health &"), run.index("attempt 1 "))
        self.assertLess(run.index("attempt 2 "), run.index('kill "$health"'))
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
        # Each shard's own artifact: the shards of one family do not overwrite each other.
        self.assertEqual(upload["with"]["name"], "ui-tests-${{ matrix.family }}-${{ matrix.shard }}")
        for path in ("xcodebuild-*.log", "runner.log", "simulator-exits.log", "app-route-timing.log", "tests.json",
                     "tests-rerun.json", "attempt-1-tests.json", "lifecycle-rerun.json", "attempt-*.xcresult",
                     "terminate-latency.json", "shard-classes.txt", "lost/**"):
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


    # 19-50: the runner's stability.

    def test_the_iphone_leg_is_three_shards_each_set_up_alike_and_the_split_is_checked_first(self):
        include = self.document["jobs"]["run"]["strategy"]["matrix"]["include"]
        phone = [entry for entry in include if entry["family"] == "iphone"]
        self.assertEqual([entry["shard"] for entry in phone], [1, 2, 3])
        self.assertEqual({entry["shards"] for entry in phone}, {3})
        self.assertEqual({entry["plan"] for entry in phone}, {"UITests"})
        # One job definition for every leg: the same steps set each shard up.
        self.assertEqual(len(self.document["jobs"]), 2)
        run = code(step_named(self.document, "Run the UI tests")["run"])
        self.assertIn('python3 Scripts/ui-tests/shards.py select --shards "$SHARDS" --shard "$SHARD"', run)
        self.assertIn('python3 Scripts/ui-tests/shards.py classes --shards "$SHARDS" --shard "$SHARD"', run)
        env = step_named(self.document, "Run the UI tests")["env"]
        self.assertEqual(env, {"SHARD": "${{ matrix.shard }}", "SHARDS": "${{ matrix.shards }}"})
        # The shard's classes reach the first attempt and the retry of a lost one, never the lifecycle rerun, which
        # names single tests, and the report reads the same classes.
        self.assertEqual(run.count("${shard_arguments[@]+"), 2)
        self.assertNotIn("shard_arguments", run[run.index("attempt rerun"):])
        report = code(step_named(self.document, "Report")["run"])
        self.assertIn('shard=(--shard-classes "$RUNNER_TEMP/ui/shard-classes.txt")', report)
        self.assertIn('${shard[@]+"${shard[@]}"}', report)
        check = code(step_named(self.document, "Check the iPhone shards")["run"])
        self.assertIn(f"shards.py check --shards {len(phone)}", check)
        self.assertIn(f"shards.py table --shards {len(phone)}", check)
        names = [step.get("name") for step in self.document["jobs"]["build"]["steps"]]
        self.assertLess(names.index("Check the iPhone shards"), names.index("Build for testing"))
        self.assertEqual(self.document["jobs"]["run"]["name"], "${{ matrix.name }}")

    def test_the_shard_split_is_made_by_the_scripts_tests_and_run_by_the_build_job(self):
        for path in ("shards.py", "test_shards.py", "class-durations.json", "terminate_latency.py",
                     "test_terminate_latency.py", "quiet-services.json", "quiet-simulator.sh",
                     "test_quiet_services.py"):
            self.assertTrue((ROOT / "Scripts/ui-tests" / path).is_file(), path)

    def test_the_simulator_is_waited_for_by_event_and_its_unused_services_are_off_before_the_first_test(self):
        names = [step.get("name") for step in self.document["jobs"]["run"]["steps"]]
        name = "Wait for the simulator's boot and quiet its services"
        self.assertLess(names.index("Create the simulator"), names.index(name))
        self.assertLess(names.index(name), names.index("Run the UI tests"))
        run = code(step_named(self.document, name)["run"])
        self.assertIn('Scripts/ui-tests/quiet-simulator.sh "$UDID" Scripts/ui-tests/quiet-services.json', run)
        self.assertNotIn("sleep", run)
        script = (ROOT / "Scripts/ui-tests/quiet-simulator.sh").read_text(encoding="utf-8")
        self.assertIn('xcrun simctl bootstatus "$udid" -b', script)
        self.assertNotIn("sleep \"", script.replace("(sleep \"$seconds\"", ""))
        # Only this workflow switches services off: the screenshot workflows keep the pinned environment.
        for path in sorted(WORKFLOWS.glob("*.y*ml")):
            if path.name != "ui-tests.yml":
                with self.subTest(workflow=path.name):
                    self.assertNotIn("quiet-simulator.sh", path.read_text(encoding="utf-8"))
        # No service is kept off by a means the simulator does not document: only `launchctl` through `simctl spawn`.
        self.assertNotIn("defaults write com.apple.springboard", run)

    def test_the_terminate_latency_and_the_reruns_are_in_the_summary_and_the_artifacts(self):
        names = [step.get("name") for step in self.document["jobs"]["run"]["steps"]]
        step = step_named(self.document, "Record the terminate latency")
        self.assertEqual(step["if"], "always()")
        self.assertLess(names.index("Report"), names.index("Record the terminate latency"))
        self.assertLess(names.index("Record the terminate latency"), names.index("Upload the logs and results"))
        run = code(step["run"])
        self.assertIn("python3 Scripts/ui-tests/terminate_latency.py", run)
        self.assertIn('--rerun-selection "$RUNNER_TEMP/ui/lifecycle-rerun.json"', run)
        self.assertIn('--json "$RUNNER_TEMP/ui/terminate-latency.json"', run)
        self.assertIn('"$RUNNER_TEMP"/ui/xcodebuild-*.log', run)
        self.assertIn('tee -a "$GITHUB_STEP_SUMMARY"', run)
        self.assertIn("::warning::", run)

    def test_a_lost_simulator_leaves_its_logs_crash_reports_and_a_spindump(self):
        names = [step.get("name") for step in self.document["jobs"]["run"]["steps"]]
        step = step_named(self.document, "Collect the logs of a lost simulator")
        self.assertIn("steps.tests.outputs.lost == 'true'", step["if"])
        self.assertIn("always()", step["if"])
        self.assertLess(names.index("Collect the logs of a lost simulator"), names.index("Upload the logs and results"))
        run = code(step["run"])
        for needed in ("Library/Logs/CoreSimulator/CoreSimulator.log", "Library/Logs/CoreSimulator/$UDID",
                       "Library/Logs/DiagnosticReports", "*.ips", "*.spin", "sudo spindump -noTarget"):
            self.assertIn(needed, run)
        # The run step says when it lost the simulator or the runner, by what the log says.
        tests = code(step_named(self.document, "Run the UI tests")["run"])
        self.assertIn('echo "lost=true" >> "$GITHUB_OUTPUT"', tests)
        for phrase in ("Restarting after unexpected exit, crash, or test timeout", "device is not booted",
                       "Bad or unknown session"):
            self.assertIn(phrase, tests)

    def test_the_s1_lifecycle_rerun_is_unchanged(self):
        # 19-50 adds diagnostics and splits the leg; the rerun is as the owner approved it.
        run = code(step_named(self.document, "Run the UI tests")["run"])
        self.assertEqual(run.count("lifecycle_rerun.py"), 1)
        self.assertEqual(run.count("attempt rerun"), 1)
        for flag in NoTestRetryTests.FLAGS:
            self.assertNotIn(flag, self.text)

    def test_a_simulator_that_cannot_be_set_up_again_is_infra_and_gets_no_second_run(self):
        # `hosted-simulator.sh settings` boots the device again and fails when the boot reset a switch: the next
        # test would start on a simulator that answers its first query with kAXError -25218, which is not the
        # test's failure. Both callers act on that status; neither swallows it, retries it or runs on.
        run = code(step_named(self.document, "Run the UI tests")["run"])
        settings = 'Scripts/visual/hosted-simulator.sh settings "$UDID"'
        self.assertEqual(run.count(settings), 2)
        self.assertEqual(run.count(settings + " || true"), 0)
        self.assertNotIn("settings || ", run)
        self.assertEqual(run.count("if " + settings + "; then"), 2)
        # The status of attempt 1 is kept (so the job fails) unless the run is made: `status=0` and the run are in
        # the branch that follows the successful setup, and the branch after `else` holds neither.
        branches = []
        at = 0
        for call in ("attempt 2 ", "attempt rerun "):
            opened = run.index("if " + settings + "; then", at)
            started = run.index("\n", opened)
            divider = run.index("else\n", started)
            closed = run.index("fi\n", divider)
            then_branch, else_branch = run[started:divider], run[divider:closed]
            branches.append(then_branch)
            at = closed
            with self.subTest(run=call.strip()):
                self.assertEqual(then_branch.count(call), 1)
                self.assertIn("status=0\n", then_branch)
                self.assertLess(then_branch.index("status=0"), then_branch.index(call))
                self.assertNotIn("status=0", else_branch)
                self.assertNotRegex(else_branch, r"(?m)^\s*attempt (2|rerun)\b")
                self.assertNotIn("sleep", else_branch)
                self.assertNotIn("Scripts/visual/hosted-simulator.sh settings \"$UDID\"", else_branch)
                # Said as the infra it is, in the log and in the summary, like the broken environment of more than
                # three lifecycle failures, and the lost simulator's logs are collected.
                self.assertIn("::error::UI tests (${{ matrix.name }}): ", else_branch)
                self.assertNotIn("::error::", then_branch)
                self.assertIn("(infra)", else_branch)
                self.assertIn("**Infra:**", else_branch)
                self.assertIn('>> "$GITHUB_STEP_SUMMARY"', else_branch)
                self.assertIn('echo "lost=true" >> "$GITHUB_OUTPUT"', run[:closed])
        # The account names the first attempt's bundle and the rerun only when the rerun is made.
        rerun_branch = branches[1]
        self.assertIn('echo "first=$RUNNER_TEMP/ui/attempt-1.xcresult" >> "$GITHUB_OUTPUT"', rerun_branch)
        self.assertIn('echo "rerun=true" >> "$GITHUB_OUTPUT"', rerun_branch)
        self.assertEqual(run.count('echo "rerun=true"'), 1)
        self.assertEqual(run.count('echo "retried=true"'), 1)
        self.assertIn('echo "retried=true" >> "$GITHUB_OUTPUT"', branches[0])
        # "once more" is said only once the setup has worked and the second attempt is about to run.
        self.assertEqual(run.count("lost to the simulator ($reason); once more"), 1)
        self.assertIn("lost to the simulator ($reason); once more", branches[0])
        # The job still ends with the status of the attempt that ran last, attempt 1's when none was made.
        self.assertIn('exit "$status"', run)
        # No retry of the setup: one call each (counted above), and no wait in the part of the step that runs it.
        self.assertNotIn("sleep", run[run.index("attempt 1 ${shard"):run.index('kill "$health"')])

    def test_the_services_quieted_before_the_tests_are_not_quieted_again_after_a_reboot(self):
        # Measured on a local iPhone Air and a local iPad Pro (iOS 27.2): after `quiet-simulator.sh` and then
        # `hosted-simulator.sh settings` (a shutdown and boot), `launchctl print-disabled user/501` still lists the
        # four services as disabled and `launchctl list` does not list them, so the reboot ends nothing the quiet
        # step did and neither rerun path calls it again. If that measurement changes, this test is the place to
        # make the rerun paths call quiet-simulator.sh after `settings`.
        run = code(step_named(self.document, "Run the UI tests")["run"])
        self.assertNotIn("quiet-simulator.sh", run)
        source = self.path.read_text(encoding="utf-8")
        header = source[:source.index("\non:")]
        self.assertIn("stay off through that boot", header)
        self.assertIn("no second attempt and no rerun", header)
        quiet = (ROOT / "Scripts/ui-tests/quiet-simulator.sh").read_text(encoding="utf-8")
        self.assertIn('launchctl disable "user/$SIMULATOR_UID/$label"', quiet)
        self.assertLess(quiet.index("launchctl disable"), quiet.index("launchctl bootout"))
        self.assertIn("kept by the device across a boot", quiet)
        # `settings` reboots and reads the switches back; its failure is what the run step reports.
        hosted = (ROOT / "Scripts/visual/hosted-simulator.sh").read_text(encoding="utf-8")
        body = hosted[hosted.index("\nsettings() {"):hosted.index("\n# After a failed attempt")]
        self.assertIn('reboot "$1" || return 1', body)
        self.assertIn('check_settings "$1"', body)

    def test_the_steps_limits_leave_the_job_time_to_upload(self):
        job = self.document["jobs"]["run"]
        self.assertEqual(step_named(self.document, "Run the UI tests")["timeout-minutes"], 180)
        self.assertLess(sum(step.get("timeout-minutes", 0) for step in job["steps"]), job["timeout-minutes"])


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


@unittest.skipUnless(RUBY, "ruby is not installed")
class RequiredChecksDispatchTests(unittest.TestCase):
    """The dependency pull request gets the required checks (T-21-56).

    The workflow token starts no run for the pull request it opens, so a small job dispatches `platforms.yml` on the
    pull request's branch, the one event that token may start. The job holds only `actions: write`, checks nothing out
    and runs no repository code, and takes the branch from the action's output through `env`.
    """

    # The contexts both rulesets require (`develop branch` and `main branch`, read with `gh api`).
    REQUIRED_CHECKS = {"Build macOS", "Build visionOS"}

    @classmethod
    def setUpClass(cls):
        cls.path = WORKFLOWS / "dependencies.yml"
        cls.text = cls.path.read_text(encoding="utf-8")
        cls.document = load(cls.path)
        cls.job = cls.document["jobs"]["RequiredChecks"]
        cls.step = cls.job["steps"][0]

    def test_the_job_is_named_and_runs_on_the_hosted_linux_runner(self):
        self.assertEqual(self.job["name"], "Start the required checks")
        self.assertEqual(self.job["runs-on"], "ubuntu-latest")
        self.assertEqual(self.job["timeout-minutes"], 10)
        self.assertEqual(sorted(self.document["jobs"]), ["RequiredChecks", "dependencies"])

    def test_the_job_holds_only_the_permission_to_dispatch(self):
        self.assertEqual(self.job["permissions"], {"actions": "write"})

    def test_the_other_job_and_the_workflow_grant_no_actions_permission(self):
        self.assertEqual(self.document["permissions"], {"contents": "write", "pull-requests": "write"})
        self.assertNotIn("permissions", self.document["jobs"]["dependencies"])

    def test_it_waits_for_the_pull_request_and_runs_only_when_one_was_created_or_updated(self):
        self.assertEqual(self.job["needs"], "dependencies")
        outputs = self.document["jobs"]["dependencies"]["outputs"]
        self.assertEqual(outputs["operation"], "${{ steps.pull-request.outputs.pull-request-operation }}")
        self.assertEqual(outputs["branch"], "${{ steps.pull-request.outputs.pull-request-branch }}")
        condition = re.sub(r"\s+", " ", self.job["if"]).strip()
        self.assertEqual(condition, "needs.dependencies.outputs.operation == 'created' || "
                                    "needs.dependencies.outputs.operation == 'updated'")
        self.assertEqual(self.document["jobs"]["dependencies"]["steps"][-1]["id"], "pull-request")

    def test_the_job_checks_nothing_out_and_runs_no_repository_code(self):
        self.assertEqual(len(self.job["steps"]), 1)
        self.assertNotIn("uses", self.step)
        self.assertNotIn("actions/checkout", prose(json.dumps(self.job)))
        self.assertNotIn("working-directory", self.step)
        lines = code(self.step["run"])
        for pattern in (r"\bpython3?\b", r"\bswift\b", r"\bxcodebuild\b", r"\./", r"\bsource\b", r"\bmake\b"):
            with self.subTest(pattern=pattern):
                self.assertIsNone(re.search(pattern, lines))

    def test_the_step_dispatches_platforms_on_the_branch_taken_from_env(self):
        self.assertEqual(self.step["env"], {"GH_TOKEN": "${{ github.token }}",
                                            "BRANCH": "${{ needs.dependencies.outputs.branch }}"})
        lines = code(self.step["run"])
        self.assertIn("set -euo pipefail", lines)
        self.assertIn('gh workflow run platforms.yml --repo "$GITHUB_REPOSITORY" --ref "$BRANCH"', lines)
        self.assertIn('[ -z "$BRANCH" ]', lines)
        self.assertLess(lines.index('[ -z "$BRANCH" ]'), lines.index("gh workflow run"))
        # No expression is interpolated into the script, so no output can become shell text.
        self.assertNotIn("${{", self.step["run"])
        self.assertEqual(len(re.findall(r"\bgh\s+workflow\s+run\b", self.text)), 1)

    def test_every_workflow_it_dispatches_accepts_a_dispatch(self):
        dispatched = re.findall(r"\bgh\s+workflow\s+run\s+(\S+)", code(self.step["run"]))
        self.assertEqual(dispatched, ["platforms.yml"])
        for name in dispatched:
            with self.subTest(workflow=name):
                document = load(WORKFLOWS / name)
                triggers = document.get("on", document.get(True, document.get("true")))
                self.assertIn("workflow_dispatch", triggers)

    def test_the_dispatched_workflow_reports_exactly_the_required_checks(self):
        document = load(WORKFLOWS / "platforms.yml")
        names = {job["name"] for job in document["jobs"].values()}
        self.assertEqual(names, self.REQUIRED_CHECKS)
        self.assertEqual(len(document["jobs"]), len(self.REQUIRED_CHECKS))

    def test_the_workflow_names_no_secret(self):
        self.assertNotIn("secrets.", self.text)
        for token in re.findall(r"\$\{\{\s*([^}]*?)\s*\}\}", self.text):
            with self.subTest(expression=token):
                self.assertNotIn("secrets", token)

    def test_a_comment_says_why_the_dispatch_is_needed(self):
        above = self.text.split("  RequiredChecks:")[0].splitlines()
        comment = prose("\n".join(line for line in above[-12:] if line.lstrip().startswith("#")))
        self.assertIn("starts no run", comment)
        self.assertIn("Build macOS", comment)
        self.assertIn("Build visionOS", comment)
        self.assertIn("workflow_dispatch", comment)


class NoTestRetryTests(unittest.TestCase):
    """No workflow asks xcodebuild to run a test a second time. A test that passes on its retry is a flaky test, and
    the retry hides it: until 2026-11-16 the UI test plans ran a failing test up to three times and the screenshot
    check's policy job twice, and three of that job's four passing runs passed by it. The reruns there are, both owner
    approved, a second invocation of only the tests that failed in a way that is not the test's: ui-tests.yml's
    lifecycle rerun, of the tests whose every failure was an app-lifecycle operation, and test.yml's rerun of a test
    whose runner never started (Scripts/ui-tests/lifecycle_rerun.py, FeatureTestRerunTests); they use none of these
    flags. The plans' side of this is Scripts/ui-tests/test_report.py."""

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


@unittest.skipUnless(RUBY, "ruby is not installed")
class MacReleaseWorkflowTests(unittest.TestCase):
    MAC_SECRETS = {
        "APPLE_DEVELOPER_ID_CERTIFICATE",
        "APPLE_DEVELOPER_ID_CERTIFICATE_PASSWORD",
        "APPLE_TEAM_ID",
        "APP_STORE_CONNECT_NOTARY_KEY_ID",
        "APP_STORE_CONNECT_NOTARY_ISSUER_ID",
        "APP_STORE_CONNECT_NOTARY_PRIVATE_KEY",
        "SPARKLE_EDDSA_PRIVATE_KEY",
        "TELEMETRYDECK_APP_ID",
        "TELEMETRYDECK_SALT",
        "SENTRY_DSN",
        "AIRFEEDBACK_APP_KEY",
        "SENTRY_AUTH_TOKEN",
        "DEPLOY_KEY",
    }

    @classmethod
    def setUpClass(cls):
        cls.deploy = load(WORKFLOWS / "deploy.yml")
        cls.mac = load(WORKFLOWS / "mac-release.yml")
        cls.build_job = cls.mac["jobs"]["BuildMac"]
        cls.publish_job = cls.mac["jobs"]["PublishMac"]
        cls.text = (WORKFLOWS / "mac-release.yml").read_text(encoding="utf-8")

    def test_environment_dispatch_defaults_and_publish_gate(self):
        self.assertEqual(self.build_job["environment"], "mac-distribution")
        self.assertEqual(self.publish_job["environment"], "mac-distribution")
        triggers = self.mac.get("on", self.mac.get("true"))
        dispatch_inputs = triggers["workflow_dispatch"]["inputs"]
        self.assertIs(dispatch_inputs["dry_run"]["default"], True)
        self.assertEqual(dispatch_inputs["signing_mode"]["default"], "adhoc")
        self.assertEqual(
            self.publish_job["if"],
            "${{ !inputs.dry_run && inputs.signing_mode == 'developer-id' }}",
        )

    def test_secret_isolation_and_explicit_secret_forwarding(self):
        triggers = self.mac.get("on", self.mac.get("true"))
        call_secrets = set(triggers["workflow_call"]["secrets"])
        self.assertEqual(call_secrets, self.MAC_SECRETS)
        self.assertEqual(set(self.deploy["jobs"]["Mac"]["secrets"]), self.MAC_SECRETS)

        self.assertNotIn("env", self.build_job)
        archive_step = step_named(self.build_job, "Xcode archive")
        archive_json = json.dumps(archive_step)
        for forbidden in (
            "APP_STORE_CONNECT_NOTARY_PRIVATE_KEY",
            "SPARKLE_EDDSA_PRIVATE_KEY",
            "DEPLOY_KEY",
        ):
            self.assertNotIn(forbidden, archive_json)

        build_json = json.dumps(self.build_job)
        self.assertNotIn("DEPLOY_KEY", build_json)

        checkout_publish = step_named(self.publish_job, "Checkout")
        self.assertEqual(checkout_publish["with"]["ssh-key"], "${{ secrets.DEPLOY_KEY }}")
        self.assertNotIn("xcodebuild", code(json.dumps(self.publish_job)))

    def test_teardown_steps_and_no_post_signing_restamp(self):
        for step_name in ("Tear down signing and Notary key", "Remove Sparkle EdDSA private key"):
            self.assertEqual(step_named(self.build_job, step_name)["if"], "always()")
        self.assertNotIn("package-channel.sh", self.text)
        self.assertEqual(
            self.mac["env"]["DEVELOPER_DIR"],
            "/Applications/Xcode_27.3.app/Contents/Developer",
        )

    def test_macos_plist_verifications_and_dsym_upload_precede_export(self):
        names = [step.get("name") for step in self.build_job["steps"]]
        verify_analytics = names.index("Verify analytics credentials")
        verify_dsn = names.index("Verify crash reporting DSN")
        verify_key = names.index("Verify AirFeedback App Key")
        upload_dsyms = names.index("Upload dSYMs")
        keep_dsyms = names.index("Keep the dSYMs")
        export_step = names.index("Export .app")
        self.assertEqual(verify_dsn, verify_analytics + 1)
        self.assertEqual(verify_key, verify_dsn + 1)
        self.assertLess(verify_key, upload_dsyms)
        self.assertEqual(keep_dsyms, upload_dsyms + 1)
        self.assertLess(keep_dsyms, export_step)

        for name in ("Verify analytics credentials", "Verify crash reporting DSN", "Verify AirFeedback App Key"):
            run = code(step_named(self.build_job, name)["run"])
            self.assertIn("$MAC_ARCHIVE_PATH/Products/Applications/$SCHEME_NAME.app/Contents/Info.plist", run)

        keep = step_named(self.build_job, "Keep the dSYMs")
        self.assertEqual(keep["with"]["name"], "EhPanda-macOS-dSYMs")
        self.assertEqual(keep["with"]["path"], "${{ env.MAC_ARCHIVE_PATH }}/dSYMs")


if __name__ == "__main__":
    unittest.main()
