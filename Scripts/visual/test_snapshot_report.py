"""The advisory report: a static offline page of changed pictures (19-38; 19-CONTEXT D-18, D-34), and its
flagged-only mode over run directories (19-44; D-37)."""
import contextlib
from html.parser import HTMLParser
import io
import json
from pathlib import Path
import re
import tempfile
import unittest

import snapshot_matrix
import snapshot_report

PNG = b'\x89PNG\r\n\x1a\n-picture'
HEADER = {'base': '1111111', 'head': '2222222', 'dirty': True, 'testTargetFiles': [], 'workers': 2,
          'simulators': {'phone': 'EhPanda iPhone Air (phase19)', 'pad': 'EhPanda iPad Pro 11-inch (M5) (phase19)'},
          'xcode': 'Xcode 27.0 (27A1)', 'slice': [{'device': 'phone', 'config': 'en-large'}],
          'passes': ['base', 'head1', 'head2']}


class Tags(HTMLParser):
    """Every start tag with its attributes, and all the text."""

    def __init__(self):
        super().__init__()
        self.tags, self.words = [], []

    def handle_starttag(self, tag, attrs):
        self.tags.append((tag, dict(attrs)))

    def handle_data(self, data):
        self.words.append(data)


def key(scenario, locale='en', size='large', orientation='portrait', family='iphone', theme='light'):
    return '__'.join((scenario, locale, size, orientation, family, theme))


class ReportCase(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.root = Path(self.directory.name)
        self.out = self.root / 'report'

    def picture(self, name):
        path = self.root / 'pictures' / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(PNG + name.encode())
        return str(path)

    def changed_row(self, coordinate, klass='beyond-tolerance', differing=10, region='pixels:0,0,2x2',
                    difference=True):
        return {'key': coordinate, 'class': klass, 'differingBytes': differing, 'region': region, 'largestStep': 9,
                'base': self.picture(f'base-{coordinate}.png'), 'head': self.picture(f'head-{coordinate}.png'),
                'difference': self.picture(f'difference-{coordinate}.png') if difference else None}

    def document(self, changed=(), added=(), removed=(), noisy=(), unrecorded=None, applicable=None, header=None,
                 counts=None):
        return {'schema': 1, 'header': header or dict(HEADER),
                'counts': counts or {'identical-digest': 7, 'identical-pixels': 2, 'within-tolerance': 3,
                                     'beyond-tolerance': len(changed), 'noise-floor': 4},
                'changed': list(changed), 'noisy': list(noisy),
                'added': [{'key': name, 'picture': self.picture(f'head-{name}.png')} for name in added],
                'removed': [{'key': name, 'picture': self.picture(f'base-{name}.png')} for name in removed],
                'unrecorded': unrecorded or {'base': {}, 'head1': {}, 'head2': {}}, 'notApplicable': applicable or {}}

    def render(self, document):
        return snapshot_report.render(document, self.out)

    def page(self):
        return (self.out / 'index.html').read_text()

    def parsed(self):
        parser = Tags()
        parser.feed(self.page())
        return parser

    def images(self):
        return sorted(str(path.relative_to(self.out)) for path in (self.out / 'img').rglob('*.png'))


class RowTests(ReportCase):
    def test_only_changed_rows_show_base_head_and_difference_inside_the_report(self):
        changed = key('home-populated', theme='dark')
        shown = self.render(self.document(changed=[self.changed_row(changed)]))
        self.assertEqual(shown, [changed])
        path = snapshot_matrix.key_path(changed)
        sources = [attributes['src'] for tag, attributes in self.parsed().tags if tag == 'img']
        self.assertEqual(sources, [f'img/base/{path}', f'img/head/{path}', f'img/difference/{path}'])
        for source in sources:
            self.assertEqual((self.out / source).read_bytes()[:8], PNG[:8])
        self.assertEqual(self.images(), sorted(sources))

    def test_added_and_removed_keys_show_their_one_picture_and_other_lists_none(self):
        added, removed, noisy = key('library-grid'), key('library-list'), key('home-populated', locale='ja')
        self.render(self.document(
            added=[added], removed=[removed], noisy=[{'key': noisy, 'reasons': ['flaky-in-head1']}],
            unrecorded={'base': {}, 'head1': {key('reader'): 'timeout: settle'}, 'head2': {}},
            applicable={key('library-sidebar'): 'Needs a regular width.'}))
        self.assertEqual(self.images(), sorted([f'img/added/{snapshot_matrix.key_path(added)}',
                                                f'img/removed/{snapshot_matrix.key_path(removed)}']))
        page = self.page()
        for expected in (noisy, 'flaky-in-head1', key('reader'), 'timeout: settle', key('library-sidebar'),
                         'Needs a regular width.'):
            self.assertIn(expected, page)

    def test_rows_keep_the_documents_order(self):
        first, second, third = key('b-scenario'), key('a-scenario'), key('c-scenario')
        shown = self.render(self.document(changed=[self.changed_row(name) for name in (first, second, third)]))
        self.assertEqual(shown, [first, second, third])
        page = self.page()
        self.assertLess(page.index(first), page.index(second))
        self.assertLess(page.index(second), page.index(third))

    def test_a_changed_row_without_a_difference_picture_says_so(self):
        name = key('home-populated')
        self.render(self.document(changed=[self.changed_row(name, klass='size-differs', differing=None, region=None,
                                                            difference=False)]))
        self.assertEqual(len(self.images()), 2)
        self.assertIn('no picture', self.page())
        self.assertIn('size-differs', self.page())

    def test_filters_cover_the_five_axes_with_an_inline_script(self):
        rows = [self.changed_row(key('home-populated', locale=locale, theme=theme))
                for locale in ('en', 'ja') for theme in ('light', 'dark')]
        self.render(self.document(changed=rows))
        parsed = self.parsed()
        axes = [attributes['data-axis'] for tag, attributes in parsed.tags if tag == 'select']
        self.assertEqual(axes, ['locale', 'size', 'device', 'orientation', 'appearance'])
        row = next(attributes for tag, attributes in parsed.tags
                   if attributes.get('data-key') == key('home-populated', locale='ja', theme='dark'))
        self.assertEqual((row['data-locale'], row['data-size'], row['data-device'], row['data-orientation'],
                          row['data-appearance']), ('ja', 'large', 'iphone', 'portrait', 'dark'))
        self.assertIn('row.hidden', self.page())
        self.assertEqual([attributes for tag, attributes in parsed.tags if tag == 'script'], [{}])


class HeaderTests(ReportCase):
    def test_the_header_names_both_commits_the_flag_simulators_xcode_slice_passes_workers_and_floor(self):
        self.render(self.document())
        words = ' '.join(self.parsed().words)
        for expected in ('1111111', '2222222', 'yes', 'phone=EhPanda iPhone Air (phase19)',
                         'pad=EhPanda iPad Pro 11-inch (M5) (phase19)', 'Xcode 27.0 (27A1)',
                         'config=en-large device=phone', 'base, head1, head2', '4 pictures differ between'):
            self.assertIn(expected, words)
        figures = re.findall(r'<th>([^<]+)</th><td>(\d+)</td>', self.page())
        self.assertIn(('identical-digest', '7'), figures)
        self.assertIn(('identical-pixels', '2'), figures)
        self.assertIn(('within-tolerance', '3'), figures)

    def test_equal_and_tolerated_pairs_are_counted_and_never_rows(self):
        self.render(self.document(changed=[self.changed_row(key('home-populated'))]))
        rows = [attributes['data-key'] for tag, attributes in self.parsed().tags if 'data-key' in attributes]
        self.assertEqual(rows, [key('home-populated')])

    def test_a_warning_banner_names_the_differing_test_target_files_sorted(self):
        header = dict(HEADER, testTargetFiles=['b/Second.swift', 'a/First.swift'])
        self.render(self.document(header=header))
        page = self.page()
        self.assertIn('role="alert"', page)
        self.assertLess(page.index('a/First.swift'), page.index('b/Second.swift'))
        self.assertLess(page.index('role="alert"'), page.index('<h1>'))

    def test_no_banner_without_differing_files(self):
        self.render(self.document())
        self.assertNotIn('role="alert"', self.page())

    def test_an_empty_run_says_no_changed_pictures_and_shows_no_rows(self):
        shown = self.render(self.document())
        self.assertEqual(shown, [])
        page = self.page()
        self.assertIn('No changed pictures.', page)
        self.assertNotIn('<select', page)
        self.assertEqual([attributes for tag, attributes in self.parsed().tags if tag in ('img', 'figure')], [])


class SafetyTests(ReportCase):
    def test_the_page_loads_nothing_from_the_network(self):
        self.render(self.document(changed=[self.changed_row(key('home-populated'))], added=[key('library-grid')]))
        page = self.page()
        self.assertNotIn('<link', page)
        self.assertIsNone(re.search(r'<script[^>]*\bsrc=', page))
        self.assertNotIn('url(', page)
        for tag, attributes in self.parsed().tags:
            for name in ('src', 'href'):
                value = attributes.get(name) or ''
                self.assertNotRegex(value, r'^(https?:)?//', f'{tag} {name}={value}')
        self.assertNotRegex(page, r'https?://')

    def test_every_text_is_escaped(self):
        nasty = '<b>&"\'x'
        name = key('home<b>&"\'populated')
        self.render(self.document(
            changed=[self.changed_row(name)], noisy=[{'key': key('noisy&'), 'reasons': [nasty]}],
            unrecorded={'base': {key('lost'): f'error: {nasty}'}, 'head1': {}, 'head2': {}},
            applicable={key('fixed'): nasty}, header=dict(HEADER, xcode=nasty, testTargetFiles=[f'File{nasty}.swift'])))
        page = self.page()
        self.assertNotIn('<b>', page)
        self.assertNotIn('File<', page)
        self.assertIn('&lt;b&gt;&amp;&quot;&#x27;x', page)
        self.assertIn('home&lt;b&gt;&amp;&quot;&#x27;populated', page)
        self.assertIn('src="img/base/iphone/en/large/home&lt;b&gt;&amp;&quot;&#x27;populated/', page)

    def test_a_key_that_would_leave_the_report_directory_fails(self):
        name = key('escape', family='../..')
        with self.assertRaises(snapshot_report.ReportError):
            self.render(self.document(changed=[self.changed_row(name)]))
        self.assertEqual([path for path in self.root.rglob('*.png') if 'pictures' not in path.parts], [])

    def test_a_key_that_is_not_a_coordinate_fails(self):
        with self.assertRaises(snapshot_report.ReportError):
            self.render(self.document(added=['not-a-key']))

    def test_one_document_gives_the_same_bytes_and_replaces_an_older_picture_directory(self):
        document = self.document(changed=[self.changed_row(key('home-populated'))], added=[key('library-grid')],
                                 noisy=[{'key': key('z'), 'reasons': ['b', 'a']}])
        self.render(document)
        first = self.page()
        stale = self.out / 'img/base/stale.png'
        stale.write_bytes(b'old')
        self.render(document)
        self.assertEqual(self.page(), first)
        self.assertFalse(stale.exists())

    def test_lists_are_written_sorted_whatever_the_documents_order(self):
        names = [key('c-scenario'), key('a-scenario'), key('b-scenario')]
        self.render(self.document(added=names, noisy=[{'key': name, 'reasons': ['z', 'a']} for name in names]))
        page = self.page()
        added = page.split('<h2>Added</h2>')[1].split('<h2>')[0]
        self.assertEqual(re.findall(r'data-key="([^"]+)"', added), sorted(names))
        noisy = page.split('<h2>Noisy')[1].split('<h2>')[0]
        self.assertEqual(re.findall(r'<code>([^<]+)</code>', noisy), sorted(names))
        self.assertIn('a, z', noisy)

    def test_no_name_of_a_removed_tool_remains_in_the_report_source(self):
        source = (Path(__file__).resolve().parent / 'snapshot_report.py').read_text().lower()
        removed = ('aggregate', 'shard', 'snapshot_publish', 'fingerprints', 'packet', 'candidate')  # v1-absence-guard
        for name in removed:
            self.assertNotIn(name, source)


class CommandLineTests(ReportCase):
    def run_main(self, *args):
        out, err = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            status = snapshot_report.main([str(arg) for arg in args])
        return status, out.getvalue(), err.getvalue()

    def test_writes_the_report_from_an_advisory_file(self):
        (self.root / 'advisory.json').write_text(json.dumps(self.document(
            changed=[self.changed_row(key('home-populated'))])))
        status, out, err = self.run_main('--advisory', self.root / 'advisory.json', '--out', self.out)
        self.assertEqual(status, 0, err)
        self.assertIn('1 changed pictures', out)
        self.assertTrue((self.out / 'index.html').is_file())

    def test_an_empty_document_still_writes_a_report(self):
        (self.root / 'advisory.json').write_text(json.dumps(self.document()))
        status, out, err = self.run_main('--advisory', self.root / 'advisory.json', '--out', self.out)
        self.assertEqual(status, 0, err)
        self.assertIn('0 changed pictures', out)
        self.assertIn('No changed pictures.', self.page())

    def test_a_missing_or_malformed_document_exits_1(self):
        status, _, err = self.run_main('--advisory', self.root / 'none.json', '--out', self.out)
        self.assertEqual(status, 1)
        self.assertIn('none.json', err)
        (self.root / 'bad.json').write_text('{"schema": 1}')
        status, _, err = self.run_main('--advisory', self.root / 'bad.json', '--out', self.out)
        self.assertEqual(status, 1)
        self.assertIn('not an advisory document of schema 1', err)
        (self.root / 'broken.json').write_text(json.dumps(dict(self.document(), changed=[{'key': key('x')}])))
        status, _, err = self.run_main('--advisory', self.root / 'broken.json', '--out', self.out)
        self.assertEqual(status, 1)
        self.assertIn('malformed document', err)

    def test_the_old_options_are_gone(self):
        for option in ('--aggregate', '--pictures', '--packet'):
            with self.subTest(option=option), self.assertRaises(SystemExit), contextlib.redirect_stderr(io.StringIO()):
                snapshot_report.main([option, 'x', '--advisory', 'a', '--out', 'o'])


class FlaggedTests(ReportCase):
    """`--run DIR... --flags FILE --flagged-only --out DIR`: only the flagged pictures of the runs."""

    def run_directory(self, name, keys):
        directory = self.root / name
        directory.mkdir()
        for coordinate in keys:
            picture = directory / snapshot_matrix.key_path(coordinate)
            picture.parent.mkdir(parents=True, exist_ok=True)
            picture.write_bytes(PNG + coordinate.encode())
        (directory / 'results.jsonl').write_text(''.join(
            json.dumps({'key': coordinate, 'status': 'recorded', 'sha256': coordinate}) + '\n' for coordinate in keys))
        return directory

    def write_flags(self, flags):
        path = self.root / 'flags.json'
        path.write_text(json.dumps(flags))
        return path

    def run_main(self, *args):
        out, err = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            try:
                status = snapshot_report.main([str(arg) for arg in args])
            except SystemExit as error:
                status = error.code
        return status, out.getvalue(), err.getvalue()

    def test_only_the_flagged_keys_get_a_picture_with_their_notes_and_counts_by_check(self):
        flat, placeholder, fine = key('flat'), key('card', family='ipad'), key('fine')
        phone = self.run_directory('phone', [flat, fine])
        pad = self.run_directory('pad', [placeholder])
        flags = self.write_flags({flat: 'uniform: deviation 0.40; truncated: Long tit…',
                                  placeholder: 'placeholder: 80x113 at 10,20'})
        status, out, err = self.run_main('--run', phone, '--run', pad, '--flags', flags, '--flagged-only',
                                         '--out', self.out)
        self.assertEqual(status, 0, err)
        self.assertIn('2 flagged pictures', out)
        self.assertEqual(self.images(), sorted([f'img/flagged/{snapshot_matrix.key_path(flat)}',
                                                f'img/flagged/{snapshot_matrix.key_path(placeholder)}']))
        page = self.page()
        self.assertEqual(re.findall(r'data-key="([^"]+)"', page), sorted([flat, placeholder]))
        self.assertIn('uniform: deviation 0.40; truncated: Long tit…', page)
        self.assertIn('<tr><th>Pictures checked</th><td>3</td></tr>', page)
        self.assertIn('<tr><th>Pictures flagged</th><td>2</td></tr>', page)
        for name, count in (('uniform', 1), ('truncated', 1), ('placeholder', 1)):
            self.assertIn(f'<tr><th>{name}</th><td>{count}</td></tr>', page)
        self.assertNotIn('<th>untranslated</th>', page)

    def test_flag_notes_and_keys_are_escaped(self):
        name = key('flat')
        phone = self.run_directory('phone', [name])
        flags = self.write_flags({name: 'truncated: <b>&"\'x'})
        status, _, err = self.run_main('--run', phone, '--flags', flags, '--flagged-only', '--out', self.out)
        self.assertEqual(status, 0, err)
        self.assertNotIn('<b>', self.page())
        self.assertIn('truncated: &lt;b&gt;&amp;&quot;&#x27;x', self.page())

    def test_an_empty_flags_file_says_nothing_flagged(self):
        phone = self.run_directory('phone', [key('fine')])
        status, out, err = self.run_main('--run', phone, '--flags', self.write_flags({}), '--flagged-only',
                                         '--out', self.out)
        self.assertEqual(status, 0, err)
        self.assertIn('0 flagged pictures', out)
        self.assertIn('Nothing flagged.', self.page())
        self.assertEqual(self.images(), [])
        self.assertEqual(re.findall(r'data-key="', self.page()), [])

    def test_the_page_loads_nothing_from_the_network_and_is_the_same_each_time(self):
        name = key('flat')
        phone = self.run_directory('phone', [name])
        flags = self.write_flags({name: 'uniform: x'})
        arguments = ('--run', phone, '--flags', flags, '--flagged-only', '--out', self.out)
        self.run_main(*arguments)
        first = self.page()
        stale = self.out / 'img/flagged/stale.png'
        stale.write_bytes(b'old')
        self.run_main(*arguments)
        self.assertEqual(self.page(), first)
        self.assertFalse(stale.exists())
        self.assertNotRegex(first, r'https?://')
        self.assertNotIn('<link', first)

    def test_a_flagged_key_no_run_recorded_a_missing_results_file_and_a_repeated_key_exit_1(self):
        phone = self.run_directory('phone', [key('flat')])
        status, _, err = self.run_main('--run', phone, '--flags', self.write_flags({key('lost'): 'uniform: x'}),
                                       '--flagged-only', '--out', self.out)
        self.assertEqual(status, 1)
        self.assertIn(key('lost'), err)
        empty = self.root / 'empty'
        empty.mkdir()
        status, _, err = self.run_main('--run', empty, '--flags', self.write_flags({}), '--flagged-only',
                                       '--out', self.out)
        self.assertEqual(status, 1)
        self.assertIn('no results.jsonl', err)
        again = self.run_directory('again', [key('flat')])
        status, _, err = self.run_main('--run', phone, '--run', again, '--flags', self.write_flags({}),
                                       '--flagged-only', '--out', self.out)
        self.assertEqual(status, 1)
        self.assertIn(key('flat'), err)
        status, _, err = self.run_main('--run', phone, '--flags', self.root / 'none.json', '--flagged-only',
                                       '--out', self.out)
        self.assertEqual(status, 1)
        self.assertIn('none.json', err)

    def test_the_two_modes_do_not_mix_and_neither_is_optional(self):
        phone = self.run_directory('phone', [key('flat')])
        flags = self.write_flags({})
        (self.root / 'advisory.json').write_text(json.dumps(self.document()))
        for arguments in (('--advisory', self.root / 'advisory.json', '--run', phone),
                          ('--advisory', self.root / 'advisory.json', '--flagged-only'),
                          ('--run', phone, '--flags', flags),
                          ('--run', phone, '--flagged-only'),
                          ('--flags', flags, '--flagged-only'),
                          ()):
            with self.subTest(arguments=arguments):
                status, _, _ = self.run_main(*arguments, '--out', self.out)
                self.assertEqual(status, 2)


if __name__ == '__main__':
    unittest.main()
