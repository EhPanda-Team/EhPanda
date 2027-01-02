#!/usr/bin/env python3
"""The lint gate: a compiler warning or error, or a SwiftLint violation of any severity, in any target fails it.
The one exception is a warning inside a third-party package.

    python3 Scripts/lint/lint_check.py --output <directory>

Before the builds it checks the app-storage isolation rule over the test sources (`app_storage_isolation.py`, whose
docstring states the rule and the targets it leaves out): every Swift Testing suite that can reach app storage carries
TestingSupport's `.isolatedAppStorage` trait, and no other suite does. It also scans tracked source, config and
documentation files for hardcoded machine-specific home-directory paths. Both read the sources alone, so they need no
build. Each break is an error finding, and so is a tree the check cannot read.

It builds every test plan of the app scheme for testing into a build folder of its own. A fresh folder compiles
every file of every target once (the app, the share extension, the package's modules and test targets, the
app-hosted tests and the UI tests), and a file only says what the compiler has against it when it is compiled: an
incremental build is silent about the files it skips. The plans are read from the scheme, so a new plan's targets
are built without a change here.

Then it runs SwiftLint itself, with the binary the build's plug-in uses, over every module from the module's own
directory, where its `.swiftlint.yml` and the parent it names apply. The plug-in runs the same lint during the
build, but `xcodebuild` now and then stops recording the plug-in's output before the output has arrived ("log
recorder ... was sent -appendText: after it had already been asked to stop recording"), and what arrives late is
lost. A violation of error severity still fails that build; one of warning severity is gone from its log. A clean
build of 2026-11-15 lost one that way, which the direct run reported.

A warning is allowed where the file it points at belongs to a package the build fetched: that code is not this
repository's to fix. Where the warning is decides, not who defined it. A deprecation a library declares, or a
diagnostic a library's macro emits, points at the file of this repository that triggers it, and fails the gate. So
does a warning that names no file, whose origin the output does not tell. Allowed warnings are still printed.

After the builds and the lint, and only when every build succeeded, it runs the public API guard
(`public_api_check.py`) on the iOS Simulator products of the run: each public declaration of a shared module that names
a UIKit type is an error finding, printed with its module and declaration, and the guard writes
`<output>/public-api-ios.txt`. A failed build skips the guard and says so, because the products it reads are not all
there; the failed build is a finding of its own. In the same place it runs the bundle key check (`bundle_keys.py`)
on the iOS Simulator app: `UIFileSharingEnabled`, `LSSupportsOpeningDocumentsInPlace`, `UIBackgroundModes` and
`NSPhotoLibraryAddUsageDescription` must be there with the values of `App/Info.plist`, and no bundled copy of
`Info-macOS.plist` may be. Each problem is an error finding.

Everything found is printed as `path:line:column: severity: message`, once each, and the exit status is 1 when
anything fails. A build that fails, a module without a `.swiftlint.yml`, and a SwiftLint run that ends without a
result count as findings too, so the gate cannot pass by not having looked. The logs stay in the output directory.

    python3 Scripts/lint/lint_check.py --swiftlint {all,staged}

runs SwiftLint alone and builds nothing: over every module and the root paths (`all`), or over those that hold a staged
Swift file or `.swiftlint.yml` (`staged`, what the pre-commit hook runs; a staged root `.swiftlint.yml` means all of
them). It reads the files as they are in the working tree. A violation of any severity fails it. The binary is a
build's own, of the version `AppPackage/Package.resolved` pins, taken from this checkout or, in a linked worktree, the
main checkout: from `AppPackage/.build`, `.derivedData` or, last, Xcode's DerivedData. Without one it says that
SwiftLint did not run and how to get the binary, and fails.
"""

import argparse
from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import platform
import re
import shutil
import subprocess
import sys
from typing import NamedTuple, Optional
import xml.etree.ElementTree as ElementTree

import app_storage_isolation

ROOT = Path(__file__).resolve().parents[2]
PROJECT = 'EhPanda.xcodeproj'
SCHEME = 'EhPanda'
RESOLVED = 'AppPackage/Package.resolved'
# Where a checkout keeps the packages a build of its own fetched, and Xcode's build folders of projects of this name.
LOCAL_PACKAGES = ('AppPackage/.build', '.derivedData/SourcePackages')
XCODE_PACKAGES = f'Library/Developer/Xcode/DerivedData/{SCHEME}-*/SourcePackages'

# Each directory here is linted from inside, under its own `.swiftlint.yml`: one per module and test target.
MODULE_PARENTS = ('AppPackage/Sources', 'AppPackage/Tests')
MODULES = ('EhPandaUITests', 'EhPandaMacUITests', 'EhPandaVisionUITests')
# Linted from the repository root, under the root configuration: the app shell, the share extension, the manifest and
# the Swift scripts the screenshot pre-check compiles.
ROOT_PATHS = ('App', 'ShareExtension', 'AppPackage/Package.swift', 'Scripts/visual')
# Swift files that belong to no target: evidence kept with the planning records, and fixtures of the script tests.
UNLINTED = ('.planning/', 'Scripts/Tests/fixtures/')
# What `xcrun` adds to the environment of a tool it starts, and the system's `python3` is started by it. They name
# the macOS SDK. `xcodebuild` would hand them on to the linker of each iOS test product, which then warns that the
# sysroot is not the target's: a warning of the gate's own making, in a tree that has none.
XCRUN_VARIABLES = ('SDKROOT', 'CPATH', 'LIBRARY_PATH')

# Tracked text file types scanned for hardcoded machine-specific home-directory paths.
HOME_PATH_EXTENSIONS = frozenset({'.md', '.swift', '.py', '.sh', '.yml', '.yaml', '.json'})
HOME_PATH_LOCKFILES = frozenset({'package-lock.json', 'yarn.lock', 'pnpm-lock.yaml', 'Package.resolved'})
# Placeholder account segments that do not identify a local user account.
HOME_PATH_PLACEHOLDERS = frozenset({'_', '...', 'user', 'username', 'example', 'runner', 'your_user', 'your-user'})
# Existing files that intentionally contain synthetic home-folder test fixtures for the crash report scrubber.
HOME_PATH_EXEMPT_FILES = frozenset({
    'AppPackage/Tests/CrashReportingTests/CrashReportScrubberTests.swift',
    '.planning/quick/261123-3wz-introduce-sentry-crash-reporting-with-pr/261123-3wz-PLAN.md',
})
# Matches absolute home-directory paths while skipping relative segments such as `assets/home/0.png` or URL paths
# attached to a host name.
HOME_PATH_PATTERN = re.compile(
    r'(?:(?<![A-Za-z0-9._-])|(?<=\\[tnr]))/(?P<root>Users|home)/(?P<account>[A-Za-z0-9._-]+)'
    r'(?=/|$|[\s"\'`)\],;:])'
)

LOCATED = re.compile(
    r'^(?P<path>/[^:]+):(?P<line>\d+):(?P<column>\d+): (?P<severity>warning|error): (?P<message>.+)$'
)
# The compiler repeats a diagnostic under the source line it points at: ` 44 |   code` and `    |   `- warning: ...`.
SOURCE_CONTEXT = re.compile(r'^\s*\d*\s*\|')
UNLOCATED = re.compile(r'(?:^|[\s:])(?P<severity>warning|error): (?P<message>\S.*)$')


class Finding(NamedTuple):
    """One warning or error. `path` is relative to the repository where the file is inside it."""
    path: str
    line: int
    column: int
    severity: str
    message: str

    def __str__(self):
        if self.path and self.line:
            return f'{self.path}:{self.line}:{self.column}: {self.severity}: {self.message}'
        if self.path:
            return f'{self.path}: {self.severity}: {self.message}'
        # A line of output without a place is kept whole, and names its severity itself.
        return self.message if f'{self.severity}: ' in self.message else f'{self.severity}: {self.message}'


def scheme_test_plans(scheme):
    """The names of the test plans a scheme lists, in its order."""
    plans = []
    for reference in ElementTree.parse(scheme).getroot().iter('TestPlanReference'):
        name = Path(reference.get('reference', '').split(':', 1)[-1]).stem
        if name and name not in plans:
            plans.append(name)
    return plans


def swift_modules(root):
    """The directories linted from inside, as (those with a `.swiftlint.yml`, those without).

    A directory without Swift files, such as an Objective-C module, has nothing for SwiftLint and is in neither.
    """
    candidates = [root / module for module in MODULES]
    for parent in MODULE_PARENTS:
        candidates += sorted(path for path in (root / parent).iterdir() if path.is_dir())
    configured, missing = [], []
    for directory in candidates:
        if not any(directory.rglob('*.swift')):
            continue
        (configured if (directory / '.swiftlint.yml').is_file() else missing).append(directory)
    return configured, missing


def is_linted(path):
    """Whether a Swift file at `path`, relative to the repository, is in a place the gate lints or leaves out."""
    if path.startswith(UNLINTED):
        return True
    if any(path == item or path.startswith(item + '/') for item in ROOT_PATHS + MODULES):
        return True
    return any(path.startswith(parent + '/') and '/' in path[len(parent) + 1:] for parent in MODULE_PARENTS)


def findings(text, root):
    """Every warning and error in the output of `xcodebuild` or SwiftLint, once each."""
    found = set()
    for line in text.splitlines():
        located = LOCATED.match(line)
        if located:
            found.add(Finding(
                relative(located['path'], root), int(located['line']), int(located['column']),
                located['severity'], located['message'].strip()
            ))
            continue
        if SOURCE_CONTEXT.match(line):
            continue
        unlocated = UNLOCATED.search(line)
        if unlocated:
            found.add(Finding('', 0, 0, unlocated['severity'], line.strip()))
    return found


def relative(path, root):
    try:
        return str(Path(path).resolve().relative_to(root.resolve()))
    except ValueError:
        return path


def ordered(found):
    """Located findings by place, then the rest by text."""
    return sorted(found, key=lambda item: (not item.path, item.path, item.line, item.column, item.message))


def is_third_party(item, packages, root):
    """Whether a warning points at a file of a package the build fetched into `packages`.

    A warning this repository's code triggers points at that code, whichever library defined the warning, and is
    not one of these. An error is never allowed: it fails the build as well.
    """
    if item.severity != 'warning':
        return False
    if item.path:
        return packages.resolve() in (root / item.path).resolve().parents
    # A finding without a place is a whole line of output; it counts where the line names such a file.
    return any(f'{form}/' in item.message for form in {packages.absolute(), packages.resolve()})


def judged(found, packages, root):
    """The findings in order, as (those that fail the gate, the third-party warnings it allows)."""
    result = ordered(found)
    allowed = [item for item in result if is_third_party(item, packages, root)]
    return [item for item in result if item not in allowed], allowed


def build_environment(environment):
    """The environment `xcodebuild` runs in: this process's, without what `xcrun` added to it."""
    return {name: value for name, value in environment.items() if name not in XCRUN_VARIABLES}


def build(plan, output, destination, cloned_packages):
    """Builds one test plan for testing, into the gate's own build folder. Returns the build's findings."""
    command = [
        'xcodebuild', 'build-for-testing', '-skipMacroValidation', '-skipPackagePluginValidation',
        '-project', PROJECT, '-scheme', SCHEME, '-testPlan', plan, '-destination', destination,
        '-derivedDataPath', str(output / 'derived-data'), '-onlyUsePackageVersionsFromResolvedFile'
    ]
    if cloned_packages:
        command += ['-clonedSourcePackagesDirPath', str(cloned_packages)]
    if destination.startswith('generic/'):
        # A generic destination builds every architecture; the host's alone compiles every file once.
        command.append(f'ARCHS={platform.machine()}')
    log = output / f'build-{plan}.log'
    with log.open('w') as stream:
        status = subprocess.run(
            command, cwd=ROOT, env=build_environment(os.environ), stdout=stream, stderr=subprocess.STDOUT, check=False
        ).returncode
    found = findings(log.read_text(errors='replace'), ROOT)
    if status != 0:
        message = f'The build of the {plan} plan failed with status {status} ({log.name}).'
        found.add(Finding('', 0, 0, 'error', message))
    return found, status == 0


def api_findings(derived_data, output, cloned_packages=None):
    """The public API guard on the iOS Simulator products of this run, as error findings. An error inside the guard
    is a finding, never a traceback, as in the guard's own command line."""
    # Imported here: the guard imports this module for the repository root and the build environment.
    import public_api_check
    try:
        items = public_api_check.run('ios', derived_data, output, cloned_packages)
    except public_api_check.INTERNAL_ERRORS as error:
        items = [public_api_check.Unreadable('Guard', f'internal error {error!r}')]
    return {Finding('', 0, 0, 'error', str(item)) for item in items}


def bundle_key_findings(derived_data):
    """The bundle key check on the iOS Simulator app of this run, as error findings. An error inside the check is a
    finding, never a traceback."""
    # Imported here: the check imports the guard, which imports this module for the repository root.
    import bundle_keys
    try:
        items = bundle_keys.run('ios', derived_data)
    except bundle_keys.public_api_check.INTERNAL_ERRORS as error:
        items = [f'Bundle key check: internal error {error!r}']
    return {Finding('', 0, 0, 'error', str(item)) for item in items}


def swiftlint_binary(packages):
    """The SwiftLint binary of the plug-in's artifact bundle, among the build's packages."""
    matches = sorted(packages.glob('artifacts/**/SwiftLintBinary.artifactbundle/macos/swiftlint'))
    return matches[0] if matches else None


def holds(directory, paths):
    """Whether one of `paths` is `directory` or a file inside it, all relative to the repository."""
    return any(path == directory or path.startswith(directory + '/') for path in paths)


def lint(binary, output=None, changed=None):
    """Runs SwiftLint over every module and the root paths, or only over those that hold a path of `changed`. The root
    configuration is every module's parent, so a change to it lints all of them. Returns its findings; with `output`,
    what SwiftLint printed goes to a log there."""
    configured, missing = swift_modules(ROOT)
    root_paths = list(ROOT_PATHS)
    if changed is not None and '.swiftlint.yml' not in changed:
        configured = [directory for directory in configured if holds(relative(str(directory), ROOT), changed)]
        missing = [directory for directory in missing if holds(relative(str(directory), ROOT), changed)]
        root_paths = [path for path in root_paths if holds(path, changed)]
    found = {
        Finding(relative(str(directory), ROOT), 0, 0, 'error', 'This module has Swift files and no .swiftlint.yml.')
        for directory in missing
    }
    runs = [(directory, []) for directory in configured] + ([(ROOT, root_paths)] if root_paths else [])

    def run(job):
        directory, paths = job
        return directory, subprocess.run(
            [str(binary), 'lint', '--quiet'] + paths, cwd=directory, capture_output=True, text=True, check=False
        )

    # One process for each module: run one after another they take several times as long.
    with ThreadPoolExecutor(os.cpu_count()) as pool:
        results = list(pool.map(run, runs))
    printed = []
    for directory, result in results:
        text = result.stdout + result.stderr
        printed.append(text)
        reported = findings(text, ROOT)
        found |= reported
        if result.returncode != 0 and not reported:
            found.add(Finding(
                relative(str(directory), ROOT), 0, 0, 'error',
                f'SwiftLint ended with status {result.returncode} and no finding: {text.strip() or "no output"}'
            ))
    if output:
        (output / 'swiftlint.txt').write_text(''.join(printed))
    return found


def git_output(root, *arguments):
    return subprocess.run(['git', *arguments], cwd=root, capture_output=True, text=True, check=True).stdout


def staged_swift_changes(root):
    """The staged Swift files and SwiftLint configurations that are still there, relative to the repository."""
    names = git_output(root, 'diff', '--cached', '--name-only', '--no-renames', '--diff-filter=d', '-z').split('\0')
    return [name for name in names if name.endswith('.swift') or Path(name).name == '.swiftlint.yml']


def pinned_swiftlint_version(root):
    """The SwiftLint version of the plug-in the package resolution pins, which is the plug-in's own version."""
    pins = json.loads((root / RESOLVED).read_text(encoding='utf-8'))['pins']
    return next(pin['state']['version'] for pin in pins if pin['identity'] == 'swiftlintplugins')


def local_swiftlint(root, home, version):
    """The SwiftLint binary of `version` that a build on this Mac left behind, or None."""
    common = git_output(root, 'rev-parse', '--path-format=absolute', '--git-common-dir').strip()
    checkouts = [root, Path(common).parent]
    places = [checkout / place for checkout in checkouts for place in LOCAL_PACKAGES]
    places += sorted(home.glob(XCODE_PACKAGES))
    for packages in places:
        binary = swiftlint_binary(packages)
        if binary and subprocess.run(
            [str(binary), 'version'], capture_output=True, text=True, check=False
        ).stdout.strip() == version:
            return binary
    return None


def swiftlint_only(scope):
    """SwiftLint without a build, over `all` of the repository or what holds the `staged` changes. Returns the exit
    status."""
    changed = staged_swift_changes(ROOT) if scope == 'staged' else None
    if changed == []:
        print('SwiftLint: no Swift file or SwiftLint configuration is staged.')
        return 0
    version = pinned_swiftlint_version(ROOT)
    binary = local_swiftlint(ROOT, Path.home(), version)
    if not binary:
        print(
            f'error: SwiftLint did not run: no build has left its {version} binary in this checkout, the main '
            "checkout or Xcode's DerivedData. Fetch it with `swift package --package-path AppPackage resolve`, then "
            'try again.', file=sys.stderr
        )
        return 1
    found = ordered(lint(binary, changed=changed))
    for item in found:
        print(item)
    if found:
        print(f'SwiftLint: {len(found)} finding(s): each one fails.')
        return 1
    print('SwiftLint: no violation.')
    return 0


def app_storage_findings(root):
    """The breaks of the app-storage isolation rule, each an error at its place; a tree the check cannot read is
    one finding."""
    try:
        broken = app_storage_isolation.violations(root)
    except app_storage_isolation.ScopeError as error:
        return {Finding('', 0, 0, 'error', f'The app-storage isolation check could not read the tree: {error}')}
    return {Finding(item.path, item.line, 1 if item.line else 0, 'error', item.message) for item in broken}


def home_path_findings(root):
    """Scans git-tracked source, config and documentation files for hardcoded machine-specific home paths."""
    result = subprocess.run(
        ['git', 'ls-files', '-z'], cwd=root, capture_output=True, text=True, check=False
    )
    if result.returncode != 0:
        detail = (result.stderr or result.stdout).strip() or f'exit status {result.returncode}'
        return {Finding('', 0, 0, 'error', f'The home-path check could not list tracked files: {detail}')}

    found = set()
    for rel_path in result.stdout.split('\0'):
        if not rel_path or rel_path in HOME_PATH_EXEMPT_FILES:
            continue
        candidate = Path(rel_path)
        if candidate.name in HOME_PATH_LOCKFILES or candidate.name.endswith('.lock.json'):
            continue
        if candidate.suffix.lower() not in HOME_PATH_EXTENSIONS:
            continue
        full_path = root / rel_path
        if not full_path.is_file():
            continue
        try:
            raw = full_path.read_bytes()
        except OSError as error:
            found.add(Finding(rel_path, 0, 0, 'error', f'The home-path check could not read file: {error}'))
            continue
        if b'\x00' in raw:
            continue
        text = raw.decode('utf-8', errors='replace')
        for line_number, line in enumerate(text.splitlines(), 1):
            for match in HOME_PATH_PATTERN.finditer(line):
                account = match.group('account').lower()
                if account in HOME_PATH_PLACEHOLDERS:
                    continue
                found.add(Finding(
                    rel_path,
                    line_number,
                    match.start() + 1,
                    'error',
                    f'Hardcoded machine-specific home path under /{match.group("root")}/ is not allowed in tracked '
                    'files; use a relative path or $HOME.'
                ))
    return found


def annotate(found):
    """GitHub's workflow commands for the findings that have a place, so they show beside the code."""
    def escaped(text):
        return text.replace('%', '%25').replace('\r', '%0D').replace('\n', '%0A')

    def escaped_property(text):
        return escaped(text).replace(':', '%3A').replace(',', '%2C')

    return [
        f'::{item.severity} file={escaped_property(item.path)},line={item.line},col={item.column}'
        f'::{escaped(item.message)}'
        for item in found if item.path and item.line
    ]


CLEAN = (
    'No compiler warning or error, no SwiftLint violation in any target of this repository, no break of '
    'the app-storage isolation rule, no hardcoded home path in tracked files, no public declaration of a '
    'shared module that names a UIKit type, and no wrong key in the built Info.plist.'
)


def summary(failing, allowed=(), clean=CLEAN):
    """The findings as Markdown, for the job's summary: what fails the gate first, then what it allows. `clean` is
    the sentence of a run without a finding: it says what this gate checked, the lint gate's by default."""
    def table(found):
        rows = ['| Where | Severity | Message |', '| --- | --- | --- |']
        for item in found:
            where = f'`{item.path}:{item.line}`' if item.path and item.line else f'`{item.path}`' if item.path else ''
            rows.append(f'| {where} | {item.severity} | {item.message.replace("|", "&#124;")} |')
        return rows

    lines = [f'{len(failing)} finding(s): each one fails the gate.', '', *table(failing)] if failing else [clean]
    if allowed:
        lines += ['', f'{len(allowed)} warning(s) inside third-party packages, allowed.', ''] + table(allowed)
    return '\n'.join(lines) + '\n'


def main(argv: Optional[list] = None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('--output', type=Path, help='where the build folder and the logs go')
    parser.add_argument(
        '--swiftlint', choices=('all', 'staged'),
        help='only run SwiftLint, without a build: over every module, or over those with staged changes'
    )
    parser.add_argument(
        '--destination', default='generic/platform=iOS Simulator', help='the destination every plan is built for'
    )
    parser.add_argument(
        '--cloned-packages', type=Path,
        help='a directory of package checkouts to reuse (xcodebuild -clonedSourcePackagesDirPath), for a local run'
    )
    arguments = parser.parse_args(argv)
    if arguments.swiftlint:
        return swiftlint_only(arguments.swiftlint)
    if not arguments.output:
        parser.error('the following arguments are required: --output')
    output = arguments.output.resolve()
    shutil.rmtree(output / 'derived-data', ignore_errors=True)
    output.mkdir(parents=True, exist_ok=True)

    # Where the build keeps the packages it fetched: their checkouts and binary artifacts.
    packages = arguments.cloned_packages or output / 'derived-data' / 'SourcePackages'
    print('Checking the app-storage isolation rule.', flush=True)
    found = app_storage_findings(ROOT)
    print('Checking tracked files for hardcoded home paths.', flush=True)
    found |= home_path_findings(ROOT)
    built = True
    for plan in scheme_test_plans(ROOT / PROJECT / 'xcshareddata' / 'xcschemes' / f'{SCHEME}.xcscheme'):
        print(f'Building the {plan} plan.', flush=True)
        plan_found, succeeded = build(plan, output, arguments.destination, arguments.cloned_packages)
        found |= plan_found
        built = built and succeeded
    binary = swiftlint_binary(packages)
    if binary:
        print('Running SwiftLint over every module.', flush=True)
        found |= lint(binary, output)
    else:
        found.add(Finding('', 0, 0, 'error', "SwiftLint's binary is not among the build's packages."))
    if built:
        print('Checking the public API of the shared modules.', flush=True)
        found |= api_findings(output / 'derived-data', output, arguments.cloned_packages)
        print('Checking the keys of the built Info.plist.', flush=True)
        found |= bundle_key_findings(output / 'derived-data')
    else:
        print('The public API guard did not run: a build failed, so the build products it reads are not all there.')
        print('The bundle key check did not run: a build failed, so the app it reads is not there.')

    failing, allowed = judged(found, packages, ROOT)
    for item in failing:
        print(item)
    if os.environ.get('GITHUB_ACTIONS') == 'true':
        print('\n'.join(annotate(failing)))
    if os.environ.get('GITHUB_STEP_SUMMARY'):
        with open(os.environ['GITHUB_STEP_SUMMARY'], 'a') as stream:
            stream.write(summary(failing, allowed))
    print(summary(failing).splitlines()[0])
    if allowed:
        print(f'{len(allowed)} warning(s) inside third-party packages, allowed:')
        for item in allowed:
            print(item)
    return 1 if failing else 0


if __name__ == '__main__':
    sys.exit(main())
