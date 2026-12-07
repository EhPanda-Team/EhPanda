#!/usr/bin/env python3
"""Names why a daily live check run did not finish, from its result bundle and its partial `results.json`
(19-48; 19-CONTEXT D-22).

    failure_class.py [--summary FILE] [--build FILE] [--results FILE]
    failure_class.py --complete --results FILE

`--summary` is `xcrun xcresulttool get test-results summary --path <bundle>`, `--build` is `... get build-results ...`
and `--results` is the `results.json` the test rewrites after each page. A file that is missing or cannot be read is
treated as absent. The one line printed is built only from the fixed vocabulary below, never from anything read from
a file:

    class=<class> recorded=<n>/<total> stopped-in=<page or none>

The repository and its logs are public and a failing request logs its URL, so the log, the failure messages, the
bundle and the page text are never printed or uploaded: a message is matched against a pattern and only the class
that pattern stands for is kept.

Classes, in the order they are checked:

- `no-result-bundle`: neither document could be read, so xcodebuild ended before it wrote a bundle.
- `build-failed`: the build results hold errors or a failed status.
- `runner-never-started`: a failure says the test runner never connected (the lifecycle classifier's `runner-start`
  messages), so no test code had run.
- `test-crashed`: a failure says the test (or its runner) crashed with a signal.
- `time-allowance`: a failure says the test exceeded its execution time allowance, which for this check is a page read
  that never returned.
- `test-failed`: any other failed test.
- `no-failure-recorded`: the bundle holds no failure although the run did not complete.
- `finished`: every page is recorded and the bundle holds no failure (not a failure at all).

`stopped-in` is the page after the last one recorded: the pages are read in a fixed order, so it is the page the run
was in when it stopped (`none` when every page is recorded).
"""
import argparse
import json
import re
import sys

# The pages in the order the check reads them, then the pages it skips; mirrored from report_issues.py.
PAGES = ('frontPage', 'search', 'popular', 'toplists', 'gallery', 'reader', 'readerImage', 'tagSuggestions',
         'reportForm', 'watched', 'favorites', 'exhentai')

CLASSES = ('no-result-bundle', 'build-failed', 'runner-never-started', 'test-crashed', 'time-allowance',
           'test-failed', 'no-failure-recorded', 'finished')

RUNNER_NEVER_STARTED = (
    re.compile(r'The test runner hung before establishing connection\.?'),
    re.compile(r'The test runner exited with code -?\d+ before establishing connection\.?'),
    re.compile(r'Failed to establish communication with the test runner\.?'),
)
CRASHED = re.compile(r'.*\bcrashed\b.*', re.DOTALL)
TIME_ALLOWANCE = re.compile(r'.*exceeded execution time allowance.*', re.DOTALL)


def read_json(path):
    """The document in `path`, or None when it is missing or not JSON."""
    if not path:
        return None
    try:
        with open(path, encoding='utf-8') as handle:
            return json.load(handle)
    except (OSError, ValueError):
        return None


def failure_texts(summary):
    """The failure messages of a `test-results summary` document."""
    if not isinstance(summary, dict):
        return []
    failures = summary.get('testFailures')
    if not isinstance(failures, list):
        return []
    return [each['failureText'].strip() for each in failures
            if isinstance(each, dict) and isinstance(each.get('failureText'), str)]


def build_failed(build):
    if not isinstance(build, dict):
        return False
    errors = build.get('errorCount')
    return build.get('status') == 'failed' or (isinstance(errors, int) and errors > 0)


def recorded_pages(results):
    """The page names a results document records, in order, while they are the check's own pages in its own order;
    anything else (an unknown name, a different order) ends the count, so no file content reaches the output."""
    if not isinstance(results, dict) or not isinstance(results.get('pages'), list):
        return []
    found = []
    for position, each in enumerate(results['pages']):
        name = each.get('page') if isinstance(each, dict) else None
        if position >= len(PAGES) or name != PAGES[position]:
            break
        found.append(name)
    return found


def classify(summary, build, results):
    """`(class, recorded page names)` for the run these documents describe."""
    recorded = recorded_pages(results)
    complete = len(recorded) == len(PAGES)
    texts = failure_texts(summary)
    if summary is None and build is None:
        return 'no-result-bundle', recorded
    if build_failed(build):
        return 'build-failed', recorded
    if any(pattern.fullmatch(text) for text in texts for pattern in RUNNER_NEVER_STARTED):
        return 'runner-never-started', recorded
    if any(CRASHED.fullmatch(text) for text in texts):
        return 'test-crashed', recorded
    if any(TIME_ALLOWANCE.fullmatch(text) for text in texts):
        return 'time-allowance', recorded
    if texts or (isinstance(summary, dict) and summary.get('result') == 'Failed'):
        return 'test-failed', recorded
    if complete:
        return 'finished', recorded
    return 'no-failure-recorded', recorded


def line(summary, build, results):
    name, recorded = classify(summary, build, results)
    stopped = PAGES[len(recorded)] if len(recorded) < len(PAGES) else 'none'
    return f'class={name} recorded={len(recorded)}/{len(PAGES)} stopped-in={stopped}'


def main(arguments):
    parser = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    parser.add_argument('--summary')
    parser.add_argument('--build')
    parser.add_argument('--results')
    parser.add_argument('--complete', action='store_true',
                        help='print nothing; exit 0 only when `--results` records every page in order')
    options = parser.parse_args(arguments)
    if options.complete:
        return 0 if len(recorded_pages(read_json(options.results))) == len(PAGES) else 1
    print(line(read_json(options.summary), read_json(options.build), read_json(options.results)))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
