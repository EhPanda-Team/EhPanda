"""The UI test run's report (ui-tests.yml): what it lists, which skips it accepts and which names it refuses."""

import contextlib
import io
import json
from pathlib import Path
import re
import tempfile
import unittest

import report

ROOT = Path(__file__).resolve().parents[2]
PAD_PLAN = ROOT / 'UITests-iPad.xctestplan'
PHONE_PLAN = ROOT / 'UITests.xctestplan'
LOCAL_ONLY = ROOT / 'Scripts/ui-tests/local-only.json'
SOURCES = ROOT / 'EhPandaUITests'


def case(identifier, result='Passed', repetitions=(), messages=()):
    children = [{'nodeType': 'Repetition', 'name': f'Repetition {index + 1}', 'result': each}
                for index, each in enumerate(repetitions)]
    children += [{'nodeType': 'Failure Message', 'name': message} for message in messages]
    return {'nodeType': 'Test Case', 'name': identifier.split('/')[1], 'nodeIdentifier': identifier,
            'result': result, 'children': children}


def document(*tests):
    """A `test-results tests` document: plan, bundle, one suite per class, the cases."""
    suites = {}
    for test in tests:
        suites.setdefault(test['nodeIdentifier'].split('/')[0], []).append(test)
    bundle = {'nodeType': 'UI test bundle', 'name': 'EhPandaUITests',
              'children': [{'nodeType': 'Test Suite', 'name': name, 'children': children}
                           for name, children in suites.items()]}
    return {'testNodes': [{'nodeType': 'Test Plan', 'name': 'UITests', 'children': [bundle]}]}


def plan(*names):
    return {'testTargets': [{'target': {'name': 'EhPandaUITests'}, 'selectedTests': list(names)}]}


def declared_tests():
    """`{class: {test}}` for every `XCTestCase` of the UI test sources."""
    declared = {}
    for path in sorted(SOURCES.glob('*.swift')):
        current = None
        for line in path.read_text(encoding='utf-8').splitlines():
            found = re.match(r'(?:final )?class (\w+): XCTestCase', line)
            if found:
                current = declared.setdefault(found.group(1), set())
            found = re.match(r'\s+func (test\w*)\(', line)
            if found and current is not None:
                current.add(f'{found.group(1)}()')
    return declared


class SortingTests(unittest.TestCase):
    def test_a_test_that_passed_at_once_is_passed(self):
        summary = report.summarize(document(case('A/testOne()'), case('A/testTwo()')))
        self.assertEqual(summary.passed, ['A/testOne()', 'A/testTwo()'])
        self.assertTrue(summary.ok)

    def test_a_test_that_failed_and_then_passed_is_failed(self):
        # xcodebuild passes such a run. No test may pass by a retry, so the report does not.
        for repetitions in (('Failed', 'Passed'), ('Passed', 'Failed', 'Passed'), ('unknown', 'Passed')):
            with self.subTest(repetitions=repetitions):
                summary = report.summarize(document(case('A/testOne()', repetitions=repetitions)))
                self.assertEqual(summary.failed, ['A/testOne()'])
                self.assertEqual(summary.repeated, ['A/testOne()'])
                self.assertEqual(summary.passed, [])
                self.assertFalse(summary.ok)

    def test_iterations_that_all_passed_are_a_pass(self):
        summary = report.summarize(document(case('A/testOne()', repetitions=('Passed', 'Passed'))))
        self.assertEqual(summary.passed, ['A/testOne()'])
        self.assertEqual(summary.repeated, [])
        self.assertTrue(summary.ok)

    def test_a_failed_test_fails_the_report(self):
        summary = report.summarize(document(case('A/testOne()', 'Failed', ('Failed', 'Failed', 'Failed'))))
        self.assertEqual(summary.failed, ['A/testOne()'])
        self.assertEqual(summary.repeated, [])
        self.assertFalse(summary.ok)

    def test_a_result_that_is_not_a_pass_is_not_counted_as_one(self):
        summary = report.summarize(document(case('A/testOne()', 'unknown'), case('A/testTwo()', None)))
        self.assertEqual(summary.failed, ['A/testOne()', 'A/testTwo()'])
        self.assertEqual(summary.passed, [])
        self.assertFalse(summary.ok)

    def test_an_expected_failure_is_counted_apart(self):
        summary = report.summarize(document(case('A/testOne()', 'Expected Failure')))
        self.assertEqual(summary.expected_failures, ['A/testOne()'])
        self.assertTrue(summary.ok)


class SkipTests(unittest.TestCase):
    def test_a_skip_nobody_named_fails_the_report(self):
        summary = report.summarize(document(case('A/testOne()', 'Skipped')), elsewhere=[], local_only=[])
        self.assertEqual(summary.unaccounted, ['A/testOne()'])
        self.assertFalse(summary.ok)

    def test_a_skip_another_plan_selects_is_accounted_for(self):
        tests = document(case('A/testOne()', 'Skipped'), case('A/testTwo()'))
        summary = report.summarize(tests, elsewhere=[('the iPad plan', ['A/testOne()'])])
        self.assertEqual(summary.accounted, {'the iPad plan': ['A/testOne()']})
        self.assertTrue(summary.ok)

    def test_a_class_name_accounts_for_all_of_its_tests_and_no_other_class(self):
        tests = document(case('Duo/testOne()', 'Skipped'), case('Duo/testTwo()', 'Skipped'),
                         case('DuoMore/testOne()', 'Skipped'))
        summary = report.summarize(tests, local_only=['Duo'])
        self.assertEqual(summary.accounted, {'local only': ['Duo/testOne()', 'Duo/testTwo()']})
        self.assertEqual(summary.unaccounted, ['DuoMore/testOne()'])

    def test_a_named_test_that_ran_is_not_a_fault(self):
        # The list says where a test may skip, not that it must.
        summary = report.summarize(document(case('A/testOne()')), local_only=['A/testOne()'])
        self.assertTrue(summary.ok)


class NameTests(unittest.TestCase):
    def test_a_name_that_is_no_test_of_the_run_fails_the_report(self):
        tests = document(case('A/testOne()'))
        summary = report.summarize(tests, elsewhere=[('the iPad plan', ['A/testRenamed()'])], local_only=['Gone'])
        self.assertEqual(summary.unmatched, [('the iPad plan', 'A/testRenamed()'), ('local only', 'Gone')])
        self.assertFalse(summary.ok)

    def test_the_runs_own_plan_must_have_run_every_test_it_selects(self):
        tests = document(case('A/testOne()'), case('A/testTwo()', 'Skipped'))
        summary = report.summarize(tests, elsewhere=[], local_only=[],
                                   expect=['A/testOne()', 'A/testTwo()', 'A/testRenamed()'])
        self.assertEqual(summary.unmatched, [('this run', 'A/testTwo()'), ('this run', 'A/testRenamed()')])
        self.assertEqual(summary.unaccounted, ['A/testTwo()'])
        self.assertFalse(summary.ok)

    def test_a_plan_that_selects_nothing_by_name_is_refused(self):
        with self.assertRaises(ValueError):
            report.selected({'testTargets': [{'target': {'name': 'EhPandaUITests'}, 'skippedTests': ['A']}]})


class ShardTests(unittest.TestCase):
    """A shard runs some of the plan's classes (shards.py): it accounts for its own skips and names only."""

    RUN = document(case('A/testOne()'), case('A/testTwo()', 'Skipped'), case('B/testThree()'))

    def test_a_name_of_another_shards_class_is_not_a_name_that_matches_nothing(self):
        without = report.summarize(self.RUN, elsewhere=[('the pad plan', ['C/testFour()'])])
        self.assertEqual(without.unmatched, [('the pad plan', 'C/testFour()')])
        within = report.summarize(self.RUN, elsewhere=[('the pad plan', ['A/testTwo()', 'C/testFour()'])],
                                  local_only=['C'], expect=['A/testOne()', 'C/testFour()'],
                                  shard_classes={'A', 'B'})
        self.assertEqual(within.unmatched, [])
        self.assertEqual(within.accounted, {'the pad plan': ['A/testTwo()']})
        self.assertTrue(within.ok)

    def test_a_name_of_the_shards_own_class_that_matches_nothing_still_fails(self):
        summary = report.summarize(self.RUN, elsewhere=[('the pad plan', ['A/testGone()'])], shard_classes={'A', 'B'})
        self.assertEqual(summary.unmatched, [('the pad plan', 'A/testGone()')])
        self.assertFalse(summary.ok)

    def test_a_class_of_the_shard_that_ran_no_test_fails(self):
        summary = report.summarize(self.RUN, shard_classes={'A', 'B', 'C'})
        self.assertEqual(summary.unmatched, [('this shard', 'C')])
        self.assertFalse(summary.ok)

    def test_a_skip_nobody_named_still_fails_in_a_shard(self):
        summary = report.summarize(self.RUN, elsewhere=[('the pad plan', ['C/testFour()'])], shard_classes={'A', 'B'})
        self.assertEqual(summary.unaccounted, ['A/testTwo()'])
        self.assertFalse(summary.ok)

    def test_the_command_reads_the_classes_of_the_shard_from_a_file(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / 'tests.json').write_text(json.dumps(self.RUN))
            (root / 'pad.xctestplan').write_text(json.dumps(plan('A/testTwo()', 'C/testFour()')))
            (root / 'classes.txt').write_text('A\nB\n')
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                status = report.main(['--title', 'T', '--elsewhere', str(root / 'pad.xctestplan'),
                                      '--shard-classes', str(root / 'classes.txt'), str(root / 'tests.json')])
        self.assertEqual(status, 0, out.getvalue())


class RenderTests(unittest.TestCase):
    def test_the_summary_counts_and_lists_what_needs_reading(self):
        tests = document(case('A/testOne()'), case('A/testTwo()', repetitions=('Failed', 'Passed')),
                         case('A/testThree()', 'Failed'), case('B/testPad()', 'Skipped'),
                         case('C/testLost()', 'Skipped'))
        summary = report.summarize(tests, elsewhere=[('the iPad plan', ['B/testPad()'])], local_only=[])
        text = report.render(summary, 'UI tests (iphone)')
        self.assertIn('### UI tests (iphone): 1 passed, 2 failed, 2 skipped', text)
        self.assertIn('**Failed**\n\n- `A/testThree()`\n- `A/testTwo() (passed only on a repeat)`', text)
        self.assertIn('**Skipped and not accounted for**\n\n- `C/testLost()`', text)
        self.assertIn('1 skipped here, accounted for by the iPad plan.', text)
        self.assertNotIn('A/testOne()', text)


class CommandTests(unittest.TestCase):
    def run_report(self, tests, *arguments):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / 'tests.json'
            path.write_text(json.dumps(tests), encoding='utf-8')
            output = io.StringIO()
            with contextlib.redirect_stdout(output):
                status = report.main(['--title', 'UI tests', *arguments, str(path)])
        return status, output.getvalue()

    def test_the_iphones_run_accepts_the_skips_the_two_lists_name(self):
        pad = report.selected(json.loads(PAD_PLAN.read_text(encoding='utf-8')))
        local = list(json.loads(LOCAL_ONLY.read_text(encoding='utf-8'))['tests'])
        skipped = [case(name if '/' in name else f'{name}/testOne()', 'Skipped') for name in pad + local]
        status, text = self.run_report(document(case('A/testOne()'), *skipped),
                                       '--elsewhere', str(PAD_PLAN), '--local-only', str(LOCAL_ONLY))
        self.assertEqual(status, 0, text)
        self.assertIn(f'{len(pad)} skipped here, accounted for by the UITests-iPad plan.', text)
        self.assertIn(f'{len(local)} skipped here, accounted for by local only.', text)

    def test_the_ipads_run_fails_on_a_selected_test_that_did_not_run(self):
        pad = report.selected(json.loads(PAD_PLAN.read_text(encoding='utf-8')))
        status, text = self.run_report(document(*[case(name) for name in pad[1:]]), '--expect', str(PAD_PLAN))
        self.assertEqual(status, 1)
        self.assertIn(f'- `{pad[0]} (this run)`', text)
        status, _ = self.run_report(document(*[case(name) for name in pad]), '--expect', str(PAD_PLAN))
        self.assertEqual(status, 0)


LIFECYCLE = 'Failed to terminate app.ehpanda:24545: Failed to terminate app.ehpanda:0'


def selection(*tests):
    """The helper's selection file for `(identifier, message)` pairs."""
    return [{'id': identifier, 'target': 'EhPandaUITests', 'message': message} for identifier, message in tests]


class RerunTests(unittest.TestCase):
    """The lifecycle rerun (Scripts/ui-tests/lifecycle_rerun.py): both bundles are one account."""

    def first(self):
        return document(case('A/testOne()'), case('A/testLost()', 'Failed', messages=(LIFECYCLE,)),
                        case('B/testPad()', 'Skipped'), case('C/testTwo()'))

    def test_a_test_that_passed_its_one_rerun_is_listed_as_such_and_passes_the_job(self):
        summary = report.summarize(self.first(), elsewhere=[('the iPad plan', ['B/testPad()'])], local_only=[],
                                   rerun=document(case('A/testLost()')),
                                   rerun_selection=selection(('A/testLost()', LIFECYCLE)))
        self.assertEqual(summary.rerun_passed, {'A/testLost()': LIFECYCLE})
        self.assertEqual(summary.failed, [])
        self.assertEqual(summary.passed, ['A/testOne()', 'C/testTwo()'])
        self.assertTrue(summary.ok)
        text = report.render(summary, 'UI tests (iphone)')
        self.assertIn('### UI tests (iphone): 3 passed, 0 failed, 1 skipped', text)
        self.assertIn('**Passed on its one lifecycle rerun**', text)
        self.assertIn(f'- `A/testLost()`: first failure "{LIFECYCLE}"', text)
        self.assertNotIn('**Failed**', text)
        # The skip stays accounted for by the first attempt.
        self.assertEqual(summary.accounted, {'the iPad plan': ['B/testPad()']})
        self.assertIn('1 skipped here, accounted for by the iPad plan.', text)

    def test_a_warning_names_the_test_its_first_message_and_the_rerun(self):
        summary = report.summarize(self.first(), rerun=document(case('A/testLost()')),
                                   rerun_selection=selection(('A/testLost()', 'Failed to launch a:b\n100%')),
                                   elsewhere=[('the iPad plan', ['B/testPad()'])], local_only=[])
        self.assertEqual(report.annotations(summary, 'UI tests (iphone)'), [
            '::warning::UI tests (iphone): A/testLost() failed its first attempt with "Failed to launch a:b%0A100%25" '
            'and passed on its one lifecycle rerun'])

    def test_a_test_that_failed_its_rerun_too_is_failed(self):
        summary = report.summarize(self.first(), elsewhere=[('the iPad plan', ['B/testPad()'])], local_only=[],
                                   rerun=document(case('A/testLost()', 'Failed', messages=('again',))),
                                   rerun_selection=selection(('A/testLost()', LIFECYCLE)))
        self.assertEqual(summary.failed, ['A/testLost()'])
        self.assertEqual(summary.rerun_passed, {})
        self.assertFalse(summary.ok)
        text = report.render(summary, 'UI tests')
        self.assertIn(f'- `A/testLost() (failed its one lifecycle rerun; first failure: {LIFECYCLE})`', text)
        self.assertEqual(report.annotations(summary, 'UI tests'), [])

    def test_a_rerun_test_missing_from_or_skipped_in_the_second_bundle_is_failed(self):
        for rerun in (document(case('C/testTwo()')), document(case('A/testLost()', 'Skipped'))):
            with self.subTest(rerun=rerun):
                summary = report.summarize(self.first(), elsewhere=[('the iPad plan', ['B/testPad()'])],
                                           local_only=[], rerun=rerun,
                                           rerun_selection=selection(('A/testLost()', LIFECYCLE)))
                self.assertEqual(summary.failed, ['A/testLost()'])
                self.assertFalse(summary.ok)

    def test_a_failed_test_that_was_not_selected_stays_failed_whatever_the_second_bundle_says(self):
        tests = document(case('A/testLost()', 'Failed', messages=(LIFECYCLE,)),
                         case('A/testAssert()', 'Failed', messages=('XCTAssertTrue failed',)))
        summary = report.summarize(tests, rerun=document(case('A/testLost()'), case('A/testAssert()')),
                                   rerun_selection=selection(('A/testLost()', LIFECYCLE)))
        self.assertEqual(summary.failed, ['A/testAssert()'])
        self.assertEqual(summary.rerun_passed, {'A/testLost()': LIFECYCLE})
        self.assertFalse(summary.ok)

    def test_a_skip_or_a_name_is_still_judged_by_the_first_attempt(self):
        # The second bundle holds only the rerun tests: it must not make the first attempt's skips or the plan's
        # tests look missing, nor account for a skip.
        tests = document(case('A/testLost()', 'Failed', messages=(LIFECYCLE,)), case('B/testGone()', 'Skipped'))
        summary = report.summarize(tests, elsewhere=[('the iPad plan', ['Missing/testNo()'])], local_only=[],
                                   expect=['A/testLost()'], rerun=document(case('A/testLost()')),
                                   rerun_selection=selection(('A/testLost()', LIFECYCLE)))
        self.assertEqual(summary.unaccounted, ['B/testGone()'])
        self.assertEqual(summary.unmatched, [('the iPad plan', 'Missing/testNo()')])
        self.assertFalse(summary.ok)

    def test_without_a_rerun_a_failed_test_is_failed_as_before(self):
        summary = report.summarize(self.first(), elsewhere=[('the iPad plan', ['B/testPad()'])], local_only=[])
        self.assertEqual(summary.failed, ['A/testLost()'])
        self.assertEqual(summary.rerun_passed, {})


class RerunCommandTests(unittest.TestCase):
    def run_report(self, first, arguments):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / 'tests.json'
            path.write_text(json.dumps(first), encoding='utf-8')
            output = io.StringIO()
            with contextlib.redirect_stdout(output):
                status = report.main(['--title', 'UI tests', *arguments(Path(directory)), str(path)])
            written = {each.name: each.read_text(encoding='utf-8') for each in Path(directory).iterdir()}
        return status, output.getvalue(), written

    def test_both_bundles_are_read_and_the_warnings_are_written(self):
        first = document(case('A/testOne()'), case('A/testLost()', 'Failed', messages=(LIFECYCLE,)))

        def arguments(directory):
            (directory / 'rerun.json').write_text(json.dumps(document(case('A/testLost()'))), encoding='utf-8')
            (directory / 'selection.json').write_text(
                json.dumps({'tests': selection(('A/testLost()', LIFECYCLE))}), encoding='utf-8')
            return ['--rerun', str(directory / 'rerun.json'), '--rerun-selection', str(directory / 'selection.json'),
                    '--annotations', str(directory / 'annotations.txt')]

        status, text, written = self.run_report(first, arguments)
        self.assertEqual(status, 0, text)
        self.assertIn('### UI tests: 2 passed, 0 failed, 0 skipped', text)
        self.assertIn('**Passed on its one lifecycle rerun**', text)
        self.assertEqual(written['annotations.txt'], f'::warning::UI tests: A/testLost() failed its first attempt '
                                                     f'with "{LIFECYCLE}" and passed on its one lifecycle rerun\n')

    def test_a_failed_rerun_fails_the_report_and_writes_no_warning(self):
        first = document(case('A/testLost()', 'Failed', messages=(LIFECYCLE,)))

        def arguments(directory):
            (directory / 'rerun.json').write_text(json.dumps(document(case('A/testLost()', 'Failed'))),
                                                  encoding='utf-8')
            (directory / 'selection.json').write_text(
                json.dumps({'tests': selection(('A/testLost()', LIFECYCLE))}), encoding='utf-8')
            return ['--rerun', str(directory / 'rerun.json'), '--rerun-selection', str(directory / 'selection.json'),
                    '--annotations', str(directory / 'annotations.txt')]

        status, text, written = self.run_report(first, arguments)
        self.assertEqual(status, 1)
        self.assertIn('failed its one lifecycle rerun', text)
        self.assertEqual(written['annotations.txt'], '')

    def test_the_two_rerun_files_go_together(self):
        with contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit) as stopped:
            report.main(['--title', 'UI tests', '--rerun', 'rerun.json', 'tests.json'])
        self.assertEqual(stopped.exception.code, 2)


class RepositoryTests(unittest.TestCase):
    """The two lists against the UI test sources, so a renamed or removed test is caught at the push, before a
    night's run names it."""

    def assert_declared(self, names, source):
        declared = declared_tests()
        self.assertGreater(len(declared), 20)
        for name in names:
            owner, _, test = name.partition('/')
            self.assertIn(owner, declared, f'{source} names a class that is not in EhPandaUITests: {name}')
            if test:
                self.assertIn(test, declared[owner], f'{source} names a test that is not in EhPandaUITests: {name}')

    def test_the_ipad_plan_selects_tests_that_exist(self):
        self.assert_declared(report.selected(json.loads(PAD_PLAN.read_text(encoding='utf-8'))), PAD_PLAN.name)

    def test_the_ipad_plan_selects_every_native_visual_policy_test(self):
        # The policy tests run nightly on both devices (D-33): the iPhone plan runs the whole bundle, so a method the
        # iPad plan does not select would silently run on one device only.
        source = (SOURCES / 'NativeVisualPolicyUITests.swift').read_text(encoding='utf-8')
        body = source.split('final class NativeVisualPolicyUITests', 1)[1]
        methods = set(re.findall(r'func (test\w+)\(\)', body))
        self.assertGreater(len(methods), 0)
        prefix = 'NativeVisualPolicyUITests/'
        selected = {name[len(prefix):].removesuffix('()')
                    for name in report.selected(json.loads(PAD_PLAN.read_text(encoding='utf-8')))
                    if name.startswith(prefix)}
        self.assertEqual(methods, selected)

    def test_the_local_only_list_names_tests_that_exist_and_says_why(self):
        tests = json.loads(LOCAL_ONLY.read_text(encoding='utf-8'))['tests']
        self.assert_declared(tests, LOCAL_ONLY.name)
        for name, reason in tests.items():
            self.assertTrue(reason.strip(), f'{name} has no reason')

    def test_no_test_is_named_by_both_lists(self):
        pad = report.selected(json.loads(PAD_PLAN.read_text(encoding='utf-8')))
        local = json.loads(LOCAL_ONLY.read_text(encoding='utf-8'))['tests']
        for name in pad:
            self.assertFalse(any(report.covers(other, name) for other in local), name)

    def test_no_plan_repeats_a_test(self):
        # A test that passes on its second run is a flaky test, and a plan that runs it again hides that. Every plan
        # of the repository runs a test once, in its defaults and in each of its configurations.
        plans = sorted(ROOT.glob('*.xctestplan')) + sorted((ROOT / 'AppPackage/Tests').glob('*.xctestplan'))
        self.assertIn(PHONE_PLAN, plans)
        self.assertIn(PAD_PLAN, plans)
        self.assertGreater(len(plans), 4)
        for path in plans:
            document = json.loads(path.read_text(encoding='utf-8'))
            for options in [document.get('defaultOptions', {})] + [
                    configuration.get('options', {}) for configuration in document.get('configurations', [])]:
                for key in ('testRepetitionMode', 'maximumTestRepetitions'):
                    self.assertNotIn(key, options, f'{path.name} repeats a test')

    def test_the_ipad_plan_sets_its_gate_and_keeps_the_iphone_plans_options(self):
        pad = json.loads(PAD_PLAN.read_text(encoding='utf-8'))
        phone = json.loads(PHONE_PLAN.read_text(encoding='utf-8'))
        options = dict(pad['defaultOptions'])
        self.assertEqual(options.pop('environmentVariableEntries'), [{'key': 'EHPANDA_IPAD_UI_TESTS', 'value': '1'}])
        self.assertEqual(options, phone['defaultOptions'])
        self.assertEqual([target['target'] for target in pad['testTargets']],
                         [target['target'] for target in phone['testTargets']])
        # Tests run in parallel unless the owner approved otherwise (AGENTS.md).
        self.assertTrue(all(target['parallelizable'] for target in pad['testTargets']))


if __name__ == '__main__':
    unittest.main()
