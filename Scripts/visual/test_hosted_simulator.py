"""The hosted simulator steps (19-04), against a fake `xcrun simctl` so no real simulator or service is touched.

Run 42533872440 failed the setup in 7 of 8 jobs on limits too short for its runners and on writes that found the
device not booted right after `bootstatus`; its first `clear-clones` waited 10 minutes for a testing device set that
did not exist yet.
"""
import json
import os
from pathlib import Path
import re
import stat
import subprocess
import tempfile
import time
import unittest

SCRIPT = Path(__file__).resolve().parent / 'hosted-simulator.sh'

# `xcrun simctl …` as the hosted runner answered it; state and the call log live in $FAKE_SIMCTL.
FAKE_XCRUN = r'''#!/usr/bin/env python3
import json, os, sys
from pathlib import Path
state = Path(os.environ['FAKE_SIMCTL'])
args = sys.argv[1:]
with open(state / 'calls', 'a') as calls:
    calls.write(' '.join(args) + '\n')
assert args[0] == 'simctl'
args = args[1:]
if args[:2] == ['--set', 'testing']:
    clones = state / 'clones.json'
    if not clones.exists():
        print('Provided set path does not exist', file=sys.stderr)
        sys.exit(1)
    devices = json.loads(clones.read_text())
    if args[2] == 'list':
        print(json.dumps({'devices': {'iOS-27-0': devices}}))
    elif args[2] == 'delete':
        clones.write_text(json.dumps([d for d in devices if d['udid'] != args[3]]))
    sys.exit(0)
command = args[0]
if command == 'create':
    print('FAKE-UDID')
elif args[:2] == ['list', 'runtimes']:
    print(json.dumps({'runtimes': [{'identifier': 'iOS-27-0', 'isAvailable': True}]}))
elif command == 'spawn':
    hang = state / 'hang'
    hangs = int(hang.read_text()) if hang.exists() else 0
    if hangs > 0:
        # As if the limit had stopped it (run 42577585956): the status of a process ended by SIGTERM.
        hang.write_text(str(hangs - 1))
        sys.exit(143)
    not_booted = state / 'not-booted'
    left = int(not_booted.read_text()) if not_booted.exists() else 0
    if left > 0:
        not_booted.write_text(str(left - 1))
        print('An error was encountered processing the command (domain=com.apple.CoreSimulator.SimError, '
              'code=405):\nProcess spawn via launchd failed because device is not booted.', file=sys.stderr)
        sys.exit(149)
    if args[2:4] == ['defaults', 'read']:
        # A boot that reset the switches: reads after a shutdown give 0.
        print('0' if (state / 'reset-on-boot').exists() and (state / 'shut-down').exists() else '1')
elif command == 'shutdown':
    (state / 'shut-down').write_text('1')
sys.exit(0)
'''
# The service restart of a failed attempt is recorded, never done.
FAKE_KILLALL = '#!/bin/sh\necho "killall $*" >> "$FAKE_SIMCTL/calls"\n'
# The script's own waits (the settle and not-booted waits, the restart's 10 s, the clone poll's 5 s) pass at once and
# are recorded; the limits' watchdogs (60 s and more) still sleep, so a command is never stopped early.
FAKE_SLEEP = ('#!/bin/sh\nif [ "$1" -le 30 ] 2>/dev/null; then echo "sleep $1" >> "$FAKE_SIMCTL/calls"; exit 0; fi\n'
              'exec /bin/sleep "$@"\n')


class HostedSimulatorTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.state = Path(self.directory.name)
        bin_directory = self.state / 'bin'
        bin_directory.mkdir()
        for name, body in (('xcrun', FAKE_XCRUN), ('killall', FAKE_KILLALL), ('sleep', FAKE_SLEEP)):
            path = bin_directory / name
            path.write_text(body)
            path.chmod(path.stat().st_mode | stat.S_IEXEC)
        self.testing_set = self.state / 'XCTestDevices'
        self.env = dict(os.environ, PATH=f'{bin_directory}:{os.environ["PATH"]}', FAKE_SIMCTL=str(self.state),
                        HOSTED_SIMULATOR_TESTING_SET=str(self.testing_set),
                        # The script stands in for a hosted runner here; the service reset runs only under CI.
                        CI='true')

    def tearDown(self):
        self.directory.cleanup()

    def run_script(self, *args):
        return subprocess.run(['bash', str(SCRIPT), *args], env=self.env, capture_output=True, text=True,
                              timeout=60)

    def calls(self):
        path = self.state / 'calls'
        return path.read_text().splitlines() if path.exists() else []

    def create(self, family='iphone'):
        return self.run_script('create', 'EhPanda measure', 'iPhone-Air', 'iOS-27-0', family)

    def test_create_sets_up_the_simulator_once(self):
        result = self.create()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout, 'FAKE-UDID\n')
        calls = self.calls()
        self.assertEqual(sum(call.startswith('simctl create') for call in calls), 1)
        # 19-10: the first write waits for `bootstatus -b` and a short settle (run 42577585956).
        first_write = next(index for index, call in enumerate(calls) if call.startswith('simctl spawn'))
        self.assertEqual(calls[first_write - 2:first_write], ['simctl bootstatus FAKE-UDID -b', 'sleep 20'])

    def test_the_switches_are_written_before_the_last_boot_and_read_back_after_it(self):
        # The accessibility runtime reads its switch at boot: written into a device that stays up, it left the first UI
        # test without an accessibility server (kAXError -25218).
        for family in ('iphone', 'ipad'):
            (self.state / 'calls').unlink(missing_ok=True)
            result = self.create(family=family)
            self.assertEqual(result.returncode, 0, result.stderr)
            calls = self.calls()
            writes = [index for index, call in enumerate(calls)
                      if call.startswith('simctl spawn FAKE-UDID defaults write')]
            reads = [index for index, call in enumerate(calls)
                     if call.startswith('simctl spawn FAKE-UDID defaults read')]
            shutdown = calls.index('simctl shutdown FAKE-UDID')
            boot = calls.index('simctl boot FAKE-UDID', shutdown)
            self.assertEqual(calls.count('simctl shutdown FAKE-UDID'), 1, family)
            self.assertLess(max(writes), shutdown, family)
            self.assertLess(boot, calls.index('simctl bootstatus FAKE-UDID -b', boot), family)
            self.assertEqual(len([index for index in reads if index > boot]), 2, family)

    def test_a_device_whose_boot_reset_a_switch_is_not_given_out(self):
        (self.state / 'reset-on-boot').write_text('1')
        result = self.create()
        self.assertEqual(result.returncode, 1)
        self.assertEqual(sum(call.startswith('simctl create') for call in self.calls()), 3)

    def test_a_write_that_its_limit_stopped_is_asked_again(self):
        # Run 42577585956: the iPad's first write after `bootstatus` hung until its 180 s limit on both attempts.
        (self.state / 'hang').write_text('2')
        result = self.create(family='ipad')
        self.assertEqual(result.returncode, 0, result.stderr)
        calls = self.calls()
        self.assertEqual(sum(call.startswith('simctl create') for call in calls), 1)
        self.assertEqual(sum(call.startswith('simctl spawn FAKE-UDID defaults write com.apple.springboard')
                             for call in calls), 3)
        self.assertIn('was stopped at its limit', result.stderr)
        self.assertNotIn('killall', ' '.join(calls))

    def test_a_write_that_finds_the_device_not_booted_boots_it_again(self):
        (self.state / 'not-booted').write_text('2')
        result = self.create(family='ipad')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout, 'FAKE-UDID\n')
        calls = self.calls()
        self.assertEqual(sum(call.startswith('simctl create') for call in calls), 1)
        # Two boots, each waited for, and the two writes that found the device not booted.
        self.assertEqual(calls.count('simctl bootstatus FAKE-UDID -b'), 4)
        self.assertNotIn('killall', ' '.join(calls))
        self.assertIn('was not booted', result.stderr)

    def test_a_device_that_stays_not_booted_fails_the_attempt(self):
        (self.state / 'not-booted').write_text('99')
        result = self.create()
        self.assertEqual(result.returncode, 1)
        calls = self.calls()
        # Three tries per write, then the attempt is deleted, the service restarted and the setup made again, three
        # attempts in all (run 42577585956 lost 7 setups on both of two).
        self.assertEqual(sum(call.startswith('simctl create') for call in calls), 3)
        self.assertEqual(sum(call.startswith('killall') for call in calls), 3)
        self.assertEqual(calls.count('simctl bootstatus FAKE-UDID -b'), 9)

    def test_settings_boots_a_shut_down_device_and_sets_both_switches_again(self):
        # 19-10: a UI test run (the iPad turn) leaves the app accessibility runtime off, and a parallel run shuts the
        # device down to clone it; the next capture needs both switches on and the device booted.
        result = self.run_script('settings', 'FAKE-UDID')
        self.assertEqual(result.returncode, 0, result.stderr)
        calls = self.calls()
        self.assertEqual(calls[0], 'simctl bootstatus FAKE-UDID -b')
        self.assertIn('simctl spawn FAKE-UDID defaults write com.apple.Accessibility ReduceMotionEnabled -bool true',
                      calls)
        self.assertIn('simctl spawn FAKE-UDID defaults write com.apple.Accessibility ApplicationAccessibilityEnabled '
                      '-bool true', calls)
        self.assertIn('simctl spawn FAKE-UDID defaults read com.apple.Accessibility ApplicationAccessibilityEnabled',
                      calls)
        self.assertFalse([call for call in calls if call.startswith(('simctl create', 'killall'))])

    def test_settings_writes_the_switches_before_a_reboot_and_reads_them_back_after_it(self):
        # The accessibility runtime reads its switch at boot, so a rerun's first UI test needs the same reboot as a new
        # device's (kAXError -25218).
        result = self.run_script('settings', 'FAKE-UDID')
        self.assertEqual(result.returncode, 0, result.stderr)
        calls = self.calls()
        writes = [index for index, call in enumerate(calls) if call.startswith('simctl spawn FAKE-UDID defaults write')]
        reads = [index for index, call in enumerate(calls) if call.startswith('simctl spawn FAKE-UDID defaults read')]
        shutdown = calls.index('simctl shutdown FAKE-UDID')
        boot = calls.index('simctl boot FAKE-UDID', shutdown)
        self.assertEqual(calls.count('simctl shutdown FAKE-UDID'), 1)
        self.assertEqual(len(writes), 2)
        self.assertLess(max(writes), shutdown)
        self.assertLess(boot, calls.index('simctl bootstatus FAKE-UDID -b', boot))
        self.assertEqual(len([index for index in reads if index > boot]), 2)

    def test_settings_fails_when_a_boot_reset_a_switch(self):
        (self.state / 'reset-on-boot').write_text('1')
        result = self.run_script('settings', 'FAKE-UDID')
        self.assertEqual(result.returncode, 1)
        self.assertNotIn('killall', ' '.join(self.calls()))

    def test_settings_fails_when_a_switch_does_not_read_back_on(self):
        (self.state / 'not-booted').write_text('99')
        result = self.run_script('settings', 'FAKE-UDID')
        self.assertEqual(result.returncode, 1)
        self.assertNotIn('killall', ' '.join(self.calls()))

    def test_the_limits_are_longer_than_the_ones_run_42533872440_overran(self):
        text = SCRIPT.read_text()
        limits = {name: int(value) for name, value in re.findall(r'^([A-Z_]+_LIMIT)=(\d+)$', text, re.MULTILINE)}
        self.assertGreater(limits['SETTING_LIMIT'], 60)
        self.assertGreater(limits['BOOTSTATUS_LIMIT'], 300)
        self.assertGreater(limits['SHUTDOWN_LIMIT'], 180)
        # Every simctl call of the setup goes through a named limit or the not-booted retry.
        self.assertNotRegex(text, r'limit [0-9]+ xcrun simctl (spawn|bootstatus|boot|create) ')

    def test_clear_clones_with_no_testing_set_is_done_at_once(self):
        started = time.monotonic()
        result = self.run_script('clear-clones', 'EhPanda measure')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertLess(time.monotonic() - started, 10)
        self.assertEqual(self.calls(), [])

    def test_clear_clones_deletes_the_clones_of_the_name(self):
        self.testing_set.mkdir()
        (self.state / 'clones.json').write_text(json.dumps([
            {'udid': 'CLONE-1', 'name': 'Clone 1 of EhPanda measure', 'state': 'Shutdown'},
            {'udid': 'OTHER', 'name': 'Clone 1 of Something else', 'state': 'Shutdown'},
        ]))
        result = self.run_script('clear-clones', 'EhPanda measure')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('simctl --set testing delete CLONE-1', self.calls())
        left = json.loads((self.state / 'clones.json').read_text())
        self.assertEqual([device['udid'] for device in left], ['OTHER'])


if __name__ == '__main__':
    unittest.main()
