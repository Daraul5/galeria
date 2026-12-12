#!/usr/bin/env bash
# Crea dist/galeria.koplugin-<versión>.zip, listo para descomprimir en koreader/plugins/, con
# solo los archivos que git no ignora (tools/stage-plugin.sh), y dist/notas-<versión>.md con la
# parte de CHANGELOG.md de esa versión, para la página de la versión en GitHub.
# La versión sale de VERSION en galeria.koplugin/_meta.lua. Si la carpeta del plugin tiene
# cambios sin commit, el zip lleva «-dirty» en el nombre: no es para publicar.
set -euo pipefail
cd "$(dirname "$0")/.."

make --no-print-directory check
version="$(sed -n 's/^local VERSION = "\(.*\)"$/\1/p' galeria.koplugin/_meta.lua)"
if [ -z "$version" ]; then
    echo "Falta VERSION en galeria.koplugin/_meta.lua" >&2
    exit 1
fi
notes="$(awk -v v="## $version " '
    index($0, v) == 1 { on = 1; next }
    /^## / { on = 0 }
    on && (seen || NF) { seen = 1; print }' CHANGELOG.md)"
if [ -z "$notes" ]; then
    echo "CHANGELOG.md no tiene la sección «## $version (fecha)»" >&2
    exit 1
fi
name="galeria.koplugin-$version"
if [ -n "$(git status --porcelain -- galeria.koplugin)" ]; then
    name="$name-dirty"
fi

mkdir -p dist
zipfile="$PWD/dist/$name.zip"
rm -f "$zipfile"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
tools/stage-plugin.sh "$stage"
(cd "$stage" && zip -qr "$zipfile" galeria.koplugin)
printf '%s\n' "$notes" > "dist/notas-$version.md"
echo "dist/$name.zip"
echo "dist/notas-$version.md"
