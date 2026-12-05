#!/usr/bin/env python3
"""Picks the failed tests of a hosted UI test run that may be run once more: those XCTest's app-lifecycle
operations failed, or the simulator going away, and nothing else (ui-tests.yml).

usage: lifecycle_rerun.py [--log <xcodebuild log>] [--selection-out <json>] [--limit <n>] <tests.json>

`tests.json` is `xcrun xcresulttool get test-results tests --path <result bundle>` of the run's first attempt, and
the log is that attempt's xcodebuild log. The `-only-testing:` identifier of each test that may be rerun is
printed, one to a line, and the reason for a run that may not be goes to standard error.

A failed test qualifies when EVERY failure message it has is in the class below, each matched whole (anchored):

- `Failed to terminate <bundle id>:<pid>`
- `Application '<bundle id>' does not have a process ID`
- `Failed to activate application '<bundle id> ...' (current state: Running Background)`
- XCTest's launch failures: `Failed to launch ...` and `Timed out while launching ...`
- `Test crashed with signal term.`, only when the same log holds `Restarting after unexpected exit, crash, or test
  timeout`, that is, when the simulator or the test runner was lost.

These operations wait on the simulator (`launchd_sim` reporting an exit, SpringBoard bringing the app forward, a
launch starting), not on anything a test asserts. An assertion or probe failure, an element-wait or query timeout,
`exceeded execution time allowance`, an app crash and every message not listed above is never in the class, so a
test that fails in any of those ways is not rerun and neither is any other test of the run.

Exit status:
  0   rerun the tests printed (1 to `--limit`, 3 unless set).
  10  no rerun: some failed test is outside the class, or no test case failed (the failure is not a test's).
  11  no rerun: more tests qualify than `--limit`. The environment was broken, and the job reports it as infra.
  12  no rerun: the result could not be read (a bad command line exits 2).
"""

import argparse
import dataclasses
import json
from pathlib import Path
import re
import sys

RERUN, NOT_ELIGIBLE, TOO_MANY, UNREADABLE = 0, 10, 11, 12
LIMIT = 3

BUNDLE_ID = r'[A-Za-z0-9][A-Za-z0-9.\-]*'

# Matched whole, against one failure message each.
MESSAGES = (
    re.compile(rf'Failed to terminate ({BUNDLE_ID}):\d+(?:: Failed to terminate \1:\d+)?'),
    re.compile(rf"Application '{BUNDLE_ID}' does not have a process ID\.?"),
    re.compile(rf"Failed to activate application '{BUNDLE_ID}(?: [^']*)?' \(current state: Running Background\)\.?"),
    re.compile(r'Failed to launch \S.*'),
    re.compile(r'Timed out while launching \S.*'),
)
SIGNAL_TERM = re.compile(r'Test crashed with signal term\.')
RESTARTED = re.compile(r'^Restarting after unexpected exit, crash, or test timeout', re.MULTILINE)

PASSING = ('Passed', 'Skipped', 'Expected Failure')


@dataclasses.dataclass
class Failure:
    identifier: str  # `Class/test()`, as in the result bundle
    target: str      # the test bundle's name, `EhPandaUITests`
    messages: list

    @property
    def only_testing(self):
        """`-only-testing:` takes the target, the class and the method without its parentheses."""
        return f'-only-testing:{self.target}/{self.identifier.removesuffix("()")}'


@dataclasses.dataclass
class Decision:
    status: int
    tests: list = dataclasses.field(default_factory=list)  # [Failure] to rerun, for RERUN
    reason: str = ''


def failures(document):
    """The `Failure` of every test case of a `test-results tests` document that did not pass."""
    found = []

    def messages(node):
        own = [node['name'].strip()] if node.get('nodeType') == 'Failure Message' else []
        return own + [each for child in node.get('children', []) for each in messages(child)]

    def walk(node, target):
        if node.get('nodeType', '').endswith('test bundle'):
            target = node.get('name', target)
        if node.get('nodeType') == 'Test Case':
            if node.get('result') not in PASSING:
                found.append(Failure(node['nodeIdentifier'], target, messages(node)))
            return
        for child in node.get('children', []):
            walk(child, target)

    for node in document.get('testNodes', []):
        walk(node, None)
    return found


def in_class(message, restarted):
    """Whether one failure message is a lifecycle failure; `restarted`: the run's log shows the runner restarted."""
    if SIGNAL_TERM.fullmatch(message):
        return restarted
    return any(pattern.fullmatch(message) for pattern in MESSAGES)


def decide(document, log_text='', limit=LIMIT):
    restarted = RESTARTED.search(log_text) is not None
    failed = failures(document)
    if not failed:
        return Decision(NOT_ELIGIBLE, reason='no test case failed, so there is no test to rerun')
    outside = [test for test in failed
               if not test.messages or not all(in_class(message, restarted) for message in test.messages)]
    if outside:
        names = ', '.join(test.identifier for test in outside)
        return Decision(NOT_ELIGIBLE, reason=f'{len(outside)} failed test(s) are outside the lifecycle class: {names}')
    if len(failed) > limit:
        return Decision(TOO_MANY, reason=f'{len(failed)} tests failed on lifecycle operations, more than {limit}: the '
                                         'environment was broken, not a test (infra)')
    return Decision(RERUN, tests=failed)


def selection(decision):
    """What a later step reads: the tests rerun and the first failure message of each."""
    return {'tests': [{'id': test.identifier, 'target': test.target, 'message': test.messages[0]}
                      for test in decision.tests]}


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--log', type=Path, help="the first attempt's xcodebuild log")
    parser.add_argument('--selection-out', type=Path, help='write the selected tests and their messages here')
    parser.add_argument('--limit', type=int, default=LIMIT)
    parser.add_argument('tests', type=Path)
    args = parser.parse_args(argv)
    try:
        document = json.loads(args.tests.read_text(encoding='utf-8'))
        log_text = args.log.read_text(encoding='utf-8', errors='replace') if args.log and args.log.is_file() else ''
        decision = decide(document, log_text, args.limit)
    except (OSError, ValueError, KeyError) as error:
        print(f'lifecycle_rerun: cannot read the run: {error}', file=sys.stderr)
        return UNREADABLE
    if decision.status != RERUN:
        print(decision.reason, file=sys.stderr)
        return decision.status
    if args.selection_out:
        args.selection_out.write_text(json.dumps(selection(decision), indent=2) + '\n', encoding='utf-8')
    for test in decision.tests:
        print(test.only_testing)
    return RERUN


if __name__ == '__main__':
    sys.exit(main())
