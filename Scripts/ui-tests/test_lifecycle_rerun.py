"""Which failed tests the workflow runs once more (ui-tests.yml): only the app-lifecycle class, by exact message."""

import contextlib
import io
import json
from pathlib import Path
import tempfile
import unittest

import lifecycle_rerun
import test_report as fixtures

RESTART = 'Restarting after unexpected exit, crash, or test timeout in A.testOne(); summary will include totals ...'
LOG = f'Test Case \'-[A testOne]\' started.\n{RESTART}\nTest Case \'-[A testOne]\' failed (181.2 seconds).\n'

TERMINATE = 'Failed to terminate app.ehpanda:24545: Failed to terminate app.ehpanda:0'
NO_PID = "Application 'app.ehpanda' does not have a process ID"
ACTIVATE = ("Failed to activate application 'app.ehpanda at /tmp/Products/Debug-iphonesimulator/"
            "EhPanda.app' (current state: Running Background)")
LAUNCH = 'Failed to launch app.ehpanda: The request was denied by service delegate (SBMainWorkspace).'
LAUNCH_TIMEOUT = 'Timed out while launching app.ehpanda'
SIGNAL = 'Test crashed with signal term.'
IN_CLASS = (TERMINATE, 'Failed to terminate app.ehpanda:24545', NO_PID, ACTIVATE,
            "Failed to activate application 'app.ehpanda' (current state: Running Background)",
            LAUNCH, LAUNCH_TIMEOUT)

# Everything the class must never take: assertions and probes, waits and queries, time allowances, app crashes, and
# near misses of the listed messages.
OUTSIDE = (
    'Cold AX5: height=0.0, ink=0, expected a valid row render.',
    'XCTAssertTrue failed',
    'XCTAssertEqual failed: ("1") is not equal to ("2")',
    'Failed to get matching snapshots: Timed out while evaluating UI query.',
    'Failed to find element: no matches for "Settings" within 60.0 seconds',
    'Test exceeded execution time allowance of 600 seconds',
    "Test case 'A.testOne()' exceeded execution time allowance",
    'app.ehpanda crashed in -[EHAppDelegate application:didFinishLaunchingWithOptions:]',
    'Application app.ehpanda crashed (crash report: EhPanda-2026-12-05.ips)',
    'Test crashed with signal segv.',
    'Test crashed with signal abrt.',
    '',
    'Failed to terminate',
    'Failed to terminate app.ehpanda',
    'Failed to terminate app.ehpanda:abc',
    'Failed to terminate app.ehpanda:24545: Failed to terminate app.ehpanda:0 and then XCTAssertTrue failed',
    'Failed to terminate app.ehpanda:24545: Failed to terminate other.app:0',
    'XCTAssertTrue failed - Failed to terminate app.ehpanda:24545',
    'Application is not running. Failed to terminate app.ehpanda:24545',
    "Application 'app.ehpanda' does not have a process ID: it crashed",
    "Application 'app.ehpanda' has a process ID",
    "Failed to activate application 'app.ehpanda' (current state: Running Foreground)",
    "Failed to activate application 'app.ehpanda' (current state: Not Running)",
    "Failed to activate application 'app.ehpanda' (current state: Running Background) and the sheet never closed",
    "prefix: Failed to activate application 'app.ehpanda' (current state: Running Background)",
    'Failed to launch',
    'Failed to launch ',
    'The test failed. Failed to launch app.ehpanda',
    'Timed out while launching',
    'Timed out while waiting to launch app.ehpanda',
    'A Failed to launch\nsecond line',
)


def failed(identifier, *messages, result='Failed'):
    return fixtures.case(identifier, result, messages=messages)


def decide(*tests, log=LOG, limit=3):
    return lifecycle_rerun.decide(fixtures.document(*tests), log, limit)


class MessageTests(unittest.TestCase):
    def test_the_listed_messages_are_in_the_class(self):
        for message in IN_CLASS:
            with self.subTest(message=message):
                self.assertTrue(lifecycle_rerun.in_class(message, restarted=False))
                self.assertTrue(lifecycle_rerun.in_class(message, restarted=True))

    def test_nothing_else_is_in_the_class_whatever_the_log_says(self):
        for message in OUTSIDE:
            with self.subTest(message=message):
                self.assertFalse(lifecycle_rerun.in_class(message, restarted=False))
                self.assertFalse(lifecycle_rerun.in_class(message, restarted=True))

    def test_a_signal_term_counts_only_when_the_runner_was_restarted(self):
        self.assertTrue(lifecycle_rerun.in_class(SIGNAL, restarted=True))
        self.assertFalse(lifecycle_rerun.in_class(SIGNAL, restarted=False))
        self.assertFalse(lifecycle_rerun.in_class(SIGNAL + ' more', restarted=True))
        self.assertFalse(lifecycle_rerun.in_class('x ' + SIGNAL, restarted=True))


class DecisionTests(unittest.TestCase):
    def test_one_to_three_lifecycle_failures_are_rerun(self):
        for count in (1, 2, 3):
            with self.subTest(count=count):
                tests = [failed(f'A/test{index}()', TERMINATE) for index in range(count)]
                decision = decide(fixtures.case('A/testOk()'), *tests)
                self.assertEqual(decision.status, lifecycle_rerun.RERUN)
                self.assertEqual([test.identifier for test in decision.tests],
                                 [f'A/test{index}()' for index in range(count)])
                self.assertEqual([test.only_testing for test in decision.tests],
                                 [f'-only-testing:EhPandaUITests/A/test{index}' for index in range(count)])

    def test_each_listed_message_alone_qualifies_a_test(self):
        for message in IN_CLASS:
            with self.subTest(message=message):
                self.assertEqual(decide(failed('A/testOne()', message)).status, lifecycle_rerun.RERUN)

    def test_more_than_three_is_infra_and_no_rerun(self):
        decision = decide(*[failed(f'A/test{index}()', NO_PID) for index in range(4)])
        self.assertEqual(decision.status, lifecycle_rerun.TOO_MANY)
        self.assertEqual(decision.tests, [])
        self.assertIn('4 tests failed on lifecycle operations, more than 3', decision.reason)
        self.assertIn('infra', decision.reason)

    def test_the_limit_is_the_callers(self):
        tests = [failed(f'A/test{index}()', NO_PID) for index in range(2)]
        self.assertEqual(decide(*tests, limit=1).status, lifecycle_rerun.TOO_MANY)
        self.assertEqual(decide(*tests, limit=2).status, lifecycle_rerun.RERUN)

    def test_one_failed_test_outside_the_class_means_no_rerun_of_any(self):
        for message in OUTSIDE:
            with self.subTest(message=message):
                decision = decide(failed('A/testLost()', TERMINATE), failed('B/testOther()', message))
                self.assertEqual(decision.status, lifecycle_rerun.NOT_ELIGIBLE)
                self.assertEqual(decision.tests, [])
                self.assertIn('B/testOther()', decision.reason)
                self.assertNotIn('A/testLost()', decision.reason)

    def test_outside_wins_over_too_many(self):
        tests = [failed(f'A/test{index}()', NO_PID) for index in range(4)] + [failed('B/testOther()', 'XCTAssert')]
        self.assertEqual(decide(*tests).status, lifecycle_rerun.NOT_ELIGIBLE)

    def test_every_message_of_a_test_must_be_in_the_class(self):
        self.assertEqual(decide(failed('A/testOne()', TERMINATE, NO_PID)).status, lifecycle_rerun.RERUN)
        for other in OUTSIDE:
            with self.subTest(other=other):
                self.assertEqual(decide(failed('A/testOne()', TERMINATE, other)).status, lifecycle_rerun.NOT_ELIGIBLE)
                self.assertEqual(decide(failed('A/testOne()', other, TERMINATE)).status, lifecycle_rerun.NOT_ELIGIBLE)

    def test_a_failure_with_no_message_is_not_known_to_be_in_the_class(self):
        self.assertEqual(decide(failed('A/testOne()')).status, lifecycle_rerun.NOT_ELIGIBLE)

    def test_a_run_with_no_failed_test_case_has_nothing_to_rerun(self):
        decision = decide(fixtures.case('A/testOk()'), fixtures.case('A/testSkipped()', 'Skipped'),
                          fixtures.case('A/testExpected()', 'Expected Failure'))
        self.assertEqual(decision.status, lifecycle_rerun.NOT_ELIGIBLE)
        self.assertEqual(decide().status, lifecycle_rerun.NOT_ELIGIBLE)

    def test_only_failed_tests_count_and_a_result_that_is_not_a_pass_is_one(self):
        decision = decide(fixtures.case('A/testOk()', messages=(TERMINATE,)), failed('A/testUnknown()', NO_PID,
                                                                                       result='unknown'),
                          fixtures.case('A/testSkipped()', 'Skipped'))
        self.assertEqual([test.identifier for test in decision.tests], ['A/testUnknown()'])

    def test_a_signal_term_needs_the_restart_line_in_the_log(self):
        with_restart = decide(failed('A/testOne()', SIGNAL), log=LOG)
        self.assertEqual(with_restart.status, lifecycle_rerun.RERUN)
        for log in ('', "Test Case '-[A testOne]' failed (181.2 seconds).\n",
                    'a line mentioning Restarting after unexpected exit, crash, or test timeout mid-line\n'):
            with self.subTest(log=log):
                self.assertEqual(decide(failed('A/testOne()', SIGNAL), log=log).status,
                                 lifecycle_rerun.NOT_ELIGIBLE)

    def test_the_restart_line_does_not_make_other_messages_qualify(self):
        self.assertEqual(decide(failed('A/testOne()', 'Test crashed with signal segv.'), log=LOG).status,
                         lifecycle_rerun.NOT_ELIGIBLE)
        self.assertEqual(decide(failed('A/testOne()', 'XCTAssertTrue failed'), log=LOG).status,
                         lifecycle_rerun.NOT_ELIGIBLE)

    def test_the_target_is_the_test_bundles_name_and_a_failure_below_a_repetition_is_read(self):
        node = failed('A/testOne()', NO_PID)
        node['children'] = [{'nodeType': 'Repetition', 'name': 'Repetition 1', 'result': 'Failed',
                             'children': node['children']}]
        tests = fixtures.document(node)
        tests['testNodes'][0]['children'][0]['name'] = 'OtherUITests'
        decision = lifecycle_rerun.decide(tests, '')
        self.assertEqual(decision.status, lifecycle_rerun.RERUN)
        self.assertEqual(decision.tests[0].only_testing, '-only-testing:OtherUITests/A/testOne')

    def test_the_selection_names_each_test_and_its_first_message(self):
        decision = decide(failed('A/testOne()', NO_PID, TERMINATE), failed('B/testTwo()', LAUNCH_TIMEOUT))
        self.assertEqual(lifecycle_rerun.selection(decision), {'tests': [
            {'id': 'A/testOne()', 'target': 'EhPandaUITests', 'message': NO_PID},
            {'id': 'B/testTwo()', 'target': 'EhPandaUITests', 'message': LAUNCH_TIMEOUT}]})


class CommandTests(unittest.TestCase):
    def run_helper(self, tests, log=None, *arguments):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / 'tests.json').write_text(json.dumps(tests) if not isinstance(tests, str) else tests,
                                             encoding='utf-8')
            command = [*arguments, str(root / 'tests.json')]
            if log is not None:
                (root / 'attempt.log').write_text(log, encoding='utf-8')
                command = ['--log', str(root / 'attempt.log'), *command]
            out, err = io.StringIO(), io.StringIO()
            with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
                status = lifecycle_rerun.main(['--selection-out', str(root / 'selection.json'), *command])
            selection = root / 'selection.json'
            written = json.loads(selection.read_text(encoding='utf-8')) if selection.exists() else None
        return status, out.getvalue(), err.getvalue(), written

    def test_it_prints_the_identifiers_to_rerun_and_writes_the_selection(self):
        tests = fixtures.document(fixtures.case('A/testOk()'), failed('A/testOne()', TERMINATE),
                                  failed('B/testTwo()', SIGNAL))
        status, out, err, written = self.run_helper(tests, LOG)
        self.assertEqual(status, 0, err)
        self.assertEqual(out, '-only-testing:EhPandaUITests/A/testOne\n-only-testing:EhPandaUITests/B/testTwo\n')
        self.assertEqual([each['id'] for each in written['tests']], ['A/testOne()', 'B/testTwo()'])
        self.assertEqual(written['tests'][1]['message'], SIGNAL)

    def test_the_signal_term_is_not_rerun_without_the_log(self):
        tests = fixtures.document(failed('B/testTwo()', SIGNAL))
        status, out, err, written = self.run_helper(tests)
        self.assertEqual(status, lifecycle_rerun.NOT_ELIGIBLE)
        self.assertEqual((out, written), ('', None))
        self.assertIn('outside the lifecycle class: B/testTwo()', err)

    def test_a_failed_test_outside_the_class_exits_10_and_prints_nothing_to_run(self):
        tests = fixtures.document(failed('A/testOne()', TERMINATE), failed('B/testTwo()', 'XCTAssertTrue failed'))
        status, out, err, written = self.run_helper(tests, LOG)
        self.assertEqual((status, out, written), (10, '', None))
        self.assertIn('B/testTwo()', err)

    def test_more_than_three_exits_11_and_says_infra(self):
        tests = fixtures.document(*[failed(f'A/test{index}()', NO_PID) for index in range(4)])
        status, out, err, written = self.run_helper(tests, LOG)
        self.assertEqual((status, out, written), (11, '', None))
        self.assertIn('infra', err)
        status, out, _, _ = self.run_helper(tests, LOG, '--limit', '4')
        self.assertEqual(status, 0)
        self.assertEqual(len(out.splitlines()), 4)

    def test_a_result_that_cannot_be_read_exits_12(self):
        for tests in ('not json', '{"testNodes": [{"nodeType": "Test Case", "result": "Failed"}]}'):
            with self.subTest(tests=tests):
                status, out, err, written = self.run_helper(tests, LOG)
                self.assertEqual((status, out, written), (12, '', None))
                self.assertIn('cannot read the run', err)
        with tempfile.TemporaryDirectory() as directory, contextlib.redirect_stderr(io.StringIO()):
            self.assertEqual(lifecycle_rerun.main([str(Path(directory) / 'missing.json')]), 12)

    def test_the_documented_exit_codes_are_distinct_from_argparses(self):
        codes = {lifecycle_rerun.RERUN, lifecycle_rerun.NOT_ELIGIBLE, lifecycle_rerun.TOO_MANY,
                 lifecycle_rerun.UNREADABLE}
        self.assertEqual(len(codes), 4)
        self.assertNotIn(2, codes)


if __name__ == '__main__':
    unittest.main()
