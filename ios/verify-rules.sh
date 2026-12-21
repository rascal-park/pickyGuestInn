#!/bin/bash
set -euo pipefail
ios="$(cd "$(dirname "$0")" && pwd)"
temp="$(mktemp -d "${TMPDIR:-/tmp}/picky-rules.XXXXXX")"
trap 'rm -rf "$temp"' EXIT
swiftc -module-cache-path "$temp/cache" "$ios/PickyGuestsInn/NightRules.swift" "$ios/PickyGuestsInn/TrainingRules.swift" "$ios/PickyGuestsInn/RunRules.swift" "$ios/PickyGuestsInn/DraftProbe.swift" "$ios/Tests/Smoke.swift" -o "$temp/smoke"
"$temp/smoke"
