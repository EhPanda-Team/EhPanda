"""The platform gate's SDK check, its build commands and its reading of a build's output."""
import os
from pathlib import Path
import platform
import subprocess
import tempfile
import unittest
from unittest import mock

import lint_check
import platform_build_check
from lint_check import Finding
from platform_build_check import PLATFORMS

ROOT = lint_check.ROOT
MACOS = PLATFORMS['macos']
VISIONOS = PLATFORMS['visionos']
SDKS = '''iOS SDKs:
\tiOS 27.2                      \t-sdk iphoneos27.2

macOS SDKs:
\tmacOS 27.2                    \t-sdk macosx27.2
'''
VISION_SDKS = SDKS + '''
visionOS Simulator SDKs:
\tSimulator - visionOS 27.2     \t-sdk xrsimulator27.2
'''


class SdkTests(unittest.TestCase):
    def test_the_sdk_of_each_platform_is_found_in_the_listing(self):
        self.assertTrue(platform_build_check.has_sdk(MACOS, SDKS))
        self.assertTrue(platform_build_check.has_sdk(VISIONOS, VISION_SDKS))

    def test_a_listing_without_the_sdk_does_not_have_it(self):
        self.assertFalse(platform_build_check.has_sdk(VISIONOS, SDKS))
        self.assertFalse(platform_build_check.has_sdk(MACOS, 'iOS SDKs:\n\tiOS 27.2\t-sdk iphoneos27.2\n'))
        self.assertFalse(platform_build_check.has_sdk(MACOS, ''))

    def test_a_missing_sdk_ends_the_run_with_a_named_error_before_any_build(self):
        with tempfile.TemporaryDirectory() as directory, \
                mock.patch.object(platform_build_check, 'installed_sdks', return_value=SDKS), \
                mock.patch.object(platform_build_check.subprocess, 'run') as run, \
                mock.patch('builtins.print') as printed:
            status = platform_build_check.main(['--platform', 'visionos', '--output', directory])
        self.assertEqual(status, 1)
        run.assert_not_called()
        message = printed.call_args_list[0].args[0]
        self.assertTrue(message.startswith('::error::'))
        self.assertIn('xrsimulator', message)


class CommandTests(unittest.TestCase):
    def command(self, target, scheme='AppFeature', cloned=None):
        return platform_build_check.build_command(target, scheme, Path('/out/derived-data'), cloned)

    def test_the_macos_build_is_a_debug_build_for_the_generic_mac_destination(self):
        self.assertEqual(self.command(MACOS), [
            'xcodebuild', 'build', '-project', 'EhPanda.xcodeproj', '-scheme', 'AppFeature',
            '-configuration', 'Debug', '-destination', 'generic/platform=macOS',
            '-skipMacroValidation', '-skipPackagePluginValidation', '-onlyUsePackageVersionsFromResolvedFile',
            '-IDEBuildingContinueBuildingAfterErrors=YES', '-derivedDataPath', '/out/derived-data',
            f'ARCHS={platform.machine()}', 'CODE_SIGNING_ALLOWED=NO'
        ])

    def test_the_visionos_build_is_for_the_simulator_sdk(self):
        command = self.command(VISIONOS, 'EhPanda')
        self.assertEqual(command[command.index('-destination') + 1], 'generic/platform=visionOS Simulator')
        self.assertEqual(command[command.index('-scheme') + 1], 'EhPanda')
        self.assertIn('CODE_SIGNING_ALLOWED=NO', command)

    def test_a_cloned_packages_folder_is_passed_on_only_when_given(self):
        self.assertNotIn('-clonedSourcePackagesDirPath', self.command(MACOS))
        command = self.command(MACOS, cloned=Path('/packages'))
        self.assertEqual(command[command.index('-clonedSourcePackagesDirPath') + 1], '/packages')


class RunTests(unittest.TestCase):
    """Runs `main` with the build replaced by a canned one that writes the given log and returns the given status."""

    def run_main(self, arguments, outcomes, environment=None):
        built = []

        def fake_run(command, **options):
            scheme = command[command.index('-scheme') + 1]
            built.append(scheme)
            log, status = outcomes[scheme]
            options['stdout'].write(log)
            return subprocess.CompletedProcess(command, status)

        with tempfile.TemporaryDirectory() as directory, \
                mock.patch.object(platform_build_check, 'installed_sdks', return_value=VISION_SDKS), \
                mock.patch.object(platform_build_check.subprocess, 'run', side_effect=fake_run), \
                mock.patch.dict(os.environ, environment or {}), \
                mock.patch('builtins.print') as printed:
            status = platform_build_check.main([*arguments, '--output', directory])
            logs = sorted(path.name for path in Path(directory).glob('build-*.log'))
        text = '\n'.join(str(call.args[0]) for call in printed.call_args_list if call.args)
        return status, built, logs, text

    def test_the_default_schemes_are_built_in_order_and_each_leaves_a_log(self):
        outcomes = {'AppFeature': ('** BUILD SUCCEEDED **\n', 0), 'EhPanda': ('** BUILD SUCCEEDED **\n', 0)}
        status, built, logs, _ = self.run_main(['--platform', 'macos'], outcomes)
        self.assertEqual((status, built), (0, ['AppFeature', 'EhPanda']))
        self.assertEqual(logs, ['build-AppFeature.log', 'build-EhPanda.log'])

    def test_a_repeated_scheme_flag_builds_exactly_those_schemes(self):
        outcomes = {'Resources': ('', 0), 'AppTools': ('', 0)}
        status, built, _, _ = self.run_main(
            ['--platform', 'visionos', '--scheme', 'Resources', '--scheme', 'AppTools'], outcomes
        )
        self.assertEqual((status, built), (0, ['Resources', 'AppTools']))

    def test_a_failed_first_scheme_still_lets_the_second_one_build(self):
        outcomes = {
            'AppFeature': (f'{ROOT}/App/EhPandaApp.swift:3:1: error: broken\n', 65), 'EhPanda': ('', 0)
        }
        status, built, logs, _ = self.run_main(['--platform', 'macos'], outcomes)
        self.assertEqual((status, built), (1, ['AppFeature', 'EhPanda']))
        self.assertEqual(logs, ['build-AppFeature.log', 'build-EhPanda.log'])

    def test_a_repository_warning_fails(self):
        log = f'{ROOT}/AppPackage/Sources/AppTools/Extensions.swift:9:1: warning: never used\n'
        status, _, _, text = self.run_main(['--platform', 'macos', '--scheme', 'AppTools'], {'AppTools': (log, 0)})
        self.assertEqual(status, 1)
        self.assertIn('AppPackage/Sources/AppTools/Extensions.swift:9:1: warning: never used', text)

    def test_a_warning_inside_the_fetched_packages_is_allowed_and_printed(self):
        # The derived data of a run lives in a temporary folder, so the packages are named with `--cloned-packages`.
        with tempfile.TemporaryDirectory() as packages:
            line = f'{Path(packages).resolve()}/checkouts/Kanna/Kanna.swift:12:9: warning: never mutated'
            status, _, _, text = self.run_main(
                ['--platform', 'macos', '--scheme', 'AppTools', '--cloned-packages', packages],
                {'AppTools': (line + '\n', 0)}
            )
        self.assertEqual(status, 0)
        self.assertIn('1 warning(s) inside third-party packages, allowed:', text)
        self.assertIn(line, text)

    def test_a_warning_without_a_file_fails(self):
        log = 'appintentsmetadataprocessor: warning: Metadata extraction skipped\n'
        status, _, _, _ = self.run_main(['--platform', 'macos', '--scheme', 'AppTools'], {'AppTools': (log, 0)})
        self.assertEqual(status, 1)

    def test_a_failed_build_fails_even_when_its_log_shows_nothing(self):
        status, _, _, text = self.run_main(
            ['--platform', 'visionos', '--scheme', 'AppTools'], {'AppTools': ('', 65)}
        )
        self.assertEqual(status, 1)
        self.assertIn('failed with status 65 (build-AppTools.log)', text)

    def test_the_root_errors_print_before_the_cascade_count_and_the_cascade_lines_are_left_out(self):
        base = f'{ROOT}/AppPackage/Sources'
        log = '\n'.join([
            f"{base}/AppTools/Extensions.swift:3:8: error: Unable to resolve module dependency: 'UIKit'",
            f"{base}/DeviceClient/DeviceClient.swift:2:8: error: Unable to resolve module dependency: 'AppTools'",
            f"{base}/HomeFeature/HomeView.swift:2:8: error: Unable to resolve module dependency: 'AppModels'",
            f"{base}/HapticsClient/HapticsClient.swift:9:5: error: cannot find 'UIImpactFeedbackGenerator' in scope"
        ]) + '\n'
        status, _, _, text = self.run_main(['--platform', 'macos', '--scheme', 'AppFeature'], {'AppFeature': (log, 65)})
        self.assertEqual(status, 1)
        self.assertIn("Unable to resolve module dependency: 'UIKit'", text)
        self.assertIn("cannot find 'UIImpactFeedbackGenerator'", text)
        self.assertNotIn("dependency: 'AppTools'", text)
        self.assertNotIn("dependency: 'AppModels'", text)
        self.assertLess(text.index("'UIKit'"), text.index('2 line(s) left out'))
        self.assertLess(text.index("'UIImpactFeedbackGenerator'"), text.index('2 line(s) left out'))

    def test_the_step_summary_names_the_platform(self):
        with tempfile.TemporaryDirectory() as directory:
            summary = Path(directory) / 'summary.md'
            log = f'{ROOT}/App/EhPandaApp.swift:3:1: warning: unused\n'
            self.run_main(
                ['--platform', 'visionos', '--scheme', 'EhPanda'], {'EhPanda': (log, 0)},
                {'GITHUB_STEP_SUMMARY': str(summary)}
            )
            text = summary.read_text()
        self.assertIn('### Build visionOS', text)
        self.assertIn('App/EhPandaApp.swift:3', text)

    def test_annotations_are_printed_under_github_actions_for_the_roots(self):
        log = f'{ROOT}/App/EhPandaApp.swift:3:1: error: broken\n'
        _, _, _, text = self.run_main(
            ['--platform', 'macos', '--scheme', 'EhPanda'], {'EhPanda': (log, 65)}, {'GITHUB_ACTIONS': 'true'}
        )
        self.assertIn('::error file=App/EhPandaApp.swift,line=3,col=1::broken', text)


class CascadeTests(unittest.TestCase):
    MODULES = {'AppTools', 'AppModels'}

    def test_only_an_unresolved_module_of_this_package_is_cascade(self):
        local = Finding('A.swift', 1, 1, 'error', "Unable to resolve module dependency: 'AppTools'")
        system = Finding('A.swift', 1, 1, 'error', "Unable to resolve module dependency: 'UIKit'")
        other = Finding('A.swift', 1, 1, 'error', "cannot find 'AppTools' in scope")
        self.assertEqual(
            [platform_build_check.is_cascade(item, self.MODULES) for item in (local, system, other)],
            [True, False, False]
        )

    def test_the_scanning_failure_and_missing_module_file_lines_of_a_module_that_did_not_build_are_cascade(self):
        scan = Finding(
            '', 0, 0, 'error',
            "error: Clang dependency scanning failure:  (in target 'AppModels' from project 'AppPackage')"
        )
        missing = Finding(
            '', 0, 0, 'error',
            "error: The file \u201cAppModels.swiftmodule\u201d couldn\u2019t be opened because there is no such file. "
            "(in target 'AppModels' from project 'AppPackage')"
        )
        detailed = Finding('', 0, 0, 'error', "error: Clang dependency scanning failure: header 'x.h' not found")
        self.assertEqual(
            [platform_build_check.is_cascade(item, self.MODULES) for item in (scan, missing, detailed)],
            [True, True, False]
        )

    def test_a_warning_is_never_cascade(self):
        warning = Finding('A.swift', 1, 1, 'warning', "Unable to resolve module dependency: 'AppTools'")
        self.assertFalse(platform_build_check.is_cascade(warning, self.MODULES))

    def test_the_modules_are_read_from_the_package_sources(self):
        modules = platform_build_check.local_modules(ROOT)
        self.assertLessEqual({'AppTools', 'AppFeature', 'HapticsClient'}, modules)


if __name__ == '__main__':
    unittest.main()
