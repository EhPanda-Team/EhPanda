"""The pre-check's machine checks and contact-sheet plan (19-13 Task 1; 19-CONTEXT D-17).

The probe's output is synthetic here, so the checks run without Vision or a Swift toolchain; the string catalogs
and parser pages are small stand-ins written per test.
"""
import contextlib
import io
import json
import math
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from unittest import mock
import unittest

import snapshot_precheck


def key(scenario='home-populated', locale='en', size='large', orientation='portrait', family='iphone',
        theme='light'):
    return '__'.join((scenario, locale, size, orientation, family, theme))


def probe(lines=(), deviation=40.0, share=0.5, rectangles=(), width=420, height=912):
    return {'width': width, 'height': height, 'lumaDeviation': deviation, 'dominantShare': share,
            'grayRectangles': list(rectangles), 'lines': [{'text': text, 'confidence': 1, 'box': [0, 0, 1, 1]}
                                                          for text in lines]}


class CheckTests(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        catalog = {'sourceLanguage': 'en', 'strings': {
            'favorites': {'localizations': {'en': {'stringUnit': {'value': 'Favorites'}},
                                            'ja': {'stringUnit': {'value': 'お気に入り'}}}},
            'search': {'localizations': {'en': {'stringUnit': {'value': 'Search…'}},
                                         'ja': {'stringUnit': {'value': '検索…'}}}},
            'name': {'shouldTranslate': False, 'localizations': {'en': {'stringUnit': {'value': 'EhPanda'}},
                                                                 'ja': {'stringUnit': {'value': 'EhPanda'}}}},
            'count': {'localizations': {'en': {'stringUnit': {'value': '%lld pages'}},
                                        'ja': {'stringUnit': {'value': '%lldページ'}}}}}}
        (self.root / 'Sources/Module').mkdir(parents=True)
        (self.root / 'Sources/Module/Localizable.xcstrings').write_text(json.dumps(catalog))
        (self.root / 'Parser').mkdir()
        (self.root / 'Parser/List.html').write_text(
            '<div class="glink">[Real Circle] A Real Gallery Title &amp; More</div><div class="glink">Short</div>')
        self.strings = snapshot_precheck.catalog_strings(self.root / 'Sources')
        self.markers = snapshot_precheck.fixture_markers(self.root / 'Parser')

    def run_checks(self, probes, digests=None, sizes=None):
        digests = digests or {name: f'digest-{name}' for name in probes}
        sizes = sizes or {name: 1000 for name in probes}
        return snapshot_precheck.check({name: Path(name) for name in probes}, probes, digests, sizes, self.strings,
                                       self.markers)

    def names(self, flags, name):
        return [entry[0] for entry in flags.get(name, [])]

    def test_catalog_strings_collect_values_and_translated_english(self):
        values, translated = self.strings
        self.assertIn('お気に入り', values['ja'])
        self.assertIn('Favorites', translated['ja'])
        self.assertNotIn('EhPanda', translated['ja'])
        self.assertNotIn('%lld pages', translated['ja'])

    def test_fixture_markers_keep_long_real_titles(self):
        self.assertEqual(self.markers, {'[real circle] a real gallery title & more'})

    def test_a_uniform_picture_is_flagged(self):
        flat, mostly, normal = key(scenario='flat'), key(scenario='mostly'), key(scenario='normal')
        flags = self.run_checks({flat: probe(deviation=0.4), mostly: probe(share=0.999), normal: probe()})
        self.assertEqual(self.names(flags, flat), ['uniform'])
        self.assertEqual(self.names(flags, mostly), ['uniform'])
        self.assertNotIn(normal, flags)

    def test_a_placeholder_of_the_pictures_theme_is_flagged(self):
        light, dark, full = key(theme='light'), key(scenario='other', theme='dark'), key(scenario='full')
        placeholder = {'x': 10, 'y': 20, 'width': 80, 'height': 113, 'color': 'systemGray5-light'}
        flags = self.run_checks({
            light: probe(rectangles=[placeholder]),
            dark: probe(rectangles=[placeholder]),
            full: probe(rectangles=[{**placeholder, 'width': 420, 'height': 900}])})
        self.assertEqual(self.names(flags, light), ['placeholder'])
        self.assertNotIn(dark, flags)
        self.assertNotIn(full, flags)

    def test_a_size_outlier_is_flagged_against_the_same_screen_in_other_languages(self):
        names = [key(locale=locale) for locale in ('en', 'de', 'ja', 'ko', 'zh-Hans', 'zh-Hant')]
        sizes = dict.fromkeys(names, 100_000)
        sizes[names[2]] = 30_000
        flags = self.run_checks({name: probe() for name in names}, sizes=sizes)
        self.assertEqual([name for name in names if name in flags], [names[2]])
        self.assertEqual(self.names(flags, names[2]), ['size-outlier'])

    def test_two_states_with_the_same_picture_are_flagged(self):
        loading, populated, other = key(scenario='home-loading'), key(), key(scenario='settings')
        flags = self.run_checks({loading: probe(), populated: probe(), other: probe()},
                                digests={loading: 'same', populated: 'same', other: 'different'})
        self.assertEqual(flags[loading], [('same-as', 'home-populated')])
        self.assertEqual(flags[populated], [('same-as', 'home-loading')])
        self.assertNotIn(other, flags)

    def test_identical_light_and_dark_pictures_are_flagged(self):
        light, dark = key(theme='light'), key(theme='dark')
        flags = self.run_checks({light: probe(), dark: probe()}, digests={light: 'same', dark: 'same'})
        self.assertEqual(self.names(flags, light), ['same-in-both-themes'])
        self.assertEqual(self.names(flags, dark), ['same-in-both-themes'])

    def test_truncated_text_is_flagged_unless_it_is_a_catalog_string(self):
        name = key()
        flags = self.run_checks({name: probe(lines=['Visual Home Gallery with a long tit…', 'Search…'])})
        self.assertEqual(flags[name], [('truncated', 'Visual Home Gallery with a long tit…')])

    def test_english_text_in_a_japanese_picture_is_flagged_but_not_in_an_english_one(self):
        japanese, english = key(locale='ja'), key(locale='en')
        flags = self.run_checks({japanese: probe(lines=['Favorites', 'EhPanda']),
                                 english: probe(lines=['Favorites', 'EhPanda'])})
        self.assertEqual(flags[japanese], [('untranslated', 'Favorites')])
        self.assertNotIn(english, flags)

    def test_english_text_from_a_fixture_is_not_untranslated(self):
        source = self.root / 'Fixtures/GalleryFixtures.swift'
        source.parent.mkdir()
        source.write_text('let folder = "Visual Favorites \\(index) Folder"\nlet empty = ""\n')
        fixtures = snapshot_precheck.fixture_strings([source.parent])
        self.assertEqual(fixtures, {'visual favorites', 'folder'})
        name = key(locale='ja')
        flags = snapshot_precheck.check({name: Path(name)}, {name: probe(lines=['Favorites'])}, {name: 'd'},
                                        {name: 1}, self.strings, self.markers, fixtures)
        self.assertNotIn(name, flags)

    def test_real_content_is_flagged(self):
        name = key()
        flags = self.run_checks({name: probe(lines=['A Real Gallery Title & More', 'Visual Home Gallery 1'])})
        self.assertEqual(flags[name], [('real-content', 'A Real Gallery Title & More')])

    def test_an_unreadable_picture_is_flagged(self):
        name = key()
        flags = self.run_checks({name: {'error': 'unreadable'}})
        self.assertEqual(flags[name], [('unreadable', 'unreadable')])

    def committed_heights(self):
        return {'home-populated': {'iphone': {'portrait': {'xSmall': 912, 'large': 1500, 'accessibility5': 2000},
                                              'landscape': {'xSmall': 420, 'large': 420, 'accessibility5': 420}},
                                   'ipad': {'portrait': {'xSmall': 1210, 'large': 1210, 'accessibility5': 1210},
                                            'landscape': {'xSmall': 834, 'large': 834, 'accessibility5': 834}}}}

    def committed_height_flags(self, probes):
        _, env = snapshot_precheck.snapshot_matrix.load()
        expected = snapshot_precheck.expected_pixels(self.committed_heights(), env)
        names = {name: Path(name) for name in probes}
        return snapshot_precheck.check(names, probes, {name: f'digest-{name}' for name in probes},
                                       dict.fromkeys(probes, 1000), self.strings, self.markers, expected=expected)

    def test_a_picture_that_is_not_the_pinned_width_by_the_committed_height_is_flagged(self):
        exact = key(size='large')
        short = key(size='large', locale='de')
        narrow = key(size='large', locale='ja')
        wrong_device = key(size='large', family='ipad')
        landscape = key(size='xSmall', orientation='landscape')
        flags = self.committed_height_flags({
            exact: probe(width=420, height=1500),
            short: probe(width=420, height=912),
            narrow: probe(width=419, height=1500),
            wrong_device: probe(width=834, height=1500),
            landscape: probe(width=912, height=420)})
        self.assertNotIn(exact, flags)
        self.assertEqual(flags[short], [('committed-height', '420x912 px, expected 420x1500')])
        self.assertEqual(flags[narrow], [('committed-height', '419x1500 px, expected 420x1500')])
        self.assertEqual(flags[wrong_device], [('committed-height', '834x1500 px, expected 834x1210')])
        self.assertNotIn(landscape, flags)

    def test_a_scenario_without_a_committed_height_is_flagged(self):
        name = key(scenario='unlisted')
        flags = self.committed_height_flags({name: probe()})
        self.assertEqual(flags[name], [('committed-height', 'no committed height for this scenario')])

    def test_the_size_check_is_off_without_the_committed_heights(self):
        name = key()
        self.assertNotIn(name, self.run_checks({name: probe(width=1, height=1)}))
        self.assertIn('committed-height', snapshot_precheck.CHECKS)

    def test_every_stress_locale_has_a_valid_ocr_language_hint_mapping(self):
        expected = ('ar', 'he', 'ur', 'de', 'ru', 'el', 'ml', 'th', 'ja', 'zh-Hans')
        self.assertEqual(snapshot_precheck.STRESS_LOCALES, expected)
        for locale in snapshot_precheck.STRESS_LOCALES:
            with self.subTest(locale=locale):
                hints = snapshot_precheck.LANGUAGES.get(locale)
                self.assertIsInstance(hints, list)
                self.assertGreaterEqual(len(hints), 2)
                self.assertEqual(hints[-1], 'en-US')
                self.assertTrue(all(isinstance(code, str) and code for code in hints))

    def test_the_sheet_plan_shows_every_picture_once_sixteen_a_sheet_in_slice_order(self):
        names = [key(scenario=f's{number:02d}', locale=locale) for number in range(20)
                 for locale in ('ja', 'en')]
        sheets = snapshot_precheck.sheet_plan(names)
        self.assertEqual(len(sheets), math.ceil(len(names) / 16))
        shown = [name for keys in sheets.values() for name in keys]
        self.assertEqual(sorted(shown), sorted(names))
        self.assertTrue(all(name.split('__')[1] == 'en' for name in shown[:20]))
        self.assertEqual(list(sheets)[0], 'sheet-0001.png')
        self.assertEqual(snapshot_precheck.tile_label(3, names[0]), '3 s00 portrait-light\niphone/ja/large')


class BandTests(unittest.TestCase):
    """The probe's request for a picture taller than its screen: the band height, and the cache that holds it."""

    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.requests = self.root / 'requests.jsonl'
        self.binary = self.root / 'picture-probe'
        self.binary.write_text('#!/usr/bin/env python3\nimport json, sys\n'
                               f'with open({str(self.requests)!r}, "a") as log:\n'
                               '    for line in sys.stdin:\n'
                               '        log.write(line)\n'
                               '        print(json.dumps({"width": 420, "height": 912, "lines": []}))\n')
        self.binary.chmod(0o755)

    def read(self, names, bands, digest='d'):
        pictures = {name: self.root / f'{number}.png' for number, name in enumerate(names)}
        digests = {name: f'{digest}-{number}' for number, name in enumerate(names)}
        return snapshot_precheck.probe(pictures, digests, self.root / 'probe.jsonl', self.binary, 1, bands)

    def sent(self):
        return [json.loads(line) for line in self.requests.read_text().splitlines()] if self.requests.exists() else []

    def test_a_screen_height_is_the_pinned_height_of_the_pictures_device_and_orientation(self):
        _, env = snapshot_precheck.snapshot_matrix.load()
        names = [key(), key(family='ipad'), key(orientation='landscape'), key(family='ipad', orientation='landscape')]
        heights = snapshot_precheck.screen_heights(names, env)
        self.assertEqual([heights[name] for name in names], [912, 1210, 420, 834])

    def test_the_request_carries_the_band_height_only_when_it_is_given(self):
        first, second = key(), key(family='ipad')
        self.read([first, second], {first: 912})
        sent = self.sent()
        self.assertEqual(sent[0]['bandHeight'], 912)
        self.assertNotIn('bandHeight', sent[1])

    def test_a_cached_result_is_read_again_when_its_band_height_differs(self):
        name = key()
        self.read([name], {name: 912})
        self.read([name], {name: 912})
        self.assertEqual(len(self.sent()), 1)
        self.read([name], {name: 420})
        self.assertEqual([request['bandHeight'] for request in self.sent()], [912, 420])
        self.read([name], None)
        self.assertEqual(len(self.sent()), 3)
        self.assertNotIn('bandHeight', self.sent()[2])


SWIFT_RENDERER = '''
import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

// usage: renderer OUT WIDTH HEIGHT "CENTRE_Y|text" ...  (CENTRE_Y in pixels from the top)
let arguments = CommandLine.arguments
let width = Int(arguments[2])!
let height = Int(arguments[3])!
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
context.fill(CGRect(x: 0, y: 0, width: width, height: height))
let font = CTFontCreateWithName("Helvetica" as CFString, 26, nil)
for argument in arguments.dropFirst(4) {
    let parts = argument.split(separator: "|", maxSplits: 1).map(String.init)
    let centre = Double(parts[0])!
    let attributes: [NSAttributedString.Key: Any] = [
        NSAttributedString.Key(kCTFontAttributeName as String): font,
        NSAttributedString.Key(kCTForegroundColorFromContextAttributeName as String): true
    ]
    context.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1))
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: parts[1], attributes: attributes))
    context.textPosition = CGPoint(x: 20, y: Double(height) - centre - 9)
    CTLineDraw(line, context)
}
let destination = CGImageDestinationCreateWithURL(URL(fileURLWithPath: arguments[1]) as CFURL,
                                                  UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(destination, context.makeImage()!, nil)
CGImageDestinationFinalize(destination)
'''


@unittest.skipUnless(sys.platform == 'darwin' and shutil.which('swiftc'), 'needs macOS and a Swift toolchain')
class TallPictureProbeTests(unittest.TestCase):
    """The real probe on synthetic pictures several screens tall, with known text (19-44)."""

    SCREEN = 912
    WIDTH = 420

    @classmethod
    def setUpClass(cls):
        cls.directory = tempfile.TemporaryDirectory()
        cls.addClassCleanup(cls.directory.cleanup)
        cls.root = Path(cls.directory.name)
        source = cls.root / 'renderer.swift'
        source.write_text(SWIFT_RENDERER)
        subprocess.run(['swiftc', '-O', '-o', str(cls.root / 'renderer'), str(source)], check=True,
                       capture_output=True)
        cls.probe = snapshot_precheck.build(snapshot_precheck.HERE / 'picture-probe.swift', cls.root)
        cls.require_text_recognition()

    @classmethod
    def require_text_recognition(cls):
        """Skips the class on a machine whose Vision request cannot run, found by trying it, not by where it runs.

        The probe answers a request it cannot serve with `{"path": ..., "error": ...}` and exit 0. A virtual machine
        without the hardware text recognition needs, such as a hosted runner, does that for any picture, so none of
        these tests could say anything about the probe's bands there. Reading one plain line of text decides.
        """
        path = cls.root / 'capability.png'
        subprocess.run([str(cls.root / 'renderer'), str(path), str(cls.WIDTH), '200', '100|Alpha Bravo'], check=True)
        request = {'path': str(path), 'languages': ['en-US']}
        done = subprocess.run([str(cls.probe)], input=json.dumps(request) + '\n', capture_output=True, text=True)
        try:
            answer = json.loads(done.stdout)
        except ValueError:
            answer = {'error': f'no answer, exit {done.returncode}: {done.stderr[-200:]}'}
        if 'lines' not in answer:
            raise unittest.SkipTest(f'this machine cannot recognize text: {answer.get("error", answer)}')

    def picture(self, name, height, texts):
        path = self.root / f'{name}.png'
        subprocess.run([str(self.root / 'renderer'), str(path), str(self.WIDTH), str(height),
                        *[f'{centre}|{text}' for centre, text in texts]], check=True)
        return path

    def read(self, path, band=None):
        request = {'path': str(path), 'languages': ['en-US'], **({'bandHeight': band} if band else {})}
        done = subprocess.run([str(self.probe)], input=json.dumps(request) + '\n', capture_output=True, text=True)
        self.assertEqual(done.returncode, 0, done.stderr[-300:])
        self.assertNotIn('"error"', done.stdout, done.stdout[-300:])
        return done.stdout

    def lines(self, path, band=None):
        return json.loads(self.read(path, band))['lines']

    def test_every_line_of_a_picture_several_screens_tall_is_read_once_where_it_is(self):
        # Bands of 912 rows overlapping by 160 start every 752 rows and are cut at 832, 1584, 2336, 3088 and so on:
        # the second line sits on the first cut, the third at the first band's last row, the fifth on the second cut.
        # At 7,600 rows Vision's minimum text height (a fraction of the height it reads) would pass no line of this
        # text size if the picture were read whole.
        height = 7600
        texts = [(100, 'Alpha Bravo'), (832, 'Charlie Delta'), (912, 'Echo Foxtrot'), (1300, 'Golf Hotel'),
                 (1584, 'India Juliet'), (3088, 'Kilo Lima'), (4000, 'Mike November'), (6000, 'Oscar Papa'),
                 (7500, 'Quebec Romeo')]
        path = self.picture('tall', height, texts)
        found = self.lines(path, self.SCREEN)
        self.assertEqual(sorted(line['text'] for line in found), sorted(text for _, text in texts))
        for centre, text in texts:
            (line,) = [line for line in found if line['text'] == text]
            middle = (line['box'][1] + line['box'][3] / 2) * height
            self.assertAlmostEqual(middle, height - centre, delta=24, msg=text)
            self.assertLess(line['box'][3] * height, 60, text)

    def test_a_picture_far_taller_than_the_gpu_texture_limit_is_read_in_bands_and_does_not_abort(self):
        texts = [(50, 'Alpha Bravo'), (10000, 'Charlie Delta'), (19950, 'Echo Foxtrot')]
        found = self.lines(self.picture('huge', 20000, texts), self.SCREEN)
        self.assertEqual(sorted(line['text'] for line in found), sorted(text for _, text in texts))

    def test_a_picture_no_taller_than_the_band_is_read_exactly_as_without_a_band_height(self):
        path = self.picture('screen', self.SCREEN, [(100, 'Alpha Bravo'), (500, 'Charlie Delta')])
        plain = self.read(path)
        self.assertEqual(self.read(path, self.SCREEN), plain)
        self.assertEqual(self.read(path, self.SCREEN + 300), plain)
        self.assertEqual(len(json.loads(plain)['lines']), 2)


class RunTests(unittest.TestCase):
    """`--run DIR`: the pictures a run recorded, read through its `results.jsonl` and `snapshot_matrix.key_path`."""

    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)

    def run_directory(self, name, keys, results=None):
        """A run directory with a recorded line and a picture for each key; `results` replaces the lines."""
        directory = self.root / name
        directory.mkdir()
        lines = []
        for coordinate in keys:
            picture = directory / snapshot_precheck.snapshot_matrix.key_path(coordinate)
            picture.parent.mkdir(parents=True, exist_ok=True)
            picture.write_bytes(b'png-' + coordinate.encode())
            lines.append({'key': coordinate, 'status': 'recorded', 'sha256': f'digest-{coordinate}'})
        lines = results if results is not None else lines
        (directory / 'results.jsonl').write_text(''.join(json.dumps(line) + '\n' for line in lines))
        return directory

    def fake_probe(self):
        """A probe binary stand-in: one answer per request line, a flat picture when its path says `flat`."""
        script = self.root / 'picture-probe'
        script.write_text('#!/usr/bin/env python3\nimport json, sys\n'
                          'for line in sys.stdin:\n'
                          '    path = json.loads(line)["path"]\n'
                          '    flat = "flat" in path\n'
                          '    print(json.dumps({"width": 420, "height": 912, "lumaDeviation": 0.4 if flat else 40.0,'
                          ' "dominantShare": 0.5, "grayRectangles": [], "lines": []}))\n')
        script.chmod(0o755)
        return script

    def run_main(self, *args):
        out, err = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err), \
                mock.patch.object(snapshot_precheck, 'build', return_value=self.fake_probe()):
            try:
                status = snapshot_precheck.main([str(arg) for arg in args])
            except SystemExit as error:
                status = error.code
        return status, out.getvalue(), err.getvalue()

    def test_only_recorded_keys_are_read_each_at_its_baseline_path(self):
        first, second = key(), key(scenario='library-grid', family='ipad')
        failed = key(scenario='lost')
        directory = self.run_directory('a', [first, second], results=[
            {'key': first, 'status': 'recorded', 'sha256': 'a'}, {'key': second, 'status': 'recorded', 'sha256': 'b'},
            {'key': failed, 'status': 'error', 'reason': 'page-height'}])
        found = snapshot_precheck.pictures_of([directory])
        self.assertEqual(sorted(found), sorted([first, second]))
        self.assertEqual(found[first], directory / 'iphone/en/large/home-populated/portrait-light.png')

    def test_two_runs_are_read_together_and_a_key_in_both_names_the_key(self):
        phone, pad = key(), key(family='ipad')
        one, two = self.run_directory('phone', [phone]), self.run_directory('pad', [pad])
        self.assertEqual(sorted(snapshot_precheck.pictures_of([one, two])), sorted([phone, pad]))
        again = self.run_directory('again', [phone])
        with self.assertRaisesRegex(ValueError, phone):
            snapshot_precheck.pictures_of([one, again])

    def test_a_run_without_results_or_a_recorded_key_without_its_picture_is_refused(self):
        empty = self.root / 'empty'
        empty.mkdir()
        with self.assertRaisesRegex(ValueError, 'no results.jsonl'):
            snapshot_precheck.pictures_of([empty])
        lost = key(scenario='lost')
        directory = self.run_directory('lost', [], results=[{'key': lost, 'status': 'recorded', 'sha256': 'a'}])
        with self.assertRaisesRegex(ValueError, lost):
            snapshot_precheck.pictures_of([directory])

    def test_the_files_land_under_out_and_a_flat_picture_is_flagged(self):
        flat, normal = key(scenario='flat'), key(scenario='normal')
        directory = self.run_directory('a', [flat, normal])
        out = self.root / 'check'
        status, printed, err = self.run_main('--run', directory, '--out', out)
        self.assertEqual(status, 0, err)
        self.assertIn('2 pictures, 1 flagged', printed)
        flags = json.loads((out / 'flags.json').read_text())
        self.assertEqual(list(flags), [flat])
        self.assertTrue(flags[flat].startswith('uniform: '))
        self.assertEqual(json.loads((out / 'checks.json').read_text())['uniform'], [flat])
        self.assertEqual(len((out / 'probe.jsonl').read_text().splitlines()), 2)
        self.assertEqual(sorted(path.name for path in out.iterdir()), ['checks.json', 'flags.json', 'probe.jsonl'])

    def test_run_is_repeatable_and_a_repeated_key_is_an_error(self):
        phone, pad = key(), key(family='ipad')
        one, two = self.run_directory('phone', [phone]), self.run_directory('pad', [pad])
        status, printed, err = self.run_main('--run', one, '--run', two, '--out', self.root / 'check')
        self.assertEqual(status, 0, err)
        self.assertIn('2 pictures, 0 flagged', printed)
        again = self.run_directory('again', [phone])
        status, _, err = self.run_main('--run', one, '--run', again, '--out', self.root / 'other')
        self.assertEqual(status, 2)
        self.assertIn(phone, err)

    def test_the_baseline_set_input_is_gone(self):
        directory = self.run_directory('a', [key()])
        status, _, err = self.run_main('--run', directory, '--set', self.root, '--out', self.root / 'check')
        self.assertEqual(status, 2)
        self.assertIn('unrecognized arguments', err)
        status, _, err = self.run_main('--out', self.root / 'check')
        self.assertEqual(status, 2)
        self.assertIn('--run', err)


if __name__ == '__main__':
    unittest.main()
