"""`release-tag.sh`: the read-only tag lookups of the release workflows (Phase 20 plan 20-15; D-27, T-20-35 to
T-20-37). `git` is a stand-in that answers `ls-remote` from a file and never reaches the network."""

import os
import pathlib
import re
import shutil
import stat
import subprocess
import tempfile
import unittest

from test_workflows import FORBIDDEN, code

SCRIPT = pathlib.Path(__file__).resolve().parents[1] / "release-tag.sh"
# The script has to run under the macOS runner's bash 3.2, so it is tested with the system bash when there is one.
BASH = "/bin/bash" if os.path.exists("/bin/bash") else shutil.which("bash")
SHA = "0123456789abcdef0123456789abcdef01234567"
OTHER = "fedcba9876543210fedcba9876543210fedcba98"
THIRD = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"

# Answers `git ls-remote --tags origin <pattern>...` from the lines of $FAKE_GIT_TAGS (`<sha>TAB<ref>`), as git does: a
# glob pattern also matches a peeled line (`refs/tags/<name>^{}`), while an exact ref never matches it. Every call's
# arguments are appended to $FAKE_GIT_LOG, and $FAKE_GIT_FAIL makes the call fail.
FAKE_GIT = """#!/usr/bin/env bash
printf '%s\\n' "$*" >> "$FAKE_GIT_LOG"
if [[ -n "${FAKE_GIT_FAIL:-}" ]]; then
  echo "fatal: unable to access origin" >&2
  exit 2
fi
if [[ "$1" != "ls-remote" ]]; then
  echo "unexpected git command: $*" >&2
  exit 3
fi
shift
patterns=()
for argument in "$@"; do
  case "$argument" in
    --tags | origin) ;;
    *) patterns+=("$argument") ;;
  esac
done
while IFS=$'\\t' read -r sha ref; do
  [[ -n "$ref" ]] || continue
  for pattern in "${patterns[@]}"; do
    if [[ "$pattern" == *"*"* ]]; then
      # shellcheck disable=SC2254
      case "$ref" in $pattern) printf '%s\\t%s\\n' "$sha" "$ref"; break ;; esac
    elif [[ "$ref" == "$pattern" ]]; then
      printf '%s\\t%s\\n' "$sha" "$ref"
      break
    fi
  done
done < "$FAKE_GIT_TAGS"
"""


def tags_of(*entries):
    """`entries` as ls-remote lines: (name, sha) for a tag, (name, sha, peeled) for an annotated one."""
    lines = []
    for entry in entries:
        name, sha, *peeled = entry
        lines.append(f"{sha}\trefs/tags/{name}")
        if peeled:
            lines.append(f"{peeled[0]}\trefs/tags/{name}^{{}}")
    return "\n".join(lines) + "\n"


class ReleaseTagHarness(unittest.TestCase):
    """The fake `git` and the way the script is run; no tests of its own."""

    def setUp(self):
        self.dir = pathlib.Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.dir, True)
        git = self.dir / "git"
        git.write_text(FAKE_GIT)
        git.chmod(git.stat().st_mode | stat.S_IXUSR)
        self.log = self.dir / "git.log"
        self.tags = self.dir / "tags.txt"

    def run_script(self, *arguments, tags=(), fail=False):
        self.tags.write_text(tags_of(*tags))
        self.log.write_text("")
        env = {**os.environ, "PATH": f"{self.dir}{os.pathsep}{os.environ['PATH']}", "FAKE_GIT_LOG": str(self.log),
               "FAKE_GIT_TAGS": str(self.tags)}
        env.pop("FAKE_GIT_FAIL", None)
        if fail:
            env["FAKE_GIT_FAIL"] = "1"
        return subprocess.run([BASH, str(SCRIPT), *arguments], env=env, capture_output=True, text=True)

    def calls(self):
        return self.log.read_text().splitlines()


class BetaTagTests(ReleaseTagHarness):
    def beta(self, *tags, version="3.1.0", commit=SHA):
        result = self.run_script("beta", version, commit, tags=tags)
        self.assertEqual(result.returncode, 0, result.stderr)
        return result.stdout.strip()

    def test_the_first_beta_of_a_version_is_number_one(self):
        self.assertEqual(self.beta(), "3.1.0-beta.1")

    def test_the_next_beta_is_one_above_the_highest(self):
        self.assertEqual(self.beta(("3.1.0-beta.1", OTHER), ("3.1.0-beta.2", OTHER)), "3.1.0-beta.3")

    def test_the_numbers_are_compared_as_numbers_not_as_text(self):
        self.assertEqual(self.beta(("3.1.0-beta.9", OTHER), ("3.1.0-beta.10", THIRD)), "3.1.0-beta.11")

    def test_a_rerun_of_the_same_commit_keeps_its_tag(self):
        self.assertEqual(self.beta(("3.1.0-beta.2", SHA), ("3.1.0-beta.3", OTHER)), "3.1.0-beta.2")

    def test_names_that_are_not_this_versions_betas_are_not_counted(self):
        others = [("3.1.0", OTHER), ("3.10.0-beta.5", OTHER), ("v3.1.0-beta.9", OTHER), ("3.1.0-beta.x", OTHER),
                  ("3.1.0-beta.0", OTHER), ("3.1.0-beta.01", OTHER), ("3.1.0-beta.2-rc", OTHER),
                  ("3.1x0-beta.7", OTHER)]
        self.assertEqual(self.beta(*others), "3.1.0-beta.1")
        self.assertEqual(self.beta(*others, ("3.1.0-beta.4", OTHER)), "3.1.0-beta.5")

    def test_names_that_are_not_this_versions_betas_never_count_as_a_rerun(self):
        self.assertEqual(self.beta(("3.1.0-beta.2-rc", SHA), ("3.1.0", SHA)), "3.1.0-beta.1")

    def test_an_annotated_tag_counts_by_the_commit_it_names(self):
        self.assertEqual(self.beta(("3.1.0-beta.2", THIRD, SHA)), "3.1.0-beta.2")
        self.assertEqual(self.beta(("3.1.0-beta.2", SHA, OTHER)), "3.1.0-beta.3")

    def test_only_the_versions_own_beta_tags_are_asked_for(self):
        self.beta()
        self.assertEqual(self.calls(), ["ls-remote --tags origin refs/tags/3.1.0-beta.*"])


class ReleaseTagTests(ReleaseTagHarness):
    def test_a_version_with_no_tag_may_be_released(self):
        result = self.run_script("release", "3.1.0", SHA, tags=[("3.1.0-beta.1", OTHER), ("3.0.0", OTHER)])
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_a_tag_already_on_the_commit_may_be_released_again(self):
        result = self.run_script("release", "3.1.0", SHA, tags=[("3.1.0", SHA)])
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_a_tag_on_another_commit_stops_the_run_and_says_both_commits(self):
        result = self.run_script("release", "3.1.0", SHA, tags=[("3.1.0", OTHER)])
        self.assertEqual(result.returncode, 1)
        message = result.stdout + result.stderr
        self.assertIn("::error::", message)
        for needle in ("3.1.0", OTHER, SHA, "never moved"):
            self.assertIn(needle, message)

    def test_an_annotated_tag_is_the_commit_it_names(self):
        self.assertEqual(self.run_script("release", "3.1.0", SHA, tags=[("3.1.0", THIRD, SHA)]).returncode, 0)
        result = self.run_script("release", "3.1.0", SHA, tags=[("3.1.0", SHA, OTHER)])
        self.assertEqual(result.returncode, 1)
        self.assertIn(OTHER, result.stdout + result.stderr)

    def test_both_spellings_of_the_ref_are_asked_for(self):
        self.run_script("release", "3.1.0", SHA)
        self.assertEqual(self.calls(), ["ls-remote --tags origin refs/tags/3.1.0 refs/tags/3.1.0^{}"])

    def test_a_beta_tag_is_not_the_release_tag(self):
        result = self.run_script("release", "3.1.0", SHA, tags=[("3.1.0-beta.1", OTHER)])
        self.assertEqual(result.returncode, 0, result.stderr)


class VerifyTagTests(ReleaseTagHarness):
    def test_a_tag_on_the_commit_passes(self):
        self.assertEqual(self.run_script("verify", "3.1.0", SHA, tags=[("3.1.0", SHA)]).returncode, 0)
        self.assertEqual(self.run_script("verify", "3.1.0-beta.2", SHA, tags=[("3.1.0-beta.2", SHA)]).returncode, 0)

    def test_an_annotated_tag_on_the_commit_passes(self):
        self.assertEqual(self.run_script("verify", "3.1.0", SHA, tags=[("3.1.0", THIRD, SHA)]).returncode, 0)

    def test_a_missing_tag_fails(self):
        result = self.run_script("verify", "3.1.0", SHA, tags=[("3.1.0-beta.1", SHA)])
        self.assertEqual(result.returncode, 1)
        self.assertIn("::error::", result.stdout + result.stderr)

    def test_a_tag_on_another_commit_fails(self):
        result = self.run_script("verify", "3.1.0", SHA, tags=[("3.1.0", OTHER)])
        self.assertEqual(result.returncode, 1)
        message = result.stdout + result.stderr
        self.assertIn("::error::", message)
        self.assertIn(OTHER, message)

    def test_an_annotated_tag_on_another_commit_fails(self):
        self.assertEqual(self.run_script("verify", "3.1.0", SHA, tags=[("3.1.0", SHA, OTHER)]).returncode, 1)

    def test_both_spellings_of_the_ref_are_asked_for(self):
        self.run_script("verify", "3.1.0-beta.2", SHA, tags=[("3.1.0-beta.2", SHA)])
        self.assertEqual(self.calls(), ["ls-remote --tags origin refs/tags/3.1.0-beta.2 refs/tags/3.1.0-beta.2^{}"])


class RefusalTests(ReleaseTagHarness):
    def refuses(self, *arguments, **options):
        result = self.run_script(*arguments, **options)
        self.assertNotEqual(result.returncode, 0, arguments)
        self.assertIn("::error::", result.stdout + result.stderr)
        self.assertEqual(result.stdout.strip(), "", f"nothing but diagnostics may reach stdout: {result.stdout!r}")

    def test_a_malformed_version_is_refused_before_git_is_asked(self):
        for mode in ("beta", "release"):
            for version in ("3.1", "3.1.0-beta.1", "", "v3.1.0", "3.1.0\n3.1.1", "3.1.x"):
                with self.subTest(mode=mode, version=version):
                    self.refuses(mode, version, SHA)
                    self.assertEqual(self.calls(), [])

    def test_a_malformed_commit_is_refused(self):
        for mode, name in (("beta", "3.1.0"), ("release", "3.1.0"), ("verify", "3.1.0")):
            for commit in ("", "abc123", SHA.upper(), SHA + "0", "HEAD", SHA[:-1] + "g"):
                with self.subTest(mode=mode, commit=commit):
                    self.refuses(mode, name, commit)
                    self.assertEqual(self.calls(), [])

    def test_a_malformed_verify_tag_is_refused(self):
        for tag in ("", "3.1", "v3.1.0", "3.1.0-beta.0", "3.1.0-beta.01", "3.1.0-beta.x", "3.1.0-rc.1", "3.1.0-beta.1-rc"):
            with self.subTest(tag=tag):
                self.refuses("verify", tag, SHA)
                self.assertEqual(self.calls(), [])

    def test_an_unknown_subcommand_is_refused(self):
        for mode in ("", "create", "tag", "delete"):
            with self.subTest(mode=mode):
                self.refuses(mode, "3.1.0", SHA)

    def test_a_failing_ls_remote_fails_every_subcommand_without_a_tag(self):
        for mode, name in (("beta", "3.1.0"), ("release", "3.1.0"), ("verify", "3.1.0")):
            with self.subTest(mode=mode):
                self.refuses(mode, name, SHA, fail=True)


class ReadOnlyTests(ReleaseTagHarness):
    def test_git_is_only_ever_asked_to_list_remote_tags(self):
        runs = (("beta", "3.1.0"), ("release", "3.1.0"), ("verify", "3.1.0"), ("verify", "3.1.0-beta.1"))
        for mode, name in runs:
            self.run_script(mode, name, SHA, tags=[("3.1.0", OTHER), ("3.1.0-beta.1", SHA)])
            for call in self.calls():
                with self.subTest(mode=mode, call=call):
                    self.assertRegex(call, r"^ls-remote --tags origin refs/tags/\S+( refs/tags/\S+)?$")

    def test_the_script_contains_no_tag_write_and_no_forbidden_command(self):
        text = SCRIPT.read_text(encoding="utf-8")
        self.assertIn("git ls-remote --tags origin", text)
        lines = code(text)
        for pattern in FORBIDDEN:
            with self.subTest(pattern=pattern):
                self.assertIsNone(re.search(pattern, lines))
        for command in (r"\bgit\s+push\b", r"\bgit\s+tag\b", r"\bgh\s"):
            with self.subTest(command=command):
                self.assertIsNone(re.search(command, lines))

    def test_the_script_is_executable_like_the_other_scripts(self):
        self.assertTrue(os.access(SCRIPT, os.X_OK))


if __name__ == "__main__":
    unittest.main()
