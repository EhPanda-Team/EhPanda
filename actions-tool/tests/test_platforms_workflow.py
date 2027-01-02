"""The Platforms workflow's shape (Phase 21 D-04 to D-07, D-17, D-18, D-20, D-26): two jobs named `Build macOS` and
`Build visionOS` that the rulesets name as required checks, run on every push, on dispatch and on every pull request
(Phase 21 option C: no job condition, so no copy of a job is ever skipped), honor no commit-message skip, and carry no
filter and no cancelling group.

The YAML is read with the loader of `test_workflows.py` (Ruby's standard library), which reads the `on:` key as `true`.
"""

import pathlib
import re
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

from test_workflows import RUBY, WORKFLOWS, action_major, code, load, step_named

PATH = WORKFLOWS / "platforms.yml"

JOBS = {"Build macOS": "macos", "Build visionOS": "visionos"}


def jobs_by_name(document):
    return {job["name"]: job for job in document["jobs"].values()}


@unittest.skipUnless(RUBY, "ruby is not installed")
class PlatformsWorkflowTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.text = PATH.read_text(encoding="utf-8")
        cls.document = load(PATH)
        cls.jobs = jobs_by_name(cls.document)

    def triggers(self):
        return self.document.get("on", self.document.get(True, self.document.get("true")))

    def test_the_workflow_is_named_platforms(self):
        self.assertEqual(self.document["name"], "Platforms")

    def test_it_runs_on_every_branch_push_on_dispatch_and_on_pull_requests_and_nothing_else(self):
        self.assertEqual(self.triggers(),
                         {"push": {"branches": ["**"]}, "workflow_dispatch": None, "pull_request": None})

    def test_a_pull_request_never_uses_the_target_event_with_secrets(self):
        self.assertNotIn("pull_request_target", self.text)
        self.assertNotIn("secrets.", self.text)
        self.assertEqual(self.document["permissions"], {"contents": "read"})

    def test_the_job_names_are_the_required_check_names(self):
        self.assertEqual(sorted(self.jobs), ["Build macOS", "Build visionOS"])
        self.assertEqual(len(self.document["jobs"]), 2)
        names = re.findall(r"(?m)^ +name: (Build (?:macOS|visionOS))$", self.text)
        self.assertEqual(names, ["Build macOS", "Build visionOS"])

    def test_no_job_has_a_condition_so_every_pull_request_builds(self):
        # Option C: a job that its condition skips reports "Success" for a required check, so none may carry one.
        for name, job in self.jobs.items():
            with self.subTest(job=name):
                self.assertNotIn("if", job)
        self.assertNotIn("github.event_name", self.text)
        self.assertNotIn("update-dependencies", self.text)

    def test_no_step_reads_a_commit_message(self):
        for name, job in self.jobs.items():
            with self.subTest(job=name):
                for step in job["steps"]:
                    for text in (step.get("if", ""), step.get("run", "")):
                        cleaned = re.sub(r"-skip(?:Macro|PackagePlugin)Validation\b", "", text)
                        self.assertNotRegex(cleaned, r"(?i)skip|message|head_commit")

    def test_the_file_has_no_skip_marker_no_commit_message_field_no_filter_and_no_group(self):
        # The whole file is read, comments included, so a comment cannot quote what the workflow must not honor.
        for pattern in (r"\[skip", r"head_commit", r"commits\.", r"(?i)paths(-ignore)?\s*:",
                        r"(?i)branches-ignore\s*:", r"(?i)tags(-ignore)?\s*:", r"(?i)concurrency\s*:",
                        r"(?i)cancel-in-progress", r"continue-on-error"):
            with self.subTest(pattern=pattern):
                self.assertIsNone(re.search(pattern, self.text))

    def test_the_toolchain_is_pinned_for_the_whole_run_and_not_in_a_job(self):
        self.assertEqual(self.document["env"], {"DEVELOPER_DIR": "/Applications/Xcode_27.3.app/Contents/Developer"})
        for name, job in self.jobs.items():
            with self.subTest(job=name):
                self.assertNotIn("env", job)

    def test_each_job_runs_on_the_hosted_runner_with_a_timeout(self):
        for name, job in self.jobs.items():
            with self.subTest(job=name):
                self.assertEqual(job["runs-on"], "xcode-27")
                self.assertEqual(job["timeout-minutes"], 90)

    def test_each_job_runs_the_build_check_for_its_platform(self):
        for name, platform in JOBS.items():
            with self.subTest(job=name):
                commands = [code(step["run"]).strip() for step in self.jobs[name]["steps"] if "run" in step]
                build = (f'python3 Scripts/lint/platform_build_check.py --platform {platform} '
                         '--output "$RUNNER_TEMP/platforms"')
                self.assertIn(build, commands)
                other = next(value for value in JOBS.values() if value != platform)
                self.assertFalse([command for command in commands if f"--platform {other}" in command])

    def test_each_job_checks_out_shows_the_xcode_version_then_builds_then_uploads_the_logs(self):
        for name in JOBS:
            with self.subTest(job=name):
                steps = self.jobs[name]["steps"]
                self.assertEqual(action_major(steps[0]["uses"]), "actions/checkout@v7")
                # The visionOS job first downloads the visionOS platform, which the image does not carry with
                # Xcode 27.3.
                offset = 2 if name == "Build visionOS" else 1
                self.assertEqual(steps[offset]["run"], "xcodebuild -version")
                self.assertIn("platform_build_check.py", steps[offset + 1]["run"])
                expected_steps = offset + 4
                self.assertEqual(len(steps), expected_steps)
                test_run = code(steps[offset + 2]["run"])
                if name == "Build macOS":
                    self.assertIn("-scheme EhPanda-macOS", test_run)
                    self.assertIn("-testPlan FeatureTests-macOS", test_run)
                    self.assertIn('-destination "platform=macOS"', test_run)
                    self.assertIn("CODE_SIGNING_ALLOWED=NO", test_run)
                else:
                    self.assertIn("-scheme EhPanda-visionOS", test_run)
                    self.assertIn("-testPlan FeatureTests-visionOS", test_run)
                    self.assertIn('-destination "platform=visionOS Simulator,name=Apple Vision Pro"', test_run)
                    self.assertIn('-resultBundlePath "$RUNNER_TEMP/platforms/FeatureTests-visionOS.xcresult"', test_run)
                    self.assertIn("CODE_SIGNING_ALLOWED=NO", test_run)

    def test_only_the_visionos_job_downloads_a_platform_and_it_downloads_the_xcode_27_3_one(self):
        macos = [step for step in self.jobs["Build macOS"]["steps"] if "downloadPlatform" in str(step)]
        self.assertEqual(macos, [])
        step = self.jobs["Build visionOS"]["steps"][1]
        self.assertEqual(action_major(step["uses"]), "nick-fields/retry@v4")
        self.assertEqual(step["with"]["command"], "xcodebuild -downloadPlatform visionOS -buildVersion 27.3")

    def test_each_checkout_keeps_no_token(self):
        # The jobs never push, and the build runs package plugins and macros, so no token stays in the checkout's git
        # configuration.
        for name in JOBS:
            with self.subTest(job=name):
                first = self.jobs[name]["steps"][0]
                self.assertEqual(action_major(first["uses"]), "actions/checkout@v7")
                self.assertEqual(first["with"], {"persist-credentials": False})

    def test_the_logs_are_uploaded_even_when_the_build_fails(self):
        for name, platform in JOBS.items():
            with self.subTest(job=name):
                step = step_named(self.jobs[name], "Upload logs")
                self.assertEqual(step["if"], "always()")
                self.assertEqual(action_major(step["uses"]), "actions/upload-artifact@v7")
                self.assertEqual(step["with"]["name"], f"platforms-{platform}-logs")
                self.assertIn("${{ runner.temp }}/platforms/*.log", step["with"]["path"])

    def test_both_jobs_run_feature_tests_without_simctl_or_unittest(self):
        for name, scheme, test_plan in (
            ("Build macOS", "EhPanda-macOS", "FeatureTests-macOS"),
            ("Build visionOS", "EhPanda-visionOS", "FeatureTests-visionOS"),
        ):
            with self.subTest(job=name):
                job_code = "\n".join(
                    code(step["run"]) for step in self.jobs[name]["steps"] if "run" in step
                )
                self.assertRegex(job_code, rf"xcodebuild\s+test.*-scheme\s+{scheme}.*-testPlan\s+{test_plan}")
        self.assertIsNone(re.search(r"simctl|unittest", code(self.text)))

    def test_the_header_says_the_names_must_not_change(self):
        header = " ".join(line.lstrip("# ") for line in self.text.splitlines() if line.startswith("#"))
        self.assertIn("must not change", header)
        self.assertIn("required checks", header)

    def test_the_header_names_the_public_api_guard_the_build_step_runs(self):
        header = " ".join(line.lstrip("# ") for line in self.text.splitlines() if line.startswith("#"))
        self.assertIn("Scripts/lint/public_api_check.py", header)
        self.assertIn("UIKit or AppKit type", header)


if __name__ == "__main__":
    unittest.main()
