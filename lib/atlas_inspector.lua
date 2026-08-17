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
    -- SPECS §7 / Phase 7: derive hover tile from the world-space cursor.
    local mx, my = love.mouse.getPosition()
    local wx, wy = self.camera:screenToWorld(mx, my)
    self:updateHover(wx, wy)
end

function Inspector:updateHover(wx, wy)
    local v = self.viewer
    if v.image then
        local col = math.floor(wx / v.tile_w)
        local row = math.floor(wy / v.tile_h)
        if v:in_bounds(col, row) then
            v.hover_x, v.hover_y = col, row
        else
            v.hover_x, v.hover_y = nil, nil
        end
    else
        v.hover_x, v.hover_y = nil, nil
    end
end

function Inspector:draw()
    love.graphics.clear(0.10, 0.11, 0.14, 1)

    -- World space: image + grid + highlight (subject to camera transform).
    self.camera:attach()
    self:drawWorld()
    self.camera:detach()

    -- Screen space: HUD + tooltip (no transform applied).
    self:drawHUD()
end

function Inspector:drawWorld()
    local v = self.viewer
    if not v.image then
        -- No atlas yet — just a hint label in world space.
        love.graphics.setColor(0.8, 0.85, 1, 0.3)
        love.graphics.print("drag & drop a PNG / JPG to begin", 16, 16)
        love.graphics.setColor(1, 1, 1, 1)
        return
    end

    -- Atlas image (draw at the top-left of the image: image origin = (0,0)).
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(v.image, 0, 0)

    -- Grid lines (loops over cols/rows, SPECS §4.1).
    love.graphics.setColor(1, 1, 1, 0.18)
    local w, h = v.image:getWidth(), v.image:getHeight()
    for col = 0, v.cols do
        love.graphics.line(col * v.tile_w, 0, col * v.tile_w, h)
    end
    for row = 0, v.rows do
        love.graphics.line(0, row * v.tile_h, w, row * v.tile_h)
    end

    -- Hover highlight (only if a tile is currently selected).
    if v.hover_x and v.hover_y then
        love.graphics.setColor(1, 0.95, 0.4, 0.35)
        love.graphics.rectangle("fill",
            v.hover_x * v.tile_w, v.hover_y * v.tile_h,
            v.tile_w, v.tile_h)
        love.graphics.setColor(1, 0.95, 0.4, 0.9)
        love.graphics.rectangle("line",
            v.hover_x * v.tile_w, v.hover_y * v.tile_h,
            v.tile_w, v.tile_h)
    end
    love.graphics.setColor(1, 1, 1, 1)
end

function Inspector:drawHUD()
    local v = self.viewer
    local w, h = love.graphics.getDimensions()
    local bar_h = 32
    -- Opaque status bar pinned to the bottom (SPECS §4.2).
    love.graphics.setColor(0.05, 0.06, 0.09, 0.92)
    love.graphics.rectangle("fill", 0, h - bar_h, w, bar_h)
    love.graphics.setColor(1, 1, 1, 0.7)
    love.graphics.line(0, h - bar_h, w, h - bar_h)

    love.graphics.setColor(0.85, 0.9, 1, 1)
    local tile_str = ("Tile %dx%d"):format(v.tile_w, v.tile_h)
    love.graphics.print(tile_str, 12, h - bar_h + 8)

    love.graphics.setColor(0.7, 0.8, 0.9, 1)
    local grid_str = ("Grid %dx%d"):format(v.cols, v.rows)
    love.graphics.print(grid_str, 12 + self.font:getWidth(tile_str) + 18, h - bar_h + 8)

    love.graphics.setColor(0.7, 0.8, 0.9, 1)
    local zoom_str = ("Zoom x%.2f"):format(self.camera.zoom)
    love.graphics.print(zoom_str, w - self.font:getWidth(zoom_str) - 12, h - bar_h + 8)

    -- Tooltip above the cursor with the hovered tile coords (SPECS §4.2).
    if v.hover_x and v.hover_y then
        local mx, my = love.mouse.getPosition()
        local label = ("(%d, %d)"):format(v.hover_x, v.hover_y)
        local pad = 6
        local lw, lh = self.font:getWidth(label), self.font:getHeight()
        local tx, ty = mx + 12, my - lh - 12
        love.graphics.setColor(0, 0, 0, 0.7)
        love.graphics.rectangle("fill", tx - pad, ty - pad / 2, lw + pad * 2, lh + pad)
        love.graphics.setColor(1, 1, 1, 0.95)
        love.graphics.print(label, tx, ty)
    end

    -- Notice flash (transient feedback after drag-drop or reset).
    if self._notice and love.timer.getTime() < self._notice.expires then
        love.graphics.setColor(1, 0.95, 0.7, 0.95)
        love.graphics.print(self._notice.text, 12, 12)
    else
        self._notice = nil
    end

    -- Prompt before any image is loaded.
    if not v.image then
        love.graphics.setColor(0.9, 0.95, 1, 0.65)
        local msg = "Drop an image to begin — drag-drop a .png or .jpg onto the window"
        love.graphics.print(msg, (w - self.font:getWidth(msg)) / 2, h / 2 - 8)
    end

    love.graphics.setColor(1, 1, 1, 1)
end

function Inspector:resize(w, h)
    if self.camera then self.camera:resize(w, h) end
end

-- Input stubs (filled out in later phases)
function Inspector:keypressed(key, scancode, isrepeat)
    if isrepeat then return end
    local shift = love.keyboard.isDown("lshift") or love.keyboard.isDown("rshift")
    local step = shift and 8 or 1

    if key == "left" then
        self.viewer:set_tile_size(self.viewer.tile_w - step, self.viewer.tile_h)
    elseif key == "right" then
        self.viewer:set_tile_size(self.viewer.tile_w + step, self.viewer.tile_h)
    elseif key == "up" then
        self.viewer:set_tile_size(self.viewer.tile_w, self.viewer.tile_h - step)
    elseif key == "down" then
        self.viewer:set_tile_size(self.viewer.tile_w, self.viewer.tile_h + step)
    elseif key == "r" then
        self.viewer:set_tile_size(32, 32)
        self:notify("Reset tile to 32×32")
    end
end

function Inspector:keyreleased(key, scancode) end
function Inspector:mousepressed(x, y, button)
    if button == 2 then
        self.camera.is_panning = true
        self._pan_last_x, self._pan_last_y = x, y
    elseif button == 1 then
        -- SPECS §5 / §7: copy the hovered tile coords to the system clipboard.
        local v = self.viewer
        if v.hover_x and v.hover_y then
            local text = ("(%d, %d)"):format(v.hover_x, v.hover_y)
            love.system.setClipboardText(text)
            self:notify("Copied " .. text .. "  (Base 0)")
        end
    end
end

function Inspector:mousereleased(x, y, button)
    if button == 2 then
        self.camera.is_panning = false
    end
end

function Inspector:mousemoved(x, y, dx, dy, istouch)
    if self.camera.is_panning then
        -- Accumulate the world-space delta from the screen-space dx/dy.
        self.camera.x = self.camera.x + dx / self.camera.zoom
        self.camera.y = self.camera.y + dy / self.camera.zoom
        self.camera._userMoved = true
        self._pan_last_x, self._pan_last_y = x, y
    end
end

function Inspector:wheelmoved(x, y)
    -- SPECS §3.3: factor 1.1 per notch, clamped [0.1, 10].
    local factor = (y > 0) and 1.1 or (1 / 1.1)
    local mx, my = love.mouse.getPosition()
    self.camera:zoomAt(mx, my, factor)
end
function Inspector:filedropped(file)
    if not file then return end

    -- Read the whole file as raw bytes (SPECS §3.1).
    local data
    if file.open then
        file:open("r")
        data = file:read("data")
        file:close()
    end
    if not data then
        self:notify("Could not read dropped file.")
        return
    end

    -- pcall so a non-image file (e.g. .txt) doesn't crash the app.
    local ok, img_data = pcall(love.image.newImageData, data)
    if not ok or not img_data then
        self:notify("Unsupported file (not a valid image).")
        return
    end

    local image = love.graphics.newImage(img_data)
    self.viewer:set_image(image)
    self.camera:reset()

    self:notify(("Loaded %dx%d"):format(image:getWidth(), image:getHeight()))
end

function Inspector:notify(text)
    -- Tiny status flash for user-visible feedback. Renders from the UI
    -- overlay in Phase 6.
    self._notice = { text = text, expires = love.timer.getTime() + 1.5 }
end

return Inspector