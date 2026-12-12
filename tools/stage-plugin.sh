#!/usr/bin/env bash
# Copia a <carpeta>/galeria.koplugin solo los archivos del plugin que git no ignora: los
# registrados y los nuevos. Así no salen al Kindle ni al zip las carpetas .sdr que KOReader
# deja junto a un archivo abierto como documento, ni nada más de lo que ignora .gitignore.
# Uso: tools/stage-plugin.sh <carpeta>   (la usan deploy.sh y release.sh)
set -euo pipefail
cd "$(dirname "$0")/.."

dest="${1:?Uso: tools/stage-plugin.sh <carpeta>}"
mkdir -p "$dest"
# --ignore-missing-args: un archivo registrado que se borró y aún no tiene commit no es error.
git ls-files -z --cached --others --exclude-standard -- galeria.koplugin |
    rsync -a --from0 --files-from=- --ignore-missing-args ./ "$dest/"
