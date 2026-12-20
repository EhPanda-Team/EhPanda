#!/bin/bash
# Switches off the simulator services a UI test run does not use (19-50).
#
# usage: Scripts/ui-tests/quiet-simulator.sh <udid> <services.json>
#
# It waits for the device's boot with `simctl bootstatus -b`, an event of the simulator and not a sleep (it boots the
# device first if it is shut down), then switches off each service the file lists (`quiet-services.json`: its label and
# the measurement that put it there): `launchctl disable` first, so nothing starts it again on demand, then
# `launchctl bootout`, which stops it now, both in the simulator's own user domain and run inside the device with
# `simctl spawn`. These are documented launchctl subcommands and a documented simctl one; nothing else is changed. A
# service that cannot be switched off is said on standard error and left on; the command fails only when the device
# cannot be reached. Every simctl call has a limit of its own, so a hang is a failure and not a stuck job.
#
# Only ui-tests.yml calls it. The screenshot workflows keep the system as the pinned environment has it. This script
# runs after `Scripts/visual/hosted-simulator.sh create`, which boots the device and waits for the boot too, and so does
# not depend on what that script writes. The disabled state is kept by the device across a boot (measured on iPhone and
# iPad, iOS 27.2), so the workflow's reruns, which boot it again through `hosted-simulator.sh settings`, do not quiet
# it a second time.
set -euo pipefail

BOOTSTATUS_LIMIT=${QUIET_SIMULATOR_BOOTSTATUS_LIMIT:-600}
SPAWN_LIMIT=${QUIET_SIMULATOR_SPAWN_LIMIT:-120}
# The user every simulator runs its jobs as (`launchctl print` inside one names `user/501/<label>`).
SIMULATOR_UID=501

[ $# -eq 2 ] || {
    sed -n '3,4p' "$0" | sed 's/^# *//' >&2; exit 2
}
udid=$1
services=$2

# limit <seconds> <command...>: runs the command, stopped after <seconds>.
limit() {
    local seconds=$1
    shift
    "$@" &
    local pid=$!
    (sleep "$seconds" && kill -TERM "$pid" 2>/dev/null) >/dev/null 2>&1 &
    local watchdog=$! status=0
    wait "$pid" || status=$?
    pkill -P "$watchdog" 2>/dev/null || true
    kill "$watchdog" 2>/dev/null || true
    wait "$watchdog" 2>/dev/null || true
    return "$status"
}

started=$SECONDS
limit "$BOOTSTATUS_LIMIT" xcrun simctl bootstatus "$udid" -b >/dev/null || {
    echo "quiet-simulator: '$udid' did not finish booting" >&2
    exit 1
}
echo "quiet-simulator: '$udid' booted, $((SECONDS - started)) s waited"

labels=$(python3 -c 'import json, sys
for service in json.load(open(sys.argv[1]))["services"]:
    print(service["label"])' "$services")

left=0
for label in $labels; do
    if limit "$SPAWN_LIMIT" xcrun simctl spawn "$udid" launchctl disable "user/$SIMULATOR_UID/$label" 2>/dev/null; then
        # `bootout` of a job that is not loaded fails; the job is then already off.
        limit "$SPAWN_LIMIT" xcrun simctl spawn "$udid" launchctl bootout "user/$SIMULATOR_UID/$label" \
            >/dev/null 2>&1 || true
        echo "quiet-simulator: switched off $label"
    else
        echo "quiet-simulator: could not switch off $label; left on" >&2
        left=$((left + 1))
    fi
done
jobs_listed=$(limit "$SPAWN_LIMIT" xcrun simctl spawn "$udid" launchctl list 2>/dev/null | wc -l | tr -d ' ')
echo "quiet-simulator: $jobs_listed jobs listed after, $left left on"
