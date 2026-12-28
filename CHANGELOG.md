# Cambios

## Sin publicar

Nada todavía.

## 0.1.1 (2026-12-28)

Arreglos tras probar la 0.1.0 en el Kindle: menos fantasmas de tinta con portadas oscuras, y los fondos copiados a la carpeta del plugin ya aparecen. Para actualizar, descomprime `galeria.koplugin-0.1.1.zip` dentro de `koreader/plugins/`, encima de la versión anterior, y reinicia KOReader. Si guardaste fondos en `koreader/plugins/galeria.koplugin/assets/wallpapers/`, no borres esa carpeta antes de descomprimir: copia primero tus fondos a `koreader/settings/galeria/wallpapers/`.

### Arreglado
- **Fantasmas de tinta con portadas oscuras**: cada cambio de las imágenes en pantalla (abrir la galería o una imagen, pasar de página o de imagen, ocultar la descripción, despejar la pantalla, editar un texto, cambiar de fondo, girar) hace ahora un refresco completo con parpadeo (`full`), el que KOReader recomienda para imágenes grandes. Antes era un refresco sin parpadeo (`ui`) y uno completo solo cada 6 páginas. La hoja de fondos parpadea solo su parte de la pantalla al abrir y cerrar.
- **Fondos copiados a la carpeta del plugin**: las imágenes que copies a `koreader/plugins/galeria.koplugin/assets/wallpapers/`, junto a los fondos de serie, ahora salen en el selector como tuyas. Antes solo se buscaban en `koreader/settings/galeria/wallpapers/`, que sigue siendo la carpeta recomendada y gana si hay un archivo con el mismo nombre en las dos.
- `make smoke` comprueba el tipo de cada refresco y elige un fondo dejado en la carpeta del plugin, en la segunda página del selector; para eso prueba una copia del plugin, sin escribir nada en el proyecto.

## 0.1.0 (2026-12-12)

Primera versión de Galería, un rincón para ver tus imágenes enmarcadas y colgadas en una pared. Para instalarla, descomprime `galeria.koplugin-0.1.0.zip` dentro de la carpeta `koreader/plugins/` del lector y reinicia KOReader; está en *Herramientas → Galería*. Probada en un Kindle Basic 2024 con KOReader v2026.07.1.

### Añadido
- **La pared**: hasta 7 cuadros por página en filas escalonadas (1, 2, 1-2, 2-2, 2-1-2, 3-3 o 2-3-2, según cuántas imágenes haya), en orden por nombre de archivo. Se pasa de página deslizando, con los puntos de abajo o con las teclas de página.
- **El marco**, dibujado según la forma de cada imagen: marco oscuro con bisel, paspartú blanco con su corte, sombra dura, clavo y alambre, solo con grises lisos. En modo nocturno la imagen conserva sus colores.
- **La vista en grande**: el cuadro, a todo lo ancho, y una tarjeta con el título (Caveat) y la descripción, que solo ocupa lo que necesita su texto y se desplaza si es largo. Flechas y deslizar pasan de imagen y dan la vuelta al llegar al final; la X, Atrás o un toque en la pared alrededor regresan a la pared, en la página de la última imagen vista.
- **Ocultar la descripción**: el botón de arriba, o un toque en la imagen, quita la tarjeta y el cuadro ocupa toda la pantalla; otro toque la regresa. Se recuerda para todas las imágenes, también después de reiniciar.
- **Pantalla despejada**: en la vista en grande, el botón de las cuatro esquinas deja solo el cuadro, sin barra de arriba ni tarjeta. Deslizar sigue pasando de imagen; un toque en cualquier parte, o Atrás, regresa todo. No se recuerda.
- **Descripciones**: un `.txt` junto a la imagen (primera línea, título; el resto, descripción), con o sin BOM y con finales de línea de Windows. «Editar» abre el texto completo; lo editado se guarda en `koreader/settings/galeria.lua` y «Restaurar» regresa al texto del archivo.
- **Fondos de pantalla**: seis de serie, dibujados como SVG en `tools/wallpapers/` y convertidos con `make wallpapers`; «Sin fondo»; y los tuyos, copiados a `koreader/settings/galeria/wallpapers/` (se saltan los ocultos y los de más de 4 MB). Se eligen en una hoja con miniaturas, 8 por página, y se aplican al tocarlos.
- La luz, el modo nocturno y el giro de pantalla de KOReader siguen funcionando con la galería abierta; al girar, la pared se vuelve a dibujar, también si se gira desde el menú de otro plugin.
- **Los menús de arriba siguen funcionando**: deslizar hacia abajo desde el borde de arriba, gesto que Galería no usa, pasa a la pantalla de abajo y abre su menú sobre la galería: el de KOReader en el explorador o en un libro, o el de otro plugin de pantalla de inicio.
- Entrada *Herramientas → Galería* y acción «Abrir galería» para un gesto.
- Pruebas: geometría de páginas y marcos, nombres y textos de las imágenes, fondos, traducciones, `require` e independencia de otros plugins (`make check`); y `make smoke`, que en KOReader de escritorio recorre la pared, el menú de KOReader sobre la galería, la vista en grande, ocultar la descripción, la pantalla despejada, editar y restaurar, el modo nocturno, los fondos, el giro (también hecho desde fuera) y la galería vacía, con capturas.
