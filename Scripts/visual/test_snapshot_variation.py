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
        (out / 'difference').mkdir(exist_ok=True)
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


def named(name, locale='en'):
    return f'{name}__{locale}__large__portrait__iphone__light'


def beyond(differing, area=None, step=9):
    region = None if area is None else f'pixels:1,2,{area}x1'
    return {'outcome': 'beyond-tolerance', 'region': region, 'largestStep': step, 'differingBytes': differing}


class AdvisoryBehaviourTests(AdvisoryCase):
    """Every case builds three passes of the same keys and the outcome files the two comparisons would write."""

    def three(self, base, head1, head2, change, noise, extra1=None, extra2=None):
        base = self.make_pass('base', base)
        head1 = self.make_pass('head1', head1, extra1)
        head2 = self.make_pass('head2', head2, extra2)
        change = self.compared('change', [base], [head1], change)
        noise = self.compared('noise', [head1], [head2], noise)
        return [base], [head1], [head2], change, noise

    def document(self, *args, **options):
        status, _, err, out = self.advisory(*args, **options)
        self.assertEqual(status, 0, err)
        return json.loads(out.read_text())

    def test_a_key_that_differs_in_both_comparisons_is_noisy_not_changed(self):
        one, two, three = named('one'), named('two'), named('three')
        runs = self.three({one: b'0', two: b'0', three: b'0'}, {one: b'1', two: b'1', three: b'1'},
                          {one: b'2', two: b'1', three: b'2'},
                          {one: beyond(5), two: beyond(7), three: beyond(3)},
                          {one: beyond(2), three: {'outcome': 'within-tolerance', 'differingBytes': 1}})
        document = self.document(*runs)
        self.assertEqual([row['key'] for row in document['changed']], [two, three])
        self.assertEqual(document['noisy'], [{'key': one, 'reasons': ['head-passes-differ']}])
        self.assertEqual(document['counts']['noisy'], 1)
        self.assertEqual(document['counts']['noise-floor'], 1)
        self.assertEqual(document['counts']['beyond-tolerance'], 2)

    def test_a_flaky_or_retried_head_key_is_noise_evidence_with_its_reason(self):
        one, two, three = named('one'), named('two'), named('three')
        runs = self.three({one: b'0', two: b'0', three: b'0'}, {one: b'1', two: b'1', three: b'0'},
                          {one: b'1', two: b'1', three: b'0'},
                          {one: beyond(5), two: beyond(7)}, {},
                          extra1={one: {'flaky': True}}, extra2={two: {'attempts': 3}, three: {'flaky': True}})
        document = self.document(*runs)
        self.assertEqual(document['changed'], [])
        self.assertEqual(document['noisy'], [{'key': one, 'reasons': ['flaky-in-head1']},
                                             {'key': three, 'reasons': ['flaky-in-head2']},
                                             {'key': two, 'reasons': ['attempts-3-in-head2']}])

    def test_equal_and_tolerated_pairs_are_only_counted(self):
        keys = [named(name) for name in ('digest', 'pixels', 'tolerated', 'real')]
        runs = self.three({key: b'0' for key in keys}, {keys[0]: b'0', keys[1]: b'1', keys[2]: b'2', keys[3]: b'3'},
                          {keys[0]: b'0', keys[1]: b'1', keys[2]: b'2', keys[3]: b'3'},
                          {keys[1]: {'outcome': 'identical-pixels'},
                           keys[2]: {'outcome': 'within-tolerance', 'largestStep': 1, 'differingBytes': 1},
                           keys[3]: beyond(4, 4)}, {})
        document = self.document(*runs)
        self.assertEqual([row['key'] for row in document['changed']], [keys[3]])
        self.assertEqual({name: document['counts'][name] for name in (
            'identical-digest', 'identical-pixels', 'within-tolerance', 'beyond-tolerance')},
            {'identical-digest': 1, 'identical-pixels': 1, 'within-tolerance': 1, 'beyond-tolerance': 1})
        self.assertEqual(document['noisy'], [])

    def test_changed_rows_have_a_total_order(self):
        names = ['a-small', 'b-wide', 'c-tie', 'd-tie', 'e-hundred', 'f-ninety', 'g-broken', 'h-size']
        keys = {name: named(name) for name in names}
        outcomes = {
            keys['a-small']: beyond(9, 50), keys['b-wide']: beyond(10, 1000), keys['c-tie']: beyond(10, 200),
            keys['d-tie']: beyond(10, 200), keys['e-hundred']: beyond(100, 1), keys['f-ninety']: beyond(90, 1),
            keys['g-broken']: {'outcome': 'unreadable'}, keys['h-size']: {'outcome': 'size-differs'}}
        runs = self.three({key: b'0' for key in keys.values()}, {key: b'1' for key in keys.values()},
                          {key: b'1' for key in keys.values()}, outcomes, {})
        document = self.document(*runs)
        self.assertEqual([row['key'] for row in document['changed']],
                         [keys[name] for name in ('h-size', 'g-broken', 'e-hundred', 'f-ninety', 'b-wide', 'c-tie',
                                                  'd-tie', 'a-small')])
        for row in document['changed']:
            self.assertTrue(row['differingBytes'] is None or type(row['differingBytes']) is int)

    def test_each_step_of_the_order_decides_when_the_earlier_ones_tie(self):
        first, second = named('first'), named('second')
        for outcomes, expected in (
                ({first: beyond(5, 10), second: beyond(6, 1)}, [second, first]),
                ({first: beyond(5, 10), second: beyond(5, 11)}, [second, first]),
                ({first: beyond(5, 10), second: beyond(5, 10)}, [first, second]),
                ({first: {'outcome': 'unreadable'}, second: {'outcome': 'size-differs'}}, [second, first])):
            with self.subTest(outcomes=outcomes):
                directory = tempfile.TemporaryDirectory()
                self.addCleanup(directory.cleanup)
                self.root = Path(directory.name)
                self.header = self.root / 'header.json'
                self.header.write_text(json.dumps(HEADER))
                runs = self.three({first: b'0', second: b'0'}, {first: b'1', second: b'1'},
                                  {first: b'1', second: b'1'}, outcomes, {})
                document = self.document(*runs)
                self.assertEqual([row['key'] for row in document['changed']], expected)

    def test_unrecorded_and_not_applicable_keys_are_listed_per_pass_with_reasons(self):
        one, two, three, four = named('one'), named('two'), named('three'), named('four')
        base = self.make_pass('base', {one: b'0'})
        head1 = self.make_pass('head1', {one: b'0'})
        head2 = self.make_pass('head2', {one: b'0'})
        self.unrecord(base, three, reason='settle-timeout:pixels:0,0,1x1')
        self.unrecord(head1, two, status='error', reason='render-server')
        self.unrecord(head2, four)
        for directory in (head1, head2):
            with (directory / 'results.jsonl').open('a') as results:
                results.write(json.dumps({'key': named('wide'), 'status': 'notApplicable',
                                          'reason': 'Needs a regular width.'}) + '\n')
        with (base / 'results.jsonl').open('a') as results:
            results.write(json.dumps({'key': named('another'), 'status': 'notApplicable', 'reason': 'Other.'}) + '\n')
        change = self.compared('change', [base], [head1], {})
        noise = self.compared('noise', [head1], [head2], {})
        document = self.document([base], [head1], [head2], change, noise)
        self.assertEqual(document['unrecorded'], {
            'base': {three: 'timeout: settle-timeout:pixels:0,0,1x1'}, 'head1': {two: 'error: render-server'},
            'head2': {four: 'timeout: settle-timeout:pixels:0,0,1x1'}})
        self.assertEqual(document['notApplicable'],
                         {named('another'): 'Other.', named('wide'): 'Needs a regular width.'})
        self.assertEqual(document['counts']['unrecorded'], 3)
        self.assertEqual(document['counts']['notApplicable'], 2)
        self.assertEqual(document['added'], [])
        self.assertEqual(document['removed'], [])

    def test_no_differing_pair_still_writes_a_document(self):
        one = named('one')
        runs = self.three({one: b'0'}, {one: b'0'}, {one: b'0'}, {}, {})
        document = self.document(*runs)
        self.assertEqual(document['changed'], [])
        self.assertEqual(document['counts']['identical-digest'], 1)
        self.assertEqual(document['schema'], 1)
        self.assertEqual(sorted(document), ['added', 'changed', 'counts', 'header', 'noisy', 'notApplicable',
                                            'removed', 'schema', 'unrecorded'])

    def test_every_list_and_mapping_is_sorted_by_key_and_one_input_gives_the_same_bytes(self):
        late, early, middle = named('z-late'), named('a-early'), named('m-middle')
        base = self.make_pass('base', {early: b'0', named('y-gone'): b'1', named('b-gone'): b'1'})
        head1 = self.make_pass('head1', {early: b'0', late: b'1', middle: b'1'})
        head2 = self.make_pass('head2', {early: b'0', late: b'1', middle: b'1'})
        change = self.compared('change', [base], [head1], {})
        noise = self.compared('noise', [head1], [head2], {})
        status, _, err, first = self.advisory([base], [head1], [head2], change, noise)
        self.assertEqual(status, 0, err)
        document = json.loads(first.read_text())
        self.assertEqual([row['key'] for row in document['added']], [middle, late])
        self.assertEqual([row['key'] for row in document['removed']], [named('b-gone'), named('y-gone')])
        status, _, err, second = self.advisory([base], [head1], [head2], change, noise, out=self.root / 'again.json')
        self.assertEqual(first.read_bytes(), second.read_bytes())

    def test_a_pair_without_an_outcome_line_fails(self):
        one = named('one')
        base = self.make_pass('base', {one: b'0'})
        head = self.make_pass('head1', {one: b'1'})
        head2 = self.make_pass('head2', {one: b'1'})
        change = self.compared('change', [base], [head], {one: beyond(1, 1)})
        change[1].write_text('')
        noise = self.compared('noise', [head], [head2], {})
        status, _, err, _ = self.advisory([base], [head], [head2], change, noise)
        self.assertEqual(status, 1)
        self.assertIn(f'{one}: no outcome line', err)

    def test_a_missing_outcome_file_fails_naming_it(self):
        one = named('one')
        runs = self.three({one: b'0'}, {one: b'1'}, {one: b'1'}, {one: beyond(1, 1)}, {})
        runs[3][1].unlink()
        status, _, err, _ = self.advisory(*runs)
        self.assertEqual(status, 1)
        self.assertIn('outcomes.jsonl', err)

    def test_an_unreadable_results_file_fails(self):
        one = named('one')
        runs = self.three({one: b'0'}, {one: b'0'}, {one: b'0'}, {}, {})
        (runs[2][0] / 'results.jsonl').write_text('{"key": \n')
        status, _, err, _ = self.advisory(*runs)
        self.assertEqual(status, 1)
        self.assertIn('not JSON', err)

    def test_a_picture_outcome_never_fails_the_run_and_the_run_directories_are_left_alone(self):
        names = ['a', 'b', 'c']
        keys = [named(name) for name in names]
        runs = self.three({key: b'0' for key in keys}, {key: b'1' for key in keys},
                          {key: b'2' for key in keys},
                          {keys[0]: beyond(1, 1), keys[1]: {'outcome': 'unreadable'},
                           keys[2]: {'outcome': 'size-differs'}},
                          {keys[0]: beyond(1, 1), keys[1]: {'outcome': 'unreadable'},
                           keys[2]: {'outcome': 'identical-pixels'}})
        listing = lambda: sorted(str(path.relative_to(self.root)) for directory in ('base', 'head1', 'head2')
                                 for path in (self.root / directory).rglob('*'))
        before = listing()
        status, _, err, out = self.advisory(*runs)
        self.assertEqual(status, 0, err)
        self.assertEqual(listing(), before)
        self.assertEqual(json.loads(out.read_text())['counts']['noise-floor'], 2)

    def test_the_header_is_required_and_its_warning_files_are_sorted(self):
        one = named('one')
        runs = self.three({one: b'0'}, {one: b'0'}, {one: b'0'}, {}, {})
        header = dict(HEADER, testTargetFiles=['b.swift', 'a.swift'])
        (self.root / 'warn.json').write_text(json.dumps(header))
        document = self.document(*runs, header=self.root / 'warn.json')
        self.assertEqual(document['header']['testTargetFiles'], ['a.swift', 'b.swift'])
        self.assertEqual(document['header']['slice'], HEADER['slice'])
        (self.root / 'bad.json').write_text(json.dumps({key: value for key, value in HEADER.items() if key != 'xcode'}))
        status, _, err, _ = self.advisory(*runs, header=self.root / 'bad.json')
        self.assertEqual(status, 1)
        self.assertIn('header: missing xcode', err)

    def test_the_advisory_command_has_no_artifacts_options_and_the_old_report_command_is_gone(self):
        with self.assertRaises(SystemExit), redirect_stderr(io.StringIO()):
            snapshot_variation.main(['advisory', '--base', 'a', '--head1', 'b', '--head2', 'c', '--artifacts-a', 'x',
                                     '--change-pairs', 'p', '--change-outcomes', 'o', '--noise-pairs', 'p',
                                     '--noise-outcomes', 'o', '--header', 'h', '--out', 'r'])
        with self.assertRaises(SystemExit), redirect_stderr(io.StringIO()):
            snapshot_variation.main(['report', '--a', 'a', '--b', 'b', '--pairs', 'p', '--outcomes', 'o',
                                     '--out', 'r'])

    def test_an_unknown_outcome_or_a_non_integer_measure_fails(self):
        one = named('one')
        for line, message in (({'outcome': 'sort-of-different'}, 'unknown outcome'),
                              ({'outcome': 'beyond-tolerance', 'differingBytes': '12'}, 'differingBytes'),
                              ({'outcome': 'beyond-tolerance', 'differingBytes': 3, 'region': 'somewhere'}, 'region')):
            with self.subTest(line=line):
                directory = tempfile.TemporaryDirectory()
                self.addCleanup(directory.cleanup)
                self.root = Path(directory.name)
                self.header = self.root / 'header.json'
                self.header.write_text(json.dumps(HEADER))
                runs = self.three({one: b'0'}, {one: b'1'}, {one: b'1'}, {one: line}, {})
                status, _, err, _ = self.advisory(*runs)
                self.assertEqual(status, 1)
                self.assertIn(message, err)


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
