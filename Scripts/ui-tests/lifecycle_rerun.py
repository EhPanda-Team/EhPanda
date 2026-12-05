#!/usr/bin/env python3
"""Picks the failed tests of a hosted test run that may be run once more, by the class of failure they had and
nothing else: one classifier for the workflows that rerun a class of failure. `--class lifecycle` (the default) is
XCTest's app-lifecycle operations failing, or the simulator going away (ui-tests.yml); `--class runner-start` is a
test runner that never started (test.yml).

usage: lifecycle_rerun.py [--class <name>] [--log <xcodebuild log>] [--selection-out <json>] [--limit <n>] <tests.json>
       lifecycle_rerun.py [--class <name>] [--title <text>] --check-rerun <selection.json> <rerun tests.json>

`tests.json` is `xcrun xcresulttool get test-results tests --path <result bundle>` of the run's first attempt, and
the log is that attempt's xcodebuild log. The `-only-testing:` identifier of each test that may be rerun is
printed, one to a line (`Target/Class/test` for the lifecycle class, `Target/Class/test()` for runner-start), and
the reason for a run that may not be goes to standard error.

`--check-rerun` reads the same document of the rerun's own result bundle and the `--selection-out` file of the
first attempt: it prints a step-summary section naming each selected test and its first failure message, and exits 0
only when every selected test is a passed test case of the rerun. A test that is missing from the rerun (a stale
`-only-testing:` name that matched nothing) did not pass its rerun.

The lifecycle class. A failed test qualifies when EVERY failure message it has is in the class below, each matched
whole (anchored):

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

The runner-start class. The same rule, with these messages, XCTHarness's own strings for a test runner process that
never connected to xcodebuild, so no test code had run:

- `The test runner hung before establishing connection.`
- `The test runner exited with code <n> before establishing connection.`
- `Failed to establish communication with the test runner`

A runner that crashed (`The test runner crashed before establishing connection: ...`, which carries a crash report),
failed to load the test bundle, lost its connection later, or timed out preparing to run tests is not in the class: a
crash or a bundle that does not load can be the code under test, and the rerun is for what the code cannot cause.

Exit status:
  0   rerun the tests printed (1 to `--limit`, 3 unless set).
  10  no rerun: some failed test is outside the class, or no test case failed (the failure is not a test's).
  11  no rerun: more tests qualify than `--limit`. The environment was broken, and the job reports it as infra.
  12  no rerun: the result could not be read (a bad command line exits 2).
`--check-rerun` exits 0 when every selected test passed its rerun, 1 when one did not, 12 when it cannot read.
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

# The test runner never started. XCTHarness (SharedFrameworks/XCTHarness.framework) holds these strings, `%ld` being
# the runner's exit code; a run that hit the first prints `<test>() encountered an error (The test runner hung before
# establishing connection.)` in xcodebuild's "Testing failed:" section, and the result bundle's Failure Message is
# the text alone, as `Test crashed with signal term.` is.
RUNNER_START_MESSAGES = (
    re.compile(r'The test runner hung before establishing connection\.?'),
    re.compile(r'The test runner exited with code -?\d+ before establishing connection\.?'),
    re.compile(r'Failed to establish communication with the test runner\.?'),
)


@dataclasses.dataclass(frozen=True)
class FailureClass:
    name: str
    what: str            # what failed, for the sentence that reports a run of too many as infra
    messages: tuple      # each matched whole against one failure message
    after_restart: tuple = ()  # matched whole too, but only when the run's log shows the runner restarted
    # Whether `-only-testing:` drops the `()` of the identifier. The UI tests are XCTest only and the lifecycle rerun
    # has always dropped it. The FeatureTests plan also holds Swift Testing tests, which `xcodebuild` selects only
    # with their `()` (a name without it ran nothing); XCTest takes either, so the runner-start class keeps it.
    strip_call: bool = True


LIFECYCLE = FailureClass('lifecycle', 'lifecycle operations', MESSAGES, (SIGNAL_TERM,))
RUNNER_START = FailureClass('runner-start', 'a test runner that never started', RUNNER_START_MESSAGES,
                            strip_call=False)
CLASSES = {each.name: each for each in (LIFECYCLE, RUNNER_START)}

PASSING = ('Passed', 'Skipped', 'Expected Failure')


@dataclasses.dataclass
class Failure:
    identifier: str  # `Class/test()`, as in the result bundle
    target: str      # the test bundle's name, `EhPandaUITests`
    messages: list
    strip_call: bool = True  # the class's choice of the `()` of `-only-testing:`, see `FailureClass.strip_call`

    @property
    def only_testing(self):
        """`-only-testing:` takes the target, the class and the method, with its `()` or without."""
        name = self.identifier.removesuffix('()') if self.strip_call else self.identifier
        return f'-only-testing:{self.target}/{name}'


@dataclasses.dataclass
class Decision:
    status: int
    tests: list = dataclasses.field(default_factory=list)  # [Failure] to rerun, for RERUN
    reason: str = ''


def failures(document, strip_call=True):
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
                found.append(Failure(node['nodeIdentifier'], target, messages(node), strip_call))
            return
        for child in node.get('children', []):
            walk(child, target)

    for node in document.get('testNodes', []):
        walk(node, None)
    return found


def in_class(message, restarted, kind=LIFECYCLE):
    """Whether one failure message is in `kind`'s class; `restarted`: the run's log shows the runner restarted."""
    if any(pattern.fullmatch(message) for pattern in kind.after_restart):
        return restarted
    return any(pattern.fullmatch(message) for pattern in kind.messages)


def decide(document, log_text='', limit=LIMIT, kind=LIFECYCLE):
    restarted = RESTARTED.search(log_text) is not None
    failed = failures(document, kind.strip_call)
    if not failed:
        return Decision(NOT_ELIGIBLE, reason='no test case failed, so there is no test to rerun')
    outside = [test for test in failed
               if not test.messages or not all(in_class(message, restarted, kind) for message in test.messages)]
    if outside:
        names = ', '.join(test.identifier for test in outside)
        return Decision(NOT_ELIGIBLE,
                        reason=f'{len(outside)} failed test(s) are outside the {kind.name} class: {names}')
    if len(failed) > limit:
        return Decision(TOO_MANY, reason=f'{len(failed)} tests failed on {kind.what}, more than {limit}: the '
                                         'environment was broken, not a test (infra)')
    return Decision(RERUN, tests=failed)


def selection(decision):
    """What a later step reads: the tests rerun and the first failure message of each."""
    return {'tests': [{'id': test.identifier, 'target': test.target, 'message': test.messages[0]}
                      for test in decision.tests]}


def outcomes(document):
    """`{(target, identifier): result}` of every test case of a `test-results tests` document."""
    found = {}

    def walk(node, target):
        if node.get('nodeType', '').endswith('test bundle'):
            target = node.get('name', target)
        if node.get('nodeType') == 'Test Case':
            found[(target, node['nodeIdentifier'])] = node.get('result')
            return
        for child in node.get('children', []):
            walk(child, target)

    for node in document.get('testNodes', []):
        walk(node, None)
    return found


def check_rerun(chosen, document, kind=LIFECYCLE, title='Tests'):
    """`(ok, markdown)`: whether every test of the first attempt's `selection` is a passed case of the rerun's
    `document`, and the step-summary section that names them. A test the rerun does not report did not pass."""
    ran = outcomes(document)
    passed, failed = [], []
    for each in chosen['tests']:
        result = ran.get((each['target'], each['id']))
        (passed if result == 'Passed' else failed).append((each, result))
    lines = [f'### {title}: rerun', '']
    if passed:
        lines += [f'**Passed on its one {kind.name} rerun** ({kind.what} in the first attempt):', '']
        lines += [f'- `{each["id"]}`: first failure "{each["message"]}"' for each, _ in passed]
        lines.append('')
    if failed:
        lines += [f'**Failed its one {kind.name} rerun**:', '']
        lines += [f'- `{each["id"]}`: first failure "{each["message"]}", '
                  + ('not run in the rerun' if result is None else f'rerun result {result}')
                  for each, result in failed]
        lines.append('')
    return not failed, '\n'.join(lines)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--class', dest='kind', choices=sorted(CLASSES), default=LIFECYCLE.name,
                        help='the class of failure to rerun (default: lifecycle)')
    parser.add_argument('--log', type=Path, help="the first attempt's xcodebuild log")
    parser.add_argument('--selection-out', type=Path, help='write the selected tests and their messages here')
    parser.add_argument('--limit', type=int, default=LIMIT)
    parser.add_argument('--check-rerun', type=Path, metavar='SELECTION',
                        help="the selection file of the first attempt; `tests` is then the rerun's own document")
    parser.add_argument('--title', default='Tests', help="the summary section's title, for --check-rerun")
    parser.add_argument('tests', type=Path)
    args = parser.parse_args(argv)
    kind = CLASSES[args.kind]
    try:
        document = json.loads(args.tests.read_text(encoding='utf-8'))
        if args.check_rerun:
            chosen = json.loads(args.check_rerun.read_text(encoding='utf-8'))
            ok, text = check_rerun(chosen, document, kind, args.title)
            print(text)
            return RERUN if ok else 1
        log_text = args.log.read_text(encoding='utf-8', errors='replace') if args.log and args.log.is_file() else ''
        decision = decide(document, log_text, args.limit, kind)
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
