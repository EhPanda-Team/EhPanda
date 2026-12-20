#!/usr/bin/env python3
import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PROJECT = 'EhPanda.xcodeproj/project.pbxproj'
RESOLVED_FILES = (
    'AppPackage/Package.resolved',
    'EhPanda.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved',
)
PINNED_IDENTITY = 'swiftlintplugins'
ALLOWED_REMOTE_PACKAGES = {
    'https://github.com/simplydanny/swiftlintplugins': {'plugin:SwiftLintBuildToolPlugin': None},
}
ALLOWED_LOCAL_PACKAGES = frozenset({'AppPackage'})
TEST_PLAN_GLOBS = ('*.xctestplan', 'AppPackage/Tests/*.xctestplan')
SERIAL_TEST_TARGETS = frozenset()
MODULE_GLOBS = ('AppPackage/Sources/*', 'AppPackage/Tests/*')
PARENT_CONFIG = 'parent_config: ../../../.swiftlint.yml'

OBJECT = re.compile(r'^\t\t(?P<id>[0-9A-Fa-f]{24}) /\* .*? \*/ = \{\n(?P<body>.*?)^\t\t\};', re.M | re.S)
FIELD = re.compile(r'^\t\t\t(?P<key>\w+) = (?P<value>"(?:[^"\\]|\\.)*"|[^;\n(]+|\((?P<list>.*?)\));', re.M | re.S)
LIST_ID = re.compile(r'([0-9A-Fa-f]{24})')


def normalized_url(url):
    url = url.strip().lower().rstrip('/')
    return url[:-4] if url.endswith('.git') else url


def pbx_objects(text):
    objects = {}
    for match in OBJECT.finditer(text):
        fields = {}
        for field in FIELD.finditer(match.group('body')):
            if field.group('list') is not None:
                fields[field.group('key')] = LIST_ID.findall(field.group('list'))
            else:
                value = field.group('value').strip()
                reference = LIST_ID.match(value)
                fields[field.group('key')] = reference.group(1) if reference else value.strip('"')
        objects[match.group('id')] = fields
    return objects


def dependency_findings(root, project=PROJECT, remote=None, local=None):
    remote = ALLOWED_REMOTE_PACKAGES if remote is None else remote
    local = ALLOWED_LOCAL_PACKAGES if local is None else local
    path = root / project
    if not path.is_file():
        return [f'{project}: the Xcode project is missing, so its package dependencies cannot be checked']
    objects = pbx_objects(path.read_text(encoding='utf-8'))
    findings = []
    references = {}
    for identifier, fields in objects.items():
        kind = fields.get('isa')
        if kind == 'XCRemoteSwiftPackageReference':
            url = normalized_url(fields.get('repositoryURL', ''))
            references[identifier] = url
            if url not in remote:
                findings.append(
                    f'{project}: remote package {fields.get("repositoryURL")} is not on the Xcode dependency '
                    'allowlist; declare third-party packages in AppPackage/Package.swift'
                )
        elif kind == 'XCLocalSwiftPackageReference' and fields.get('relativePath') not in local:
            findings.append(f'{project}: local package {fields.get("relativePath")} is not on the allowlist')
    linked = {}
    for fields in objects.values():
        if fields.get('isa') in ('PBXNativeTarget', 'PBXAggregateTarget'):
            for product in fields.get('packageProductDependencies', []):
                linked.setdefault(product, set()).add(fields.get('name', '?'))
    for identifier, fields in objects.items():
        if fields.get('isa') != 'XCSwiftPackageProductDependency':
            continue
        url = references.get(fields.get('package', ''))
        if url is None or url not in remote:
            continue
        product = fields.get('productName', '')
        allowed = remote[url]
        if product not in allowed:
            findings.append(f'{project}: product {product} of {url} is not on the Xcode dependency allowlist')
            continue
        targets = allowed[product]
        if targets is None:
            continue
        for target in sorted(linked.get(identifier, set()) - set(targets)):
            findings.append(f'{project}: target {target} links {product}, which only {sorted(targets)} may link')
    return findings


def pin_findings(root, files=RESOLVED_FILES, identity=PINNED_IDENTITY):
    findings = []
    revisions = {}
    for relative in files:
        path = root / relative
        try:
            pins = json.loads(path.read_text(encoding='utf-8')).get('pins', [])
        except (OSError, ValueError) as error:
            findings.append(f'{relative}: cannot be read: {error}')
            continue
        matches = [pin for pin in pins if str(pin.get('identity', '')).lower() == identity]
        revision = matches[0].get('state', {}).get('revision') if len(matches) == 1 else None
        if not revision:
            findings.append(f'{relative}: must pin {identity} exactly once with a revision')
            continue
        revisions[relative] = revision
    if len(set(revisions.values())) > 1:
        detail = ', '.join(f'{name}={revision}' for name, revision in sorted(revisions.items()))
        findings.append(f'{identity} pins differ across Package.resolved files: {detail}')
    return findings


def test_plan_findings(root, globs=TEST_PLAN_GLOBS, serial=SERIAL_TEST_TARGETS):
    findings = []
    plans = sorted({path for pattern in globs for path in root.glob(pattern)})
    if not plans:
        return [f'no test plan matches {", ".join(globs)}']
    for path in plans:
        relative = path.relative_to(root).as_posix()
        try:
            plan = json.loads(path.read_text(encoding='utf-8'))
        except (OSError, ValueError) as error:
            findings.append(f'{relative}: cannot be read: {error}')
            continue
        configurations = plan.get('configurations', [])
        options = [plan.get('defaultOptions', {})] + [item.get('options', {}) for item in configurations]
        if any(option.get('parallelizable') is False for option in options):
            findings.append(f'{relative}: a plan-wide parallelizable false serializes every target')
        for entry in plan.get('testTargets', []):
            name = entry.get('target', {}).get('name', '?')
            if (relative, name) in serial:
                continue
            if entry.get('parallelizable') is not True:
                findings.append(f'{relative}: target {name} must set parallelizable to true')
    return findings


def swiftlint_config_findings(root, globs=MODULE_GLOBS, parent=PARENT_CONFIG):
    findings = []
    modules = sorted({path for pattern in globs for path in root.glob(pattern) if path.is_dir()})
    if not modules:
        return [f'no module matches {", ".join(globs)}']
    for module in modules:
        relative = module.relative_to(root).as_posix()
        config = module / '.swiftlint.yml'
        lines = config.read_text(encoding='utf-8').splitlines() if config.is_file() else []
        if parent not in lines:
            findings.append(f'{relative}: needs a .swiftlint.yml with `{parent}`')
    return findings


def findings(root):
    return (dependency_findings(root) + pin_findings(root) + test_plan_findings(root)
            + swiftlint_config_findings(root))


def main(argv=None):
    parser = argparse.ArgumentParser(
        description='Check the Xcode dependency allowlist, pin parity, test plans and module SwiftLint configs.')
    parser.add_argument('--root', type=Path, default=ROOT)
    arguments = parser.parse_args(argv)
    found = findings(arguments.root.resolve())
    for item in found:
        print(f'error: {item}')
    return 1 if found else 0


if __name__ == '__main__':
    sys.exit(main())
