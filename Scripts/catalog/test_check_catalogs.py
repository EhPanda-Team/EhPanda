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
SHARED = 'AppPackage/Sources/Resources/Resources/Localizable.xcstrings'


def unit(value, state='translated'):
    return {'stringUnit': {'state': state, 'value': value}}


def every_locale(value):
    return {locale: unit(value) for locale in LOCALES}


def plural(**categories):
    return {'variations': {'plural': {category: unit(value) for category, value in categories.items()}}}


def substituted(outer, name='count', specifier='lld', **categories):
    """A localization whose outer value refers to one named substitution; `other` is `%arg` unless given."""
    categories = categories or {'other': '%arg'}
    return {**unit(outer), 'substitutions': {name: {
        'argNum': 1,
        'formatSpecifier': specifier,
        'variations': {'plural': {category: unit(value) for category, value in categories.items()}}
    }}}


def rules(lines):
    """The (locale, rule) pairs of the problem lines of a run."""
    return [tuple(line.split(': ')[2:4]) for line in lines[:-1]]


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

    def run(self, *extra_args):
        out, err = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            status = check_catalogs.main(['--root', str(self.root), *extra_args])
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
        self.assertEqual(lines, [
            f'{CATALOG}: a: ko: missing-locale: no localization',
            '1 problems in 1 catalogs, 1 keys'
        ])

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
        localizations['de'] = plural(one='Eins', other='')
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


class NonTranslatedTests(unittest.TestCase):
    def test_a_non_translated_key_missing_a_locale_fails(self):
        fixture = Fixture(self)
        localizations = every_locale('EhPanda')
        del localizations['de']
        fixture.catalog({'a': {'shouldTranslate': False, 'localizations': localizations}})
        status, lines, _ = fixture.run()
        self.assertEqual(status, 1)
        self.assertEqual(rules(lines), [('de', 'non-translated')])

    def test_a_non_translated_key_with_a_different_value_per_locale_passes(self):
        fixture = Fixture(self)
        urls = {locale: unit(f'https://example.test/{locale}/privacy/') for locale in LOCALES}
        fixture.catalog({'contact.privacy_policy': {'shouldTranslate': False, 'localizations': urls}})
        self.assertEqual(fixture.run()[0], 0)

    def test_a_translatable_key_missing_a_locale_stays_a_missing_locale(self):
        fixture = Fixture(self)
        localizations = every_locale('A')
        del localizations['de']
        fixture.catalog({'a': {'shouldTranslate': True, 'localizations': localizations}})
        self.assertEqual(rules(fixture.run()[1]), [('de', 'missing-locale')])


class SpecifierTests(unittest.TestCase):
    def run_with(self, **overrides):
        fixture = Fixture(self)
        localizations = every_locale('%@ of %lld')
        localizations.update(overrides)
        fixture.catalog({'a': {'localizations': localizations}}, SHARED)
        status, lines, _ = fixture.run()
        return status, lines

    def test_equal_specifiers_pass_even_when_reordered(self):
        self.assertEqual(self.run_with(ja=unit('%lld 件の %@'))[0], 0)

    def test_a_different_specifier_fails_on_the_locale_that_differs(self):
        status, lines = self.run_with(ko=unit('%@ of %@'))
        self.assertEqual(status, 1)
        self.assertEqual(rules(lines), [('ko', 'specifier-mismatch')])

    def test_a_missing_specifier_fails(self):
        self.assertEqual(rules(self.run_with(de=unit('%@'))[1]), [('de', 'specifier-mismatch')])

    def test_a_positional_specifier_equals_its_plain_form(self):
        self.assertEqual(self.run_with(ja=unit('%2$lld 件の %1$@'))[0], 0)

    def test_a_literal_percent_is_not_a_specifier(self):
        self.assertEqual(self.run_with(en=unit('%@ of %lld, 100%%'), de=unit('%@ von %lld, 100 %%'))[0], 0)

    def test_arg_stands_for_the_format_specifier_of_its_substitution(self):
        fixture = Fixture(self)
        localizations = {locale: substituted('%#@count@ days') for locale in LOCALES}
        localizations['ja'] = substituted('%#@count@ days', specifier='.1f')
        fixture.catalog({'a': {'localizations': localizations}})
        self.assertEqual(rules(fixture.run()[1]), [('ja', 'specifier-mismatch')])

    def test_substitution_names_must_be_the_same_in_every_locale(self):
        fixture = Fixture(self)
        localizations = {locale: substituted('%#@count@ days') for locale in LOCALES}
        localizations['de'] = substituted('%#@number@ Tage', name='number')
        fixture.catalog({'a': {'localizations': localizations}})
        self.assertEqual(rules(fixture.run()[1]), [('de', 'specifier-mismatch')])

    def test_every_category_holds_only_specifiers_of_other(self):
        fixture = Fixture(self)
        localizations = every_locale('%lld days')
        localizations['en'] = plural(one='%lld day of %@', other='%lld days')
        localizations['de'] = plural(one='%lld Tag', other='%lld Tage')
        fixture.catalog({'a': {'localizations': localizations}}, SHARED)
        self.assertEqual(rules(fixture.run()[1]), [('en', 'specifier-mismatch')])

    def test_a_category_may_drop_a_specifier_other_has(self):
        fixture = Fixture(self)
        localizations = every_locale('%lld days')
        localizations['en'] = plural(one='one day', other='%lld days')
        localizations['de'] = plural(one='ein Tag', other='%lld Tage')
        fixture.catalog({'a': {'localizations': localizations}}, SHARED)
        self.assertEqual(fixture.run()[0], 0)

    def test_a_category_may_not_repeat_a_specifier_more_times_than_other(self):
        fixture = Fixture(self)
        localizations = every_locale('%lld days')
        localizations['en'] = plural(one='%lld %lld day', other='%lld days')
        localizations['de'] = plural(one='%lld Tag', other='%lld Tage')
        fixture.catalog({'a': {'localizations': localizations}}, SHARED)
        self.assertEqual(rules(fixture.run()[1]), [('en', 'specifier-mismatch')])

    def test_a_days_style_key_passes(self):
        fixture = Fixture(self)
        localizations = {locale: plural(other='%lld日') for locale in LOCALES}
        localizations['en'] = plural(one='%lld day', other='%lld days')
        localizations['de'] = plural(one='%lld Tag', other='%lld Tage')
        fixture.catalog({'a': {'localizations': localizations}}, SHARED)
        self.assertEqual(fixture.run(), (0, ['0 problems in 1 catalogs, 1 keys'], ''))


class BareNumericTests(unittest.TestCase):
    def test_a_bare_numeric_specifier_in_a_module_catalog_fails_in_every_locale(self):
        fixture = Fixture(self)
        fixture.catalog({'point_value': {'shouldTranslate': False, 'localizations': every_locale('%lldpt')}})
        status, lines, _ = fixture.run()
        self.assertEqual(status, 1)
        self.assertEqual(sorted(rules(lines)), sorted((locale, 'bare-numeric') for locale in LOCALES))

    def test_a_bare_numeric_specifier_in_a_top_level_plural_variant_fails(self):
        fixture = Fixture(self)
        localizations = {locale: plural(other='%lld days') for locale in LOCALES}
        fixture.catalog({'a': {'localizations': localizations}})
        self.assertEqual(sorted({rule for _, rule in rules(fixture.run()[1])}), ['bare-numeric'])

    def test_every_numeric_conversion_is_bare_numeric(self):
        for specifier in ('%d', '%ld', '%u', '%i', '%.1f', '%1$lld'):
            with self.subTest(specifier=specifier):
                fixture = Fixture(self)
                fixture.catalog({'a': {'localizations': every_locale(f'{specifier} items')}})
                self.assertEqual(fixture.run()[0], 1)

    def test_a_string_specifier_is_not_bare_numeric(self):
        fixture = Fixture(self)
        fixture.catalog({'a': {'localizations': every_locale('%@x')}})
        self.assertEqual(fixture.run()[0], 0)

    def test_the_same_in_the_shared_resources_catalog_passes(self):
        fixture = Fixture(self)
        fixture.catalog({'a': {'localizations': every_locale('%lld items')}}, SHARED)
        self.assertEqual(fixture.run()[0], 0)

    def test_inside_a_named_substitution_it_passes(self):
        fixture = Fixture(self)
        localizations = {locale: substituted('%#@value@pt', name='value') for locale in LOCALES}
        fixture.catalog({'a': {'localizations': localizations}})
        self.assertEqual(fixture.run()[0], 0)


class StringSubstitutionTests(unittest.TestCase):
    def test_a_string_argument_as_a_substitution_fails(self):
        fixture = Fixture(self)
        localizations = {locale: substituted('%#@name@ here', name='name', specifier='@') for locale in LOCALES}
        fixture.catalog({'a': {'localizations': localizations}})
        status, lines, _ = fixture.run()
        self.assertEqual(status, 1)
        self.assertEqual(sorted(rules(lines)), sorted((locale, 'string-substitution') for locale in LOCALES))


class PluralCategoryTests(unittest.TestCase):
    def run_with(self, **overrides):
        fixture = Fixture(self)
        localizations = {locale: plural(other='days') for locale in LOCALES}
        localizations['en'] = plural(one='day', other='days')
        localizations['de'] = plural(one='Tag', other='Tage')
        localizations.update(overrides)
        fixture.catalog({'a': {'localizations': localizations}})
        return fixture.run()

    def test_coherent_categories_pass(self):
        self.assertEqual(self.run_with()[0], 0)

    def test_en_and_de_with_different_categories_fail(self):
        status, lines, _ = self.run_with(de=plural(other='Tage'))
        self.assertEqual(status, 1)
        self.assertEqual(rules(lines), [('de', 'plural-categories')])

    def test_a_one_category_in_an_other_only_language_fails(self):
        for locale in ('ja', 'ko', 'zh-Hans', 'zh-Hant'):
            with self.subTest(locale=locale):
                status, lines, _ = self.run_with(**{locale: plural(one='day', other='days')})
                self.assertEqual((status, rules(lines)), (1, [(locale, 'plural-categories')]))

    def test_a_substitution_is_held_to_the_same_categories(self):
        fixture = Fixture(self)
        localizations = {locale: substituted('%#@count@ days') for locale in LOCALES}
        localizations['en'] = substituted('%#@count@ days', one='%arg day', other='%arg days')
        fixture.catalog({'a': {'localizations': localizations}})
        self.assertEqual(rules(fixture.run()[1]), [('de', 'plural-categories')])

    def test_a_plural_without_other_fails(self):
        status, lines, _ = self.run_with(ja=plural(zero='none'))
        self.assertEqual(status, 1)
        self.assertEqual(sorted({rule for _, rule in rules(lines)}), ['plural-categories'])


class CLDRPluralGroupTests(unittest.TestCase):
    """All 7 Xcode 27.3 CLDR plural groups across the 47 target locales and CLI override options."""

    GROUPS = (
        ('other', ('id', 'ja', 'ko', 'ms', 'th', 'vi', 'zh-Hans', 'zh-Hant'), {'other'}),
        ('one_other', (
            'bg', 'bn', 'ca', 'da', 'de', 'el', 'en', 'es', 'fi', 'fr', 'gu', 'hi', 'hu', 'it',
            'kk', 'kn', 'ml', 'mr', 'nb', 'nl', 'or', 'pa', 'pt-BR', 'sv', 'ta', 'te', 'tr', 'ur',
        ), {'one', 'other'}),
        ('one_few_other', ('hr', 'ro'), {'one', 'few', 'other'}),
        ('one_few_many_other', ('cs', 'lt', 'pl', 'ru', 'sk', 'uk'), {'one', 'few', 'many', 'other'}),
        ('one_two_few_other', ('sl',), {'one', 'two', 'few', 'other'}),
        ('one_two_many_other', ('he',), {'one', 'two', 'many', 'other'}),
        ('six_forms', ('ar',), {'zero', 'one', 'two', 'few', 'many', 'other'}),
    )

    def test_expected_table_covers_all_47_locales(self):
        self.assertEqual(len(check_catalogs.ALL_47_LOCALES), 47)
        self.assertEqual(len(check_catalogs.EXPECTED_PLURAL_CATEGORIES), 47)
        for locale in check_catalogs.ALL_47_LOCALES:
            self.assertIn('other', check_catalogs.EXPECTED_PLURAL_CATEGORIES[locale])

    def test_all_7_cldr_plural_groups_pass_for_top_level_and_substitution_plurals(self):
        regions = tuple(f'"{loc}"' if '-' in loc else loc for loc in check_catalogs.ALL_47_LOCALES)
        fixture = Fixture(self, regions=regions)
        top_localizations = {
            locale: plural(**{category: '%lld' for category in check_catalogs.EXPECTED_PLURAL_CATEGORIES[locale]})
            for locale in check_catalogs.ALL_47_LOCALES
        }
        sub_localizations = {
            locale: substituted(
                '%#@count@',
                **{category: '%arg' for category in check_catalogs.EXPECTED_PLURAL_CATEGORIES[locale]}
            )
            for locale in check_catalogs.ALL_47_LOCALES
        }
        fixture.catalog({'days': {'localizations': top_localizations}}, SHARED)
        fixture.catalog({'items': {'localizations': sub_localizations}})
        self.assertEqual(fixture.run(), (0, ['0 problems in 2 catalogs, 2 keys'], ''))

    def test_missing_required_categories_fail_for_each_group(self):
        cases = (
            ('ar', ('one', 'two', 'few', 'many', 'other')),
            ('ar', ('zero', 'one', 'few', 'many', 'other')),
            ('ar', ('zero', 'one', 'two', 'many', 'other')),
            ('ar', ('zero', 'one', 'two', 'few', 'other')),
            ('he', ('one', 'two', 'other')),
            ('sl', ('one', 'few', 'other')),
            ('ru', ('one', 'few', 'other')),
            ('ru', ('one', 'many', 'other')),
            ('pl', ('one', 'other')),
            ('uk', ('one', 'few', 'other')),
            ('cs', ('one', 'few', 'other')),
            ('sk', ('one', 'few', 'other')),
            ('lt', ('one', 'few', 'other')),
            ('hr', ('one', 'other')),
            ('ro', ('one', 'other')),
            ('fr', ('other',)),
            ('pt-BR', ('other',)),
            ('nb', ('other',)),
            ('ur', ('other',)),
        )
        for locale, incomplete in cases:
            with self.subTest(locale=locale, incomplete=incomplete):
                fixture = Fixture(self, regions=('en', f'"{locale}"' if '-' in locale else locale))
                fixture.catalog({
                    'items': {'localizations': {
                        'en': substituted('%#@count@', one='%arg item', other='%arg items'),
                        locale: substituted('%#@count@', **{category: '%arg' for category in incomplete}),
                    }}
                })
                status, lines, _ = fixture.run()
                self.assertEqual(status, 1)
                self.assertEqual(rules(lines), [(locale, 'plural-categories')])

    def test_extraneous_categories_fail_including_icu_many_in_romance_and_one_in_other_only(self):
        cases = (
            ('id', ('one', 'other')),
            ('ms', ('one', 'other')),
            ('th', ('one', 'other')),
            ('vi', ('one', 'other')),
            ('fr', ('one', 'many', 'other')),
            ('es', ('one', 'many', 'other')),
            ('pt-BR', ('one', 'many', 'other')),
            ('he', ('one', 'two', 'few', 'many', 'other')),
        )
        for locale, extra in cases:
            with self.subTest(locale=locale, extra=extra):
                fixture = Fixture(self, regions=('en', f'"{locale}"' if '-' in locale else locale))
                fixture.catalog({
                    'items': {'localizations': {
                        'en': substituted('%#@count@', one='%arg item', other='%arg items'),
                        locale: substituted('%#@count@', **{category: '%arg' for category in extra}),
                    }}
                })
                status, lines, _ = fixture.run()
                self.assertEqual(status, 1)
                self.assertEqual(rules(lines), [(locale, 'plural-categories')])

    def test_non_plural_english_slot_allows_other_or_full_expected_and_rejects_partial(self):
        fixture = Fixture(self, regions=('en', 'ru'))
        fixture.catalog({
            'page_other': {'localizations': {
                'en': substituted('Page %#@page@', name='page', other='%arg'),
                'ru': substituted('Str %#@page@', name='page', other='%arg'),
            }},
            'page_full': {'localizations': {
                'en': substituted('Page %#@page@', name='page', other='%arg'),
                'ru': substituted(
                    'Str %#@page@', name='page', one='%arg', few='%arg', many='%arg', other='%arg'
                ),
            }},
        })
        self.assertEqual(fixture.run()[0], 0)

        bad = Fixture(self, regions=('en', 'ru'))
        bad.catalog({
            'page_partial': {'localizations': {
                'en': substituted('Page %#@page@', name='page', other='%arg'),
                'ru': substituted('Str %#@page@', name='page', one='%arg', other='%arg'),
            }}
        })
        status, lines, _ = bad.run()
        self.assertEqual(status, 1)
        self.assertEqual(rules(lines), [('ru', 'plural-categories')])

    def test_unknown_locale_fails_closed(self):
        fixture = Fixture(self, regions=('en', 'zz'))
        fixture.catalog({'a': {'localizations': {'en': unit('A'), 'zz': unit('Z')}}})
        status, lines, _ = fixture.run()
        self.assertEqual(status, 1)
        self.assertEqual(rules(lines), [('zz', 'plural-categories')])

    def test_locales_and_all_47_cli_options(self):
        fixture = Fixture(self)
        fixture.catalog({'a': {'localizations': {
            'en': unit('A'),
            'ar': unit('A'),
            'de': unit('A'),
        }}})
        self.assertEqual(fixture.run('--locales', 'en,ar')[0], 0)
        status, lines, _ = fixture.run('--all-47')
        self.assertEqual(status, 1)
        self.assertEqual(len(lines) - 1, 44)
        with self.assertRaises(SystemExit) as exited:
            fixture.run('--locales', 'en,,ar')
        self.assertEqual(exited.exception.code, 2)


class NoExemptionTests(unittest.TestCase):
    def test_the_old_exceptions_keep_no_place_a_broken_key_could_hide(self):
        """`point_value` shaped as before fails; the checker has no key, catalog or locale it skips."""
        fixture = Fixture(self)
        fixture.catalog(
            {'point_value': {'shouldTranslate': False, 'localizations': every_locale('%lldpt')}},
            'AppPackage/Sources/ReadingSettingFeature/Resources/Constant.xcstrings'
        )
        self.assertEqual(fixture.run()[0], 1)

    def test_a_malformed_variation_exits_2_instead_of_passing(self):
        fixture = Fixture(self)
        localizations = every_locale('A')
        localizations['en'] = {'variations': {'device': {'iphone': unit('A')}}}
        fixture.catalog({'a': {'localizations': localizations}})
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
