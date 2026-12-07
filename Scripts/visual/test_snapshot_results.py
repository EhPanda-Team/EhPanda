"""The run-directory readers of `results.jsonl` (19-32) on synthetic runs."""
import json
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parent))

import snapshot_results  # noqa: E402

LIST = 'front-page-list__en__large__portrait__iphone__light'
DARK = 'front-page-list__en__large__portrait__iphone__dark'
GRID = 'front-page-grid__de__xSmall__landscape__ipad__dark'


class ResultsCase(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)

    def write(self, *lines):
        """`results.jsonl` of the run: a dictionary becomes a JSON line, a string is written as it is."""
        (self.root / 'results.jsonl').write_text(
            ''.join((json.dumps(line) if isinstance(line, dict) else line) + '\n' for line in lines))


class RecordedLinesTests(ResultsCase):
    def test_collects_each_keys_recorded_digests(self):
        self.write({'key': LIST, 'status': 'recorded', 'sha256': 'aa'},
                   {'key': DARK, 'status': 'recorded', 'sha256': 'bb'},
                   {'key': DARK, 'status': 'recorded', 'sha256': 'cc'},
                   {'key': GRID, 'status': 'timeout', 'reason': 'settle-timeout'})
        self.assertEqual(snapshot_results.recorded_lines(self.root), {LIST: {'aa'}, DARK: {'bb', 'cc'}})

    def test_a_recorded_line_without_a_digest_reads_as_the_empty_digest(self):
        self.write({'key': LIST, 'status': 'recorded'})
        self.assertEqual(snapshot_results.recorded_lines(self.root), {LIST: {''}})

    def test_blank_lines_are_skipped(self):
        self.write('', {'key': LIST, 'status': 'recorded', 'sha256': 'aa'}, '   ')
        self.assertEqual(snapshot_results.recorded_lines(self.root), {LIST: {'aa'}})

    def test_a_malformed_line_names_the_file_and_the_line_number(self):
        self.write({'key': LIST, 'status': 'recorded', 'sha256': 'aa'}, '{"key": ')
        with self.assertRaises(snapshot_results.ResultsError) as caught:
            snapshot_results.recorded_lines(self.root)
        self.assertIn(f'{self.root / "results.jsonl"}:2:', str(caught.exception))

    def test_a_line_that_is_not_a_result_names_the_file_and_the_line_number(self):
        for text in ('[1, 2]', '{"status": "recorded"}', '{"key": 3}'):
            with self.subTest(text):
                self.write(text)
                with self.assertRaises(snapshot_results.ResultsError) as caught:
                    snapshot_results.recorded_lines(self.root)
                self.assertIn(f'{self.root / "results.jsonl"}:1:', str(caught.exception))

    def test_a_directory_without_results_fails(self):
        with self.assertRaises(snapshot_results.ResultsError) as caught:
            snapshot_results.recorded_lines(self.root)
        self.assertIn('results.jsonl', str(caught.exception))

    def test_reading_writes_nothing(self):
        self.write({'key': LIST, 'status': 'recorded', 'sha256': 'aa'})
        snapshot_results.recorded_lines(self.root)
        snapshot_results.unrecorded_lines(self.root)
        self.assertEqual([path.name for path in self.root.iterdir()], ['results.jsonl'])


class UnrecordedLinesTests(ResultsCase):
    def test_keeps_the_last_ended_line_of_a_key_never_recorded(self):
        self.write({'key': GRID, 'status': 'timeout', 'reason': 'first'},
                   {'key': GRID, 'status': 'error', 'reason': 'last'},
                   {'key': LIST, 'status': 'recorded', 'sha256': 'aa'})
        self.assertEqual(snapshot_results.unrecorded_lines(self.root),
                         {GRID: {'key': GRID, 'status': 'error', 'reason': 'last'}})

    def test_a_key_recorded_after_a_timeout_is_not_unrecorded(self):
        self.write({'key': DARK, 'status': 'timeout', 'reason': 'settle-timeout'},
                   {'key': DARK, 'status': 'recorded', 'sha256': 'bb'})
        self.assertEqual(snapshot_results.unrecorded_lines(self.root), {})

    def test_a_key_recorded_before_a_later_timeout_is_not_unrecorded(self):
        self.write({'key': DARK, 'status': 'recorded', 'sha256': 'bb'},
                   {'key': DARK, 'status': 'timeout', 'reason': 'settle-timeout'})
        self.assertEqual(snapshot_results.unrecorded_lines(self.root), {})

    def test_other_statuses_are_not_unrecorded(self):
        self.write({'key': LIST, 'status': 'skipped'})
        self.assertEqual(snapshot_results.unrecorded_lines(self.root), {})

    def test_a_malformed_line_or_a_missing_file_fails(self):
        with self.assertRaises(snapshot_results.ResultsError):
            snapshot_results.unrecorded_lines(self.root)
        self.write('not json')
        with self.assertRaises(snapshot_results.ResultsError) as caught:
            snapshot_results.unrecorded_lines(self.root)
        self.assertIn(':1:', str(caught.exception))


if __name__ == '__main__':
    unittest.main()
