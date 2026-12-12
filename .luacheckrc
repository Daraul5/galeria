-- Same base as koreader/.luacheckrc (std, self), but stricter: no ignored warnings.
std = "luajit"
self = false
unused_args = false
max_line_length = 100

-- Galería defines no globals, and reads none of KOReader's: its settings are its own file
-- (galeria/store.lua).
globals = {}
read_globals = {}

exclude_files = { "koreader/", ".koreader-home/", ".koreader-smoke/" }

-- Translation catalogs hold long strings on purpose.
files["galeria.koplugin/galeria/locale/"] = { max_line_length = false }

files["spec/"] = { std = "+busted" }

-- The smoke test checks KOReader's own night mode setting.
files["tools/smoke-patch.lua"] = { read_globals = { "G_reader_settings" } }
