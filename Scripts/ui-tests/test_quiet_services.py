"""The simulator services ui-tests.yml switches off (quiet-services.json), and `quiet-simulator.sh` that does it."""
import json
import os
from pathlib import Path
import stat
import subprocess
import tempfile
import unittest

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
LIST = HERE / 'quiet-services.json'
SCRIPT = HERE / 'quiet-simulator.sh'

# What the app, the tests and the system need. A service whose label starts with one of these is never switched off.
NEEDED = ('com.apple.SpringBoard', 'com.apple.backboardd', 'com.apple.runningboardd', 'com.apple.cfprefsd',
          'com.apple.lsd', 'com.apple.containermanagerd', 'com.apple.accessibility', 'com.apple.AccessibilityUIServer',
          'com.apple.InputUI', 'com.apple.TextInput', 'com.apple.UIKit', 'com.apple.mobilesafari',
          'com.apple.Preferences', 'com.apple.SharingUI', 'com.apple.sharingd', 'com.apple.assetsd',
          'com.apple.mobileassetd', 'com.apple.usernotificationsd', 'com.apple.WebKit', 'com.apple.networkd',
          'com.apple.trustd', 'com.apple.tccd', 'com.apple.testmanagerd', 'com.apple.dt.', 'app.ehpanda')

FAKE_XCRUN = r'''#!/usr/bin/env python3
import os, sys
from pathlib import Path
state = Path(os.environ['FAKE_SIMCTL'])
args = sys.argv[1:]
with open(state / 'calls', 'a') as calls:
    calls.write(' '.join(args) + '\n')
if args[:2] == ['simctl', 'spawn'] and args[3:5] == ['launchctl', 'disable'] and \
        args[5].endswith(os.environ.get('FAKE_REFUSE', '-')):
    print('Could not disable', file=sys.stderr)
    sys.exit(1)
if args[:2] == ['simctl', 'spawn'] and args[3:5] == ['launchctl', 'list']:
    print('PID\tStatus\tLabel\n-\t0\tcom.apple.one')
sys.exit(0)
'''
FAKE_SLEEP = '#!/bin/sh\nif [ "$1" -le 30 ] 2>/dev/null; then exit 0; fi\nexec /bin/sleep "$@"\n'


class ListTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.document = json.loads(LIST.read_text(encoding='utf-8'))

    def test_each_service_is_named_once_and_says_what_measurement_put_it_there(self):
        labels = [each['label'] for each in self.document['services']]
        self.assertEqual(labels, sorted(set(labels)))
        self.assertTrue(labels)
        for each in self.document['services']:
            self.assertEqual(set(each), {'label', 'why'})
            self.assertRegex(each['label'], r'^com\.apple\.[A-Za-z0-9.]+$')
            self.assertRegex(each['why'], r'\d')
            self.assertGreater(len(each['why']), 60)

    def test_no_service_the_tests_or_the_system_need_is_listed(self):
        for each in self.document['services']:
            for needed in NEEDED:
                self.assertFalse(each['label'].startswith(needed), f"{each['label']} starts with {needed}")

    def test_the_file_says_where_its_numbers_come_from(self):
        for run in ('47623312499', '47652070671', '47680830548', '47717628573'):
            self.assertIn(run, self.document['about'])


class QuietCommandTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.state = Path(self.directory.name)
        bin_directory = self.state / 'bin'
        bin_directory.mkdir()
        for name, body in (('xcrun', FAKE_XCRUN), ('sleep', FAKE_SLEEP)):
            path = bin_directory / name
            path.write_text(body)
            path.chmod(path.stat().st_mode | stat.S_IEXEC)
        self.env = dict(os.environ, PATH=f'{bin_directory}:{os.environ["PATH"]}', FAKE_SIMCTL=str(self.state))

    def tearDown(self):
        self.directory.cleanup()

    def run_quiet(self, **environment):
        env = dict(self.env, **environment)
        return subprocess.run(['bash', str(SCRIPT), 'FAKE-UDID', str(LIST)], env=env, capture_output=True,
                              text=True, timeout=60)

    def calls(self):
        return (self.state / 'calls').read_text().splitlines()

    def test_the_device_is_waited_for_by_event_and_each_service_is_disabled_then_booted_out(self):
        result = self.run_quiet()
        self.assertEqual(result.returncode, 0, result.stderr)
        calls = self.calls()
        self.assertEqual(calls[0], 'simctl bootstatus FAKE-UDID -b')
        labels = [each['label'] for each in json.loads(LIST.read_text())['services']]
        expected = []
        for label in labels:
            expected += [f'simctl spawn FAKE-UDID launchctl disable user/501/{label}',
                         f'simctl spawn FAKE-UDID launchctl bootout user/501/{label}']
        self.assertEqual(calls[1:-1], expected)
        self.assertEqual(calls[-1], 'simctl spawn FAKE-UDID launchctl list')
        for label in labels:
            self.assertIn(f'switched off {label}', result.stdout)
        self.assertNotIn('sleep', ' '.join(calls))

    def test_a_service_that_cannot_be_disabled_is_reported_and_left_on_without_failing(self):
        result = self.run_quiet(FAKE_REFUSE='com.apple.PosterBoard')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('could not switch off com.apple.PosterBoard; left on', result.stderr)
        self.assertNotIn('launchctl bootout user/501/com.apple.PosterBoard', ' '.join(self.calls()))
        self.assertIn('1 left on', result.stdout)

    def test_the_screenshot_workflows_script_is_not_touched_by_it(self):
        text = (ROOT / 'Scripts/visual/hosted-simulator.sh').read_text()
        self.assertNotIn('launchctl', text)

    def test_nothing_waits_by_a_fixed_sleep(self):
        code = [line for line in SCRIPT.read_text().splitlines() if not line.lstrip().startswith('#')]
        # The watchdog of a limit sleeps for its limit and is stopped when the command ends; nothing else sleeps.
        sleeping = [line.strip() for line in code if 'sleep' in line]
        self.assertEqual(sleeping, ['(sleep "$seconds" && kill -TERM "$pid" 2>/dev/null) >/dev/null 2>&1 &'])
        self.assertIn('bootstatus "$udid" -b', '\n'.join(code))


if __name__ == '__main__':
    unittest.main()
