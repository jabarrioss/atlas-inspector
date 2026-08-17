--[[
    AtlasViewer.lua — data model for the Atlas Inspector (SPECS §2.1).

    Holds the loaded image, the active tile dimensions, the derived grid
    (cols × rows), and the currently hovered tile coordinates in Base 0.

    Public API:
        AtlasViewer.new(opts)            -- construct with optional defaults
        atlas:set_image(image)           -- assign an image and recompute
        atlas:set_tile_size(w, h)        -- change tile size and recompute
        atlas:recompute_grid()           -- refresh cols/rows from image + tile size
        atlas:reset_view()               -- image cleared, defaults restored

    All state is on the returned table — no globals.
]]

local AtlasViewer = {}
AtlasViewer.__index = AtlasViewer

local DEFAULTS = {
    tile_w = 32,
    tile_h = 32,
}

function AtlasViewer.new(opts)
    opts = opts or {}
    local self = setmetatable({}, AtlasViewer)
    self.image    = nil
    self.tile_w   = opts.tile_w or DEFAULTS.tile_w
    self.tile_h   = opts.tile_h or DEFAULTS.tile_h
    self.cols     = 0
    self.rows     = 0
    self.hover_x  = nil   -- Base-0 tile column under cursor
    self.hover_y  = nil   -- Base-0 tile row under cursor
    self:recompute_grid()
    return self
end

function AtlasViewer:recompute_grid()
    if self.image then
        self.cols = math.floor(self.image:getWidth()  / self.tile_w)
        self.rows = math.floor(self.image:getHeight() / self.tile_h)
    else
        self.cols, self.rows = 0, 0
    end
    -- After a grid refresh, the hover may have fallen off the new bounds.
    if self.hover_x and (self.hover_x < 0 or self.hover_x >= self.cols) then
        self.hover_x = nil
    end
    if self.hover_y and (self.hover_y < 0 or self.hover_y >= self.rows) then
        self.hover_y = nil
    end
    return self
end

function AtlasViewer:set_image(image)
    self.image = image
    self.hover_x, self.hover_y = nil, nil
    self:recompute_grid()
    return self
end

function AtlasViewer:set_tile_size(w, h)
    self.tile_w = math.max(1, math.floor(w))
    self.tile_h = math.max(1, math.floor(h))
    self:recompute_grid()
    return self
end

function AtlasViewer:reset_view()
    self.image = nil
    self.tile_w, self.tile_h = DEFAULTS.tile_w, DEFAULTS.tile_h
    self.hover_x, self.hover_y = nil, nil
    self:recompute_grid()
    return self
end

function AtlasViewer:has_image()
    return self.image ~= nil
end

-- Returns true if (col, row) lies within the current grid (Base 0).
function AtlasViewer:in_bounds(col, row)
    return col >= 0 and row >= 0 and col < self.cols and row < self.rows
end

return AtlasViewer