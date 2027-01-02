"""The advisory driver's selection, slice, sides, exit codes and safety (19-43), with stubbed captures: no simulator,
no `xcodebuild`, no export. Each test name says which edge of the driver contract it covers."""
import base64
import hashlib
import io
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from contextlib import redirect_stderr, redirect_stdout
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent))

import snapshot_advisory as advisory
import snapshot_matrix

REAL_COMPARE = advisory.compare
PNG = base64.b64decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/q842iQAAAABJRU5ErkJggg==')
HEAD_SHA = 'h' * 40
BASE_SHA = 'b' * 40
ABOUT = 'settings-pages-about'
READING = 'settings-pages-reading'
PHONE = 'EhPanda iPhone Air (phase19)'
PAD = 'EhPanda iPad Pro 11-inch (M5) (phase19)'
LIGHT = 'settings-pages-about__en__large__portrait__iphone__light'
CLASS_OF = {ABOUT: 'SettingsPagesSnapshotTests', READING: 'SettingsPagesMoreSnapshotTests'}


def options(command):
    """`{option: value}` of a runner command (every option of the runner takes one value)."""
    return {command[index]: command[index + 1] for index in range(1, len(command) - 1)
            if command[index].startswith('--')}


class AdvisoryCase(unittest.TestCase):
    """The driver with its subprocess steps replaced: `export_tree`, `git_output`, `run_command` and `compare`."""

    def setUp(self):
        advisory.CAPTURE.mkdir(parents=True, exist_ok=True)
        directory = tempfile.TemporaryDirectory(dir=advisory.CAPTURE)
        self.addCleanup(directory.cleanup)
        self.out = Path(directory.name) / 'run'
        self.commands = []
        self.exports = []
        self.git_calls = []
        self.compared = []
        # Which scenarios each side's tree holds (its test sources and its inventory).
        self.trees = {'head': [ABOUT, READING], 'base': [ABOUT, READING]}
        self.base_has_plan = True
        self.legacy_base = False
        self.diff_output = ''
        self.status_output = ''
        self.capture_status = 0
        self.write_results = True
        self.empty_results = False
        # `(pass, key)` pairs whose picture differs from the others'.
        self.variants = {}
        self.picks = None
        for name, patched in (('export_tree', self.export), ('git_output', self.git), ('run_command', self.run_stub),
                              ('compare', self.compare), ('xcode_version', lambda: 'Xcode 27.2 (27C1)'),
                              ('simulator_id', lambda name: 'UDID-' + name[:4])):
            patcher = mock.patch.object(advisory, name, patched)
            patcher.start()
            self.addCleanup(patcher.stop)
        waiting = mock.patch.object(advisory.snapshot_variation, 'wait_for_host', lambda: None)
        waiting.start()
        self.addCleanup(waiting.stop)

    # MARK: Stubs

    def export(self, revision, destination):
        self.exports.append((revision, destination))
        side = 'base' if revision == BASE_SHA else 'head'
        destination.mkdir(parents=True)
        plan = destination / advisory.PLAN
        plan.parent.mkdir(parents=True)
        if side == 'head' or self.base_has_plan:
            plan.write_text('{}')
        sources = destination / advisory.SOURCES
        (sources / 'Resources').mkdir(parents=True)
        (sources / 'Resources/scenarios.json').write_text(json.dumps(
            {'scenarios': [{'id': name, 'group': 'settings-pages'} for name in self.trees[side]]}))
        (sources / 'Matrix').mkdir()
        classes = {}
        for name in self.trees[side]:
            classes.setdefault(CLASS_OF[name], []).append(name)
        for name, held in classes.items():
            body = ''.join(f'    func test{index}() {{ try await capture(scenario: "{scenario}", factory: f) }}\n'
                           for index, scenario in enumerate(held))
            (sources / 'Matrix' / f'{name}.swift').write_text(f'final class {name}: SnapshotMatrixCase {{\n{body}}}\n')
        (sources / 'Matrix' / 'TracerOne.swift').write_text(
            'final class TracerOneSnapshotTests: SnapshotMatrixCase {\n capture(scenario: "tracer", factory: f)\n}\n')

    def git(self, *arguments):
        self.git_calls.append(arguments)
        if arguments[0] == 'merge-base':
            return BASE_SHA
        if arguments[:2] == ('rev-parse', '--verify'):
            revision = arguments[2].removesuffix('^{commit}')
            known = {'HEAD': HEAD_SHA, BASE_SHA: BASE_SHA, HEAD_SHA: HEAD_SHA}
            if revision not in known:
                raise advisory.InfrastructureError(f'unknown revision {revision}')
            return known[revision]
        if arguments == ('rev-parse', 'HEAD'):
            return HEAD_SHA
        if arguments[0] == 'diff':
            return self.diff_output
        if arguments[0] == 'status':
            return self.status_output
        raise AssertionError(arguments)

    def run_stub(self, command, cwd=None, env=None, **_):
        self.commands.append({'command': list(command), 'cwd': cwd, 'env': env})
        if command[0] == 'xcodebuild':
            if self.picks is not None:
                Path(env['TEST_RUNNER_EHPANDA_CATALOG_PICKS_OUTPUT']).write_text(json.dumps(self.picks))
            return 0
        given = options(command)
        if self.write_results:
            self.record(Path(given['--out']), given)
        return self.capture_status

    def record(self, directory, given):
        """A runner's output: `recorded` lines and pictures for the selected scenarios on the entry's axes."""
        name = directory.parent.name
        locale, _, size = given['--config'].rpartition('-')
        themes = ['light', 'dark'] if self.legacy_base and name == 'base' else given['--themes'].split(',')
        family = {'phone': 'iphone', 'pad': 'ipad'}[given['--device']]
        lines = []
        for scenario in given['--scenarios'].split(','):
            for theme in themes:
                key = '__'.join((scenario, locale, size, given['--orientation'], family, theme))
                path = directory / snapshot_matrix.key_path(key)
                path.parent.mkdir(parents=True, exist_ok=True)
                data = PNG + self.variants.get((name, key), 'same').encode()
                path.write_bytes(data)
                lines.append(json.dumps({'key': key, 'status': 'recorded', 'sha256': hashlib.sha256(data).hexdigest(),
                                         'attempts': 1, 'flaky': False}))
        (directory / 'results.jsonl').write_text('\n' if self.empty_results else '\n'.join(lines) + '\n')

    def compare(self, pairs_path, out, name):
        out.mkdir(parents=True, exist_ok=True)
        lines = [json.loads(text) for text in pairs_path.read_text().splitlines() if text.strip()]
        outcomes = [{'key': line['key'], 'outcome': 'beyond-tolerance', 'region': 'pixels:0,0,10x10',
                     'largestStep': 3, 'differingBytes': 100} for line in lines]
        (out / 'outcomes.jsonl').write_text(''.join(json.dumps(line) + '\n' for line in outcomes))
        (out / 'difference').mkdir(exist_ok=True)
        for line in lines:
            (out / 'difference' / f"{line['key']}.png").write_bytes(PNG)
        self.compared.append((out.name, name, [line['key'] for line in lines]))
        return outcomes

    # MARK: Helpers

    def advise(self, *arguments, out=None):
        stdout, stderr = io.StringIO(), io.StringIO()
        common = ['--phone', PHONE, '--pad', PAD, '--out', str(out or self.out)]
        with redirect_stdout(stdout), redirect_stderr(stderr):
            status = advisory.main([*arguments, *common])
        return status, stdout.getvalue(), stderr.getvalue()

    def captures(self):
        return [entry['command'] for entry in self.commands if entry['command'][0] != 'xcodebuild']

    def passes(self):
        """`[(pass, entry directory name)]` of the captures, in order."""
        return [(Path(options(command)['--out']).parent.name, Path(options(command)['--out']).name)
                for command in self.captures()]

    def document(self):
        return json.loads((self.out / 'advisory.json').read_text())


class SelectionTests(AdvisoryCase):
    def test_groups_select_that_inventory_groups_scenarios(self):
        rows = advisory.inventory_of(snapshot_matrix.INVENTORY)
        group = [name for name, found in rows if found == 'settings-pages']
        self.assertEqual(len(group), 26)
        self.assertEqual(advisory.selection_ids(rows, ['settings-pages'], None, False), group)
        self.assertEqual(len(advisory.selection_ids(rows, None, None, True)), len(rows))
        self.assertEqual(advisory.selection_ids(rows, None, [ABOUT], False), [ABOUT])
        self.trees = {'head': group[:1], 'base': group[:1]}
        status, _, err = self.advise('--groups', 'settings-pages', '--base', BASE_SHA)
        self.assertEqual(status, 0, err)
        self.assertEqual({options(command)['--scenarios'] for command in self.captures()}, {ABOUT})

    def test_empty_selection_unknown_group_or_scenario_exits_2_before_anything_is_exported(self):
        for case in (('--groups', 'no-such-group'), ('--scenarios', ''), ('--scenarios', 'no-such-scenario'),
                     ('--scenarios', f'{ABOUT},,{READING}')):
            with self.subTest(case=case):
                status, _, err = self.advise(*case)
                self.assertEqual(status, 2, err)
                self.assertEqual(self.exports, [])
                self.assertEqual(self.commands, [])
                self.assertFalse(self.out.exists())

    def test_a_selection_whose_every_coordinate_is_not_applicable_exits_2(self):
        rows = [(row, 'not applicable here') for row, _ in snapshot_matrix.coordinates(*snapshot_matrix.load())]
        with mock.patch.object(advisory.snapshot_matrix, 'coordinates', lambda *_: rows):
            status, _, err = self.advise('--scenarios', ABOUT)
        self.assertEqual(status, 2, err)
        self.assertIn('not applicable', err)
        self.assertEqual(self.exports, [])
        self.assertEqual(self.commands, [])

    def test_a_base_that_is_not_a_commit_exits_2(self):
        status, _, err = self.advise('--scenarios', ABOUT, '--base', 'not-a-commit')
        self.assertEqual(status, 2, err)
        self.assertEqual(self.exports, [])

    def test_a_base_without_the_matrix_test_plan_exits_2_before_any_capture(self):
        self.base_has_plan = False
        status, _, err = self.advise('--scenarios', ABOUT, '--base', BASE_SHA)
        self.assertEqual(status, 2, err)
        self.assertIn('SnapshotMatrix.xctestplan', err)
        self.assertEqual(self.commands, [])


class SliceTests(AdvisoryCase):
    def test_the_default_slice_and_the_fixed_order_of_entries_and_passes(self):
        status, _, err = self.advise('--scenarios', ABOUT, '--base', BASE_SHA,
                                     '--add', 'iphone:ja-accessibility5:landscape:dark')
        self.assertEqual(status, 0, err)
        entries = ['phone-en-large-portrait-light', 'pad-en-large-portrait-light',
                   'phone-de-accessibility5-portrait-dark', 'phone-ja-accessibility5-landscape-dark']
        self.assertEqual(self.passes(), [('warmup', entries[0]), ('warmup', entries[1])]
                         + [(name, entry) for name in ('base', 'head1', 'head2') for entry in entries])
        header = self.document()['header']
        self.assertEqual([item['config'] + ':' + item['theme'] for item in header['slice']],
                         ['en-large:light', 'en-large:light', 'de-accessibility5:dark', 'ja-accessibility5:dark'])
        self.assertEqual(header['passes'], ['warmup', 'base', 'head1', 'head2'])

    def test_the_warm_up_is_the_head_trees_first_scenario_once_per_device_and_is_never_compared(self):
        self.variants = {('warmup', LIGHT): 'different'}
        status, _, err = self.advise('--scenarios', f'{ABOUT},{READING}', '--base', BASE_SHA)
        self.assertEqual(status, 0, err)
        warm = [command for command in self.captures() if Path(options(command)['--out']).parent.name == 'warmup']
        self.assertEqual([options(command)['--scenarios'] for command in warm], [ABOUT, ABOUT])
        self.assertTrue(all(Path(options(command)['--root']).name == 'head' for command in warm))
        self.assertEqual(self.document()['changed'], [])
        self.assertTrue(all('shift' not in ' '.join(command) for command in warm))

    def test_a_slice_entry_given_twice_is_captured_once(self):
        status, _, err = self.advise(
            '--scenarios', ABOUT, '--base', BASE_SHA, '--add', 'iphone:en-large:portrait:light',
            '--add', 'iphone:ja-large:portrait:light', '--add', 'iphone:ja-large:portrait:light')
        self.assertEqual(status, 0, err)
        names = [entry for name, entry in self.passes() if name == 'head1']
        self.assertEqual(names, ['phone-en-large-portrait-light', 'pad-en-large-portrait-light',
                                 'phone-de-accessibility5-portrait-dark', 'phone-ja-large-portrait-light'])

    def test_a_malformed_add_exits_2(self):
        for text in ('iphone:en-large:portrait', 'watch:en-large:portrait:light', 'iphone:xx-large:portrait:light',
                     'iphone:en-large:upside:light', 'iphone:en-large:portrait:sepia', ''):
            with self.subTest(text=text):
                status, _, err = self.advise('--scenarios', ABOUT, '--add', text)
                self.assertEqual(status, 2, err)
                self.assertEqual(self.exports, [])

    def test_an_ipad_landscape_entry_with_workers_exits_2_and_without_them_is_captured(self):
        status, _, err = self.advise('--scenarios', ABOUT, '--add', 'ipad:en-large:landscape:light', '--workers', '2')
        self.assertEqual(status, 2, err)
        self.assertIn('clones boot in portrait', err)
        self.assertEqual(self.commands, [])
        status, _, err = self.advise('--scenarios', ABOUT, '--base', BASE_SHA, '--add', 'ipad:en-large:landscape:light')
        self.assertEqual(status, 0, err)
        self.assertIn('pad-en-large-landscape-light', [entry for _, entry in self.passes()])

    def test_every_pass_uses_the_same_worker_setting_and_none_is_passed_for_serial(self):
        self.advise('--scenarios', ABOUT, '--base', BASE_SHA)
        self.assertTrue(all('--workers' not in command for command in self.captures()))
        self.assertEqual(self.document()['header']['workers'], 'serial')
        self.commands.clear()
        self.advise('--scenarios', ABOUT, '--base', BASE_SHA, '--workers', '2', out=self.out.parent / 'again')
        self.assertTrue(self.captures())
        self.assertTrue(all(options(command)['--workers'] == '2' for command in self.captures()))
        status, _, err = self.advise('--scenarios', ABOUT, '--workers', '0', out=self.out.parent / 'zero')
        self.assertEqual(status, 2, err)

    def test_the_shift_goes_to_the_head_passes_only(self):
        self.advise('--scenarios', ABOUT, '--base', BASE_SHA, '--shift', ABOUT)
        for command in self.captures():
            name = Path(options(command)['--out']).parent.name
            self.assertEqual(options(command).get('--shift'), ABOUT if name in ('head1', 'head2') else None, name)

    def test_the_captures_run_candidate_mode_on_the_named_simulators_from_the_runner(self):
        self.advise('--scenarios', ABOUT, '--base', BASE_SHA)
        for command in self.captures():
            given = options(command)
            self.assertEqual(Path(command[0]), advisory.RUNNER)
            self.assertEqual(given['--mode'], 'candidate')
            self.assertEqual(given['--simulator'], PHONE if given['--device'] == 'phone' else PAD)
            self.assertIn(given['--themes'], ('light', 'dark'))
            self.assertIn(given['--orientation'], ('portrait', 'landscape'))

    def test_with_picks_adds_the_most_picked_locales_the_slice_lacks(self):
        self.picks = {'schema': 1, 'locales': ['en', 'de', 'ja', 'ko', 'zh-Hans', 'zh-Hant'],
                      'counts': {'large': {}, 'accessibility5': {
                          'widest': {'de': 40, 'ja': 3}, 'tallest': {'ko': 5, 'ja': 5}, 'rtl': {}}}}
        status, _, err = self.advise('--scenarios', ABOUT, '--base', BASE_SHA, '--with-picks')
        self.assertEqual(status, 0, err)
        probe = next(entry for entry in self.commands if entry['command'][0] == 'xcodebuild')
        self.assertIn('-only-testing:CatalogTextTests', probe['command'])
        self.assertEqual(Path(probe['env']['TEST_RUNNER_EHPANDA_CATALOG_PICKS_OUTPUT']), self.out / 'picks.json')
        self.assertEqual(Path(probe['cwd']), self.out / 'trees' / 'head')
        entries = [entry for name, entry in self.passes() if name == 'head1']
        # `de` (widest) is in the default slice already; `ja` wins the tie over `ko` by shipped order; no rtl pick.
        self.assertEqual(entries[-1], 'phone-ja-accessibility5-portrait-dark')
        self.assertEqual(len(entries), 4)

    def test_a_pick_without_a_test_plan_configuration_is_listed_and_not_captured(self):
        self.picks = {'schema': 1, 'locales': ['en', 'ar'], 'counts': {'large': {}, 'accessibility5': {
            'widest': {'en': 1}, 'tallest': {'en': 1}, 'rtl': {'ar': 4}}}}
        status, _, err = self.advise('--scenarios', ABOUT, '--base', BASE_SHA, '--with-picks')
        self.assertEqual(status, 0, err)
        self.assertEqual(self.document()['header']['skippedPicks'], ['rtl: ar has no test-plan configuration'])
        self.assertFalse(any('ar-' in entry for _, entry in self.passes()))

    def test_stress_locale_picks_outside_baseline_configurations_are_reported_cleanly_alongside_de(self):
        self.picks = {
            'schema': 1,
            'locales': ['en', 'de', 'ar', 'ur', 'ml'],
            'counts': {'large': {}, 'accessibility5': {
                'widest': {'ml': 18, 'de': 12},
                'tallest': {'ur': 25, 'de': 2},
                'rtl': {'ar': 9, 'ur': 4},
            }},
        }
        status, _, err = self.advise('--scenarios', ABOUT, '--base', BASE_SHA, '--with-picks')
        self.assertEqual(status, 0, err)
        self.assertEqual(
            self.document()['header']['skippedPicks'],
            [
                'widest: ml has no test-plan configuration',
                'tallest: ur has no test-plan configuration',
                'rtl: ar has no test-plan configuration',
            ],
        )
        entries = [entry for name, entry in self.passes() if name == 'head1']
        self.assertEqual(entries, [
            'phone-en-large-portrait-light',
            'pad-en-large-portrait-light',
            'phone-de-accessibility5-portrait-dark',
        ])
        self.assertEqual(advisory.STRESS_LOCALES, ('ar', 'he', 'ur', 'de', 'ru', 'el', 'ml', 'th', 'ja', 'zh-Hans'))


class SidesTests(AdvisoryCase):
    def test_one_commit_exports_one_tree_and_two_commits_two(self):
        self.advise('--scenarios', ABOUT, '--base', 'HEAD')
        self.assertEqual([revision for revision, _ in self.exports], [HEAD_SHA])
        self.exports.clear()
        self.commands.clear()
        self.advise('--scenarios', ABOUT, '--base', BASE_SHA, out=self.out.parent / 'two')
        self.assertEqual(sorted(revision for revision, _ in self.exports), sorted([HEAD_SHA, BASE_SHA]))
        trees = {Path(options(command)['--root']).name for command in self.captures()}
        self.assertEqual(trees, {'base', 'head'})

    def test_classes_and_scenarios_come_from_each_sides_own_sources(self):
        self.trees['base'] = [ABOUT]
        status, _, err = self.advise('--scenarios', f'{ABOUT},{READING}', '--base', BASE_SHA)
        self.assertEqual(status, 0, err)
        for command in self.captures():
            given = options(command)
            if Path(given['--out']).parent.name == 'warmup':
                continue
            if Path(given['--out']).parent.name == 'base':
                self.assertEqual((given['--scenarios'], given['--classes']), (ABOUT, CLASS_OF[ABOUT]))
            else:
                self.assertEqual(given['--scenarios'], f'{ABOUT},{READING}')
                self.assertEqual(sorted(given['--classes'].split(',')), sorted(CLASS_OF.values()))
        added = self.document()['added']
        self.assertTrue(added)
        self.assertTrue(all(row['key'].startswith(f'{READING}__') for row in added))
        self.assertEqual(self.document()['removed'], [])

    def test_a_scenario_only_the_base_has_is_removed(self):
        self.trees['head'] = [ABOUT]
        status, _, err = self.advise('--scenarios', f'{ABOUT},{READING}', '--base', BASE_SHA)
        self.assertEqual(status, 0, err)
        removed = self.document()['removed']
        self.assertTrue(removed)
        self.assertTrue(all(row['key'].startswith(f'{READING}__') for row in removed))

    def test_base_keys_of_an_unwanted_theme_are_dropped_before_pairing(self):
        self.legacy_base = True
        status, _, err = self.advise('--scenarios', ABOUT, '--base', BASE_SHA)
        self.assertEqual(status, 0, err)
        document = self.document()
        self.assertEqual(document['removed'], [])
        self.assertEqual(document['counts']['removed'], 0)
        light = self.out / 'passes' / 'base' / 'phone-en-large-portrait-light'
        self.assertTrue((light / 'results.unfiltered.jsonl').is_file())
        self.assertEqual([json.loads(text)['key'] for text in (light / 'results.jsonl').read_text().splitlines()],
                         [LIGHT])
        # The entry that asks for dark keeps its dark key and drops the light one.
        dark = self.out / 'passes' / 'base' / 'phone-de-accessibility5-portrait-dark'
        self.assertEqual([json.loads(text)['key'].split('__')[-1]
                          for text in (dark / 'results.jsonl').read_text().splitlines()], ['dark'])

    def test_the_header_names_commits_dirty_simulators_xcode_and_the_sorted_test_target_files(self):
        self.diff_output = 'b.swift\nAppPackage/Tests/SnapshotMatrix.xctestplan\na.swift'
        self.status_output = ' M Scripts/visual/x.py'
        status, _, err = self.advise('--scenarios', ABOUT, '--base', BASE_SHA)
        self.assertEqual(status, 0, err)
        header = self.document()['header']
        self.assertEqual((header['base'], header['head']), (BASE_SHA[:12], HEAD_SHA[:12]))
        self.assertIs(header['dirty'], True)
        self.assertEqual(header['simulators'], {'phone': PHONE, 'pad': PAD})
        self.assertEqual(header['xcode'], 'Xcode 27.2 (27C1)')
        self.assertEqual(header['testTargetFiles'],
                         sorted(['b.swift', 'AppPackage/Tests/SnapshotMatrix.xctestplan', 'a.swift']))
        diff = next(call for call in self.git_calls if call[0] == 'diff')
        self.assertEqual(diff[:4], ('diff', '--name-only', BASE_SHA, HEAD_SHA))
        self.assertEqual(diff[4], '--')
        self.assertEqual(set(diff[5:]), set(advisory.TARGET_PATHS))
        self.assertEqual(len(advisory.TARGET_PATHS), 5)

    def test_a_clean_tree_is_not_dirty_and_no_test_target_change_has_no_warning_files(self):
        self.advise('--scenarios', ABOUT, '--base', BASE_SHA)
        header = self.document()['header']
        self.assertIs(header['dirty'], False)
        self.assertEqual(header['testTargetFiles'], [])


class ResultTests(AdvisoryCase):
    def test_zero_changes_still_write_the_report(self):
        status, _, err = self.advise('--scenarios', ABOUT, '--base', 'HEAD')
        self.assertEqual(status, 0, err)
        self.assertGreater((self.out / 'report' / 'index.html').stat().st_size, 0)
        self.assertEqual(self.document()['changed'], [])
        self.assertEqual(self.document()['counts']['noise-floor'], 0)

    def test_a_changed_picture_is_the_one_key_that_differs_between_base_and_head(self):
        self.variants = {('head1', LIGHT): 'moved', ('head2', LIGHT): 'moved'}
        status, _, err = self.advise('--scenarios', ABOUT, '--base', BASE_SHA)
        self.assertEqual(status, 0, err)
        self.assertEqual([row['key'] for row in self.document()['changed']], [LIGHT])
        self.assertIn(LIGHT, (self.out / 'report' / 'index.html').read_text())
        self.assertEqual([found for label, _, found in self.compared if label == 'noise'], [[]])

    def test_a_key_that_also_differs_between_the_head_passes_is_noisy_not_changed(self):
        self.variants = {('head1', LIGHT): 'one', ('head2', LIGHT): 'two'}
        status, _, err = self.advise('--scenarios', ABOUT, '--base', BASE_SHA)
        self.assertEqual(status, 0, err)
        self.assertEqual(self.document()['changed'], [])
        self.assertEqual([row['key'] for row in self.document()['noisy']], [LIGHT])
        self.assertEqual(self.document()['counts']['noise-floor'], 1)

    def test_the_comparison_runs_on_the_phone(self):
        self.variants = {('head1', LIGHT): 'moved', ('head2', LIGHT): 'moved'}
        self.advise('--scenarios', ABOUT, '--base', BASE_SHA)
        self.assertEqual({name for _, name, _ in self.compared}, {PHONE})

    def test_no_pair_starts_no_comparison_run(self):
        pairs = self.out.parent / 'pairs.jsonl'
        pairs.write_text('')
        with mock.patch.object(advisory.snapshot_variation, 'compare') as inner:
            REAL_COMPARE(pairs, self.out.parent / 'none', PHONE)
            inner.assert_not_called()
            self.assertEqual((self.out.parent / 'none' / 'outcomes.jsonl').read_text(), '')
            pairs.write_text(json.dumps({'key': LIGHT, 'a': 'x', 'b': 'y'}) + '\n')
            REAL_COMPARE(pairs, self.out.parent / 'some', PHONE)
            inner.assert_called_once()

    def test_a_capture_that_exits_1_with_results_is_kept(self):
        self.capture_status = 1
        status, _, err = self.advise('--scenarios', ABOUT, '--base', BASE_SHA)
        self.assertEqual(status, 0, err)
        self.assertTrue((self.out / 'report' / 'index.html').is_file())

    def test_a_pass_without_results_exits_1_and_writes_no_report(self):
        self.write_results = False
        status, _, err = self.advise('--scenarios', ABOUT, '--base', BASE_SHA)
        self.assertEqual(status, 1, err)
        self.assertFalse((self.out / 'report').exists())
        self.assertFalse((self.out / 'advisory.json').exists())

    def test_a_pass_with_empty_results_exits_1_and_writes_no_report(self):
        self.empty_results = True
        status, _, err = self.advise('--scenarios', ABOUT, '--base', BASE_SHA)
        self.assertEqual(status, 1, err)
        self.assertFalse((self.out / 'report').exists())


class SafetyTests(AdvisoryCase):
    def test_out_outside_the_repositorys_capture_directory_exits_2(self):
        with tempfile.TemporaryDirectory() as elsewhere:
            for out in (Path(elsewhere) / 'run', advisory.ROOT / 'Scripts' / 'visual' / 'run', advisory.CAPTURE,
                        advisory.CAPTURE / '..' / 'run'):
                with self.subTest(out=str(out)):
                    status, _, err = self.advise('--scenarios', ABOUT, out=out)
                    self.assertEqual(status, 2, err)
                    self.assertEqual(self.exports, [])
                    self.assertEqual(self.commands, [])

    def test_a_run_changes_no_tracked_file(self):
        def state():
            return subprocess.run(['git', 'status', '--porcelain'], cwd=advisory.ROOT, capture_output=True,
                                  text=True).stdout
        before = state()
        status, _, err = self.advise('--scenarios', ABOUT, '--base', BASE_SHA)
        self.assertEqual(status, 0, err)
        self.assertEqual(before, state())

    def test_no_command_selects_the_measuring_mode(self):
        self.picks = {'schema': 1, 'locales': ['en'], 'counts': {'large': {}, 'accessibility5': {}}}
        self.advise('--scenarios', ABOUT, '--base', BASE_SHA, '--with-picks')
        self.assertTrue(self.commands)
        for entry in self.commands:
            self.assertNotIn('--measure-heights', entry['command'])

    def test_the_driver_source_never_names_the_measuring_option_in_code(self):
        code = [line for line in Path(advisory.__file__).read_text().splitlines() if not line.lstrip().startswith('#')]
        self.assertEqual([line for line in code if '--measure-heights' in line and "'" in line], [])

    def test_the_comparison_never_records_or_replaces_a_reference(self):
        self.advise('--scenarios', ABOUT, '--base', BASE_SHA)
        for command in self.captures():
            self.assertNotIn('--refs', command)
            self.assertEqual(options(command)['--mode'], 'candidate')


if __name__ == '__main__':
    unittest.main()
