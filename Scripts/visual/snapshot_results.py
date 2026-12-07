#!/usr/bin/env python3
"""Reads a capture run's `results.jsonl`: which keys it recorded and which it could not.

A run directory holds one JSON line per key and attempt (`key`, `status`, and for a recorded key its `sha256`). The
readers here only read; they write nothing into the repository or the run directory.
"""

import json

UNRECORDED = ('timeout', 'error')


class ResultsError(ValueError):
    """The run's `results.jsonl` is missing or has a line that is not a result."""


def lines(directory):
    """`[(line, number)]` of every result line of the run in `directory`, in file order."""
    results = directory / 'results.jsonl'
    if not results.is_file():
        raise ResultsError(f'{results}: no results.jsonl')
    found = []
    for number, text in enumerate(results.read_text().splitlines(), start=1):
        if not text.strip():
            continue
        try:
            line = json.loads(text)
        except json.JSONDecodeError as error:
            raise ResultsError(f'{results}:{number}: not JSON ({error.msg})') from error
        if not isinstance(line, dict) or not isinstance(line.get('key'), str):
            raise ResultsError(f'{results}:{number}: not a result line (no key)')
        found.append((line, number))
    return found


def recorded_lines(directory):
    """`{key: {digests}}` of the run's `recorded` lines."""
    recorded = {}
    for line, _ in lines(directory):
        if line.get('status') == 'recorded':
            recorded.setdefault(line['key'], set()).add(line.get('sha256') or '')
    return recorded


def unrecorded_lines(directory):
    """`{key: line}` of the run's last `timeout` or `error` line per key it never recorded."""
    recorded, ended = set(), {}
    for line, _ in lines(directory):
        if line.get('status') == 'recorded':
            recorded.add(line['key'])
        elif line.get('status') in UNRECORDED:
            ended[line['key']] = line
    return {key: line for key, line in ended.items() if key not in recorded}
