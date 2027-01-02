#!/usr/bin/env python3
"""Deterministic `.xcstrings` export, import, and completion status tool.

    python3 Scripts/catalog/catalog_strings_io.py export --locale ar --out /tmp/ar.json [--root .] [--missing-only]
    python3 Scripts/catalog/catalog_strings_io.py import --in /tmp/packs [--root .] [--dry-run]
    python3 Scripts/catalog/catalog_strings_io.py status [--root .]

Exports all translatable entries across the repository's 27 `.xcstrings` catalogs with comments, format specifiers,
substitutions, and required Xcode 27.3 CLDR plural categories for the target locale. Imports reviewed locale packs
back into `.xcstrings`, validating plural categories and format specifiers via `check_catalogs` and deterministically
cloning `shouldTranslate: false` keys from `en` (`AGENTS.md`).
"""

import argparse
import copy
import json
from pathlib import Path
import sys

import check_catalogs

SCHEMA_VERSION = 1
DEFAULT_ROOT = check_catalogs.ROOT


class CatalogIOError(Exception):
    """Raised when an export or import pack is invalid or inconsistent with the catalogs."""


def target_categories_for(locale, source_forms):
    """Returns the sorted Xcode 27.3 plural categories required for `locale` given `source_forms`."""
    expected = check_catalogs.EXPECTED_PLURAL_CATEGORIES[locale]
    if set(source_forms) == {'other'}:
        return ['other']
    return sorted(expected)


def extract_source_payload(en_localization, locale):
    """Converts the `en` localization dict into an annotated translator payload."""
    outer, substitutions = check_catalogs.read_localization(en_localization, 'en')
    if substitutions:
        sub_payload = {}
        for name in sorted(substitutions):
            scope = substitutions[name]
            sub_node = en_localization['substitutions'][name]
            forms = {cat: form.value for cat, form in sorted(scope.forms.items())}
            sub_payload[name] = {
                'argNum': sub_node.get('argNum', 1),
                'formatSpecifier': scope.specifier,
                'forms': forms,
                'targetCategories': target_categories_for(locale, forms),
            }
        return {
            'kind': 'substitutions',
            'value': outer.values().get('other', ''),
            'substitutions': sub_payload,
        }
    if not outer.plain:
        forms = {cat: form.value for cat, form in sorted(outer.forms.items())}
        return {
            'kind': 'plural',
            'forms': forms,
            'targetCategories': target_categories_for(locale, forms),
        }
    return {
        'kind': 'string',
        'value': outer.values().get('other', ''),
    }


def extract_existing_translation(localization):
    """Extracts an existing target localization into the portable translation shape, or `None` if incomplete."""
    if not isinstance(localization, dict):
        return None
    try:
        outer, substitutions = check_catalogs.read_localization(localization, 'target')
    except check_catalogs.CatalogError:
        return None
    if substitutions:
        sub_payload = {}
        for name in sorted(substitutions):
            scope = substitutions[name]
            forms = {cat: form.value for cat, form in sorted(scope.forms.items())}
            sub_payload[name] = {'forms': forms}
        return {
            'kind': 'substitutions',
            'value': outer.values().get('other', ''),
            'substitutions': sub_payload,
        }
    if not outer.plain:
        return {
            'kind': 'plural',
            'forms': {cat: form.value for cat, form in sorted(outer.forms.items())},
        }
    return {
        'kind': 'string',
        'value': outer.values().get('other', ''),
    }


def build_translation_template(english_payload):
    """Creates an empty translation structure matching `english_payload`'s shape and target plural slots."""
    kind = english_payload['kind']
    if kind == 'string':
        return {'kind': 'string', 'value': ''}
    if kind == 'plural':
        return {
            'kind': 'plural',
            'forms': {cat: '' for cat in english_payload['targetCategories']},
        }
    return {
        'kind': 'substitutions',
        'value': '',
        'substitutions': {
            name: {'forms': {cat: '' for cat in sub['targetCategories']}}
            for name, sub in sorted(english_payload['substitutions'].items())
        },
    }


def is_entry_translated(relative, key, entry_dict, locale, source_entry):
    """Returns True when `locale` already passes `check_catalogs` for `entry_dict`."""
    localizations = entry_dict.get('localizations', {})
    if locale not in localizations:
        return False
    problems = list(check_catalogs.key_problems(
        relative, key, entry_dict, [source_entry, locale], source_entry
    ))
    return not any(problem.locale == locale for problem in problems)


def export_locale(root, locale, missing_only=False):
    """Exports all translatable entries for `locale` across all `.xcstrings` catalogs under `root`."""
    if locale not in check_catalogs.EXPECTED_PLURAL_CATEGORIES:
        raise CatalogIOError(f'unknown locale {locale!r}; not in EXPECTED_PLURAL_CATEGORIES')
    entries = []
    skipped_non_translated = 0
    skipped_existing = 0
    for path in check_catalogs.catalog_paths(root):
        catalog = check_catalogs.read_catalog(path)
        relative = path.relative_to(root).as_posix()
        source = catalog.get('sourceLanguage', 'en')
        for key in sorted(catalog['strings']):
            entry = catalog['strings'][key]
            if entry.get('shouldTranslate') is False:
                skipped_non_translated += 1
                continue
            localizations = entry.get('localizations', {})
            if source not in localizations:
                raise CatalogIOError(f'{relative}: {key}: missing source localization {source!r}')
            if missing_only and is_entry_translated(relative, key, entry, locale, source):
                skipped_existing += 1
                continue
            english = extract_source_payload(localizations[source], locale)
            existing = extract_existing_translation(localizations.get(locale))
            item = {
                'catalog': relative,
                'key': key,
                'english': english,
                'translation': existing if existing is not None else build_translation_template(english),
            }
            if existing is not None:
                item['existing'] = existing
            comment = entry.get('comment')
            if isinstance(comment, str) and comment:
                item['comment'] = comment
            entries.append(item)
    payload = {
        'schema': SCHEMA_VERSION,
        'locale': locale,
        'requiredPluralCategories': sorted(check_catalogs.EXPECTED_PLURAL_CATEGORIES[locale]),
        'entries': entries,
    }
    stats = {
        'exported': len(entries),
        'skipped_non_translated': skipped_non_translated,
        'skipped_existing': skipped_existing,
    }
    return payload, stats


def cloned_source_localization(source_localization):
    """Deep-copies a `shouldTranslate: false` source localization with `state: 'translated'` on all units."""
    cloned = copy.deepcopy(source_localization)
    if 'stringUnit' in cloned and isinstance(cloned['stringUnit'], dict):
        cloned['stringUnit']['state'] = 'translated'
    if 'variations' in cloned and isinstance(cloned['variations'], dict):
        for variant in cloned['variations'].get('plural', {}).values():
            if isinstance(variant, dict) and isinstance(variant.get('stringUnit'), dict):
                variant['stringUnit']['state'] = 'translated'
    for sub in cloned.get('substitutions', {}).values():
        if isinstance(sub, dict) and isinstance(sub.get('variations'), dict):
            for variant in sub['variations'].get('plural', {}).values():
                if isinstance(variant, dict) and isinstance(variant.get('stringUnit'), dict):
                    variant['stringUnit']['state'] = 'translated'
    return cloned


def build_xcstrings_localization(translation, source_localization, where):
    """Builds a `.xcstrings` localization dict from a pack entry's `translation` field."""
    if isinstance(translation, str):
        translation = {'kind': 'string', 'value': translation}
    if not isinstance(translation, dict):
        raise CatalogIOError(f'{where}: translation must be an object or string')
    source_outer, source_subs = check_catalogs.read_localization(source_localization, where)
    kind = translation.get('kind')
    if source_subs:
        if kind not in (None, 'substitutions'):
            raise CatalogIOError(f'{where}: expected kind "substitutions", got {kind!r}')
        value = translation.get('value')
        sub_inputs = translation.get('substitutions')
        if not isinstance(value, str) or not value:
            raise CatalogIOError(f'{where}: substitution outer value must be a non-empty string')
        if not isinstance(sub_inputs, dict) or set(sub_inputs) != set(source_subs):
            raise CatalogIOError(
                f'{where}: substitution keys {sorted(sub_inputs or {})} do not match {sorted(source_subs)}'
            )
        built_subs = {}
        for name in sorted(source_subs):
            sub_node = source_localization['substitutions'][name]
            sub_entry = sub_inputs[name]
            forms = sub_entry.get('forms') if isinstance(sub_entry, dict) else None
            if not isinstance(forms, dict) or not forms:
                raise CatalogIOError(f'{where}: substitution {name} forms must be a non-empty mapping')
            built_subs[name] = {
                'argNum': sub_node.get('argNum', 1),
                'formatSpecifier': sub_node['formatSpecifier'],
                'variations': {
                    'plural': {
                        cat: {'stringUnit': {'state': 'translated', 'value': text}}
                        for cat, text in sorted(forms.items())
                    }
                },
            }
        return {
            'stringUnit': {'state': 'translated', 'value': value},
            'substitutions': built_subs,
        }
    if not source_outer.plain:
        if kind not in (None, 'plural'):
            raise CatalogIOError(f'{where}: expected kind "plural", got {kind!r}')
        forms = translation.get('forms')
        if not isinstance(forms, dict) or not forms:
            raise CatalogIOError(f'{where}: plural forms must be a non-empty mapping')
        return {
            'variations': {
                'plural': {
                    cat: {'stringUnit': {'state': 'translated', 'value': text}}
                    for cat, text in sorted(forms.items())
                }
            }
        }
    if kind not in (None, 'string'):
        raise CatalogIOError(f'{where}: expected kind "string", got {kind!r}')
    value = translation.get('value')
    if not isinstance(value, str) or not value:
        raise CatalogIOError(f'{where}: translation value must be a non-empty string')
    return {'stringUnit': {'state': 'translated', 'value': value}}


def detect_catalog_style(text):
    """Detects `(separators, trailing_newline)` from an existing `.xcstrings` file."""
    head = '\n'.join(text.splitlines()[:5])
    separators = (',', ' : ') if ' : ' in head else (',', ': ')
    return separators, text.endswith('\n')


def serialize_catalog(catalog, separators, trailing_newline):
    """Serializes a `.xcstrings` dict deterministically."""
    text = json.dumps(catalog, indent=2, ensure_ascii=False, separators=separators)
    return text + ('\n' if trailing_newline else '')


def load_pack_files(input_path):
    """Loads one locale pack JSON file or all `*.json` files in a directory."""
    if input_path.is_file():
        files = [input_path]
    elif input_path.is_dir():
        files = sorted(path for path in input_path.iterdir() if path.is_file() and path.suffix == '.json')
        if not files:
            raise CatalogIOError(f'no .json pack files found in {input_path}')
    else:
        raise CatalogIOError(f'input path does not exist: {input_path}')
    packs = []
    seen_locales = set()
    for path in files:
        try:
            pack = json.loads(path.read_text(encoding='utf-8'))
        except (OSError, ValueError) as error:
            raise CatalogIOError(f'{path}: invalid JSON: {error}') from error
        if not isinstance(pack, dict) or pack.get('schema') != SCHEMA_VERSION:
            raise CatalogIOError(f'{path}: expected schema {SCHEMA_VERSION}')
        locale = pack.get('locale')
        if not isinstance(locale, str) or locale not in check_catalogs.EXPECTED_PLURAL_CATEGORIES:
            raise CatalogIOError(f'{path}: unknown locale {locale!r}')
        if locale in seen_locales:
            raise CatalogIOError(f'{path}: duplicate locale {locale!r}')
        if not isinstance(pack.get('entries'), list):
            raise CatalogIOError(f'{path}: entries must be a list')
        seen_locales.add(locale)
        packs.append(pack)
    return packs


def import_packs(root, input_path, clone_non_translated=True, dry_run=False):
    """Validates and imports one or more locale packs into `.xcstrings` catalogs under `root`."""
    packs = load_pack_files(input_path)
    catalog_data = {}
    catalog_styles = {}
    for path in check_catalogs.catalog_paths(root):
        relative = path.relative_to(root).as_posix()
        raw_text = path.read_text(encoding='utf-8')
        catalog_styles[relative] = detect_catalog_style(raw_text)
        catalog_data[relative] = copy.deepcopy(check_catalogs.read_catalog(path))

    imported_locales = []
    updated_entries = 0
    cloned_entries = 0
    for pack in packs:
        locale = pack['locale']
        imported_locales.append(locale)
        for item in pack['entries']:
            if not isinstance(item, dict):
                raise CatalogIOError(f'{locale}: pack entry must be an object')
            relative = item.get('catalog')
            key = item.get('key')
            if relative not in catalog_data:
                raise CatalogIOError(f'{locale}: unknown catalog {relative!r}')
            strings = catalog_data[relative]['strings']
            if key not in strings:
                raise CatalogIOError(f'{locale}: unknown key {relative}: {key}')
            entry = strings[key]
            if entry.get('shouldTranslate') is False:
                continue
            source = catalog_data[relative].get('sourceLanguage', 'en')
            localizations = entry.setdefault('localizations', {})
            if source not in localizations:
                raise CatalogIOError(f'{relative}: {key}: missing source localization {source!r}')
            built = build_xcstrings_localization(
                item.get('translation'), localizations[source], f'{relative}: {key}: {locale}'
            )
            localizations[locale] = built
            entry['localizations'] = dict(sorted(localizations.items()))
            updated_entries += 1

        if clone_non_translated:
            for relative in sorted(catalog_data):
                catalog = catalog_data[relative]
                source = catalog.get('sourceLanguage', 'en')
                for key, entry in catalog['strings'].items():
                    if entry.get('shouldTranslate') is not False:
                        continue
                    localizations = entry.setdefault('localizations', {})
                    if source not in localizations:
                        raise CatalogIOError(f'{relative}: {key}: missing source localization {source!r}')
                    localizations[locale] = cloned_source_localization(localizations[source])
                    entry['localizations'] = dict(sorted(localizations.items()))
                    cloned_entries += 1

    # Validate every touched catalog against `check_catalogs` before touching disk.
    all_problems = []
    for relative in sorted(catalog_data):
        catalog = catalog_data[relative]
        source = catalog.get('sourceLanguage', 'en')
        locales_to_check = check_catalogs.normalize_locales([source, *imported_locales], source)
        for key, entry in catalog['strings'].items():
            all_problems.extend(check_catalogs.key_problems(relative, key, entry, locales_to_check, source))
    if all_problems:
        sample = '\n'.join(problem.line() for problem in sorted(all_problems)[:20])
        raise CatalogIOError(
            f'imported catalogs failed validation ({len(all_problems)} problems):\n{sample}'
        )

    if not dry_run:
        for relative in sorted(catalog_data):
            separators, trailing_nl = catalog_styles[relative]
            (root / relative).write_text(
                serialize_catalog(catalog_data[relative], separators, trailing_nl),
                encoding='utf-8',
            )
    return {
        'locales': imported_locales,
        'updated': updated_entries,
        'cloned': cloned_entries,
        'dry_run': dry_run,
    }


def locale_status(root, locales=None):
    """Computes per-locale translation counts across all `.xcstrings` catalogs under `root`."""
    target_locales = list(locales or check_catalogs.ALL_47_LOCALES)
    paths = check_catalogs.catalog_paths(root)
    totals = {locale: {'total': 0, 'translated': 0, 'missing': 0, 'problems': 0} for locale in target_locales}
    for path in paths:
        catalog = check_catalogs.read_catalog(path)
        relative = path.relative_to(root).as_posix()
        source = catalog.get('sourceLanguage', 'en')
        for key, entry in catalog['strings'].items():
            for locale in target_locales:
                totals[locale]['total'] += 1
                localizations = entry.get('localizations', {})
                if locale not in localizations:
                    totals[locale]['missing'] += 1
                    continue
                problems = list(check_catalogs.key_problems(
                    relative, key, entry, check_catalogs.normalize_locales([source, locale], source), source
                ))
                locale_problems = [problem for problem in problems if problem.locale == locale]
                if locale_problems:
                    totals[locale]['problems'] += 1
                else:
                    totals[locale]['translated'] += 1
    return len(paths), totals


def main(argv=None):
    parser = argparse.ArgumentParser(description='Export, import, and inspect `.xcstrings` catalogs.')
    subparsers = parser.add_subparsers(dest='command', required=True)

    export_cmd = subparsers.add_parser('export', help='Export translatable entries for a locale')
    export_cmd.add_argument('--locale', required=True)
    export_cmd.add_argument('--out', type=Path, required=True)
    export_cmd.add_argument('--root', type=Path, default=DEFAULT_ROOT)
    export_cmd.add_argument('--missing-only', action='store_true')

    import_cmd = subparsers.add_parser('import', help='Import reviewed locale JSON pack(s)')
    import_cmd.add_argument('--in', dest='input_path', type=Path, required=True)
    import_cmd.add_argument('--root', type=Path, default=DEFAULT_ROOT)
    import_cmd.add_argument('--clone-non-translated', action='store_true', default=True)
    import_cmd.add_argument('--no-clone-non-translated', dest='clone_non_translated', action='store_false')
    import_cmd.add_argument('--dry-run', action='store_true')

    status_cmd = subparsers.add_parser('status', help='Print per-locale completion counts')
    status_cmd.add_argument('--root', type=Path, default=DEFAULT_ROOT)

    args = parser.parse_args(argv)
    try:
        root = args.root.resolve()
        if args.command == 'export':
            payload, stats = export_locale(root, args.locale, missing_only=args.missing_only)
            args.out.parent.mkdir(parents=True, exist_ok=True)
            args.out.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + '\n', encoding='utf-8')
            print(
                f"exported {stats['exported']} entries for {args.locale} "
                f"(skipped {stats['skipped_non_translated']} non-translated, "
                f"{stats['skipped_existing']} existing) -> {args.out}"
            )
            return 0
        if args.command == 'import':
            summary = import_packs(
                root, args.input_path,
                clone_non_translated=args.clone_non_translated,
                dry_run=args.dry_run,
            )
            mode = 'validated (dry-run)' if summary['dry_run'] else 'imported'
            print(
                f"{mode} {', '.join(summary['locales'])}: "
                f"{summary['updated']} entries, {summary['cloned']} non-translated cloned"
            )
            return 0
        catalogs, totals = locale_status(root)
        print(f'Status across {catalogs} catalogs ({len(totals)} locales):')
        for locale in sorted(totals):
            row = totals[locale]
            print(
                f"  {locale:8s} translated={row['translated']:4d}/{row['total']} "
                f"missing={row['missing']:4d} problems={row['problems']:4d}"
            )
        return 0
    except (CatalogIOError, check_catalogs.CatalogError) as error:
        print(f'error: {error}', file=sys.stderr)
        return 1


if __name__ == '__main__':
    sys.exit(main())
