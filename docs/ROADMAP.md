# ROADMAP — Löve2D Atlas Inspector

Ruta de trabajo derivada de `SPECS.md`. Cada fase agrupa tareas relacionadas y produce un hito verificable antes de pasar a la siguiente.

---

## Fase 0 · Bootstrap del proyecto
- [x] Crear estructura base del proyecto Löve2D (`main.lua`, `conf.lua`, carpeta de assets).
- [x] Definir punto de entrada en `love.load` con la configuración de ventana.
- [x] Aplicar `love.graphics.setDefaultFilter("nearest", "nearest")` desde el inicio (criterio "pixel perfect" de §5).
- [x] Confirmar que el proyecto abre con un bucle `love.draw` mínimo (color de fondo + texto "Atlas Inspector").

---

## Fase 1 · Modelo de datos — `AtlasViewer`
- [x] Definir el módulo/tabla `AtlasViewer` con los campos del §2.1:
  - [x] `image` (referencia a `love.graphics.Image`).
  - [x] `tile_w`, `tile_h` (dimensiones activas, inicializar con valores por defecto, ej. 32×32).
  - [x] `cols`, `rows` (calculados como `image.width / tile_w` y `image.height / tile_h`).
  - [x] `hover_x`, `hover_y` (Base 0, inicializados en `nil` o `-1`).
- [x] Crear función `recompute_grid()` que recalcule `cols`/`rows` cuando cambie el tamaño de tile o se cargue una imagen nueva.

---

## Fase 2 · Cámara — `Camera`
- [x] Definir el módulo `Camera` con los campos del §2.2: `x`, `y`, `zoom`, `is_panning`.
- [x] Implementar `screenToWorld(sx, sy)` aplicando la transformación inversa (restar offset y dividir por zoom).
- [x] Aplicar clamp de `zoom` entre `0.1` y `10` (`math.max(0.1, math.min(zoom, 10))`).
- [x] Preparar la función de aplicación de transformaciones para usarla dentro de `push/pop` en el render (§4.1).

---

## Fase 3 · Carga de imagen (Drag & Drop)
- [x] Suscribirse a `love.filedropped`.
- [x] Leer el archivo con `file:read("data")` y envolver `love.image.newImageData` en `pcall` para evitar crashes con formatos no compatibles.
- [x] Convertir el `ImageData` válido a `love.graphics.Image` y asignarlo a `AtlasViewer.image`.
- [x] Resetear la cámara (`x = 0`, `y = 0`, `zoom = 1`) y la cuadrícula al cargar un atlas nuevo (§3.1).
- [x] Manejar el caso de archivo inválido: loggear aviso sin tumbar la app.

---

## Fase 4 · Redimensionamiento dinámico de tiles
- [x] Capturar teclas de flechas en `love.keypressed` (§3.2):
  - [x] `left`/`right` → ajustar `tile_w` con paso `±1`.
  - [x] `up`/`down` → ajustar `tile_h` con paso `±1`.
  - [x] Si `Shift` está presionado → paso de `±8` para iteración rápida.
- [x] Aplicar `math.max(1, ...)` para garantizar el mínimo de `1px` por tile.
- [x] Llamar a `recompute_grid()` después de cada cambio para refrescar `cols`/`rows`.
- [x] Actualizar el HUD con el nuevo tamaño de tile.

---

## Fase 5 · Navegación y zoom
- [x] **Paneo con clic derecho** (§3.3):
  - [x] En `love.mousepressed`, botón derecho → `Camera.is_panning = true`.
  - [x] En `love.mousereleased`, botón derecho → `Camera.is_panning = false`.
  - [x] En `update(dt)`, si `is_panning`, calcular `dx`/`dy` desde la última posición y actualizar `Camera.x`/`Camera.y`.
- [x] **Zoom con rueda**:
  - [x] Suscribirse a `love.wheelmoved` y multiplicar/dividir `Camera.zoom` por `1.1`.
  - [x] Mantener el clamp `0.1 ≤ zoom ≤ 10`.
- [x] (Opcional) Anclar el zoom al cursor para que el paneo no salte al hacer zoom.

---

## Fase 6 · Pipeline de render — `love.draw`
- [x] **Espacio de mundo** (§4.1):
  - [x] `love.graphics.push()` + aplicar transformaciones de la `Camera`.
  - [x] Dibujar la imagen base.
  - [x] Dibujar la cuadrícula con bucles `for` basados en `cols` y `rows` (verticales + horizontales).
  - [x] Dibujar el `highlight` del tile bajo el cursor (si existe).
  - [x] `love.graphics.pop()`.
- [x] **Espacio de UI** (§4.2):
  - [x] Fuera del bloque `push/pop`, dibujar la barra de estado inferior opaca.
  - [x] Mostrar coords del cursor, tamaño de tile, zoom y `cols`×`rows`.
  - [x] Renderizar tooltip flotante sobre el ratón con las coordenadas del tile.

---

## Fase 7 · Hover y exportación al portapapeles
- [x] En `update(dt)`, usar `Camera.screenToWorld` con `love.mouse.getPosition()` para calcular el píxel bajo el cursor.
- [x] Derivar `AtlasViewer.hover_x`/`hover_y` como `floor(worldX / tile_w)` y `floor(worldY / tile_h)`.
- [x] Implementar acción de copia (botón izquierdo sobre un tile) → `love.system.setClipboardText(...)` (§5).
- [x] Documentar que la salida es **Base 0** y dejar nota interna sobre sumar `+1` si el destino usa Base 1.

---

## Fase 8 · Pulido y validaciones finales
- [x] Probar drag & drop con `.png`, `.jpg` y un archivo inválido (`.txt`) para confirmar el `pcall`.
- [x] Verificar que la barra de UI no se distorsiona con zoom extremo.
- [x] Revisar la separación World/UI: nada del HUD debe moverse al hacer paneo o zoom.
- [x] Confirmar que el ejecutable corre sin dependencias externas (§5).
- [ ] (Opcional) Captura de pantalla y/o GIF corto para la documentación.

---

## Checklist de cierre (Definition of Done)
- [x] Cargar atlas vía drag & drop sin crashes.
- [x] Ajustar `tile_w`/`tile_h` con flechas (y Shift) sin bajar de 1px.
- [x] Paneo y zoom fluidos, con zoom limitado a `[0.1, 10]`.
- [x] Cuadrícula + highlight + HUD renderizados en sus espacios correctos.
- [x] Copia al portapapeles funcional y documentada en Base 0.
- [x] Filtro "nearest" activo en todo momento (pixel perfect).
