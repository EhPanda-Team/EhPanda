#!/usr/bin/env python3
"""A static offline report of an advisory base-versus-head snapshot document, or of the flagged pictures of capture
runs (19-CONTEXT D-18, D-34, D-37).

Two modes, each writing `DIR/index.html` and the pictures it shows under `DIR/img/`.

Advisory: `snapshot_variation.py advisory` writes the document; `--advisory FILE --out DIR` renders it. Only the
changed pictures are shown, each as base, head and difference, in the document's order (the size of the change,
largest first). A key that exists on one side only (`added` or `removed`) shows its one picture. Noisy keys, keys a
run could not record and not-applicable coordinates are listed with their reasons and no picture. Pairs with equal
digests or pixels and pairs within tolerance are only counted in the header, which also names both commits, the dirty
flag, the simulators, Xcode, the slice, the passes, the worker count and the noise-floor count. When test-target
sources differ between the two commits, a warning banner at the top names the files: the pictures may then differ
for a reason that is not the app's.

Only the pictures shown are copied, into `<out>/img/<kind>/` (an earlier `img` directory there is replaced, so one
document always gives the same page and the same files). The page loads nothing from the network: no stylesheet,
script, font or image leaves the report directory. Every text goes through `html.escape`. The command exits 1 when the
document cannot be read or a key would place a picture outside the report; no picture outcome fails it.

Flagged only (the acceptance pass, D-37): `--run DIR [--run DIR ...] --flags FILE --flagged-only --out DIR` takes the
pictures of the capture runs' `results.jsonl` `recorded` lines (each at its baseline path under its run directory) and
`snapshot_precheck.py`'s `flags.json`. Only the flagged pictures are shown, each with its flag notes, in key order;
the page counts the flags by check and the pictures checked. An empty `flags.json` renders a "nothing flagged"
section. A flagged key no run recorded, a run without `results.jsonl` and a key recorded by two runs exit 1.
"""

import argparse
import html
import json
from pathlib import Path
import shutil
import sys

import snapshot_matrix
import snapshot_precheck
import snapshot_results

AXES = (('locale', 'Language', snapshot_matrix.LOCALES), ('size', 'Text size', snapshot_matrix.SIZES),
        ('device', 'Device', snapshot_matrix.FAMILIES), ('orientation', 'Orientation', snapshot_matrix.ORIENTATIONS),
        ('appearance', 'Appearance', snapshot_matrix.THEMES))
STYLE = '''
body { font: 14px -apple-system, system-ui, sans-serif; margin: 24px; color: #1d1d1f; background: #fff; }
h1 { font-size: 22px; } h2 { font-size: 18px; margin-top: 32px; } h3 { font-size: 15px; margin: 20px 0 6px; }
table { border-collapse: collapse; } td, th { border: 1px solid #d2d2d7; padding: 4px 8px; text-align: left; }
.filters { position: sticky; top: 0; background: #fff; padding: 8px 0; border-bottom: 1px solid #d2d2d7; }
.filters label { margin-right: 16px; }
.warning { border: 2px solid #b3261e; padding: 8px 12px; margin: 0 0 16px; color: #b3261e; }
.row { margin: 8px 0 16px; } .row code { font-size: 12px; }
.pictures { display: flex; gap: 12px; align-items: flex-start; flex-wrap: wrap; }
figure { margin: 0; } figcaption { font-size: 12px; color: #6e6e73; }
img { width: 240px; border: 1px solid #d2d2d7; } .absent { width: 240px; color: #6e6e73; font-style: italic; }
.status { font-weight: 600; }
'''
SCRIPT = '''
function applyFilters() {
  const chosen = {};
  document.querySelectorAll('select[data-axis]').forEach(select => { chosen[select.dataset.axis] = select.value; });
  document.querySelectorAll('.row[data-key]').forEach(row => {
    row.hidden = Object.entries(chosen).some(([axis, value]) => value !== '' && row.dataset[axis] !== value);
  });
}
document.querySelectorAll('select[data-axis]').forEach(select => select.addEventListener('change', applyFilters));
'''
FIELDS = ('schema', 'header', 'counts', 'changed', 'noisy', 'added', 'removed', 'unrecorded', 'notApplicable')


class ReportError(Exception):
    """The document cannot be rendered; the message is the one problem."""


def text(value):
    return html.escape(str(value))


def parse_key(key):
    """`{scenario, locale, size, orientation, device, appearance}` of a coordinate key."""
    try:
        scenario, locale, size, orientation, family, theme = key.split('__')
    except ValueError as error:
        raise ReportError(f'{key}: not a coordinate key') from error
    return {'scenario': scenario, 'locale': locale, 'size': size, 'orientation': orientation, 'device': family,
            'appearance': theme}


def copy_picture(source, kind, key, out):
    """Copies a picture into `<out>/img/<kind>/<baseline path of the key>`; returns its path relative to the report,
    or `None` when there is no picture."""
    parse_key(key)
    if not source or not Path(source).is_file():
        return None
    relative = f'img/{kind}/{snapshot_matrix.key_path(key)}'
    target = (out / relative).resolve()
    if (out / 'img').resolve() not in target.parents:
        raise ReportError(f'{key}: its picture would land outside the report')
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(source, target)
    return relative


def figure(caption, source):
    body = (f'<img src="{text(source)}" alt="{text(caption)}" loading="lazy">' if source
            else '<div class="absent">no picture</div>')
    return f'<figure>{body}<figcaption>{text(caption)}</figcaption></figure>'


def row_html(key, label, figures):
    """One filterable row: the key, a label and its figures, `[(caption, relative path or None)]`."""
    axes = parse_key(key)
    data = ' '.join(f'data-{axis}="{text(axes[axis])}"' for axis, _, _ in AXES)
    return (f'<div class="row" data-key="{text(key)}" {data}><div><code>{text(key)}</code> '
            f'<span class="status">{text(label)}</span></div><div class="pictures">'
            + ''.join(figure(caption, source) for caption, source in figures) + '</div></div>')


def filters_html():
    parts = ['<div class="filters">']
    for axis, label, values in AXES:
        options = ''.join(f'<option value="{text(value)}">{text(value)}</option>' for value in values)
        parts.append(f'<label>{label} <select data-axis="{axis}"><option value="">All</option>{options}</select>'
                     '</label>')
    parts.append('</div>')
    return ''.join(parts)


def describe(value):
    """A header value as one line of text: lists in their order, mappings as `name=value` in name order."""
    if isinstance(value, dict):
        return ' '.join(f'{name}={describe(found)}' for name, found in sorted(value.items()))
    if isinstance(value, (list, tuple)):
        return ', '.join(describe(found) for found in value)
    if isinstance(value, bool):
        return 'yes' if value else 'no'
    return str(value)


def warning_html(files):
    if not files:
        return ''
    items = ''.join(f'<li><code>{text(name)}</code></li>' for name in sorted(files))
    return ('<div class="warning" role="alert"><strong>Test-target sources differ between base and head.</strong> '
            f'A picture may differ for that reason and not because of the app. Files:<ul>{items}</ul></div>')


def header_html(document):
    header, counts = document['header'], document['counts']
    lines = [('Base', header['base']), ('Head', header['head']), ('Uncommitted changes in head', header['dirty']),
             ('Simulators', header['simulators']), ('Xcode', header['xcode']), ('Slice', header['slice']),
             ('Passes', header['passes']), ('Workers', header['workers']),
             ('Noise floor', f"{counts.get('noise-floor', 0)} pictures differ between the two head passes")]
    rows = ''.join(f'<tr><th>{text(name)}</th><td>{text(describe(value))}</td></tr>' for name, value in lines)
    figures = ''.join(f'<tr><th>{text(name)}</th><td>{text(count)}</td></tr>' for name, count in sorted(counts.items()))
    return (f'<h1>Snapshot advisory report</h1><table>{rows}</table>'
            f'<h2>Counts</h2><table>{figures}</table>')


def changed_html(document, out):
    rows = []
    for row in document['changed']:
        key = row['key']
        measure = row.get('differingBytes')
        label = row['class'] if measure is None else f"{row['class']}, {measure} differing bytes"
        if row.get('region'):
            label += f", {row['region']}"
        rows.append(row_html(key, label, [
            ('Base', copy_picture(row['base'], 'base', key, out)),
            ('Head', copy_picture(row['head'], 'head', key, out)),
            ('Difference', copy_picture(row['difference'], 'difference', key, out))]))
    body = ''.join(rows) if rows else '<p>No changed pictures.</p>'
    return f'<h2>Changed pictures</h2>{body}'


def one_sided_html(document, out, kind, title, caption, note):
    rows = [row_html(row['key'], kind, [(caption, copy_picture(row['picture'], kind, row['key'], out))])
            for row in sorted(document[kind], key=lambda row: row['key'])]
    return f'<h2>{title}</h2><p>{note}</p>' + (''.join(rows) if rows else '<p>None.</p>')


def table_html(title, heads, rows):
    if not rows:
        return f'<h2>{text(title)}</h2><p>None.</p>'
    head = ''.join(f'<th>{text(name)}</th>' for name in heads)
    body = ''.join('<tr>' + ''.join(f'<td>{cell}</td>' for cell in row) + '</tr>' for row in rows)
    return f'<h2>{text(title)}</h2><table><tr>{head}</tr>{body}</table>'


def noisy_html(document):
    rows = [(f'<code>{text(row["key"])}</code>', text(', '.join(sorted(row['reasons']))))
            for row in sorted(document['noisy'], key=lambda row: row['key'])]
    return table_html('Noisy (not counted as changed)', ('Coordinate', 'Evidence'), rows)


def unrecorded_html(document):
    rows = [(text(name), f'<code>{text(key)}</code>', text(why))
            for name in sorted(document['unrecorded']) for key, why in sorted(document['unrecorded'][name].items())]
    return table_html('Not recorded by a pass', ('Pass', 'Coordinate', 'Reason'), rows)


def not_applicable_html(document):
    rows = [(f'<code>{text(key)}</code>', text(why)) for key, why in sorted(document['notApplicable'].items())]
    return table_html('Not applicable', ('Coordinate', 'Reason'), rows)


def render(document, out):
    """Writes `<out>/index.html` and the pictures it shows; returns the changed keys shown, in page order."""
    absent = [name for name in FIELDS if name not in document]
    if absent or document['schema'] != 1:
        raise ReportError(f'not an advisory document of schema 1 (missing: {", ".join(absent) or "none"})')
    out.mkdir(parents=True, exist_ok=True)
    if (out / 'img').exists():
        shutil.rmtree(out / 'img')
    sections = [changed_html(document, out),
                one_sided_html(document, out, 'added', 'Added', 'Head', 'Keys only the head run recorded.'),
                one_sided_html(document, out, 'removed', 'Removed', 'Base', 'Keys only the base run recorded.'),
                noisy_html(document), unrecorded_html(document), not_applicable_html(document)]
    shown = any(document[name] for name in ('changed', 'added', 'removed'))
    page = ('<!DOCTYPE html><html lang="en"><head><meta charset="utf-8">'
            '<meta name="viewport" content="width=device-width, initial-scale=1">'
            f'<title>Snapshot advisory report</title><style>{STYLE}</style></head><body>'
            f'{warning_html(document["header"]["testTargetFiles"])}{header_html(document)}'
            f'{filters_html() if shown else ""}{"".join(sections)}<script>{SCRIPT}</script></body></html>\n')
    (out / 'index.html').write_text(page)
    return [row['key'] for row in document['changed']]


def read_flags(path):
    """`{key: "check: detail; ..."}` of a pre-check's `flags.json`."""
    try:
        flags = json.loads(path.read_text())
    except (OSError, json.JSONDecodeError) as error:
        raise ReportError(f'{path}: {error}') from error
    if not isinstance(flags, dict) or not all(isinstance(key, str) and isinstance(note, str)
                                              for key, note in flags.items()):
        raise ReportError(f'{path}: not a flags file ({{key: note}})')
    return flags


def run_pictures(directories):
    """`{key: path}` of the pictures the run directories recorded; a key two of them recorded fails."""
    found, home = {}, {}
    for directory in directories:
        try:
            recorded = snapshot_results.recorded_lines(directory)
        except snapshot_results.ResultsError as error:
            raise ReportError(str(error)) from error
        for key in sorted(recorded):
            if key in home:
                raise ReportError(f'{key}: recorded in both {home[key]} and {directory}')
            home[key], found[key] = directory, directory / snapshot_matrix.key_path(key)
    return found


def flag_checks(note):
    """The names of the checks in a flag note, in note order; a segment counts when it starts with a known check."""
    names = []
    for segment in note.split('; '):
        name = segment.split(': ', 1)[0]
        if name in snapshot_precheck.CHECKS:
            names.append(name)
    return names


def flagged_header_html(flags, pictures):
    counts = {name: sum(1 for note in flags.values() if name in flag_checks(note)) for name in snapshot_precheck.CHECKS}
    rows = [('Pictures checked', len(pictures)), ('Pictures flagged', len(flags))]
    figures = ''.join(f'<tr><th>{text(name)}</th><td>{count}</td></tr>' for name, count in counts.items() if count)
    return ('<h1>Flagged pictures report</h1><table>'
            + ''.join(f'<tr><th>{text(name)}</th><td>{text(value)}</td></tr>' for name, value in rows) + '</table>'
            + '<h2>Flags by check</h2>' + (f'<table>{figures}</table>' if figures else '<p>None.</p>'))


def render_flagged(flags, pictures, out):
    """Writes `<out>/index.html` and the flagged pictures it shows; returns the flagged keys shown, in page order.
    `pictures` is `{key: path}` of what the runs recorded."""
    for key in flags:
        parse_key(key)
        if key not in pictures:
            raise ReportError(f'{key}: flagged, but no run recorded it')
    out.mkdir(parents=True, exist_ok=True)
    if (out / 'img').exists():
        shutil.rmtree(out / 'img')
    rows = [row_html(key, flags[key], [('Flagged', copy_picture(pictures[key], 'flagged', key, out))])
            for key in sorted(flags)]
    body = ''.join(rows) if rows else '<p>Nothing flagged.</p>'
    page = ('<!DOCTYPE html><html lang="en"><head><meta charset="utf-8">'
            '<meta name="viewport" content="width=device-width, initial-scale=1">'
            f'<title>Flagged pictures report</title><style>{STYLE}</style></head><body>'
            f'{flagged_header_html(flags, pictures)}{filters_html() if rows else ""}'
            f'<h2>Flagged pictures</h2>{body}<script>{SCRIPT}</script></body></html>\n')
    (out / 'index.html').write_text(page)
    return sorted(flags)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--advisory', type=Path, help="snapshot_variation.py's advisory document")
    parser.add_argument('--run', type=Path, action='append', metavar='DIR',
                        help="a capture run's output directory (repeatable; with --flags and --flagged-only)")
    parser.add_argument('--flags', type=Path, help="snapshot_precheck.py's flags.json")
    parser.add_argument('--flagged-only', action='store_true', help='show only the flagged pictures of the runs')
    parser.add_argument('--out', type=Path, required=True)
    args = parser.parse_args(argv)
    flagged = (args.run, args.flags, args.flagged_only)
    if args.advisory and any(flagged):
        parser.error('--advisory cannot be combined with --run, --flags or --flagged-only')
    if not args.advisory and not all(flagged):
        parser.error('give --advisory, or --run, --flags and --flagged-only together')
    try:
        if args.advisory:
            try:
                document = json.loads(args.advisory.read_text())
            except (OSError, json.JSONDecodeError) as error:
                raise ReportError(f'{args.advisory}: {error}') from error
            if not isinstance(document, dict):
                raise ReportError(f'{args.advisory}: not an advisory document')
            try:
                shown = render(document, args.out)
            except (KeyError, TypeError, AttributeError) as error:
                raise ReportError(f'{args.advisory}: malformed document ({type(error).__name__}: {error})') from error
        else:
            pictures = run_pictures(args.run)
            shown = render_flagged(read_flags(args.flags), pictures, args.out)
    except ReportError as error:
        print(error, file=sys.stderr)
        return 1
    print(f'{args.out / "index.html"}: {len(shown)} {"changed" if args.advisory else "flagged"} pictures')
    return 0


if __name__ == '__main__':
    sys.exit(main())
