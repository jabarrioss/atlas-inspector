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

    -- Tile-size text input state. `_focus` is nil | "w" | "h" and
    -- `_focus_buf` is the in-progress digit string. `_focus_orig`
    -- remembers the size at focus time so Escape can revert.
    self._focus = nil
    self._focus_buf = ""
    self._focus_orig = nil

    -- Screen-space rects of the W and H number labels in the HUD,
    -- populated each frame by drawHUD() so mousepressed can hit-test.
    self._w_field = nil
    self._h_field = nil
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

    -- Tile controls: clickable [−] / [+] buttons around the live values
    -- so the tile size is visibly adjustable, not a static label.
    self._tile_btns = {}
    local mx, my = love.mouse.getPosition()
    local function btn(x, y, label, key)
        local bw, bh = 16, 18
        local hovered = mx >= x and mx <= x + bw and my >= y and my <= y + bh
        if hovered then
            love.graphics.setColor(0.30, 0.36, 0.45, 0.95)
        else
            love.graphics.setColor(0.16, 0.20, 0.27, 0.95)
        end
        love.graphics.rectangle("fill", x, y, bw, bh)
        love.graphics.setColor(0.55, 0.62, 0.72, 1)
        love.graphics.rectangle("line", x, y, bw, bh)
        love.graphics.setColor(1, 1, 1, 0.95)
        love.graphics.print(label, x + 4, y + 2)
        self._tile_btns[key] = { x = x, y = y, w = bw, h = bh }
        return bw
    end

    love.graphics.setColor(0.55, 0.62, 0.72, 1)
    love.graphics.print("Tile", 12, h - bar_h + 8)
    local x = 12 + self.font:getWidth("Tile") + 6
    local y = h - bar_h + 7
    -- width controls
    x = x + btn(x, y, "-", "w-") + 2
    local w_num_x = x
    self._w_field = {
        x = w_num_x - 2,
        y = h - bar_h + 4,
        w = self.font:getWidth(tostring(v.tile_w)) + 3,
        h = bar_h - 8,
    }
    self:drawTileField(self._w_field, "w", w_num_x, v.tile_w)
    x = x + self._w_field.w - 1
    x = x + btn(x, y, "+", "w+") + 6
    -- "x" separator
    love.graphics.setColor(0.55, 0.62, 0.72, 1)
    love.graphics.print("x", x, h - bar_h + 8)
    x = x + self.font:getWidth("x") + 6
    -- height controls
    x = x + btn(x, y, "-", "h-") + 2
    local h_num_x = x
    self._h_field = {
        x = h_num_x - 2,
        y = h - bar_h + 4,
        w = self.font:getWidth(tostring(v.tile_h)) + 3,
        h = bar_h - 8,
    }
    self:drawTileField(self._h_field, "h", h_num_x, v.tile_h)
    x = x + self._h_field.w - 1
    x = x + btn(x, y, "+", "h+") + 18

    -- Grid + zoom summary, continuing along the bar.
    love.graphics.setColor(0.65, 0.72, 0.85, 1)
    local grid_str = ("Grid %dx%d"):format(v.cols, v.rows)
    love.graphics.print(grid_str, x, h - bar_h + 8)
    x = x + self.font:getWidth(grid_str) + 18

    love.graphics.setColor(0.65, 0.72, 0.85, 1)
    local zoom_str = ("Zoom x%.2f"):format(self.camera.zoom)
    love.graphics.print(zoom_str, w - self.font:getWidth(zoom_str) - 12, h - bar_h + 8)

    -- Keybinding hint (top-left, faint) so discoverability isn't only
    -- via the clickable buttons. ASCII-only because the default LÖVE
    -- font lacks the arrow glyphs (← → ↑ ↓) and renders them as
    -- empty boxes / missing-glyph placeholders.
    love.graphics.setColor(0.55, 0.62, 0.72, 0.55)
    local hint = "Left/Right  tile W    Up/Down  tile H    shift = x8    right-drag  pan    wheel  zoom    L-click  copy    click W or H to type"
    love.graphics.print(hint, 12, h - bar_h - 16)

    -- Tooltip above the cursor with the hovered tile coords (SPECS §4.2).
    if v.hover_x and v.hover_y then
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

-- Render one tile-size label in the HUD. When the matching field is
-- focused we draw a highlight box, the in-progress buffer (or a dim
-- ghost of the current value if the buffer is empty), and a blinking
-- cursor. When not focused, we just print the live value.
function Inspector:drawTileField(rect, which, num_x, current_value)
    local _, h = love.graphics.getDimensions()
    local bar_h = 32
    if self._focus == which then
        love.graphics.setColor(0.20, 0.24, 0.32, 0.95)
        love.graphics.rectangle("fill", rect.x, rect.y, rect.w, rect.h)
        love.graphics.setColor(0.55, 0.85, 1.0, 1.0)
        love.graphics.rectangle("line", rect.x, rect.y, rect.w, rect.h)
        local display = self._focus_buf
        if #display == 0 then
            -- Empty buffer: ghost the current value so the user can see
            -- what they're about to replace.
            love.graphics.setColor(0.55, 0.85, 1.0, 0.45)
            display = tostring(current_value)
        else
            love.graphics.setColor(1, 1, 1, 1)
        end
        love.graphics.print(display, num_x, h - bar_h + 8)
        -- Blinking caret at the end of the displayed text. ~2 Hz blink.
        if math.floor((love.timer.getTime() or 0) * 2) % 2 == 0 then
            local cursor_x = num_x + self.font:getWidth(display)
            love.graphics.setColor(0.55, 0.85, 1.0, 1.0)
            love.graphics.line(cursor_x, h - bar_h + 6, cursor_x, h - 6)
        end
    else
        love.graphics.setColor(0.95, 0.97, 1, 1)
        love.graphics.print(tostring(current_value), num_x, h - bar_h + 8)
    end
    love.graphics.setColor(1, 1, 1, 1)
end

-- Tile-size text input helpers -----------------------------------------

function Inspector:_focusField(which)
    self._focus = which
    self._focus_buf = ""
    local v = self.viewer
    self._focus_orig = { w = v.tile_w, h = v.tile_h }
end

function Inspector:_commitFocus()
    if not self._focus then return end
    if self._focus_buf and #self._focus_buf > 0 then
        local n = tonumber(self._focus_buf)
        if n and n >= 1 then
            n = math.floor(n)
            if self._focus == "w" then
                self.viewer:set_tile_size(n, self.viewer.tile_h)
            else
                self.viewer:set_tile_size(self.viewer.tile_w, n)
            end
            self:notify(("Tile %s = %d"):format(self._focus == "w" and "W" or "H", n))
        else
            self:notify("Ignored non-numeric tile size")
        end
    end
    self._focus = nil
    self._focus_buf = ""
    self._focus_orig = nil
end

function Inspector:_cancelFocus()
    if not self._focus then return end
    if self._focus_orig then
        self.viewer:set_tile_size(self._focus_orig.w, self._focus_orig.h)
    end
    self._focus = nil
    self._focus_buf = ""
    self._focus_orig = nil
end

function Inspector:_hitRect(x, y, r)
    return r and x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h
end

-- Input stubs (filled out in later phases)
function Inspector:keypressed(key, scancode, isrepeat)
    -- While a tile-size field is focused, route every key into the
    -- text editor and swallow shortcuts so arrow keys don't also nudge
    -- the grid underneath the user's typing.
    if self._focus then
        if key == "escape" then
            self:_cancelFocus()
        elseif key == "return" or key == "kpenter" then
            self:_commitFocus()
        elseif key == "tab" then
            local prev = self._focus
            self:_commitFocus()
            self:_focusField(prev == "w" and "h" or "w")
        elseif key == "backspace" then
            self._focus_buf = self._focus_buf:sub(1, -2)
        end
        return
    end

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

-- Called by LÖVE on every text input event while a text field is
-- focused. Filters to digits only so a stray "1e3" or "-5" can't poison
-- the buffer.
function Inspector:textinput(text)
    if not self._focus then return end
    if not text or #text == 0 then return end
    local filtered = text:gsub("%D", "")
    if #filtered > 0 then
        self._focus_buf = self._focus_buf .. filtered
    end
end

function Inspector:keyreleased(key, scancode) end
function Inspector:mousepressed(x, y, button)
    if button == 2 then
        self.camera.is_panning = true
        self._pan_last_x, self._pan_last_y = x, y
    elseif button == 1 then
        -- Tile-size text input: decide what this click means for the
        -- current focus state, then fall through to buttons / clipboard.
        if self._focus then
            local other = self._focus == "w" and "h" or "w"
            local other_rect = self["_" .. other .. "_field"]
            if other_rect and self:_hitRect(x, y, other_rect) then
                -- Click on the OTHER field: commit current, switch focus.
                self:_commitFocus()
                self:_focusField(other)
                return
            end
            local same_rect = self["_" .. self._focus .. "_field"]
            if same_rect and self:_hitRect(x, y, same_rect) then
                -- Click on the SAME field: clear buffer for a fresh value,
                -- keep focus. Don't fall through to buttons / clipboard.
                self._focus_buf = ""
                return
            end
            -- Click is outside any field: commit, then keep processing.
            self:_commitFocus()
        end

        -- Click on the W or H number label → focus that field.
        if self._w_field and self:_hitRect(x, y, self._w_field) then
            self:_focusField("w")
            return
        end
        if self._h_field and self:_hitRect(x, y, self._h_field) then
            self:_focusField("h")
            return
        end

        -- Tile [−]/[+] buttons in the HUD take precedence over the
        -- clipboard action so the user can adjust the grid without
        -- accidentally copying a tile.
        if self._tile_btns then
            local hit = self:_hitTileButton(x, y)
            if hit then
                self:applyTileButton(hit)
                return
            end
        end
        -- SPECS §5 / §7: copy the hovered tile coords to the system clipboard.
        local v = self.viewer
        if v.hover_x and v.hover_y then
            local text = ("(%d, %d)"):format(v.hover_x, v.hover_y)
            love.system.setClipboardText(text)
            self:notify("Copied " .. text .. "  (Base 0)")
        end
    end
end

function Inspector:_hitTileButton(x, y)
    for key, r in pairs(self._tile_btns or {}) do
        if x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h then
            return key
        end
    end
    return nil
end

function Inspector:applyTileButton(key)
    local v = self.viewer
    -- Shift held → 8 px step; otherwise 1 px.
    local shift = love.keyboard.isDown("lshift") or love.keyboard.isDown("rshift")
    local step = shift and 8 or 1
    if key == "w-" then
        v:set_tile_size(v.tile_w - step, v.tile_h)
    elseif key == "w+" then
        v:set_tile_size(v.tile_w + step, v.tile_h)
    elseif key == "h-" then
        v:set_tile_size(v.tile_w, v.tile_h - step)
    elseif key == "h+" then
        v:set_tile_size(v.tile_w, v.tile_h + step)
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