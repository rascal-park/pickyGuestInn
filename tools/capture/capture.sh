#!/bin/bash
# Takes one picture of every test screen: bash tools/capture/capture.sh <PickyGuestsInn.app> <simulator udid> [more udids] [-- key ...]
# The app must be a Debug simulator build. Several simulators of the same screen size share the work.
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
out="$root/assets/screenshot_test"; id=com.rascalpark.pickyguestsinn
app="${1:?app}"; shift
sims=(); while [[ $# -gt 0 && "$1" != -- ]]; do sims+=("$1"); shift; done
[[ $# -gt 0 ]] && shift
only=" $* "
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
grep -v '^#' "$root/tools/capture/shots.tsv" | while IFS=$'\t' read -r f k w; do
    [[ "$only" == "  " || "$only" == *" $k "* ]] && printf '%s\t%s\t%s\n' "$f" "$k" "$w"; done > "$tmp/list" || true
worker() {   # $1 = udid, $2 = index
    xcrun simctl bootstatus "$1" -b >/dev/null
    xcrun simctl install "$1" "$app"
    awk -v n="${#sims[@]}" -v i="$2" 'NR % n == i' "$tmp/list" | while IFS=$'\t' read -r f k w; do
        xcrun simctl launch --terminate-running-process "$1" $id -revealAll -shot "$k" </dev/null >/dev/null
        sleep "$w"
        xcrun simctl io "$1" screenshot --type=png "$tmp/$2.png" </dev/null >/dev/null 2>&1
        # The simulator is held upright and the app is landscape: turn the picture.
        sips -r 270 -Z 1748 -s format jpeg -s formatOptions 85 "$tmp/$2.png" --out "$out/$f.jpg" >/dev/null
        echo "$f"
    done
    xcrun simctl terminate "$1" $id 2>/dev/null || true
}
n=0; for s in "${sims[@]}"; do worker "$s" $n & n=$((n+1)); done
wait
