#!/usr/bin/env bash
# Runs the Apple Watch app on an existing simulator and keeps a picture of each page in build/shots-watch/. Run scripts/build.sh first.
set -euo pipefail
source "$(dirname "$0")/env.sh"
OUT="$BUILD/shots-watch"; rm -rf "$OUT"; mkdir -p "$OUT"
ID="${SIM_ID:-$(xcrun simctl list devices available | grep "Apple Watch" | grep -oE '[0-9A-F-]{36}' | head -1)}"
xcrun simctl bootstatus "$ID" -b >/dev/null
xcrun simctl install "$ID" "$BUILD/DerivedData/Build/Products/Debug-watchsimulator/SKYatNightWatch.app"
xcrun simctl launch "$ID" uk.co.meltemiapps.skyatnight.watchkitapp >/dev/null || true; sleep 30   # the first launch after a start is slow
for p in tonight alarms light; do
  for try in 1 2 3; do xcrun simctl launch --terminate-running-process "$ID" uk.co.meltemiapps.skyatnight.watchkitapp -page $p && break; sleep 5; done
  sleep 10; xcrun simctl io "$ID" screenshot "$OUT/$p.png" 2>/dev/null
  xcrun simctl spawn "$ID" launchctl list | grep "skyatnight.watchkitapp" >/dev/null || { echo "The watch app is not running on page $p"; FAILED=1; }
done
xcrun simctl shutdown "$ID"; ls "$OUT"; exit ${FAILED:-0}
