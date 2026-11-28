#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -eq 0 ]; then
  echo "Usage: $0 <image1> [image2 ...]"
  exit 1
fi

for img in "$@"; do
  if [ ! -f "$img" ]; then
    echo "Skipping (not found): $img"
    continue
  fi

  dir=$(dirname "$img")
  filename=$(basename "$img")
  base="${filename%.*}"
  ext="${filename##*.}"
  out="${dir}/${base}_inverted.${ext}"

  magick "$img" -background black -alpha remove -alpha off -negate -level 15%,85% "$out"
  echo "Converted: $img -> $out"
done
