#!/usr/bin/env bash
# Runs the unit and UI tests on one existing simulator: scripts/test.sh iphone|ipad [extra xcodebuild arguments]
# Another simulator: SIM_ID=<udid> scripts/test.sh iphone
set -uo pipefail
source "$(dirname "$0")/env.sh"
KIND="${1:?iphone or ipad}"; shift
case "$KIND" in iphone) MATCH="iPhone";; ipad) MATCH="iPad";; esac
ID="${SIM_ID:-$(xcrun simctl list devices available | grep "$MATCH" | grep -oE '[0-9A-F-]{36}' | head -1)}"
[ -n "$ID" ] || { echo "No $MATCH simulator"; exit 1; }
# One simulator at a time on this Mac: wait for other projects' tests to end.
while pgrep -f "^/Applications/Xcode.app/[^ ]*xcodebuild test" >/dev/null; do sleep 10; done
xcrun simctl bootstatus "$ID" -b >/dev/null
cd "$ROOT" && xcodegen generate --quiet
LOG="$BUILD/logs/test-$KIND.log"; RESULT="$BUILD/results-$KIND.xcresult"
run() { rm -rf "$RESULT"; xcodebuild test "${XC_PATHS[@]}" -scheme SKYatNight -destination "platform=iOS Simulator,id=$ID" -resultBundlePath "$RESULT" \
  -parallel-testing-enabled NO -test-timeouts-enabled YES -default-test-execution-time-allowance 300 "$@" > "$LOG" 2>&1; }
run "$@"; S=$?
# A simulator that has just started sometimes refuses to launch the app. That is not a test result, so try again once.
if [ $S != 0 ] && grep -q "Simulator device failed to launch" "$LOG"; then echo "The simulator did not start the app; trying again."; run "$@"; S=$?; fi
grep -E "error:|warning: |✘|Test Case.*(passed|failed)|Test run with|\*\* TEST|Executed .* tests?" "$LOG" | sort -u | head -80
xcrun simctl shutdown "$ID" 2>/dev/null
exit $S
