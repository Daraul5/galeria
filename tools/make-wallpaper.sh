#!/usr/bin/env bash
# Turns an image into a wallpaper for Galería: the size of the screen (1072×1448, the Kindle
# Basic 2024, unless given), cropped from the middle to cover it, in the 16 greys that e-ink
# shows. Photos are dithered so that their shades survive; SVG drawings, such as the wallpapers
# of tools/wallpapers/, keep flat greys. Needs ImageMagick (magick) and, for SVG, rsvg-convert.
#
#   tools/make-wallpaper.sh IMAGE [OUT.png] [WIDTHxHEIGHT] [--soft]
#
# --soft lightens the image, so that a busy photo stays behind the framed pictures.
# Copy the PNG to koreader/settings/galeria/wallpapers/ on the Kindle.
set -euo pipefail

soft=0
args=()
for arg in "$@"; do
    if [[ "$arg" == "--soft" ]]; then
        soft=1
    else
        args+=("$arg")
    fi
done
if [[ ${#args[@]} -lt 1 ]]; then
    sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'
    exit 2
fi
in="${args[0]}"
name="$(basename "$in")"
out="${args[1]:-${name%.*}.png}"
size="${args[2]:-1072x1448}"
if [[ ! "$size" =~ ^([0-9]+)x([0-9]+)$ ]]; then
    echo "Tamaño no válido: $size (escribe ANCHOxALTO, como 1072x1448)" >&2
    exit 2
fi
width="${BASH_REMATCH[1]}"
height="${BASH_REMATCH[2]}"
command -v magick > /dev/null || { echo "Falta ImageMagick (magick)" >&2; exit 1; }
[[ -f "$in" ]] || { echo "No existe: $in" >&2; exit 1; }

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# The 16 greys of e-ink: #000000, #111111 … #FFFFFF.
greys=()
for level in 0 1 2 3 4 5 6 7 8 9 a b c d e f; do
    greys+=("xc:#$level$level$level$level$level$level")
done
magick "${greys[@]}" +append "$tmp/greys.png"

source_image="$in"
dither=(-dither FloydSteinberg)
if [[ "${in,,}" == *.svg ]]; then
    command -v rsvg-convert > /dev/null || { echo "Falta rsvg-convert (librsvg)" >&2; exit 1; }
    rsvg-convert -w "$width" -h "$height" --keep-aspect-ratio "$in" -o "$tmp/drawing.png"
    source_image="$tmp/drawing.png"
    dither=(+dither)
fi
lighten=()
if [[ $soft == 1 ]]; then
    lighten=(+level 40%,100%)
fi

magick "$source_image" -auto-orient -background white -alpha remove -alpha off \
    -resize "${width}x${height}^" -gravity center -extent "${width}x${height}" \
    -colorspace Gray "${lighten[@]}" "${dither[@]}" -remap "$tmp/greys.png" \
    -strip -define png:color-type=0 -define png:bit-depth=8 "$out"
echo "$out: ${width}×${height}, 16 grises"
