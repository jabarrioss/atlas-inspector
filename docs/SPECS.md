# Especificaciones Técnicas: Löve2D Atlas Inspector

## 1. Visión General
El **Löve2D Atlas Inspector** es una herramienta de desarrollo creada para optimizar el flujo de trabajo con spritesheets y tilesets. Permite cargar imágenes dinámicamente, superponer una cuadrícula ajustable, navegar por atlas de gran tamaño mediante una cámara personalizada y exportar coordenadas rápidamente al portapapeles.

## 2. Arquitectura de Estado
El código está estructurado en módulos (tablas) para mantener el estado global limpio, siguiendo principios de encapsulamiento para facilitar la escalabilidad del sistema.

### 2.1. `AtlasViewer` (Modelo de Datos)
Gestiona el estado principal de la aplicación y la cuadrícula.
*   `image`: Referencia al objeto `love.graphics.Image`.
*   `tile_w`, `tile_h`: Dimensiones actuales del tile en píxeles.
*   `cols`, `rows`: Dimensiones totales de la cuadrícula, calculadas automáticamente (`image.width / tile_w`).
*   `hover_x`, `hover_y`: Coordenadas del tile actualmente bajo el cursor (Base 0).

### 2.2. `Camera` (Controlador de Vista)
Gestiona las transformaciones del espacio de mundo al espacio de pantalla.
*   `x`, `y`: Offsets de traslación (paneo).
*   `zoom`: Factor de escala de la vista.
*   `is_panning`: Estado booleano de arrastre.
*   **Método Clave**: `screenToWorld(sx, sy)` aplica las transformaciones inversas (resta el offset y divide por el zoom) para obtener el píxel exacto de la imagen subyacente.

## 3. Lógica de Interacción (Inputs)

### 3.1. Drag & Drop (`love.filedropped`)
*   Lee el archivo soltado en la ventana como un bloque de datos (`file:read("data")`).
*   Usa `pcall(love.image.newImageData, file_data)` para prevenir cuelgues (crashes) si el usuario suelta un archivo no compatible (ej. un `.txt` en lugar de un `.png`).
*   Resetea la posición de la cámara y el zoom al cargar un nuevo atlas.

### 3.2. Redimensionamiento Dinámico (`love.keypressed`)
*   **Flechas Direccionales**: Modifican el ancho (`left`/`right`) y alto (`up`/`down`) de los tiles en pasos de 1px.
*   **Modificador Shift**: Aumenta el paso (step) a 8px para una iteración rápida.
*   *Restricción*: El tamaño mínimo de un tile está delimitado a `1px` usando `math.max()`.

### 3.3. Navegación y Zoom
*   **Clic Derecho (`love.mousepressed` / `update`)**: Habilita la bandera `is_panning`. En el ciclo de actualización se calcula el delta (`dx, dy`) entre el frame anterior y el actual para actualizar `Camera.x` e `Camera.y`.
*   **Rueda del Ratón (`love.wheelmoved`)**: Multiplica o divide `Camera.zoom` por `1.1`. Delimitado entre `0.1x` y `10x` usando `math.max(0.1, math.min(zoom, 10))`.

## 4. Pipeline de Renderizado (`love.draw`)
El renderizado está estrictamente dividido en dos espacios usando transformaciones de matriz (`love.graphics.push/pop`):

### 4.1. Espacio de Mundo (World Space)
*   Sujeto a las transformaciones de `Camera`.
*   Dibuja la imagen base.
*   Dibuja las líneas de la cuadrícula (optimizadas para usar bucles `for` basados en `cols` y `rows`).
*   Dibuja el resaltado (highlight) del tile bajo el cursor.

### 4.2. Espacio de UI (Screen Space)
*   Fuera del bloque `push/pop`, asegurando que no se vea afectado por el zoom o el paneo.
*   Renderiza la barra de estado inferior opaca.
*   Muestra la información de depuración, herramientas y coordenadas emergentes sobre el puntero del ratón (`love.mouse.getPosition()`).

## 5. Decisiones de Diseño y Rendimiento
*   **Filtrado de Texturas**: Uso estricto de `love.graphics.setDefaultFilter("nearest", "nearest")` para evitar la interpolación lineal (anti-aliasing) y mantener la precisión visual ("pixel perfect") al hacer zoom sobre los sprites.
*   **Base de Coordenadas**: El sistema de exportación calcula coordenadas **Base 0**. Si el entorno destino utiliza base 1 (como las tablas puras de Lua), se recomienda ajustar el output sumando +1 al realizar el clic.
*   **Portapapeles**: Integración directa con el sistema operativo usando `love.system.setClipboardText()` para reducir la fricción en el traspaso de información hacia el IDE.
*   **Independencia (Zero Dependencies)**: No se requieren bibliotecas externas, manteniendo el ejecutable ligero, auto-contenido y en sintonía con un estilo de código modular.
