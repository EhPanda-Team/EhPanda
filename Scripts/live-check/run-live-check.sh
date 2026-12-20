#!/bin/bash
# The daily live-parsing check's one entry point for both runners (19-15; 19-CONTEXT D-20 to D-25).
#
#   run-live-check.sh --mode hosted|local [--dry-run] [--gh PATH] [--repo OWNER/NAME] [--output DIR]
#                     [--state-dir DIR] [--simulator NAME] [--results FILE]
#
# It builds and runs the LiveCheck test plan's DailyLiveCheckTests, which writes results.json, then hands that file
# to report_issues.py with the previous runs' results:
# - hosted: the last two successful runs' `live-check-results` artifacts, read with `gh run list` / `gh run download`;
# - local: the state directory ($HOME/Library/Application Support/EhPanda live check/), which holds result files
#   only and keeps the last three. In local mode the script first waits up to 2 h for any other xcodebuild to finish
#   (one xcodebuild at a time on a machine, .planning/codebase/TESTING.md), and otherwise skips the day with a note.
#
# The xcodebuild console log is discarded except its final status line: the URL loading system logs a failed
# request with its URL, and the hosted run's log is public (D-22). When the run does not finish (a failed build, a
# runner that never started, a crash, the time allowance), the one line printed is a failure class and the pages
# recorded so far (failure_class.py), read from the result bundle, which stays in the script's temporary folder and
# is deleted with it; the same line is written to failure-class.txt in the output folder. `--dry-run` passes through to the reporter, which
# then only lists issues; a dry run also leaves the state directory unchanged. `--results FILE` skips the build and
# test and reports an existing results file. `--gh` names the gh to use (tests pass fake-gh/gh).
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$SCRIPT_DIR/../.." && pwd)
REPORTER="$SCRIPT_DIR/report_issues.py"

MODE=
DRY_RUN=
GH=gh
REPO=${EHPANDA_LIVE_CHECK_REPO:-${GITHUB_REPOSITORY:-}}
OUTPUT=
STATE_DIR="$HOME/Library/Application Support/EhPanda live check"
SIMULATOR=
RESULTS=
WAIT_SECONDS=${EHPANDA_LIVE_CHECK_WAIT_SECONDS:-7200}
KEEP_RESULTS=3
PREVIOUS_RUNS=2

note() {
    printf '%s live check: %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$*"
}

usage() {
    sed -n '4,5p' "$0" | sed 's/^# *//' >&2
    exit 64
}

while [ $# -gt 0 ]; do
    case "$1" in
        --mode)
            MODE=${2:-}; shift 2
            ;;
        --dry-run)
            DRY_RUN=1; shift
            ;;
        --gh)
            GH=${2:-}; shift 2
            ;;
        --repo)
            REPO=${2:-}; shift 2
            ;;
        --output)
            OUTPUT=${2:-}; shift 2
            ;;
        --state-dir)
            STATE_DIR=${2:-}; shift 2
            ;;
        --simulator)
            SIMULATOR=${2:-}; shift 2
            ;;
        --results)
            RESULTS=${2:-}; shift 2
            ;;
        -h | --help) usage ;;
        *)
            note "unknown argument"
            usage
            ;;
    esac
done

case "$MODE" in
    hosted) SIMULATOR=${SIMULATOR:-iPhone Air} ;;
    local) SIMULATOR=${SIMULATOR:-EhPanda iPhone Air} ;;
    *)
        note "--mode must be hosted or local"
        usage
        ;;
esac

case "$GH" in
    */*) GH=$(cd "$(dirname "$GH")" && pwd)/$(basename "$GH") ;;
esac

if [ "$MODE" = local ]; then
    # Local runs use the Mac's own gh sign-in, never a token handed to this shell by another tool.
    unset GH_TOKEN GITHUB_TOKEN
fi

if [ -z "$REPO" ]; then
    # OWNER/NAME of the checkout's origin, read from the local git configuration.
    REPO=$(git -C "$ROOT" remote get-url origin 2>/dev/null \
        | sed -E 's#^(https://([^@/]+@)?github\.com/|git@github\.com:|ssh://git@github\.com/)##; s#\.git$##; s#/$##')
fi
REPO_PATTERN='^[A-Za-z0-9][A-Za-z0-9-]*/[A-Za-z0-9._-]+$'
if ! [[ "$REPO" =~ $REPO_PATTERN ]]; then
    note "no repository: pass --repo OWNER/NAME"
    exit 64
fi

WORK=$(mktemp -d "${TMPDIR:-/tmp}/ehpanda-live-check.XXXXXX")
trap 'rm -rf "$WORK"' EXIT
OUTPUT=${OUTPUT:-$WORK/output}
mkdir -p "$OUTPUT"

wait_for_other_xcodebuild() {
    local waited=0
    while pgrep -x xcodebuild >/dev/null; do
        if [ "$waited" -ge "$WAIT_SECONDS" ]; then
            note "skipped today: another xcodebuild was still running after $((WAIT_SECONDS / 60)) min"
            exit 0
        fi
        if [ "$waited" -eq 0 ]; then
            note "waiting for another xcodebuild to finish (up to $((WAIT_SECONDS / 60)) min)"
        fi
        sleep 60
        waited=$((waited + 60))
    done
}

destination() {
    if [ "$MODE" = hosted ]; then
        printf 'platform=iOS Simulator,name=%s,OS=27.3' "$SIMULATOR"
        return
    fi
    local udid
    udid=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
name = sys.argv[1]
devices = [device for runtime, found in json.load(sys.stdin)["devices"].items() if "iOS" in runtime
           for device in found if device["name"] == name]
print(devices[0]["udid"] if devices else "")
' "$SIMULATOR")
    if [ -z "$udid" ]; then
        note "no available simulator named $SIMULATOR"
        exit 1
    fi
    printf 'platform=iOS Simulator,id=%s' "$udid"
}

# What a run that did not finish came to (19-48): one line of the fixed vocabulary of failure_class.py, read from the
# result bundle's summary and build results and the pages `results.json` recorded. Nothing else of the bundle, the
# log or the file is printed or kept, and the bundle itself is never uploaded: it holds the failing requests' URLs.
explain_failure() {
    local bundle=$1 status=$2 summary="$WORK/bundle-summary.json" build="$WORK/bundle-build.json" line
    rm -f "$summary" "$build"
    xcrun xcresulttool get test-results summary --path "$bundle" >"$summary" 2>/dev/null || rm -f "$summary"
    xcrun xcresulttool get build-results --path "$bundle" >"$build" 2>/dev/null || rm -f "$build"
    line=$(python3 "$SCRIPT_DIR/failure_class.py" --summary "$summary" --build "$build" \
        --results "$OUTPUT/results.json" 2>/dev/null) || line="class=unreadable recorded=0/12 stopped-in=none"
    note "did not finish: $line (xcodebuild exit status $status)"
    printf '%s\n' "$line" >"$OUTPUT/failure-class.txt"
}

run_check() {
    local log="$WORK/xcodebuild.log" bundle="$WORK/LiveCheck.xcresult" status=0 dest
    dest=$(destination)
    note "running DailyLiveCheckTests ($MODE)"
    rm -rf "$OUTPUT/results.json" "$OUTPUT/failure-class.txt" "$bundle"
    # The issues token is for the reporter only: the build (macros, plugins) and the tests do not get it.
    TEST_RUNNER_EHPANDA_LIVE_CHECK=1 \
        TEST_RUNNER_EHPANDA_LIVE_CHECK_MODE="$MODE" \
        TEST_RUNNER_EHPANDA_LIVE_CHECK_OUTPUT="$OUTPUT" \
        env -u GH_TOKEN -u GITHUB_TOKEN xcodebuild test \
        -project "$ROOT/EhPanda.xcodeproj" \
        -scheme EhPanda \
        -testPlan LiveCheck \
        -destination "$dest" \
        -only-testing:LiveCheckTests/DailyLiveCheckTests \
        -resultBundlePath "$bundle" \
        -skipMacroValidation \
        -skipPackagePluginValidation \
        -onlyUsePackageVersionsFromResolvedFile >"$log" 2>&1 || status=$?
    grep -E '\*\* (TEST|BUILD) (SUCCEEDED|FAILED) \*\*' "$log" | tail -1 || true
    rm -f "$log"
    # The test rewrites results.json after each page, so a file can exist from a run that stopped halfway; only a run
    # that ended well and recorded every page goes on to the reporter. No retry: a run that did not finish fails.
    if [ "$status" -ne 0 ] || ! python3 "$SCRIPT_DIR/failure_class.py" --complete --results "$OUTPUT/results.json"; then
        explain_failure "$bundle" "$status"
        exit 1
    fi
    RESULTS="$OUTPUT/results.json"
}

previous_hosted() {
    local previous="$WORK/previous" ids
    mkdir -p "$previous"
    ids=$("$GH" run list --repo "$REPO" --workflow live-check.yml --status success --limit 10 \
        --json databaseId 2>/dev/null | python3 -c '
import json, os, sys
current = os.environ.get("GITHUB_RUN_ID", "")
try:
    runs = json.load(sys.stdin)
except ValueError:
    runs = []
ids = [str(run["databaseId"]) for run in runs if isinstance(run, dict) and str(run.get("databaseId", "")).isdigit()
       and str(run["databaseId"]) != current]
print(" ".join(ids[:int(sys.argv[1])]))
' "$PREVIOUS_RUNS") || ids=
    for id in $ids; do
        "$GH" run download "$id" --repo "$REPO" --name live-check-results --dir "$previous/$id" >/dev/null 2>&1 \
            || note "run $id has no results artifact any more"
    done
    PREVIOUS="$previous"
}

store_local() {
    local stamp
    stamp=$(date -u +%Y%m%dT%H%M%SZ)
    mkdir -p "$STATE_DIR"
    cp "$RESULTS" "$STATE_DIR/results-$stamp.json"
    # Keep the newest three result files; the directory holds nothing else.
    local path name index stored=()
    for path in "$STATE_DIR"/results-*.json; do
        name=${path##*/}
        if [[ "$name" =~ ^results-[0-9]{8}T[0-9]{6}Z\.json$ ]]; then
            stored+=("$name")
        fi
    done
    for ((index = 0; index < ${#stored[@]} - KEEP_RESULTS; index++)); do
        rm -f "$STATE_DIR/${stored[index]}"
    done
}

if [ -z "$RESULTS" ]; then
    if [ "$MODE" = local ]; then
        wait_for_other_xcodebuild
    fi
    run_check
fi

if [ "$MODE" = hosted ]; then
    previous_hosted
else
    PREVIOUS="$STATE_DIR"
fi

status=0
python3 "$REPORTER" --results "$RESULTS" --previous "$PREVIOUS" --repo "$REPO" --gh "$GH" ${DRY_RUN:+--dry-run} \
    || status=$?

if [ "$MODE" = local ] && [ "$status" -ne 2 ]; then
    if [ -n "$DRY_RUN" ]; then
        note "dry run: results not stored"
    else
        store_local
    fi
fi
exit "$status"
