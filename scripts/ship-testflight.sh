#!/usr/bin/env bash
# Archives, signs and uploads to TestFlight with the Apple ID signed in to Xcode. It never submits anything to App Review.
# The team comes from Config/Local.xcconfig, or from TEAM_ID=ABCDE12345 in front of the command.
# BUMP=1 raises the build number first, which every upload after the first one needs.
set -euo pipefail
source "$(dirname "$0")/env.sh"
XC_PATHS[3]="$BUILD/DerivedData-archive"       # apart from the test builds
cd "$ROOT"
if [ "${TEAM_ID:-}" = ABCDE12345 ] || [ "${TEAM_ID:-}" = YOURTEAMID ]; then echo "That is only an example. Leave TEAM_ID out to use the stored team."; exit 1; fi
if [ -n "${TEAM_ID:-}" ]; then echo "DEVELOPMENT_TEAM = $TEAM_ID" > Config/Local.xcconfig; fi
grep -qE "DEVELOPMENT_TEAM = [A-Z0-9]{10}" Config/Local.xcconfig 2>/dev/null || { echo "Run it as: TEAM_ID=ABCDE12345 bash scripts/ship-testflight.sh"; exit 1; }
N=$(sed -nE 's/^CURRENT_PROJECT_VERSION = ([0-9]+)/\1/p' Config/App.xcconfig)
if [ "${BUMP:-0}" = 1 ]; then N=$((N + 1)); sed -i '' "s/^CURRENT_PROJECT_VERSION = .*/CURRENT_PROJECT_VERSION = $N/" Config/App.xcconfig; fi
echo "Build $N"; xcodegen generate --quiet
A="$BUILD/archives/SKYatNight-$N.xcarchive"
xcodebuild archive "${XC_PATHS[@]}" -scheme SKYatNight -configuration Release -destination "generic/platform=iOS" \
  -archivePath "$A" -allowProvisioningUpdates > "$BUILD/logs/archive.log" 2>&1 || { grep -E "error:" "$BUILD/logs/archive.log" | sort -u; exit 1; }
xcodebuild -exportArchive -archivePath "$A" -exportOptionsPlist ExportOptions.plist -exportPath "$BUILD/export" \
  -allowProvisioningUpdates 2>&1 | tee "$BUILD/logs/export.log" | grep -E "error|EXPORT|Upload|Progress"
