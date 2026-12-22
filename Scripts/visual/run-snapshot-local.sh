#!/bin/bash
# Runs chosen snapshot matrix classes on the local iPhone or iPad simulator in one configuration and mode, and
# fails on a failed or empty run or on any changed, missing (compare mode), timeout or error picture (19-02).
#
# usage: Scripts/visual/run-snapshot-local.sh --device phone|pad --config <locale>-<size>[,...] --classes A,B
#            --mode candidate|compare | --measure-heights [--refs DIR] [--orientation portrait|landscape]
#            [--scenarios IDS] [--themes light|dark|light,dark] [--shift SCENARIO] [--root DIR] [--workers N]
#            [--simulator NAME] --out DIR
#
# --scenarios IDS (comma-separated scenario IDs), --themes and --shift capture a slice of the matrix: they pass
# EHPANDA_SNAPSHOT_ONLY, EHPANDA_SNAPSHOT_THEMES and EHPANDA_SNAPSHOT_SHIFT (the one scenario whose root is offset by
# a controlled point) to the test host (19-42). --root DIR builds and runs the capture in the project tree at DIR (it
# needs EhPanda.xcodeproj and AppPackage/Tests/SnapshotMatrix.xctestplan), so one script drives the capture of two
# commits' trees; these options change only what is captured, never the mode or the references.
#
# The simulator settings follow 19-01-MEASURE.md: Reduce Motion and the app accessibility
# runtime on before every run. An iPad process captures one orientation (iPadOS refuses in-process rotation), so
# on iPad the device is turned first with VisualCaptureOrientationUITests; the iPhone captures both in process.
# Several configurations run in one invocation, one after another. --workers N runs the classes on N simulator clones;
# without it the capture runs one class at a time on the one simulator, by the owner's approval recorded above the
# `PARALLEL` line. Clones boot in portrait whatever the turned iPad shows (19-10-PROOF.md), so an iPad landscape run
# takes no --workers. Every capture also carries a per-test allowance of 300 s (600 s at most), which ends a process
# that never comes back.
#
# The simulator is found by its exact name (the default is `EhPanda iPhone Air` or `EhPanda iPad Pro 11-inch (M5)`;
# --simulator NAME names another for either --device), never by a prefix: other sessions on this host keep their own
# `EhPanda iPhone Air (<suffix>)`, which a prefix match picked up. Every xcodebuild gets `-collect-test-diagnostics
# never`, so a failing run does not idle in `simctl diagnose` (19-18).
#
# --measure-heights runs the chosen classes in the measuring mode (19-20, design section 3) instead of --mode: no
# picture is taken, and each coordinate gets one line in `<out>/heights.jsonl` with the page height its window needs
# (`measured`), or `cannot-cover` (a scroll view that keeps its height while the window grows, `cannot-cover:<class>`, or
# one that avoids a keyboard that is up, `cannot-cover:keyboard`, or a popover whose source lies outside the scene's
# bounds, `cannot-cover:popover`), `did-not-converge`, `error` or `notApplicable`. The
# page is hosted again at each taller height, in the capture's order (19-30). The summary counts the lines per status
# and the run fails when the file is missing or empty or holds an `error` or `did-not-converge` line.
# `Scripts/visual/snapshot_heights.py` turns such runs into the committed heights.
# Local only: no workflow selects this mode (`actions-tool/tests/test_workflows.py`).
set -euo pipefail

usage() {
    sed -n '5,8p' "$0" >&2
    exit 2
}

# SCENARIOS, THEMES, SHIFT_SCENARIO and TREE stay unset until named, so an empty value is told from an absent option.
DEVICE='' CONFIG='' CLASSES='' MODE='' REFS='' OUT='' ORIENTATION='' WORKERS='' SIMULATOR='' MEASURE=''
while [ $# -gt 0 ]; do
    case "$1" in
        --device)
            DEVICE=${2:-}; shift 2
            ;;
        --config)
            CONFIG=${2:-}; shift 2
            ;;
        --classes)
            CLASSES=${2:-}; shift 2
            ;;
        --mode)
            MODE=${2:-}; shift 2
            ;;
        --refs)
            REFS=${2:-}; shift 2
            ;;
        --out)
            OUT=${2:-}; shift 2
            ;;
        --orientation)
            ORIENTATION=${2:-}; shift 2
            ;;
        --workers)
            WORKERS=${2:-}; shift 2
            ;;
        --simulator)
            SIMULATOR=${2:-}; shift 2
            ;;
        --scenarios)
            SCENARIOS=${2:-}; shift 2
            ;;
        --themes)
            THEMES=${2:-}; shift 2
            ;;
        --shift)
            SHIFT_SCENARIO=${2:-}; shift 2
            ;;
        --root)
            TREE=${2:-}; shift 2
            ;;
        --measure-heights)
            MEASURE=1; shift
            ;;
        *) usage ;;
    esac
done
case "$DEVICE" in
    phone) NAME='EhPanda iPhone Air' ;;
    pad)
        NAME='EhPanda iPad Pro 11-inch (M5)'
        ORIENTATION=${ORIENTATION:-portrait}
        ;;
    *) usage ;;
esac
NAME=${SIMULATOR:-$NAME}
if [ -n "$MEASURE" ]; then
    if [ -n "$MODE" ]; then
        echo '--measure-heights replaces --mode.' >&2
        exit 2
    fi
    MODE=measure
else
    case "$MODE" in candidate | compare) ;; *) usage ;; esac
fi
case "$ORIENTATION" in '' | portrait | landscape) ;; *) usage ;; esac
case "$WORKERS" in '' | [1-9]) ;; *) usage ;; esac
# A list names every element: an empty list, an empty element or an unknown theme is a usage error.
if [ -n "${SCENARIOS+x}" ]; then
    case "$SCENARIOS" in '' | ,* | *, | *,,*) usage ;; esac
fi
if [ -n "${THEMES+x}" ]; then
    case "$THEMES" in light | dark | light,dark | dark,light) ;; *) usage ;; esac
fi
if [ -n "${SHIFT_SCENARIO+x}" ]; then
    case "$SHIFT_SCENARIO" in '') usage ;; esac
fi
[ -n "$CONFIG" ] && [ -n "$CLASSES" ] && [ -n "$OUT" ] || usage
if [ "$DEVICE" = pad ] && [ "$ORIENTATION" = landscape ] && [ -n "$WORKERS" ]; then
    echo 'An iPad landscape run takes no --workers: clones boot in portrait, not in the turned orientation.' >&2
    exit 2
fi
if [ "$MODE" = compare ] && [ -z "$REFS" ]; then
    echo 'Compare mode needs --refs.' >&2
    exit 2
fi

ROOT=$(CDPATH='' cd "$(dirname "$0")/../.." && pwd)
# The capture builds and runs in CAPTURE_ROOT; the iPad turn always runs from the script's own checkout.
CAPTURE_ROOT=$ROOT
if [ -n "${TREE+x}" ]; then
    if [ -z "$TREE" ] || ! CAPTURE_ROOT=$(CDPATH='' cd "$TREE" 2>/dev/null && pwd); then
        echo "--root names no directory: $TREE" >&2
        exit 2
    fi
    PLAN=$CAPTURE_ROOT/AppPackage/Tests/SnapshotMatrix.xctestplan
    if [ ! -d "$CAPTURE_ROOT/EhPanda.xcodeproj" ] || [ ! -f "$PLAN" ]; then
        echo "--root needs EhPanda.xcodeproj and AppPackage/Tests/SnapshotMatrix.xctestplan in $CAPTURE_ROOT." >&2
        exit 2
    fi
fi
cd "$ROOT"
MATCHES=$(xcrun simctl list devices available -j | python3 -c '
import json
import sys

name = sys.argv[1]
for devices in json.load(sys.stdin)["devices"].values():
    for device in devices:
        if device["name"] == name and device.get("isAvailable", True):
            print(device["udid"])
' "$NAME")
case "$(printf '%s' "$MATCHES" | grep -c .)" in
    0)
        echo "No simulator named $NAME." >&2; exit 2
        ;;
    1) UDID=$MATCHES ;;
    *)
        echo "Several simulators named $NAME." >&2; exit 2
        ;;
esac
mkdir -p "$OUT"
OUT=$(CDPATH='' cd "$OUT" && pwd)
LOCKS=${TMPDIR:-/tmp}/ehpanda-snapshot-locks
mkdir -p "$LOCKS"
exec 9>"$LOCKS/$UDID"
if ! lockf -s -t 0 9; then
    echo "Waiting for another run on $NAME."
    lockf 9
fi
LOG="$OUT/xcodebuild.log"
RESULTS="$OUT/results.jsonl"
HEIGHTS="$OUT/heights.jsonl"
rm -rf "$RESULTS" "$HEIGHTS" "$OUT/run.xcresult"
PRODUCTS="$OUT/products"
trap 'rm -rf "$PRODUCTS"' EXIT

build_tests() {
    local tree=$1 plan=$2 log=$3
    mkdir -p "$PRODUCTS"
    rm -rf "$PRODUCTS/$plan.xctestproducts"
    (
        cd "$tree"
        lockf -k "$LOCKS/build" xcodebuild build-for-testing -project EhPanda.xcodeproj -scheme EhPanda \
            -testPlan "$plan" -destination "platform=iOS Simulator,id=$UDID" \
            -testProductsPath "$PRODUCTS/$plan.xctestproducts"
    ) >"$log" 2>&1 9>&-
}

prepare_simulator() {
    xcrun simctl boot "$UDID" 2>/dev/null || true
    xcrun simctl bootstatus "$UDID" >/dev/null
    xcrun simctl spawn "$UDID" defaults write com.apple.Accessibility ReduceMotionEnabled -bool true
    xcrun simctl spawn "$UDID" defaults write com.apple.Accessibility ApplicationAccessibilityEnabled -bool true
}

if [ "$DEVICE" = pad ]; then
    TURN=testRotateToPortrait
    [ "$ORIENTATION" = landscape ] && TURN=testRotateToLandscape
    if ! build_tests "$ROOT" UITests "$OUT/orientation-build.log"; then
        echo "Could not build the iPad's turn ($OUT/orientation-build.log)." >&2
        exit 1
    fi
    prepare_simulator
    # The turn must act on the device that captures: a parallel-testing clone boots in portrait and turns itself, not
    # this device. Serial for this one UI test only, approved by the owner on 2026-11-22; every other test stays
    # parallel.
    if ! xcodebuild test-without-building -testProductsPath "$PRODUCTS/UITests.xctestproducts" -testPlan UITests \
        -destination "platform=iOS Simulator,id=$UDID" -collect-test-diagnostics never \
        -parallel-testing-enabled NO \
        -only-testing:"EhPandaUITests/VisualCaptureOrientationUITests/$TURN" >"$OUT/orientation.log" 2>&1 9>&-; then
        echo "Could not turn the iPad ($OUT/orientation.log)." >&2
        exit 1
    fi
fi

ONLY=()
IFS=',' read -r -a NAMES <<<"$CLASSES"
for CLASS in "${NAMES[@]}"; do
    ONLY+=(-only-testing:"VisualSnapshotTests/$CLASS")
done

CONFIGURATIONS=()
IFS=',' read -r -a NAMES <<<"$CONFIG"
for NAME_ in "${NAMES[@]}"; do
    CONFIGURATIONS+=(-only-test-configuration "$NAME_")
done
# Owner approval (2026-11-30, OQ-7), in the owner's words "One at a time": serial testing for the advisory and
# acceptance capture invocations only, that is, this one test run of the SnapshotMatrix plan and no other test.
# Reason: a capture session must control one simulator's settled window, and two parallel-testing clones overloaded
# the hosted runner and were no faster (2026-11-15 measurements). Every other test stays parallel; --workers N still
# runs this capture on N clones, and the iPad turn above keeps its own approval of 2026-11-22.
PARALLEL=(-parallel-testing-enabled NO)
if [ -n "$WORKERS" ]; then
    PARALLEL=(-parallel-testing-enabled YES -parallel-testing-worker-count "$WORKERS")
fi

if ! build_tests "$CAPTURE_ROOT" SnapshotMatrix "$OUT/build.log"; then
    echo "Could not build the matrix tests ($OUT/build.log)." >&2
    exit 1
fi
prepare_simulator
VARIABLES=(TEST_RUNNER_EHPANDA_SNAPSHOT_MODE="$MODE" TEST_RUNNER_EHPANDA_SNAPSHOT_OUTPUT="$OUT")
if [ -n "$REFS" ]; then
    VARIABLES+=(TEST_RUNNER_EHPANDA_SNAPSHOT_REFERENCES="$(CDPATH='' cd "$REFS" && pwd)")
fi
if [ -n "$ORIENTATION" ]; then
    VARIABLES+=(TEST_RUNNER_EHPANDA_SNAPSHOT_ORIENTATIONS="$ORIENTATION")
fi
if [ -n "${SCENARIOS+x}" ]; then
    VARIABLES+=(TEST_RUNNER_EHPANDA_SNAPSHOT_ONLY="$SCENARIOS")
fi
if [ -n "${THEMES+x}" ]; then
    VARIABLES+=(TEST_RUNNER_EHPANDA_SNAPSHOT_THEMES="$THEMES")
fi
if [ -n "${SHIFT_SCENARIO+x}" ]; then
    VARIABLES+=(TEST_RUNNER_EHPANDA_SNAPSHOT_SHIFT="$SHIFT_SCENARIO")
fi
STATUS=0
(
    cd "$CAPTURE_ROOT"
    env "${VARIABLES[@]}" xcodebuild test-without-building \
        -testProductsPath "$PRODUCTS/SnapshotMatrix.xctestproducts" -testPlan SnapshotMatrix \
        "${CONFIGURATIONS[@]}" -destination "platform=iOS Simulator,id=$UDID" -collect-test-diagnostics never \
        -test-timeouts-enabled YES -default-test-execution-time-allowance 300 \
        -maximum-test-execution-time-allowance 600 \
        -resultBundlePath "$OUT/run.xcresult" ${PARALLEL[@]+"${PARALLEL[@]}"} "${ONLY[@]}" >"$LOG" 2>&1 9>&-
) || STATUS=$?

grep -E 'Executed [0-9]+ test|TEST (SUCCEEDED|FAILED)' "$LOG" | sort -u || true
if [ "$MODE" = measure ]; then
    python3 - "$HEIGHTS" <<'PY' || STATUS=1
import collections
import json
import sys

# A coordinate's later line replaces an earlier `error` of the same run.
last = {}
try:
    with open(sys.argv[1]) as lines:
        for line in lines:
            row = json.loads(line)
            last[row['key']] = row['status']
except FileNotFoundError:
    pass
counts = collections.Counter(last.values())
names = ['measured', 'cannot-cover', 'did-not-converge', 'error', 'notApplicable']
print(' '.join(f'{name}={counts[name]}' for name in names))
if not sum(counts[name] for name in names) or counts['error'] or counts['did-not-converge']:
    sys.exit(1)
PY
else
    python3 - "$RESULTS" "$MODE" <<'PY' || STATUS=1
import collections
import json
import sys

path, mode = sys.argv[1], sys.argv[2]
counts = collections.Counter()
try:
    with open(path) as lines:
        for line in lines:
            row = json.loads(line)
            counts[row['status']] += 1
            counts['flaky'] += bool(row.get('flaky'))
except FileNotFoundError:
    pass
names = ['passed', 'recorded', 'flaky', 'changed', 'missing-baseline', 'timeout', 'error', 'notApplicable']
labels = {'missing-baseline': 'missing'}
print(' '.join(f'{labels.get(name, name)}={counts[name]}' for name in names))
failing = ['changed', 'timeout', 'error'] + (['missing-baseline'] if mode == 'compare' else [])
if not sum(counts[name] for name in names if name != 'flaky') or any(counts[name] for name in failing):
    sys.exit(1)
PY
fi
if [ "$STATUS" -ne 0 ] || grep -qE 'TEST FAILED|Executed 0 tests' "$LOG"; then
    echo "Snapshot run failed ($LOG)." >&2
    exit 1
fi
