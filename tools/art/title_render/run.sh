#!/bin/bash
# 타이틀 배경 굽기. 쓰는 법: run.sh <손님 그림 폴더(1.25 1.42 1.7)> [빛 표본 수] [장면 …]
export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
D=$(cd "$(dirname "$0")" && pwd); B=${BUILD:-/tmp}/title_render; if [ ! -x "$B" ] || [ -n "$(find "$D" -name '*.swift' -newer "$B")" ]; then xcrun swiftc -O -o "$B" "$D"/*.swift || exit 1; fi
C=$1; N=${2:-256}; shift 2; "$B" "$C" "${OUT:-$D/../../../docs/title-preview/v4}" "$N" "$@"
