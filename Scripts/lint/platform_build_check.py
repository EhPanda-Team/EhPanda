#!/usr/bin/env python3
"""The platform gate: the package and the app build for macOS or the visionOS Simulator with no compiler warning in
this repository's code.

    python3 Scripts/lint/platform_build_check.py --platform macos|visionos --output <directory>

It builds each scheme (default `AppFeature`, which reaches every production module of the package, then `EhPanda`, the
app) in the Debug configuration, unsigned, for `generic/platform=macOS` or `generic/platform=visionOS Simulator`.
Debug matters: the `#if DEBUG` code of the modules is part of the gate, as it is of the iOS lint gate. This is a build
only: no test runs on either platform.

Passing means every build succeeds, the judgment of `lint_check.py` finds nothing, and no public declaration of a
shared module names a UIKit or AppKit type. A compiler warning or error in this repository's code fails, and a warning
inside a package the build fetched is allowed and printed. The same functions judge it (`lint_check.findings` and
`lint_check.judged`), not a second reading of the log.

After the builds, and only when every one of them succeeded, it runs the public API guard (`public_api_check.py`) on the
build products of the run, with the same derived data and output folders: it writes
`<output>/public-api-<platform>.txt`, and each public declaration that names a UIKit type (an AppKit type on macOS) is
printed after the build report, with its module, and fails the run. A failed build skips the guard and says so, because
the products it reads are not all there; the failed build fails the run on its own.

After a successful build of the `EhPanda` scheme it also runs the bundle key check (`bundle_keys.py`) on the built
app: the macOS Info.plist carries none of the four iOS-only keys, the visionOS one carries them with the values of
`App/Info.plist`, and no bundle contains `Info-macOS.plist`. Its findings are printed after the guard's and fail the
run; a failed `EhPanda` build skips it and says so.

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

import bundle_keys
import lint_check
import public_api_check
from lint_check import Finding

ROOT = lint_check.ROOT
PROJECT = lint_check.PROJECT
SCHEMES = ('AppFeature', 'EhPanda')
# The scheme whose build is the app, the one the bundle key check reads.
APP_SCHEME = 'EhPanda'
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
        'The runner image has no macOS SDK (macosx): select an image with Xcode 27.3.'
    ),
    'visionos': Platform(
        'visionOS', 'generic/platform=visionOS Simulator', re.compile(r'-sdk xrsimulator\d'),
        'The runner image has no visionOS Simulator SDK (xrsimulator): select an image with Xcode 27.3\'s visionOS '
        'platform, or download it with `xcodebuild -downloadPlatform visionOS -buildVersion 27.3` as platforms.yml does.'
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
    # team cannot sign the macOS app, and nothing here is signed.
    command += [f'ARCHS={platform.machine()}', 'CODE_SIGNING_ALLOWED=NO']
    return command


def build(target, scheme, output, derived_data, cloned_packages=None):
    """Builds one scheme into `<output>/build-<scheme>.log`. Returns the build's findings and whether it succeeded."""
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
    return found, status == 0


def api_findings(platform_key, derived_data, output, cloned_packages=None):
    """The public API guard on the build products of this run. Returns its findings, as lines. An error inside the
    guard is a finding, never a traceback, as in the guard's own command line."""
    try:
        return [str(item) for item in public_api_check.run(platform_key, derived_data, output, cloned_packages)]
    except Exception as error:  # an internal error is a finding, never a traceback
        return [str(public_api_check.Unreadable('Guard', f'internal error {error!r}'))]


def bundle_findings(platform_key, derived_data):
    """The bundle key check on the built app of this run. Returns its findings, as lines. An error inside the check
    is a finding, never a traceback."""
    try:
        return [str(item) for item in bundle_keys.run(platform_key, derived_data)]
    except Exception as error:  # an internal error is a finding, never a traceback
        return [f'Bundle key check: internal error {error!r}']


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


def clean_line(target):
    """The sentence of a build without a finding. It says only what the build step checked: the guard and the bundle
    check report apart, and SwiftLint and the app-storage isolation rule run in the lint gate, not here."""
    return f'No compiler warning or error in repository code for {target.name}.'


def report(target, roots, cascade, allowed):
    """The text of the run: the roots, the cascade count and the third-party warnings."""
    lines = [str(item) for item in roots]
    if cascade:
        lines.append(
            f'{cascade} line(s) left out that only follow from the errors above (a module of this package that did '
            'not build: unresolved module dependencies, scanning failures, missing module files).'
        )
    lines.append(lint_check.summary(roots).splitlines()[0] if roots else clean_line(target))
    if allowed:
        lines.append(f'{len(allowed)} warning(s) inside third-party packages, allowed:')
        lines += [str(item) for item in allowed]
    return '\n'.join(lines)


def api_report(platform_key, api):
    """The text of the guard's part of the run: its findings, or the line that says it found none. `api` is the list
    of findings, or None when the guard did not run because a build failed."""
    if api is None:
        return 'The public API guard did not run: a build failed, so the build products it reads are not all there.'
    if not api:
        return public_api_check.none_message(platform_key)
    return '\n'.join([f'{len(api)} public declaration(s) of a shared module name a platform type:', *api])


def bundle_report(platform_key, bundle):
    """The text of the bundle key check: its findings, or the line that says it found none. `bundle` is the list of
    findings, or None when the check did not run because the `EhPanda` build failed."""
    if bundle is None:
        return 'The bundle key check did not run: the EhPanda build failed, so there is no built app to read.'
    if not bundle:
        return bundle_keys.none_message(platform_key)
    return '\n'.join([f'{len(bundle)} problem(s) with the keys of the built Info.plist:', *bundle])


def step_summary(target, roots, cascade, allowed, api_text='', bundle_text=''):
    """The job summary: a heading naming the platform, then the findings."""
    text = f'### Build {target.name}\n\n{lint_check.summary(roots, allowed, clean_line(target))}'
    if cascade:
        text += f'\n{cascade} line(s) that only follow from the errors above left out.\n'
    if api_text:
        text += f'\n#### Public API\n\n{api_text}\n'
    if bundle_text:
        text += f'\n#### Bundle keys\n\n{bundle_text}\n'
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
    built = True
    app_built = None
    for scheme in arguments.scheme or SCHEMES:
        print(f'Building the {scheme} scheme for {target.name}.', flush=True)
        scheme_found, succeeded = build(target, scheme, output, derived_data, arguments.cloned_packages)
        found |= scheme_found
        built = built and succeeded
        if scheme == APP_SCHEME:
            app_built = succeeded

    failing, allowed = lint_check.judged(found, packages, ROOT)
    roots, cascade = split_cascade(failing, local_modules(ROOT))
    print(report(target, roots, cascade, allowed))
    if os.environ.get('GITHUB_ACTIONS') == 'true':
        print('\n'.join(lint_check.annotate(roots)))
    api = None
    if built:
        print(f'Checking the public API of the shared modules for {target.name}.', flush=True)
        api = api_findings(arguments.platform, derived_data, output, arguments.cloned_packages)
    api_text = api_report(arguments.platform, api)
    print(api_text)
    if api and os.environ.get('GITHUB_ACTIONS') == 'true':
        print('\n'.join(f'::error::{item}' for item in api))
    bundle, bundle_text = [], ''
    if app_built is not None:
        if app_built:
            print(f'Checking the keys of the built Info.plist for {target.name}.', flush=True)
            bundle = bundle_findings(arguments.platform, derived_data)
        else:
            bundle = None
        bundle_text = bundle_report(arguments.platform, bundle)
        print(bundle_text)
        if bundle and os.environ.get('GITHUB_ACTIONS') == 'true':
            print('\n'.join(f'::error::{item}' for item in bundle))
    if os.environ.get('GITHUB_STEP_SUMMARY'):
        with open(os.environ['GITHUB_STEP_SUMMARY'], 'a') as stream:
            stream.write(step_summary(target, roots, cascade, allowed, api_text, bundle_text))
    return 1 if failing or api or bundle else 0


if __name__ == '__main__':
    sys.exit(main())
