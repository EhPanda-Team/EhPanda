import json
import tempfile
import unittest
from pathlib import Path

import check_repo

REMOTE = '''\t\tAAAAAAAAAAAAAAAAAAAAAAA1 /* XCRemoteSwiftPackageReference "{name}" */ = {{
\t\t\tisa = XCRemoteSwiftPackageReference;
\t\t\trepositoryURL = "{url}";
\t\t}};
'''
LOCAL = '''\t\tAAAAAAAAAAAAAAAAAAAAAAA2 /* XCLocalSwiftPackageReference "{path}" */ = {{
\t\t\tisa = XCLocalSwiftPackageReference;
\t\t\trelativePath = {path};
\t\t}};
'''
PRODUCT = '''\t\tAAAAAAAAAAAAAAAAAAAAAAA3 /* {product} */ = {{
\t\t\tisa = XCSwiftPackageProductDependency;
\t\t\tpackage = AAAAAAAAAAAAAAAAAAAAAAA1 /* XCRemoteSwiftPackageReference "{name}" */;
\t\t\tproductName = "{product}";
\t\t}};
'''
TARGET = '''\t\tAAAAAAAAAAAAAAAAAAAAAAA4 /* {target} */ = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tname = {target};
\t\t\tpackageProductDependencies = (
\t\t\t\tAAAAAAAAAAAAAAAAAAAAAAA3 /* {product} */,
\t\t\t);
\t\t}};
'''
LINT_URL = 'https://github.com/SimplyDanny/SwiftLintPlugins'


class Fixture:
    def __init__(self, test):
        directory = tempfile.TemporaryDirectory()
        test.addCleanup(directory.cleanup)
        self.root = Path(directory.name)

    def write(self, relative, text):
        path = self.root / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding='utf-8')

    def project(self, *objects):
        self.write('Project.xcodeproj/project.pbxproj', '{\n\tobjects = {\n' + ''.join(objects) + '\t};\n}\n')

    def dependencies(self, remote=None, local=frozenset({'AppPackage'})):
        remote = remote if remote is not None else {LINT_URL.lower(): {'plugin:SwiftLintBuildToolPlugin': None}}
        return check_repo.dependency_findings(self.root, 'Project.xcodeproj/project.pbxproj', remote, local)


class DependencyTests(unittest.TestCase):
    def test_the_allowed_plugin_and_local_package_pass(self):
        fixture = Fixture(self)
        fixture.project(
            REMOTE.format(name='SwiftLintPlugins', url=LINT_URL),
            LOCAL.format(path='AppPackage'),
            PRODUCT.format(name='SwiftLintPlugins', product='plugin:SwiftLintBuildToolPlugin'),
        )
        self.assertEqual(fixture.dependencies(), [])

    def test_a_third_party_package_in_the_project_fails(self):
        fixture = Fixture(self)
        fixture.project(REMOTE.format(name='Other', url='https://github.com/example/other.git'))
        self.assertEqual(len(fixture.dependencies()), 1)

    def test_an_unknown_local_package_fails(self):
        fixture = Fixture(self)
        fixture.project(LOCAL.format(path='Elsewhere'))
        self.assertEqual(len(fixture.dependencies()), 1)

    def test_a_product_outside_its_allowed_targets_fails(self):
        fixture = Fixture(self)
        url = 'https://github.com/pointfreeco/swift-snapshot-testing'
        fixture.project(
            REMOTE.format(name='swift-snapshot-testing', url=url),
            PRODUCT.format(name='swift-snapshot-testing', product='SnapshotTesting'),
            TARGET.format(target='App', product='SnapshotTesting'),
        )
        remote = {url: {'SnapshotTesting': {'SnapshotTests'}}}
        self.assertEqual(len(fixture.dependencies(remote)), 1)
        self.assertEqual(fixture.dependencies({url: {'SnapshotTesting': {'App'}}}), [])

    def test_the_repository_project_passes(self):
        self.assertEqual(check_repo.dependency_findings(check_repo.ROOT), [])


class PinTests(unittest.TestCase):
    def pins(self, revision):
        return json.dumps({'pins': [{'identity': 'swiftlintplugins', 'state': {'revision': revision}}]})

    def test_equal_pins_pass_and_different_pins_fail(self):
        fixture = Fixture(self)
        fixture.write('a/Package.resolved', self.pins('1'))
        fixture.write('b/Package.resolved', self.pins('1'))
        files = ('a/Package.resolved', 'b/Package.resolved')
        self.assertEqual(check_repo.pin_findings(fixture.root, files), [])
        fixture.write('b/Package.resolved', self.pins('2'))
        self.assertEqual(len(check_repo.pin_findings(fixture.root, files)), 1)

    def test_a_missing_file_fails(self):
        fixture = Fixture(self)
        self.assertEqual(len(check_repo.pin_findings(fixture.root, ('a/Package.resolved',))), 1)

    def test_the_repository_pins_agree(self):
        self.assertEqual(check_repo.pin_findings(check_repo.ROOT), [])


class TestPlanTests(unittest.TestCase):
    def plan(self, fixture, targets, default=None):
        options = {} if default is None else {'parallelizable': default}
        entries = [{'target': {'name': name}, **({} if flag is None else {'parallelizable': flag})}
                   for name, flag in targets]
        fixture.write('Plans/A.xctestplan', json.dumps({'defaultOptions': options, 'testTargets': entries}))

    def test_every_target_must_run_in_parallel(self):
        fixture = Fixture(self)
        self.plan(fixture, [('A', True)])
        self.assertEqual(check_repo.test_plan_findings(fixture.root, ('Plans/*.xctestplan',)), [])
        self.plan(fixture, [('A', True), ('B', None), ('C', False)])
        self.assertEqual(len(check_repo.test_plan_findings(fixture.root, ('Plans/*.xctestplan',))), 2)

    def test_a_plan_wide_false_fails(self):
        fixture = Fixture(self)
        self.plan(fixture, [('A', True)], default=False)
        self.assertEqual(len(check_repo.test_plan_findings(fixture.root, ('Plans/*.xctestplan',))), 1)

    def test_an_allowed_serial_target_passes(self):
        fixture = Fixture(self)
        self.plan(fixture, [('Capture', False)])
        serial = frozenset({('Plans/A.xctestplan', 'Capture')})
        found = check_repo.test_plan_findings(fixture.root, ('Plans/*.xctestplan',), serial)
        self.assertEqual(found, [])

    def test_no_plan_cannot_pass(self):
        fixture = Fixture(self)
        self.assertEqual(len(check_repo.test_plan_findings(fixture.root, ('Plans/*.xctestplan',))), 1)

    def test_the_repository_plans_pass(self):
        self.assertEqual(check_repo.test_plan_findings(check_repo.ROOT), [])


class SwiftLintConfigTests(unittest.TestCase):
    def test_every_module_inherits_the_root_config(self):
        fixture = Fixture(self)
        fixture.write('Sources/A/.swiftlint.yml', 'parent_config: ../../../.swiftlint.yml\n')
        (fixture.root / 'Sources/B').mkdir(parents=True)
        fixture.write('Sources/C/.swiftlint.yml', 'disabled_rules: []\n')
        found = check_repo.swiftlint_config_findings(fixture.root, ('Sources/*',))
        self.assertEqual([item.split(':')[0] for item in found], ['Sources/B', 'Sources/C'])

    def test_no_module_cannot_pass(self):
        fixture = Fixture(self)
        self.assertEqual(len(check_repo.swiftlint_config_findings(fixture.root, ('Sources/*',))), 1)

    def test_the_repository_modules_pass(self):
        self.assertEqual(check_repo.swiftlint_config_findings(check_repo.ROOT), [])


if __name__ == '__main__':
    unittest.main()
