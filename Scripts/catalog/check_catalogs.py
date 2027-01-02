#!/usr/bin/env python3
"""The string-catalog check: every `.xcstrings` catalog of the repository against the rules AGENTS.md sets.

    python3 Scripts/catalog/check_catalogs.py [--root <repository>] [--locales LOCALE[,LOCALE...] | --all-47]

It reads `AppPackage/Sources/*/Resources/*.xcstrings` and `App/InfoPlist.xcstrings` under the root, and the shipped
locales from `knownRegions` of `EhPanda.xcodeproj/project.pbxproj` minus `Base` (or an explicit `--locales` / `--all-47`
override), so a language added to the project is checked without an edit here. The rules, each named in the output
line that reports it:

- `missing-locale`: a key lacks a shipped locale.
- `non-translated`: a `shouldTranslate: false` key lacks a shipped locale. Such a key is not translated, but it still
  carries every locale (a different value per locale is fine), so presence is all this rule asks.
- `not-translated`: a string unit of a shipped locale has a state other than `translated`.
- `empty-value`: a string unit of a shipped locale has no value.
- `specifier-mismatch`: the normalised format specifiers of a locale's `other` value differ from the source
  language's, per outer value and per substitution; every other plural category holds only specifiers its `other`
  holds; substitution names differ. Positional forms (`%1$@`) equal their plain form, `%arg` stands for the
  `formatSpecifier` of its substitution, and `%%` is not a specifier.
- `bare-numeric`: a numeric specifier (`%lld`, `%d`, ...) in the outer value or a top-level plural variant of a
  module-local catalog. It belongs in a named `%#@variable@` substitution so the generated function has a labeled
  parameter.
- `string-substitution`: a substitution whose `formatSpecifier` is `@`; string arguments stay positional.
- `plural-categories`: a plural without `other`; any category outside Xcode 27.3 `ComplementedPluralKeys` for the
  locale across all 7 CLDR plural groups (`ar`, `he`, `sl`, `cs/lt/pl/ru/sk/uk`, `hr/ro`, `one/other`, and
  `other`-only); missing required plural categories when `en` has plural variations; partial non-`other` sets on
  non-plural numeric slots; or an unregistered locale.

There is no list of keys, catalogs or locales that are skipped. The one exemption is the rule's own definition of
`bare-numeric`: the shared `Resources` catalog, whose labels are written by hand in `ResourceStringSymbols.swift`.

Every problem is one line, `<catalog path>: <key>: <locale>: <rule>: <detail>`, sorted by catalog path, key, locale and
rule, then a summary line `<N> problems in <C> catalogs, <K> keys`. The same tree always prints the same bytes.
Exit status: 0 when no rule is broken, 1 when one is, 2 when the root has no catalog, the project file has no
`knownRegions`, or a file cannot be read as a catalog (the check cannot pass by not having looked).
"""

import argparse
from collections import Counter
import json
from pathlib import Path
import re
import sys
from typing import NamedTuple

ROOT = Path(__file__).resolve().parents[2]
PROJECT_FILE = 'EhPanda.xcodeproj/project.pbxproj'
CATALOG_PATTERNS = ('AppPackage/Sources/*/Resources/*.xcstrings', 'App/InfoPlist.xcstrings')

MISSING_LOCALE = 'missing-locale'
NON_TRANSLATED = 'non-translated'
NOT_TRANSLATED = 'not-translated'
EMPTY_VALUE = 'empty-value'
SPECIFIER_MISMATCH = 'specifier-mismatch'
BARE_NUMERIC = 'bare-numeric'
STRING_SUBSTITUTION = 'string-substitution'
PLURAL_CATEGORIES = 'plural-categories'

# The shared `Resources` module writes the labels of its numeric arguments by hand in `ResourceStringSymbols.swift`
# (AGENTS.md: "shared keys carry semantic labels hand-written"), so a bare numeric specifier is how its catalog says
# them. Every module-local catalog gets its labels generated from a named substitution.
SHARED_CATALOG_DIRECTORY = 'AppPackage/Sources/Resources/'
PLURAL_REFERENCE = 'en'
# Xcode 27.3 XCStringsParser ComplementedPluralKeys across all 7 CLDR plural groups (47 target locales).
PLURAL_GROUP_LOCALES = (
    (frozenset({'other'}), ('id', 'ja', 'ko', 'ms', 'th', 'vi', 'zh-Hans', 'zh-Hant')),
    (frozenset({'one', 'other'}), (
        'bg', 'bn', 'ca', 'da', 'de', 'el', 'en', 'es', 'fi', 'fr', 'gu', 'hi', 'hu', 'it',
        'kk', 'kn', 'ml', 'mr', 'nb', 'nl', 'or', 'pa', 'pt-BR', 'sv', 'ta', 'te', 'tr', 'ur',
    )),
    (frozenset({'one', 'few', 'other'}), ('hr', 'ro')),
    (frozenset({'one', 'few', 'many', 'other'}), ('cs', 'lt', 'pl', 'ru', 'sk', 'uk')),
    (frozenset({'one', 'two', 'few', 'other'}), ('sl',)),
    (frozenset({'one', 'two', 'many', 'other'}), ('he',)),
    (frozenset({'zero', 'one', 'two', 'few', 'many', 'other'}), ('ar',)),
)
EXPECTED_PLURAL_CATEGORIES = {
    locale: categories
    for categories, locales in PLURAL_GROUP_LOCALES
    for locale in locales
}
ALL_47_LOCALES = tuple(sorted(EXPECTED_PLURAL_CATEGORIES))

SPECIFIER = re.compile(
    r'%%|%#@(?P<substitution>\w+)@|%arg|'
    r'%(?:\d+\$)?(?P<flags>[-+ #0]*)(?P<width>\d+|\*)?(?:\.(?P<precision>\d+|\*))?'
    r'(?P<length>hh|h|ll|l|q|L|z|t|j)?(?P<conversion>[@dDiuUxXoOfeEgGaAcCsSpF])'
)
NUMERIC_CONVERSIONS = frozenset('dDiuUxXoOfeEgGaAF')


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


class Form(NamedTuple):
    state: object
    value: object


class Scope:
    """The forms of one string by plural category: the outer value (or its top-level plural variants), or one named
    substitution. A plain string unit is the one form `other`."""

    def __init__(self, forms, plain, specifier=None):
        self.forms = forms
        self.plain = plain
        self.specifier = specifier

    def label(self, category):
        return 'value' if self.plain else f'plural.{category}'

    def values(self):
        return {category: form.value if isinstance(form.value, str) else '' for category, form in self.forms.items()}


def read_form(unit, where):
    if not isinstance(unit, dict):
        raise CatalogError(f'{where}: a stringUnit is not an object')
    return Form(unit.get('state'), unit.get('value'))


def read_variant(node, where):
    if not isinstance(node, dict) or set(node) != {'stringUnit'}:
        raise CatalogError(f'{where}: a plural variant is not just a stringUnit')
    return read_form(node['stringUnit'], where)


def read_plural(variations, where):
    if not isinstance(variations, dict) or set(variations) != {'plural'} or not isinstance(variations['plural'], dict):
        raise CatalogError(f'{where}: only plural variations are understood, found {sorted(variations)}')
    return {
        category: read_variant(variant, f'{where} {category}') for category, variant in variations['plural'].items()
    }


def read_localization(localization, where):
    """The outer scope and the named substitution scopes of one localization; a shape the check does not understand
    is an error, never a silent pass."""
    if not isinstance(localization, dict):
        raise CatalogError(f'{where}: the localization is not an object')
    unknown = set(localization) - {'stringUnit', 'variations', 'substitutions'}
    if unknown or ('stringUnit' in localization and 'variations' in localization):
        raise CatalogError(f'{where}: unexpected localization shape {sorted(localization)}')
    if 'stringUnit' in localization:
        outer = Scope({'other': read_form(localization['stringUnit'], where)}, plain=True)
    elif 'variations' in localization:
        outer = Scope(read_plural(localization['variations'], where), plain=False)
    else:
        outer = Scope({}, plain=True)
    substitutions = {}
    for name, substitution in localization.get('substitutions', {}).items():
        if not isinstance(substitution, dict) or not isinstance(substitution.get('formatSpecifier'), str):
            raise CatalogError(f'{where}: substitution {name} has no formatSpecifier')
        forms = read_plural(substitution.get('variations', {}), f'{where} {name}')
        substitutions[name] = Scope(forms, plain=False, specifier=substitution['formatSpecifier'])
    return outer, substitutions


def specifiers(value, argument=None):
    """The normalised specifiers of a value as a multiset. `%arg` is `%` plus the substitution's `formatSpecifier`."""
    found = Counter()
    for match in SPECIFIER.finditer(value):
        token = match.group(0)
        if token == '%%' or match.group('substitution'):
            continue
        if token == '%arg':
            found[f'%{argument}' if argument else token] += 1
            continue
        found[''.join(
            part or '' for part in (
                '%', match.group('flags'), match.group('width'),
                f".{match.group('precision')}" if match.group('precision') else '',
                match.group('length'), match.group('conversion')
            )
        )] += 1
    return found


def shown(multiset):
    return '[' + ' '.join(sorted(multiset.elements())) + ']'


def normalize_locales(regions, source):
    """Deduplicates `regions` minus `Base`, placing `source` first followed by alphabetical order."""
    locales = sorted({region for region in regions if region and region != 'Base'})
    if source in locales:
        locales.remove(source)
        locales.insert(0, source)
    return locales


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
    return normalize_locales(regions, source)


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


def scopes_of(entry):
    outer, substitutions = entry
    return {'': outer, **substitutions}


def scope_name(name):
    return 'value' if not name else f'%#@{name}@'


def unit_problems(path, key, locale, entry):
    """The state and value of every string unit of the localization (the first rule set)."""
    found = False
    for name, scope in scopes_of(entry).items():
        for category, form in sorted(scope.forms.items()):
            found = True
            where = scope.label(category) if not name else f'{scope_name(name)} plural.{category}'
            if form.state != 'translated':
                yield Problem(path, key, locale, NOT_TRANSLATED, f'{where} has state {form.state!r}')
            if not isinstance(form.value, str) or not form.value:
                yield Problem(path, key, locale, EMPTY_VALUE, f'{where} has no value')
    if not found:
        yield Problem(path, key, locale, EMPTY_VALUE, 'no string unit')


def numeric_problems(path, key, locale, entry):
    if path.startswith(SHARED_CATALOG_DIRECTORY):
        return
    outer = entry[0]
    for category, value in sorted(outer.values().items()):
        bare = [
            match.group(0) for match in SPECIFIER.finditer(value)
            if match.group('conversion') in NUMERIC_CONVERSIONS
        ]
        if bare:
            where = outer.label(category)
            yield Problem(
                path, key, locale, BARE_NUMERIC,
                f'{where} has {" ".join(bare)}; use a named %#@variable@ substitution'
            )


def substitution_problems(path, key, locale, entry):
    for name, scope in sorted(entry[1].items()):
        if scope.specifier == '@':
            yield Problem(path, key, locale, STRING_SUBSTITUTION, f'{scope_name(name)} has formatSpecifier @')


def multiset_of(scope, category):
    if category not in scope.forms:
        return None
    return specifiers(scope.values()[category], scope.specifier)


def specifier_problems(path, key, locale, entry, reference, source):
    scopes = scopes_of(entry)
    for name, scope in sorted(scopes.items()):
        other = multiset_of(scope, 'other')
        if other is None:
            continue
        for category in sorted(scope.forms):
            held = multiset_of(scope, category)
            if category != 'other' and not all(held[token] <= other[token] for token in held):
                yield Problem(
                    path, key, locale, SPECIFIER_MISMATCH,
                    f'{scope_name(name)} {category} has {shown(held)} but other has {shown(other)}'
                )
    if reference is None or locale == source:
        return
    reference_scopes = scopes_of(reference)
    if set(scopes) != set(reference_scopes):
        yield Problem(
            path, key, locale, SPECIFIER_MISMATCH,
            f'substitutions {sorted(set(scopes) - {""})} differ from {source} {sorted(set(reference_scopes) - {""})}'
        )
    for name in sorted(set(scopes) & set(reference_scopes)):
        mine, theirs = multiset_of(scopes[name], 'other'), multiset_of(reference_scopes[name], 'other')
        if mine is not None and theirs is not None and mine != theirs:
            yield Problem(
                path, key, locale, SPECIFIER_MISMATCH,
                f'{scope_name(name)} other has {shown(mine)} but {source} has {shown(theirs)}'
            )


def category_problems(path, key, locale, entry, reference):
    expected = EXPECTED_PLURAL_CATEGORIES.get(locale)
    if expected is None:
        yield Problem(
            path, key, locale, PLURAL_CATEGORIES,
            f'unknown locale {locale!r}; register its Xcode CLDR plural table in EXPECTED_PLURAL_CATEGORIES'
        )
        return
    scopes = scopes_of(entry)
    reference_scopes = scopes_of(reference) if reference is not None else None
    for name, scope in sorted(scopes.items()):
        forms = set(scope.forms)
        if not forms:
            continue
        if 'other' not in forms:
            yield Problem(path, key, locale, PLURAL_CATEGORIES, f'{scope_name(name)} has no other category')
            continue
        unexpected = forms - expected
        if unexpected:
            yield Problem(
                path, key, locale, PLURAL_CATEGORIES,
                f'{scope_name(name)} has unexpected {sorted(unexpected)} for {locale} '
                f'(expected subset of {sorted(expected)})'
            )
            continue
        ref_scope = reference_scopes.get(name) if reference_scopes is not None else None
        if ref_scope is not None and set(ref_scope.forms) != {'other'}:
            if forms != expected:
                yield Problem(
                    path, key, locale, PLURAL_CATEGORIES,
                    f'{scope_name(name)} has {sorted(forms)} but {locale} requires {sorted(expected)}'
                )
        elif forms not in ({'other'}, expected):
            yield Problem(
                path, key, locale, PLURAL_CATEGORIES,
                f"{scope_name(name)} has partial categories {sorted(forms)}; use ['other'] or {sorted(expected)}"
            )


def key_problems(path, key, entry, locales, source):
    if not isinstance(entry, dict):
        raise CatalogError(f'{path}: {key} is not an object')
    localizations = entry.get('localizations', {})
    not_translated = entry.get('shouldTranslate') is False
    parsed = {}
    for locale in locales:
        if locale not in localizations:
            yield Problem(
                path, key, locale, NON_TRANSLATED if not_translated else MISSING_LOCALE,
                'no localization' + ('; copy the source stringUnit' if not_translated else '')
            )
            continue
        parsed[locale] = read_localization(localizations[locale], f'{path}: {key}: {locale}')
    for locale, localization in parsed.items():
        yield from unit_problems(path, key, locale, localization)
        yield from numeric_problems(path, key, locale, localization)
        yield from substitution_problems(path, key, locale, localization)
        yield from specifier_problems(path, key, locale, localization, parsed.get(source), source)
        yield from category_problems(path, key, locale, localization, parsed.get(source))


def check(root, locales=None):
    """The sorted problems of every catalog under the root, and how many catalogs and keys were read."""
    problems = []
    keys = 0
    paths = catalog_paths(root)
    for path in paths:
        catalog = read_catalog(path)
        relative = path.relative_to(root).as_posix()
        source = catalog.get('sourceLanguage', 'en')
        target_locales = shipped_locales(root, source) if locales is None else normalize_locales(locales, source)
        for key, entry in catalog['strings'].items():
            keys += 1
            problems.extend(key_problems(relative, key, entry, target_locales, source))
    return sorted(problems), len(paths), keys


def report(root, locales=None):
    problems, catalogs, keys = check(root, locales=locales)
    lines = [problem.line() for problem in problems]
    lines.append(f'{len(problems)} problems in {catalogs} catalogs, {keys} keys')
    return ('\n'.join(lines) + '\n', 1 if problems else 0)


def main(argv=None):
    parser = argparse.ArgumentParser(description='Check the string catalogs of the repository.')
    parser.add_argument('--root', type=Path, default=ROOT, help='the repository to check (default: this one)')
    locale_group = parser.add_mutually_exclusive_group()
    locale_group.add_argument('--locales', help='comma-separated locales to check instead of knownRegions')
    locale_group.add_argument('--all-47', action='store_true',
                              help='check all 47 target locales instead of knownRegions')
    arguments = parser.parse_args(argv)
    locales = None
    if arguments.all_47:
        locales = ALL_47_LOCALES
    elif arguments.locales is not None:
        locales = [item.strip() for item in arguments.locales.split(',')]
        if not locales or not all(locales):
            parser.error('--locales names an empty element')
    try:
        text, status = report(arguments.root.resolve(), locales=locales)
    except CatalogError as error:
        print(f'error: {error}', file=sys.stderr)
        return 2
    sys.stdout.write(text)
    return status


if __name__ == '__main__':
    sys.exit(main())
