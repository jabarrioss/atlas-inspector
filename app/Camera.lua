--[[
    Camera.lua — view controller for the Atlas Inspector (SPECS §2.2).

    Pure world↔screen transforms: panning offsets (`x`, `y`) and a zoom
    factor, with `screenToWorld(sx, sy)` for inverting mouse coordinates
    back onto the atlas. No follow / shake — those are gameplay concerns,
    not inspector concerns.

    The screen↔world transform uses the centre of the viewport as the
    fixed point: world point (x, y) maps to screen point (w/2 + (x-cx)*z,
    h/2 + (y-cy)*z) where (cx, cy) is the camera position.

    Public API:
        Camera.new(opts)
        camera:attach()                -- push + apply transforms (world space)
        camera:detach()                -- pop (back to screen space)
        camera:resize(w, h)            -- viewport size change
        camera:screenToWorld(sx, sy)   -- mouse → atlas pixel
        camera:worldToScreen(wx, wy)   -- atlas pixel → screen
        camera:pan(dx, dy)             -- world-space delta
        camera:zoomAt(sx, sy, factor)   -- zoom anchored to screen point
        camera:reset()                 -- center on (0,0) at zoom 1

    State (SPECS §2.2):
        x, y         -- world-space camera position
        zoom         -- scale factor, clamped to [0.1, 10]
        is_panning    -- whether the right mouse button is held
]]

local ZOOM_MIN = 0.1
local ZOOM_MAX = 10.0

local Camera = {}
Camera.__index = Camera

function Camera.new(opts)
    opts = opts or {}
    local self = setmetatable({}, Camera)
    local w, h = 0, 0
    if love and love.graphics then
        w, h = love.graphics.getDimensions()
    end
    self.x        = opts.x or w / 2
    self.y        = opts.y or h / 2
    self.zoom     = opts.zoom or 1
    self.is_panning = false
    self.view_w   = w
    self.view_h   = h
    return self
end

function Camera:resize(w, h)
    self.view_w = w
    self.view_h = h
    -- Keep the camera pointing at the centre of the viewport. If the user
    -- has explicitly moved the camera we leave it alone.
    if not self._userMoved then
        self.x = w / 2
        self.y = h / 2
    end
end

function Camera:reset()
    self.x = self.view_w / 2
    self.y = self.view_h / 2
    self.zoom = 1
    self.is_panning = false
    self._userMoved = false
    return self
end

function Camera:pan(dx, dy)
    self.x = self.x + dx
    self.y = self.y + dy
    self._userMoved = true
    return self
end

function Camera:moveTo(x, y)
    self.x, self.y = x, y
    self._userMoved = true
    return self
end

function Camera:setZoom(z)
    self.zoom = math.max(ZOOM_MIN, math.min(ZOOM_MAX, z))
    self._userMoved = true
    return self
end

-- Apply camera transforms inside love.graphics.push/pop so callers can
-- draw the world (image + grid + highlight) under them.
function Camera:attach()
    if not love or not love.graphics then return end
    love.graphics.push()
    love.graphics.translate(self.view_w / 2, self.view_h / 2)
    love.graphics.scale(self.zoom, self.zoom)
    love.graphics.translate(-self.x, -self.y)
end

function Camera:detach()
    if not love or not love.graphics then return end
    love.graphics.pop()
end

-- Convert a screen-space coordinate to a world-space coordinate.
-- Inverse of `worldToScreen` (SPECS §2.2 "Método Clave").
function Camera:screenToWorld(sx, sy)
    return self.x + (sx - self.view_w / 2) / self.zoom,
           self.y + (sy - self.view_h / 2) / self.zoom
end

function Camera:worldToScreen(wx, wy)
    return self.view_w / 2 + (wx - self.x) * self.zoom,
           self.view_h / 2 + (wy - self.y) * self.zoom
end

-- Zoom around a specific screen-space anchor so the pixel under the
-- cursor stays put (Phase 5 optional / cursor-anchored zoom).
function Camera:zoomAt(sx, sy, factor)
    local wx, wy = self:screenToWorld(sx, sy)
    local new_zoom = math.max(ZOOM_MIN, math.min(ZOOM_MAX, self.zoom * factor))
    -- Solve for new camera position so that the same world point is
    -- under the same screen point after the zoom change.
    local new_cx = wx - (sx - self.view_w / 2) / new_zoom
    local new_cy = wy - (sy - self.view_h / 2) / new_zoom
    self.zoom = new_zoom
    self.x = new_cx
    self.y = new_cy
    self._userMoved = true
    return self
end

return Camera