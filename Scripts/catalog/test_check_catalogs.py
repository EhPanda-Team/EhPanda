"""The string-catalog check: a fixture for each rule, the output contract, and the repository's own catalogs."""
import contextlib
import io
import json
from pathlib import Path
import tempfile
import unittest

import check_catalogs

REPOSITORY = check_catalogs.ROOT
LOCALES = ('en', 'de', 'ja', 'ko', 'zh-Hans', 'zh-Hant')
PROJECT = 'EhPanda.xcodeproj/project.pbxproj'
CATALOG = 'AppPackage/Sources/Some/Resources/Localizable.xcstrings'


def unit(value, state='translated'):
    return {'stringUnit': {'state': state, 'value': value}}


def every_locale(value):
    return {locale: unit(value) for locale in LOCALES}


def project_file(regions=('en', 'Base', 'ja', '"zh-Hans"', 'ko', 'de', '"zh-Hant"')):
    items = ''.join(f'\t\t\t\t{region},\n' for region in regions)
    return f'\t\t\tknownRegions = (\n{items}\t\t\t);\n'


class Fixture:
    """A temporary repository root: a project file and the catalogs a test writes."""

    def __init__(self, test, regions=None):
        directory = tempfile.TemporaryDirectory()
        test.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.write(PROJECT, project_file() if regions is None else project_file(regions))

    def write(self, relative, text):
        path = self.root / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding='utf-8')

    def catalog(self, strings, relative=CATALOG):
        self.write(relative, json.dumps({'sourceLanguage': 'en', 'strings': strings, 'version': '1.0'}))

    def run(self):
        out, err = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            status = check_catalogs.main(['--root', str(self.root)])
        return status, out.getvalue().splitlines(), err.getvalue()


class CompletenessTests(unittest.TestCase):
    def test_a_clean_catalog_passes_with_a_summary_line_only(self):
        fixture = Fixture(self)
        fixture.catalog({'a': {'localizations': every_locale('A')}, 'b': {'localizations': every_locale('B')}})
        self.assertEqual(fixture.run(), (0, ['0 problems in 1 catalogs, 2 keys'], ''))

    def test_a_key_missing_ko_reports_exactly_one_missing_locale_line(self):
        fixture = Fixture(self)
        localizations = every_locale('A')
        del localizations['ko']
        fixture.catalog({'a': {'localizations': localizations}})
        status, lines, _ = fixture.run()
        self.assertEqual(status, 1)
        self.assertEqual(lines, [f'{CATALOG}: a: ko: missing-locale: no localization', '1 problems in 1 catalogs, 1 keys'])

    def test_a_key_without_localizations_misses_every_locale(self):
        fixture = Fixture(self)
        fixture.catalog({'a': {}})
        status, lines, _ = fixture.run()
        self.assertEqual(status, 1)
        self.assertEqual([line.split(': ')[2] for line in lines[:-1]], sorted(LOCALES))
        self.assertEqual(lines[-1], '6 problems in 1 catalogs, 1 keys')

    def test_an_empty_value_is_reported_once(self):
        fixture = Fixture(self)
        localizations = every_locale('A')
        localizations['de'] = unit('')
        fixture.catalog({'a': {'localizations': localizations}})
        status, lines, _ = fixture.run()
        self.assertEqual(status, 1)
        self.assertEqual(lines[:-1], [f'{CATALOG}: a: de: empty-value: value has no value'])

    def test_a_state_other_than_translated_is_reported_once(self):
        fixture = Fixture(self)
        localizations = every_locale('A')
        localizations['ja'] = unit('A', state='needs_review')
        fixture.catalog({'a': {'localizations': localizations}})
        status, lines, _ = fixture.run()
        self.assertEqual(status, 1)
        self.assertEqual(lines[:-1], [f"{CATALOG}: a: ja: not-translated: value has state 'needs_review'"])

    def test_every_variant_of_a_key_with_variations_is_held_to_the_state_and_value(self):
        fixture = Fixture(self)
        localizations = every_locale('A')
        localizations['en'] = {'variations': {'plural': {'one': unit('One'), 'other': unit('Many', state='new')}}}
        localizations['de'] = {'variations': {'plural': {'other': unit('')}}}
        fixture.catalog({'a': {'localizations': localizations}})
        status, lines, _ = fixture.run()
        self.assertEqual(status, 1)
        self.assertEqual([line.split(': ', 1)[1] for line in lines[:-1]], [
            'a: de: empty-value: plural.other has no value',
            "a: en: not-translated: plural.other has state 'new'"
        ])

    def test_a_new_language_in_the_project_file_is_checked_without_an_edit(self):
        fixture = Fixture(self, regions=('en', 'Base', 'de', 'fr'))
        fixture.catalog({'a': {'localizations': {'en': unit('A'), 'de': unit('A')}}})
        status, lines, _ = fixture.run()
        self.assertEqual(status, 1)
        self.assertEqual(lines[0], f'{CATALOG}: a: fr: missing-locale: no localization')

    def test_base_is_not_a_shipped_locale(self):
        fixture = Fixture(self, regions=('en', 'Base', 'de'))
        fixture.catalog({'a': {'localizations': {'en': unit('A'), 'de': unit('A')}}})
        self.assertEqual(fixture.run()[0], 0)

    def test_the_source_language_comes_first_then_alphabetical(self):
        fixture = Fixture(self, regions=('de', 'Base', 'ko', 'en', 'ja'))
        self.assertEqual(check_catalogs.shipped_locales(fixture.root, 'en'), ['en', 'de', 'ja', 'ko'])


class OutputTests(unittest.TestCase):
    def test_problems_are_sorted_and_the_same_tree_prints_the_same_bytes(self):
        fixture = Fixture(self)
        broken = {'localizations': {'en': unit('A')}}
        fixture.catalog({'b': broken, 'a': broken}, 'AppPackage/Sources/Zed/Resources/Localizable.xcstrings')
        fixture.catalog({'a': broken}, 'AppPackage/Sources/Alpha/Resources/Constant.xcstrings')
        fixture.catalog({'a': broken}, 'App/InfoPlist.xcstrings')
        first = fixture.run()
        self.assertEqual(first, fixture.run())
        keys = [tuple(line.split(': ')[:3]) for line in first[1][:-1]]
        self.assertEqual(keys, sorted(keys))
        self.assertEqual(first[1][0].split(': ')[0], 'App/InfoPlist.xcstrings')
        self.assertEqual(first[1][-1], '20 problems in 3 catalogs, 4 keys')

    def test_a_root_without_a_catalog_exits_2(self):
        fixture = Fixture(self)
        status, lines, error = fixture.run()
        self.assertEqual((status, lines), (2, []))
        self.assertIn('no .xcstrings catalog', error)

    def test_a_file_that_is_not_json_exits_2(self):
        fixture = Fixture(self)
        fixture.write(CATALOG, '{not json')
        status, lines, error = fixture.run()
        self.assertEqual((status, lines), (2, []))
        self.assertIn('as JSON', error)

    def test_a_json_file_that_is_not_a_catalog_exits_2(self):
        fixture = Fixture(self)
        fixture.write(CATALOG, '[]')
        self.assertEqual(fixture.run()[0], 2)

    def test_a_project_file_without_known_regions_exits_2(self):
        fixture = Fixture(self)
        fixture.write(PROJECT, 'developmentRegion = en;\n')
        fixture.catalog({'a': {'localizations': every_locale('A')}})
        status, _, error = fixture.run()
        self.assertEqual(status, 2)
        self.assertIn('knownRegions', error)

    def test_a_missing_project_file_exits_2(self):
        fixture = Fixture(self)
        (fixture.root / PROJECT).unlink()
        fixture.catalog({'a': {'localizations': every_locale('A')}})
        self.assertEqual(fixture.run()[0], 2)


class RepositoryTests(unittest.TestCase):
    def test_the_repository_catalogs_pass(self):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            status = check_catalogs.main(['--root', str(REPOSITORY)])
        lines = out.getvalue().splitlines()
        self.assertEqual((status, lines[:-1]), (0, []), '\n'.join(lines))
        self.assertTrue(lines[-1].startswith('0 problems in '), lines[-1])


if __name__ == '__main__':
    unittest.main()
