# ROADMAP — Löve2D Atlas Inspector

Ruta de trabajo derivada de `SPECS.md`. Cada fase agrupa tareas relacionadas y produce un hito verificable antes de pasar a la siguiente.

---

## Fase 0 · Bootstrap del proyecto
- [ ] Crear estructura base del proyecto Löve2D (`main.lua`, `conf.lua`, carpeta de assets).
- [ ] Definir punto de entrada en `love.load` con la configuración de ventana.
- [ ] Aplicar `love.graphics.setDefaultFilter("nearest", "nearest")` desde el inicio (criterio "pixel perfect" de §5).
- [ ] Confirmar que el proyecto abre con un bucle `love.draw` mínimo (color de fondo + texto "Atlas Inspector").

---

## Fase 1 · Modelo de datos — `AtlasViewer`
- [ ] Definir el módulo/tabla `AtlasViewer` con los campos del §2.1:
  - [ ] `image` (referencia a `love.graphics.Image`).
  - [ ] `tile_w`, `tile_h` (dimensiones activas, inicializar con valores por defecto, ej. 32×32).
  - [ ] `cols`, `rows` (calculados como `image.width / tile_w` y `image.height / tile_h`).
  - [ ] `hover_x`, `hover_y` (Base 0, inicializados en `nil` o `-1`).
- [ ] Crear función `recompute_grid()` que recalcule `cols`/`rows` cuando cambie el tamaño de tile o se cargue una imagen nueva.

---

## Fase 2 · Cámara — `Camera`
- [ ] Definir el módulo `Camera` con los campos del §2.2: `x`, `y`, `zoom`, `is_panning`.
- [ ] Implementar `screenToWorld(sx, sy)` aplicando la transformación inversa (restar offset y dividir por zoom).
- [ ] Aplicar clamp de `zoom` entre `0.1` y `10` (`math.max(0.1, math.min(zoom, 10))`).
- [ ] Preparar la función de aplicación de transformaciones para usarla dentro de `push/pop` en el render (§4.1).

---

## Fase 3 · Carga de imagen (Drag & Drop)
- [ ] Suscribirse a `love.filedropped`.
- [ ] Leer el archivo con `file:read("data")` y envolver `love.image.newImageData` en `pcall` para evitar crashes con formatos no compatibles.
- [ ] Convertir el `ImageData` válido a `love.graphics.Image` y asignarlo a `AtlasViewer.image`.
- [ ] Resetear la cámara (`x = 0`, `y = 0`, `zoom = 1`) y la cuadrícula al cargar un atlas nuevo (§3.1).
- [ ] Manejar el caso de archivo inválido: loggear aviso sin tumbar la app.

---

## Fase 4 · Redimensionamiento dinámico de tiles
- [ ] Capturar teclas de flechas en `love.keypressed` (§3.2):
  - [ ] `left`/`right` → ajustar `tile_w` con paso `±1`.
  - [ ] `up`/`down` → ajustar `tile_h` con paso `±1`.
  - [ ] Si `Shift` está presionado → paso de `±8` para iteración rápida.
- [ ] Aplicar `math.max(1, ...)` para garantizar el mínimo de `1px` por tile.
- [ ] Llamar a `recompute_grid()` después de cada cambio para refrescar `cols`/`rows`.
- [ ] Actualizar el HUD con el nuevo tamaño de tile.

---

## Fase 5 · Navegación y zoom
- [ ] **Paneo con clic derecho** (§3.3):
  - [ ] En `love.mousepressed`, botón derecho → `Camera.is_panning = true`.
  - [ ] En `love.mousereleased`, botón derecho → `Camera.is_panning = false`.
  - [ ] En `update(dt)`, si `is_panning`, calcular `dx`/`dy` desde la última posición y actualizar `Camera.x`/`Camera.y`.
- [ ] **Zoom con rueda**:
  - [ ] Suscribirse a `love.wheelmoved` y multiplicar/dividir `Camera.zoom` por `1.1`.
  - [ ] Mantener el clamp `0.1 ≤ zoom ≤ 10`.
- [ ] (Opcional) Anclar el zoom al cursor para que el paneo no salte al hacer zoom.

---

## Fase 6 · Pipeline de render — `love.draw`
- [ ] **Espacio de mundo** (§4.1):
  - [ ] `love.graphics.push()` + aplicar transformaciones de la `Camera`.
  - [ ] Dibujar la imagen base.
  - [ ] Dibujar la cuadrícula con bucles `for` basados en `cols` y `rows` (verticales + horizontales).
  - [ ] Dibujar el `highlight` del tile bajo el cursor (si existe).
  - [ ] `love.graphics.pop()`.
- [ ] **Espacio de UI** (§4.2):
  - [ ] Fuera del bloque `push/pop`, dibujar la barra de estado inferior opaca.
  - [ ] Mostrar coords del cursor, tamaño de tile, zoom y `cols`×`rows`.
  - [ ] Renderizar tooltip flotante sobre el ratón con las coordenadas del tile.

---

## Fase 7 · Hover y exportación al portapapeles
- [ ] En `update(dt)`, usar `Camera.screenToWorld` con `love.mouse.getPosition()` para calcular el píxel bajo el cursor.
- [ ] Derivar `AtlasViewer.hover_x`/`hover_y` como `floor(worldX / tile_w)` y `floor(worldY / tile_h)`.
- [ ] Implementar acción de copia (botón izquierdo sobre un tile) → `love.system.setClipboardText(...)` (§5).
- [ ] Documentar que la salida es **Base 0** y dejar nota interna sobre sumar `+1` si el destino usa Base 1.

---

## Fase 8 · Pulido y validaciones finales
- [ ] Probar drag & drop con `.png`, `.jpg` y un archivo inválido (`.txt`) para confirmar el `pcall`.
- [ ] Verificar que la barra de UI no se distorsiona con zoom extremo.
- [ ] Revisar la separación World/UI: nada del HUD debe moverse al hacer paneo o zoom.
- [ ] Confirmar que el ejecutable corre sin dependencias externas (§5).
- [ ] (Opcional) Captura de pantalla y/o GIF corto para la documentación.

---

## Checklist de cierre (Definition of Done)
- [ ] Cargar atlas vía drag & drop sin crashes.
- [ ] Ajustar `tile_w`/`tile_h` con flechas (y Shift) sin bajar de 1px.
- [ ] Paneo y zoom fluidos, con zoom limitado a `[0.1, 10]`.
- [ ] Cuadrícula + highlight + HUD renderizados en sus espacios correctos.
- [ ] Copia al portapapeles funcional y documentada en Base 0.
- [ ] Filtro "nearest" activo en todo momento (pixel perfect).
