#!/usr/bin/env bash
# Prueba de humo en KOReader de escritorio: abre Galería con un perfil desechable
# (.koreader-smoke/), hace capturas en .koreader-smoke/shots/ y se cierra sola.
# Uso: tools/smoke.sh [idioma]   (por defecto "es"; "C" = inglés)
set -euo pipefail
cd "$(dirname "$0")/.."

lang="${1:-es}"
home="$PWD/.koreader-smoke"
rm -rf "$home"
mkdir -p "$home/plugins" "$home/patches" "$home/shots" "$home/books"
# A copy of what `make deploy` sends, not a link: the test drops a wallpaper of the reader's in
# the plugin's own wallpaper folder, as one may do by mistake, and it must not land in the repo.
tools/stage-plugin.sh "$home/plugins"
cp galeria.koplugin/assets/wallpapers/rayas.png "$home/plugins/galeria.koplugin/assets/wallpapers/suelto.png"
cp tools/dev-patch-no-kobo-probe.lua "$home/patches/1-galeria-dev-no-kobo-probe.lua"
cp tools/smoke-patch.lua "$home/patches/2-galeria-smoke.lua"
# Nine sample pictures, and a wallpaper of the reader's with a hidden copy that must not show.
pictures="$home/settings/galeria/pictures"
tools/sample-pictures.sh "$pictures" > /dev/null
mkdir -p "$home/settings/galeria/wallpapers"
cp galeria.koplugin/assets/wallpapers/lino.png "$home/settings/galeria/wallpapers/prueba.png"
cp galeria.koplugin/assets/wallpapers/lino.png "$home/settings/galeria/wallpapers/._prueba.png"
# debug = true shows Galería's logger.dbg lines (koreader/reader.lua:73). home_dir keeps the file
# browser out of the whole $HOME (koreader/frontend/device/sdl/device.lua:70).
printf 'return {\n    ["language"] = "%s",\n    ["debug"] = true,\n    ["home_dir"] = "%s",\n}\n' \
    "$lang" "$home/books" > "$home/settings.reader.lua"

export KO_HOME="$home" GALERIA_SMOKE_SHOTS="$home/shots"
export EMULATE_READER_W=1072 EMULATE_READER_H=1448 EMULATE_BW_SCREEN=1
# No window on screen, and the exact Kindle size even under a tiling window manager.
export SDL_VIDEO_DRIVER="${SDL_VIDEO_DRIVER:-offscreen}"

# Runs KOReader once with the given phase of tools/smoke-patch.lua; its log goes to
# $home/koreader-<phase>.log. Passing a folder opens the file browser directly, skipping
# the quick start guide (koreader/reader.lua:250).
run_phase() {
    log="$home/koreader-$1.log"
    GALERIA_SMOKE_PHASE="$1" timeout 120 koreader "$home/books" > "$log" 2>&1 || true
    if ! grep -q "Galeria smoke: done" "$log"; then
        echo "La fase «$1» no terminó. Registro: $log" >&2
        grep -nE "Galeria|ERROR|Error when loading|traceback" "$log" >&2 || true
        exit 1
    fi
    if grep -nE "Error when loading.*galeria|galeria.*(error|traceback)" "$log"; then
        exit 1
    fi
}
# Checks that the lines appear in the log, in this order.
expect_in_order() {
    if ! WANT="$(printf '%s\n' "$@")" awk '
        BEGIN { n = split(ENVIRON["WANT"], lines, "\n"); i = 1 }
        i <= n && index($0, lines[i]) { i++ }
        END { if (i <= n) { print "Falló: no aparece «" lines[i] "»"; exit 1 } }
    ' "$log" >&2; then
        echo "Registro: $log" >&2
        grep -n "Galeria smoke" "$log" >&2
        exit 1
    fi
}

run_phase wall
expect_in_order \
    "Galeria smoke: refresh galeria_wall full" \
    "Galeria smoke: on top after opening: galeria_wall" \
    "Galeria smoke: wall after opening: page 1 of 2, 7 pictures, wallpaper builtin:yeso" \
    "Galeria smoke: KOReader's menu over the gallery: yes" \
    "Galeria smoke: on top after closing KOReader's menu: galeria_wall" \
    "Galeria smoke: refresh galeria_wall full" \
    "Galeria smoke: wall after swipe west: page 2 of 2, 2 pictures" \
    "Galeria smoke: wall after swipe west at the end: page 2 of 2" \
    "Galeria smoke: wall after swipe east: page 1 of 2, 7 pictures" \
    "Galeria smoke: found picture 2: yes" \
    "Galeria smoke: refresh galeria_zoom full" \
    "Galeria smoke: on top after the picture: galeria_zoom" \
    "Galeria smoke: zoom after opening: 2 / 9 Valle al amanecer edited=false description=shown" \
    "Galeria smoke: found description: yes" \
    "Galeria smoke: refresh galeria_zoom full" \
    "Galeria smoke: zoom after hiding the description: 2 / 9 Valle al amanecer edited=false description=hidden" \
    "Galeria smoke: found picture: yes" \
    "Galeria smoke: zoom after tapping the picture: 2 / 9 Valle al amanecer edited=false description=shown clear=false" \
    "Galeria smoke: found clear: yes" \
    "Galeria smoke: zoom after clearing: 2 / 9 Valle al amanecer edited=false description=hidden clear=true" \
    "Galeria smoke: buttons on the cleared screen: no" \
    "Galeria smoke: zoom after swipe west on the cleared screen: 3 / 9 Faro del norte edited=false description=hidden clear=true" \
    "Galeria smoke: zoom after swipe east on the cleared screen: 2 / 9 Valle al amanecer edited=false description=hidden clear=true" \
    "Galeria smoke: zoom after tapping the cleared picture: 2 / 9 Valle al amanecer edited=false description=shown clear=false" \
    "Galeria smoke: zoom after Back on the cleared screen: 2 / 9 Valle al amanecer edited=false description=shown clear=false" \
    "Galeria smoke: found edit: yes" \
    "Galeria smoke: text input open: yes" \
    "Galeria smoke: text to edit: Valle al amanecer" \
    "Galeria smoke: zoom after Save: 2 / 9 Valle con niebla edited=true" \
    "Galeria smoke: zoom after swipe west: 3 / 9 Faro del norte edited=false" \
    "Galeria smoke: zoom after previous: 2 / 9 Valle con niebla edited=true" \
    "Galeria smoke: zoom after previous: 1 / 9 01 jardin edited=false" \
    "Galeria smoke: zoom after previous at the first: 9 / 9 La luna edited=false description=shown" \
    "Galeria smoke: zoom hidden for the restart: 9 / 9 La luna edited=false description=hidden" \
    "Galeria smoke: refresh on closing galeria_zoom full" \
    "Galeria smoke: on top after a tap outside the card: galeria_wall" \
    "Galeria smoke: wall after the enlarged view: page 2 of 2, 2 pictures" \
    "Galeria smoke: night mode: true" \
    "Galeria smoke: night mode: false" \
    "Galeria smoke: refresh galeria_wallpapers flashui" \
    "Galeria smoke: on top after the wallpaper button: galeria_wallpapers" \
    "Galeria smoke: wallpapers: none builtin:yeso builtin:ladrillo builtin:madera builtin:lino builtin:rayas builtin:damasco user:prueba.png user:suelto.png" \
    "Galeria smoke: refresh all full" \
    "Galeria smoke: wallpaper chosen: builtin:ladrillo" \
    "Galeria smoke: found next: yes" \
    "Galeria smoke: found wallpaper user:suelto.png: yes" \
    "Galeria smoke: wallpaper chosen: user:suelto.png" \
    "Galeria smoke: found wallpaper user:prueba.png: yes" \
    "Galeria smoke: wallpaper chosen: user:prueba.png" \
    "Galeria smoke: refresh on closing galeria_wallpapers flashui" \
    "Galeria smoke: on top after closing the sheet: galeria_wall" \
    "Galeria smoke: size after rotating: 1448x1072 wall 1448x1072" \
    "Galeria smoke: wall after rotating: page 2 of 2, 2 pictures" \
    "Galeria smoke: size after rotating back: 1072x1448 wall 1072x1448" \
    "Galeria smoke: size after turning from elsewhere: 1448x1072 gallery 1448x1072" \
    "Galeria smoke: size after turning back from elsewhere: 1072x1448 gallery 1072x1448" \
    "Galeria smoke: on top after closing: filemanager"

if [[ ! -f "$home/settings/galeria.lua" ]]; then
    echo "Falló: Galería no guardó $home/settings/galeria.lua" >&2
    exit 1
fi

# Same profile, new KOReader: the wallpaper, the edited text and the hidden description must
# still be there.
run_phase restart
expect_in_order \
    "Galeria smoke: wall after the restart: page 1 of 2, 7 pictures, wallpaper user:prueba.png" \
    "Galeria smoke: zoom after the restart: 2 / 9 Valle con niebla edited=true description=hidden" \
    "Galeria smoke: zoom after showing the description: 2 / 9 Valle con niebla edited=true description=shown" \
    "Galeria smoke: found restore: yes" \
    "Galeria smoke: on top after Restore: confirm box" \
    "Galeria smoke: zoom after restoring: 2 / 9 Valle al amanecer edited=false" \
    "Galeria smoke: on top after closing the zoom: galeria_wall" \
    "Galeria smoke: wallpaper chosen: none" \
    "Galeria smoke: on top after a tap above the sheet: galeria_wall" \
    "Galeria smoke: on top after closing: filemanager"

# No pictures: the empty wall, with where to copy them.
rm -rf "$pictures"
run_phase empty
expect_in_order \
    "Galeria smoke: wall empty: page 1 of 1, 0 pictures" \
    "Galeria smoke: on top after closing: filemanager"

# The slowest opening of the wall, up to its first paint (galeria/wall_screen.lua). On the
# desktop, far below the Kindle.
slowest=$(grep -ho "Galeria: wall painted in [0-9.]*" "$home"/koreader-*.log |
    grep -o "[0-9.]*$" | sort -n | tail -1)
if [ -z "$slowest" ]; then
    echo "Falló: no se midió cuánto tarda en abrir la pared" >&2
    exit 1
fi
echo "Abrir la pared: $slowest ms como mucho, hasta pintarse"
echo "Prueba de humo correcta. Capturas en $home/shots/"
