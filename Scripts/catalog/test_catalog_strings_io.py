"""Unit tests for `catalog_strings_io.py` deterministic export, import, validation, and status."""
import contextlib
import io
import json
from pathlib import Path
import tempfile
import unittest

import catalog_strings_io
import check_catalogs

INFO_PLIST = 'App/InfoPlist.xcstrings'
SHARED = 'AppPackage/Sources/Resources/Resources/Localizable.xcstrings'
MODULE = 'AppPackage/Sources/GalleryFeature/Resources/Localizable.xcstrings'
PROJECT = 'EhPanda.xcodeproj/project.pbxproj'


def unit(value, state='translated'):
    return {'stringUnit': {'state': state, 'value': value}}


def plural(**forms):
    return {'variations': {'plural': {cat: unit(val) for cat, val in forms.items()}}}


def substituted(outer, name='count', specifier='lld', **forms):
    return {
        **unit(outer),
        'substitutions': {
            name: {
                'argNum': 1,
                'formatSpecifier': specifier,
                'variations': {'plural': {cat: unit(val) for cat, val in forms.items()}},
            }
        },
    }


def make_repo(root):
    pbx = root / PROJECT
    pbx.parent.mkdir(parents=True, exist_ok=True)
    pbx.write_text('\t\t\tknownRegions = (\n\t\t\t\ten,\n\t\t\t\tBase,\n\t\t\t);\n', encoding='utf-8')

    info = root / INFO_PLIST
    info.parent.mkdir(parents=True, exist_ok=True)
    info.write_text(json.dumps({
        'sourceLanguage': 'en',
        'strings': {
            'CFBundleName': {'shouldTranslate': False, 'localizations': {'en': unit('EhPanda')}},
            'NSPhotoLibraryAddUsageDescription': {
                'comment': 'Permission prompt',
                'localizations': {'en': unit('Save images to Photos.')},
            },
        },
        'version': '1.0',
    }, indent=2) + '\n', encoding='utf-8')

    shared = root / SHARED
    shared.parent.mkdir(parents=True, exist_ok=True)
    shared.write_text(json.dumps({
        'sourceLanguage': 'en',
        'strings': {
            'pages': {'localizations': {'en': plural(one='%lld page', other='%lld pages')}},
        },
        'version': '1.0',
    }, indent=2, separators=(',', ' : ')), encoding='utf-8')

    module = root / MODULE
    module.parent.mkdir(parents=True, exist_ok=True)
    module.write_text(json.dumps({
        'sourceLanguage': 'en',
        'strings': {
            'items.selected': {
                'localizations': {'en': substituted('%#@count@ selected', one='%arg item', other='%arg items')},
            },
            'preview.page': {
                'localizations': {'en': substituted('Preview page %#@page@', name='page', other='%arg')},
            },
            'point_value': {
                'shouldTranslate': False,
                'localizations': {'en': substituted('%#@value@pt', name='value', other='%arg')},
            },
        },
        'version': '1.0',
    }, indent=2) + '\n', encoding='utf-8')


def fill_pack(payload):
    locale = payload['locale']
    for entry in payload['entries']:
        english = entry['english']
        if english['kind'] == 'string':
            entry['translation'] = {'kind': 'string', 'value': f"[{locale}] {english['value']}"}
        elif english['kind'] == 'plural':
            entry['translation'] = {
                'kind': 'plural',
                'forms': {cat: f'[{locale}:{cat}] %lld' for cat in english['targetCategories']},
            }
        else:
            entry['translation'] = {
                'kind': 'substitutions',
                'value': f"[{locale}] {english['value']}",
                'substitutions': {
                    name: {'forms': {cat: f'[{locale}:{cat}] %arg' for cat in sub['targetCategories']}}
                    for name, sub in english['substitutions'].items()
                },
            }
    return payload


class CatalogStringsIOTests(unittest.TestCase):
    TARGET_LOCALES = ('ar', 'ru', 'he', 'vi', 'pt-BR')

    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name) / 'repo'
        self.packs = Path(directory.name) / 'packs'
        self.packs.mkdir(parents=True, exist_ok=True)
        make_repo(self.root)

    def run_cli(self, *argv):
        out, err = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            status = catalog_strings_io.main(list(argv))
        return status, out.getvalue(), err.getvalue()

    def test_export_schema_annotations_and_round_trip_import_for_5_locales(self):
        for locale in self.TARGET_LOCALES:
            pack_path = self.packs / f'{locale}.json'
            status, out, err = self.run_cli(
                'export', '--locale', locale, '--out', str(pack_path), '--root', str(self.root)
            )
            self.assertEqual(status, 0, err)
            self.assertIn('exported 4 entries', out)
            self.assertIn('skipped 2 non-translated', out)
            payload = json.loads(pack_path.read_text(encoding='utf-8'))
            self.assertEqual(payload['schema'], 1)
            self.assertEqual(payload['locale'], locale)
            self.assertEqual(
                payload['requiredPluralCategories'],
                sorted(check_catalogs.EXPECTED_PLURAL_CATEGORIES[locale]),
            )
            by_key = {item['key']: item for item in payload['entries']}
            self.assertNotIn('CFBundleName', by_key)
            self.assertNotIn('point_value', by_key)
            self.assertEqual(by_key['NSPhotoLibraryAddUsageDescription']['comment'], 'Permission prompt')
            self.assertEqual(
                by_key['pages']['english']['targetCategories'],
                sorted(check_catalogs.EXPECTED_PLURAL_CATEGORIES[locale]),
            )
            self.assertEqual(by_key['preview.page']['english']['substitutions']['page']['targetCategories'], ['other'])
            pack_path.write_text(json.dumps(fill_pack(payload), indent=2, ensure_ascii=False), encoding='utf-8')

        status, out, err = self.run_cli('import', '--in', str(self.packs), '--root', str(self.root))
        self.assertEqual(status, 0, err)
        self.assertIn('20 entries, 10 non-translated cloned', out)

        problems, catalogs, keys = check_catalogs.check(self.root, locales=['en', *self.TARGET_LOCALES])
        self.assertEqual(problems, [], [p.line() for p in problems])
        self.assertEqual((catalogs, keys), (3, 6))

        info = json.loads((self.root / INFO_PLIST).read_text(encoding='utf-8'))
        for locale in self.TARGET_LOCALES:
            self.assertEqual(info['strings']['CFBundleName']['localizations'][locale], unit('EhPanda'))
        shared_text = (self.root / SHARED).read_text(encoding='utf-8')
        self.assertIn('"sourceLanguage" : "en"', shared_text)
        self.assertFalse(shared_text.endswith('\n'))

    def test_dry_run_rejects_malformed_plurals_and_specifier_mismatch_without_mutating_files(self):
        before = {
            rel: (self.root / rel).read_text(encoding='utf-8')
            for rel in (INFO_PLIST, SHARED, MODULE)
        }
        pack_path = self.packs / 'ar.json'
        self.run_cli('export', '--locale', 'ar', '--out', str(pack_path), '--root', str(self.root))
        payload = fill_pack(json.loads(pack_path.read_text(encoding='utf-8')))

        # Remove required `zero` category from Arabic plural.
        pages = next(item for item in payload['entries'] if item['key'] == 'pages')
        del pages['translation']['forms']['zero']
        pack_path.write_text(json.dumps(payload, indent=2, ensure_ascii=False), encoding='utf-8')

        status, _, err = self.run_cli('import', '--in', str(pack_path), '--root', str(self.root), '--dry-run')
        self.assertEqual(status, 1)
        self.assertIn('plural-categories', err)
        for rel, original in before.items():
            self.assertEqual((self.root / rel).read_text(encoding='utf-8'), original)

        # Restore `zero` but corrupt specifier in plain string.
        pages['translation']['forms']['zero'] = '[ar:zero] %lld'
        usage = next(item for item in payload['entries'] if item['key'] == 'NSPhotoLibraryAddUsageDescription')
        usage['translation'] = {'kind': 'string', 'value': 'Broken %@ specifier'}
        pack_path.write_text(json.dumps(payload, indent=2, ensure_ascii=False), encoding='utf-8')

        status, _, err = self.run_cli('import', '--in', str(pack_path), '--root', str(self.root), '--dry-run')
        self.assertEqual(status, 1)
        self.assertIn('specifier-mismatch', err)
        for rel, original in before.items():
            self.assertEqual((self.root / rel).read_text(encoding='utf-8'), original)

    def test_missing_only_and_status_commands(self):
        pack_path = self.packs / 'vi.json'
        self.run_cli('export', '--locale', 'vi', '--out', str(pack_path), '--root', str(self.root))
        payload = fill_pack(json.loads(pack_path.read_text(encoding='utf-8')))
        pack_path.write_text(json.dumps(payload, indent=2, ensure_ascii=False), encoding='utf-8')
        self.assertEqual(self.run_cli('import', '--in', str(pack_path), '--root', str(self.root))[0], 0)

        missing_path = self.packs / 'vi-missing.json'
        status, out, err = self.run_cli(
            'export', '--locale', 'vi', '--out', str(missing_path), '--root', str(self.root), '--missing-only'
        )
        self.assertEqual(status, 0, err)
        self.assertIn('exported 0 entries', out)
        self.assertEqual(json.loads(missing_path.read_text(encoding='utf-8'))['entries'], [])

        status, out, err = self.run_cli('status', '--root', str(self.root))
        self.assertEqual(status, 0, err)
        self.assertIn('vi       translated=   6/6 missing=   0 problems=   0', out)

    def test_live_repository_export_covers_all_translatable_keys(self):
        payload, stats = catalog_strings_io.export_locale(check_catalogs.ROOT, 'ar')
        self.assertGreaterEqual(stats['exported'], 1370)
        self.assertEqual(len(payload['entries']), stats['exported'])
        self.assertEqual(payload['requiredPluralCategories'], ['few', 'many', 'one', 'other', 'two', 'zero'])


if __name__ == '__main__':
    unittest.main()
