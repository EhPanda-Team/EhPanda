"""The platform gate's SDK check, its build commands and its reading of a build's output."""
import os
from pathlib import Path
import platform
import subprocess
import tempfile
import unittest
from unittest import mock

import bundle_keys
import lint_check
import platform_build_check
import public_api_check
from lint_check import Finding
from platform_build_check import PLATFORMS

ROOT = lint_check.ROOT
MACOS = PLATFORMS['macos']
VISIONOS = PLATFORMS['visionos']
SDKS = '''iOS SDKs:
\tiOS 27.3                      \t-sdk iphoneos27.3

macOS SDKs:
\tmacOS 27.3                    \t-sdk macosx27.3
'''
VISION_SDKS = SDKS + '''
visionOS Simulator SDKs:
\tSimulator - visionOS 27.3     \t-sdk xrsimulator27.3
'''


class SdkTests(unittest.TestCase):
    def test_the_sdk_of_each_platform_is_found_in_the_listing(self):
        self.assertTrue(platform_build_check.has_sdk(MACOS, SDKS))
        self.assertTrue(platform_build_check.has_sdk(VISIONOS, VISION_SDKS))

    def test_a_listing_without_the_sdk_does_not_have_it(self):
        self.assertFalse(platform_build_check.has_sdk(VISIONOS, SDKS))
        self.assertFalse(platform_build_check.has_sdk(MACOS, 'iOS SDKs:\n\tiOS 27.3\t-sdk iphoneos27.3\n'))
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
    """Runs `main` with the build replaced by a canned one that writes the given log and returns the given status, and
    the public API guard and the bundle key check replaced by ones that return `api` and `bundle` (their calls are in
    `self.guard` and `self.bundle`)."""

    def run_main(self, arguments, outcomes, environment=None, api=(), bundle=()):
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
                mock.patch.object(public_api_check, 'run', return_value=list(api)) as self.guard, \
                mock.patch.object(bundle_keys, 'run', return_value=list(bundle)) as self.bundle, \
                mock.patch.dict(os.environ, environment or {}), \
                mock.patch('builtins.print') as printed:
            status = platform_build_check.main([*arguments, '--output', directory])
            logs = sorted(path.name for path in Path(directory).glob('build-*.log'))
            self.directory = Path(directory).resolve()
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

    def test_the_step_summary_of_a_clean_run_says_what_the_platform_gate_checked(self):
        outcomes = {'AppFeature': ('', 0), 'EhPanda': ('', 0)}
        for platform_key, name in (('macos', 'macOS'), ('visionos', 'visionOS')):
            with self.subTest(platform=name), tempfile.TemporaryDirectory() as directory:
                summary = Path(directory) / 'summary.md'
                self.run_main(['--platform', platform_key], outcomes, {'GITHUB_STEP_SUMMARY': str(summary)})
                text = summary.read_text()
            self.assertTrue(text.startswith(
                f'### Build {name}\n\nNo compiler warning or error in repository code for {name}.\n'
            ))
            # Neither gate runs SwiftLint or the app-storage isolation rule, and the guard and the bundle check have a
            # section of their own: the lint gate's sentence about all of them must not lead the summary.
            head = text[:text.index('#### Public API')]
            for lint_gate_claim in ('SwiftLint', 'isolation rule', 'public declaration', 'Info.plist'):
                self.assertNotIn(lint_gate_claim, head)

    def test_the_step_summary_of_a_failing_guard_run_has_no_clean_public_api_sentence_above_the_findings(self):
        finding = public_api_check.ApiFinding('AppTools', 'PlatformImage', 'struct', 'UIImage')
        with tempfile.TemporaryDirectory() as directory:
            summary = Path(directory) / 'summary.md'
            self.run_main(
                ['--platform', 'visionos', '--scheme', 'AppTools'], {'AppTools': ('', 0)},
                {'GITHUB_STEP_SUMMARY': str(summary)}, api=[finding]
            )
            text = summary.read_text()
        self.assertIn('AppTools: PlatformImage (struct) names UIImage', text)
        self.assertNotIn('no public declaration', text.lower())
        self.assertNotIn('no wrong key', text.lower())
        self.assertNotIn('SwiftLint', text)

    def test_the_step_summary_of_a_failing_build_lists_the_findings_and_no_clean_sentence(self):
        log = f'{ROOT}/App/EhPandaApp.swift:3:1: error: broken\n'
        with tempfile.TemporaryDirectory() as directory:
            summary = Path(directory) / 'summary.md'
            self.run_main(
                ['--platform', 'macos', '--scheme', 'EhPanda'], {'EhPanda': (log, 65)},
                {'GITHUB_STEP_SUMMARY': str(summary)}
            )
            text = summary.read_text()
        self.assertIn('2 finding(s): each one fails the gate.', text)  # the error and the failed build
        self.assertIn('App/EhPandaApp.swift:3', text)
        self.assertNotIn('No compiler warning or error', text)

    def test_the_step_summary_keeps_the_allowed_third_party_warnings_after_the_clean_line(self):
        with tempfile.TemporaryDirectory() as directory, tempfile.TemporaryDirectory() as packages:
            summary = Path(directory) / 'summary.md'
            line = f'{Path(packages).resolve()}/checkouts/Kanna/Kanna.swift:12:9: warning: never mutated'
            self.run_main(
                ['--platform', 'macos', '--scheme', 'AppTools', '--cloned-packages', packages],
                {'AppTools': (line + '\n', 0)}, {'GITHUB_STEP_SUMMARY': str(summary)}
            )
            text = summary.read_text()
        self.assertLess(
            text.index('No compiler warning or error in repository code for macOS.'),
            text.index('1 warning(s) inside third-party packages, allowed.')
        )

    def test_annotations_are_printed_under_github_actions_for_the_roots(self):
        log = f'{ROOT}/App/EhPandaApp.swift:3:1: error: broken\n'
        _, _, _, text = self.run_main(
            ['--platform', 'macos', '--scheme', 'EhPanda'], {'EhPanda': (log, 65)}, {'GITHUB_ACTIONS': 'true'}
        )
        self.assertIn('::error file=App/EhPandaApp.swift,line=3,col=1::broken', text)

    def test_the_guard_runs_once_after_the_builds_on_the_products_of_the_run(self):
        outcomes = {'AppFeature': ('', 0), 'EhPanda': ('', 0)}
        status, built, _, text = self.run_main(['--platform', 'macos'], outcomes)
        self.assertEqual((status, built), (0, ['AppFeature', 'EhPanda']))
        self.guard.assert_called_once_with('macos', self.directory / 'derived-data', self.directory, None)
        self.assertIn('No public declaration of a shared module names an AppKit type on macOS.', text)

    def test_the_guard_reads_the_derived_data_and_the_packages_the_gate_was_given(self):
        with tempfile.TemporaryDirectory() as folder, tempfile.TemporaryDirectory() as packages:
            self.run_main(
                ['--platform', 'visionos', '--scheme', 'AppTools', '--derived-data', folder,
                 '--cloned-packages', packages],
                {'AppTools': ('', 0)}
            )
            self.guard.assert_called_once_with(
                'visionos', Path(folder).resolve(), self.directory, Path(packages)
            )

    def test_a_guard_finding_fails_the_run_and_is_printed_after_the_build_report_with_its_declaration(self):
        finding = public_api_check.ApiFinding('AppTools', 'PlatformImage', 'struct', 'UIImage')
        status, _, _, text = self.run_main(
            ['--platform', 'visionos', '--scheme', 'AppTools'], {'AppTools': ('', 0)}, api=[finding]
        )
        self.assertEqual(status, 1)
        self.assertIn('AppTools: PlatformImage (struct) names UIImage', text)
        self.assertIn('1 public declaration(s) of a shared module name a platform type:', text)
        self.assertLess(text.index('No compiler warning or error'), text.index('AppTools: PlatformImage'))
        self.assertNotIn('No public declaration', text)

    def test_a_guard_finding_is_annotated_under_github_actions_and_listed_in_the_step_summary(self):
        finding = public_api_check.ApiFinding('AppTools', 'PlatformImage', 'struct', 'UIImage')
        with tempfile.TemporaryDirectory() as directory:
            summary = Path(directory) / 'summary.md'
            _, _, _, text = self.run_main(
                ['--platform', 'visionos', '--scheme', 'AppTools'], {'AppTools': ('', 0)},
                {'GITHUB_ACTIONS': 'true', 'GITHUB_STEP_SUMMARY': str(summary)}, api=[finding]
            )
            written = summary.read_text()
        self.assertIn('::error::AppTools: PlatformImage (struct) names UIImage', text)
        self.assertIn('#### Public API', written)
        self.assertIn('AppTools: PlatformImage (struct) names UIImage', written)

    def test_a_failed_build_skips_the_guard_and_says_so(self):
        status, _, _, text = self.run_main(
            ['--platform', 'macos', '--scheme', 'AppTools'], {'AppTools': ('', 65)}
        )
        self.assertEqual(status, 1)
        self.guard.assert_not_called()
        self.assertIn('The public API guard did not run: a build failed', text)
        self.assertNotIn('No public declaration', text)

    def test_one_failed_build_among_several_skips_the_guard(self):
        outcomes = {'AppFeature': ('', 65), 'EhPanda': ('', 0)}
        status, built, _, text = self.run_main(['--platform', 'macos'], outcomes)
        self.assertEqual((status, built), (1, ['AppFeature', 'EhPanda']))
        self.guard.assert_not_called()
        self.assertIn('The public API guard did not run', text)

    def test_a_clean_guard_does_not_hide_a_repository_warning(self):
        log = f'{ROOT}/AppPackage/Sources/AppTools/Extensions.swift:9:1: warning: never used\n'
        status, _, _, text = self.run_main(['--platform', 'macos', '--scheme', 'AppTools'], {'AppTools': (log, 0)})
        self.assertEqual(status, 1)
        self.guard.assert_called_once()
        self.assertIn('No public declaration of a shared module names an AppKit type on macOS.', text)

    def test_an_error_inside_the_guard_is_a_finding_and_not_a_traceback(self):
        with tempfile.TemporaryDirectory() as directory, \
                mock.patch.object(public_api_check, 'run', side_effect=OSError('no space')):
            findings = platform_build_check.api_findings('macos', Path(directory), Path(directory))
        self.assertEqual(len(findings), 1)
        self.assertIn("Guard: internal error OSError('no space')", findings[0])

    def test_the_bundle_check_runs_once_after_the_app_builds_on_the_derived_data_of_the_run(self):
        outcomes = {'AppFeature': ('', 0), 'EhPanda': ('', 0)}
        status, _, _, text = self.run_main(['--platform', 'macos'], outcomes)
        self.assertEqual(status, 0)
        self.bundle.assert_called_once_with('macos', self.directory / 'derived-data')
        self.assertIn('The built Info.plist of macOS has the right iOS-only keys.', text)

    def test_the_bundle_check_reads_the_derived_data_the_gate_was_given(self):
        with tempfile.TemporaryDirectory() as folder:
            self.run_main(
                ['--platform', 'visionos', '--scheme', 'EhPanda', '--derived-data', folder], {'EhPanda': ('', 0)}
            )
            self.bundle.assert_called_once_with('visionos', Path(folder).resolve())

    def test_a_bundle_finding_fails_the_run_and_is_printed_after_the_guard_report(self):
        finding = bundle_keys.BundleFinding('macos', 'UIBackgroundModes is present and must not be')
        status, _, _, text = self.run_main(
            ['--platform', 'macos', '--scheme', 'EhPanda'], {'EhPanda': ('', 0)}, bundle=[finding]
        )
        self.assertEqual(status, 1)
        self.assertIn('macOS bundle: UIBackgroundModes is present and must not be', text)
        self.assertIn('1 problem(s) with the keys of the built Info.plist:', text)
        self.assertLess(text.index('No public declaration'), text.index('macOS bundle: UIBackgroundModes'))
        self.assertNotIn('has the right iOS-only keys', text)

    def test_a_bundle_finding_is_annotated_under_github_actions_and_listed_in_the_step_summary(self):
        finding = bundle_keys.BundleFinding('visionos', 'UIFileSharingEnabled is missing')
        with tempfile.TemporaryDirectory() as directory:
            summary = Path(directory) / 'summary.md'
            _, _, _, text = self.run_main(
                ['--platform', 'visionos', '--scheme', 'EhPanda'], {'EhPanda': ('', 0)},
                {'GITHUB_ACTIONS': 'true', 'GITHUB_STEP_SUMMARY': str(summary)}, bundle=[finding]
            )
            written = summary.read_text()
        self.assertIn('::error::visionOS bundle: UIFileSharingEnabled is missing', text)
        self.assertIn('#### Bundle keys', written)
        self.assertIn('visionOS bundle: UIFileSharingEnabled is missing', written)

    def test_a_failed_app_build_skips_the_bundle_check_and_says_so(self):
        status, _, _, text = self.run_main(
            ['--platform', 'macos', '--scheme', 'EhPanda'], {'EhPanda': ('', 65)}
        )
        self.assertEqual(status, 1)
        self.bundle.assert_not_called()
        self.assertIn('The bundle key check did not run: the EhPanda build failed', text)

    def test_a_failed_package_build_does_not_skip_the_bundle_check_of_a_good_app_build(self):
        outcomes = {'AppFeature': ('', 65), 'EhPanda': ('', 0)}
        status, _, _, _ = self.run_main(['--platform', 'macos'], outcomes)
        self.assertEqual(status, 1)
        self.bundle.assert_called_once()

    def test_a_run_without_the_app_scheme_does_not_run_the_bundle_check(self):
        status, _, _, text = self.run_main(['--platform', 'macos', '--scheme', 'AppTools'], {'AppTools': ('', 0)})
        self.assertEqual(status, 0)
        self.bundle.assert_not_called()
        self.assertNotIn('bundle key check', text)

    def test_an_error_inside_the_bundle_check_is_a_finding_and_not_a_traceback(self):
        with tempfile.TemporaryDirectory() as directory, \
                mock.patch.object(bundle_keys, 'run', side_effect=OSError('no space')):
            findings = platform_build_check.bundle_findings('macos', Path(directory))
        self.assertEqual(findings, ["Bundle key check: internal error OSError('no space')"])


class BuildStatusTests(unittest.TestCase):
    def build(self, status):
        def fake_run(command, **options):
            options['stdout'].write('')
            return subprocess.CompletedProcess(command, status)

        with tempfile.TemporaryDirectory() as directory, \
                mock.patch.object(platform_build_check.subprocess, 'run', side_effect=fake_run):
            return platform_build_check.build(MACOS, 'AppTools', Path(directory), Path(directory) / 'dd')

    def test_a_build_says_whether_it_succeeded_beside_its_findings(self):
        self.assertEqual(self.build(0), (set(), True))

    def test_a_failed_build_is_a_finding_and_says_it_did_not_succeed(self):
        found, succeeded = self.build(65)
        self.assertFalse(succeeded)
        self.assertEqual(len(found), 1)
        self.assertIn('failed with status 65', str(next(iter(found))))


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
