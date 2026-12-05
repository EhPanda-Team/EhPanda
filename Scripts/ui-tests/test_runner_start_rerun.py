"""The runner-start class of the rerun classifier (test.yml): a test whose runner never started, by exact message."""

import contextlib
import io
import json
from pathlib import Path
import tempfile
import unittest

import lifecycle_rerun

# What XCTHarness says (its `%ld` is the exit code); the first is the one run 47469603202 printed for
# `testVisionCensusFindsEveryMarkerOnceAndNoticesOmissionAndDuplication()`.
HUNG = 'The test runner hung before establishing connection.'
EXITED = 'The test runner exited with code 1 before establishing connection.'
NO_COMMUNICATION = 'Failed to establish communication with the test runner'
IN_CLASS = (HUNG, EXITED, NO_COMMUNICATION,
            HUNG[:-1], 'The test runner exited with code 0 before establishing connection.',
            'The test runner exited with code 9 before establishing connection',
            'The test runner exited with code -1 before establishing connection.',
            NO_COMMUNICATION + '.')

# Other XCTHarness messages about the runner, a message of the lifecycle class, assertions, and near misses.
OUTSIDE = (
    'The test runner crashed before establishing connection: Process: xctest [123]\nException Type: EXC_BAD_ACCESS',
    'The test runner crashed while preparing to run tests: Process: xctest [123]',
    'The test runner exited with code 1 while preparing to run tests.',
    "The test runner exited with code 1 before finishing running tests. This may be due to your code calling 'exit', "
    "consider adding a symbolic breakpoint on 'exit' to debug.",
    'The test runner exited with code before establishing connection.',
    'The test runner exited with code one before establishing connection.',
    'The test runner failed to load the test bundle. Library not loaded',
    'The test runner timed out while preparing to run tests.',
    'Lost connection to the test runner',
    'Lost pending connection to the test runner before launch.',
    'Lost pending connection to the test runner after launch.',
    'Failed to install or launch the test runner',
    'Failed to make test runner session:',
    'Failed to establish communication with the test runner: it crashed',
    'Failed to establish communication with the test runner.\nA second line',
    'The test runner hung before establishing connection. It also asserted',
    'Warning: The test runner hung before establishing connection.',
    'testOne() encountered an error (The test runner hung before establishing connection.)',
    'The test runner hung while running tests.',
    'Test crashed with signal term.',
    'Test crashed with signal segv.',
    'Failed to terminate app.ehpanda:24545: Failed to terminate app.ehpanda:0',
    "Application 'app.ehpanda' does not have a process ID",
    'Failed to launch app.ehpanda: The request was denied by service delegate (SBMainWorkspace).',
    'XCTAssertTrue failed',
    'Test exceeded execution time allowance of 600 seconds',
    '',
)
RESTART = 'Restarting after unexpected exit, crash, or test timeout in A.testOne(); summary will include totals ...'
KIND = lifecycle_rerun.RUNNER_START


def case(identifier, result='Passed', messages=()):
    return {'nodeType': 'Test Case', 'name': identifier.split('/')[1], 'nodeIdentifier': identifier, 'result': result,
            'children': [{'nodeType': 'Failure Message', 'name': message} for message in messages]}


def failed(identifier, *messages):
    return case(identifier, 'Failed', messages)


def document(*tests, bundle='VisualSnapshotTests'):
    """A `test-results tests` document of the FeatureTests plan: one unit test bundle, one suite per class."""
    suites = {}
    for test in tests:
        suites.setdefault(test['nodeIdentifier'].split('/')[0], []).append(test)
    return {'testNodes': [{'nodeType': 'Test Plan', 'name': 'FeatureTests', 'children': [
        {'nodeType': 'Unit test bundle', 'name': bundle,
         'children': [{'nodeType': 'Test Suite', 'name': name, 'children': children}
                      for name, children in suites.items()]}]}]}


def decide(*tests, log='', limit=3):
    return lifecycle_rerun.decide(document(*tests), log, limit, KIND)


class MessageTests(unittest.TestCase):
    def test_the_runner_start_messages_are_in_the_class(self):
        for message in IN_CLASS:
            with self.subTest(message=message):
                self.assertTrue(lifecycle_rerun.in_class(message, restarted=False, kind=KIND))
                self.assertTrue(lifecycle_rerun.in_class(message, restarted=True, kind=KIND))

    def test_nothing_else_is_in_the_class_whatever_the_log_says(self):
        for message in OUTSIDE:
            with self.subTest(message=message):
                self.assertFalse(lifecycle_rerun.in_class(message, restarted=False, kind=KIND))
                self.assertFalse(lifecycle_rerun.in_class(message, restarted=True, kind=KIND))

    def test_the_two_classes_share_no_message(self):
        for message in IN_CLASS:
            with self.subTest(message=message):
                self.assertFalse(lifecycle_rerun.in_class(message, restarted=True))
        for message in ('Failed to terminate app.ehpanda:24545', "Application 'app.ehpanda' does not have a process ID",
                        'Failed to launch app.ehpanda', 'Timed out while launching app.ehpanda',
                        'Test crashed with signal term.'):
            with self.subTest(message=message):
                self.assertFalse(lifecycle_rerun.in_class(message, restarted=True, kind=KIND))

    def test_a_signal_term_after_a_restart_is_still_not_a_runner_start_failure(self):
        self.assertTrue(lifecycle_rerun.in_class('Test crashed with signal term.', restarted=True))
        self.assertFalse(lifecycle_rerun.in_class('Test crashed with signal term.', restarted=True, kind=KIND))


class DecisionTests(unittest.TestCase):
    def test_the_failure_of_run_47469603202_is_rerun_and_named_for_xcodebuild(self):
        test = 'RenderedContentInspectionTests/testVisionCensusFindsEveryMarkerOnceAndNoticesOmissionAndDuplication()'
        decision = decide(case('RenderedContentInspectionTests/testOther()'), failed(test, HUNG))
        self.assertEqual(decision.status, lifecycle_rerun.RERUN)
        self.assertEqual([each.only_testing for each in decision.tests], [
            '-only-testing:VisualSnapshotTests/RenderedContentInspectionTests/'
            'testVisionCensusFindsEveryMarkerOnceAndNoticesOmissionAndDuplication()'])

    def test_one_to_three_failures_are_rerun(self):
        for count in (1, 2, 3):
            with self.subTest(count=count):
                decision = decide(*[failed(f'A/test{index}()', HUNG) for index in range(count)])
                self.assertEqual(decision.status, lifecycle_rerun.RERUN)
                self.assertEqual(len(decision.tests), count)

    def test_each_runner_start_message_alone_qualifies_a_test(self):
        for message in IN_CLASS:
            with self.subTest(message=message):
                self.assertEqual(decide(failed('A/testOne()', message)).status, lifecycle_rerun.RERUN)

    def test_a_test_with_several_runner_start_messages_qualifies(self):
        self.assertEqual(decide(failed('A/testOne()', HUNG, EXITED)).status, lifecycle_rerun.RERUN)

    def test_more_than_three_is_infra_and_no_rerun(self):
        decision = decide(*[failed(f'A/test{index}()', HUNG) for index in range(4)])
        self.assertEqual(decision.status, lifecycle_rerun.TOO_MANY)
        self.assertEqual(decision.tests, [])
        self.assertIn('4 tests failed on a test runner that never started, more than 3', decision.reason)
        self.assertIn('infra', decision.reason)

    def test_one_real_failure_among_them_means_no_rerun_of_any(self):
        for message in OUTSIDE:
            with self.subTest(message=message):
                decision = decide(failed('A/testLost()', HUNG), failed('B/testOther()', message))
                self.assertEqual(decision.status, lifecycle_rerun.NOT_ELIGIBLE)
                self.assertEqual(decision.tests, [])
                self.assertIn('outside the runner-start class: B/testOther()', decision.reason)

    def test_a_test_with_a_runner_start_message_and_another_failure_is_not_rerun(self):
        for other in ('XCTAssertEqual failed: ("1") is not equal to ("2")', 'Test crashed with signal term.'):
            with self.subTest(other=other):
                self.assertEqual(decide(failed('A/testOne()', HUNG, other), log=RESTART).status,
                                 lifecycle_rerun.NOT_ELIGIBLE)
                self.assertEqual(decide(failed('A/testOne()', other, HUNG), log=RESTART).status,
                                 lifecycle_rerun.NOT_ELIGIBLE)

    def test_a_failure_with_no_message_is_not_known_to_be_runner_start(self):
        self.assertEqual(decide(failed('A/testOne()')).status, lifecycle_rerun.NOT_ELIGIBLE)

    def test_a_run_with_no_failed_test_case_has_nothing_to_rerun(self):
        self.assertEqual(decide(case('A/testOne()')).status, lifecycle_rerun.NOT_ELIGIBLE)
        self.assertEqual(lifecycle_rerun.decide({'testNodes': []}, '', 3, KIND).status, lifecycle_rerun.NOT_ELIGIBLE)

    def test_the_lifecycle_messages_do_not_qualify_here_and_these_do_not_there(self):
        terminate = 'Failed to terminate app.ehpanda:24545: Failed to terminate app.ehpanda:0'
        self.assertEqual(decide(failed('A/testOne()', terminate)).status, lifecycle_rerun.NOT_ELIGIBLE)
        self.assertEqual(lifecycle_rerun.decide(document(failed('A/testOne()', HUNG)), '', 3).status,
                         lifecycle_rerun.NOT_ELIGIBLE)

    def test_the_call_parentheses_stay_for_runner_start_and_go_for_lifecycle(self):
        # Verified with xcodebuild: `test-without-building -only-testing:Target/Suite/test()` runs an XCTest and a
        # Swift Testing test, the same name without `()` runs only the XCTest.
        tests = (failed('A/testOne()', HUNG),)
        self.assertEqual([each.only_testing for each in decide(*tests).tests],
                         ['-only-testing:VisualSnapshotTests/A/testOne()'])
        lifecycle = lifecycle_rerun.decide(document(failed('A/testOne()', 'Failed to launch app.ehpanda')), '', 3)
        self.assertEqual([each.only_testing for each in lifecycle.tests],
                         ['-only-testing:VisualSnapshotTests/A/testOne'])

    def test_a_swift_testing_test_with_arguments_keeps_them_in_its_identifier(self):
        decision = decide(failed('Suite/theMappingIsStable(error:kind:)', HUNG))
        self.assertEqual([each.only_testing for each in decision.tests],
                         ['-only-testing:VisualSnapshotTests/Suite/theMappingIsStable(error:kind:)'])

    def test_each_test_is_named_in_its_own_bundle(self):
        two = {'testNodes': [
            document(failed('A/testOne()', HUNG), bundle='FirstTests')['testNodes'][0],
            document(failed('B/testTwo()', EXITED), bundle='SecondTests')['testNodes'][0]]}
        decision = lifecycle_rerun.decide(two, '', 3, KIND)
        self.assertEqual([each.only_testing for each in decision.tests],
                         ['-only-testing:FirstTests/A/testOne()', '-only-testing:SecondTests/B/testTwo()'])


class CommandTests(unittest.TestCase):
    def run_helper(self, tests, *arguments):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / 'tests.json').write_text(json.dumps(tests) if not isinstance(tests, str) else tests,
                                             encoding='utf-8')
            out, err = io.StringIO(), io.StringIO()
            with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
                status = lifecycle_rerun.main(['--class', 'runner-start', '--selection-out',
                                               str(root / 'selection.json'), *arguments, str(root / 'tests.json')])
            selection = root / 'selection.json'
            written = json.loads(selection.read_text(encoding='utf-8')) if selection.exists() else None
        return status, out.getvalue(), err.getvalue(), written

    def test_it_prints_the_identifiers_to_rerun_and_writes_the_selection(self):
        status, out, err, written = self.run_helper(document(case('A/testOk()'), failed('A/testOne()', HUNG)))
        self.assertEqual((status, out), (0, '-only-testing:VisualSnapshotTests/A/testOne()\n'), err)
        self.assertEqual(written, {'tests': [{'id': 'A/testOne()', 'target': 'VisualSnapshotTests', 'message': HUNG}]})

    def test_a_failed_test_outside_the_class_exits_10_and_prints_nothing_to_run(self):
        status, out, err, written = self.run_helper(document(failed('A/testOne()', HUNG),
                                                             failed('B/testTwo()', 'XCTAssertTrue failed')))
        self.assertEqual((status, out, written), (10, '', None))
        self.assertIn('outside the runner-start class: B/testTwo()', err)

    def test_more_than_three_exits_11_and_says_infra(self):
        tests = document(*[failed(f'A/test{index}()', HUNG) for index in range(4)])
        status, out, err, written = self.run_helper(tests)
        self.assertEqual((status, out, written), (11, '', None))
        self.assertIn('infra', err)

    def test_a_result_that_cannot_be_read_exits_12(self):
        status, out, err, written = self.run_helper('not json')
        self.assertEqual((status, out, written), (12, '', None))

    def test_the_default_class_is_still_the_lifecycle_one(self):
        with tempfile.TemporaryDirectory() as directory, contextlib.redirect_stdout(io.StringIO()):
            path = Path(directory) / 'tests.json'
            path.write_text(json.dumps(document(failed('A/testOne()', HUNG))), encoding='utf-8')
            with contextlib.redirect_stderr(io.StringIO()):
                self.assertEqual(lifecycle_rerun.main([str(path)]), lifecycle_rerun.NOT_ELIGIBLE)

    def test_an_unknown_class_is_a_command_line_error(self):
        with contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit) as raised:
            lifecycle_rerun.main(['--class', 'any', 'tests.json'])
        self.assertEqual(raised.exception.code, 2)


class CheckRerunTests(unittest.TestCase):
    CHOSEN = {'tests': [{'id': 'A/testOne()', 'target': 'VisualSnapshotTests', 'message': HUNG},
                        {'id': 'B/testTwo()', 'target': 'VisualSnapshotTests', 'message': EXITED}]}

    def check(self, chosen, rerun, *arguments):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / 'selection.json').write_text(json.dumps(chosen), encoding='utf-8')
            (root / 'rerun.json').write_text(json.dumps(rerun) if not isinstance(rerun, str) else rerun,
                                             encoding='utf-8')
            out, err = io.StringIO(), io.StringIO()
            with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
                status = lifecycle_rerun.main(['--class', 'runner-start', '--check-rerun', str(root / 'selection.json'),
                                               *arguments, str(root / 'rerun.json')])
        return status, out.getvalue(), err.getvalue()

    def test_every_selected_test_passing_passes_and_is_named_with_its_first_message(self):
        status, out, _ = self.check(self.CHOSEN, document(case('A/testOne()'), case('B/testTwo()')),
                                    '--title', 'Feature tests')
        self.assertEqual(status, 0)
        self.assertEqual(out.splitlines()[0], '### Feature tests: rerun')
        self.assertIn('**Passed on its one runner-start rerun** (a test runner that never started in the first '
                      'attempt):', out)
        self.assertIn(f'- `A/testOne()`: first failure "{HUNG}"', out)
        self.assertIn(f'- `B/testTwo()`: first failure "{EXITED}"', out)
        self.assertNotIn('Failed its', out)

    def test_a_test_that_failed_its_rerun_fails_the_check(self):
        status, out, _ = self.check(self.CHOSEN, document(case('A/testOne()'),
                                                          failed('B/testTwo()', 'XCTAssertTrue failed')))
        self.assertEqual(status, 1)
        self.assertIn(f'- `A/testOne()`: first failure "{HUNG}"', out.split('**Failed')[0])
        self.assertIn(f'**Failed its one runner-start rerun**:\n\n- `B/testTwo()`: first failure "{EXITED}", '
                      'rerun result Failed', out)

    def test_a_selected_test_the_rerun_does_not_report_did_not_pass(self):
        status, out, _ = self.check(self.CHOSEN, document(case('A/testOne()'), case('C/testOther()')))
        self.assertEqual(status, 1)
        self.assertIn(f'- `B/testTwo()`: first failure "{EXITED}", not run in the rerun', out)

    def test_an_empty_rerun_passes_nothing(self):
        status, out, _ = self.check(self.CHOSEN, {'testNodes': []})
        self.assertEqual(status, 1)
        self.assertNotIn('Passed on', out)

    def test_a_skipped_selected_test_did_not_pass(self):
        status, _, _ = self.check(self.CHOSEN, document(case('A/testOne()'), case('B/testTwo()', 'Skipped')))
        self.assertEqual(status, 1)

    def test_a_test_of_another_bundle_with_the_same_name_is_not_the_selected_one(self):
        status, _, _ = self.check(self.CHOSEN, document(case('A/testOne()'), case('B/testTwo()'), bundle='OtherTests'))
        self.assertEqual(status, 1)

    def test_a_rerun_that_cannot_be_read_exits_12(self):
        status, out, err = self.check(self.CHOSEN, 'not json')
        self.assertEqual((status, out), (12, ''))
        self.assertIn('cannot read the run', err)
        self.assertEqual(self.check({'nothing': []}, document(case('A/testOne()')))[0], 12)


if __name__ == '__main__':
    unittest.main()
