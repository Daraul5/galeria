# Galería: instrucciones para trabajar en este repositorio

Galería (`galeria.koplugin`) es un plugin de KOReader que cuelga imágenes enmarcadas en una pared, pensado para un Kindle Basic 2024 (1072×1448, 300 ppi).

## Reglas

- **El código de KOReader manda.** Toda API se comprueba en `koreader/`, el submódulo fijado a la versión del Kindle (v2026.07.1), y se anota de dónde sale (`archivo:línea`) en un comentario.
- **Independencia.** Ningún `require`, ajuste, recurso ni código de otros plugins de pantalla de inicio o de estantería. `spec/independence_spec.lua` lo vigila.
- `require` propios siempre como `"galeria/…"`; todos al principio del archivo, en variables `local`. Sin globales.
- Colores, medidas y fuentes salen solo de `galeria/theme.lua`. Medidas con `Theme.px(n)`, donde `n` son píxeles de la maqueta a 1072 de ancho.
- Nadie llama a `UIManager:setDirty` ni pasa tipos de refresco salvo `galeria/refresh.lua`.
- Solo Lua 5.1/LuaJIT: nada de `//`, operadores de bits, `utf8` ni `<const>`.
- Código y comentarios en inglés. Todo texto visible con `_()` y su traducción en `galeria/locale/es.lua`.
- Nunca se escriben datos dentro de `galeria.koplugin/`: las imágenes y los fondos del usuario van en `koreader/settings/galeria/`, y sus ajustes en `koreader/settings/galeria.lua`.
- La lógica sin KOReader (`layout.lua`, `pictures.lua`, `wallpapers.lua`) lleva sus pruebas en `spec/`.
- Archivos de 600 líneas como máximo.

## Comandos

```bash
make check       # formato + sintaxis LuaJIT + luacheck + busted: obligatorio antes de dar algo por hecho
make fmt         # formatea con StyLua
make smoke       # prueba sin ventana (tools/smoke.sh y tools/smoke-patch.lua); capturas en .koreader-smoke/shots/
make run         # KOReader de escritorio a 1072×1448 con un perfil de prueba (.koreader-home/)
make deploy      # copia al Kindle por MTP con kindle-mtp, solo lo que git no ignora, en UNA sesión;
                 # PICTURES=carpeta y WALLPAPERS=carpeta van en esa misma sesión. No abras más
                 # sesiones para revisar (tree, ls): cada una reinicia la conexión USB del Kindle
make wallpapers  # convierte tools/wallpapers/*.svg en los PNG de assets/wallpapers/
```

## Commits

Conventional Commits, en inglés y en imperativo, en ramas `feat/…` o `fix/…`. **Nunca** lleva líneas `Co-Authored-By` ni otras de atribución. Solo se hace commit cuando el usuario lo pide, después de probar. Nunca se suben imágenes del usuario ni capturas.

## Al terminar una tarea

Un informe honesto: sintaxis, luacheck, busted, escritorio, Kindle y las APIs verificadas. Nunca digas que algo funciona en el Kindle sin haberlo probado allí.
