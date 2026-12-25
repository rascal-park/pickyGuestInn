#!/bin/sh
# run.sh <시트 경로 json> <작업 폴더>  네 묶음을 동시에 만든다
cd "$(dirname "$0")/../../.."; PY=${PY:-python3}; export PYTHONDONTWRITEBYTECODE=1
for k in a b c z; do ( $PY -W ignore art-src/monster-75/make/cut.py $1 $2 $k >$2/log_$k && $PY -W ignore art-src/monster-75/make/moves.py $2 art-src/monster-75/sprites $k ) & done; wait
