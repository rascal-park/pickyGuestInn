#!/bin/bash
set -euo pipefail
ios="$(cd "$(dirname "$0")" && pwd)"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
team="${1:?Usage: bash ios/archive-testflight.sh TEAM_ID [BUILD_NUMBER]}"
build="${2:-1}"
[[ "$team" =~ ^[A-Z0-9]{10}$ && "$build" =~ ^[0-9]+$ ]] || {
    printf 'Enter the 10-character Apple team ID and a numeric build number.\n' >&2
    exit 1
}
archive="$ios/build/PickyGuestsInn-$build.xcarchive"
[[ ! -e "$archive" ]] || { printf 'Archive already exists: %s\n' "$archive" >&2; exit 1; }
xcodebuild -project "$ios/PickyGuestsInn.xcodeproj" -scheme PickyGuestsInn \
    -configuration Release -destination 'generic/platform=iOS' \
    -archivePath "$archive" DEVELOPMENT_TEAM="$team" CURRENT_PROJECT_VERSION="$build" \
    -allowProvisioningUpdates archive
printf 'Archive: %s\n' "$archive"
