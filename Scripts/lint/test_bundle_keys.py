"""The bundle key check on built-plist fixtures, and the source plists and project it relies on."""
import contextlib
import io
from pathlib import Path
import plistlib
import re
import tempfile
import unittest

import bundle_keys
import lint_check
from bundle_keys import (
    KEYS,
    MACOS_FORBIDDEN_KEYS,
    MACOS_ONLY_KEYS,
    MACOS_REQUIRED_STRING_KEYS,
    SPARKLE_KEYS,
)

ROOT = lint_check.ROOT
PROJECT_FILE = ROOT / lint_check.PROJECT / 'project.pbxproj'
CONFIGURATIONS = ('ABC3C7642593696E00E0C11B', 'ABC3C7652593696E00E0C11B')
CONDITIONAL = '"INFOPLIST_FILE[sdk=macosx*]" = "App/Info-macOS.plist";'
CONDITIONAL_ENTITLEMENTS = '"CODE_SIGN_ENTITLEMENTS[sdk=macosx*]" = "App/EhPanda-macOS.entitlements";'
BUILT_MACOS_STRING_KEYS = {
    'LSMinimumSystemVersion': '27.0',
    'SUPublicEDKey': '',
}
SOURCE_MACOS_STRING_KEYS = {
    'LSMinimumSystemVersion': '$(MACOSX_DEPLOYMENT_TARGET)',
    'SUPublicEDKey': '$(SPARKLE_PUBLIC_ED_KEY)',
}


def source():
    return bundle_keys.read_plist(ROOT / 'App/Info.plist')


def minus_keys(content, removed=KEYS):
    return {key: value for key, value in content.items() if key not in removed}


def macos_expected():
    return {
        **minus_keys(source(), MACOS_FORBIDDEN_KEYS),
        **MACOS_ONLY_KEYS,
        **BUILT_MACOS_STRING_KEYS,
    }


def source_macos_expected():
    return {
        **minus_keys(source(), MACOS_FORBIDDEN_KEYS),
        **MACOS_ONLY_KEYS,
        **SOURCE_MACOS_STRING_KEYS,
    }


class FixtureCase(unittest.TestCase):
    """A built app in a temporary folder, whose Info.plist is the shared one with changes."""

    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.app = Path(folder.name) / 'EhPanda.app'

    def build(self, platform_key, content):
        path = bundle_keys.info_plist(platform_key, self.app)
        path.parent.mkdir(parents=True)
        path.write_bytes(plistlib.dumps(content))
        return self.app

    def messages(self, platform_key):
        return [item.message for item in bundle_keys.findings(platform_key, self.app)]


class MacOSTests(FixtureCase):
    def test_a_macos_plist_without_the_keys_passes(self):
        self.build('macos', macos_expected())
        self.assertEqual(bundle_keys.findings('macos', self.app), [])

    def test_a_macos_plist_with_any_one_key_fails_naming_it(self):
        for key in MACOS_FORBIDDEN_KEYS:
            with self.subTest(key=key):
                self.setUp()
                self.build('macos', {**macos_expected(), key: source()[key]})
                self.assertEqual(self.messages('macos'), [f'{key} is present and must not be'])

    def test_a_macos_plist_missing_a_macos_only_key_fails(self):
        for key in (*MACOS_ONLY_KEYS, *MACOS_REQUIRED_STRING_KEYS):
            with self.subTest(key=key):
                self.setUp()
                self.build('macos', minus_keys(macos_expected(), (key,)))
                self.assertEqual(self.messages('macos'), [f'{key} is missing'])

    def test_a_macos_plist_with_empty_ls_minimum_system_version_fails(self):
        self.build('macos', {**macos_expected(), 'LSMinimumSystemVersion': ''})
        self.assertEqual(
            self.messages('macos'),
            ["LSMinimumSystemVersion is '' and must be a valid string"],
        )

    def test_the_macos_plist_is_read_from_contents(self):
        self.build('macos', macos_expected())
        self.assertTrue((self.app / 'Contents/Info.plist').is_file())
        self.assertFalse((self.app / 'Info.plist').exists())


class SharedPlatformTests(FixtureCase):
    def test_the_shared_plist_passes_on_ios_and_visionos(self):
        for platform_key in ('ios', 'visionos'):
            with self.subTest(platform=platform_key):
                self.setUp()
                self.build(platform_key, source())
                self.assertEqual(bundle_keys.findings(platform_key, self.app), [])

    def test_visionos_without_a_key_fails_naming_it(self):
        for key in KEYS:
            with self.subTest(key=key):
                self.setUp()
                self.build('visionos', minus_keys(source()) | {k: source()[k] for k in KEYS if k != key})
                self.assertEqual(self.messages('visionos'), [f'{key} is missing'])

    def test_ios_with_another_value_fails_naming_both_values(self):
        self.build('ios', {**source(), 'UIBackgroundModes': ['audio']})
        self.assertEqual(
            self.messages('ios'), ["UIBackgroundModes is ['audio'] and App/Info.plist has ['processing']"]
        )

    def test_ios_with_a_false_flag_fails(self):
        self.build('ios', {**source(), 'UIFileSharingEnabled': False})
        self.assertEqual(
            self.messages('ios'), ['UIFileSharingEnabled is False and App/Info.plist has True']
        )

    def test_a_finding_names_its_platform(self):
        self.build('visionos', minus_keys(source()))
        self.assertEqual(
            [str(item) for item in bundle_keys.findings('visionos', self.app)][0],
            'visionOS bundle: UIFileSharingEnabled is missing'
        )

    def test_sparkle_keys_are_forbidden_on_ios_and_visionos(self):
        for platform_key in ('ios', 'visionos'):
            for key in SPARKLE_KEYS:
                with self.subTest(platform=platform_key, key=key):
                    self.setUp()
                    self.build(platform_key, {**source(), key: 'unexpected'})
                    self.assertEqual(self.messages(platform_key), [f'{key} is present and must not be'])


class BundledCopyTests(FixtureCase):
    def test_a_bundled_copy_of_the_macos_plist_fails_on_every_platform(self):
        for platform_key, content in (
            ('macos', macos_expected()), ('ios', source()), ('visionos', source())
        ):
            with self.subTest(platform=platform_key):
                self.setUp()
                self.build(platform_key, content)
                (self.app / 'Info-macOS.plist').write_bytes(b'')
                self.assertEqual(
                    self.messages(platform_key),
                    ['the bundle contains a copy of Info-macOS.plist (Info-macOS.plist)']
                )

    def test_a_copy_in_a_resource_folder_is_found_too(self):
        self.build('macos', macos_expected())
        resources = self.app / 'Contents/Resources'
        resources.mkdir()
        (resources / 'Info-macOS.plist').write_bytes(b'')
        self.assertEqual(
            self.messages('macos'),
            ['the bundle contains a copy of Info-macOS.plist (Contents/Resources/Info-macOS.plist)']
        )


class UnreadableTests(FixtureCase):
    def test_a_bundle_without_an_info_plist_is_a_finding_never_a_pass(self):
        self.app.mkdir()
        for platform_key in bundle_keys.PLATFORM_KEYS:
            with self.subTest(platform=platform_key):
                found = bundle_keys.findings(platform_key, self.app)
                self.assertEqual(len(found), 1)
                self.assertIn('cannot be read', found[0].message)

    def test_a_plist_that_is_not_a_dictionary_is_a_finding(self):
        path = bundle_keys.info_plist('ios', self.app)
        path.parent.mkdir(parents=True)
        path.write_bytes(plistlib.dumps(['not', 'a', 'dictionary']))
        self.assertEqual(len(bundle_keys.findings('ios', self.app)), 1)
        self.assertIn('is not a dictionary', self.messages('ios')[0])

    def test_a_damaged_plist_is_a_finding(self):
        path = bundle_keys.info_plist('macos', self.app)
        path.parent.mkdir(parents=True)
        path.write_text('not a plist')
        self.assertIn('cannot be read', self.messages('macos')[0])


class DerivedDataTests(unittest.TestCase):
    def test_the_app_is_in_the_products_folder_of_the_platform(self):
        folders = {'ios': 'Debug-iphonesimulator', 'visionos': 'Debug-xrsimulator', 'macos': 'Debug'}
        for platform_key, folder in folders.items():
            with self.subTest(platform=platform_key):
                self.assertEqual(
                    bundle_keys.app_of(platform_key, Path('/dd')), Path(f'/dd/Build/Products/{folder}/EhPanda.app')
                )

    def test_a_derived_data_folder_without_the_app_is_a_finding(self):
        with tempfile.TemporaryDirectory() as directory:
            found = bundle_keys.run('macos', directory)
        self.assertEqual(len(found), 1)
        self.assertIn('there is no built app at', found[0].message)

    def test_run_reads_the_app_of_the_derived_data(self):
        with tempfile.TemporaryDirectory() as directory:
            app = bundle_keys.app_of('macos', directory)
            (app / 'Contents').mkdir(parents=True)
            (app / 'Contents/Info.plist').write_bytes(
                plistlib.dumps({**source(), **MACOS_ONLY_KEYS, **BUILT_MACOS_STRING_KEYS})
            )
            found = bundle_keys.run('macos', directory)
        self.assertEqual(
            [item.message for item in found],
            [f'{key} is present and must not be' for key in MACOS_FORBIDDEN_KEYS]
        )


class CommandLineTests(FixtureCase):
    def run_main(self, arguments):
        output = io.StringIO()
        with contextlib.redirect_stdout(output):
            status = bundle_keys.main(arguments)
        return status, output.getvalue()

    def test_a_good_app_exits_0_and_says_so(self):
        self.build('macos', macos_expected())
        status, text = self.run_main(['--platform', 'macos', '--app', str(self.app)])
        self.assertEqual(status, 0)
        self.assertIn('The built Info.plist of macOS has the right iOS-only keys.', text)

    def test_a_bad_app_exits_1_and_prints_each_finding(self):
        self.build('macos', {**source(), **MACOS_ONLY_KEYS, **BUILT_MACOS_STRING_KEYS})
        status, text = self.run_main(['--platform', 'macos', '--app', str(self.app)])
        self.assertEqual(status, 1)
        for key in MACOS_FORBIDDEN_KEYS:
            self.assertIn(f'macOS bundle: {key} is present and must not be', text)

    def test_a_missing_app_exits_1(self):
        status, text = self.run_main(['--platform', 'ios', '--app', str(self.app)])
        self.assertEqual(status, 1)
        self.assertIn('there is no built app at', text)

    def test_the_derived_data_form_exits_1_without_an_app(self):
        with tempfile.TemporaryDirectory() as directory:
            status, _ = self.run_main(['--platform', 'visionos', '--derived-data', directory])
        self.assertEqual(status, 1)


class SourcePlistTests(unittest.TestCase):
    def test_the_shared_plist_still_has_the_four_keys_with_their_values(self):
        content = source()
        self.assertIs(content['UIFileSharingEnabled'], True)
        self.assertIs(content['LSSupportsOpeningDocumentsInPlace'], True)
        self.assertEqual(content['UIBackgroundModes'], ['processing'])
        self.assertEqual(
            content['NSPhotoLibraryAddUsageDescription'],
            'We need this permission to save images to your photo library.'
        )

    def test_the_macos_plist_is_the_shared_one_minus_exactly_the_forbidden_keys(self):
        macos = bundle_keys.read_plist(ROOT / 'App' / bundle_keys.MACOS_PLIST)
        self.assertEqual(macos, source_macos_expected())
        self.assertTrue(all(key not in macos for key in MACOS_FORBIDDEN_KEYS))
        self.assertEqual(
            len(source()) - len(macos),
            len(MACOS_FORBIDDEN_KEYS) - len(MACOS_ONLY_KEYS) - len(MACOS_REQUIRED_STRING_KEYS)
        )

    def test_the_shared_plist_has_zero_sparkle_keys(self):
        content = source()
        for key in SPARKLE_KEYS:
            self.assertNotIn(key, content)

    def test_the_macos_plist_text_names_none_of_the_keys(self):
        text = (ROOT / 'App' / bundle_keys.MACOS_PLIST).read_text()
        for key in MACOS_FORBIDDEN_KEYS:
            self.assertNotIn(key, text)


class ProjectTests(unittest.TestCase):
    def setUp(self):
        self.project = PROJECT_FILE.read_text()

    def block(self, identifier):
        match = re.search(rf'^\t\t{identifier} /\*[^\n]*\*/ = \{{\n(.*?)^\t\t\}};', self.project, re.S | re.M)
        self.assertIsNotNone(match, identifier)
        return match[1]

    def test_the_conditional_plist_is_set_in_exactly_the_two_ehpanda_configurations(self):
        self.assertEqual(self.project.count('INFOPLIST_FILE[sdk=macosx*]'), 2)
        for identifier in CONFIGURATIONS:
            with self.subTest(configuration=identifier):
                block = self.block(identifier)
                self.assertEqual(block.count(CONDITIONAL), 1)
                self.assertEqual(block.count('INFOPLIST_FILE = App/Info.plist;'), 1)

    def test_the_conditional_entitlements_are_set_in_exactly_the_two_ehpanda_configurations(self):
        self.assertEqual(self.project.count('CODE_SIGN_ENTITLEMENTS[sdk=macosx*]'), 2)
        for identifier in CONFIGURATIONS:
            with self.subTest(configuration=identifier):
                block = self.block(identifier)
                self.assertEqual(block.count(CONDITIONAL_ENTITLEMENTS), 1)
                self.assertEqual(block.count('CODE_SIGN_ENTITLEMENTS = App/EhPanda.entitlements;'), 1)

    def test_the_conditional_plist_is_the_only_macos_plist_setting(self):
        found = re.findall(r'"?INFOPLIST_FILE\[[^\]]*\]"?', self.project)
        self.assertEqual(found, ['"INFOPLIST_FILE[sdk=macosx*]"'] * 2)

    def test_the_macos_plist_is_in_the_exception_set_of_the_app_folder(self):
        block = self.block('A6844C242F780C8700BBF6E5')
        entries = re.search(r'membershipExceptions = \((.*?)\);', block, re.S)[1].split()
        self.assertEqual(sorted(item.rstrip(',') for item in entries), ['Info-macOS.plist', 'Info.plist'])


if __name__ == '__main__':
    unittest.main()
