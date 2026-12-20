#!/usr/bin/env python3
"""How long each app termination of a hosted UI test run took, and how many lifecycle reruns the run used.

usage: terminate_latency.py --title <title> [--slow <seconds>] [--rerun-selection <json>] [--json <out>]
                            <xcodebuild log>...

XCTest's `terminate()` waits for the simulator to report the app gone, and under load that wait is what ends a test
with `Failed to terminate <bundle id>:<pid>` (the lifecycle class of lifecycle_rerun.py, which ui-tests.yml reruns
once). xcodebuild prints each step of a UI test with the test's own clock (`t =   79.47s Terminate app.ehpanda:28921`),
so the time a termination took is the step's line to the next line that has a clock, and a termination that failed
has an `error:` line in between. The log is read as it is: nothing is run again and nothing is added to the tests.

It prints a job summary section: the number of terminations, the median and the slowest with the test it belonged to,
the ones that took `--slow` seconds or more (10 unless set), the failed ones, and the lifecycle reruns the run used
(`--rerun-selection` is `lifecycle_rerun.py --selection-out`'s file), so a rerun is counted and visible and not quietly
absorbed. `--json` writes the same account for the artifacts, a record for each termination.
"""

import argparse
import json
from pathlib import Path
import re
import statistics
import sys

TEST_STARTED = re.compile(r"^Test Case '-\[(?P<class>\w+\.)?(?P<name>[\w.]+) (?P<test>\w+)\]' started\.")
STEP = re.compile(r'^\s+t =\s+(?P<seconds>\d+(?:\.\d+)?)s (?P<text>.*)$')
TERMINATE = re.compile(r'^\s*Terminate (?P<app>[\w.\-]+):(?P<pid>\d+)$')
FAILED = re.compile(r'error: .*Failed to terminate ')
SLOW_SECONDS = 10.0


def terminations(lines, log=''):
    """`[{'log', 'test', 'app', 'at', 'seconds', 'failed'}]`, one for each `Terminate <app>:<pid>` step (pid not 0).

    The step ends at the next line with a clock. A step that is the last of its test, or of the log, has no next line
    and is not counted: there is nothing to measure it by.
    """
    found = []
    test = ''
    pending = None
    for line in lines:
        started = TEST_STARTED.match(line)
        if started:
            test = f'{started.group("name").split(".")[-1]}/{started.group("test")}'
            pending = None
            continue
        if pending is not None and FAILED.search(line):
            pending['failed'] = True
        step = STEP.match(line)
        if not step:
            continue
        seconds = float(step.group('seconds'))
        if pending is not None:
            pending['seconds'] = round(seconds - pending.pop('start'), 2)
            found.append(pending)
            pending = None
        terminate = TERMINATE.match(step.group('text'))
        if terminate and terminate.group('pid') != '0':
            pending = {'log': log, 'test': test, 'app': terminate.group('app'), 'at': seconds, 'start': seconds,
                       'failed': False}
    return found


def account(found, rerun_selection=()):
    seconds = [each['seconds'] for each in found]
    return {
        'count': len(found),
        'medianSeconds': round(statistics.median(seconds), 2) if seconds else 0,
        'maxSeconds': max(seconds, default=0),
        'failed': sum(each['failed'] for each in found),
        'lifecycleReruns': [each['id'] for each in rerun_selection],
        'terminations': found,
    }


def render(title, summary, slow=SLOW_SECONDS):
    found = summary['terminations']
    lines = [f'### {title}: terminate latency', '']
    if not found:
        lines.append('No app termination was timed in the logs.')
    else:
        slowest = max(found, key=lambda each: each['seconds'])
        lines.append(f'{summary["count"]} app terminations: median {summary["medianSeconds"]:g} s, slowest '
                     f'{slowest["seconds"]:g} s (`{slowest["test"]}`), {summary["failed"]} failed with '
                     '"Failed to terminate".')
        taking_long = [each for each in found if each['seconds'] >= slow or each['failed']]
        if taking_long:
            lines.extend(['', f'Taking {slow:g} s or more, or failed:', ''])
            lines.extend(f'- `{each["test"]}`: {each["app"]} {each["seconds"]:g} s'
                         + (' (failed)' if each['failed'] else '') for each in taking_long)
    reruns = summary['lifecycleReruns']
    lines.extend(['', f'Lifecycle reruns used: {len(reruns)}'
                  + (' (' + ', '.join(f'`{each}`' for each in reruns) + ')' if reruns else '') + '.', ''])
    return '\n'.join(lines)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--title', required=True)
    parser.add_argument('--slow', type=float, default=SLOW_SECONDS)
    parser.add_argument('--rerun-selection', type=Path)
    parser.add_argument('--json', type=Path)
    parser.add_argument('logs', type=Path, nargs='*')
    args = parser.parse_args(argv)
    found = []
    for path in args.logs:
        if path.is_file():
            found += terminations(path.read_text(encoding='utf-8', errors='replace').splitlines(), path.name)
    selection = json.loads(args.rerun_selection.read_text(encoding='utf-8'))['tests'] \
        if args.rerun_selection and args.rerun_selection.is_file() else ()
    summary = account(found, selection)
    if args.json:
        args.json.write_text(json.dumps(summary, indent=2) + '\n', encoding='utf-8')
    print(render(args.title, summary, args.slow))
    return 0


if __name__ == '__main__':
    sys.exit(main())
