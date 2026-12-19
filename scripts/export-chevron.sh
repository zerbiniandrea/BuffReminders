#!/usr/bin/env bash
# Draw Media/chevron.tga: a right chevron, 64x64, white RGB with the shape only in alpha.
# A transparent pixel with black RGB leaves a dark fringe when the client filters the texture down.
# The shape stays inside the inscribed circle, so SetRotation turns it in place at any angle.
set -euo pipefail
cd "$(dirname "$0")/.."

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

cat >"$tmp/chevron.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">
  <path d="M22 12 L42 32 L22 52" fill="none" stroke="#fff" stroke-width="9"
        stroke-linecap="round" stroke-linejoin="round"/>
</svg>
SVG

rsvg-convert -w 64 -h 64 "$tmp/chevron.svg" -o "$tmp/chevron.png"
# The client reads an uncompressed 32-bit TGA with a top-left origin, like the other files of Media/.
magick "$tmp/chevron.png" -alpha extract "$tmp/alpha.png"
magick -size 64x64 xc:white "$tmp/alpha.png" -alpha off -compose CopyOpacity -composite \
    -define tga:orientation=TopLeft -orient TopLeft -compress None -depth 8 -type TrueColorAlpha \
    Media/chevron.tga
