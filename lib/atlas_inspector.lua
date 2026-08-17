--[[
    atlas_inspector.lua — central controller for the Atlas Inspector.

    Owns the AtlasViewer and Camera, and wires every LÖVE callback to the
    right piece of state. Lives in `lib/` so it's a single-file entry point
    that main.lua can require directly.

    The full version (drag/drop, grid, hover, clipboard, etc.) is built up
    phase-by-phase per docs/ROADMAP.md.
]]

local AtlasViewer = require("app.AtlasViewer")
local Camera      = require("app.Camera")

local Inspector = {}
Inspector.__index = Inspector

function Inspector:load()
    self.viewer = AtlasViewer.new()
    self.camera = Camera.new()

    -- default font so we can render text without needing assets/
    self.font = love.graphics.getFont()
end

function Inspector:update(dt)
    -- Phase 0: no interactive state yet. Real update logic lands in Phase 5/7.
end

function Inspector:draw()
    -- Phase 0: background + title text only. Real rendering lands in Phase 6.
    love.graphics.clear(0.10, 0.11, 0.14, 1)

    local w, h = love.graphics.getDimensions()
    local msg  = "Atlas Inspector"
    local fw = self.font:getWidth(msg)
    love.graphics.setColor(1, 1, 1, 0.9)
    love.graphics.print(msg, (w - fw) / 2, h / 2 - self.font:getHeight() / 2)

    local sub = "Drop an image to begin"
    local sw = self.font:getWidth(sub)
    love.graphics.setColor(0.7, 0.75, 0.85, 0.7)
    love.graphics.print(sub, (w - sw) / 2, h / 2 + 16)
    love.graphics.setColor(1, 1, 1, 1)
end

function Inspector:resize(w, h)
    if self.camera then self.camera:resize(w, h) end
end

-- Input stubs (filled out in later phases)
function Inspector:keypressed(key, scancode, isrepeat) end
function Inspector:keyreleased(key, scancode) end
function Inspector:mousepressed(x, y, button) end
function Inspector:mousereleased(x, y, button) end
function Inspector:mousemoved(x, y, dx, dy, istouch) end
function Inspector:wheelmoved(x, y) end
function Inspector:filedropped(file) end

return Inspector