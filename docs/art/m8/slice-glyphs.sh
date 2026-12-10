#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
mkdir -p glyphs/{2.0x,3.0x}
scratch=$(mktemp -d)
trap 'rm -r -- "$scratch"' EXIT

slice() {
  local name=$1 sheet=$2 crop=$3 alpha_range=$4
  # Normalize the opacity ramp to suppress glows and RGB fringe.
  magick "$sheet" -crop "$crop" +repage -alpha extract \
    -level "$alpha_range" "$scratch/mask.png"
  magick "$scratch/mask.png" -fill '#492811' -colorize 100 \
    "$scratch/mask.png" -alpha off -compose CopyOpacity -composite \
    -background none -trim +repage -resize 64x64 \
    -gravity center -extent 72x72 "PNG32:glyphs/3.0x/$name.png"
  magick "glyphs/3.0x/$name.png" -resize 48x48 "PNG32:glyphs/2.0x/$name.png"
  magick "glyphs/3.0x/$name.png" -resize 24x24 "PNG32:glyphs/$name.png"
}

slice region core-glyphs.png 530x510+0+0 55%,92%
slice settlement core-glyphs.png 520x510+530+0 55%,92%
slice building core-glyphs.png 486x510+1050+0 55%,92%
slice room core-glyphs.png 530x514+0+510 55%,92%
slice wilderness core-glyphs.png 520x514+530+510 55%,92%
slice other core-glyphs.png 486x514+1050+510 55%,92%
slice castle building-glyphs.png 425x724+0+0 22%,94%
slice manor building-glyphs.png 460x724+425+0 22%,94%
slice house building-glyphs.png 396x724+885+0 22%,94%
slice inn building-glyphs.png 411x724+1281+0 22%,94%
slice tavern building-glyphs.png 480x724+1692+0 22%,94%
