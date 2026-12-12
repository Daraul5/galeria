#!/usr/bin/env bash
# Copia galeria.koplugin al Kindle por MTP con kindle-mtp (~/Proyectos/kindle-mtp-toolkit): solo
# los archivos que git no ignora (tools/stage-plugin.sh). Si se le dan, copia también una carpeta
# de imágenes y una de fondos. Todo va en UN solo `kindle-mtp send`, es decir, en una sola sesión
# MTP: el Kindle reinicia su conexión USB cada vez que se cierra una, así que no conviene abrir
# varias seguidas (ni para revisar con `tree` después: el resumen de `send` ya dice si algo falló).
#
#   tools/deploy.sh [--pictures CARPETA] [--wallpapers CARPETA]
#   make deploy [PICTURES=CARPETA] [WALLPAPERS=CARPETA]
#
# Las imágenes van a /koreader/settings/galeria/pictures/ y los fondos a
# /koreader/settings/galeria/wallpapers/. Nunca se borra nada en el Kindle.
# --force: kindle-mtp se salta los archivos con el mismo nombre y tamaño, y un archivo
# editado puede conservar su tamaño.
set -euo pipefail
cd "$(dirname "$0")/.."

pairs=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        --pictures | --wallpapers)
            [[ -d "${2:-}" ]] || { echo "No es una carpeta: ${2:-(falta)}" >&2; exit 2; }
            pairs+=("$2" "/koreader/settings/galeria/${1#--}")
            shift 2
            ;;
        *)
            sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//' >&2
            exit 2
            ;;
    esac
done

# kindle-mtp del PATH, o el compilado en ../kindle-mtp-toolkit/ (o el que indique KINDLE_MTP).
mtp="${KINDLE_MTP:-$(command -v kindle-mtp || true)}"
if [[ -z "$mtp" && -x ../kindle-mtp-toolkit/kindle-mtp ]]; then
    mtp="../kindle-mtp-toolkit/kindle-mtp"
fi
if [[ -z "$mtp" ]]; then
    echo "Falta kindle-mtp. Compílalo en ~/Proyectos/kindle-mtp-toolkit (make) o instálalo (sudo make install)." >&2
    exit 1
fi

if [[ "${SKIP_CHECK:-0}" != 1 ]]; then
    make --no-print-directory check
fi

stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
tools/stage-plugin.sh "$stage"
"$mtp" send --force "$stage/galeria.koplugin" /koreader/plugins/galeria.koplugin "${pairs[@]}"
echo "Listo. Reinicia KOReader en el Kindle."
echo "Si algo falla: $mtp get /koreader/crash.log ./crash.log"
