#!/bin/bash
# Converts assets/audio/bgm_*.wav (made by make_music.js) to AAC .m4a for the app bundle. Run after regenerating music.
set -euo pipefail
cd "$(dirname "$0")/../../assets/audio"
for f in bgm_*.wav; do afconvert -f m4af -d aac -b 96000 -q 127 "$f" "${f%.wav}.m4a"; done
