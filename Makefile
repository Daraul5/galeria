# Galería: tareas de desarrollo. `make help` las lista.

PLUGIN      := galeria.koplugin
# luacheck y busted se instalan con `luarocks --local`.
export PATH := $(HOME)/.luarocks/bin:$(PATH)
LUA_FILES    = $(shell find $(PLUGIN) spec tools -name '*.lua')

.PHONY: help check syntax lint fmt fmt-check test run smoke deploy release wallpapers

help:
	@echo "make check      formato + sintaxis LuaJIT + luacheck + tests (obligatorio antes de cada commit)"
	@echo "make fmt        formatea el código con StyLua"
	@echo "make test       ejecuta los tests de busted"
	@echo "make run        abre KOReader de escritorio a 1072x1448 con un perfil de prueba limpio"
	@echo "make smoke      prueba automática en KOReader de escritorio: abre la galería, hace capturas y cierra"
	@echo "make deploy     copia el plugin al Kindle por MTP en una sola sesión (PICTURES=… WALLPAPERS=… para llevar imágenes y fondos)"
	@echo "make release    crea dist/galeria.koplugin-<versión>.zip y sus notas"
	@echo "make wallpapers convierte los fondos de tools/wallpapers/ en los PNG de $(PLUGIN)/assets/wallpapers/"

check: fmt-check syntax lint test
	@echo "check: todo correcto"

# Rechaza sintaxis de Lua 5.3/5.4 que LuaJIT no carga (//, &, |, <const>...).
syntax:
	@for f in $(LUA_FILES); do luajit -b "$$f" /dev/null || exit 1; done
	@echo "syntax: $(words $(LUA_FILES)) archivos válidos para LuaJIT"

lint:
	luacheck $(PLUGIN) spec tools

fmt:
	stylua $(PLUGIN) spec tools

fmt-check:
	stylua --check $(PLUGIN) spec tools

test:
	busted

run:
	tools/run.sh

smoke:
	tools/smoke.sh

# Una sola sesión MTP: el plugin y, si se dan, PICTURES y WALLPAPERS (carpetas locales).
deploy:
	tools/deploy.sh $(if $(PICTURES),--pictures "$(PICTURES)") $(if $(WALLPAPERS),--wallpapers "$(WALLPAPERS)")

release:
	tools/release.sh

# Each SVG of tools/wallpapers/ becomes a PNG of the screen's size in the 16 greys of e-ink.
wallpapers:
	@for f in tools/wallpapers/*.svg; do \
		tools/make-wallpaper.sh "$$f" "$(PLUGIN)/assets/wallpapers/$$(basename "$$f" .svg).png" || exit 1; \
	done
