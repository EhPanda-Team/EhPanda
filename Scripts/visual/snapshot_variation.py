#!/usr/bin/env python3
"""Compares snapshot runs key by key: the run-to-run variation (19-27) and the advisory base-versus-head document
(19-38; design D-34).

Two runs of the same commit should take the same pictures. Where they do not, the difference is a defect, fixed at
its cause and never absorbed: the comparison is the matrix's own (`HostedWindowCapture.compare`, precision 0.9999 and
perceptual precision 1, D-10), run in the app-hosted test `VariationComparisonTests`, and this tool adds no tolerance,
retry or skipped scenario of its own. Pairs are found by SHA-256 digest first: equal digests are `identical-digest`
and are never compared; only differing digests go to the comparison, whose verdict is final.

A side (`--a`, `--b`, `--base`, `--head1`, `--head2`) is one or more local runs' output directories: their
`results.jsonl` `recorded` lines, with the pictures at their baseline paths (`run-snapshot-local.sh`). A key in two
directories of one side is an error. `--scenarios` limits `pairs` to those scenario IDs. A side's unrecorded
coordinates (the run's `timeout` and `error` lines for keys it never recorded) are a class of their own: the run could
not take the picture, so they are listed, never compared and never dropped.

- `pairs --a RUN [RUN ...] --b RUN [RUN ...] [--scenarios IDS] --out FILE` writes, as JSON Lines, the keys whose
  digests differ, each with both pictures' absolute paths (`key`, `a`, `b`), and beside `FILE` `unrecorded.json`
  (`{"a": [...], "b": [...]}`: each side's unrecorded keys) and `one-sided.json` (`{"added": [...], "removed":
  [...]}`: the keys only `--b` holds and only `--a` holds, unless the other side lists them as unrecorded). Neither
  list fails the command.
- `compare --pairs FILE --out DIR --simulator NAME` runs `VariationComparisonTests` on the simulator of exactly that
  name (FeatureTests, after any running `xcodebuild`), which writes `DIR/outcomes.jsonl` (one line per pair, in order:
  `key`, `outcome`, `region`, `largestStep`, `differingBytes`) and `DIR/difference/<key>.png` per `beyond-tolerance`
  key. It exits 1 when the test fails or an outcome is missing.
- `advisory --base RUNS --head1 RUNS --head2 RUNS --change-pairs FILE --change-outcomes FILE --noise-pairs FILE
  --noise-outcomes FILE --header FILE --out FILE` writes the advisory document (schema 1) of three passes. The change
  files come from `pairs` and `compare` on base against head 1, the noise files on head 1 against head 2. `--header` is
  a JSON object the driver passes in (`base`, `head`, `dirty`, `simulators`, `xcode`, `slice`, `passes`, `workers`,
  `testTargetFiles`), copied with `testTargetFiles` sorted. The document holds `counts`, `changed`, `noisy`, `added`,
  `removed`, `unrecorded` and `notApplicable`.

  `changed` has one row per pair whose verdict is `size-differs`, `unreadable` or `beyond-tolerance` (`key`, `class`,
  `differingBytes`, `region`, `largestStep`, and the absolute paths `base`, `head` and `difference`, the last `null`
  when the comparison wrote none), in a total order: class in that sequence, then `differingBytes` descending, then
  the area of the `pixels:x,y,wxh` region descending, then key. `identical-digest`, `identical-pixels` and
  `within-tolerance` pairs are only counted. A key that changed that way and also differs that way between the head
  passes, or whose head line is `flaky` or took more than one attempt, is `noisy` (a row of `key` and `reasons`), and
  so is any other head key whose line is flaky or retried: `noisy` is a class, never a tolerance. `counts` has
  `identical-digest`, the five outcome classes (the three changed classes count `changed` rows only), `added`,
  `removed`, `noisy`, `noise-floor` (head pairs that differ that way), `unrecorded` (over the three passes) and
  `notApplicable`. `added` (head only) and `removed` (base only) rows are `key` and the one `picture`. `unrecorded`
  maps each pass to `{key: "status: reason"}`; `notApplicable` maps a key to its reason from `results.jsonl`, the head
  passes before base. Every list and mapping is sorted by key, so one input gives the same bytes.

`pairs` and `advisory` exit 1 only for infrastructure: a missing or malformed file, a key in two directories, a pair
with no outcome line. No picture outcome fails a run. The tools read run directories and write only the files they
are told to.

Outcome classes: `identical-pixels` (different files, the same pixels), `within-tolerance` (the comparison passes),
`beyond-tolerance` (it fails), `size-differs`, and `unreadable` (a file that is not a picture). A picture file that
cannot be read at all fails the comparison instead of being classed.
"""

import argparse
import json
import os
from pathlib import Path
import re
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

    def wanted(key):
        return scenarios is None or key.split('__')[0] in scenarios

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


def read_json(path):
    """The JSON of a file; raises `VariationError` when it is missing or not JSON."""
    try:
        return json.loads(path.read_text())
    except (OSError, json.JSONDecodeError) as error:
        raise VariationError(f'{path}: {error}') from error


def read_lines(path):
    """The JSON Lines of a file as objects; raises `VariationError` when it is missing or a line is not an object
    with a key."""
    try:
        lines = [json.loads(text) for text in path.read_text().splitlines() if text.strip()]
    except (OSError, json.JSONDecodeError) as error:
        raise VariationError(f'{path}: {error}') from error
    if not all(isinstance(line, dict) and isinstance(line.get('key'), str) for line in lines):
        raise VariationError(f'{path}: a line is not an object with a key')
    return lines


REGION = re.compile(r'^pixels:\d+,\d+,(\d+)x(\d+)$')
HEADER_FIELDS = ('base', 'head', 'dirty', 'simulators', 'xcode', 'slice', 'passes', 'workers', 'testTargetFiles')


def outcomes_of(pair_lines, outcome_lines):
    """`{key: outcome line}` for every pair; raises `VariationError` when a pair has no outcome line or a line is not
    one the comparison writes."""
    outcomes = {line['key']: line for line in outcome_lines}
    absent = [pair['key'] for pair in pair_lines if pair['key'] not in outcomes]
    if absent:
        raise VariationError(*(f'{key}: no outcome line' for key in absent))
    for pair in pair_lines:
        line = outcomes[pair['key']]
        if line.get('outcome') not in CLASSES:
            raise VariationError(f"{pair['key']}: unknown outcome {line.get('outcome')!r}")
        measure = line.get('differingBytes')
        if measure is not None and (type(measure) is not int or measure < 0):
            raise VariationError(f"{pair['key']}: differingBytes {measure!r} is not a whole number")
        if line.get('region') is not None and not REGION.match(str(line['region'])):
            raise VariationError(f"{pair['key']}: region {line['region']!r} is not pixels:x,y,wxh")
    return outcomes


def region_area(region):
    """The pixels a `pixels:x,y,wxh` region covers; 0 when the comparison gave none."""
    found = REGION.match(region) if region else None
    return int(found.group(1)) * int(found.group(2)) if found else 0


def changed_row(pair, line, difference_directory):
    """One row of `changed`: the pair's pictures and the comparison's own measures of the difference."""
    key = pair['key']
    difference = difference_directory / 'difference' / f'{key}.png'
    return {'key': key, 'class': line['outcome'], 'differingBytes': line.get('differingBytes'),
            'region': line.get('region'), 'largestStep': line.get('largestStep'), 'base': pair['a'],
            'head': pair['b'], 'difference': str(difference.resolve()) if difference.is_file() else None}


def order_of(row):
    """The total order of `changed`: class, then differing bytes and region area (largest first), then key."""
    return (CHANGED.index(row['class']), -(row['differingBytes'] or 0), -region_area(row['region']), row['key'])


def evidence(directories, name):
    """`{key: [reasons]}` for the keys of a pass whose `recorded` line is flaky or took more than one attempt."""
    found = {}
    for directory in directories:
        try:
            results = snapshot_results.lines(directory)
        except snapshot_results.ResultsError as error:
            raise VariationError(str(error)) from error
        for line, _ in results:
            if line.get('status') != 'recorded':
                continue
            reasons = found.setdefault(line['key'], set())
            if line.get('flaky'):
                reasons.add(f'flaky-in-{name}')
            if (line.get('attempts') or 1) > 1:
                reasons.add(f"attempts-{line['attempts']}-in-{name}")
    return {key: sorted(reasons) for key, reasons in found.items() if reasons}


def not_applicable(directories):
    """`{key: reason}` of the `notApplicable` lines of a pass."""
    found = {}
    for directory in directories:
        try:
            results = snapshot_results.lines(directory)
        except snapshot_results.ResultsError as error:
            raise VariationError(str(error)) from error
        found.update({line['key']: line.get('reason') or '' for line, _ in results
                      if line.get('status') == 'notApplicable'})
    return found


def checked_header(header):
    """The header as the driver passed it, with its warning files sorted; raises `VariationError` when it is not
    an object holding every field."""
    if not isinstance(header, dict):
        raise VariationError('header: not an object')
    missing = [name for name in HEADER_FIELDS if name not in header]
    if missing:
        raise VariationError(*(f'header: missing {name}' for name in missing))
    return dict(header, testTargetFiles=sorted(header['testTargetFiles']))


def advisory(runs, change, noise, header):
    """The advisory document (schema 1) of three passes.

    `runs` is `{'base': [directories], 'head1': [...], 'head2': [...]}`. `change` and `noise` are
    `(pair_lines, outcome_lines, directory)` of the comparisons base against head 1 and head 1 against head 2;
    `directory` holds the comparison's `difference/` pictures. A key whose change is `size-differs`, `unreadable` or
    `beyond-tolerance` and that also differs that way between the head passes, or whose head line is flaky or took
    several attempts, is `noisy`: a class, never a tolerance. Every verdict is the comparison's own.
    """
    header = checked_header(header)
    sides = {name: read_side(directories) for name, directories in runs.items()}
    base, head1 = sides['base'], sides['head1']
    change_pairs, change_lines, change_directory = change
    noise_pairs, noise_lines, _ = noise
    outcomes = outcomes_of(change_pairs, change_lines)
    noise_outcomes = outcomes_of(noise_pairs, noise_lines)
    floor = {key for key, line in noise_outcomes.items() if line['outcome'] in CHANGED}
    reasons = {}
    for key, found in [*evidence(runs['head1'], 'head1').items(), *evidence(runs['head2'], 'head2').items()]:
        reasons.setdefault(key, set()).update(found)
    common = base.pictures.keys() & head1.pictures.keys()
    counts = {'identical-digest': sum(1 for key in common if base.pictures[key][0] == head1.pictures[key][0])}
    counts.update({name: 0 for name in CLASSES})
    changed = []
    for pair in change_pairs:
        line = outcomes[pair['key']]
        if line['outcome'] not in CHANGED:
            counts[line['outcome']] += 1
        elif pair['key'] in floor:
            reasons.setdefault(pair['key'], set()).add('head-passes-differ')
        elif pair['key'] not in reasons:
            counts[line['outcome']] += 1
            changed.append(changed_row(pair, line, change_directory))
    added = sorted(head1.pictures.keys() - base.pictures.keys() - base.unrecorded.keys())
    removed = sorted(base.pictures.keys() - head1.pictures.keys() - head1.unrecorded.keys())
    unrecorded = {name: dict(sorted(side.unrecorded.items())) for name, side in sides.items()}
    applicable = {}
    for name in ('head1', 'head2', 'base'):
        for key, why in not_applicable(runs[name]).items():
            applicable.setdefault(key, why)
    counts.update({'added': len(added), 'removed': len(removed), 'noisy': len(reasons), 'noise-floor': len(floor),
                   'unrecorded': sum(len(found) for found in unrecorded.values()),
                   'notApplicable': len(applicable)})
    return {'schema': 1, 'header': header, 'counts': dict(sorted(counts.items())),
            'changed': sorted(changed, key=order_of),
            'noisy': [{'key': key, 'reasons': sorted(found)} for key, found in sorted(reasons.items())],
            'added': [{'key': key, 'picture': str(head1.pictures[key][1].resolve())} for key in added],
            'removed': [{'key': key, 'picture': str(base.pictures[key][1].resolve())} for key in removed],
            'unrecorded': unrecorded, 'notApplicable': dict(sorted(applicable.items()))}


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
        else:
            document = advisory(
                {'base': args.base, 'head1': args.head1, 'head2': args.head2},
                (read_lines(args.change_pairs), read_lines(args.change_outcomes), args.change_outcomes.parent),
                (read_lines(args.noise_pairs), read_lines(args.noise_outcomes), args.noise_outcomes.parent),
                read_json(args.header))
            args.out.parent.mkdir(parents=True, exist_ok=True)
            args.out.write_text(json.dumps(document, indent=2, sort_keys=True) + '\n')
            print(json.dumps(document['counts'], sort_keys=True))
    except VariationError as error:
        print('\n'.join(problem_lines(error)), file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
