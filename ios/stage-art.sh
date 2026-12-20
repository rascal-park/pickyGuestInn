#!/bin/bash
set -euo pipefail
ios="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$ios/.." && pwd)"
out="${1:?Pass the app Art directory as the first argument}"
mkdir -p "$out"
while read -r dest source; do
    [[ -n "$dest" && -n "$source" ]] || continue
    [[ "$dest" != battle_*.png || -f "$root/$source" ]] || continue   # backgrounds are optional until GPT delivers them (fallback colours)
    [[ "$dest" != */* && "$source" == assets/* ]] || { printf 'Invalid asset path\n' >&2; exit 1; }
    cp "$root/$source" "$out/$dest"
done < "$ios/native-assets.txt"
