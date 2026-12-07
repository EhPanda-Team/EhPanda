"""The live check's failure class and the script's failure path (19-48; 19-CONTEXT D-22).

`failure_class.py` is run on result-bundle documents, and `run-live-check.sh` is run end to end with an `xcodebuild`
and an `xcrun` that are scripts of this test, on a PATH of their own: no build, no simulator, no network. What a
failing run says goes to a public log, so the tests plant URL-like and page-like text in every place the real tools
would put it and check that none of it is printed, written or sent to `gh`.
"""
from pathlib import Path
import importlib.util
import json
import os
import shutil
import stat
import subprocess
import sys
import tempfile
import unittest

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
SCRIPT = HERE / 'run-live-check.sh'
CLASSIFIER = HERE / 'failure_class.py'
FAKE_GH = HERE / 'fake-gh/gh'
REPORTER = HERE / 'report_issues.py'

PAGES = ('frontPage', 'search', 'popular', 'toplists', 'gallery', 'reader', 'readerImage', 'tagSuggestions',
         'reportForm', 'watched', 'favorites', 'exhentai')

# Text that looks like what a failing request or a page holds.
SECRETS = ('https://e-hentai.org/g/1234567/abcdef0123/', 'Sample Gallery Title', 'session-cookie-value', '987654')


def load_module():
    spec = importlib.util.spec_from_file_location('failure_class', CLASSIFIER)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def summary(*messages, result='Failed'):
    return {'result': result, 'failedTests': len(messages), 'testFailures': [
        {'failureText': text, 'testName': 'testLivePages()', 'targetName': 'LiveCheckTests',
         'testIdentifier': 1, 'testIdentifierString': 'DailyLiveCheckTests/testLivePages()'} for text in messages]}


def build(status='succeeded', errors=0):
    return {'status': status, 'errorCount': errors, 'errors': []}


def results(recorded):
    """A results document whose first `recorded` pages are finished, `ok` (guest) or `skipped` (signed in)."""
    return {'schema': 1, 'date': '2026-12-07T04:17:00Z', 'mode': 'hosted', 'pages': [
        {'page': page, 'status': 200, 'classification': 'ok', 'expectation': None} for page in PAGES[:recorded]]}


class ClassifyTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.module = load_module()

    def line(self, summary_document, build_document, results_document):
        return self.module.line(summary_document, build_document, results_document)

    def test_no_bundle_at_all_is_a_missing_result_bundle(self):
        self.assertEqual(self.line(None, None, None), 'class=no-result-bundle recorded=0/12 stopped-in=frontPage')

    def test_a_failed_build_is_named_before_anything_else(self):
        self.assertEqual(self.line(None, build('failed', 2), None),
                         'class=build-failed recorded=0/12 stopped-in=frontPage')
        self.assertEqual(self.line(summary('Test crashed with signal term.'), build('failed', 1), results(3)),
                         'class=build-failed recorded=3/12 stopped-in=toplists')

    def test_each_runner_failure_has_its_class(self):
        cases = {
            'runner-never-started': ('The test runner hung before establishing connection.',
                                     'The test runner exited with code 1 before establishing connection.',
                                     'Failed to establish communication with the test runner'),
            'test-crashed': ('Test crashed with signal term.', 'Test crashed with signal segv.',
                             'The test runner crashed before establishing connection: Termination reason'),
            'time-allowance': ('Test exceeded execution time allowance of 10 minutes',),
            'test-failed': ('XCTAssertTrue failed', 'EHPANDA_LIVE_CHECK_OUTPUT is not set.'),
        }
        for name, messages in cases.items():
            for message in messages:
                with self.subTest(name=name, message=message):
                    self.assertEqual(self.line(summary(message), build(), results(5)),
                                     f'class={name} recorded=5/12 stopped-in=reader')

    def test_the_crash_class_is_not_the_runner_start_class(self):
        # A runner that crashed may be the code under test: it is a crash, not "never started".
        self.assertEqual(
            self.line(summary('The test runner crashed before establishing connection: x'), build(), results(0)),
            'class=test-crashed recorded=0/12 stopped-in=frontPage')

    def test_runner_never_started_needs_the_whole_message(self):
        self.assertEqual(
            self.line(summary('Something else: The test runner hung before establishing connection.'), build(),
                      results(0)),
            'class=test-failed recorded=0/12 stopped-in=frontPage')

    def test_the_first_matching_class_wins_over_a_later_message(self):
        self.assertEqual(
            self.line(summary('XCTAssertTrue failed', 'Test exceeded execution time allowance of 10 minutes'),
                      build(), results(4)),
            'class=time-allowance recorded=4/12 stopped-in=gallery')

    def test_a_bundle_without_a_failure_and_without_every_page_is_named_so(self):
        self.assertEqual(self.line(summary(result='Passed'), build(), results(9)),
                         'class=no-failure-recorded recorded=9/12 stopped-in=watched')

    def test_a_clean_bundle_with_every_page_is_finished(self):
        self.assertEqual(self.line(summary(result='Passed'), build(), results(12)),
                         'class=finished recorded=12/12 stopped-in=none')

    def test_a_failed_result_without_a_message_is_a_failed_test(self):
        self.assertEqual(self.line(summary(result='Failed'), build(), results(2)),
                         'class=test-failed recorded=2/12 stopped-in=popular')

    def test_pages_count_only_in_the_checks_own_order_and_names(self):
        document = results(3)
        document['pages'].append({'page': SECRETS[0], 'status': 200, 'classification': 'ok', 'expectation': None})
        self.assertEqual(self.line(summary('x'), build(), document), 'class=test-failed recorded=3/12 '
                                                                     'stopped-in=toplists')
        swapped = results(3)
        swapped['pages'][0], swapped['pages'][1] = swapped['pages'][1], swapped['pages'][0]
        self.assertEqual(self.line(summary('x'), build(), swapped),
                         'class=test-failed recorded=0/12 stopped-in=frontPage')

    def test_garbage_documents_are_read_as_absent(self):
        for garbage in ({'testFailures': 'x'}, [], 'text', 7, {'testFailures': [{'failureText': 5}, 'x', None]}):
            with self.subTest(garbage=garbage):
                text = self.line(garbage, garbage, {'pages': garbage})
                self.assertRegex(text, r'^class=[a-z-]+ recorded=0/12 stopped-in=frontPage$')

    def test_the_line_never_holds_what_the_documents_hold(self):
        for message in SECRETS:
            text = self.line(summary(message), build(), results(2))
            for secret in SECRETS:
                self.assertNotIn(secret, text)
        self.assertEqual(self.line(summary(SECRETS[0]), build(), results(2)),
                         'class=test-failed recorded=2/12 stopped-in=popular')

    def test_every_class_it_can_print_is_in_the_documented_vocabulary(self):
        self.assertIn('no-result-bundle', self.module.CLASSES)
        for name in self.module.CLASSES:
            self.assertIn(f'`{name}`', self.module.__doc__)

    def test_the_page_order_is_the_reporters(self):
        spec = importlib.util.spec_from_file_location('report_issues', REPORTER)
        reporter = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(reporter)
        self.assertEqual(self.module.PAGES, reporter.PAGES)

    def test_the_page_order_is_the_orders_the_swift_check_reads_them_in(self):
        source = (ROOT / 'AppPackage/Tests/LiveCheckTests/LiveCheckPage.swift').read_text()
        listed = []
        for line in source.split('enum LiveCheckPage', 1)[1].splitlines():
            if line.startswith('    case '):
                listed += [name.strip() for name in line.removeprefix('    case ').split(',')]
            elif listed and line.strip() == '':
                break
        self.assertEqual(tuple(listed), self.module.PAGES)

    def test_complete_flag(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / 'results.json'
            for recorded, expected in ((12, 0), (11, 1), (0, 1)):
                path.write_text(json.dumps(results(recorded)))
                done = subprocess.run([sys.executable, str(CLASSIFIER), '--complete', '--results', str(path)],
                                      capture_output=True, text=True)
                self.assertEqual((done.returncode, done.stdout), (expected, ''))
            path.write_text('{')
            self.assertEqual(subprocess.run([sys.executable, str(CLASSIFIER), '--complete', '--results', str(path)],
                                            capture_output=True).returncode, 1)


FAKE_XCODEBUILD = '''#!/bin/bash
# Stands in for xcodebuild: writes what the scenario says, prints noise that holds secrets, exits as told.
set -u
bundle=
while [ $# -gt 0 ]; do
    case "$1" in
        -resultBundlePath) bundle=$2; shift ;;
    esac
    shift
done
[ -n "${FAKE_BUNDLE:-}" ] && mkdir -p "$bundle"
if [ -n "${FAKE_RESULTS:-}" ]; then
    mkdir -p "$TEST_RUNNER_EHPANDA_LIVE_CHECK_OUTPUT"
    cp "$FAKE_RESULTS" "$TEST_RUNNER_EHPANDA_LIVE_CHECK_OUTPUT/results.json"
fi
echo "URL: https://e-hentai.org/g/1234567/abcdef0123/ Sample Gallery Title session-cookie-value 987654"
echo "error: nw_connection failed for https://e-hentai.org/g/1234567/abcdef0123/" >&2
echo "** TEST ${FAKE_VERDICT:-FAILED} **"
exit "${FAKE_EXIT:-65}"
'''

FAKE_XCRUN = '''#!/bin/bash
# Stands in for xcrun: answers `xcresulttool get test-results summary` and `get build-results` with the scenario's
# documents, and fails as the real tool does for a bundle that does not exist.
set -u
[ "$1" = xcresulttool ] || exit 2
[ -d "$(printf '%s\\n' "$@" | grep -A1 -x -e --path | tail -1)" ] || { echo "Error: no bundle" >&2; exit 1; }
case "$3" in
    test-results) [ -n "${FAKE_SUMMARY:-}" ] && { cat "$FAKE_SUMMARY"; exit 0; } ;;
    build-results) [ -n "${FAKE_BUILD:-}" ] && { cat "$FAKE_BUILD"; exit 0; } ;;
esac
echo "Error: unreadable" >&2
exit 1
'''


class ScriptFailurePathTests(unittest.TestCase):
    def setUp(self):
        self.directory = Path(tempfile.mkdtemp(prefix='live-check-failure-'))
        self.addCleanup(shutil.rmtree, self.directory, ignore_errors=True)
        self.bin = self.directory / 'bin'
        self.bin.mkdir()
        for name, text in (('xcodebuild', FAKE_XCODEBUILD), ('xcrun', FAKE_XCRUN)):
            tool = self.bin / name
            tool.write_text(text)
            tool.chmod(tool.stat().st_mode | stat.S_IXUSR)
        self.output = self.directory / 'output'
        self.gh_log = self.directory / 'gh.log'

    def write(self, name, document):
        path = self.directory / name
        path.write_text(json.dumps(document))
        return str(path)

    def run_script(self, mode='hosted', **environment):
        env = {key: value for key, value in os.environ.items() if not key.startswith('FAKE_')}
        env.update({'PATH': f'{self.bin}:{env["PATH"]}', 'FAKE_GH_LOG': str(self.gh_log),
                    'FAKE_GH_STATE': str(self.directory / 'gh-state.json'), 'TMPDIR': str(self.directory)})
        env.update(environment)
        arguments = [str(SCRIPT), '--mode', mode, '--repo', 'example-owner/example-repo', '--gh', str(FAKE_GH),
                     '--output', str(self.output), '--state-dir', str(self.directory / 'state'),
                     '--simulator', 'Test Phone']
        return subprocess.run(arguments, capture_output=True, text=True, env=env, timeout=120)

    def assertNothingLeaked(self, done):
        for text in (done.stdout, done.stderr, *(path.read_text() for path in self.output.glob('*'))):
            for secret in SECRETS:
                self.assertNotIn(secret, text)
        self.assertFalse(self.gh_log.exists() and self.gh_log.read_text().strip(), 'gh was called')

    def test_a_runner_that_never_started_prints_its_class_and_writes_it(self):
        done = self.run_script(
            FAKE_BUNDLE='1',
            FAKE_SUMMARY=self.write('summary.json', summary('The test runner hung before establishing connection.')),
            FAKE_BUILD=self.write('build.json', build()))
        self.assertEqual(done.returncode, 1)
        self.assertIn('did not finish: class=runner-never-started recorded=0/12 stopped-in=frontPage '
                      '(xcodebuild exit status 65)', done.stdout)
        self.assertEqual((self.output / 'failure-class.txt').read_text(),
                         'class=runner-never-started recorded=0/12 stopped-in=frontPage\n')
        self.assertFalse((self.output / 'results.json').exists())
        self.assertNothingLeaked(done)

    def test_a_crash_after_four_pages_keeps_them_and_names_the_page_it_stopped_in(self):
        done = self.run_script(
            FAKE_BUNDLE='1', FAKE_RESULTS=self.write('partial.json', results(4)),
            FAKE_SUMMARY=self.write('summary.json', summary('Test crashed with signal term.')),
            FAKE_BUILD=self.write('build.json', build()))
        self.assertEqual(done.returncode, 1)
        self.assertIn('did not finish: class=test-crashed recorded=4/12 stopped-in=gallery', done.stdout)
        self.assertEqual(json.loads((self.output / 'results.json').read_text()), results(4))
        self.assertNothingLeaked(done)

    def test_the_time_allowance_is_named(self):
        done = self.run_script(
            FAKE_BUNDLE='1', FAKE_RESULTS=self.write('partial.json', results(7)),
            FAKE_SUMMARY=self.write('summary.json', summary('Test exceeded execution time allowance of 10 minutes')),
            FAKE_BUILD=self.write('build.json', build()))
        self.assertEqual(done.returncode, 1)
        self.assertIn('class=time-allowance recorded=7/12 stopped-in=tagSuggestions', done.stdout)
        self.assertNothingLeaked(done)

    def test_a_failed_build_is_named(self):
        done = self.run_script(
            FAKE_BUNDLE='1', FAKE_VERDICT='FAILED',
            FAKE_BUILD=self.write('build.json', build('failed', 3)))
        self.assertEqual(done.returncode, 1)
        self.assertIn('class=build-failed recorded=0/12', done.stdout)
        self.assertNothingLeaked(done)

    def test_xcodebuild_that_wrote_no_bundle_is_named_and_the_script_does_not_stop(self):
        done = self.run_script()
        self.assertEqual(done.returncode, 1)
        self.assertIn('class=no-result-bundle recorded=0/12 stopped-in=frontPage', done.stdout)
        self.assertNothingLeaked(done)

    def test_a_clean_exit_without_every_page_is_still_a_failure_and_reports_nothing(self):
        done = self.run_script(
            FAKE_BUNDLE='1', FAKE_EXIT='0', FAKE_VERDICT='SUCCEEDED', FAKE_RESULTS=self.write('p.json', results(9)),
            FAKE_SUMMARY=self.write('summary.json', summary(result='Passed')),
            FAKE_BUILD=self.write('build.json', build()))
        self.assertEqual(done.returncode, 1)
        self.assertIn('class=no-failure-recorded recorded=9/12 stopped-in=watched', done.stdout)
        self.assertNothingLeaked(done)

    def test_the_failure_prints_the_status_line_and_no_other_xcodebuild_output(self):
        done = self.run_script(FAKE_BUNDLE='1', FAKE_RESULTS=self.write('partial.json', results(2)),
                               FAKE_SUMMARY=self.write('summary.json', summary('boom')))
        lines = [line for line in done.stdout.splitlines() if line.strip()]
        self.assertEqual(len(lines), 3, lines)
        self.assertEqual(lines[0].split(' live check: ', 1)[1], 'running DailyLiveCheckTests (hosted)')
        self.assertEqual(lines[1], '** TEST FAILED **')
        self.assertNothingLeaked(done)

    def test_a_run_that_recorded_every_page_still_reaches_the_reporter(self):
        done = self.run_script(
            FAKE_BUNDLE='1', FAKE_EXIT='0', FAKE_VERDICT='SUCCEEDED', FAKE_RESULTS=self.write('full.json', results(12)),
            FAKE_SUMMARY=self.write('summary.json', summary(result='Passed')))
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertFalse((self.output / 'failure-class.txt').exists())
        self.assertIn('no action', done.stdout)

    def test_no_retry_is_in_the_script(self):
        text = SCRIPT.read_text()
        self.assertEqual(text.count('xcodebuild test'), 1)
        self.assertNotIn('-retry-tests-on-failure', text)
        self.assertNotIn('-test-iterations', text)


if __name__ == '__main__':
    unittest.main()
