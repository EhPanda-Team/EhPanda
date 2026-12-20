#!/usr/bin/env python3
"""The public API guard: no public declaration of a shared module names a UIKit type (iOS, visionOS) or an AppKit
type (macOS).

    python3 Scripts/lint/public_api_check.py --platform ios|macos|visionos --derived-data <directory> \
        --output <directory> [--cloned-packages <directory>]

It reads what the build products really export. For every module of `AppPackage/Sources` (the exempt ones below
aside) it extracts the public symbol graph from the products of an `xcodebuild` derived data folder
(`swift-symbolgraph-extract -minimum-access-level public`), so `package`, `internal` and private declarations are not
in it. The platform types are read, not spelled: the guard extracts the SDK's own graphs of the platform framework
(UIKit or AppKit, extension files included) and of SwiftUI, and takes every symbol identifier of the framework plus
the SwiftUI symbols that start with `UI` or `NS` and a capital letter (the representable protocols and their
contexts, the delegate adaptors, the hosting types). Types are compared by their precise identifier, never by
spelling, so a type that is only named like a platform type in another module is not one.

A public or open declaration is a finding when
  (a) it extends a type of the platform framework (a member of an extension of it, or a conformance an extension
      gives it to a protocol of the module itself),
  (b) a type in its declaration, its function signature or its generic constraints is a platform type, or a
      typealias that resolves to one. Aliases are followed across modules (the other module's public graph is
      loaded from the same products on demand) and through chains. A public typealias is the type it names: on iOS
      `PlatformImage` is `UIImage`, so every declaration naming `PlatformImage` names `UIImage` through it,
  (c) it conforms to or inherits from a platform type. A class that inherits a platform class is reported for the
      inheritance alone: the protocols it conforms to by that inheritance are implied.

Each finding is one line, `Module: path (kind) names Type`, with ` through Alias` when an alias led there; `path` is
the symbol's path components joined by dots. The lines are written to `<output>/public-api-<platform>.txt` (always
written, empty when there is no finding) and printed, with `::error::` before each under GitHub Actions.

The guard never passes on a module it could not read. A module with no build product, a failed extraction, a graph
that cannot be parsed, an alias in a module whose graph cannot be loaded, or an SDK graph that cannot be extracted is
a finding of its own, `Module: <reason>`, never a traceback. `EXEMPT_MODULES` names the four modules that are not
judged, each with its reason; a test pins the list.

Not seen: an alias of a C typedef (`c:@T@...` identifiers carry no module name), and a conformance of a platform type
to a protocol of another package module.

The exit status is 1 when anything is found and 0 otherwise.
"""

import argparse
import json
import os
from pathlib import Path
import platform
import re
import subprocess
import sys
from typing import NamedTuple, Optional

import lint_check

ROOT = lint_check.ROOT
INTERNAL_ERRORS = (OSError, RuntimeError, ValueError, subprocess.SubprocessError)
SOURCES = 'AppPackage/Sources'
# The deployment version Package.swift declares for every platform.
DEPLOYMENT = '27.0'
# Not judged, each with its reason. D-19 keeps the two test supports as products that the Xcode test targets link from
# outside the package, so `package` access cannot serve them, and the macOS and visionOS gates never build them.
EXEMPT_MODULES = {
    'CatalogTextSupport': 'D-19: iOS-only test support linked by the Xcode test targets',
    'VisualSnapshotSupport': 'D-19: iOS-only test support linked by the Xcode test targets',
    'TestingSupport': 'test helper, not a product',
    'TestNetworkGuard': 'test helper, not a product'
}
PUBLIC = ('public', 'open')
SWIFTUI_PLATFORM_NAME = re.compile(r'^(UI|NS)[A-Z]')
# The relationships that put a declaration on a platform type, besides the type identifiers of its declaration.
EXTENDS = 'memberOf'
CONFORMS = ('conformsTo', 'inheritsFrom')
# `s:<length><module><name>...`: a Swift identifier that begins with the length of its module's name.
SWIFT_MODULE = re.compile(r'^s:(\d+)(.*)$')
CLANG_MODULE = re.compile(r'^c:@M@([^@]+)@')
GRAPH_SUFFIX = '.symbols.json'


class Platform(NamedTuple):
    """What differs between the platforms of the guard."""
    key: str
    name: str
    products: str
    module_maps: str
    sdk: str
    target: str
    framework: str


def target(system):
    return f'{platform.machine()}-apple-{system}'


PLATFORMS = {
    'ios': Platform(
        'ios', 'iOS', 'Build/Products/Debug-iphonesimulator',
        'Build/Intermediates.noindex/GeneratedModuleMaps-iphonesimulator', 'iphonesimulator',
        target(f'ios{DEPLOYMENT}-simulator'), 'UIKit'
    ),
    'visionos': Platform(
        'visionos', 'visionOS', 'Build/Products/Debug-xrsimulator',
        'Build/Intermediates.noindex/GeneratedModuleMaps-xrsimulator', 'xrsimulator',
        target(f'xros{DEPLOYMENT}-simulator'), 'UIKit'
    ),
    'macos': Platform(
        'macos', 'macOS', 'Build/Products/Debug', 'Build/Intermediates.noindex/GeneratedModuleMaps', 'macosx',
        target(f'macos{DEPLOYMENT}'), 'AppKit'
    )
}


class ApiFinding(NamedTuple):
    """One public declaration that names a platform type."""
    module: str
    path: str
    kind: str
    names: str
    through: Optional[str] = None

    def __str__(self):
        line = f'{self.module}: {self.path} ({self.kind}) names {self.names}'
        return f'{line} through {self.through}' if self.through else line


class Unreadable(NamedTuple):
    """A module or an SDK graph the guard could not read: never a pass."""
    module: str
    reason: str

    def __str__(self):
        return f'{self.module}: {self.reason}'


class Graph:
    """The symbol graphs of one module: its main file and its extension files (`Module@Other`), merged."""

    def __init__(self, files):
        self.symbols = {}
        self.relationships = []
        self.extension_files = {}
        for name, content in files:
            for symbol in content.get('symbols', []):
                self.symbols[symbol['identifier']['precise']] = symbol
                self.extension_files[symbol['identifier']['precise']] = '@' in name
            self.relationships += content.get('relationships', [])

    @classmethod
    def read(cls, directory):
        """The graph of every `*.symbols.json` file in a directory. Raises ValueError for a graph it cannot read."""
        files = []
        for path in sorted(Path(directory).glob(f'*{GRAPH_SUFFIX}')):
            try:
                files.append((path.name.removesuffix(GRAPH_SUFFIX), json.loads(path.read_text())))
            except (OSError, ValueError, UnicodeDecodeError) as error:
                raise ValueError(f'the graph {path.name} cannot be read ({error})') from error
        if not any('@' not in name for name, _ in files):
            raise ValueError('it has no public symbol graph file')
        try:
            return cls(files)
        except (KeyError, TypeError, AttributeError) as error:
            raise ValueError(f'a graph has an unexpected shape ({error!r})') from error


def platform_types(framework_graph, swiftui_graph=None):
    """The platform types by precise identifier: every symbol of the framework, and the SwiftUI symbols that begin
    with `UI` or `NS` and a capital letter. The value is the type's name, as the findings spell it."""
    types = {identifier: '.'.join(symbol['pathComponents']) for identifier, symbol in framework_graph.symbols.items()}
    if swiftui_graph:
        for identifier, symbol in swiftui_graph.symbols.items():
            path = symbol['pathComponents']
            if SWIFTUI_PLATFORM_NAME.match(path[0]):
                types[identifier] = '.'.join(path)
    return types


def identifier_module(identifier):
    """The module a precise identifier belongs to, or None where it does not say (the standard library, imported C
    declarations, typedefs)."""
    match = SWIFT_MODULE.match(identifier)
    if match:
        length = int(match[1])
        return match[2][:length] if length else None
    clang = CLANG_MODULE.match(identifier)
    return clang[1] if clang else None


def is_alias(identifier):
    """Whether a Swift precise identifier mangles a typealias (its last letter is `a`)."""
    return identifier.startswith('s:') and identifier.endswith('a') and identifier_module(identifier) is not None


def type_identifiers(symbol):
    """The precise identifiers of the types a declaration names, with their spelling, in order: the type identifiers
    of its declaration (which hold its function signature too) and its generic constraints."""
    named = []
    for fragment in symbol.get('declarationFragments', []):
        if fragment.get('kind') == 'typeIdentifier' and fragment.get('preciseIdentifier'):
            named.append((fragment['preciseIdentifier'], fragment.get('spelling', '')))
    signature = symbol.get('functionSignature') or {}
    parts = list(signature.get('parameters', [])) + [{'declarationFragments': signature.get('returns', [])}]
    for part in parts:
        for fragment in part.get('declarationFragments', []):
            if fragment.get('kind') == 'typeIdentifier' and fragment.get('preciseIdentifier'):
                named.append((fragment['preciseIdentifier'], fragment.get('spelling', '')))
    for constraint in (symbol.get('swiftGenerics') or {}).get('constraints', []):
        if constraint.get('rhsPrecise'):
            named.append((constraint['rhsPrecise'], constraint.get('rhs', '')))
    return named


class Judge:
    """Judges the public declarations of module graphs against the platform types. `loader(module)` returns the
    graph of another module (or None, or raises ValueError) for the aliases that lead there."""

    def __init__(self, types, loader=lambda _module: None):
        self.types = types
        self.loader = loader
        self.loaded = {}
        self.unreadable = {}

    def graph_of(self, module, own=None):
        if own is not None and own[0] == module:
            return own[1]
        if module not in self.loaded:
            try:
                self.loaded[module] = self.loader(module)
            except ValueError as error:
                self.loaded[module] = None
                self.unreadable[module] = str(error)
        return self.loaded[module]

    def resolve(self, identifier, own, seen=()):
        """The platform type an identifier is or leads to through aliases, as (type name, True when an alias led
        there), or None."""
        if identifier in self.types:
            return self.types[identifier], False
        if identifier in seen or not is_alias(identifier):
            return None
        module = identifier_module(identifier)
        graph = self.graph_of(module, own)
        alias = graph.symbols.get(identifier) if graph else None
        if not alias:
            return None
        for target_identifier, _ in type_identifiers(alias):
            resolved = self.resolve(target_identifier, own, seen + (identifier,))
            if resolved:
                return resolved[0], True
        return None

    def judge(self, module, graph):
        """The findings of one module's public graph, sorted."""
        own = (module, graph)
        found = set()
        for identifier, symbol in graph.symbols.items():
            if symbol.get('accessLevel') not in PUBLIC:
                continue
            path = '.'.join(symbol['pathComponents'])
            kind = symbol['kind']['identifier']
            if self.extends_platform(identifier, graph):
                names = self.extended_name(identifier, graph)
                found.add(ApiFinding(module, path, kind, names))
            for named, spelling in type_identifiers(symbol):
                resolved = self.resolve(named, own)
                if resolved:
                    name, through_alias = resolved
                    found.add(ApiFinding(module, path, kind, name, spelling if through_alias else None))
        found |= self.relationship_findings(module, graph)
        return sorted(found, key=str)

    def extends_platform(self, identifier, graph):
        """(a): the symbol is a member of an extension of a platform type."""
        return any(
            relation['kind'] == EXTENDS and relation['source'] == identifier and relation['target'] in self.types
            for relation in graph.relationships
        )

    def extended_name(self, identifier, graph):
        for relation in graph.relationships:
            if relation['kind'] == EXTENDS and relation['source'] == identifier and relation['target'] in self.types:
                return self.types[relation['target']]
        return ''

    def relationship_findings(self, module, graph):
        """(c) and the conformance half of (a)."""
        found = set()
        inheriting = {
            relation['source'] for relation in graph.relationships
            if relation['kind'] == 'inheritsFrom' and relation['target'] in self.types
        }
        for relation in graph.relationships:
            source, target_identifier = relation['source'], relation['target']
            if relation['kind'] in CONFORMS and target_identifier in self.types:
                symbol = graph.symbols.get(source)
                if not symbol or symbol.get('accessLevel') not in PUBLIC:
                    continue
                if relation['kind'] == 'conformsTo' and source in inheriting:
                    continue
                found.add(ApiFinding(
                    module, '.'.join(symbol['pathComponents']), symbol['kind']['identifier'],
                    self.types[target_identifier]
                ))
            elif relation['kind'] == 'conformsTo' and source in self.types and not graph.symbols.get(source) \
                    and identifier_module(target_identifier) == module:
                # An extension that gives a platform type a conformance to a protocol of this module.
                name = self.types[source]
                found.add(ApiFinding(module, name, 'swift.extension', name))
        return found


def swift_modules(root):
    """The modules the guard judges: every folder of `AppPackage/Sources` except the exempt ones."""
    return sorted(path.name for path in (root / SOURCES).iterdir() if path.is_dir() and path.name not in EXEMPT_MODULES)


def include_folders(cloned_packages):
    """Every `include` folder of the fetched packages (SDWebImage's headers are reached through them)."""
    folders = []
    checkouts = Path(cloned_packages) / 'checkouts'
    if checkouts.is_dir():
        for directory, names, _ in os.walk(checkouts):
            names[:] = [name for name in names if name != '.git']
            if Path(directory).name == 'include':
                folders.append(Path(directory))
                names[:] = []
    return sorted(folders)


def extract_command(module, target_triple, sdk_path, output, search=(), frameworks=(), clang_arguments=()):
    """The `swift-symbolgraph-extract` command for one module."""
    command = [
        'xcrun', 'swift-symbolgraph-extract', '-module-name', module, '-target', target_triple, '-sdk', sdk_path
    ]
    for folder in search:
        command += ['-I', str(folder)]
    for folder in frameworks:
        command += ['-F', str(folder)]
    for argument in clang_arguments:
        command += ['-Xcc', argument]
    return command + ['-minimum-access-level', 'public', '-skip-synthesized-members', '-output-dir', str(output)]


def extract(command, output, module):
    """Runs an extraction into `output`. Returns the reason it failed, or None."""
    output.mkdir(parents=True, exist_ok=True)
    for stale in output.glob(f'*{GRAPH_SUFFIX}'):
        stale.unlink()
    try:
        result = subprocess.run(
            command, cwd=ROOT, env=lint_check.build_environment(os.environ), capture_output=True, text=True,
            check=False
        )
    except OSError as error:
        return f'the symbol graph extraction cannot run ({error})'
    if result.returncode != 0:
        detail = (result.stderr.strip().splitlines() or ['no output'])[-1]
        return f'the symbol graph extraction failed with status {result.returncode} ({detail})'
    if not (output / f'{module}{GRAPH_SUFFIX}').is_file():
        return 'the symbol graph extraction wrote no graph'
    return None


class Products:
    """The build products of one platform: where the extraction finds each module and what to hand the compiler."""

    def __init__(self, target_platform, derived_data, output, cloned_packages=None):
        self.platform = target_platform
        self.derived_data = Path(derived_data)
        self.products = self.derived_data / target_platform.products
        self.output = Path(output) / 'symbol-graphs' / target_platform.key
        self.cloned_packages = Path(cloned_packages) if cloned_packages else self.derived_data / 'SourcePackages'
        self.sdk_path = None
        self.arguments = None

    def sdk(self):
        if self.sdk_path is None:
            result = subprocess.run(
                ['xcrun', '--sdk', self.platform.sdk, '--show-sdk-path'], env=lint_check.build_environment(os.environ),
                capture_output=True, text=True, check=False
            )
            if result.returncode != 0 or not result.stdout.strip():
                raise ValueError(f'the {self.platform.sdk} SDK is not installed')
            self.sdk_path = result.stdout.strip()
        return self.sdk_path

    def clang_arguments(self):
        if self.arguments is None:
            maps = self.derived_data / self.platform.module_maps
            modulemaps = sorted(maps.glob('*.modulemap')) if maps.is_dir() else []
            arguments = [f'-fmodule-map-file={path}' for path in modulemaps]
            arguments += [f'-I{folder}' for folder in include_folders(self.cloned_packages)]
            self.arguments = arguments
        return self.arguments

    def has_product(self, module):
        return any((self.products / name).exists() for name in (
            f'{module}.swiftmodule', f'{module}.framework', f'PackageFrameworks/{module}.framework',
            f'{module}.o', f'{module}.build'
        ))

    def extract_module(self, module):
        """Extracts a module's public graph from the products. Returns the directory, or raises ValueError."""
        if not self.products.is_dir():
            raise ValueError(f'it has no build product: {self.platform.products} is missing from the derived data')
        if not self.has_product(module):
            raise ValueError(f'it has no build product in {self.platform.products}')
        directory = self.output / module
        command = extract_command(
            module, self.platform.target, self.sdk(), directory, search=[self.products],
            frameworks=[self.products, self.products / 'PackageFrameworks'], clang_arguments=self.clang_arguments()
        )
        reason = extract(command, directory, module)
        if reason:
            raise ValueError(reason)
        return directory

    def is_system(self, module):
        """Whether a module is the SDK's own (an alias there is not looked into)."""
        sdk = Path(self.sdk())
        return any(path.exists() for path in (
            sdk / 'System/Library/Frameworks' / f'{module}.framework', sdk / 'usr/lib/swift' / f'{module}.swiftmodule',
            sdk / 'System/Library/SubFrameworks' / f'{module}.framework'
        ))

    def load(self, module):
        """The graph of a module for alias resolution: None for a module of the SDK, a ValueError for one the guard
        should have read and could not."""
        if module == 'Swift' or self.is_system(module):
            return None
        return Graph.read(self.extract_module(module))

    def sdk_types(self):
        """The platform types, from the SDK's own graphs of the platform framework and SwiftUI."""
        graphs = {}
        for framework in (self.platform.framework, 'SwiftUI'):
            directory = self.output / 'sdk' / framework
            command = extract_command(framework, self.platform.target, self.sdk(), directory)
            reason = extract(command, directory, framework)
            if reason:
                raise ValueError(f'{framework}: {reason}')
            graphs[framework] = Graph.read(directory)
        return platform_types(graphs[self.platform.framework], graphs['SwiftUI'])


def run(platform_key, derived_data, output, cloned_packages=None, root=ROOT):
    """Judges every shared module of the platform's build products. Returns the findings, sorted, and writes
    `<output>/public-api-<platform>.txt`."""
    target_platform = PLATFORMS[platform_key]
    output = Path(output)
    output.mkdir(parents=True, exist_ok=True)
    findings = []
    try:
        products = Products(target_platform, derived_data, output, cloned_packages)
        types = products.sdk_types()
    except (ValueError, OSError) as error:
        findings.append(Unreadable('SDK', f'the platform types cannot be read ({error})'))
        return finish(platform_key, output, findings)
    judge = Judge(types, products.load)
    for module in swift_modules(root):
        try:
            graph = Graph.read(products.extract_module(module))
        except ValueError as error:
            findings.append(Unreadable(module, str(error)))
            continue
        judge.loaded[module] = graph
        findings += judge.judge(module, graph)
    for module, reason in sorted(judge.unreadable.items()):
        findings.append(Unreadable(module, f'an alias leads into this module and its graph cannot be read ({reason})'))
    return finish(platform_key, output, findings)


def finish(platform_key, output, findings):
    findings = sorted(set(findings), key=str)
    lines = [str(item) for item in findings]
    (Path(output) / f'public-api-{platform_key}.txt').write_text(''.join(f'{line}\n' for line in lines))
    return findings


def none_message(platform_key):
    target_platform = PLATFORMS[platform_key]
    article = 'an' if target_platform.framework == 'AppKit' else 'a'
    return f'No public declaration of a shared module names {article} {target_platform.framework} type on ' \
        f'{target_platform.name}.'


def main(argv: Optional[list] = None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('--platform', required=True, choices=sorted(PLATFORMS))
    parser.add_argument('--derived-data', required=True, type=Path, help='the xcodebuild derived data folder')
    parser.add_argument('--output', required=True, type=Path, help='where the symbol graphs and the findings go')
    parser.add_argument(
        '--cloned-packages', type=Path, help='the fetched packages (default <derived-data>/SourcePackages)'
    )
    arguments = parser.parse_args(argv)
    try:
        findings = run(arguments.platform, arguments.derived_data.resolve(), arguments.output.resolve(),
                       arguments.cloned_packages.resolve() if arguments.cloned_packages else None)
    except INTERNAL_ERRORS as error:
        findings = [Unreadable('Guard', f'internal error {error!r}')]
        arguments.output.mkdir(parents=True, exist_ok=True)
        (arguments.output / f'public-api-{arguments.platform}.txt').write_text(f'{findings[0]}\n')
    annotate = os.environ.get('GITHUB_ACTIONS') == 'true'
    for item in findings:
        print(f'::error::{item}' if annotate else str(item))
    if not findings:
        print(none_message(arguments.platform))
    return 1 if findings else 0


if __name__ == '__main__':
    sys.exit(main())
