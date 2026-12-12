#!/usr/bin/env bash
# Fills a folder with nine sample pictures for the smoke test and for `make run`: square,
# landscape, portrait and panoramic, in PNG, JPG and WebP, so that the wall has two pages and
# every kind of frame. Three have a .txt file: a long one with a BOM and Windows line ends, a
# short one, and one with only a title. Drawn here, so nothing copyrighted goes into the repo.
#
#   tools/sample-pictures.sh FOLDER
#
# Needs ImageMagick (magick) and rsvg-convert.
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ $# -ne 1 ]]; then
    sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'
    exit 2
fi
out="$1"
mkdir -p "$out"

# A sky from one grey to another, a sun or a moon, and two hills.
scene() { # file width height sky_top sky_bottom
    local file="$1" w="$2" h="$3"
    local r=$((h / 9)) hill1=$((h * 6 / 10)) hill2=$((h * 3 / 4))
    magick -size "${w}x${h}" "gradient:$4-$5" \
        -fill white -stroke '#999999' -strokewidth 4 -draw "circle $((w * 7 / 10)),$((h / 4)) $((w * 7 / 10 + r)),$((h / 4))" \
        -stroke none -fill '#8a8a8a' -draw "ellipse $((w / 4)),$h $((w * 6 / 10)),$((h - hill1)) 180,360" \
        -fill '#5a5a5a' -draw "ellipse $((w * 3 / 4)),$h $((w * 6 / 10)),$((h - hill2)) 180,360" \
        "$file"
}

rsvg-convert -w 1500 -h 1000 tools/smoke-pictures/paisaje.svg -o "$out/02-paisaje.png"
rsvg-convert -w 900 -h 1300 tools/smoke-pictures/faro.svg -o "$out/03-faro.png"
scene "$out/01-jardin.png" 1000 1000 '#f2f2f2' '#bdbdbd'
scene "$out/04-ventana.jpg" 900 900 '#dddddd' '#9a9a9a'
scene "$out/05-mar.webp" 1800 700 '#eeeeee' '#aaaaaa'
scene "$out/06-torre.png" 700 1200 '#e6e6e6' '#8f8f8f'
scene "$out/07-ciudad.jpg" 1200 900 '#cfcfcf' '#f5f5f5'
scene "$out/08-montana.png" 900 1200 '#f7f7f7' '#a3a3a3'
scene "$out/09-luna.png" 1000 1000 '#555555' '#222222'

# A long description, saved as a Windows editor would: a BOM and CRLF line ends.
{
    printf '\xef\xbb\xbf'
    printf '%s\r\n' \
        "Valle al amanecer" \
        "La primera luz llega al valle cuando todavía hace frío. Las colinas se ven como capas de papel, una detrás de otra, y el sol apenas se asoma por encima de la última." \
        "" \
        "Esta descripción es larga a propósito: sirve para comprobar que el texto se desplaza dentro de la tarjeta cuando no cabe, deslizando hacia arriba o hacia abajo, sin que la imagen se mueva." \
        "" \
        "Los caminos blancos del fondo son los que se recorren a pie en verano. En invierno se cubren de escarcha y desaparecen hasta marzo." \
        "" \
        "Un último párrafo, para que sobre texto en la pantalla del Kindle y haya algo más que leer al bajar."
} > "$out/02-paisaje.txt"
printf 'Faro del norte\nEl faro que guía a los barcos en las noches de niebla.\n' > "$out/03-faro.txt"
printf 'La luna\n' > "$out/09-luna.txt"

echo "Imágenes de prueba en $out"
