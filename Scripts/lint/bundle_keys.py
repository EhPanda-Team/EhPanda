#!/usr/bin/env python3
"""The bundle key check: the built Info.plist of each platform carries the iOS-only keys exactly where they
belong.

    python3 Scripts/lint/bundle_keys.py --platform ios|macos|visionos (--app <EhPanda.app> | --derived-data <directory>)

`UIFileSharingEnabled`, `LSSupportsOpeningDocumentsInPlace`, `UIBackgroundModes` and
`NSPhotoLibraryAddUsageDescription`, along with the eleven iOS/iPadOS-only manifest keys (`IOS_ONLY_KEYS`),
belong outside macOS, which builds from `App/Info-macOS.plist` (the project's `INFOPLIST_FILE[sdk=macosx*]`).
The check reads the Info.plist of a built `EhPanda.app` (`Contents/Info.plist` on macOS, `Info.plist` on the other
two) and reports, one line each:

  - on macOS, any of `MACOS_FORBIDDEN_KEYS` that is present;
  - on iOS and visionOS, a key from `KEYS` that is missing or has another value than in `App/Info.plist`;
  - on every platform, a bundled copy of `Info-macOS.plist`, which the project must never copy into a bundle;
  - a bundle or an Info.plist it cannot read, so an unreadable build never passes.

With `--derived-data` the app is `Build/Products/<products folder>/EhPanda.app`, with the folder names of
`public_api_check.py`. The exit status is 1 when anything is found and 0 otherwise.
"""

import argparse
from pathlib import Path
import plistlib
import sys
from typing import NamedTuple, Optional

import public_api_check

ROOT = public_api_check.ROOT
SOURCE_PLIST = 'App/Info.plist'
MACOS_PLIST = 'Info-macOS.plist'
APP_NAME = 'EhPanda.app'
KEYS = (
    'UIFileSharingEnabled', 'LSSupportsOpeningDocumentsInPlace', 'UIBackgroundModes',
    'NSPhotoLibraryAddUsageDescription'
)
IOS_ONLY_KEYS = (
    'BGTaskSchedulerPermittedIdentifiers',
    'CADisableMinimumFrameDurationOnPhone',
    'CFBundleIcons',
    'CFBundleIcons~ipad',
    'LSRequiresIPhoneOS',
    'UIApplicationSceneManifest',
    'UIApplicationSupportsIndirectInputEvents',
    'UILaunchScreen',
    'UIRequiredDeviceCapabilities',
    'UISupportedInterfaceOrientations',
    'UISupportedInterfaceOrientations~ipad',
)
MACOS_FORBIDDEN_KEYS = KEYS + IOS_ONLY_KEYS
MACOS_ONLY_KEYS = {
    'NSPrefersDisplaySafeAreaCompatibilityMode': False,
    'SUEnableAutomaticChecks': True,
    'SUEnableInstallerLauncherService': True,
    'SUFeedURL': 'https://ehpanda.app/appcast.xml',
}
MACOS_REQUIRED_STRING_KEYS = ('LSMinimumSystemVersion', 'SUPublicEDKey')
SPARKLE_KEYS = (
    'SUEnableAutomaticChecks',
    'SUEnableInstallerLauncherService',
    'SUFeedURL',
    'SUPublicEDKey',
)
PLATFORM_KEYS = ('ios', 'macos', 'visionos')


class BundleFinding(NamedTuple):
    """One thing wrong with the keys of a built bundle."""
    platform: str
    message: str

    def __str__(self):
        return f'{public_api_check.PLATFORMS[self.platform].name} bundle: {self.message}'


def info_plist(platform_key, app):
    """The Info.plist inside a built app."""
    return Path(app) / ('Contents/Info.plist' if platform_key == 'macos' else 'Info.plist')


def read_plist(path):
    """The dictionary of a plist file. Raises ValueError for a file that is missing, unreadable or not a dictionary."""
    try:
        with open(path, 'rb') as stream:
            content = plistlib.load(stream)
    except (OSError, plistlib.InvalidFileException, ValueError) as error:
        raise ValueError(f'{path} cannot be read ({error})') from error
    if not isinstance(content, dict):
        raise ValueError(f'{path} is not a dictionary')
    return content


def findings(platform_key, app, root=ROOT):
    """What is wrong with the keys of the built app of a platform, as findings. Empty when nothing is."""
    found = []
    try:
        built = read_plist(info_plist(platform_key, app))
    except ValueError as error:
        return [BundleFinding(platform_key, str(error))]
    if platform_key == 'macos':
        found += [
            BundleFinding(platform_key, f'{key} is present and must not be')
            for key in MACOS_FORBIDDEN_KEYS if key in built
        ]
        for key, expected in MACOS_ONLY_KEYS.items():
            if key not in built:
                found.append(BundleFinding(platform_key, f'{key} is missing'))
            elif built[key] != expected:
                found.append(BundleFinding(
                    platform_key, f'{key} is {built[key]!r} and must be {expected!r}'
                ))
        for key in MACOS_REQUIRED_STRING_KEYS:
            if key not in built:
                found.append(BundleFinding(platform_key, f'{key} is missing'))
            elif not isinstance(built[key], str) or (key == 'LSMinimumSystemVersion' and not built[key].strip()):
                found.append(BundleFinding(
                    platform_key, f'{key} is {built[key]!r} and must be a valid string'
                ))
    else:
        try:
            source = read_plist(Path(root) / SOURCE_PLIST)
        except ValueError as error:
            return [BundleFinding(platform_key, str(error))]
        found += [
            BundleFinding(platform_key, f'{key} is present and must not be')
            for key in SPARKLE_KEYS if key in built
        ]
        for key in KEYS:
            if key not in built:
                found.append(BundleFinding(platform_key, f'{key} is missing'))
            elif built[key] != source.get(key):
                found.append(BundleFinding(
                    platform_key, f'{key} is {built[key]!r} and {SOURCE_PLIST} has {source.get(key)!r}'
                ))
    for copy in sorted(Path(app).rglob(MACOS_PLIST)):
        found.append(BundleFinding(
            platform_key, f'the bundle contains a copy of {MACOS_PLIST} ({copy.relative_to(app)})'
        ))
    return found


def app_of(platform_key, derived_data):
    """The built app of a platform in a derived data folder."""
    return Path(derived_data) / public_api_check.PLATFORMS[platform_key].products / APP_NAME


def run(platform_key, derived_data, root=ROOT):
    """The findings for the built app of a platform in a derived data folder. A missing app is a finding."""
    app = app_of(platform_key, derived_data)
    if not app.is_dir():
        return [BundleFinding(platform_key, f'there is no built app at {app}')]
    return findings(platform_key, app, root)


def none_message(platform_key):
    return f'The built Info.plist of {public_api_check.PLATFORMS[platform_key].name} has the right iOS-only keys.'


def main(argv: Optional[list] = None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('--platform', required=True, choices=PLATFORM_KEYS)
    where = parser.add_mutually_exclusive_group(required=True)
    where.add_argument('--app', type=Path, help='the built EhPanda.app')
    where.add_argument('--derived-data', type=Path, help='the xcodebuild derived data folder')
    arguments = parser.parse_args(argv)
    if arguments.app:
        found = findings(arguments.platform, arguments.app.resolve()) if arguments.app.is_dir() else [
            BundleFinding(arguments.platform, f'there is no built app at {arguments.app}')
        ]
    else:
        found = run(arguments.platform, arguments.derived_data.resolve())
    for item in found:
        print(item)
    if not found:
        print(none_message(arguments.platform))
    return 1 if found else 0


if __name__ == '__main__':
    sys.exit(main())
