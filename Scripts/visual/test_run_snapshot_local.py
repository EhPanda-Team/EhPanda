"""The local snapshot runner's argument checks (19-02, 19-10), its simulator lookup (19-18), its measuring mode
(19-20), its slice options (19-42), its capture setting (OQ-7, 19-42) and its overlapping runs (25-13)."""
import json
import os
from pathlib import Path
import subprocess
import re
import tempfile
import time
import unittest

SCRIPT = Path(__file__).resolve().parent / 'run-snapshot-local.sh'


class RunSnapshotLocalTests(unittest.TestCase):
    def run_script(self, *args):
        return subprocess.run(['bash', str(SCRIPT), *args], capture_output=True, text=True, timeout=30)

    def test_ipad_landscape_refuses_clones(self):
        # 19-10: parallel-testing clones boot in portrait whatever the turned iPad shows, so every landscape picture
        # would fail geometry; the run is refused before anything starts.
        result = self.run_script('--device', 'pad', '--orientation', 'landscape', '--workers', '2', '--config',
                                 'en-large', '--classes', 'AppWideSnapshotTests', '--mode', 'candidate', '--out',
                                 '/nonexistent/out')
        self.assertEqual(result.returncode, 2)
        self.assertIn('clones boot in portrait', result.stderr)

    def test_parallel_testing_is_disabled_without_workers(self):
        # SnapshotMatrix.xctestplan marks VisualSnapshotTests parallelizable; without --workers the local script must
        # pass `-parallel-testing-enabled NO` so xcodebuild does not spawn unconfigured clones on its own.
        text = SCRIPT.read_text()
        self.assertIn('PARALLEL=(-parallel-testing-enabled NO)', text)

    def test_the_measuring_mode_replaces_the_mode(self):
        # 19-20: `--measure-heights` is a mode of its own, so naming a mode as well is refused before anything starts.
        result = self.run_script('--device', 'phone', '--config', 'en-large', '--classes', 'SettingsSnapshotTests',
                                 '--mode', 'candidate', '--measure-heights', '--out', '/nonexistent/out')
        self.assertEqual(result.returncode, 2)
        self.assertIn('--measure-heights replaces --mode', result.stderr)

    def test_the_measuring_mode_cannot_be_named_as_a_mode(self):
        result = self.run_script('--device', 'phone', '--config', 'en-large', '--classes', 'SettingsSnapshotTests',
                                 '--mode', 'measure', '--out', '/nonexistent/out')
        self.assertEqual(result.returncode, 2)


OTHER = '11111111-1111-1111-1111-111111111111'
DUPLICATE = '22222222-2222-2222-2222-222222222222'
EXACT = '33333333-3333-3333-3333-333333333333'


def device(name, udid):
    return {'name': name, 'udid': udid, 'isAvailable': True}


class StubbedRunnerCase(unittest.TestCase):
    """The runner runs with stub `xcrun` and `xcodebuild` first on `PATH` and its locks in the case's own directory:
    nothing touches a simulator or waits for a run outside the case."""

    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.root = Path(self.directory.name)
        self.bin = self.root / 'bin'
        self.bin.mkdir()
        self.arguments = self.root / 'xcodebuild-arguments'
        self.devices = self.root / 'devices.json'
        self.stub('xcrun', f'if [ "$2" = list ]; then cat "{self.devices}"; fi')
        self.stub('xcodebuild', f'echo "$@" >>"{self.arguments}"\necho "Executed 0 tests"')

    def stub(self, name, body):
        path = self.bin / name
        path.write_text('#!/bin/bash\n' + body + '\n')
        path.chmod(0o755)

    def environment(self):
        return dict(os.environ, PATH=f'{self.bin}:{os.environ["PATH"]}', TMPDIR=str(self.root))


class SimulatorLookupTests(StubbedRunnerCase):
    def run_script(self, devices, *extra):
        self.devices.write_text(json.dumps({'devices': {'com.apple.CoreSimulator.SimRuntime.iOS-27-0': devices}}))
        return subprocess.run(
            ['bash', str(SCRIPT), '--device', 'phone', '--config', 'en-large', '--classes', 'AppWideSnapshotTests',
             '--mode', 'candidate', '--out', str(self.root / 'out'), *extra],
            capture_output=True, text=True, timeout=60, env=self.environment())

    def test_a_prefix_match_is_not_a_match(self):
        result = self.run_script([device('EhPanda iPhone Air (other)', OTHER)])
        self.assertEqual(result.returncode, 2)
        self.assertIn('No simulator named EhPanda iPhone Air.', result.stderr)
        self.assertFalse(self.arguments.exists())

    def test_a_named_simulator_is_the_destination_and_diagnostics_are_off(self):
        result = self.run_script(
            [device('EhPanda iPhone Air', EXACT), device('EhPanda iPhone Air (other)', OTHER)],
            '--simulator', 'EhPanda iPhone Air (other)')
        self.assertNotEqual(result.returncode, 2, result.stderr)
        arguments = self.arguments.read_text()
        self.assertIn(f'-destination platform=iOS Simulator,id={OTHER}', arguments)
        self.assertIn('-collect-test-diagnostics never', arguments)

    def test_two_simulators_with_one_name_are_refused(self):
        result = self.run_script([device('EhPanda iPhone Air', EXACT), device('EhPanda iPhone Air', DUPLICATE)])
        self.assertEqual(result.returncode, 2)
        self.assertIn('Several simulators named EhPanda iPhone Air.', result.stderr)
        self.assertFalse(self.arguments.exists())


class SliceOptionTests(StubbedRunnerCase):
    """`--scenarios` and `--themes` pick a slice of the matrix through the test host's environment (19-42)."""

    def run_slice(self, *extra):
        self.stub('xcodebuild', f'echo "$@" >>"{self.arguments}"\n'
                  f'env | grep ^TEST_RUNNER_ >"{self.root / "environment"}"\n'
                  'echo "Executed 5 tests"\necho "** TEST SUCCEEDED **"')
        self.devices.write_text(json.dumps({'devices': {'com.apple.CoreSimulator.SimRuntime.iOS-27-0': [
            device('EhPanda iPhone Air', EXACT)]}}))
        return subprocess.run(
            ['bash', str(SCRIPT), '--device', 'phone', '--config', 'en-large', '--classes', 'SettingsSnapshotTests',
             '--mode', 'candidate', '--out', str(self.root / 'out'), *extra],
            capture_output=True, text=True, timeout=60, env=self.environment())

    def test_scenarios_become_the_only_variable(self):
        result = self.run_slice('--scenarios', 'a,b')
        self.assertNotEqual(result.returncode, 2, result.stderr)
        self.assertIn('TEST_RUNNER_EHPANDA_SNAPSHOT_ONLY=a,b\n', (self.root / 'environment').read_text())

    def test_themes_become_the_themes_variable(self):
        result = self.run_slice('--themes', 'light')
        self.assertNotEqual(result.returncode, 2, result.stderr)
        self.assertIn('TEST_RUNNER_EHPANDA_SNAPSHOT_THEMES=light\n', (self.root / 'environment').read_text())

    def test_without_the_options_the_variables_are_not_set(self):
        self.run_slice()
        text = (self.root / 'environment').read_text()
        self.assertNotIn('EHPANDA_SNAPSHOT_ONLY', text)
        self.assertNotIn('EHPANDA_SNAPSHOT_THEMES', text)

    def test_an_unknown_theme_or_an_empty_list_is_refused_before_anything_runs(self):
        for extra in (('--themes', 'sepia'), ('--themes', ''), ('--themes', 'light,'), ('--scenarios', ''),
                      ('--scenarios', 'a,,b')):
            with self.subTest(extra=extra):
                result = self.run_slice(*extra)
                self.assertEqual(result.returncode, 2, result.stderr)
                self.assertFalse(self.arguments.exists())

    def test_both_themes_may_be_named(self):
        result = self.run_slice('--themes', 'light,dark')
        self.assertNotEqual(result.returncode, 2, result.stderr)

    def test_the_options_do_not_change_the_parallel_flags(self):
        self.run_slice()
        plain = self.arguments.read_text()
        self.arguments.unlink()
        self.run_slice('--scenarios', 'a', '--themes', 'dark')
        sliced = self.arguments.read_text()

        def flags(text):
            return [word for word in text.split() if word.startswith('-parallel-testing')]

        self.assertEqual(flags(plain), flags(sliced))
        self.assertTrue(flags(plain))


class CaptureSettingTests(StubbedRunnerCase):
    """`--root`, `--shift`, the per-test allowance and the owner's OQ-7 capture setting (19-42)."""

    def prepare(self, name='EhPanda iPhone Air'):
        # The stub records its working directory beside its arguments, one line per invocation.
        self.stub('xcodebuild', f'echo "$PWD: $@" >>"{self.arguments}"\n'
                  f'env | grep ^TEST_RUNNER_ >"{self.root / "environment"}"\n'
                  'echo "Executed 5 tests"\necho "** TEST SUCCEEDED **"')
        self.devices.write_text(json.dumps({'devices': {'com.apple.CoreSimulator.SimRuntime.iOS-27-0': [
            device(name, EXACT)]}}))

    def run_capture(self, *extra, device_name='phone'):
        name = 'EhPanda iPad Pro 11-inch (M5)' if device_name == 'pad' else 'EhPanda iPhone Air'
        self.prepare(name)
        return subprocess.run(
            ['bash', str(SCRIPT), '--device', device_name, '--config', 'en-large', '--classes',
             'SettingsSnapshotTests', '--mode', 'candidate', '--out', str(self.root / 'out'), *extra],
            capture_output=True, text=True, timeout=60, env=self.environment())

    def tree(self, name='tree', project=True, plan=True):
        tree = self.root / name
        if project:
            (tree / 'EhPanda.xcodeproj').mkdir(parents=True)
        if plan:
            (tree / 'AppPackage' / 'Tests').mkdir(parents=True, exist_ok=True)
            (tree / 'AppPackage' / 'Tests' / 'SnapshotMatrix.xctestplan').write_text('{}')
        tree.mkdir(exist_ok=True)
        return tree

    def capture_lines(self):
        return self.arguments.read_text().splitlines()

    def test_root_runs_the_capture_from_that_tree(self):
        tree = self.tree()
        result = self.run_capture('--root', str(tree))
        self.assertNotEqual(result.returncode, 2, result.stderr)
        directory, _, _ = self.capture_lines()[-1].partition(': ')
        self.assertEqual(Path(directory).resolve(), tree.resolve())

    def test_without_root_the_capture_runs_from_the_scripts_own_checkout(self):
        self.run_capture()
        directory, _, _ = self.capture_lines()[-1].partition(': ')
        self.assertEqual(Path(directory).resolve(), SCRIPT.parents[2].resolve())

    def test_a_tree_without_the_project_or_the_test_plan_is_refused_before_anything_runs(self):
        for name, kwargs in (('no-project', {'project': False}), ('no-plan', {'plan': False})):
            with self.subTest(name=name):
                result = self.run_capture('--root', str(self.tree(name, **kwargs)))
                self.assertEqual(result.returncode, 2, result.stderr)
                self.assertFalse(self.arguments.exists())

    def test_a_missing_tree_or_an_empty_root_is_refused(self):
        for value in (str(self.root / 'absent'), ''):
            with self.subTest(value=value):
                result = self.run_capture('--root', value)
                self.assertEqual(result.returncode, 2, result.stderr)
                self.assertFalse(self.arguments.exists())

    def test_the_ipad_turn_stays_in_the_scripts_checkout_while_the_capture_uses_root(self):
        tree = self.tree()
        result = self.run_capture('--root', str(tree), device_name='pad')
        self.assertNotEqual(result.returncode, 2, result.stderr)
        turn_build, turn, capture_build, capture = self.capture_lines()
        self.assertIn('build-for-testing', turn_build)
        self.assertIn('VisualCaptureOrientationUITests', turn)
        self.assertIn('build-for-testing', capture_build)
        for line in (turn_build, turn):
            self.assertEqual(Path(line.partition(': ')[0]).resolve(), SCRIPT.parents[2].resolve())
        for line in (capture_build, capture):
            self.assertEqual(Path(line.partition(': ')[0]).resolve(), tree.resolve())

    def test_shift_becomes_the_shift_variable(self):
        result = self.run_capture('--shift', 'settings-pages-about')
        self.assertNotEqual(result.returncode, 2, result.stderr)
        self.assertIn('TEST_RUNNER_EHPANDA_SNAPSHOT_SHIFT=settings-pages-about\n',
                      (self.root / 'environment').read_text())

    def test_without_shift_the_variable_is_not_set(self):
        self.run_capture()
        self.assertNotIn('EHPANDA_SNAPSHOT_SHIFT', (self.root / 'environment').read_text())

    def test_an_empty_shift_is_refused_before_anything_runs(self):
        result = self.run_capture('--shift', '')
        self.assertEqual(result.returncode, 2, result.stderr)
        self.assertFalse(self.arguments.exists())

    def test_the_options_never_change_the_mode_or_the_references(self):
        tree = self.tree()
        self.run_capture('--root', str(tree), '--scenarios', 'a', '--themes', 'dark', '--shift', 'a')
        environment = (self.root / 'environment').read_text()
        self.assertIn('TEST_RUNNER_EHPANDA_SNAPSHOT_MODE=candidate\n', environment)
        self.assertNotIn('EHPANDA_SNAPSHOT_REFERENCES', environment)

    def test_the_capture_carries_the_per_test_allowance(self):
        self.run_capture()
        arguments = self.capture_lines()[-1]
        self.assertIn('-test-timeouts-enabled YES', arguments)
        self.assertIn('-default-test-execution-time-allowance 300', arguments)
        self.assertIn('-maximum-test-execution-time-allowance 600', arguments)

    def test_the_capture_is_serial_by_default_and_parallel_with_workers(self):
        # OQ-7, owner decision 2026-11-30: one simulator at a time unless --workers asks for clones.
        self.run_capture()
        self.assertIn('-parallel-testing-enabled NO', self.capture_lines()[-1])
        self.assertNotIn('-parallel-testing-worker-count', self.capture_lines()[-1])
        self.arguments.unlink()
        self.run_capture('--workers', '2')
        arguments = self.capture_lines()[-1]
        self.assertIn('-parallel-testing-enabled YES -parallel-testing-worker-count 2', arguments)
        self.assertNotIn('-parallel-testing-enabled NO', arguments)

    def test_the_owners_approval_sits_directly_above_the_serial_default(self):
        # AGENTS.md: the approval is written immediately above the exact line it covers, with its reason and scope.
        lines = SCRIPT.read_text().splitlines()
        index = lines.index('PARALLEL=(-parallel-testing-enabled NO)')
        block = []
        while lines[index - 1 - len(block)].startswith('#'):
            block.insert(0, lines[index - 1 - len(block)])
        text = ' '.join(line.lstrip('# ').strip() for line in block)
        self.assertTrue(block, 'no comment directly above the serial default')
        for part in ('2026-11-30', '"One at a time"', 'advisory and acceptance capture invocations only'):
            self.assertIn(part, text)
        self.assertRegex(text, r'owner')
        self.assertRegex(text, r'--workers')

    def test_serial_is_written_once_for_the_capture_and_once_for_the_ipad_turn(self):
        self.assertEqual(len(re.findall(r'-parallel-testing-enabled NO', SCRIPT.read_text())), 2)

    def test_the_gate_only_rerun_path_and_deleted_tools_are_gone_from_the_capture(self):
        root = SCRIPT.parents[2]
        files = [SCRIPT,
                 root / 'AppPackage/Tests/VisualSnapshotTests/Matrix/SnapshotMatrixCase.swift',
                 root / 'AppPackage/Sources/VisualSnapshotSupport/SnapshotResultWriter.swift',
                 root / 'AppPackage/Tests/VisualSnapshotTests/Matrix/StepBudget.swift']
        deleted = re.compile(r'KEEP_CAPTURED|keepCaptured|snapshot[-_]gate|'
                             r'snapshot_shard|snapshot_aggregate|run-shard',  # v1-absence-guard
                             re.IGNORECASE)
        for path in files:
            with self.subTest(path=path.name):
                self.assertEqual(deleted.findall(path.read_text()), [])


class OverlappingRunTests(StubbedRunnerCase):
    """Runs on different simulators overlap; runs on one simulator, and builds, go one at a time. The stub `xcodebuild`
    records when each call begins and ends, and a test holds its call open until the case lets it go."""

    def setUp(self):
        super().setUp()
        self.events = self.root / 'events'
        self.events.touch()
        self.release = self.root / 'release'
        self.stub('xcodebuild', f'''products=$(sed -E 's/.*-testProductsPath ([^ ]*).*/\\1/' <<<"$*")
run=$(basename "$(dirname "$(dirname "$products")")")
echo "begin $1 $run" >>"{self.events}"
if [ "$1" = build-for-testing ]; then
    sleep 0.3
    mkdir -p "$products"
else
    [ -d "$products" ] || echo "missing-products $run" >>"{self.events}"
    until [ -e "{self.release}" ]; do sleep 0.05; done
fi
echo "end $1 $run" >>"{self.events}"
echo "Executed 5 tests"
echo "** TEST SUCCEEDED **"''')
        self.devices.write_text(json.dumps({'devices': {'com.apple.CoreSimulator.SimRuntime.iOS-27-0': [
            device('EhPanda iPhone Air', EXACT), device('EhPanda iPhone Air (other)', OTHER)]}}))

    def start(self, out, simulator='EhPanda iPhone Air'):
        run = subprocess.Popen(
            ['bash', str(SCRIPT), '--device', 'phone', '--config', 'en-large', '--classes', 'SettingsSnapshotTests',
             '--mode', 'candidate', '--simulator', simulator, '--out', str(self.root / out)],
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, env=self.environment())
        self.addCleanup(run.stdout.close)
        self.addCleanup(run.wait)
        self.addCleanup(self.release.touch)
        return run

    def wait_for(self, *events):
        deadline = time.monotonic() + 30
        while not set(events) <= set(self.events.read_text().splitlines()):
            self.assertLess(time.monotonic(), deadline, self.events.read_text())
            time.sleep(0.05)

    def test_runs_on_two_simulators_test_at_the_same_time_and_build_one_after_the_other(self):
        self.start('first')
        self.start('second', simulator='EhPanda iPhone Air (other)')
        self.wait_for('begin test-without-building first', 'begin test-without-building second')
        events = self.events.read_text().splitlines()
        self.assertFalse([event for event in events if event.startswith(('end test', 'missing-products'))], events)
        builds = [event.split()[0] for event in events if ' build-for-testing ' in event]
        self.assertEqual(builds, ['begin', 'end', 'begin', 'end'])

    def test_a_second_run_on_the_same_simulator_waits_for_the_first(self):
        first = self.start('first')
        self.wait_for('begin test-without-building first')
        second = self.start('second')
        self.assertEqual(second.stdout.readline(), 'Waiting for another run on EhPanda iPhone Air.\n')
        self.assertNotIn('second', self.events.read_text())
        self.release.touch()
        first.wait(timeout=30)
        second.wait(timeout=30)
        events = self.events.read_text().splitlines()
        self.assertLess(events.index('end test-without-building first'), events.index('begin build-for-testing second'))

    def test_a_run_never_looks_for_another_xcodebuild(self):
        self.assertNotIn('pgrep', SCRIPT.read_text())

    def test_a_run_removes_its_products(self):
        self.release.touch()
        run = self.start('first')
        run.wait(timeout=30)
        self.assertFalse((self.root / 'first' / 'products').exists())

    def test_a_failed_build_fails_the_run_before_any_test(self):
        self.stub('xcodebuild', f'echo "$1" >>"{self.arguments}"\nexit 65')
        run = self.start('first')
        self.assertEqual(run.wait(timeout=30), 1)
        self.assertIn('Could not build the matrix tests', run.stdout.read())
        self.assertEqual(self.arguments.read_text().split(), ['build-for-testing'])


class MeasuringModeTests(StubbedRunnerCase):
    """The measuring run's summary reads `heights.jsonl`; the stub `xcodebuild` writes it where the test host would."""

    def run_measuring(self, heights):
        body = (f'echo "$@" >>"{self.arguments}"\n'
                'if [ "$1" = build-for-testing ]; then exit 0; fi\n'
                f'echo "$TEST_RUNNER_EHPANDA_SNAPSHOT_MODE" >"{self.root / "mode"}"\n'
                'echo "Executed 5 tests"\necho "** TEST SUCCEEDED **"\n')
        if heights is not None:
            written = self.root / 'heights.jsonl'
            written.write_text(''.join(json.dumps(line) + '\n' for line in heights))
            body += f'cp "{written}" "$TEST_RUNNER_EHPANDA_SNAPSHOT_OUTPUT/heights.jsonl"\n'
        self.stub('xcodebuild', body)
        self.devices.write_text(json.dumps({'devices': {'com.apple.CoreSimulator.SimRuntime.iOS-27-0': [
            device('EhPanda iPhone Air', EXACT)]}}))
        return subprocess.run(
            ['bash', str(SCRIPT), '--device', 'phone', '--config', 'en-large', '--classes', 'SettingsSnapshotTests',
             '--measure-heights', '--out', str(self.root / 'out')],
            capture_output=True, text=True, timeout=60, env=self.environment())

    def line(self, key, status, **fields):
        return {'key': key, 'status': status, 'neededPoints': None, 'screenPoints': None, 'steps': 0, 'reason': None,
                **fields}

    def test_the_run_selects_the_measuring_mode_and_counts_each_status(self):
        result = self.run_measuring([self.line('a', 'measured', neededPoints=912, screenPoints=912),
                                     self.line('b', 'measured', neededPoints=1200, screenPoints=912, steps=1),
                                     self.line('c', 'notApplicable')])
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual((self.root / 'mode').read_text().strip(), 'measure')
        self.assertIn('measured=2', result.stdout)
        self.assertIn('notApplicable=1', result.stdout)
        self.assertIn('cannot-cover=0', result.stdout)

    def test_a_scroll_view_that_does_not_grow_is_a_finding_not_a_failure(self):
        result = self.run_measuring([self.line('a', 'measured', neededPoints=912, screenPoints=912),
                                     self.line('b', 'cannot-cover', reason='cannot-cover:UIScrollView')])
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('cannot-cover=1', result.stdout)

    def test_an_error_or_a_page_that_never_converged_fails_the_run(self):
        for status in ('error', 'did-not-converge'):
            with self.subTest(status=status):
                result = self.run_measuring([self.line('a', 'measured', neededPoints=912, screenPoints=912),
                                             self.line('b', status)])
                self.assertEqual(result.returncode, 1)
                self.assertIn(f'{status}=1', result.stdout)

    def test_a_run_without_heights_fails(self):
        result = self.run_measuring(None)
        self.assertEqual(result.returncode, 1)

    def test_an_empty_heights_file_fails(self):
        result = self.run_measuring([])
        self.assertEqual(result.returncode, 1)

    def test_an_earlier_runs_heights_are_not_read_as_this_ones(self):
        out = self.root / 'out'
        out.mkdir()
        (out / 'heights.jsonl').write_text(json.dumps(self.line('stale', 'measured', neededPoints=1)) + '\n')
        result = self.run_measuring(None)
        self.assertEqual(result.returncode, 1)
        self.assertFalse((out / 'heights.jsonl').exists())


if __name__ == '__main__':
    unittest.main()
