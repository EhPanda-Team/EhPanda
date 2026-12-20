#!/usr/bin/env python3
"""Splits the iPhone's UI tests into shards that each run on a runner of their own (ui-tests.yml).

usage: shards.py select --shards <n> --shard <k>   the `-only-testing:` arguments of shard k (1 to n), one to a line
       shards.py classes --shards <n> --shard <k>  the same classes by name, one to a line (report.py --shard-classes)
       shards.py table --shards <n>                 the shards, their classes and their expected times, as Markdown
       shards.py check --shards <n>                 exits 1 when the split is not whole (see below)

The unit is a test class: `-only-testing:EhPandaUITests/<Class>`. The classes are found in the sources (every
`final class X: XCTestCase` under EhPandaUITests) minus the classes the plan skips (`skippedTests` of
UITests.xctestplan), so a new class is in a shard the day it exists, without anybody listing it. Each class weighs the
seconds `class-durations.json` records for it (the iPhone leg of earlier hosted runs); a class with no record weighs
the median of the recorded ones. The classes are placed heaviest first, each on the lightest shard so far (ties go to
the lower shard), so the same sources give the same split on every runner and a shard's time is within the longest
class of the average.

`check` fails when a recorded class no longer exists (a stale entry says something that is not true), when a class is
in no shard or in two, and when a shard is empty. It does not fail for a class without a record: it is in a shard at
the median weight.
"""

import argparse
import json
from pathlib import Path
import re
import statistics
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
SOURCES = ROOT / 'EhPandaUITests'
PLAN = ROOT / 'UITests.xctestplan'
DURATIONS = HERE / 'class-durations.json'
TARGET = 'EhPandaUITests'
CLASS = re.compile(r'^(?:final\s+)?class\s+(\w+)\s*:\s*XCTestCase\b', re.MULTILINE)


def test_classes(sources=SOURCES, plan=PLAN):
    """The XCTestCase classes of the UI test target that the plan runs, sorted."""
    found = set()
    for path in sorted(Path(sources).rglob('*.swift')):
        found.update(CLASS.findall(path.read_text(encoding='utf-8')))
    skipped = set()
    for target in json.loads(Path(plan).read_text(encoding='utf-8')).get('testTargets', []):
        skipped.update(name.split('/')[0] for name in target.get('skippedTests', []))
    return sorted(found - skipped)


def recorded(path=DURATIONS):
    seconds = json.loads(Path(path).read_text(encoding='utf-8'))['seconds']
    return {name: float(value) for name, value in seconds.items()}


def weights(classes, seconds):
    """`{class: weight}`: the recorded seconds, or the median of the recorded ones for a class with no record."""
    known = [seconds[name] for name in classes if name in seconds]
    median = statistics.median(known) if known else 1.0
    return {name: max(seconds.get(name, median), 1.0) for name in classes}


def assign(classes, seconds, shards):
    """`[[class]]`, one list per shard, heaviest class first onto the lightest shard (ties: the lower shard)."""
    weight = weights(classes, seconds)
    loads = [0.0] * shards
    placed = [[] for _ in range(shards)]
    for name in sorted(classes, key=lambda each: (-weight[each], each)):
        target = min(range(shards), key=lambda index: (loads[index], index))
        placed[target].append(name)
        loads[target] += weight[name]
    return [sorted(each) for each in placed]


def problems(classes, seconds, placed):
    found = [f'recorded class {name} has no test class' for name in sorted(set(seconds) - set(classes))]
    flat = [name for each in placed for name in each]
    found += [f'class {name} is in no shard' for name in sorted(set(classes) - set(flat))]
    found += [f'class {name} is in more than one shard' for name in sorted({n for n in flat if flat.count(n) > 1})]
    found += [f'shard {index + 1} is empty' for index, each in enumerate(placed) if not each]
    return found


def table(classes, seconds, placed):
    weight = weights(classes, seconds)
    lines = ['| Shard | Classes | Expected time |', '|---|---|---|']
    for index, each in enumerate(placed):
        total = sum(weight[name] for name in each)
        names = ', '.join(f'{name}{"" if name in seconds else " (no record)"}' for name in each)
        lines.append(f'| {index + 1} | {names} | {total / 60:.0f} min |')
    return '\n'.join(lines)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('command', choices=('select', 'classes', 'table', 'check'))
    parser.add_argument('--shards', type=int, required=True)
    parser.add_argument('--shard', type=int)
    parser.add_argument('--sources', type=Path, default=SOURCES)
    parser.add_argument('--plan', type=Path, default=PLAN)
    parser.add_argument('--durations', type=Path, default=DURATIONS)
    args = parser.parse_args(argv)
    if args.shards < 1:
        parser.error('--shards is at least 1')
    classes = test_classes(args.sources, args.plan)
    seconds = recorded(args.durations)
    placed = assign(classes, seconds, args.shards)
    if args.command == 'check':
        found = problems(classes, seconds, placed)
        for each in found:
            print(each, file=sys.stderr)
        return 1 if found else 0
    if args.command == 'table':
        print(table(classes, seconds, placed))
        return 0
    if args.shard is None or not 1 <= args.shard <= args.shards:
        parser.error('--shard is from 1 to --shards')
    for name in placed[args.shard - 1]:
        print(f'-only-testing:{TARGET}/{name}' if args.command == 'select' else name)
    return 0


if __name__ == '__main__':
    sys.exit(main())
