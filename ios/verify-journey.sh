#!/bin/bash
# Compiles the real game logic for Mac Catalyst (no simulator needed) and runs Tests/JourneyCheck.swift.
set -euo pipefail
ios="$(cd "$(dirname "$0")" && pwd)"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
sdk="$(xcrun --sdk macosx --show-sdk-path)"
temp="$(mktemp -d "${TMPDIR:-/tmp}/picky-journey.XXXXXX")"
trap 'rm -rf "$temp"' EXIT
files=()
for f in "$ios"/PickyGuestsInn/*.swift; do
  if [[ $f == *InnApp.swift ]]; then sed 's/^@main$//' "$f" > "$temp/InnApp.swift"; files+=("$temp/InnApp.swift"); else files+=("$f"); fi
done
xcrun swiftc -sdk "$sdk" -target arm64-apple-ios16.0-macabi \
  -F "$sdk/System/iOSSupport/System/Library/Frameworks" -I "$sdk/System/iOSSupport/usr/lib/swift" \
  -module-cache-path "$temp/cache" "${files[@]}" "$ios/Tests/JourneyCheck.swift" -o "$temp/journey"
"$temp/journey"
