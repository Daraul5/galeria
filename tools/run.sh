#!/usr/bin/env bash
# Abre KOReader de escritorio con Galería enlazada en un perfil de prueba limpio (.koreader-home/),
# así nunca se tocan tus ajustes reales. La ventana tiene el tamaño del Kindle Basic 2024.
set -euo pipefail
cd "$(dirname "$0")/.."

if ! command -v koreader >/dev/null; then
    echo "Falta KOReader de escritorio. Instálalo con: paru -S koreader-bin (o yay -S koreader-bin)" >&2
    exit 1
fi

home="$PWD/.koreader-home"
mkdir -p "$home/plugins" "$home/patches"
ln -sfn "$PWD/galeria.koplugin" "$home/plugins/galeria.koplugin"
# CachyOS: evita que KOReader se crea un Kobo (ver el archivo del parche).
cp tools/dev-patch-no-kobo-probe.lua "$home/patches/1-galeria-dev-no-kobo-probe.lua"
# La primera vez, nueve imágenes de ejemplo para tener algo que colgar. Para probar la galería
# vacía, borra .koreader-home/settings/galeria/pictures/ y crea la carpeta vacía.
if [[ ! -d "$home/settings/galeria/pictures" ]]; then
    tools/sample-pictures.sh "$home/settings/galeria/pictures"
fi

export KO_HOME="$home"                             # koreader/datastorage.lua:19
# Con un gestor de ventanas en mosaico, deja la ventana flotante para que conserve el tamaño.
export EMULATE_READER_W="${EMULATE_READER_W:-1072}" # koreader/base/ffi/SDL3.lua:118
export EMULATE_READER_H="${EMULATE_READER_H:-1448}"
export EMULATE_BW_SCREEN=1                         # grises, como el e-ink (base/ffi/framebuffer_SDL3.lua:21)

echo "Registro en $home/koreader.log"
koreader "$@" 2>&1 | tee "$home/koreader.log"
