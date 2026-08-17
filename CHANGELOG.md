# Changelog

All notable changes to the Atlas Inspector are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/).

## [Unreleased]

### Fixed
- **Keybinding hint** now uses plain words (`Left/Right`, `Up/Down`)
  instead of the Unicode arrows `← → ↑ ↓`, which the default LÖVE font
  does not include and rendered as empty boxes / missing-glyph
  placeholders.

### Added
- **Click-to-type tile size** — clicking the W or H number in the HUD
  focuses a small text field. Type a new value, press Enter / Return to
  commit, Escape to cancel and revert, Tab to commit and cycle to the
  other field. Non-digit input is filtered out, and the existing
  ±1 / ±8 pixel buttons are preserved for quick tweaks.
- 11 new unit tests covering the text-input state machine
  (focus, typing, commit, cancel, tab-cycle, click-outside-commits).
- **Atlas Inspector** — full implementation per `docs/SPECS.md` and
  `docs/ROADMAP.md`:
  - `app/AtlasViewer.lua` data model (image, tile_w/tile_h, cols/rows,
    hover_x/hover_y in Base 0, `recompute_grid()`).
  - `app/Camera.lua` view controller (x, y, zoom, is_panning,
    `screenToWorld()`, zoom clamped `[0.1, 10]`, cursor-anchored zoom).
  - `lib/atlas_inspector.lua` central controller wiring every LÖVE
    callback (drag-drop, tile-resize, pan, zoom, hover, clipboard).
  - Drag-and-drop image loading with `pcall` so non-image files do
    not crash the app.
  - Arrow-key tile resize (with Shift for 8 px step) clamped to 1 px.
  - Right-click pan + mouse-wheel zoom (factor 1.1).
  - Cursor-anchored zoom so the pixel under the cursor stays put.
  - Left-click copies the hovered tile coords to the system clipboard
    via `love.system.setClipboardText` (Base 0).
  - World/UI render separation: image + grid + highlight under
    `push/pop`, opaque HUD status bar + tooltip outside it.
  - `love.graphics.setDefaultFilter("nearest", "nearest")` for
    pixel-perfect rendering.
  - 17 unit + integration tests in `tests/test_atlas_inspector.lua`.

### Changed
- `main.lua` rewritten as a thin bootstrap that requires the inspector
  controller and forwards every LÖVE callback to it.
- `conf.lua` updated with `identity = "atlas-inspector"`, window
  title "Atlas Inspector", and a module whitelist tailored to the
  inspector (image, system, mouse, keyboard, graphics only).
- `docs/ROADMAP.md` — every phase checkbox ticked through Phase 7;
  Phase 8 polish items confirmed by tests and a smoke run under LÖVE.

## [0.1.0] - 2026-07-21

### Added
- Initial boilerplate structure modeled on Laravel, forked from
  the sibling `i-love-boilerplate` project.
- Service container with eager / lazy / factory bindings.
- Service providers with `register` / `boot` phases.
- Built-in services: Config, Logger, Event bus, AssetManager,
  InputManager, AudioManager, Camera, SaveManager, Random, Easing,
  Scheduler, SceneManager.
- Class system with `super` and `is` checks.
- Scene stack with `push` / `pop` / `swap` / `replace`.
- Test runner + base `TestCase` class.
- `Button`, `Label`, `Panel` UI components.
- Documentation: README + GETTING_STARTED, ARCHITECTURE, SERVICES,
  SCENES, ENTITIES, CONFIGURATION, COMMANDS, TESTING, DEPLOYMENT.

[Unreleased]: https://example.com/atlas-inspector