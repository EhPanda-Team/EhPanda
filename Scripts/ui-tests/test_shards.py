"""The iPhone leg's split into shards (shards.py): whole, disjoint, balanced and the same on every runner."""

import contextlib
import io
import json
from pathlib import Path
import re
import tempfile
import unittest

import shards

ROOT = Path(__file__).resolve().parents[2]


class AssignTests(unittest.TestCase):
    def test_heaviest_first_onto_the_lightest_shard_with_ties_to_the_lower(self):
        seconds = {'A': 100, 'B': 60, 'C': 50, 'D': 40, 'E': 10}
        placed = shards.assign(list(seconds), seconds, 2)
        self.assertEqual(sorted(sum(placed, [])), sorted(seconds))
        loads = [sum(seconds[name] for name in each) for each in placed]
        self.assertLessEqual(max(loads) - min(loads), 100)
        self.assertEqual(placed, [['A', 'D'], ['B', 'C', 'E']])

    def test_the_split_does_not_depend_on_the_order_the_classes_are_given_in(self):
        seconds = {name: 10 * (index % 5 + 1) for index, name in enumerate('ABCDEFGHIJ')}
        self.assertEqual(shards.assign(list('ABCDEFGHIJ'), seconds, 3), shards.assign(list('JIHGFEDCBA'), seconds, 3))

    def test_a_class_without_a_record_weighs_the_median_of_the_recorded_ones(self):
        self.assertEqual(shards.weights(['A', 'B', 'N'], {'A': 10, 'B': 30}), {'A': 10, 'B': 30, 'N': 20})
        self.assertEqual(shards.weights(['N'], {}), {'N': 1.0})

    def test_a_single_shard_holds_everything(self):
        self.assertEqual(shards.assign(['B', 'A'], {'A': 1, 'B': 2}, 1), [['A', 'B']])


class SourceTests(unittest.TestCase):
    def test_the_classes_are_the_sources_xctestcases_minus_the_plans_skipped_ones(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / 'One.swift').write_text(
                'final class OneUITests: XCTestCase {\n}\nclass TwoUITests: XCTestCase {\n}\n'
            )
            (root / 'Support').mkdir()
            (root / 'Support/Helper.swift').write_text(
                'final class Helper {}\nfinal class ThreeUITests: XCTestCase {}\n'
            )
            (root / 'plan.json').write_text(json.dumps({'testTargets': [{'skippedTests': ['TwoUITests']}]}))
            self.assertEqual(shards.test_classes(root, root / 'plan.json'), ['OneUITests', 'ThreeUITests'])


class RepositoryTests(unittest.TestCase):
    """The committed sources, plan and durations."""

    @classmethod
    def setUpClass(cls):
        cls.classes = shards.test_classes()
        cls.seconds = shards.recorded()

    def test_the_classes_found_are_the_ones_the_plan_runs(self):
        self.assertGreater(len(self.classes), 25)
        for skipped in ('AppshotCaptureUITests', 'CaptureIsolationUITests', 'MarketingCaptureUITests'):
            self.assertNotIn(skipped, self.classes)
        self.assertIn('DeepLinkSchemeUITests', self.classes)

    def test_every_recorded_class_exists_and_the_record_says_where_it_comes_from(self):
        self.assertEqual(sorted(set(self.seconds) - set(self.classes)), [])
        document = json.loads(shards.DURATIONS.read_text(encoding='utf-8'))
        self.assertRegex(document['source'], r'hosted runs \d+')
        self.assertTrue(all(isinstance(value, (int, float)) and value >= 0 for value in document['seconds'].values()))

    def test_three_shards_are_whole_disjoint_and_within_the_longest_class_of_each_other(self):
        placed = shards.assign(self.classes, self.seconds, 3)
        self.assertEqual(shards.problems(self.classes, self.seconds, placed), [])
        weight = shards.weights(self.classes, self.seconds)
        loads = [sum(weight[name] for name in each) for each in placed]
        self.assertLessEqual(max(loads) - min(loads), max(weight.values()))
        self.assertLess(max(loads) / sum(loads), 0.4)

    def test_the_check_names_each_way_a_split_can_be_wrong(self):
        classes = ['A', 'B']
        self.assertEqual(shards.problems(classes, {'A': 1, 'Z': 1}, [['A'], ['B']]),
                         ['recorded class Z has no test class'])
        self.assertEqual(shards.problems(classes, {}, [['A'], []]), ['class B is in no shard', 'shard 2 is empty'])
        self.assertEqual(shards.problems(classes, {}, [['A', 'B'], ['B']]), ['class B is in more than one shard'])

    def test_the_commands_print_the_arguments_the_workflow_passes_to_xcodebuild(self):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            self.assertEqual(shards.main(['select', '--shards', '3', '--shard', '1']), 0)
        lines = out.getvalue().splitlines()
        self.assertTrue(lines)
        for line in lines:
            self.assertRegex(line, r'^-only-testing:EhPandaUITests/\w+UITests$')
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            shards.main(['classes', '--shards', '3', '--shard', '1'])
        self.assertEqual(out.getvalue().split(), [re.sub(r'^.*/', '', line) for line in lines])

    def test_every_class_runs_in_exactly_one_of_the_three_shards(self):
        seen = []
        for shard in (1, 2, 3):
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                shards.main(['classes', '--shards', '3', '--shard', str(shard)])
            seen += out.getvalue().split()
        self.assertEqual(sorted(seen), self.classes)


if __name__ == '__main__':
    unittest.main()
