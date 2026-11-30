#!/usr/bin/env python3
"""Compares two snapshot runs of one commit key by key, for the run-to-run variation (19-27; design §5 step 3).

Two runs of the same commit should take the same pictures. Where they do not, the difference is a defect, fixed at
its cause and never absorbed: the comparison is the matrix's own (`HostedWindowCapture.compare`, precision 0.9999 and
perceptual precision 1, D-10), run in the app-hosted test `VariationComparisonTests`, and this tool adds no tolerance,
retry or skipped scenario of its own.

A side (`--a`, `--b`) is a local run's output directory: its `results.jsonl` `recorded` lines, with the pictures at
their baseline paths (`run-snapshot-local.sh`). `--scenarios` limits a command to those scenario IDs. A side's
unrecorded coordinates (the run's `timeout` and `error` lines for keys it never recorded) are a class of their own:
the run could not take the picture, which is itself variation to explain, so they are listed, never compared and
never dropped.

- `pairs --a RUN [RUN ...] --b RUN [RUN ...] [--scenarios IDS] --out FILE` writes, as JSON Lines, the keys whose
  digests differ, each with both pictures' absolute paths (`key`, `a`, `b`), and beside `FILE` `unrecorded.json`
  (`{"a": [...], "b": [...]}`: each side's unrecorded keys) and `one-sided.json` (`{"added": [...], "removed":
  [...]}`: the keys only `--b` holds and only `--a` holds, unless the other side lists them as unrecorded). A side may
  be several directories; a key in two of them raises an error. Neither list fails the command.
- `compare --pairs FILE --out DIR --simulator NAME` runs `VariationComparisonTests` on the simulator of exactly that
  name (FeatureTests, after any running `xcodebuild`), which writes `DIR/outcomes.jsonl` (one line per pair, in order:
  `key`, `outcome`, `region`, `largestStep`, `differingBytes`) and `DIR/difference/<key>.png` per `beyond-tolerance`
  key. It exits 1 when the test fails or an outcome is missing.
- `report --a RUN --b RUN --pairs FILE --outcomes FILE [--scenarios IDS] --out FILE` writes JSON: `counts`
  (`identical-digest`, the four outcome classes and `unreadable`), `beyond` as
  `{scenario: {"count", "keys", "families", "orientations", "themes", "locales", "sizes"}}` (the last five as value
  counts) and `flaky` as `{"a": [keys], "b": [keys]}`: the keys whose `recorded` line in that run's own
  `results.jsonl` carries `flaky: true` or more than one attempt, and `unrecorded` as `{"a":
  {scenario: {key: "status: reason"}}, "b": ...}`. It exits 1 when a pair has no outcome line.

Outcome classes: `identical-pixels` (different files, the same pixels), `within-tolerance` (the comparison passes),
`beyond-tolerance` (it fails), `size-differs`, and `unreadable` (a file that is not a picture). A picture file that
cannot be read at all fails the comparison instead of being classed.
"""

import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import time
from typing import NamedTuple

import snapshot_matrix
import snapshot_results

ROOT = Path(__file__).resolve().parents[2]
CLASSES = ('identical-pixels', 'within-tolerance', 'beyond-tolerance', 'size-differs', 'unreadable')
CHANGED = ('size-differs', 'unreadable', 'beyond-tolerance')
FIELDS = ('families', 'orientations', 'themes', 'locales', 'sizes')
TEST = 'VisualSnapshotTests/VariationComparisonTests'
SHOWN = 20


class VariationError(Exception):
    """The runs cannot be compared as asked; each argument is one problem line."""


def scenario_filter(scenarios):
    """The set of scenario IDs a comma-separated list names, or `None` for every scenario."""
    names = {name for name in (scenarios or '').split(',') if name}
    return names or None


class Side(NamedTuple):
    """One run: `pictures` as `{key: (digest, picture path)}`, and `unrecorded` as `{key: "status: reason"}`, the
    coordinates the run could not record (its `timeout` and `error` lines for keys it never recorded)."""
    pictures: dict
    unrecorded: dict


def read_side(directories, scenarios=None):
    """The `Side` of one or more local run output directories (`results.jsonl` and the pictures at their baseline
    paths); a key two directories of one side both hold raises `VariationError`."""
    pictures, unrecorded, home = {}, {}, {}
    wanted = lambda key: scenarios is None or key.split('__')[0] in scenarios
    for directory in directories:
        try:
            recorded = snapshot_results.recorded_lines(directory)
            ended = snapshot_results.unrecorded_lines(directory)
        except snapshot_results.ResultsError as error:
            raise VariationError(str(error)) from error
        for key in sorted(recorded.keys() | ended.keys()):
            if key in home:
                raise VariationError(f'{key}: in both {home[key]} and {directory}')
            home[key] = directory
        for key, found in recorded.items():
            if len(found) != 1 or '' in found:
                raise VariationError(f'{key}: {directory} recorded it with {len(found)} different digests')
            if wanted(key):
                pictures[key] = (next(iter(found)), directory / snapshot_matrix.key_path(key))
        unrecorded.update({key: f"{line['status']}: {line.get('reason') or ''}"
                           for key, line in ended.items() if wanted(key)})
    return Side(pictures, unrecorded)


def pairs(side_a, side_b):
    """`(pairs, one_sided, unrecorded)`: the pairs whose digests differ, by key; the keys only `side_b` holds
    (`added`) and only `side_a` holds (`removed`), unless the other side lists them as unrecorded; and each side's
    unrecorded keys, a class of their own.

    The paths are absolute: the comparison runs in the test process, whose working directory is not this one.
    """
    a, b = side_a.pictures, side_b.pictures
    found = [{'key': key, 'a': str(a[key][1].resolve()), 'b': str(b[key][1].resolve())}
             for key in sorted(a.keys() & b.keys()) if a[key][0] != b[key][0]]
    one_sided = {'added': sorted(b.keys() - a.keys() - side_a.unrecorded.keys()),
                 'removed': sorted(a.keys() - b.keys() - side_b.unrecorded.keys())}
    unrecorded = {'a': sorted(side_a.unrecorded), 'b': sorted(side_b.unrecorded)}
    return found, one_sided, unrecorded


def read_lines(path):
    return [json.loads(text) for text in path.read_text().splitlines() if text.strip()]


def flaky_keys(directories, keys):
    """The keys, of `keys`, whose `recorded` line in a run's `results.jsonl` is flaky or took more than one
    attempt."""
    found = set()
    for directory in directories:
        try:
            results = snapshot_results.lines(directory)
        except snapshot_results.ResultsError as error:
            raise VariationError(str(error)) from error
        found |= {line['key'] for line, _ in results
                  if line['key'] in keys and line.get('status') == 'recorded'
                  and (line.get('flaky') or (line.get('attempts') or 1) > 1)}
    return sorted(found)


def report(side_a, side_b, pair_lines, outcome_lines, directory_a, directory_b):
    """The report document; raises `VariationError` when a pair has no outcome line."""
    outcomes = {line['key']: line for line in outcome_lines}
    absent = [pair['key'] for pair in pair_lines if pair['key'] not in outcomes]
    if absent:
        raise VariationError(*(f'{key}: no outcome line' for key in absent))
    a, b = side_a.pictures, side_b.pictures
    common = a.keys() & b.keys()
    counts = {'identical-digest': sum(1 for key in common if a[key][0] == b[key][0])}
    counts.update({name: 0 for name in CLASSES})
    beyond = {}
    for pair in pair_lines:
        outcome = outcomes[pair['key']]['outcome']
        counts[outcome] += 1
        if outcome != 'beyond-tolerance':
            continue
        scenario, locale, size, orientation, family, theme = pair['key'].split('__')
        entry = beyond.setdefault(scenario, {'count': 0, 'keys': [], **{field: {} for field in FIELDS}})
        entry['count'] += 1
        entry['keys'].append(pair['key'])
        for field, value in zip(FIELDS, (family, orientation, theme, locale, size)):
            entry[field][value] = entry[field].get(value, 0) + 1
    flaky = {'a': flaky_keys(directory_a, common), 'b': flaky_keys(directory_b, common)}
    unrecorded = {}
    for name, side in (('a', side_a), ('b', side_b)):
        grouped = {}
        for key, why in sorted(side.unrecorded.items()):
            grouped.setdefault(key.split('__')[0], {})[key] = why
        unrecorded[name] = dict(sorted(grouped.items()))
    return {'counts': counts, 'beyond': dict(sorted(beyond.items())), 'flaky': flaky, 'unrecorded': unrecorded}


def outcomes_of(pair_lines, outcome_lines):
    """`{key: outcome line}` for every pair; raises `VariationError` when a pair has no outcome line."""
    outcomes = {line['key']: line for line in outcome_lines}
    absent = [pair['key'] for pair in pair_lines if pair['key'] not in outcomes]
    if absent:
        raise VariationError(*(f'{key}: no outcome line' for key in absent))
    for pair in pair_lines:
        if outcomes[pair['key']].get('outcome') not in CLASSES:
            raise VariationError(f"{pair['key']}: unknown outcome {outcomes[pair['key']].get('outcome')!r}")
    return outcomes


def changed_row(pair, line, difference_directory):
    """One row of `changed`: the pair's pictures and the comparison's own measures of the difference."""
    key = pair['key']
    difference = difference_directory / 'difference' / f'{key}.png'
    return {'key': key, 'class': line['outcome'], 'differingBytes': line.get('differingBytes'),
            'region': line.get('region'), 'largestStep': line.get('largestStep'), 'base': pair['a'],
            'head': pair['b'], 'difference': str(difference.resolve()) if difference.is_file() else None}


def advisory(base, head1, head2, change, noise, header):
    """The advisory document (schema 1) of three passes.

    `change` and `noise` are `(pair_lines, outcome_lines, directory)` of the comparisons base against head 1 and head
    1 against head 2; `directory` holds the comparison's `difference/` pictures.
    """
    change_pairs, change_lines, change_directory = change
    outcomes = outcomes_of(change_pairs, change_lines)
    common = base.pictures.keys() & head1.pictures.keys()
    counts = {'identical-digest': sum(1 for key in common if base.pictures[key][0] == head1.pictures[key][0])}
    counts.update({name: 0 for name in CLASSES})
    changed = []
    for pair in change_pairs:
        line = outcomes[pair['key']]
        counts[line['outcome']] += 1
        if line['outcome'] in CHANGED:
            changed.append(changed_row(pair, line, change_directory))
    added = sorted(head1.pictures.keys() - base.pictures.keys() - base.unrecorded.keys())
    removed = sorted(base.pictures.keys() - head1.pictures.keys() - head1.unrecorded.keys())
    counts.update({'added': len(added), 'removed': len(removed)})
    return {'schema': 1, 'header': header, 'counts': dict(sorted(counts.items())),
            'changed': sorted(changed, key=lambda row: row['key']), 'noisy': [],
            'added': [{'key': key, 'picture': str(head1.pictures[key][1].resolve())} for key in added],
            'removed': [{'key': key, 'picture': str(base.pictures[key][1].resolve())} for key in removed],
            'unrecorded': {'base': {}, 'head1': {}, 'head2': {}}, 'notApplicable': {}}


def simulator(name):
    """The UDID of the one available simulator named exactly `name`, as `run-snapshot-local.sh` resolves it."""
    listing = subprocess.run(['xcrun', 'simctl', 'list', 'devices', 'available', '-j'], check=True,
                             capture_output=True, text=True).stdout
    matches = [device['udid'] for devices in json.loads(listing)['devices'].values() for device in devices
               if device['name'] == name and device.get('isAvailable', True)]
    if len(matches) != 1:
        raise VariationError(f'{"No" if not matches else "Several"} simulators named {name}.')
    return matches[0]


def wait_for_host():
    """Waits while another `xcodebuild` runs: one at a time on this host."""
    while subprocess.run(['pgrep', '-x', 'xcodebuild'], capture_output=True).returncode == 0:
        time.sleep(15)


def compare(pairs_path, out, name):
    """Runs the comparison; returns the outcome lines, one per pair."""
    udid = simulator(name)
    out.mkdir(parents=True, exist_ok=True)
    bundle = out / 'compare.xcresult'
    outcomes = out / 'outcomes.jsonl'
    for stale in (bundle, outcomes):
        if stale.is_dir():
            shutil.rmtree(stale)
        elif stale.exists():
            stale.unlink()
    wait_for_host()
    environment = dict(os.environ, TEST_RUNNER_EHPANDA_VARIATION_PAIRS=str(pairs_path.resolve()),
                       TEST_RUNNER_EHPANDA_VARIATION_OUTPUT=str(out.resolve()))
    with (out / 'xcodebuild.log').open('w') as log:
        status = subprocess.run(
            ['xcodebuild', 'test', '-project', 'EhPanda.xcodeproj', '-scheme', 'EhPanda', '-testPlan', 'FeatureTests',
             '-destination', f'platform=iOS Simulator,id={udid}', f'-only-testing:{TEST}',
             '-collect-test-diagnostics', 'never', '-resultBundlePath', str(bundle)],
            cwd=ROOT, env=environment, stdout=log, stderr=subprocess.STDOUT).returncode
    if status != 0:
        raise VariationError(f'xcodebuild exited {status} ({out / "xcodebuild.log"})')
    expected = [pair['key'] for pair in read_lines(pairs_path)]
    written = [line['key'] for line in read_lines(outcomes)] if outcomes.is_file() else []
    if written != expected:
        raise VariationError(f'{outcomes}: {len(written)} outcome lines for {len(expected)} pairs')
    return written


def problem_lines(error):
    lines = list(error.args)
    shown = lines[:SHOWN]
    if len(lines) > SHOWN:
        shown.append(f'... and {len(lines) - SHOWN} more')
    return shown


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    commands = parser.add_subparsers(dest='command', required=True)
    pairing = commands.add_parser('pairs')
    pairing.add_argument('--a', type=Path, nargs='+', required=True)
    pairing.add_argument('--b', type=Path, nargs='+', required=True)
    pairing.add_argument('--scenarios')
    pairing.add_argument('--out', type=Path, required=True)
    comparing = commands.add_parser('compare')
    comparing.add_argument('--pairs', type=Path, required=True)
    comparing.add_argument('--out', type=Path, required=True)
    comparing.add_argument('--simulator', required=True)
    reporting = commands.add_parser('report')
    reporting.add_argument('--a', type=Path, nargs='+', required=True)
    reporting.add_argument('--b', type=Path, nargs='+', required=True)
    reporting.add_argument('--pairs', type=Path, required=True)
    reporting.add_argument('--outcomes', type=Path, required=True)
    reporting.add_argument('--scenarios')
    reporting.add_argument('--out', type=Path, required=True)
    advising = commands.add_parser('advisory')
    for name in ('base', 'head1', 'head2'):
        advising.add_argument(f'--{name}', type=Path, nargs='+', required=True)
    for name in ('change-pairs', 'change-outcomes', 'noise-pairs', 'noise-outcomes', 'header', 'out'):
        advising.add_argument(f'--{name}', type=Path, required=True)
    args = parser.parse_args(argv)
    try:
        if args.command == 'pairs':
            scenarios = scenario_filter(args.scenarios)
            found, one_sided, unrecorded = pairs(read_side(args.a, scenarios), read_side(args.b, scenarios))
            args.out.parent.mkdir(parents=True, exist_ok=True)
            args.out.write_text(''.join(json.dumps(pair, sort_keys=True) + '\n' for pair in found))
            (args.out.parent / 'one-sided.json').write_text(json.dumps(one_sided, indent=2) + '\n')
            (args.out.parent / 'unrecorded.json').write_text(json.dumps(unrecorded, indent=2) + '\n')
            print(f"{len(found)} pairs differ; {len(one_sided['added'])} added, {len(one_sided['removed'])} removed; "
                  f"{len(unrecorded['a'])} unrecorded in a, {len(unrecorded['b'])} in b")
        elif args.command == 'compare':
            print(f'{len(compare(args.pairs, args.out, args.simulator))} pairs compared')
        elif args.command == 'advisory':
            document = advisory(
                read_side(args.base), read_side(args.head1), read_side(args.head2),
                (read_lines(args.change_pairs), read_lines(args.change_outcomes), args.change_outcomes.parent),
                (read_lines(args.noise_pairs), read_lines(args.noise_outcomes), args.noise_outcomes.parent),
                json.loads(args.header.read_text()))
            args.out.parent.mkdir(parents=True, exist_ok=True)
            args.out.write_text(json.dumps(document, indent=2, sort_keys=True) + '\n')
            print(json.dumps(document['counts'], sort_keys=True))
        else:
            scenarios = scenario_filter(args.scenarios)
            document = report(read_side(args.a, scenarios), read_side(args.b, scenarios), read_lines(args.pairs),
                              read_lines(args.outcomes), args.a, args.b)
            args.out.write_text(json.dumps(document, indent=2, sort_keys=True) + '\n')
            print(json.dumps(document['counts'], sort_keys=True))
    except VariationError as error:
        print('\n'.join(problem_lines(error)), file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
