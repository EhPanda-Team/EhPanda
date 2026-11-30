"""The run-to-run comparison's pairs, report and compare commands (19-27) on synthetic run directories."""
import base64
import hashlib
import io
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest
from contextlib import redirect_stderr, redirect_stdout
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent))

import snapshot_matrix  # noqa: E402
import snapshot_report  # noqa: E402
import snapshot_variation  # noqa: E402

LIST = 'front-page-list__en__large__portrait__iphone__light'
DARK = 'front-page-list__en__large__portrait__iphone__dark'
GRID = 'front-page-grid__de__xSmall__landscape__ipad__dark'
ALERT = 'app-wide-app-alert__ja__accessibility5__portrait__iphone__light'


PNG = base64.b64decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/q842iQAAAABJRU5ErkJggg==')
HEADER = {'base': '1111111', 'head': '2222222', 'dirty': False, 'testTargetFiles': [], 'workers': 1,
          'simulators': {'phone': 'EhPanda iPhone Air (phase19)'}, 'xcode': 'Xcode 27.0 (27A1)',
          'slice': [{'device': 'phone', 'config': 'en-large', 'orientation': 'portrait'}],
          'passes': ['base', 'head1', 'head2']}


def digest(data):
    return hashlib.sha256(data).hexdigest()


class VariationCase(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)

    def make_run(self, directory, pictures, extra=None):
        """A local run's output: `results.jsonl` and the pictures at the baseline paths."""
        lines = []
        for key, data in pictures.items():
            path = directory / snapshot_matrix.key_path(key)
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
            line = {'key': key, 'status': 'recorded', 'sha256': digest(data), 'attempts': 1, 'flaky': False}
            line.update((extra or {}).get(key, {}))
            lines.append(json.dumps(line))
        directory.mkdir(parents=True, exist_ok=True)
        (directory / 'results.jsonl').write_text('\n'.join(lines) + '\n')
        return directory

    def unrecord(self, directory, *keys, status='timeout', reason='settle-timeout:pixels:0,0,1x1'):
        """Ends keys as a run does when it could not take them: a `timeout` or `error` line with its reason."""
        with (directory / 'results.jsonl').open('a') as results:
            for key in keys:
                results.write(json.dumps({'key': key, 'status': status, 'reason': reason}) + '\n')

    def run_main(self, *args):
        out, err = io.StringIO(), io.StringIO()
        with redirect_stdout(out), redirect_stderr(err):
            status = snapshot_variation.main([str(arg) for arg in args])
        return status, out.getvalue(), err.getvalue()


class PairsTests(VariationCase):
    def test_lists_only_the_keys_whose_digests_differ_with_both_paths(self):
        a = self.make_run(self.root / 'a', {LIST: b'1', DARK: b'2', GRID: b'3'})
        b = self.make_run(self.root / 'b', {LIST: b'1', DARK: b'x', GRID: b'y'})
        status, _, _ = self.run_main('pairs', '--a', a, '--b', b, '--out', self.root / 'out/pairs.jsonl')
        self.assertEqual(status, 0)
        lines = [json.loads(text) for text in (self.root / 'out/pairs.jsonl').read_text().splitlines()]
        self.assertEqual([line['key'] for line in lines], sorted([DARK, GRID]))
        dark = next(line for line in lines if line['key'] == DARK)
        self.assertEqual(Path(dark['a']), (a / snapshot_matrix.key_path(DARK)).resolve())
        self.assertEqual(Path(dark['b']), (b / snapshot_matrix.key_path(DARK)).resolve())
        self.assertEqual(json.loads((self.root / 'out/one-sided.json').read_text()), {'added': [], 'removed': []})
        self.assertFalse((self.root / 'out/missing.json').exists())

    def test_paths_are_absolute_when_the_sides_are_named_relatively(self):
        self.make_run(self.root / 'a', {DARK: b'2'})
        self.make_run(self.root / 'b', {DARK: b'x'})
        previous = Path.cwd()
        os.chdir(self.root)
        self.addCleanup(os.chdir, previous)
        status, _, _ = self.run_main('pairs', '--a', 'a', '--b', 'b', '--out', 'out/pairs.jsonl')
        self.assertEqual(status, 0)
        [line] = [json.loads(text) for text in (self.root / 'out/pairs.jsonl').read_text().splitlines()]
        self.assertEqual(Path(line['a']), (self.root / 'a' / snapshot_matrix.key_path(DARK)).resolve())
        self.assertEqual(Path(line['b']), (self.root / 'b' / snapshot_matrix.key_path(DARK)).resolve())

    def test_keys_on_one_side_only_are_added_and_removed_and_never_fail(self):
        a = self.make_run(self.root / 'a', {LIST: b'1', DARK: b'2'})
        b = self.make_run(self.root / 'b', {LIST: b'1', GRID: b'3'})
        status, _, err = self.run_main('pairs', '--a', a, '--b', b, '--out', self.root / 'out/pairs.jsonl')
        self.assertEqual(status, 0, err)
        self.assertEqual(json.loads((self.root / 'out/one-sided.json').read_text()),
                         {'added': [GRID], 'removed': [DARK]})

    def test_a_side_may_be_several_directories_and_a_key_in_two_of_them_fails(self):
        a = self.make_run(self.root / 'a', {LIST: b'1'})
        b1 = self.make_run(self.root / 'b1', {LIST: b'x'})
        b2 = self.make_run(self.root / 'b2', {GRID: b'3'})
        status, _, err = self.run_main('pairs', '--a', a, '--b', b1, b2, '--out', self.root / 'out/pairs.jsonl')
        self.assertEqual(status, 0, err)
        keys = [json.loads(text)['key'] for text in (self.root / 'out/pairs.jsonl').read_text().splitlines()]
        self.assertEqual(keys, [LIST])
        self.assertEqual(json.loads((self.root / 'out/one-sided.json').read_text()),
                         {'added': [GRID], 'removed': []})
        twice = self.make_run(self.root / 'b3', {LIST: b'y'})
        status, _, err = self.run_main('pairs', '--a', a, '--b', b1, twice, '--out', self.root / 'out/pairs.jsonl')
        self.assertEqual(status, 1)
        self.assertIn(f'{LIST}: in both {b1} and {twice}', err)

    def test_keys_a_side_could_not_record_are_their_own_class(self):
        a = self.make_run(self.root / 'a', {LIST: b'1'})
        self.unrecord(a, DARK, GRID)
        b = self.make_run(self.root / 'b', {LIST: b'x', DARK: b'2'})
        self.unrecord(b, GRID)
        status, out, err = self.run_main('pairs', '--a', a, '--b', b, '--out', self.root / 'out/pairs.jsonl')
        self.assertEqual(status, 0, err)
        keys = [json.loads(text)['key'] for text in (self.root / 'out/pairs.jsonl').read_text().splitlines()]
        self.assertEqual(keys, [LIST])
        self.assertEqual(json.loads((self.root / 'out/one-sided.json').read_text()), {'added': [], 'removed': []})
        self.assertEqual(json.loads((self.root / 'out/unrecorded.json').read_text()),
                         {'a': sorted([DARK, GRID]), 'b': [GRID]})
        self.assertIn('2 unrecorded in a, 1 in b', out)

    def test_a_key_the_other_side_lists_as_unrecorded_is_not_one_sided(self):
        a = self.make_run(self.root / 'a', {LIST: b'1'})
        self.unrecord(a, GRID)
        b = self.make_run(self.root / 'b', {LIST: b'1', DARK: b'2', GRID: b'3'})
        status, _, err = self.run_main('pairs', '--a', a, '--b', b, '--out', self.root / 'out/pairs.jsonl')
        self.assertEqual(status, 0, err)
        self.assertEqual(json.loads((self.root / 'out/one-sided.json').read_text()),
                         {'added': [DARK], 'removed': []})

    def test_a_timed_out_or_failed_line_for_a_key_never_recorded_is_unrecorded(self):
        a = self.make_run(self.root / 'a', {LIST: b'1', DARK: b'2', GRID: b'3'})
        run = self.make_run(self.root / 'run', {LIST: b'1'})
        self.unrecord(run, DARK)
        self.unrecord(run, GRID, status='error', reason='render-server')
        status, _, err = self.run_main('pairs', '--a', a, '--b', run, '--out', self.root / 'out/pairs.jsonl')
        self.assertEqual(status, 0, err)
        self.assertEqual(json.loads((self.root / 'out/unrecorded.json').read_text()),
                         {'a': [], 'b': sorted([DARK, GRID])})

    def test_a_key_recorded_after_a_timeout_is_a_picture_not_an_unrecorded_key(self):
        a = self.make_run(self.root / 'a', {LIST: b'1'})
        b = self.make_run(self.root / 'b', {})
        self.unrecord(b, LIST)
        with (b / 'results.jsonl').open('a') as results:
            results.write(json.dumps({'key': LIST, 'status': 'recorded', 'sha256': digest(b'x')}) + '\n')
        path = b / snapshot_matrix.key_path(LIST)
        path.parent.mkdir(parents=True)
        path.write_bytes(b'x')
        status, _, err = self.run_main('pairs', '--a', a, '--b', b, '--out', self.root / 'out/pairs.jsonl')
        self.assertEqual(status, 0, err)
        self.assertEqual(json.loads((self.root / 'out/unrecorded.json').read_text()), {'a': [], 'b': []})
        keys = [json.loads(text)['key'] for text in (self.root / 'out/pairs.jsonl').read_text().splitlines()]
        self.assertEqual(keys, [LIST])

    def test_a_key_recorded_with_two_digests_fails(self):
        a = self.make_run(self.root / 'a', {LIST: b'1'})
        b = self.make_run(self.root / 'b', {LIST: b'1'})
        with (b / 'results.jsonl').open('a') as results:
            results.write(json.dumps({'key': LIST, 'status': 'recorded', 'sha256': digest(b'2')}) + '\n')
        status, _, err = self.run_main('pairs', '--a', a, '--b', b, '--out', self.root / 'out/pairs.jsonl')
        self.assertEqual(status, 1)
        self.assertIn(f'{LIST}: {b} recorded it with 2 different digests', err)

    def test_scenarios_limit_the_keys(self):
        a = self.make_run(self.root / 'a', {LIST: b'1', GRID: b'3'})
        b = self.make_run(self.root / 'b', {LIST: b'x', ALERT: b'4'})
        status, _, _ = self.run_main('pairs', '--a', a, '--b', b, '--scenarios', 'front-page-list',
                                     '--out', self.root / 'out/pairs.jsonl')
        self.assertEqual(status, 0)
        keys = [json.loads(text)['key'] for text in (self.root / 'out/pairs.jsonl').read_text().splitlines()]
        self.assertEqual(keys, [LIST])

    def test_a_directory_without_results_fails(self):
        (self.root / 'empty').mkdir()
        a = self.make_run(self.root / 'a', {LIST: b'1'})
        status, _, err = self.run_main('pairs', '--a', a, '--b', self.root / 'empty',
                                       '--out', self.root / 'out/pairs.jsonl')
        self.assertEqual(status, 1)
        self.assertIn('no results.jsonl', err)

    def test_a_malformed_results_line_fails_naming_the_line(self):
        a = self.make_run(self.root / 'a', {LIST: b'1'})
        b = self.make_run(self.root / 'b', {LIST: b'1'})
        with (b / 'results.jsonl').open('a') as results:
            results.write('{"key": \n')
        status, _, err = self.run_main('pairs', '--a', a, '--b', b, '--out', self.root / 'out/pairs.jsonl')
        self.assertEqual(status, 1)
        self.assertIn(f'{b / "results.jsonl"}:2: not JSON', err)


class ReportTests(VariationCase):
    def write_lines(self, name, lines):
        path = self.root / name
        path.write_text(''.join(json.dumps(line) + '\n' for line in lines))
        return path

    def setUp(self):
        super().setUp()
        keys = [LIST, DARK, GRID, ALERT, 'front-page-list__de__large__landscape__iphone__dark']
        self.keys = keys
        same = {'search-root-empty__en__large__portrait__ipad__light': b's'}
        self.a = self.make_run(self.root / 'a', {key: b'a' for key in keys} | same)
        self.b = self.make_run(self.root / 'b', {key: b'b' for key in keys} | same)
        self.pairs = self.write_lines('pairs.jsonl', [{'key': key, 'a': '', 'b': ''} for key in keys])
        classes = ['beyond-tolerance', 'within-tolerance', 'identical-pixels', 'size-differs', 'beyond-tolerance']
        self.outcomes = self.write_lines('outcomes.jsonl',
                                         [{'key': key, 'outcome': outcome} for key, outcome in zip(keys, classes)])

    def test_counts_every_class_and_groups_beyond_by_scenario(self):
        status, _, _ = self.run_main('report', '--a', self.a, '--b', self.b, '--pairs', self.pairs,
                                     '--outcomes', self.outcomes, '--out', self.root / 'report.json')
        self.assertEqual(status, 0)
        document = json.loads((self.root / 'report.json').read_text())
        self.assertEqual(document['counts'], {'identical-digest': 1, 'identical-pixels': 1, 'within-tolerance': 1,
                                              'beyond-tolerance': 2, 'size-differs': 1, 'unreadable': 0})
        self.assertEqual(list(document['beyond']), ['front-page-list'])
        entry = document['beyond']['front-page-list']
        self.assertEqual(entry['count'], 2)
        self.assertEqual(entry['families'], {'iphone': 2})
        self.assertEqual(entry['orientations'], {'portrait': 1, 'landscape': 1})
        self.assertEqual(entry['themes'], {'light': 1, 'dark': 1})
        self.assertEqual(entry['locales'], {'en': 1, 'de': 1})
        self.assertEqual(entry['sizes'], {'large': 2})
        self.assertEqual(document['flaky'], {'a': [], 'b': []})
        self.assertEqual(document['unrecorded'], {'a': {}, 'b': {}})

    def test_lists_the_flaky_keys_of_each_sides_own_results(self):
        extra = {LIST: {'flaky': True}, DARK: {'attempts': 2}}
        b = self.make_run(self.root / 'flaky-b', {key: b'b' for key in self.keys}, extra)
        a = self.make_run(self.root / 'flaky-a', {key: b'a' for key in self.keys}, {GRID: {'flaky': True}})
        status, _, err = self.run_main('report', '--a', a, '--b', b, '--pairs', self.pairs,
                                       '--outcomes', self.outcomes, '--out', self.root / 'report.json')
        self.assertEqual(status, 0, err)
        self.assertEqual(json.loads((self.root / 'report.json').read_text())['flaky'],
                         {'a': [GRID], 'b': sorted([LIST, DARK])})

    def test_report_has_no_artifacts_options(self):
        with self.assertRaises(SystemExit), redirect_stderr(io.StringIO()):
            snapshot_variation.main(['report', '--a', 'a', '--b', 'b', '--pairs', 'p', '--outcomes', 'o',
                                     '--artifacts-a', 'x', '--out', 'r'])

    def test_lists_each_sides_unrecorded_keys_by_scenario(self):
        timed_out = 'reader-controls__de__xSmall__landscape__iphone__dark'
        failed = 'favorites-grid__en__accessibility5__landscape__ipad__light'
        self.unrecord(self.a, timed_out, reason='settle-timeout:pixels:0,310,912x110')
        self.unrecord(self.a, failed, status='error', reason='render-server:readChanged(sliceIndex: 13)')
        status, _, err = self.run_main('report', '--a', self.a, '--b', self.b, '--pairs', self.pairs,
                                       '--outcomes', self.outcomes, '--out', self.root / 'report.json')
        self.assertEqual(status, 0, err)
        document = json.loads((self.root / 'report.json').read_text())
        self.assertEqual(document['unrecorded'], {
            'a': {'favorites-grid': {failed: 'error: render-server:readChanged(sliceIndex: 13)'},
                  'reader-controls': {timed_out: 'timeout: settle-timeout:pixels:0,310,912x110'}},
            'b': {}})

    def test_a_pair_without_an_outcome_fails(self):
        outcomes = self.write_lines('short.jsonl', [{'key': LIST, 'outcome': 'within-tolerance'}])
        status, _, err = self.run_main('report', '--a', self.a, '--b', self.b, '--pairs', self.pairs,
                                       '--outcomes', outcomes, '--out', self.root / 'report.json')
        self.assertEqual(status, 1)
        self.assertIn(f'{DARK}: no outcome line', err)


class AdvisoryCase(VariationCase):
    """Three run directories (base, head 1, head 2) and the `pairs` and outcome files of the two comparisons."""

    def setUp(self):
        super().setUp()
        self.header = self.root / 'header.json'
        self.header.write_text(json.dumps(HEADER))

    def make_pass(self, name, pictures, extra=None):
        return self.make_run(self.root / name, pictures, extra)

    def compared(self, name, a, b, outcomes):
        """Runs `pairs` on `a` against `b`, then writes the outcome file a comparison would: `outcomes` is
        `{key: fields}`, one line per pair in order, and a difference picture per `beyond-tolerance` key."""
        out = self.root / name
        status, _, err = self.run_main('pairs', '--a', *a, '--b', *b, '--out', out / 'pairs.jsonl')
        self.assertEqual(status, 0, err)
        keys = [json.loads(text)['key'] for text in (out / 'pairs.jsonl').read_text().splitlines()]
        self.assertEqual(keys, sorted(outcomes), 'the fixture outcomes name exactly the differing pairs')
        (out / 'difference').mkdir()
        lines = []
        for key in keys:
            lines.append(json.dumps({'key': key, **outcomes[key]}))
            if outcomes[key]['outcome'] == 'beyond-tolerance':
                (out / 'difference' / f'{key}.png').write_bytes(PNG)
        (out / 'outcomes.jsonl').write_text('\n'.join(lines) + ('\n' if lines else ''))
        return out / 'pairs.jsonl', out / 'outcomes.jsonl'

    def advisory(self, base, head1, head2, change, noise, out=None, header=None):
        out = out or self.root / 'advisory.json'
        status, stdout, err = self.run_main(
            'advisory', '--base', *base, '--head1', *head1, '--head2', *head2,
            '--change-pairs', change[0], '--change-outcomes', change[1],
            '--noise-pairs', noise[0], '--noise-outcomes', noise[1], '--header', header or self.header, '--out', out)
        return status, stdout, err, out


class AdvisoryTracerTests(AdvisoryCase):
    def test_one_changed_key_and_one_added_key_reach_the_document_and_the_report(self):
        base = self.make_pass('base', {LIST: b'1', DARK: b'same'})
        head1 = self.make_pass('head1', {LIST: b'x', DARK: b'same', GRID: b'g'})
        head2 = self.make_pass('head2', {LIST: b'x', DARK: b'same', GRID: b'g'})
        change = self.compared('change', [base], [head1], {LIST: {
            'outcome': 'beyond-tolerance', 'region': 'pixels:1,2,3x4', 'largestStep': 200, 'differingBytes': 12}})
        self.assertEqual(json.loads((self.root / 'change/one-sided.json').read_text()),
                         {'added': [GRID], 'removed': []})
        noise = self.compared('noise', [head1], [head2], {})
        status, _, err, out = self.advisory([base], [head1], [head2], change, noise)
        self.assertEqual(status, 0, err)
        document = json.loads(out.read_text())
        [row] = document['changed']
        self.assertEqual((row['key'], row['class'], row['differingBytes'], row['region'], row['largestStep']),
                         (LIST, 'beyond-tolerance', 12, 'pixels:1,2,3x4', 200))
        self.assertEqual(Path(row['base']), (base / snapshot_matrix.key_path(LIST)).resolve())
        self.assertEqual(Path(row['head']), (head1 / snapshot_matrix.key_path(LIST)).resolve())
        self.assertEqual(Path(row['difference']), (self.root / 'change/difference' / f'{LIST}.png').resolve())
        picture = str((head1 / snapshot_matrix.key_path(GRID)).resolve())
        self.assertEqual(document['added'], [{'key': GRID, 'picture': picture}])
        self.assertEqual(document['removed'], [])
        self.assertEqual(document['header'], HEADER)
        self.assertEqual(document['counts']['identical-digest'], 1)
        self.assertEqual(document['counts']['beyond-tolerance'], 1)
        self.assertEqual(document['counts']['added'], 1)
        report = self.root / 'report'
        with redirect_stdout(io.StringIO()):
            self.assertEqual(snapshot_report.main(['--advisory', str(out), '--out', str(report)]), 0)
        page = (report / 'index.html').read_text()
        self.assertIn(LIST, page)
        pictures = sorted(str(path.relative_to(report)) for path in (report / 'img').rglob('*.png'))
        path = snapshot_matrix.key_path(LIST)
        self.assertEqual(pictures, sorted([f'img/base/{path}', f'img/head/{path}', f'img/difference/{path}',
                                           f'img/added/{snapshot_matrix.key_path(GRID)}']))


UDID = '33333333-3333-3333-3333-333333333333'
STUB_XCODEBUILD = '''#!/usr/bin/env python3
import json, os, sys
from pathlib import Path
Path(os.environ['STUB_ARGUMENTS']).write_text(json.dumps({'argv': sys.argv[1:], 'pairs': os.environ.get(
    'TEST_RUNNER_EHPANDA_VARIATION_PAIRS'), 'output': os.environ.get('TEST_RUNNER_EHPANDA_VARIATION_OUTPUT')}))
pairs = [json.loads(l) for l in Path(os.environ['TEST_RUNNER_EHPANDA_VARIATION_PAIRS']).read_text().splitlines()]
keep = int(os.environ.get('STUB_KEEP', len(pairs)))
lines = ''.join(json.dumps({'key': p['key'], 'outcome': 'within-tolerance'}) + '\\n' for p in pairs[:keep])
Path(os.environ['TEST_RUNNER_EHPANDA_VARIATION_OUTPUT'], 'outcomes.jsonl').write_text(lines)
'''


class CompareTests(VariationCase):
    """`compare` runs with stub `xcrun`, `pgrep` and `xcodebuild` first on `PATH`: nothing touches a simulator."""

    def setUp(self):
        super().setUp()
        self.bin = self.root / 'bin'
        self.bin.mkdir()
        devices = {'devices': {'runtime': [
            {'name': 'EhPanda iPhone Air (phase19)', 'udid': UDID, 'isAvailable': True},
            {'name': 'EhPanda iPhone Air (other)', 'udid': '11111111-1111-1111-1111-111111111111', 'isAvailable': True},
        ]}}
        (self.root / 'devices.json').write_text(json.dumps(devices))
        self.stub('xcrun', f'#!/bin/bash\ncat "{self.root / "devices.json"}"\n')
        self.stub('pgrep', '#!/bin/bash\nexit 1\n')
        self.stub('xcodebuild', STUB_XCODEBUILD)
        self.arguments = self.root / 'arguments.json'
        self.pairs = self.root / 'pairs.jsonl'
        self.pairs.write_text(''.join(json.dumps({'key': key, 'a': 'a.png', 'b': 'b.png'}) + '\n'
                                      for key in (LIST, DARK)))

    def stub(self, name, body):
        path = self.bin / name
        path.write_text(body)
        path.chmod(0o755)

    def compare(self, *extra, keep=None):
        environment = {'PATH': f'{self.bin}:{os.environ["PATH"]}', 'STUB_ARGUMENTS': str(self.arguments)}
        if keep is not None:
            environment['STUB_KEEP'] = str(keep)
        with mock.patch.dict(os.environ, environment):
            return self.run_main('compare', '--pairs', self.pairs, '--out', self.root / 'out', *extra)

    def test_runs_the_comparison_on_the_exactly_named_simulator(self):
        stale = self.root / 'out/compare.xcresult'
        stale.mkdir(parents=True)
        (stale / 'old').write_text('old')
        status, out, _ = self.compare('--simulator', 'EhPanda iPhone Air (phase19)')
        self.assertEqual(status, 0)
        self.assertIn('2 pairs compared', out)
        recorded = json.loads(self.arguments.read_text())
        self.assertIn(f'platform=iOS Simulator,id={UDID}', recorded['argv'])
        self.assertIn('-only-testing:VisualSnapshotTests/VariationComparisonTests', recorded['argv'])
        self.assertEqual(recorded['argv'][recorded['argv'].index('-testPlan') + 1], 'FeatureTests')
        self.assertIn('-collect-test-diagnostics', recorded['argv'])
        self.assertEqual(recorded['pairs'], str(self.pairs.resolve()))
        self.assertEqual(recorded['output'], str((self.root / 'out').resolve()))
        self.assertFalse((stale / 'old').exists())

    def test_a_prefix_names_no_simulator(self):
        status, _, err = self.compare('--simulator', 'EhPanda iPhone Air')
        self.assertEqual(status, 1)
        self.assertIn('No simulators named EhPanda iPhone Air.', err)

    def test_a_missing_outcome_fails(self):
        status, _, err = self.compare('--simulator', 'EhPanda iPhone Air (phase19)', keep=1)
        self.assertEqual(status, 1)
        self.assertIn('1 outcome lines for 2 pairs', err)


if __name__ == '__main__':
    unittest.main()
