"""The public API guard: what it finds on planted graphs and on a compiled probe, its module list and its output."""
import json
from pathlib import Path
import platform
import re
import shutil
import subprocess
import tempfile
import unittest
from unittest import mock

import lint_check
import public_api_check
from public_api_check import ApiFinding, Graph, Judge, PLATFORMS, Unreadable

ROOT = lint_check.ROOT
UIIMAGE = 'c:objc(cs)UIImage'
UIVIEW = 'c:objc(cs)UIView'
UIAPPLICATION = 'c:objc(cs)UIApplication'
REPRESENTABLE = 's:7SwiftUI19UIViewRepresentableP'
KF_ALIAS = 's:10Kingfisher20KFCrossPlatformImagea'
OWN_ALIAS = 's:5Probe13PlatformThinga'


def symbol(kind, path, precise, types=(), access='public', constraints=()):
    """A symbol of a graph file. `types` are the (spelling, precise identifier) the declaration names."""
    fragments = [{'kind': 'keyword', 'spelling': 'func'}, {'kind': 'text', 'spelling': ' '}]
    for spelling, identifier in types:
        fragments.append({'kind': 'typeIdentifier', 'spelling': spelling, 'preciseIdentifier': identifier})
    item = {
        'kind': {'identifier': kind, 'displayName': kind},
        'identifier': {'precise': precise, 'interfaceLanguage': 'swift'},
        'pathComponents': path.split('.') if '(' not in path else _components(path),
        'declarationFragments': fragments,
        'accessLevel': access
    }
    if constraints:
        item['swiftGenerics'] = {'constraints': [
            {'kind': 'superclass', 'lhs': 'T', 'rhs': spelling, 'rhsPrecise': identifier}
            for spelling, identifier in constraints
        ]}
    return item


def _components(path):
    """`Type.method(_:)` split at the dots outside the parentheses."""
    head, _, tail = path.partition('(')
    parts = head.split('.')
    parts[-1] += '(' + tail
    return parts


def relationship(kind, source, target):
    return {'kind': kind, 'source': source, 'target': target, 'targetFallback': target}


def write_graph(directory, name, symbols, relationships=()):
    directory.mkdir(parents=True, exist_ok=True)
    document = {
        'metadata': {}, 'module': {'name': name}, 'symbols': list(symbols), 'relationships': list(relationships)
    }
    (directory / f'{name}.symbols.json').write_text(json.dumps(document))


def framework_graph(directory):
    write_graph(directory, 'UIKit', [
        symbol('swift.class', 'UIImage', UIIMAGE),
        symbol('swift.class', 'UIView', UIVIEW),
        symbol('swift.class', 'UIApplication', UIAPPLICATION)
    ])
    return Graph.read(directory)


def swiftui_graph(directory):
    write_graph(directory, 'SwiftUI', [
        symbol('swift.protocol', 'UIViewRepresentable', REPRESENTABLE),
        symbol('swift.protocol', 'View', 's:7SwiftUI4ViewP'),
        symbol('swift.struct', 'Color', 's:7SwiftUI5ColorV')
    ])
    return Graph.read(directory)


def kingfisher_graph(directory):
    write_graph(directory, 'Kingfisher', [
        symbol('swift.typealias', 'KFCrossPlatformImage', KF_ALIAS, [('UIImage', UIIMAGE)])
    ])
    return Graph.read(directory)


class Fixtures(unittest.TestCase):
    """One platform framework graph, SwiftUI's, a third-party graph with an alias of a platform class, and a module
    `Probe` that plants each form and each neutral form."""

    def setUp(self):
        self.directory = Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.directory, True)
        self.types = public_api_check.platform_types(
            framework_graph(self.directory / 'uikit'), swiftui_graph(self.directory / 'swiftui')
        )
        self.kingfisher = kingfisher_graph(self.directory / 'kingfisher')
        self.found = self.judge_probe()

    def loader(self, module):
        return self.kingfisher if module == 'Kingfisher' else None

    def probe_graph(self):
        directory = self.directory / 'probe'
        write_graph(directory, 'Probe', [
            symbol('swift.func', 'makeImage()', 's:5Probe9makeImageSo7UIImageCyF', [('UIImage', UIIMAGE)]),
            symbol('swift.typealias', 'PlatformThing', OWN_ALIAS, [('UIImage', UIIMAGE)]),
            symbol('swift.struct', 'Rep', 's:5Probe3RepV'),
            symbol('swift.class', 'Sub', 's:5Probe3SubC'),
            symbol('swift.func', 'generic(_:)', 's:5Probe7genericyyxSo6UIViewCRbzlF', [('T', 's:5Probe1T')],
                   constraints=[('UIView', UIVIEW)]),
            symbol('swift.func', 'take(_:)', 's:5Probe4takeyy10Kingfisher20KFCrossPlatformImageaF',
                   [('KFCrossPlatformImage', KF_ALIAS)]),
            symbol('swift.enum', 'Choice', 's:5Probe6ChoiceO'),
            symbol('swift.enum.case', 'Choice.picture(_:)', 's:5Probe6ChoiceO7pictureyA2CmF',
                   [('PlatformThing', OWN_ALIAS)]),
            symbol('swift.property', 'UIImage.pixelSize', 's:So7UIImageC5ProbeE9pixelSizeSivp'),
            # The neutral forms.
            symbol('swift.func', 'neutral(_:)', 's:5Probe7neutralyy', [
                ('CGImage', 'c:@S@CGImage'), ('Data', 's:10Foundation4DataV'), ('URL', 's:10Foundation3URLV'),
                ('NSCoder', 'c:objc(cs)NSCoder'), ('Other', 's:5Other7UIImageV')
            ]),
            symbol('swift.struct', 'Plain', 's:5Probe5PlainV'),
            symbol('swift.class', 'Base', 's:5Probe4BaseC'),
            symbol('swift.func', 'hidden()', 's:5Probe6hiddenyyF', [('UIImage', UIIMAGE)], access='internal'),
            symbol('swift.func', 'viaOther(_:)', 's:5Probe8viaOtheryyF', [('Image', 's:5Other5Imagea')])
        ], [
            relationship('conformsTo', 's:5Probe3RepV', REPRESENTABLE),
            relationship('conformsTo', 's:5Probe3RepV', 's:7SwiftUI4ViewP'),
            relationship('inheritsFrom', 's:5Probe3SubC', UIVIEW),
            relationship('conformsTo', 's:5Probe3SubC', 'c:objc(pl)UIAppearance'),
            relationship('memberOf', 's:So7UIImageC5ProbeE9pixelSizeSivp', UIIMAGE),
            relationship('memberOf', 's:5Probe6ChoiceO7pictureyA2CmF', 's:5Probe6ChoiceO'),
            relationship('conformsTo', 's:5Probe5PlainV', 's:7SwiftUI4ViewP'),
            relationship('inheritsFrom', 's:5Probe4BaseC', 'c:objc(cs)NSObject')
        ])
        return Graph.read(directory)

    def judge_probe(self):
        return Judge(self.types, self.loader).judge('Probe', self.probe_graph())

    def names(self, path):
        return {(item.names, item.through) for item in self.found if item.path == path}


class PlantedFormTests(Fixtures):
    def test_a_public_function_returning_the_platform_class_is_found(self):
        self.assertEqual(self.names('makeImage()'), {('UIImage', None)})

    def test_a_public_typealias_of_a_platform_class_is_found(self):
        self.assertEqual(self.names('PlatformThing'), {('UIImage', None)})

    def test_a_public_extension_member_of_a_platform_class_is_found(self):
        self.assertEqual(self.names('UIImage.pixelSize'), {('UIImage', None)})

    def test_a_public_struct_conforming_to_a_representable_is_found(self):
        self.assertEqual(self.names('Rep'), {('UIViewRepresentable', None)})

    def test_a_public_class_inheriting_a_platform_class_is_found_for_the_inheritance_alone(self):
        self.assertEqual(self.names('Sub'), {('UIView', None)})

    def test_a_public_generic_function_constrained_to_a_platform_class_is_found(self):
        self.assertEqual(self.names('generic(_:)'), {('UIView', None)})

    def test_a_method_taking_the_third_party_alias_is_found_through_the_alias(self):
        self.assertEqual(self.names('take(_:)'), {('UIImage', 'KFCrossPlatformImage')})

    def test_an_enum_case_whose_payload_is_the_modules_own_alias_is_found_through_it(self):
        self.assertEqual(self.names('Choice.picture(_:)'), {('UIImage', 'PlatformThing')})

    def test_every_planted_form_is_found_and_nothing_else(self):
        self.assertEqual(
            {item.path for item in self.found},
            {
                'makeImage()', 'PlatformThing', 'UIImage.pixelSize', 'Rep', 'Sub', 'generic(_:)', 'take(_:)',
                'Choice.picture(_:)'
            }
        )
        self.assertTrue(all(item.module == 'Probe' for item in self.found))

    def test_the_neutral_forms_are_not_found(self):
        for path in ('neutral(_:)', 'Plain', 'Base', 'Choice', 'hidden()', 'viaOther(_:)'):
            self.assertEqual(self.names(path), set(), path)

    def test_a_type_named_like_a_platform_type_in_another_module_is_not_one(self):
        self.assertNotIn('s:5Other7UIImageV', self.types)
        self.assertEqual(self.names('neutral(_:)'), set())

    def test_a_declaration_that_names_two_platform_types_is_one_finding_for_each(self):
        graph = Graph([('Two', {'symbols': [
            symbol('swift.func', 'both()', 's:3Two4bothyyF', [('UIImage', UIIMAGE), ('UIView', UIVIEW)])
        ], 'relationships': []})])
        found = Judge(self.types).judge('Two', graph)
        self.assertEqual({item.names for item in found}, {'UIImage', 'UIView'})

    def test_a_chain_of_aliases_ends_at_the_platform_type_and_names_the_first_alias(self):
        graph = Graph([('Chain', {'symbols': [
            symbol('swift.typealias', 'Inner', 's:5Chain5Innera', [('Outer', 's:5Chain5Outera')]),
            symbol('swift.typealias', 'Outer', 's:5Chain5Outera', [('KFCrossPlatformImage', KF_ALIAS)]),
            symbol('swift.func', 'use(_:)', 's:5Chain3useyyF', [('Inner', 's:5Chain5Innera')])
        ], 'relationships': []})])
        found = Judge(self.types, self.loader).judge('Chain', graph)
        self.assertIn(ApiFinding('Chain', 'use(_:)', 'swift.func', 'UIImage', 'Inner'), found)

    def test_an_alias_that_leads_into_itself_ends_without_a_finding(self):
        graph = Graph([('Loop', {'symbols': [
            symbol('swift.typealias', 'A', 's:4Loop1Aa', [('B', 's:4Loop1Ba')]),
            symbol('swift.typealias', 'B', 's:4Loop1Ba', [('A', 's:4Loop1Aa')]),
            symbol('swift.func', 'use(_:)', 's:4Loop3useyyF', [('A', 's:4Loop1Aa')])
        ], 'relationships': []})])
        self.assertEqual(Judge(self.types).judge('Loop', graph), [])

    def test_a_conformance_an_extension_gives_a_platform_type_to_a_protocol_of_the_module_is_found(self):
        marker = symbol('swift.protocol', 'Marker', 's:5Probe6MarkerP')
        graph = Graph([('Probe', {'symbols': [marker], 'relationships': [
            relationship('conformsTo', UIVIEW, 's:5Probe6MarkerP'), relationship('conformsTo', UIVIEW, 's:s9EscapableP')
        ]})])
        self.assertEqual(
            Judge(self.types).judge('Probe', graph), [ApiFinding('Probe', 'UIView', 'swift.extension', 'UIView')]
        )

    def test_an_alias_in_a_module_that_cannot_be_read_is_reported_by_the_judge(self):
        def failing(_module):
            raise ValueError('it has no public symbol graph file')

        graph = Graph([('Probe', {'symbols': [
            symbol('swift.func', 'take(_:)', 's:5Probe4takeyyF', [('KFCrossPlatformImage', KF_ALIAS)])
        ], 'relationships': []})])
        judge = Judge(self.types, failing)
        self.assertEqual(judge.judge('Probe', graph), [])
        self.assertEqual(list(judge.unreadable), ['Kingfisher'])


class PlatformTypeTests(unittest.TestCase):
    def test_the_platform_types_are_the_frameworks_symbols_and_the_swiftui_ui_and_ns_symbols(self):
        with tempfile.TemporaryDirectory() as directory:
            types = public_api_check.platform_types(
                framework_graph(Path(directory) / 'uikit'), swiftui_graph(Path(directory) / 'swiftui')
            )
        self.assertEqual(types[UIIMAGE], 'UIImage')
        self.assertEqual(types[REPRESENTABLE], 'UIViewRepresentable')
        self.assertNotIn('s:7SwiftUI4ViewP', types)
        self.assertNotIn('s:7SwiftUI5ColorV', types)

    def test_a_directory_without_a_graph_cannot_be_read(self):
        with tempfile.TemporaryDirectory() as directory, self.assertRaises(ValueError):
            Graph.read(directory)

    def test_a_graph_that_is_not_json_cannot_be_read(self):
        with tempfile.TemporaryDirectory() as directory:
            (Path(directory) / 'Broken.symbols.json').write_text('{')
            with self.assertRaises(ValueError):
                Graph.read(directory)

    def test_the_module_of_a_precise_identifier(self):
        self.assertEqual(public_api_check.identifier_module(KF_ALIAS), 'Kingfisher')
        self.assertEqual(public_api_check.identifier_module('c:@M@Probe@objc(cs)V'), 'Probe')
        self.assertIsNone(public_api_check.identifier_module('s:s4Voida'))
        self.assertIsNone(public_api_check.identifier_module('c:objc(cs)UIImage'))


class ModuleListTests(unittest.TestCase):
    def test_exactly_four_modules_are_exempt_each_with_its_reason(self):
        self.assertEqual(
            public_api_check.EXEMPT_MODULES,
            {
                'CatalogTextSupport': 'D-19: iOS-only test support linked by the Xcode test targets',
                'VisualSnapshotSupport': 'D-19: iOS-only test support linked by the Xcode test targets',
                'TestingSupport': 'test helper, not a product',
                'TestNetworkGuard': 'test helper, not a product'
            }
        )

    def test_the_judged_modules_are_every_other_folder_of_the_package_sources(self):
        folders = {path.name for path in (ROOT / 'AppPackage/Sources').iterdir() if path.is_dir()}
        judged = set(public_api_check.swift_modules(ROOT))
        self.assertEqual(judged, folders - set(public_api_check.EXEMPT_MODULES))
        self.assertEqual(len(judged), len(folders) - 4)
        self.assertTrue({'AppTools', 'AppComponents', 'AppFeature'} <= judged)


class PlatformTableTests(unittest.TestCase):
    def test_each_platform_reads_its_own_products_framework_and_target(self):
        ios, visionos, macos = (PLATFORMS[key] for key in ('ios', 'visionos', 'macos'))
        self.assertEqual((ios.products, ios.sdk, ios.framework), ('Build/Products/Debug-iphonesimulator',
                                                                   'iphonesimulator', 'UIKit'))
        self.assertEqual((visionos.products, visionos.sdk, visionos.framework),
                         ('Build/Products/Debug-xrsimulator', 'xrsimulator', 'UIKit'))
        self.assertEqual((macos.products, macos.sdk, macos.framework), ('Build/Products/Debug', 'macosx', 'AppKit'))
        arch = platform.machine()
        self.assertEqual(ios.target, f'{arch}-apple-ios27.0-simulator')
        self.assertEqual(visionos.target, f'{arch}-apple-xros27.0-simulator')
        self.assertEqual(macos.target, f'{arch}-apple-macos27.0')
        self.assertTrue(macos.module_maps.endswith('GeneratedModuleMaps'))
        self.assertTrue(ios.module_maps.endswith('GeneratedModuleMaps-iphonesimulator'))
        self.assertTrue(visionos.module_maps.endswith('GeneratedModuleMaps-xrsimulator'))

    def test_the_deployment_version_is_the_floor_of_every_platform_in_package_swift(self):
        manifest = (ROOT / 'AppPackage' / 'Package.swift').read_text()
        platforms = re.search(r'^    platforms: \[(.*)\],$', manifest, re.MULTILINE)
        self.assertIsNotNone(platforms, 'Package.swift has no one-line `platforms:` list')
        floors = dict(re.findall(r'\.(iOS|macOS|visionOS)\(\.v(\d+(?:_\d+)?)\)', platforms[1]))
        self.assertEqual(sorted(floors), ['iOS', 'macOS', 'visionOS'])
        for system, floor in floors.items():
            version = floor.replace('_', '.') if '_' in floor else f'{floor}.0'
            with self.subTest(platform=system):
                self.assertEqual(public_api_check.DEPLOYMENT, version)

    def test_the_extraction_command_carries_the_recipe(self):
        command = public_api_check.extract_command(
            'AppTools', 'arm64-apple-ios27.0-simulator', '/sdk', Path('/out'), search=[Path('/p')],
            frameworks=[Path('/p'), Path('/p/PackageFrameworks')], clang_arguments=['-fmodule-map-file=/m.modulemap']
        )
        self.assertEqual(command[:3], ['xcrun', 'swift-symbolgraph-extract', '-module-name'])
        for part in ('-minimum-access-level', 'public', '-skip-synthesized-members', '-fmodule-map-file=/m.modulemap'):
            self.assertIn(part, command)
        self.assertEqual(command.count('-F'), 2)


class OutputTests(unittest.TestCase):
    def test_a_finding_line_has_the_form_module_path_kind_names_type(self):
        self.assertEqual(
            str(ApiFinding('AppTools', 'DeviceType.init(idiom:)', 'swift.init', 'UIUserInterfaceIdiom')),
            'AppTools: DeviceType.init(idiom:) (swift.init) names UIUserInterfaceIdiom'
        )
        self.assertEqual(
            str(ApiFinding('AppComponents', 'CornersModifier.modify(_:)', 'swift.method', 'UIImage',
                           'KFCrossPlatformImage')),
            'AppComponents: CornersModifier.modify(_:) (swift.method) names UIImage through KFCrossPlatformImage'
        )

    def test_the_message_when_nothing_is_found_names_the_platform_framework(self):
        self.assertEqual(public_api_check.none_message('ios'),
                         'No public declaration of a shared module names a UIKit type on iOS.')
        self.assertEqual(public_api_check.none_message('visionos'),
                         'No public declaration of a shared module names a UIKit type on visionOS.')
        self.assertEqual(public_api_check.none_message('macos'),
                         'No public declaration of a shared module names an AppKit type on macOS.')

    def test_main_prints_the_lines_and_exits_1_and_the_file_has_them(self):
        found = [ApiFinding('AppTools', 'PlatformImage', 'swift.typealias', 'UIImage')]
        with tempfile.TemporaryDirectory() as directory, \
                mock.patch.object(public_api_check, 'run', return_value=found), \
                mock.patch('builtins.print') as printed, mock.patch.dict('os.environ', {'GITHUB_ACTIONS': 'true'}):
            status = public_api_check.main(['--platform', 'ios', '--derived-data', directory, '--output', directory])
        self.assertEqual(status, 1)
        printed.assert_called_once_with('::error::AppTools: PlatformImage (swift.typealias) names UIImage')

    def test_main_exits_0_and_says_so_when_nothing_is_found(self):
        with tempfile.TemporaryDirectory() as directory, \
                mock.patch.object(public_api_check, 'run', return_value=[]), \
                mock.patch('builtins.print') as printed, mock.patch.dict('os.environ', {'GITHUB_ACTIONS': ''}):
            status = public_api_check.main(['--platform', 'macos', '--derived-data', directory, '--output', directory])
        self.assertEqual(status, 0)
        printed.assert_called_once_with(public_api_check.none_message('macos'))

    def test_an_internal_error_is_a_finding_and_not_a_traceback(self):
        with tempfile.TemporaryDirectory() as directory, \
                mock.patch.object(public_api_check, 'run', side_effect=RuntimeError('boom')), \
                mock.patch('builtins.print') as printed:
            status = public_api_check.main(['--platform', 'ios', '--derived-data', directory, '--output', directory])
            written = (Path(directory) / 'public-api-ios.txt').read_text()
        self.assertEqual(status, 1)
        self.assertIn('internal error', printed.call_args.args[0])
        self.assertIn('internal error', written)


class RunTests(Fixtures):
    """`run` over a package whose modules are fixtures: a module without a graph is a finding, an exempt one is not
    judged, and the finding file is always written."""

    def run_guard(self, root, readable):
        def extract_module(module):
            if module not in readable:
                raise ValueError(f'it has no build product in {PLATFORMS["ios"].products}')
            return readable[module]

        output = self.directory / 'out'
        with mock.patch.object(public_api_check.Products, 'sdk_types', return_value=self.types), \
                mock.patch.object(public_api_check.Products, 'extract_module', side_effect=extract_module), \
                mock.patch.object(public_api_check.Products, 'load', side_effect=self.loader):
            found = public_api_check.run('ios', self.directory / 'dd', output, root=root)
        return found, (output / 'public-api-ios.txt').read_text()

    def package(self, modules):
        root = self.directory / 'root'
        for module in modules:
            (root / 'AppPackage/Sources' / module).mkdir(parents=True)
        return root

    def test_a_module_without_a_graph_is_a_finding_and_an_exempt_module_is_not_judged(self):
        root = self.package(['Probe', 'Missing', 'VisualSnapshotSupport'])
        found, text = self.run_guard(root, {'Probe': self.directory / 'probe'})
        self.assertIn(Unreadable('Missing', 'it has no build product in Build/Products/Debug-iphonesimulator'), found)
        self.assertNotIn('VisualSnapshotSupport', text)
        self.assertIn('Probe: makeImage() (swift.func) names UIImage\n', text)
        self.assertIn('Missing: it has no build product', text)

    def test_the_finding_file_is_written_and_empty_when_every_module_is_clean(self):
        root = self.package(['Plain'])
        write_graph(self.directory / 'plain', 'Plain', [symbol('swift.struct', 'Neutral', 's:5Plain7NeutralV')])
        found, text = self.run_guard(root, {'Plain': self.directory / 'plain'})
        self.assertEqual((found, text), ([], ''))

    def test_an_sdk_that_cannot_be_read_is_a_finding_and_no_module_is_judged(self):
        root = self.package(['Probe'])
        output = self.directory / 'out'
        with mock.patch.object(public_api_check.Products, 'sdk_types', side_effect=ValueError('no sdk')):
            found = public_api_check.run('ios', self.directory / 'dd', output, root=root)
        self.assertEqual(len(found), 1)
        self.assertIsInstance(found[0], Unreadable)
        self.assertEqual((output / 'public-api-ios.txt').read_text(), f'{found[0]}\n')

    def test_an_alias_into_an_unreadable_module_is_a_finding_of_that_module(self):
        def failing(_module):
            raise ValueError('it has no public symbol graph file')

        root = self.package(['Probe'])
        output = self.directory / 'out'
        with mock.patch.object(public_api_check.Products, 'sdk_types', return_value=self.types), \
                mock.patch.object(public_api_check.Products, 'extract_module', return_value=self.directory / 'probe'), \
                mock.patch.object(public_api_check.Products, 'load', side_effect=failing):
            found = public_api_check.run('ios', self.directory / 'dd', output, root=root)
        self.assertEqual([item for item in found if isinstance(item, Unreadable)][0].module, 'Kingfisher')


@unittest.skipUnless(shutil.which('xcrun'), 'xcrun is not installed')
class CompiledProbeTests(unittest.TestCase):
    """A real module compiled for the iOS Simulator, its graph extracted by the tool, the types read from the SDK."""

    @classmethod
    def setUpClass(cls):
        cls.directory = Path(tempfile.mkdtemp())
        sources = cls.directory / 'Probe.swift'
        sources.write_text(
            'public import UIKit\npublic func planted() -> UIImage { UIImage() }\npublic struct Neutral {}\n'
        )
        target = PLATFORMS['ios']
        cls.products = public_api_check.Products(target, cls.directory / 'dd', cls.directory / 'out')
        compiled = subprocess.run(
            ['xcrun', '--sdk', 'iphonesimulator', 'swiftc', '-emit-module', '-parse-as-library',
             '-module-name', 'Probe', '-target', target.target, str(sources),
             '-o', str(cls.directory / 'Probe.swiftmodule')],
            capture_output=True, text=True, check=False, cwd=cls.directory
        )
        assert compiled.returncode == 0, compiled.stderr
        cls.types = cls.products.sdk_types()

    @classmethod
    def tearDownClass(cls):
        shutil.rmtree(cls.directory, ignore_errors=True)

    def test_the_planted_function_is_the_only_finding_of_the_compiled_module(self):
        target = PLATFORMS['ios']
        directory = self.directory / 'graph'
        command = public_api_check.extract_command(
            'Probe', target.target, self.products.sdk(), directory, search=[self.directory]
        )
        self.assertIsNone(public_api_check.extract(command, directory, 'Probe'))
        found = Judge(self.types).judge('Probe', Graph.read(directory))
        self.assertEqual(found, [ApiFinding('Probe', 'planted()', 'swift.func', 'UIImage')])

    def test_the_sdk_graphs_name_the_platform_types_and_the_swiftui_representables(self):
        self.assertEqual(self.types[UIIMAGE], 'UIImage')
        self.assertEqual(self.types[REPRESENTABLE], 'UIViewRepresentable')
        self.assertIn('UIUserInterfaceIdiom', self.types.values())

    def test_a_module_that_was_never_built_cannot_be_extracted(self):
        with self.assertRaises(ValueError):
            self.products.extract_module('NeverBuilt')


if __name__ == '__main__':
    unittest.main()
