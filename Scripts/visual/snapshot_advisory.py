#!/usr/bin/env python3
"""The advisory base-versus-head driver (19-43; design D-34, D-35).

One local command that builds nothing by itself: it exports the base and the head commit with `git archive`, has
`Scripts/visual/run-snapshot-local.sh` capture the same slice of both trees on the same two simulators, compares the
pictures key by key under D-10 with `snapshot_variation.py`, and renders the report with `snapshot_report.py`. It has
no workflow and no pull-request trigger, and adds no threshold, retry or skipped scenario of its own.

    snapshot_advisory.py (--groups G[,G] | --scenarios IDS | --all) [--base REV]
        [--add family:config:orientation:theme]... [--with-picks] [--shift SCENARIO]
        --phone NAME --pad NAME [--workers N] --out DIR

The slice (D-35) is, for each selected scenario, iPhone and iPad at `en-large`, portrait, light, and iPhone at
`de-accessibility5`, portrait, dark. `--add` adds a coordinate (`iphone:ja-accessibility5:landscape:dark`);
`--with-picks` adds an iPhone portrait dark `accessibility5` entry for the locale most often the widest, the tallest
and the right-to-left one among the catalog's strings (D-32), when the slice lacks it. An entry given twice is
captured once. Entries run in the order default, `--add`, picks.

The passes run in the fixed order warm-up (the head tree, the first selected scenario, once per device, never
compared), base, head 1, head 2. Head is captured twice on the same simulators so the second pass gives the noise
floor. The scenarios and classes of each side come from that side's own tree, so a scenario only one side has is
`added` or `removed`; a base tree that does not know the theme filter captures both themes, and the base lines of
the unwanted theme are dropped by axis before pairing (`results.unfiltered.jsonl` keeps the original).

Capture runs the way the owner decided in OQ-7 (19-CONTEXT.md): `run-snapshot-local.sh` captures one simulator at a
time unless `--workers N` names clones, and then every pass uses the same N. The measuring mode is never selected.

Layout under `--out`, which must lie inside this repository's `.capture/`: `trees/base`, `trees/head` (one tree when
both revisions are one commit), `passes/<warmup|base|head1|head2>/<entry>/`, `compare/change`, `compare/noise`,
`advisory.json`, `report/index.html` and `run.log`. Nothing outside `--out` is written.

Exit 0 whenever a report is written, 1 when none can be produced (a pass without results, a failed comparison), 2
for a usage error or an empty selection.
"""

import argparse
import json
import os
from pathlib import Path
import subprocess
import sys
import time
from typing import NamedTuple

import snapshot_matrix
import snapshot_precheck
import snapshot_report
import snapshot_variation

STRESS_LOCALES = snapshot_precheck.STRESS_LOCALES

ROOT = Path(__file__).resolve().parents[2]
CAPTURE = ROOT / '.capture'
RUNNER = ROOT / 'Scripts/visual/run-snapshot-local.sh'
DEVICES = {'iphone': 'phone', 'ipad': 'pad'}
PASSES = ('warmup', 'base', 'head1', 'head2')
SOURCES = 'AppPackage/Tests/VisualSnapshotTests'
PLAN = 'AppPackage/Tests/SnapshotMatrix.xctestplan'
TARGET_PATHS = ('AppPackage/Tests/VisualSnapshotTests', 'AppPackage/Sources/VisualSnapshotSupport',
                'AppPackage/Tests/SnapshotMatrix.xctestplan', 'Scripts/visual/regression-environment.json',
                'EhPanda.xcodeproj')
PICK_KINDS = ('widest', 'tallest', 'rtl')
PICK_SIZE = 'accessibility5'


class UsageError(Exception):
    """A bad option or an empty selection: exit 2, before anything is exported or built."""


class InfrastructureError(Exception):
    """The run cannot produce a report: exit 1."""


class Entry(NamedTuple):
    """One slice entry: a device family, a `<locale>-<size>` configuration, an orientation and a theme."""
    family: str
    config: str
    orientation: str
    theme: str

    @property
    def device(self):
        return DEVICES[self.family]

    @property
    def name(self):
        return f'{self.device}-{self.config}-{self.orientation}-{self.theme}'

    @property
    def locale_size(self):
        locale, _, size = self.config.rpartition('-')
        return locale, size

    def holds(self, key):
        """Whether the key `scenario__locale__size__orientation__family__theme` lies on this entry's axes."""
        parts = key.split('__')
        if len(parts) != 6:
            return True
        locale, size = self.locale_size
        return parts[1:] == [locale, size, self.orientation, self.family, self.theme]

    def describe(self):
        return {'device': self.device, 'config': self.config, 'orientation': self.orientation, 'theme': self.theme}


DEFAULT_SLICE = (Entry('iphone', 'en-large', 'portrait', 'light'), Entry('ipad', 'en-large', 'portrait', 'light'),
                 Entry('iphone', 'de-accessibility5', 'portrait', 'dark'))


def parse_entry(text):
    """`family:config:orientation:theme` as an `Entry`; raises `UsageError` for anything else."""
    parts = text.split(':')
    if len(parts) != 4:
        raise UsageError(f'--add {text!r}: expected family:config:orientation:theme')
    family, config, orientation, theme = parts
    problems = [(family, 'family', snapshot_matrix.FAMILIES), (config, 'config', snapshot_matrix.configurations()),
                (orientation, 'orientation', snapshot_matrix.ORIENTATIONS), (theme, 'theme', snapshot_matrix.THEMES)]
    for value, name, allowed in problems:
        if value not in allowed:
            raise UsageError(f'--add {text!r}: {name} {value!r} is not one of {", ".join(allowed)}')
    return Entry(family, config, orientation, theme)


def unique(entries):
    """The entries in their order, each once."""
    return list(dict.fromkeys(entries))


# MARK: Selection

def inventory_of(path):
    """`[(scenario ID, group)]` of the inventory file at `path`, in file order."""
    try:
        document = json.loads(Path(path).read_text())
        return [(scenario['id'], scenario['group']) for scenario in document['scenarios']]
    except (OSError, ValueError, KeyError, TypeError) as error:
        raise InfrastructureError(f'{path}: not a scenario inventory ({error})') from error


def selection_ids(rows, groups, scenarios, everything):
    """The IDs of `rows` (`[(id, group)]`) the selection names: a group's scenarios, the named IDs the inventory
    holds, or every one."""
    if everything:
        return [identifier for identifier, _ in rows]
    if groups is not None:
        return [identifier for identifier, group in rows if group in groups]
    return [identifier for identifier, _ in rows if identifier in scenarios]


def check_selection(args, entries):
    """The head inventory's selected IDs; raises `UsageError` when the selection is empty or every coordinate of it is
    not applicable in the slice."""
    document, environment = snapshot_matrix.load()
    rows = inventory_of(snapshot_matrix.INVENTORY)
    known = {group for _, group in rows}
    if args.groups is not None:
        unknown = sorted(set(args.groups) - known)
        if unknown:
            raise UsageError(f'unknown group: {", ".join(unknown)} (known: {", ".join(sorted(known))})')
    if args.scenarios is not None:
        unknown = sorted(set(args.scenarios) - {identifier for identifier, _ in rows})
        if unknown:
            raise UsageError(f'unknown scenario: {", ".join(unknown)}')
    ids = selection_ids(rows, args.groups, args.scenarios, args.all)
    if not ids:
        raise UsageError('the selection names no scenario')
    wanted = set(ids)
    captured = [row for row, reason in snapshot_matrix.coordinates(document, environment)
                if reason is None and row.scenario in wanted
                and Entry(row.family, row.configuration, row.orientation, row.theme) in entries]
    if not captured:
        raise UsageError('every coordinate of the selection is not applicable in the slice')
    return ids


# MARK: Commands and trees

def run_command(command, cwd=None, env=None, log=None):
    """Runs a command with its output in `log`; returns its exit status."""
    if not log:
        return subprocess.run(command, cwd=cwd, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.STDOUT).returncode
    with open(log, 'a') as handle:
        return subprocess.run(command, cwd=cwd, env=env, stdout=handle, stderr=subprocess.STDOUT).returncode


def git_output(*arguments):
    """The stdout of `git` run in this checkout; raises `InfrastructureError` when it fails."""
    done = subprocess.run(['git', *arguments], cwd=ROOT, capture_output=True, text=True)
    if done.returncode != 0:
        raise InfrastructureError(f'git {" ".join(arguments)}: {done.stderr.strip()}')
    return done.stdout.strip()


def xcode_version():
    done = subprocess.run(['xcodebuild', '-version'], capture_output=True, text=True)
    return ' '.join(done.stdout.split('\n')[:2]).strip() if done.returncode == 0 else 'unknown'


def simulator_id(name):
    try:
        return snapshot_variation.simulator(name)
    except snapshot_variation.VariationError as error:
        raise InfrastructureError(str(error)) from error


def export_tree(revision, destination):
    """Extracts the commit `revision` into `destination` (a fresh directory) with `git archive`."""
    destination.mkdir(parents=True)
    archive = subprocess.Popen(['git', 'archive', revision], cwd=ROOT, stdout=subprocess.PIPE)
    unpack = subprocess.run(['tar', '-x', '-C', str(destination)], stdin=archive.stdout)
    archive.stdout.close()
    if archive.wait() != 0 or unpack.returncode != 0:
        raise InfrastructureError(f'could not export {revision}')


class Run:
    """One advisory run: its options, its directories and its log."""

    def __init__(self, args, out):
        self.args = args
        self.out = out
        self.log_path = out / 'run.log'

    def log(self, message):
        line = f'{time.strftime("%H:%M:%S")} {message}'
        with self.log_path.open('a') as handle:
            handle.write(line + '\n')
        print(line, flush=True)


# MARK: Passes

def tree_classes(tree, ids):
    """The matrix classes of `tree`'s own test sources that hold any of `ids`."""
    found = snapshot_matrix.classes(sources=tree / SOURCES)
    return [name for name, scenarios in found.items() if set(scenarios) & set(ids)]


def side_ids(tree, args):
    """The selected scenario IDs `tree`'s own inventory holds."""
    rows = inventory_of(tree / SOURCES / 'Resources/scenarios.json')
    return selection_ids(rows, args.groups, args.scenarios, args.all)


def capture_command(tree, entry, ids, classes, out, args, shift=None):
    """The `run-snapshot-local.sh` command that captures `entry` of `tree` in candidate mode."""
    command = [str(RUNNER), '--root', str(tree), '--device', entry.device,
               '--simulator', args.phone if entry.device == 'phone' else args.pad,
               '--config', entry.config, '--classes', ','.join(classes), '--scenarios', ','.join(ids),
               '--themes', entry.theme, '--orientation', entry.orientation, '--mode', 'candidate',
               '--out', str(out)]
    if shift:
        command += ['--shift', shift]
    if args.workers is not None:
        command += ['--workers', str(args.workers)]
    return command


def filter_results(directory, entry):
    """Drops the result lines whose key lies outside `entry`'s axes (a base tree without the theme filter captures
    both themes); the unfiltered file stays beside it."""
    path = directory / 'results.jsonl'
    lines = [text for text in path.read_text().splitlines() if text.strip()]
    kept = []
    for text in lines:
        try:
            key = json.loads(text).get('key', '')
        except (ValueError, AttributeError):
            key = ''
        if entry.holds(key):
            kept.append(text)
    if len(kept) != len(lines):
        path.replace(directory / 'results.unfiltered.jsonl')
        path.write_text(''.join(text + '\n' for text in kept))


def capture_pass(run, name, tree, entry, ids, shift=None):
    """Captures `entry` of `tree` into `passes/<name>/<entry>/`; returns the directory, or `None` when the tree has
    no class for the selection. A capture that fails but wrote results is kept (its `error` lines are the report's
    unrecorded keys); one that wrote none raises `InfrastructureError`."""
    classes = tree_classes(tree, ids)
    directory = run.out / 'passes' / name / entry.name
    if not classes or not ids:
        run.log(f'{name} {entry.name}: no class of the selection in this tree, skipped')
        return None
    directory.mkdir(parents=True, exist_ok=True)
    command = capture_command(tree, entry, ids, classes, directory, run.args, shift)
    run.log(f'{name} {entry.name}: capturing {len(ids)} scenarios in {len(classes)} classes')
    status = run_command(command, cwd=ROOT, log=directory / 'runner.log')
    results = directory / 'results.jsonl'
    if not results.is_file() or not results.read_text().strip():
        raise InfrastructureError(f'{name} {entry.name}: the capture wrote no results (exit {status}, '
                                  f'{directory / "runner.log"})')
    if name != 'warmup':
        filter_results(directory, entry)
    run.log(f'{name} {entry.name}: exit {status}')
    return directory


def run_passes(run, trees, entries, head_ids, base_ids):
    """The four passes in their fixed order; returns `{'base': [dirs], 'head1': [dirs], 'head2': [dirs]}`."""
    head, base = trees['head'], trees['base']
    warm = head_ids[:1]
    for family in dict.fromkeys(entry.family for entry in entries):
        first = next(entry for entry in entries if entry.family == family)
        capture_pass(run, 'warmup', head, first, warm)
    found = {}
    for name, tree, ids, shift in (('base', base, base_ids, None), ('head1', head, head_ids, run.args.shift),
                                   ('head2', head, head_ids, run.args.shift)):
        directories = [capture_pass(run, name, tree, entry, ids, shift) for entry in entries]
        found[name] = [directory for directory in directories if directory is not None]
    return found


# MARK: Picks

def picks_entries(run, tree, entries):
    """The entries `--with-picks` adds: the locale most often the widest, the tallest and the right-to-left one among
    the catalog's strings, at `accessibility5`, iPhone portrait dark, unless the slice has it already. Returns
    `(added, skipped)`."""
    picks = run.out / 'picks.json'
    udid = simulator_id(run.args.phone)
    snapshot_variation.wait_for_host()
    environment = dict(os.environ, TEST_RUNNER_EHPANDA_CATALOG_PICKS_OUTPUT=str(picks))
    command = ['xcodebuild', 'test', '-project', 'EhPanda.xcodeproj', '-scheme', 'EhPanda', '-testPlan',
               'FeatureTests', '-destination', f'platform=iOS Simulator,id={udid}', '-only-testing:CatalogTextTests',
               '-collect-test-diagnostics', 'never', '-resultBundlePath', str(run.out / 'picks.xcresult')]
    status = run_command(command, cwd=tree, env=environment, log=run.out / 'picks.log')
    if status != 0 or not picks.is_file():
        raise InfrastructureError(f'the catalog picks export failed (exit {status}, {run.out / "picks.log"})')
    summary = json.loads(picks.read_text())
    order = summary['locales']
    added, skipped = [], []
    for kind in PICK_KINDS:
        counts = {locale: count for locale, count in summary['counts'][PICK_SIZE].get(kind, {}).items() if count > 0}
        if not counts:
            continue
        best = min(counts, key=lambda locale: (-counts[locale], order.index(locale) if locale in order else 99))
        entry = Entry('iphone', f'{best}-{PICK_SIZE}', 'portrait', 'dark')
        if entry.config not in snapshot_matrix.configurations():
            skipped.append(f'{kind}: {best} has no test-plan configuration')
        elif entry not in entries and entry not in added:
            added.append(entry)
    return added, skipped


# MARK: Comparison, document and report

def compare(pairs_path, out, name):
    """The comparison of the pairs on the simulator `name`; no pair needs none, so no test run starts."""
    out.mkdir(parents=True, exist_ok=True)
    if not snapshot_variation.read_lines(pairs_path):
        (out / 'outcomes.jsonl').write_text('')
        return []
    return snapshot_variation.compare(pairs_path, out, name)


def pair_and_compare(run, label, side_a, side_b):
    """Pairs two sides, compares the differing pictures; returns `(pair lines, outcome lines, comparison dir)`."""
    directory = run.out / 'compare' / label
    directory.mkdir(parents=True, exist_ok=True)
    found, one_sided, unrecorded = snapshot_variation.pairs(snapshot_variation.read_side(side_a),
                                                            snapshot_variation.read_side(side_b))
    pairs_path = directory / 'pairs.jsonl'
    pairs_path.write_text(''.join(json.dumps(pair, sort_keys=True) + '\n' for pair in found))
    (directory / 'one-sided.json').write_text(json.dumps(one_sided, indent=2) + '\n')
    (directory / 'unrecorded.json').write_text(json.dumps(unrecorded, indent=2) + '\n')
    run.log(f'{label}: {len(found)} pairs differ by digest; {len(one_sided["added"])} added, '
            f'{len(one_sided["removed"])} removed')
    compare(pairs_path, directory, run.args.phone)
    return (snapshot_variation.read_lines(pairs_path), snapshot_variation.read_lines(directory / 'outcomes.jsonl'),
            directory)


def header_of(run, base, head, entries, selection, skipped):
    """The advisory header (`snapshot_variation.advisory`'s `HEADER_FIELDS`)."""
    target = git_output('diff', '--name-only', base, head, '--', *TARGET_PATHS)
    return {'base': base[:12], 'head': head[:12], 'dirty': bool(git_output('status', '--porcelain',
                                                                             '--untracked-files=no')),
            'simulators': {'phone': run.args.phone, 'pad': run.args.pad}, 'xcode': xcode_version(),
            'slice': [entry.describe() for entry in entries], 'selection': selection,
            'passes': list(PASSES), 'workers': run.args.workers if run.args.workers is not None else 'serial',
            'testTargetFiles': sorted(line for line in target.split('\n') if line),
            'skippedPicks': skipped}


def document_and_report(run, found, header):
    change = pair_and_compare(run, 'change', found['base'], found['head1'])
    noise = pair_and_compare(run, 'noise', found['head1'], found['head2'])
    document = snapshot_variation.advisory(found, change, noise, header)
    path = run.out / 'advisory.json'
    path.write_text(json.dumps(document, indent=2, sort_keys=True) + '\n')
    if snapshot_report.main(['--advisory', str(path), '--out', str(run.out / 'report')]) != 0:
        raise InfrastructureError('the report could not be rendered')
    return document


# MARK: Main

def parse(argv):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    selection = parser.add_mutually_exclusive_group(required=True)
    selection.add_argument('--groups')
    selection.add_argument('--scenarios')
    selection.add_argument('--all', action='store_true')
    parser.add_argument('--base')
    parser.add_argument('--add', action='append', default=[])
    parser.add_argument('--with-picks', action='store_true')
    parser.add_argument('--shift')
    parser.add_argument('--phone', required=True)
    parser.add_argument('--pad', required=True)
    parser.add_argument('--workers', type=int)
    parser.add_argument('--out', type=Path, required=True)
    args = parser.parse_args(argv)
    for name in ('groups', 'scenarios'):
        value = getattr(args, name)
        if value is not None:
            names = value.split(',')
            if not all(names):
                raise UsageError(f'--{name} names an empty element')
            setattr(args, name, names)
    if args.shift is not None and not args.shift:
        raise UsageError('--shift names no scenario')
    if args.workers is not None and not 1 <= args.workers <= 9:
        raise UsageError('--workers takes 1 to 9')
    return args


def check_out(out):
    resolved = out.resolve()
    if CAPTURE.resolve() not in resolved.parents:
        raise UsageError(f'--out must lie inside {CAPTURE.relative_to(ROOT)}/ of this repository')
    return resolved


def resolve_revisions(args):
    base = args.base or git_output('merge-base', 'HEAD', 'origin/develop')
    try:
        base = git_output('rev-parse', '--verify', f'{base}^{{commit}}')
    except InfrastructureError as error:
        raise UsageError(f'--base {args.base!r} is not a commit') from error
    return base, git_output('rev-parse', 'HEAD')


def advise(argv):
    args = parse(argv)
    out = check_out(args.out)
    entries = unique([*DEFAULT_SLICE, *(parse_entry(text) for text in args.add)])
    if args.workers is not None and any(entry.family == 'ipad' and entry.orientation == 'landscape'
                                        for entry in entries):
        raise UsageError('an iPad landscape entry takes no --workers: clones boot in portrait')
    selected = check_selection(args, entries)
    base_commit, head_commit = resolve_revisions(args)
    out.mkdir(parents=True, exist_ok=True)
    run = Run(args, out)
    run.log(f'base {base_commit[:12]} head {head_commit[:12]}')
    trees = {'head': out / 'trees' / 'head'}
    trees['base'] = trees['head'] if base_commit == head_commit else out / 'trees' / 'base'
    for side, commit in (('head', head_commit), ('base', base_commit)):
        if not trees[side].exists():
            run.log(f'exporting {side} {commit[:12]}')
            export_tree(commit, trees[side])
    if not (trees['base'] / PLAN).is_file():
        raise UsageError(f'the base commit has no {PLAN}: it cannot capture the matrix')
    skipped = []
    if args.with_picks:
        added, skipped = picks_entries(run, trees['head'], entries)
        entries = unique([*entries, *added])
    found = run_passes(run, trees, entries, side_ids(trees['head'], args), side_ids(trees['base'], args))
    selection = (f'{len(selected)} scenarios of ' + (f'groups {",".join(args.groups)}' if args.groups
                                                      else 'the named list' if args.scenarios else 'the inventory'))
    header = header_of(run, base_commit, head_commit, entries, selection, skipped)
    document = document_and_report(run, found, header)
    run.log(f'report {(out / "report" / "index.html").relative_to(ROOT)}: {json.dumps(document["counts"])}')
    return 0


def main(argv=None):
    try:
        return advise(sys.argv[1:] if argv is None else argv)
    except UsageError as error:
        print(f'usage: {error}', file=sys.stderr)
        return 2
    except (InfrastructureError, snapshot_variation.VariationError) as error:
        print('\n'.join(map(str, error.args)), file=sys.stderr)
        return 1


if __name__ == '__main__':
    sys.exit(main())
