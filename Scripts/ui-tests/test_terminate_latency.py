"""The terminate latency account of a UI test run (terminate_latency.py), read from xcodebuild's own log lines."""

import contextlib
import io
import json
from pathlib import Path
import tempfile
import unittest

import terminate_latency

LOG = """\
Test Case '-[EhPandaUITests.NativeVisualPolicyUITests testColdEntryAtLarge]' started.
    t =     0.00s Start Test at 2026-12-07 00:26:49.000
    t =    39.15s     Launch app.ehpanda
    t =    39.15s         Terminate app.ehpanda:6230
    t =    41.00s Added attachment named 'iPad single-pane Home'
    t =    64.34s Terminate app.ehpanda:8692
    t =    65.40s Terminate app.ehpanda:0
    t =    65.41s Setting device orientation to Landscape Left
    t =    79.47s Terminate app.ehpanda:28921
<unknown>:0: error: -[EhPandaUITests.NativeVisualPolicyUITests testColdEntryAtLarge] : \
Failed to terminate app.ehpanda:28921: Failed to terminate app.ehpanda:0
    t =   151.23s Tear Down
Test Case '-[EhPandaUITests.NativeVisualPolicyUITests testColdEntryAtLarge]' failed (158.392 seconds).
Test Case '-[EhPandaUITests.DeepLinkSmokeUITests testGalleryLinkColdLaunchLandsOnGallery]' started.
    t =     0.00s Start Test at 2026-12-07 00:28:08.734
    t =     3.00s Terminate com.apple.Preferences:99
    t =     3.50s Wait for com.apple.springboard to idle
    t =     9.00s Terminate app.ehpanda:12
"""


class ParseTests(unittest.TestCase):
    def test_a_termination_lasts_to_the_next_line_with_a_clock_and_names_its_test(self):
        found = terminate_latency.terminations(LOG.splitlines(), 'xcodebuild-1.log')
        self.assertEqual([(each['test'], each['app'], each['seconds'], each['failed']) for each in found], [
            ('NativeVisualPolicyUITests/testColdEntryAtLarge', 'app.ehpanda', 1.85, False),
            ('NativeVisualPolicyUITests/testColdEntryAtLarge', 'app.ehpanda', 1.06, False),
            ('NativeVisualPolicyUITests/testColdEntryAtLarge', 'app.ehpanda', 71.76, True),
            ('DeepLinkSmokeUITests/testGalleryLinkColdLaunchLandsOnGallery', 'com.apple.Preferences', 0.5, False),
        ])
        self.assertEqual({each['log'] for each in found}, {'xcodebuild-1.log'})

    def test_the_pid_zero_step_is_the_end_of_a_termination_and_not_one(self):
        found = terminate_latency.terminations(LOG.splitlines())
        self.assertEqual(len(found), 4)

    def test_the_last_step_of_a_log_has_nothing_to_measure_it_by(self):
        self.assertEqual(len([each for each in terminate_latency.terminations(LOG.splitlines())
                              if each['app'] == 'app.ehpanda' and each['at'] == 9.0]), 0)

    def test_a_log_with_no_termination_gives_an_empty_account(self):
        summary = terminate_latency.account(terminate_latency.terminations(['nothing here']))
        self.assertEqual((summary['count'], summary['maxSeconds'], summary['failed']), (0, 0, 0))
        self.assertIn('No app termination was timed', terminate_latency.render('T', summary))


class RenderTests(unittest.TestCase):
    def test_the_summary_counts_the_slow_and_failed_terminations_and_the_lifecycle_reruns(self):
        found = terminate_latency.terminations(LOG.splitlines())
        text = terminate_latency.render('UI tests (ipad)', terminate_latency.account(
            found, [{'id': 'NativeVisualPolicyUITests/testColdEntryAtLarge()'}]))
        self.assertIn('### UI tests (ipad): terminate latency', text)
        self.assertIn('4 app terminations: median 1.46 s, slowest 71.76 s (`NativeVisualPolicyUITests/'
                      'testColdEntryAtLarge`), 1 failed', text)
        self.assertIn('- `NativeVisualPolicyUITests/testColdEntryAtLarge`: app.ehpanda 71.76 s (failed)', text)
        self.assertNotIn('Preferences 0.5', text)
        self.assertIn('Lifecycle reruns used: 1 (`NativeVisualPolicyUITests/testColdEntryAtLarge()`).', text)

    def test_a_run_without_a_rerun_says_so(self):
        terminations = terminate_latency.terminations(LOG.splitlines())
        text = terminate_latency.render('T', terminate_latency.account(terminations))
        self.assertIn('Lifecycle reruns used: 0.', text)


class CommandTests(unittest.TestCase):
    def test_the_command_reads_two_logs_and_the_selection_and_writes_the_record(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / 'xcodebuild-1.log').write_text(LOG)
            (root / 'xcodebuild-rerun.log').write_text(LOG.split('\n', 1)[1])
            (root / 'selection.json').write_text(json.dumps({'tests': [{'id': 'A/testB()'}]}))
            out = io.StringIO()
            with contextlib.redirect_stdout(out):
                status = terminate_latency.main([
                    '--title', 'T', '--rerun-selection', str(root / 'selection.json'), '--json',
                    str(root / 'out.json'), str(root / 'xcodebuild-1.log'), str(root / 'xcodebuild-rerun.log'),
                    str(root / 'missing.log')])
            record = json.loads((root / 'out.json').read_text())
        self.assertEqual(status, 0)
        self.assertEqual(record['lifecycleReruns'], ['A/testB()'])
        self.assertEqual({each['log'] for each in record['terminations']}, {'xcodebuild-1.log', 'xcodebuild-rerun.log'})
        self.assertIn('Lifecycle reruns used: 1', out.getvalue())


if __name__ == '__main__':
    unittest.main()
