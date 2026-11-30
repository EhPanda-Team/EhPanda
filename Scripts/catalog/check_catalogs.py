#!/usr/bin/env python3
"""The string-catalog check: every `.xcstrings` catalog of the repository against the rules AGENTS.md sets.

    python3 Scripts/catalog/check_catalogs.py [--root <repository>]

It reads `AppPackage/Sources/*/Resources/*.xcstrings` and `App/InfoPlist.xcstrings` under the root, and the shipped
locales from `knownRegions` of `EhPanda.xcodeproj/project.pbxproj` minus `Base`, so a language added to the project is
checked without an edit here. The rules, each named in the output line that reports it:

- `missing-locale`: a key lacks a shipped locale.
- `not-translated`: a string unit of a shipped locale has a state other than `translated`.
- `empty-value`: a string unit of a shipped locale has no value.

Every problem is one line, `<catalog path>: <key>: <locale>: <rule>: <detail>`, sorted by catalog path, key, locale and
rule, then a summary line `<N> problems in <C> catalogs, <K> keys`. The same tree always prints the same bytes.
Exit status: 0 when no rule is broken, 1 when one is, 2 when the root has no catalog, the project file has no
`knownRegions`, or a file cannot be read as a catalog (the check cannot pass by not having looked).
"""

import argparse
import json
from pathlib import Path
import re
import sys
from typing import NamedTuple

ROOT = Path(__file__).resolve().parents[2]
PROJECT_FILE = 'EhPanda.xcodeproj/project.pbxproj'
CATALOG_PATTERNS = ('AppPackage/Sources/*/Resources/*.xcstrings', 'App/InfoPlist.xcstrings')

MISSING_LOCALE = 'missing-locale'
NOT_TRANSLATED = 'not-translated'
EMPTY_VALUE = 'empty-value'


class CatalogError(Exception):
    """The root or one of its files cannot be read as what the check needs."""


class Problem(NamedTuple):
    path: str
    key: str
    locale: str
    rule: str
    detail: str

    def line(self):
        return f'{self.path}: {self.key}: {self.locale}: {self.rule}: {self.detail}'


def shipped_locales(root, source):
    """The locales the project ships: `knownRegions` minus `Base`, the source language first, then alphabetical."""
    try:
        text = (root / PROJECT_FILE).read_text(encoding='utf-8')
    except OSError as error:
        raise CatalogError(f'cannot read {PROJECT_FILE}: {error}') from error
    match = re.search(r'knownRegions\s*=\s*\((.*?)\)\s*;', text, re.DOTALL)
    if not match:
        raise CatalogError(f'{PROJECT_FILE} has no knownRegions')
    regions = [item.strip().strip('"') for item in match.group(1).split(',')]
    locales = sorted({region for region in regions if region and region != 'Base'})
    if source in locales:
        locales.remove(source)
        locales.insert(0, source)
    return locales


def catalog_paths(root):
    found = sorted({path for pattern in CATALOG_PATTERNS for path in root.glob(pattern)})
    if not found:
        raise CatalogError(f'no .xcstrings catalog under {root}')
    return found


def read_catalog(path):
    try:
        catalog = json.loads(path.read_text(encoding='utf-8'))
    except (OSError, ValueError) as error:
        raise CatalogError(f'cannot read {path} as JSON: {error}') from error
    if not isinstance(catalog, dict) or not isinstance(catalog.get('strings'), dict):
        raise CatalogError(f'{path} is not a string catalog: no "strings" object')
    return catalog


def string_units(node, where=''):
    """Every `stringUnit` of a localization, with where it sits: the unit itself, its plural variants and those of its
    substitutions."""
    if not isinstance(node, dict):
        raise CatalogError(f'unexpected localization shape at {where or "the localization"}')
    if 'stringUnit' in node:
        yield where or 'value', node['stringUnit']
    for kind, categories in sorted(node.get('variations', {}).items()):
        for category, variant in sorted(categories.items()):
            yield from string_units(variant, f'{where}{kind}.{category}')
    for name, substitution in sorted(node.get('substitutions', {}).items()):
        yield from string_units(substitution, f'{where}%#@{name}@ ')


def unit_problems(path, key, locale, localization):
    found = False
    for where, unit in string_units(localization):
        found = True
        if not isinstance(unit, dict):
            raise CatalogError(f'{path}: {key}: {locale}: a stringUnit is not an object')
        state = unit.get('state')
        if state != 'translated':
            yield Problem(path, key, locale, NOT_TRANSLATED, f'{where} has state {state!r}')
        value = unit.get('value')
        if not isinstance(value, str) or not value:
            yield Problem(path, key, locale, EMPTY_VALUE, f'{where} has no value')
    if not found:
        yield Problem(path, key, locale, EMPTY_VALUE, 'no string unit')


def key_problems(path, key, entry, locales):
    if not isinstance(entry, dict):
        raise CatalogError(f'{path}: {key} is not an object')
    localizations = entry.get('localizations', {})
    for locale in locales:
        if locale not in localizations:
            yield Problem(path, key, locale, MISSING_LOCALE, 'no localization')
            continue
        yield from unit_problems(path, key, locale, localizations[locale])


def check(root):
    """The sorted problems of every catalog under the root, and how many catalogs and keys were read."""
    problems = []
    keys = 0
    paths = catalog_paths(root)
    for path in paths:
        catalog = read_catalog(path)
        relative = path.relative_to(root).as_posix()
        locales = shipped_locales(root, catalog.get('sourceLanguage', 'en'))
        for key, entry in catalog['strings'].items():
            keys += 1
            problems.extend(key_problems(relative, key, entry, locales))
    return sorted(problems), len(paths), keys


def report(root):
    problems, catalogs, keys = check(root)
    lines = [problem.line() for problem in problems]
    lines.append(f'{len(problems)} problems in {catalogs} catalogs, {keys} keys')
    return ('\n'.join(lines) + '\n', 1 if problems else 0)


def main(argv=None):
    parser = argparse.ArgumentParser(description='Check the string catalogs of the repository.')
    parser.add_argument('--root', type=Path, default=ROOT, help='the repository to check (default: this one)')
    arguments = parser.parse_args(argv)
    try:
        text, status = report(arguments.root.resolve())
    except CatalogError as error:
        print(f'error: {error}', file=sys.stderr)
        return 2
    sys.stdout.write(text)
    return status


if __name__ == '__main__':
    sys.exit(main())
