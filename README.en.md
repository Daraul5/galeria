# Galería

A quiet corner for [KOReader](https://github.com/koreader/koreader): your pictures, framed and hung on a wall. Tap one to see it large, with its title and description. Made for the Kindle Basic 2024, and it adapts to other screens.

> Status: **version 0.1**, tested on a Kindle Basic 2024 with KOReader v2026.07.1.

[Español](README.md)

## What it does

- **A wall of frames**: up to 7 a page in staggered rows; swipe or tap the dots to turn the page.
- **A frame for each picture**, drawn by Galería to fit its shape (square, landscape or portrait): frame, white mat, shadow, nail and wire. In night mode, pictures keep their colors.
- **The large view**: tap a frame to see it large, with a card holding its title and description, only as tall as its text needs. To see the picture alone, even larger, hide the description with the button at the top or a tap on the picture; Galería remembers it. Arrows or a swipe go to the next or previous picture; the X or a tap on the wall around closes it.
- **A clear screen**: the four-corner button leaves only the frame, with no buttons and no card. Swipes still turn the pictures, and a tap (or Back) brings everything back.
- **Fixed or editable descriptions**: they come from a `.txt` file next to the picture, and can be changed on the device with "Edit". "Restore" goes back to the file's text.
- **Wallpapers**: six built in (plaster, brick, wood, linen, stripes and damask), "No wallpaper" and your own.
- **No e-ink ghosts**: whenever the pictures on screen change (opening, turning a page or a picture, hiding the description or changing the wallpaper), the screen does a full refresh, with a flash, so that dark covers leave no trace.
- **Your menus keep working**: with the gallery open, a swipe down from the top edge opens the top menu of the screen under it, KOReader's or your home screen's. Light, night mode and rotation keep working too.
- In English and Spanish, and it stands alone: no other plugin needed.

## Install

1. Download `galeria.koplugin-<version>.zip` from the latest version, in [Releases](../../releases).
2. Unzip it inside the `koreader/plugins/` folder of the device, so that it becomes `koreader/plugins/galeria.koplugin/`. A recent Kindle only shows up over USB outside KOReader.
3. Restart KOReader. Galería is in *Tools → Gallery*, and the "Open gallery" action can be bound to a gesture.

## Your pictures

Copy PNG, JPG or WebP pictures to `koreader/settings/galeria/pictures/` (Galería creates the folder the first time it opens):

```
koreader/settings/galeria/pictures/
  1994-summer.png
  1994-summer.txt
  lighthouse.jpg
```

- They are sorted by file name, so a prefix such as `1994-` or `01-` sets the order.
- **Title and description**: a `.txt` file with the picture's name. Its first line is the title, and the rest is the description. Without one, the title comes from the file name, with no description.
- Whatever you edit on the device is kept apart, in `koreader/settings/galeria.lua`; your `.txt` file is never changed.
- For sharp large views, use pictures of about 1000 px a side or more.

## Your wallpapers

Copy a PNG or JPG picture to `koreader/settings/galeria/wallpapers/` and it shows up in the picker (the picture button, top right). With more than 8 wallpapers, the picker has pages: turn them with its arrows. Files over 4 MB are skipped.

Galería also takes the pictures you copy to its own wallpaper folder, `koreader/plugins/galeria.koplugin/assets/wallpapers/`, next to the built-in ones. The first folder is better, though: the plugin's is lost if you delete the plugin to install it again. To turn a photo into one the size of the screen, in the 16 greys of e-ink:

```bash
tools/make-wallpaper.sh photo.jpg my-wallpaper.png          # 1072×1448
tools/make-wallpaper.sh photo.jpg my-wallpaper.png --soft   # lighter, so it stays behind the frames
```

## Development

See the Spanish README for the commands (`make check`, `make smoke`, `make run`, `make deploy`), and `CLAUDE.md` for the rules of the code.

## License

AGPL-3.0, the same as KOReader. The Caveat font comes with its OFL license (`galeria.koplugin/assets/fonts/OFL-Caveat.txt`).
