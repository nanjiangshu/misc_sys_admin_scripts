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
  out="${dir}/${base}_white.${ext}"

  # 1. Flatten transparency onto black
  # 2. Invert colors (-negate) so dark background becomes light and light text becomes dark
  # 3. Convert to grayscale (-colorspace Gray) to remove color tints
  # 4. Stretch contrast (-level 20%,80%) to force light-gray background to pure white and dark text to pure black
  magick "$img" \
    -background black -alpha remove -alpha off \
    -negate \
    -colorspace Gray \
    -level 20%,80% \
    "$out"

  echo "Converted: $img -> $out"
done
