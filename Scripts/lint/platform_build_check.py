#!/usr/bin/env python3
"""The platform gate: the package and the app build for macOS or the visionOS Simulator with no compiler warning in
this repository's code.

    python3 Scripts/lint/platform_build_check.py --platform macos|visionos --output <directory>

It builds each scheme (default `AppFeature`, which reaches every production module of the package, then `EhPanda`, the
app) in the Debug configuration, unsigned, for `generic/platform=macOS` or `generic/platform=visionOS Simulator`.
Debug matters: the `#if DEBUG` code of the modules is part of the gate, as it is of the iOS lint gate. This is a build
only: no test runs on either platform.

Passing means every build succeeds and the judgment of `lint_check.py` finds nothing: a compiler warning or error in
this repository's code fails, and a warning inside a package the build fetched is allowed and printed. The same
functions judge it (`lint_check.findings` and `lint_check.judged`), not a second reading of the log.

Before any build it checks that the SDK of the platform is installed (`xcodebuild -showsdks` lists `macosx` or
`xrsimulator`), and ends with a named error when it is not, so a missing SDK cannot read as a pass. A build needs the
SDK only, not a simulator runtime.

A failing build prints the root errors first, then how many follow-on lines it left out: one missing module makes every
module above it report `Unable to resolve module dependency` for it, a clang scanning failure with no detail, and the
module files it did not produce, and those lines hide the root. A scheme that fails does not stop the next one; every
scheme leaves its log (`build-<scheme>.log`) in the output directory, and a build that fails counts as a finding even
when its log shows nothing.

The exit status is 1 when anything fails and 0 otherwise. A folder given with `--derived-data` is reused and not
cleared, for a local run that builds on what an earlier run built; without it the run starts from an empty
`<output>/derived-data`, like `lint_check.py`.
"""

import argparse
import os
from pathlib import Path
import platform
import re
import shutil
import subprocess
import sys
from typing import NamedTuple, Optional

import lint_check
from lint_check import Finding

ROOT = lint_check.ROOT
PROJECT = lint_check.PROJECT
SCHEMES = ('AppFeature', 'EhPanda')
SOURCES = 'AppPackage/Sources'
# The line a module prints for each module it imports that did not build.
UNRESOLVED = re.compile(r"Unable to resolve module dependency: '(?P<module>[^']+)'")
# The other lines a module that did not build leaves behind: the scanner of a module that imports a missing one ends
# with no detail, and each module that failed has none of the files its dependents look for.
SCAN_FAILURE = re.compile(r'^Clang dependency scanning failure:\s*\(in target ')
MISSING_PRODUCT = re.compile(r'^The file \S+\.(abi\.json|swiftdoc|swiftmodule|swiftsourceinfo)\S* couldn.t be opened')


class Platform(NamedTuple):
    """What differs between the two platforms of the gate."""
    name: str
    destination: str
    sdk: re.Pattern
    missing_sdk: str


PLATFORMS = {
    'macos': Platform(
        'macOS', 'generic/platform=macOS', re.compile(r'-sdk macosx\d'),
        'The runner image has no macOS SDK (macosx): select an image with Xcode 27.2.'
    ),
    'visionos': Platform(
        'visionOS', 'generic/platform=visionOS Simulator', re.compile(r'-sdk xrsimulator\d'),
        'The runner image has no visionOS Simulator SDK (xrsimulator): select an image with Xcode 27.2\'s visionOS '
        'platform, or add `xcodebuild -downloadPlatform visionOS` as lint.yml does for iOS.'
    )
}


def has_sdk(target, listing):
    """Whether the output of `xcodebuild -showsdks` lists the SDK of the platform."""
    return bool(target.sdk.search(listing))


def installed_sdks():
    """The output of `xcodebuild -showsdks`, empty when the command cannot run."""
    try:
        result = subprocess.run(
            ['xcodebuild', '-showsdks'], cwd=ROOT, env=lint_check.build_environment(os.environ),
            capture_output=True, text=True, check=False
        )
    except OSError:
        return ''
    return result.stdout if result.returncode == 0 else ''


def build_command(target, scheme, derived_data, cloned_packages=None):
    """The `xcodebuild` command that builds one scheme for the platform."""
    command = [
        'xcodebuild', 'build', '-project', PROJECT, '-scheme', scheme, '-configuration', 'Debug',
        '-destination', target.destination, '-skipMacroValidation', '-skipPackagePluginValidation',
        '-onlyUsePackageVersionsFromResolvedFile', '-IDEBuildingContinueBuildingAfterErrors=YES',
        '-derivedDataPath', str(derived_data)
    ]
    if cloned_packages:
        command += ['-clonedSourcePackagesDirPath', str(cloned_packages)]
    # A generic destination builds every architecture; the host's alone compiles every file once. A build with no
    # team cannot sign the Mac app, and nothing here is signed.
    command += [f'ARCHS={platform.machine()}', 'CODE_SIGNING_ALLOWED=NO']
    return command


def build(target, scheme, output, derived_data, cloned_packages=None):
    """Builds one scheme into `<output>/build-<scheme>.log`. Returns the build's findings."""
    log = output / f'build-{scheme}.log'
    with log.open('w') as stream:
        status = subprocess.run(
            build_command(target, scheme, derived_data, cloned_packages), cwd=ROOT,
            env=lint_check.build_environment(os.environ), stdout=stream, stderr=subprocess.STDOUT, check=False
        ).returncode
    found = lint_check.findings(log.read_text(errors='replace'), ROOT)
    if status != 0:
        message = f'The {target.name} build of the {scheme} scheme failed with status {status} ({log.name}).'
        found.add(Finding('', 0, 0, 'error', message))
    return found


def local_modules(root):
    """The names of the modules of this repository's package."""
    return {path.name for path in (root / SOURCES).iterdir() if path.is_dir()}


def is_cascade(item, modules):
    """Whether a finding only says that a module of this package did not build, so the root is elsewhere."""
    if item.severity != 'error':
        return False
    match = UNRESOLVED.search(item.message)
    if match:
        return match['module'] in modules
    message = item.message.removeprefix('error: ')
    return bool(SCAN_FAILURE.match(message) or MISSING_PRODUCT.match(message))


def split_cascade(failing, modules):
    """The failing findings as (the roots, in order, the number of cascade lines)."""
    roots = [item for item in failing if not is_cascade(item, modules)]
    return roots, len(failing) - len(roots)


def report(target, roots, cascade, allowed):
    """The text of the run: the roots, the cascade count and the third-party warnings."""
    lines = [str(item) for item in roots]
    if cascade:
        lines.append(
            f'{cascade} line(s) left out that only follow from the errors above (a module of this package that did '
            'not build: unresolved module dependencies, scanning failures, missing module files).'
        )
    lines.append(lint_check.summary(roots).splitlines()[0] if roots else
                 f'No compiler warning or error in repository code for {target.name}.')
    if allowed:
        lines.append(f'{len(allowed)} warning(s) inside third-party packages, allowed:')
        lines += [str(item) for item in allowed]
    return '\n'.join(lines)


def step_summary(target, roots, cascade, allowed):
    """The job summary: a heading naming the platform, then the findings."""
    text = f'### Build {target.name}\n\n{lint_check.summary(roots, allowed)}'
    if cascade:
        text += f'\n{cascade} line(s) that only follow from the errors above left out.\n'
    return text


def main(argv: Optional[list] = None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('--platform', required=True, choices=sorted(PLATFORMS), help='the platform to build for')
    parser.add_argument('--output', required=True, type=Path, help='where the logs go')
    parser.add_argument(
        '--scheme', action='append', help=f'a scheme to build, repeatable (default: {", ".join(SCHEMES)})'
    )
    parser.add_argument(
        '--derived-data', type=Path,
        help='a build folder to reuse and not clear (default: <output>/derived-data, cleared first)'
    )
    parser.add_argument(
        '--cloned-packages', type=Path,
        help='a directory of package checkouts to reuse (xcodebuild -clonedSourcePackagesDirPath), for a local run'
    )
    arguments = parser.parse_args(argv)
    target = PLATFORMS[arguments.platform]
    output = arguments.output.resolve()

    if not has_sdk(target, installed_sdks()):
        print(f'::error::{target.missing_sdk}')
        return 1

    if arguments.derived_data:
        derived_data = arguments.derived_data.resolve()
    else:
        derived_data = output / 'derived-data'
        shutil.rmtree(derived_data, ignore_errors=True)
    output.mkdir(parents=True, exist_ok=True)

    # Where the build keeps the packages it fetched: their checkouts and binary artifacts.
    packages = arguments.cloned_packages or derived_data / 'SourcePackages'
    found = set()
    for scheme in arguments.scheme or SCHEMES:
        print(f'Building the {scheme} scheme for {target.name}.', flush=True)
        found |= build(target, scheme, output, derived_data, arguments.cloned_packages)

    failing, allowed = lint_check.judged(found, packages, ROOT)
    roots, cascade = split_cascade(failing, local_modules(ROOT))
    print(report(target, roots, cascade, allowed))
    if os.environ.get('GITHUB_ACTIONS') == 'true':
        print('\n'.join(lint_check.annotate(roots)))
    if os.environ.get('GITHUB_STEP_SUMMARY'):
        with open(os.environ['GITHUB_STEP_SUMMARY'], 'a') as stream:
            stream.write(step_summary(target, roots, cascade, allowed))
    return 1 if failing else 0


if __name__ == '__main__':
    sys.exit(main())
