# Löve2D Atlas Inspector

Una utilidad ligera y sin dependencias diseñada para agilizar el flujo de trabajo en el desarrollo de videojuegos 2D. Permite inspeccionar spritesheets, ajustar cuadrículas dinámicamente y copiar coordenadas de tiles directamente al portapapeles.

## ✨ Características Principales

* **Drag & Drop Intuitivo**: Carga imágenes (PNG/JPG) arrastrándolas directamente sobre la ventana de la aplicación.
* **Cuadrícula Dinámica**: Ajusta el ancho y alto de los tiles en tiempo real.
* **Cámara Integrada**: Inspecciona atlas gigantes con herramientas de zoom y paneo manual, manteniendo una visualización *pixel-perfect* sin difuminado.
* **Copia Rápida (Click-to-Copy)**: Haz clic sobre cualquier tile para copiar automáticamente sus coordenadas (x, y) al portapapeles del sistema, listas para pegar en tus scripts, clases o archivos de configuración.

## 🚀 Cómo usarlo

### Requisitos
* [Löve2D](https://love2d.org/) (Versión 11.0 o superior).

### Ejecución
1. Clona o descarga los archivos de esta utilidad.
2. Ejecuta la carpeta raíz del proyecto con Löve2D:
   * **Windows**: Arrastra la carpeta del proyecto sobre el ejecutable `love.exe` o usa la consola: `love ruta/al/proyecto`
   * **Linux / macOS**: Ejecuta `love .` desde la terminal en el directorio del proyecto.

## 🎮 Controles

| Acción | Control |
| :--- | :--- |
| **Cargar Atlas** | Arrastrar y soltar archivo de imagen en la ventana |
| **Copiar Coordenadas** | Clic Izquierdo sobre el tile deseado |
| **Panear Cámara** | Mantener Clic Derecho + Arrastrar ratón |
| **Zoom Cámara** | Rueda del Ratón (Scroll arriba/abajo) |
| **Escribir Tamaño de Tile** | Clic sobre el número W o H y escribir el valor (Enter para confirmar, Esc para cancelar) |
| **Ajustar Ancho de Tile** | Flechas Izquierda / Derecha, o botones `[−]` / `[+]` en la barra |
| **Ajustar Alto de Tile** | Flechas Arriba / Abajo, o botones `[−]` / `[+]` en la barra |
| **Ajuste Rápido de Tile** | Mantener `Shift` + Flechas (incrementos de 8px) |

## 🛠 Arquitectura

El proyecto está diseñado bajo una filosofía de código limpio y modular, priorizando el encapsulamiento y evitando el uso de variables globales sueltas. Se divide lógicamente en:
* **Modelo de Datos (`AtlasViewer`)**: Gestiona el estado de la cuadrícula, la memoria de la imagen cargada y las dimensiones dinámicas.
* **Controlador de Vista (`Camera`)**: Administra las transformaciones matemáticas entre el espacio de pantalla (UI) y el espacio de mundo (Atlas).

*Nota: Las coordenadas exportadas por defecto utilizan **Base-0** (0,0 es la esquina superior izquierda). Si el entorno destino requiere Base-1 (por ejemplo, al mapear entidades puras en Lua), el formato de salida puede ajustarse sumando +1 directamente en la función `love.mousepressed`.*
