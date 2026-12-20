#!/usr/bin/env python3
"""Reads one hosted UI test run for its job summary, and refuses a test that stopped running without notice.

usage: report.py --title <title> [--elsewhere <plan>]... [--local-only <json>] [--expect <plan>]
                 [--shard-classes <file>] [--rerun <tests.json> --rerun-selection <json> [--annotations <file>]]
                 <tests.json>

`tests.json` is `xcrun xcresulttool get test-results tests --path <result bundle>` (ui-tests.yml), the first attempt's.

Four things xcodebuild's own result does not say:

- A test that failed in one of several runs. The UI test plans run every test once, and no test may pass by a
  retry. Where a run repeats its tests all the same (xcodebuild's `-test-iterations`, to hunt a flaky test, or a
  retry somebody passed on the command line), xcodebuild counts a test that failed and later passed as passed.
  Here it is failed, and listed as passing only on a repeat.
- A test the workflow ran once more. After a first attempt whose every failed test failed on an app-lifecycle
  operation (Scripts/ui-tests/lifecycle_rerun.py), ui-tests.yml runs exactly those tests again, into a second
  bundle (`--rerun`), and `--rerun-selection` is the helper's JSON of the tests it chose and their first failure
  messages. The account is the first attempt's, so a rerun test cannot drop out of it: a test that failed there
  and passed in the rerun is listed as passed on its one lifecycle rerun, with its first failure message, and
  `--annotations` gets a `::warning::` line for each; one that failed again, or is missing from the rerun, is
  failed. Skips, names and the plan's coverage are the first attempt's.
- A skipped test. A test skips where it does not apply (an iPad's case on the iPhone), and a skip that nobody
  expects is a test that no longer runs. Each skip must be accounted for by name: selected by another plan
  (`--elsewhere`, the iPad plan on the iPhone's run) or named with its reason in `--local-only` (the Duo's cases,
  which no hosted run makes). Any other skip fails the report.
- A name that matches nothing. A plan that selects a test since renamed runs nothing for it and says nothing, and
  a list entry for a test that is gone accounts for nothing. Every name of `--elsewhere` and `--local-only` must be
  a test of this run, and every test `--expect` selects (the run's own plan) must have run here.

A name is `Class/test()` for one test or `Class` for all of a class's tests, as in a plan's `selectedTests`.

A shard (`--shard-classes`, the classes `shards.py classes` prints, one to a line) is a run of only some of the plan's
classes, so a name of another class is no test of this run and is left out of the checks above: each shard accounts
for its own skips and its own names, and the shards together for all of them. And every class of the shard must have
run a test here: a class that ran nothing (a rename, a class that was dropped from the plan) is a name that matches
nothing.

Exit status: 1 when a test failed in any of its runs, a skip is not accounted for or a name matches nothing; 0
otherwise.
"""

import argparse
import dataclasses
import json
from pathlib import Path
import sys


@dataclasses.dataclass
class Summary:
    passed: list = dataclasses.field(default_factory=list)
    failed: list = dataclasses.field(default_factory=list)
    # The failed tests whose last run passed: xcodebuild counts them as passed.
    repeated: list = dataclasses.field(default_factory=list)
    # {identifier: first failure message} of the tests that failed their first attempt and passed their one
    # lifecycle rerun, and the identifiers of those that were rerun and did not pass (they are in `failed` too).
    rerun_passed: dict = dataclasses.field(default_factory=dict)
    rerun_failed: dict = dataclasses.field(default_factory=dict)
    expected_failures: list = dataclasses.field(default_factory=list)
    # {source: [identifier]} for the skips a plan or the local-only list accounts for.
    accounted: dict = dataclasses.field(default_factory=dict)
    unaccounted: list = dataclasses.field(default_factory=list)
    # (source, name) for a name that is no test of this run, or that the run's own plan selects and did not run.
    unmatched: list = dataclasses.field(default_factory=list)

    @property
    def ok(self):
        return not (self.failed or self.unaccounted or self.unmatched)


def cases(document):
    """`(identifier, result, [repetition results])` for every test case of a `test-results tests` document."""
    found = []

    def walk(node):
        if node.get('nodeType') == 'Test Case':
            repetitions = [child.get('result') for child in node.get('children', [])
                           if child.get('nodeType') == 'Repetition']
            found.append((node['nodeIdentifier'], node.get('result'), repetitions))
            return
        for child in node.get('children', []):
            walk(child)

    for node in document.get('testNodes', []):
        walk(node)
    return found


def selected(plan):
    """The names a test plan selects. A plan that selects nothing by name runs its whole target and names none."""
    names = [name for target in plan.get('testTargets', []) for name in target.get('selectedTests', [])]
    if not names:
        raise ValueError('the plan selects no test by name')
    return names


def covers(name, identifier):
    return name == identifier or name == identifier.split('/')[0]


def summarize(document, elsewhere=(), local_only=None, expect=None, rerun=None, rerun_selection=(),
              shard_classes=None):
    """Sorts the run's tests. `elsewhere` is `[(label, names)]`, `local_only` and `expect` are lists of names.

    `shard_classes` is the set of classes a shard runs (None: the whole plan): names of other classes are left out
    of the lists above, and each of its classes must have a test in the run.

    `rerun` is the second bundle's document and `rerun_selection` the helper's `[{'id', 'message'}]` of the tests
    it ran: only a test of the selection that failed in `document` may pass by it, once.
    """
    summary = Summary()
    if shard_classes is not None:
        def own(names):
            return [name for name in names if name.split('/')[0] in shard_classes]

        elsewhere = [(label, own(names)) for label, names in elsewhere]
        local_only = own(local_only) if local_only is not None else None
        expect = own(expect) if expect is not None else None
    first_messages = {each['id']: each['message'] for each in rerun_selection}
    rerun_results = {identifier: result for identifier, result, _ in cases(rerun)} if rerun is not None else {}
    sources = list(elsewhere) + ([('local only', local_only)] if local_only is not None else [])
    run = cases(document)
    for identifier, result, repetitions in run:
        if result == 'Skipped':
            source = next((label for label, names in sources if any(covers(name, identifier) for name in names)),
                          None)
            if source is None:
                summary.unaccounted.append(identifier)
            else:
                summary.accounted.setdefault(source, []).append(identifier)
        elif result == 'Expected Failure':
            summary.expected_failures.append(identifier)
        elif result != 'Passed':
            # A failure, and any result the tool has another word for: what is not a pass is not counted as one.
            if identifier in first_messages and rerun_results.get(identifier) == 'Passed':
                summary.rerun_passed[identifier] = first_messages[identifier]
            else:
                summary.failed.append(identifier)
                if identifier in first_messages:
                    summary.rerun_failed[identifier] = first_messages[identifier]
        elif any(each != 'Passed' for each in repetitions):
            # A pass that took more than one run is no pass: no test may rely on a retry.
            summary.failed.append(identifier)
            summary.repeated.append(identifier)
        else:
            summary.passed.append(identifier)
    for label, names in sources:
        for name in names:
            if not any(covers(name, identifier) for identifier, _, _ in run):
                summary.unmatched.append((label, name))
    for name in expect or []:
        if not any(covers(name, identifier) and result != 'Skipped' for identifier, result, _ in run):
            summary.unmatched.append(('this run', name))
    for name in sorted(shard_classes or ()):
        if not any(covers(name, identifier) for identifier, _, _ in run):
            summary.unmatched.append(('this shard', name))
    return summary


def escape(text):
    """A workflow command's message: the three characters its parser reads."""
    return text.replace('%', '%25').replace('\r', '%0D').replace('\n', '%0A')


def annotations(summary, title):
    """The `::warning::` line of each test that passed on its one lifecycle rerun."""
    return [escape(f'::warning::{title}: {name} failed its first attempt with "{message}" and passed on its one '
                   'lifecycle rerun') for name, message in sorted(summary.rerun_passed.items())]


def render(summary, title):
    """The job summary, as Markdown."""
    skipped = sum(len(tests) for tests in summary.accounted.values()) + len(summary.unaccounted)
    passed = len(summary.passed) + len(summary.rerun_passed)
    lines = [f'### {title}: {passed} passed, {len(summary.failed)} failed, {skipped} skipped', '']

    def section(heading, names):
        if names:
            lines.extend([f'**{heading}**', ''] + [f'- `{name}`' for name in sorted(names)] + [''])

    section('Failed', [name + (' (passed only on a repeat)' if name in summary.repeated else '')
                       + (f' (failed its one lifecycle rerun; first failure: {summary.rerun_failed[name]})'
                          if name in summary.rerun_failed else '')
                       for name in summary.failed])
    if summary.rerun_passed:
        lines.extend(['**Passed on its one lifecycle rerun** (the first attempt failed on an app-lifecycle '
                      'operation, so this test ran twice)', ''])
        lines.extend(f'- `{name}`: first failure "{message}"' for name, message in sorted(summary.rerun_passed.items()))
        lines.append('')
    section('Skipped and not accounted for', summary.unaccounted)
    section('Named and not found', [f'{name} ({label})' for label, name in summary.unmatched])
    if summary.expected_failures:
        lines.extend([f'{len(summary.expected_failures)} expected failures.', ''])
    for label, tests in sorted(summary.accounted.items()):
        lines.extend([f'{len(tests)} skipped here, accounted for by {label}.', ''])
    return '\n'.join(lines)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--title', required=True)
    parser.add_argument('--elsewhere', type=Path, action='append', default=[])
    parser.add_argument('--local-only', type=Path)
    parser.add_argument('--expect', type=Path)
    parser.add_argument(
        '--shard-classes', type=Path, help="the classes of this shard (shards.py classes), one to a line"
    )
    parser.add_argument('--rerun', type=Path, help="the lifecycle rerun's tests.json")
    parser.add_argument('--rerun-selection', type=Path, help="lifecycle_rerun.py's --selection-out file")
    parser.add_argument('--annotations', type=Path, help='write a ::warning:: line for each rerun test that passed')
    parser.add_argument('tests', type=Path)
    args = parser.parse_args(argv)
    if (args.rerun is None) != (args.rerun_selection is None):
        parser.error('--rerun and --rerun-selection go together')

    def read(path):
        return json.loads(path.read_text(encoding='utf-8'))

    summary = summarize(
        read(args.tests),
        elsewhere=[(f'the {plan.stem} plan', selected(read(plan))) for plan in args.elsewhere],
        local_only=list(read(args.local_only)['tests']) if args.local_only else None,
        expect=selected(read(args.expect)) if args.expect else None,
        rerun=read(args.rerun) if args.rerun else None,
        rerun_selection=read(args.rerun_selection)['tests'] if args.rerun_selection else (),
        shard_classes=set(args.shard_classes.read_text(encoding='utf-8').split()) if args.shard_classes else None,
    )
    print(render(summary, args.title))
    if args.annotations:
        lines = annotations(summary, args.title)
        args.annotations.write_text(''.join(line + '\n' for line in lines), encoding='utf-8')
    return 0 if summary.ok else 1


if __name__ == '__main__':
    sys.exit(main())
