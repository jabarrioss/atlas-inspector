# AGENTS.md

Löve2D sprite/atlas inspector — drag-and-drop images, dynamic grid, click-to-copy tile coordinates. Dependency-free, single executable. Built on top of the `i-love-boilerplate` framework (Laravel-inspired scaffolding for Love2D).

## Setup commands

- Install runtime:    [Löve2D 11.5+](https://love2d.org/) (no package manager — drop-in binary)
- Run on Windows:    `run.bat`            (auto-detects `love.exe` in `ProgramFiles\LOVE` or `LOCALAPPDATA\Programs\LOVE`)
- Run on Linux/macOS: `./run.sh`
- Run directly:      `lovec .` from project root (fallback if the scripts can't find `love.exe`)
- Build distributable: `python build.py`  → `build/AtlasInspector-<version>.love` (+ fused `.exe` on Windows)
- Test:              `lua tests/runner.lua`                     # all tests
- Test (single):     `lua tests/runner.lua test_atlas_inspector`  # one file
- Test (verbose):    `lua tests/runner.lua -v`
- Lint / format:     *(none configured — see Code style below)*

## Project layout

- `main.lua` — thin LÖVE callback shim; probes source base and forwards to `lib.atlas_inspector`
- `conf.lua` — window + module whitelist (`image`, `system`, `mouse`, `keyboard`, `graphics` only)
- `app/AtlasViewer.lua` — **data model** (image, tile_w/tile_h, cols/rows, hover coords in Base 0)
- `app/Camera.lua` — **view controller** (x, y, zoom, `screenToWorld`, cursor-anchored zoom, pan)
- `lib/atlas_inspector.lua` — **controller** wiring every LÖVE callback (drag-drop, resize, pan, zoom, hover, clipboard)
- `lib/` — third-party libs: `anim8`, `bump`, `Classic`, `flux`, `hump`, `inspect`, `lume`
- `tests/` — `runner.lua` + `TestCase.lua` + 14 `test_*.lua` files (17+ cases for the inspector)
- `docs/` — `SPECS`, `ROADMAP`, `ARCHITECTURE`, `SCENES`, `SERVICES`, `ENTITIES`, `COMMANDS`, `CONFIGURATION`, `TESTING`, `DEPLOYMENT`, `GETTING_STARTED`
- `build.py` — cross-platform packaging script (stdlib only)
- `scenes/`, `config/`, `app/core/`, `app/Services/`, `app/Entities/`, `app/UI/`, `app/Utils/` — **legacy boilerplate** from the `i-love-boilerplate` fork (CHANGELOG `0.1.0`). Kept in git for now; the active inspector does **not** use them. Touch only if you are explicitly working on the boilerplate itself.

## Code style

- Lua, Love2D 11.x runtime (LuaJIT 2.1) — system Lua used for tests is 5.4, **not** the same parser
- 4-space indent, `--[[ ... ]]` block comments for file headers, single-line `--` for inline
- PascalCase for files and class-like tables (`AtlasViewer`, `Camera`, `Inspector`)
- `:` (method) for self-taking calls, `.` for static; module-level locals are `snake_case`
- Public API surface is the `lib.atlas_inspector` controller — everything else is internal
- No formatter / linter is configured. Keep diffs minimal and match neighbouring code.

## Testing instructions

- Framework: custom `tests.TestCase` + `tests/runner.lua` (no external deps)
- Run: `lua tests/runner.lua` from the project root
- All `test_*` methods in every `tests/test_*.lua` file are auto-discovered
- Exit code 0 = pass, 1 = fail (CI-friendly)
- **Verification discipline (mandatory for Love2D)**: a passing test suite does **not** prove the game boots.
  The test runner uses system Lua 5.4, but the game runs on LuaJIT 2.1. After `lua tests/runner.lua`
  passes, also run `lovec .` (or `run.bat`) to catch parser/runtime differences — most commonly the
  Lua 5.3+ bitwise operators `~`, `&`, `|`, `>>`, `<<` which LuaJIT 2.1 rejects at parse time. Visual /
  UX correctness is verified by a human, not by tests.

## PR & commit conventions

- Branch from `main`; never push to it directly
- Conventional commits: `feat:` / `fix:` / `docs:` / `refactor:` / `test:` / `chore:`
- Mirror the CHANGELOG: the `[Unreleased]` section is updated in the same commit that lands a change
- Reference `docs/SPECS.md` and `docs/ROADMAP.md` for the source of truth on intended behaviour

## Security

- No secrets in the repo; `.gitignore` excludes `storage/saves/*.dat`, `storage/logs/*.log`, and `build/`
- Drag-and-drop loading is wrapped in `pcall` so non-image drops don't crash the app
- Clipboard writes go through `love.system.setClipboardText` (Base 0 by default; see README footnote for Base 1)

## Useful entry points

- Behavioural spec: `docs/SPECS.md`
- Implementation phases: `docs/ROADMAP.md` (Phases 0–7 ticked; Phase 8 = polish)
- Test layout: `docs/TESTING.md`
- Distribution: `docs/DEPLOYMENT.md`
- Recent history: `CHANGELOG.md` (Keep a Changelog format)
