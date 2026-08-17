--[[
    main.lua — Löve2D Atlas Inspector (entry point).

    Lightweight, dependency-free inspector for spritesheets / atlases.

    Responsibilities:
        - Wire every LÖVE callback to the InspectorController.
        - Apply the pixel-perfect texture filter (SPECS §5).

    All real work lives in `app/AtlasViewer.lua`, `app/Camera.lua`, and
    `lib/atlas_inspector.lua`. This file is intentionally thin.
]]

-- ---------------------------------------------------------------------------
-- Module path setup
-- ---------------------------------------------------------------------------
-- Some LÖVE builds (notably `lovec` on certain Windows installs) report a
-- source base one level too high when given a relative path. We probe
-- multiple candidates and pick the first one that contains our modules.
local function fileExists(path)
    local f = io.open(path, "r")
    if f then f:close(); return true end
    return false
end

local function setupPaths()
    local candidates = {}

    -- 1) LÖVE's own source base.
    local sb = love.filesystem.getSourceBaseDirectory()
    if sb then
        sb = sb:gsub("\\", "/"):gsub("/$", "")
        table.insert(candidates, sb)
        table.insert(candidates, sb .. "/..")
    end

    -- 2) Directory of main.lua (always correct in normal cases).
    local info = debug.getinfo(1, "S")
    if info and info.source then
        local src = info.source:sub(2)
        src = src:gsub("\\", "/"):gsub("/main%.lua$", ""):gsub("/main$", "")
        if src and #src > 0 and src ~= sb then
            table.insert(candidates, src)
        end
    end

    -- 3) OS-level cwd.
    local pipe = io.popen("cd")
    if pipe then
        local cwd = pipe:read("*l")
        pipe:close()
        if cwd and #cwd > 0 then
            cwd = cwd:gsub("\\", "/"):gsub("/$", "")
            table.insert(candidates, cwd)
        end
    end

    local root = nil
    for _, candidate in ipairs(candidates) do
        if fileExists(candidate .. "/app/AtlasViewer.lua") then
            root = candidate
            break
        end
    end
    if not root then root = sb or "." end

    package.path = table.concat({
        package.path,
        root .. "/?.lua",
        root .. "/app/?.lua",
        root .. "/lib/?.lua",
    }, ";")
end
setupPaths()

-- ---------------------------------------------------------------------------
-- Bootstrap
-- ---------------------------------------------------------------------------
local Inspector = require("lib.atlas_inspector")

function love.load()
    -- SPECS §5: nearest-neighbor filtering for crisp "pixel perfect" zoom.
    love.graphics.setDefaultFilter("nearest", "nearest")
    Inspector:load()
end

function love.update(dt)
    Inspector:update(dt)
end

function love.draw()
    Inspector:draw()
end

function love.resize(w, h)
    Inspector:resize(w, h)
end

function love.keypressed(key, scancode, isrepeat)
    Inspector:keypressed(key, scancode, isrepeat)
end

function love.keyreleased(key, scancode)
    Inspector:keyreleased(key, scancode)
end

function love.mousepressed(x, y, button, istouch, presses)
    Inspector:mousepressed(x, y, button)
end

function love.mousereleased(x, y, button, istouch, presses)
    Inspector:mousereleased(x, y, button)
end

function love.mousemoved(x, y, dx, dy, istouch)
    Inspector:mousemoved(x, y, dx, dy, istouch)
end

function love.wheelmoved(x, y)
    Inspector:wheelmoved(x, y)
end

function love.filedropped(file)
    Inspector:filedropped(file)
end

function love.textinput(text)
    Inspector:textinput(text)
end

function love.quit()
    return false
end

function love.errorhandler(msg)
    print("[Atlas Inspector] error: " .. tostring(msg))
end