#!/bin/bash
set -euo pipefail
ios="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$ios/.." && pwd)"
out="${1:?Pass the app Art directory as the first argument}"
mkdir -p "$out"
# An incremental build keeps old copies: drop everything that left the list. Only ever inside an Art folder.
[[ "$(basename "$out")" == Art ]] || { printf 'The output folder must be named Art\n' >&2; exit 1; }
for old in "$out"/*; do
    [[ -f "$old" ]] || continue
    grep -q "^$(basename "$old") " "$ios/native-assets.txt" || rm "$old"
done
while read -r dest source size; do
    [[ -n "$dest" && -n "$source" ]] || continue
    [[ "$dest" != battle_*.png || -f "$root/$source" ]] || continue   # backgrounds are optional until GPT delivers them (fallback colours)
    [[ "$dest" != */* && "$source" == assets/* ]] || { printf 'Invalid asset path\n' >&2; exit 1; }
    if [[ -n "${size:-}" && "$size" -lt 512 ]]; then
        sips -Z "$size" "$root/$source" --out "$out/$dest" >/dev/null   # 앱용 복사본만 축소, 원본 유지
    else
        cp "$root/$source" "$out/$dest"
    fi
done < "$ios/native-assets.txt"
