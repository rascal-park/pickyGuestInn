#!/bin/bash
set -euo pipefail
ios="$(cd "$(dirname "$0")" && pwd)"
temp="$(mktemp -d "${TMPDIR:-/tmp}/picky-rules.XXXXXX")"
trap 'rm -rf "$temp"' EXIT
swiftc -module-cache-path "$temp/cache" "$ios/PickyGuestsInn/DraftProbe.swift" "$ios/PickyGuestsInn/BossMoves.swift" "$ios/PickyGuestsInn/TutorialFlow.swift" "$ios/Tests/Smoke.swift" -o "$temp/smoke"
"$temp/smoke"
