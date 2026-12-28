# Galería

Un rincón tranquilo para [KOReader](https://github.com/koreader/koreader): tus imágenes enmarcadas y colgadas en una pared. Tocas una y se ve en grande, con su título y su descripción. Está pensada para el Kindle Basic 2024 y se adapta a otras pantallas.

> Estado: **versión 0.1**, probada en un Kindle Basic 2024 con KOReader v2026.07.1.

[English](README.en.md)

## Qué hace

- **Una pared de cuadros**: hasta 7 por página, en filas escalonadas, y se pasa de página deslizando o con los puntos de abajo.
- **Cada imagen con su marco**, dibujado por Galería según su forma (cuadrada, horizontal o vertical): marco, paspartú blanco, sombra, clavo y alambre. En modo nocturno, la imagen conserva sus colores.
- **La vista en grande**: al tocar un cuadro, se ve grande con una tarjeta que tiene el título y la descripción; la tarjeta solo ocupa lo que necesita su texto. Para ver solo la imagen, todavía más grande, oculta la descripción con el botón de arriba o tocando la imagen; Galería lo recuerda. Se pasa a la siguiente o a la anterior con las flechas o deslizando, y se cierra con la X o tocando la pared alrededor.
- **Pantalla despejada**: el botón de las cuatro esquinas quita todo menos el cuadro, sin botones ni tarjeta. Deslizando sigues pasando de imagen, y un toque (o Atrás) regresa todo.
- **Descripciones fijas o editables**: salen de un `.txt` junto a la imagen, y se pueden cambiar en el lector con «Editar». «Restaurar» regresa al texto del archivo.
- **Fondos de pantalla**: seis de serie (yeso, ladrillo, madera, lino, rayas y damasco), «Sin fondo» y los tuyos.
- **Sin fantasmas de tinta**: cada vez que cambian las imágenes en pantalla (al abrir, pasar de página o de imagen, ocultar la descripción o cambiar de fondo), la pantalla hace un refresco completo, con un parpadeo, para que las portadas oscuras no dejen rastro.
- **No te quita tus menús**: con la galería abierta, deslizar hacia abajo desde el borde de arriba abre el menú de arriba de la pantalla que está debajo, sea el de KOReader o el de tu pantalla de inicio. La luz, el modo nocturno y el giro también siguen funcionando.
- En español y en inglés, y funciona sola: no necesita ningún otro plugin.

## Instalar

1. Descarga `galeria.koplugin-<versión>.zip` de la última versión, en [Releases](../../releases).
2. Descomprímelo dentro de la carpeta `koreader/plugins/` del lector, de modo que quede `koreader/plugins/galeria.koplugin/`. Un Kindle reciente solo se ve por USB si está fuera de KOReader.
3. Reinicia KOReader. Galería está en *Herramientas → Galería*, y la acción «Abrir galería» se puede poner en un gesto.

## Tus imágenes

Copia imágenes PNG, JPG o WebP a `koreader/settings/galeria/pictures/` (Galería crea la carpeta la primera vez que se abre):

```
koreader/settings/galeria/pictures/
  1994-verano.png
  1994-verano.txt
  faro.jpg
```

- Se ordenan por nombre de archivo, así que un prefijo como `1994-` o `01-` decide el orden.
- **Título y descripción**: un `.txt` con el mismo nombre que la imagen. Su primera línea es el título y el resto, la descripción. Sin `.txt`, el título sale del nombre del archivo y no hay descripción.
- Lo que edites en el lector se guarda aparte, en `koreader/settings/galeria.lua`; tu `.txt` no se toca.
- Para que se vean nítidas en grande, usa imágenes de unos 1000 px o más por lado.

## Tus fondos

Copia una imagen PNG o JPG a `koreader/settings/galeria/wallpapers/` y aparece en el selector (el botón de la imagen, arriba a la derecha). Si tienes más de 8 fondos, el selector tiene páginas: pásalas con sus flechas. Los archivos de más de 4 MB se saltan.

Galería también reconoce las imágenes que copies a su propia carpeta de fondos, `koreader/plugins/galeria.koplugin/assets/wallpapers/`, junto a los de serie. Pero es mejor la primera carpeta: la del plugin se pierde si lo borras para reinstalarlo. Para dejar una foto del tamaño de la pantalla y en los 16 grises del e-ink:

```bash
tools/make-wallpaper.sh foto.jpg mi-fondo.png            # 1072×1448
tools/make-wallpaper.sh foto.jpg mi-fondo.png --soft     # más clara, para que no compita con los cuadros
```

## Desarrollar

Necesitas `luajit`, `luacheck`, `busted`, `stylua`, ImageMagick (`magick`), `rsvg-convert` y, para probar en el escritorio, `koreader-bin` (AUR).

```bash
git submodule update --init --depth 1 koreader   # código de KOReader para comprobar las APIs
git -C koreader submodule update --init --depth 1 base
make check                                       # formato, sintaxis LuaJIT, luacheck y pruebas
make smoke                                       # prueba en KOReader de escritorio, sin ventana
make run                                         # KOReader de escritorio con Galería e imágenes de ejemplo
make deploy                                      # copia al Kindle por USB (MTP), fuera de KOReader
make deploy PICTURES=~/mis-imagenes              # lo mismo, y tus imágenes, en la misma sesión MTP
make wallpapers                                  # convierte tools/wallpapers/*.svg en los fondos de serie
```

Las reglas para trabajar en el código están en `CLAUDE.md`.

## Licencia

AGPL-3.0, la misma que KOReader. La fuente Caveat va con su licencia OFL (`galeria.koplugin/assets/fonts/OFL-Caveat.txt`).
