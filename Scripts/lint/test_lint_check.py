"""The lint gate's reading of build and SwiftLint output, and what it covers."""
from contextlib import redirect_stderr, redirect_stdout
import io
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest import mock

import app_storage_isolation
import bundle_keys
import lint_check
import public_api_check
from lint_check import Finding

ROOT = lint_check.ROOT


class FindingsTests(unittest.TestCase):
    def found(self, text):
        return lint_check.ordered(lint_check.findings(text, ROOT))

    def test_a_compiler_warning_is_found_once_though_the_compiler_repeats_it_under_the_source_line(self):
        text = '\n'.join([
            f"{ROOT}/AppPackage/Tests/SomeTests/Some.swift:44:22: warning: 'init(frame:)' was deprecated in iOS 26.0",
            ' 42 |         let controller = UIHostingController(rootView: list)',
            ' 44 |         let window = UIWindow(frame: frame)',
            "    |                      `- warning: 'init(frame:)' was deprecated in iOS 26.0",
            ' 45 |         window.rootViewController = controller'
        ])
        self.assertEqual(self.found(text), [Finding(
            'AppPackage/Tests/SomeTests/Some.swift', 44, 22, 'warning', "'init(frame:)' was deprecated in iOS 26.0"
        )])

    def test_the_same_diagnostic_from_two_builds_is_one_finding(self):
        line = f'{ROOT}/App/EhPandaApp.swift:3:1: warning: unused'
        self.assertEqual(len(self.found(f'{line}\n{line}\n')), 1)

    def test_an_error_and_a_swiftlint_violation_are_found_with_their_severity(self):
        text = '\n'.join([
            f'{ROOT}/App/EhPandaApp.swift:9:5: error: cannot find \'x\' in scope',
            f'{ROOT}/EhPandaUITests/Some.swift:61:9: warning: Control Statement Violation: no parentheses '
            '(control_statement)'
        ])
        self.assertEqual([(item.path, item.severity) for item in self.found(text)], [
            ('App/EhPandaApp.swift', 'error'), ('EhPandaUITests/Some.swift', 'warning')
        ])

    def test_a_diagnostic_without_a_place_is_found_too(self):
        found = self.found('\n'.join([
            'ld: warning: object file was built for newer iOS-simulator version than being linked',
            'error: Build input file cannot be found: /tmp/missing.swift',
            'xcodebuild: error: Scheme EhPanda is not currently configured for the test action.'
        ]))
        self.assertEqual([item.severity for item in found], ['error', 'warning', 'error'])
        self.assertTrue(all(not item.path for item in found))

    def test_a_file_outside_the_repository_keeps_its_whole_path(self):
        found = self.found('/tmp/elsewhere/File.swift:1:1: warning: something')
        self.assertEqual(found[0].path, '/tmp/elsewhere/File.swift')

    def test_what_is_not_a_diagnostic_is_not_found(self):
        text = '\n'.join([
            '** TEST BUILD SUCCEEDED ** [75.043 sec]',
            f'{ROOT}/App/EhPandaApp.swift:3:1: note: add a conformance',
            '2026-11-15 18:29:14.667 xcodebuild[85776:47975195]  DVTAssertions: Warning in Recorder.m:747',
            '--- xcodebuild: WARNING: Using the first of multiple matching destinations:',
            "SwiftCompile normal arm64 Compiling\\ Warnings.swift /path/Warnings.swift (in target 'X')",
            'Error handling is described in ErrorView.swift'
        ])
        self.assertEqual(self.found(text), [])

    def test_located_findings_come_first_in_file_and_line_order(self):
        found = self.found('\n'.join([
            'error: no place',
            f'{ROOT}/B.swift:2:1: warning: second file',
            f'{ROOT}/A.swift:10:1: warning: later line',
            f'{ROOT}/A.swift:2:1: warning: earlier line'
        ]))
        self.assertEqual([str(item) for item in found], [
            'A.swift:2:1: warning: earlier line', 'A.swift:10:1: warning: later line',
            'B.swift:2:1: warning: second file', 'error: no place'
        ])


class ThirdPartyTests(unittest.TestCase):
    PACKAGES = Path('/build/SourcePackages')

    def judged(self, *lines, packages=PACKAGES):
        failing, allowed = lint_check.judged(lint_check.findings('\n'.join(lines), ROOT), packages, ROOT)
        return [str(item) for item in failing], [str(item) for item in allowed]

    def test_a_warning_inside_a_fetched_package_is_allowed(self):
        line = f'{self.PACKAGES}/checkouts/Kanna/Sources/Kanna/Kanna.swift:12:9: warning: never mutated'
        self.assertEqual(self.judged(line), ([], [line]))

    def test_a_warning_a_library_defines_fails_where_this_repository_triggers_it(self):
        # A deprecation a library declares and a diagnostic a library's macro emits point at the file that uses them.
        place = 'AppPackage/Sources/AppFeature/AppFeature.swift'
        deprecation = f"{place}:40:17: warning: 'send(_:animation:)' is deprecated: use 'send(_:)'"
        macro = f"{place}:12:1: warning: '@Reducer' has no effect on this declaration"
        self.assertEqual(self.judged(f'{ROOT}/{deprecation}', f'{ROOT}/{macro}'), ([macro, deprecation], []))

    def test_an_error_inside_a_fetched_package_fails(self):
        line = f'{self.PACKAGES}/checkouts/Kanna/Sources/Kanna/Kanna.swift:12:9: error: cannot find type'
        self.assertEqual(self.judged(line), ([line], []))

    def test_a_warning_without_a_place_is_allowed_only_where_its_line_names_a_fetched_file(self):
        named = f'ld: warning: object file ({self.PACKAGES}/artifacts/lib/libwebp.a) was built for a newer version'
        unnamed = "ld: warning: ignoring duplicate libraries: '-lc++'"
        self.assertEqual(self.judged(named, unnamed), ([unnamed], [named]))

    def test_a_file_beside_the_packages_is_not_third_party(self):
        line = '/build/SourcePackagesOfOurs/Thing.swift:1:1: warning: never mutated'
        self.assertEqual(self.judged(line), ([line], []))

    def test_packages_kept_inside_the_repository_are_third_party_too(self):
        packages = ROOT / '.build' / 'lint' / 'SourcePackages'
        line = f'{packages}/checkouts/Kanna/Sources/Kanna/Kanna.swift:12:9: warning: never mutated'
        failing, allowed = self.judged(line, packages=packages)
        self.assertEqual((failing, len(allowed)), ([], 1))


class ReportTests(unittest.TestCase):
    FINDINGS = [
        Finding('App/A.swift', 3, 7, 'warning', 'a 100% | odd message'),
        Finding('', 0, 0, 'error', 'error: no place')
    ]

    def test_only_a_finding_with_a_place_is_annotated_and_its_text_is_escaped(self):
        self.assertEqual(lint_check.annotate(self.FINDINGS), [
            '::warning file=App/A.swift,line=3,col=7::a 100%25 | odd message'
        ])

    def test_the_summary_counts_the_findings_and_keeps_a_table_cell_whole(self):
        summary = lint_check.summary(self.FINDINGS)
        self.assertTrue(summary.startswith('2 finding(s)'))
        self.assertIn('| `App/A.swift:3` | warning | a 100% &#124; odd message |', summary)

    def test_no_finding_says_so(self):
        self.assertIn('No compiler warning or error', lint_check.summary([]))

    def test_the_lint_gate_keeps_its_own_clean_sentence_and_a_caller_can_give_another(self):
        self.assertEqual(lint_check.summary([]), (
            'No compiler warning or error, no SwiftLint violation in any target of this repository, no break of '
            'the app-storage isolation rule, no hardcoded home path in tracked files, no public declaration of a '
            'shared module that names a UIKit type, and no wrong key in the built Info.plist.\n'
        ))
        self.assertEqual(lint_check.summary([], clean='Nothing found.'), 'Nothing found.\n')
        self.assertNotIn('Nothing found.', lint_check.summary(self.FINDINGS, clean='Nothing found.'))

    def test_the_summary_lists_the_allowed_warnings_apart_from_the_failing_ones(self):
        ours = Finding('App/EhPandaApp.swift', 3, 1, 'warning', 'never mutated')
        theirs = Finding('/build/SourcePackages/checkouts/Kanna/Kanna.swift', 12, 9, 'warning', 'never used')
        text = lint_check.summary([ours], [theirs])
        self.assertIn('1 finding(s): each one fails the gate.', text)
        self.assertIn('1 warning(s) inside third-party packages, allowed.', text)
        self.assertLess(text.index('App/EhPandaApp.swift'), text.index('checkouts/Kanna'))
        self.assertIn('1 warning(s) inside third-party packages, allowed.', lint_check.summary([], [theirs]))


class BuildTests(unittest.TestCase):
    def test_the_build_runs_without_what_xcrun_adds_to_the_environment(self):
        # Started by the system's python3, the build of 2026-11-15 linked every test product of the package with
        # "using sysroot for 'macOS 27.2' but targeting 'arm64-apple-ios27.0.0-simulator'": 23 warnings of the
        # gate's own making.
        sdk = '/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk'
        developer = '/Applications/Xcode.app/Contents/Developer'
        environment = {
            'PATH': '/usr/bin', 'DEVELOPER_DIR': developer,
            'SDKROOT': sdk, 'CPATH': '/usr/local/include', 'LIBRARY_PATH': '/usr/local/lib'
        }
        self.assertEqual(
            lint_check.build_environment(environment), {'PATH': '/usr/bin', 'DEVELOPER_DIR': developer}
        )


class BuildStatusTests(unittest.TestCase):
    def build(self, status):
        def fake_run(command, **options):
            options['stdout'].write('')
            return subprocess.CompletedProcess(command, status)

        with tempfile.TemporaryDirectory() as directory, \
                mock.patch.object(lint_check.subprocess, 'run', side_effect=fake_run):
            return lint_check.build('FeatureTests', Path(directory), 'generic/platform=iOS Simulator', None)

    def test_a_build_says_whether_it_succeeded_beside_its_findings(self):
        self.assertEqual(self.build(0), (set(), True))

    def test_a_failed_build_is_a_finding_and_says_it_did_not_succeed(self):
        found, succeeded = self.build(65)
        self.assertFalse(succeeded)
        self.assertEqual(len(found), 1)
        self.assertIn('failed with status 65', str(next(iter(found))))


class GuardTests(unittest.TestCase):
    """Runs `main` with the builds, SwiftLint and the public API guard replaced, to see how the gate wires the guard."""

    PLANS = ['FeatureTests', 'UITests']

    def run_main(self, builds, api=(), guard_error=None, bundle=(), bundle_error=None, home_paths=()):
        calls = []

        def fake_build(plan, _output, _destination, _cloned_packages):
            calls.append(plan)
            failure = Finding('', 0, 0, 'error', f'The build of the {plan} plan failed with status 65.')
            return (set(), True) if builds[plan] else ({failure}, False)

        with tempfile.TemporaryDirectory() as directory, \
                mock.patch.object(lint_check, 'app_storage_findings', return_value=set()), \
                mock.patch.object(lint_check, 'home_path_findings', return_value=set(home_paths)), \
                mock.patch.object(lint_check, 'scheme_test_plans', return_value=self.PLANS), \
                mock.patch.object(lint_check, 'build', side_effect=fake_build), \
                mock.patch.object(lint_check, 'swiftlint_binary', return_value=Path('/swiftlint')), \
                mock.patch.object(lint_check, 'lint', return_value=set()), \
                mock.patch.object(
                    public_api_check, 'run', return_value=list(api), side_effect=guard_error
                ) as self.guard, \
                mock.patch.object(
                    bundle_keys, 'run', return_value=list(bundle), side_effect=bundle_error
                ) as self.bundle, \
                mock.patch('builtins.print') as printed:
            status = lint_check.main(['--output', directory])
            self.directory = Path(directory).resolve()
        text = '\n'.join(str(call.args[0]) for call in printed.call_args_list if call.args)
        return status, calls, text

    def test_the_guard_runs_once_for_ios_on_the_derived_data_of_the_run_after_the_builds(self):
        status, calls, text = self.run_main({'FeatureTests': True, 'UITests': True})
        self.assertEqual((status, calls), (0, self.PLANS))
        self.guard.assert_called_once_with('ios', self.directory / 'derived-data', self.directory, None)
        self.assertIn('no public declaration of a shared module that names a UIKit type', text)

    def test_the_bundle_check_runs_once_for_ios_on_the_derived_data_of_the_run_after_the_builds(self):
        status, _, text = self.run_main({'FeatureTests': True, 'UITests': True})
        self.assertEqual(status, 0)
        self.bundle.assert_called_once_with('ios', self.directory / 'derived-data')
        self.assertIn('and no wrong key in the built Info.plist', text)

    def test_a_bundle_finding_fails_the_gate_and_is_printed(self):
        finding = bundle_keys.BundleFinding('ios', 'UIBackgroundModes is missing')
        status, _, text = self.run_main({'FeatureTests': True, 'UITests': True}, bundle=[finding])
        self.assertEqual(status, 1)
        self.assertIn('error: iOS bundle: UIBackgroundModes is missing', text)
        self.assertIn('1 finding(s): each one fails the gate.', text)

    def test_a_failed_build_skips_the_bundle_check_and_says_so(self):
        status, _, text = self.run_main({'FeatureTests': True, 'UITests': False})
        self.assertEqual(status, 1)
        self.bundle.assert_not_called()
        self.assertIn('The bundle key check did not run: a build failed', text)

    def test_an_error_inside_the_bundle_check_is_a_finding_and_not_a_traceback(self):
        status, _, text = self.run_main({'FeatureTests': True, 'UITests': True}, bundle_error=OSError('no space'))
        self.assertEqual(status, 1)
        self.assertIn("Bundle key check: internal error OSError('no space')", text)

    def test_a_guard_finding_fails_the_gate_and_is_printed_with_its_declaration(self):
        finding = public_api_check.ApiFinding('AppTools', 'PlatformImage', 'struct', 'UIImage')
        status, _, text = self.run_main({'FeatureTests': True, 'UITests': True}, api=[finding])
        self.assertEqual(status, 1)
        self.assertIn('error: AppTools: PlatformImage (struct) names UIImage', text)
        self.assertIn('1 finding(s): each one fails the gate.', text)

    def test_a_failed_build_skips_the_guard_and_says_so(self):
        status, calls, text = self.run_main({'FeatureTests': True, 'UITests': False})
        self.assertEqual((status, calls), (1, self.PLANS))
        self.assertIn('The build of the UITests plan failed with status 65.', text)
        self.guard.assert_not_called()
        self.assertIn('The public API guard did not run: a build failed', text)

    def test_an_error_inside_the_guard_is_a_finding_and_not_a_traceback(self):
        status, _, text = self.run_main({'FeatureTests': True, 'UITests': True}, guard_error=OSError('no space'))
        self.assertEqual(status, 1)
        self.assertIn("Guard: internal error OSError('no space')", text)

    def test_a_home_path_finding_fails_the_gate(self):
        leak = Finding('README.md', 7, 10, 'error', 'Hardcoded machine-specific home path')
        status, _, text = self.run_main({'FeatureTests': True, 'UITests': True}, home_paths=[leak])
        self.assertEqual(status, 1)
        self.assertIn('README.md:7:10: error: Hardcoded machine-specific home path', text)


class CoverageTests(unittest.TestCase):
    def test_the_plans_are_read_from_the_scheme_in_its_order(self):
        with tempfile.TemporaryDirectory() as directory:
            scheme = Path(directory) / 'Some.xcscheme'
            scheme.write_text('''<?xml version="1.0" encoding="UTF-8"?>
<Scheme><TestAction><TestPlans>
<TestPlanReference reference = "container:AppPackage/Tests/FeatureTests.xctestplan" default = "YES"/>
<TestPlanReference reference = "container:UITests.xctestplan"/>
<TestPlanReference reference = "container:AppPackage/Tests/FeatureTests.xctestplan"/>
</TestPlans></TestAction></Scheme>''')
            self.assertEqual(lint_check.scheme_test_plans(scheme), ['FeatureTests', 'UITests'])

    def test_the_app_scheme_lists_the_plans_that_build_every_test_target(self):
        scheme = ROOT / lint_check.PROJECT / 'xcshareddata' / 'xcschemes' / f'{lint_check.SCHEME}.xcscheme'
        plans = lint_check.scheme_test_plans(scheme)
        # The package's test targets and the app-hosted tests, the live check's target, and the UI tests.
        for plan in ('FeatureTests', 'LiveCheck', 'UITests'):
            self.assertIn(plan, plans)

    def test_a_module_with_swift_files_and_no_configuration_is_reported_and_one_without_swift_files_is_not(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            for module, files in {
                'AppPackage/Sources/Configured': ['.swiftlint.yml', 'A.swift'],
                'AppPackage/Sources/Bare': ['Nested/B.swift'],
                'AppPackage/Sources/ObjectiveC': ['C.m'],
                'AppPackage/Tests/ConfiguredTests': ['.swiftlint.yml', 'D.swift'],
                'EhPandaUITests': ['.swiftlint.yml', 'E.swift']
            }.items():
                for name in files:
                    path = root / module / name
                    path.parent.mkdir(parents=True, exist_ok=True)
                    path.write_text('')
            configured, missing = lint_check.swift_modules(root)
            self.assertEqual([str(path.relative_to(root)) for path in configured], [
                'EhPandaUITests', 'AppPackage/Sources/Configured', 'AppPackage/Tests/ConfiguredTests'
            ])
            self.assertEqual([str(path.relative_to(root)) for path in missing], ['AppPackage/Sources/Bare'])

    def test_every_module_of_this_repository_has_its_configuration(self):
        self.assertEqual(lint_check.swift_modules(ROOT)[1], [])

    def test_every_swift_file_of_this_repository_is_in_a_place_the_gate_lints(self):
        # A new top-level folder of Swift sources has to be added to the gate, or its files are never linted.
        tracked = subprocess.run(
            ['git', 'ls-files', '*.swift'], cwd=ROOT, capture_output=True, text=True, check=True
        ).stdout.splitlines()
        self.assertGreater(len(tracked), 800)
        self.assertEqual([path for path in tracked if not lint_check.is_linted(path)], [])

    def test_a_file_beside_the_modules_or_in_an_unknown_folder_is_not_linted(self):
        self.assertTrue(lint_check.is_linted('AppPackage/Sources/AppModels/Gallery.swift'))
        self.assertTrue(lint_check.is_linted('AppPackage/Package.swift'))
        self.assertTrue(lint_check.is_linted('App/EhPandaApp.swift'))
        self.assertFalse(lint_check.is_linted('AppPackage/Sources/Stray.swift'))
        self.assertFalse(lint_check.is_linted('NewExtension/Entry.swift'))
        self.assertFalse(lint_check.is_linted('AppFoo/Entry.swift'))


class SwiftLintOnlyTests(unittest.TestCase):
    """SwiftLint without a build: what it lints, which binary it takes and when it fails."""

    def repository(self, *files):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        root = Path(temp.name).resolve() / 'checkout'
        for name in files:
            path = root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text('')
        root.mkdir(exist_ok=True)
        return root

    def git(self, root, *arguments):
        isolated = ['-c', 'user.name=t', '-c', 'user.email=t@t', '-c', 'commit.gpgsign=false',
                    '-c', 'core.hooksPath=/dev/null']
        subprocess.run(['git', *isolated, *arguments], cwd=root, check=True, capture_output=True)

    def binary(self, packages, version):
        path = packages / 'artifacts' / 'x' / 'SwiftLintBinary.artifactbundle' / 'macos' / 'swiftlint'
        path.parent.mkdir(parents=True)
        path.write_text(f'#!/bin/sh\necho {version}\n')
        path.chmod(0o755)
        return path

    def linted(self, changed):
        """The directories SwiftLint is run in for `changed`, each with the paths it is given."""
        root = self.repository(*(
            f'{module}/{name}'
            for module in ('AppPackage/Sources/One', 'AppPackage/Tests/OneTests', 'EhPandaUITests')
            for name in ('.swiftlint.yml', 'A.swift')
        ))
        runs = []

        def fake_run(command, **options):
            runs.append((str(Path(options['cwd']).relative_to(root)), command[3:]))
            return subprocess.CompletedProcess(command, 0, '', '')

        with mock.patch.object(lint_check, 'ROOT', root), \
                mock.patch.object(lint_check.subprocess, 'run', side_effect=fake_run):
            self.assertEqual(lint_check.lint(Path('swiftlint'), changed=changed), set())
        return sorted(runs)

    def test_only_the_modules_that_hold_a_change_are_linted(self):
        self.assertEqual(self.linted(['AppPackage/Sources/One/Nested/B.swift']), [('AppPackage/Sources/One', [])])
        self.assertEqual(self.linted(['EhPandaUITests/.swiftlint.yml']), [('EhPandaUITests', [])])
        self.assertEqual(self.linted(['App/EhPandaApp.swift', 'AppPackage/Package.swift']), [
            ('.', ['App', 'AppPackage/Package.swift'])
        ])

    def test_a_change_to_the_root_configuration_or_no_list_of_changes_lints_everything(self):
        everything = [
            ('.', list(lint_check.ROOT_PATHS)), ('AppPackage/Sources/One', []), ('AppPackage/Tests/OneTests', []),
            ('EhPandaUITests', [])
        ]
        self.assertEqual(self.linted(['.swiftlint.yml']), everything)
        self.assertEqual(self.linted(None), everything)

    def test_the_staged_swift_files_and_configurations_are_the_changes(self):
        root = self.repository('Kept.swift', 'Gone.swift', 'Unstaged.swift', 'note.md', 'Module/.swiftlint.yml')
        self.git(root, 'init', '-q')
        self.git(root, 'add', 'Gone.swift')
        self.git(root, 'commit', '-q', '-m', 'a')
        self.git(root, 'rm', '-q', 'Gone.swift')
        self.git(root, 'add', 'Kept.swift', 'note.md', 'Module/.swiftlint.yml')
        self.assertEqual(lint_check.staged_swift_changes(root), ['Kept.swift', 'Module/.swiftlint.yml'])

    def test_a_linked_worktree_without_a_build_takes_the_main_checkouts_binary_of_the_pinned_version(self):
        root = self.repository()
        self.git(root, 'init', '-q')
        self.git(root, 'commit', '-q', '--allow-empty', '-m', 'a')
        worktree = root.parent / 'worktree'
        self.git(root, 'worktree', 'add', '-q', str(worktree))
        home = root.parent / 'home'
        self.assertIsNone(lint_check.local_swiftlint(worktree, home, '2.0'))
        self.binary(worktree / 'AppPackage' / '.build', '1.0')
        xcode = self.binary(
            home / 'Library/Developer/Xcode/DerivedData/EhPanda-abc/SourcePackages', '2.0'
        )
        self.assertEqual(lint_check.local_swiftlint(worktree, home, '2.0'), xcode)
        main = self.binary(root / 'AppPackage' / '.build', '2.0')
        self.assertEqual(lint_check.local_swiftlint(worktree, home, '2.0'), main)

    def test_the_pinned_version_is_read_from_the_package_resolution(self):
        self.assertRegex(lint_check.pinned_swiftlint_version(ROOT), r'^\d+\.\d+\.\d+$')

    def run_only(self, scope, changed=('A.swift',), binary=Path('swiftlint'), found=()):
        out, err = io.StringIO(), io.StringIO()
        with mock.patch.object(lint_check, 'staged_swift_changes', return_value=list(changed)), \
                mock.patch.object(lint_check, 'local_swiftlint', return_value=binary), \
                mock.patch.object(lint_check, 'lint', return_value=set(found)) as lint, \
                redirect_stdout(out), redirect_stderr(err):
            status = lint_check.main(['--swiftlint', scope])
        return status, lint, out.getvalue() + err.getvalue()

    def test_a_violation_of_warning_severity_fails(self):
        finding = Finding('App/A.swift', 19, 36, 'warning', 'Identifier Name Violation')
        status, _, text = self.run_only('staged', found=[finding])
        self.assertEqual(status, 1)
        self.assertIn('App/A.swift:19:36: warning: Identifier Name Violation', text)

    def test_all_lints_everything_and_staged_lints_the_staged_changes(self):
        for scope, changed in (('all', None), ('staged', ['A.swift'])):
            status, lint, _ = self.run_only(scope)
            self.assertEqual((status, lint.call_args.kwargs['changed']), (0, changed))

    def test_without_a_binary_it_says_swiftlint_did_not_run_and_fails(self):
        status, lint, text = self.run_only('staged', binary=None)
        self.assertEqual(status, 1)
        lint.assert_not_called()
        self.assertIn('SwiftLint did not run', text)
        self.assertIn('swift package --package-path AppPackage resolve', text)

    def test_a_commit_without_swift_changes_needs_no_binary(self):
        status, lint, _ = self.run_only('staged', changed=(), binary=None)
        self.assertEqual(status, 0)
        lint.assert_not_called()


class AppStorageIsolationTests(unittest.TestCase):
    def test_each_break_of_the_rule_is_an_error_finding_at_its_place(self):
        breaks = [
            app_storage_isolation.Violation(
                'AppPackage/Tests/SomeTests/Some.swift', 4,
                'The suite Some can reach app storage and has no .isolatedAppStorage trait.'
            ),
            app_storage_isolation.Violation(
                'AppPackage/Package.swift', 0,
                'The test target SomeTests holds suites that need .isolatedAppStorage and does not link TestingSupport.'
            )
        ]
        with mock.patch.object(app_storage_isolation, 'violations', return_value=breaks):
            self.assertEqual(lint_check.app_storage_findings(ROOT), {
                Finding(
                    'AppPackage/Tests/SomeTests/Some.swift', 4, 1, 'error',
                    'The suite Some can reach app storage and has no .isolatedAppStorage trait.'
                ),
                Finding(
                    'AppPackage/Package.swift', 0, 0, 'error',
                    'The test target SomeTests holds suites that need .isolatedAppStorage and does not link '
                    'TestingSupport.'
                )
            })

    def test_a_tree_the_check_cannot_read_is_a_finding(self):
        error = app_storage_isolation.ScopeError('no app-storage keys')
        with mock.patch.object(app_storage_isolation, 'violations', side_effect=error):
            self.assertEqual(lint_check.app_storage_findings(ROOT), {
                Finding(
                    '', 0, 0, 'error', 'The app-storage isolation check could not read the tree: no app-storage keys'
                )
            })

    def test_every_suite_of_this_repository_keeps_the_app_storage_isolation_rule(self):
        self.assertEqual(lint_check.app_storage_findings(ROOT), set())


class HomePathGuardTests(unittest.TestCase):
    def make_repo(self, files, untracked=None):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        repo = Path(temp.name)
        subprocess.run(['git', 'init', '-q'], cwd=repo, check=True)
        for rel_path, content in files.items():
            full = repo / rel_path
            full.parent.mkdir(parents=True, exist_ok=True)
            full.write_text(content, encoding='utf-8')
        if files:
            subprocess.run(['git', 'add'] + list(files.keys()), cwd=repo, check=True)
        for rel_path, content in (untracked or {}).items():
            full = repo / rel_path
            full.parent.mkdir(parents=True, exist_ok=True)
            full.write_text(content, encoding='utf-8')
        return repo

    def test_flags_macos_and_linux_home_paths_across_supported_extensions(self):
        mac_root = 'Users'
        linux_root = 'home'
        repo = self.make_repo({
            'docs/guide.md': f'Run from /{mac_root}/devbox/repo\n',
            'Sources/App.swift': f'let path = "/{mac_root}/devbox/data.json"\n',
            'Scripts/tool.py': f'ROOT = "/{linux_root}/ciuser/work"\n',
            'Scripts/run.sh': f'cd /{linux_root}/builder/app\n',
            'config.yml': f'dir: /{mac_root}/devbox/cache\n',
            'config.yaml': f'url: file:///{mac_root}/devbox/out\n',
            'settings.json': f'{{"path": "/{linux_root}/devbox/settings"}}\n',
        })
        found = lint_check.ordered(lint_check.home_path_findings(repo))
        self.assertEqual([item.path for item in found], [
            'Scripts/run.sh',
            'Scripts/tool.py',
            'Sources/App.swift',
            'config.yaml',
            'config.yml',
            'docs/guide.md',
            'settings.json',
        ])
        self.assertTrue(all(item.severity == 'error' and item.line == 1 for item in found))

    def test_allows_placeholders_relative_paths_urls_lockfiles_and_untracked_files(self):
        mac_root = 'Users'
        linux_root = 'home'
        repo = self.make_repo(
            {
                'docs/guide.md': '\n'.join([
                    f'Example: /{mac_root}/user/project and /{linux_root}/username/repo',
                    f'Redacted: /{mac_root}/_/Library and /{mac_root}/... and /{linux_root}/example/app',
                    f'Placeholder: /{mac_root}/<name>/project and /{mac_root}/runner/work',
                    f'Relative: assets/{linux_root}/0.png',
                    f'URL: https://example.com/{linux_root}/page.html',
                ]) + '\n',
                'package-lock.json': f'{{"path": "/{mac_root}/devbox/repo"}}\n',
                'notes.txt': f'/{mac_root}/devbox/ignored-extension\n',
            },
            untracked={'untracked.md': f'/{mac_root}/devbox/untracked\n'},
        )
        self.assertEqual(lint_check.home_path_findings(repo), set())

    def test_git_failure_is_reported_as_an_error_finding(self):
        with tempfile.TemporaryDirectory() as directory:
            found = lint_check.home_path_findings(Path(directory))
        self.assertEqual(len(found), 1)
        item = next(iter(found))
        self.assertEqual(item.severity, 'error')
        self.assertIn('could not list tracked files', item.message)

    def test_every_tracked_file_of_this_repository_passes_home_path_guard(self):
        self.assertEqual(lint_check.home_path_findings(ROOT), set())


class SwiftLintAntiFootgunConfigTests(unittest.TestCase):
    def config_text(self):
        return (ROOT / '.swiftlint.yml').read_text(encoding='utf-8')

    def test_blanket_disable_command_is_enabled_at_error_severity(self):
        text = self.config_text()
        self.assertNotIn('- blanket_disable_command', text)
        self.assertIn('blanket_disable_command:\n  severity: error', text)

    def test_no_secret_key_literal_rule_is_defined_at_error_severity(self):
        text = self.config_text()
        self.assertIn('  no_secret_key_literal:\n', text)
        self.assertIn('    name: "No Secret Key Literal"\n', text)


if __name__ == '__main__':
    unittest.main()
