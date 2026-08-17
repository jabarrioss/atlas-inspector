--[[
    tests/test_atlas_inspector.lua — coverage for the Atlas Inspector modules.

    Exercises the AtlasViewer model, Camera view controller, and the
    Inspector controller's input wiring (resize, tile-keys, drag-drop with
    valid + invalid files, wheel zoom, left-click clipboard copy).

    `love.*` is stubbed at `_G.love` so the same module can be required
    from this test runner without a LÖVE runtime.
]]

local Test   = require("tests.TestCase")
local AtlasViewer = require("app.AtlasViewer")
local Camera      = require("app.Camera")

-- ------------------------------------------------------------------
-- Stub love.* at the global level so requires during load() don't crash.
-- ------------------------------------------------------------------
local fake_clipboard = ""

local function stubLove()
    local saved = {}
    for k in pairs(_G) do if type(k) == "string" and k:sub(1, 4) == "love" then saved[k] = _G[k] end end

    _G.love = {
        graphics = {
            getDimensions = function() return 1280, 720 end,
            getFont = function()
                return {
                    getWidth  = function(_, s) return #s * 6 end,
                    getHeight = function() return 14 end,
                }
            end,
            newImage     = function(data) return { _kind = "image", _payload = data,
                                                  getWidth  = function() return 64 end,
                                                  getHeight = function() return 64 end } end,
            setColor     = function() end,
            rectangle    = function() end,
            line         = function() end,
            draw         = function() end,
            print        = function() end,
            push         = function() end,
            pop          = function() end,
            translate    = function() end,
            scale        = function() end,
            rotate       = function() end,
            clear        = function() end,
        },
        keyboard = { isDown = function() return false end },
        mouse    = { getPosition = function() return 640, 360 end },
        timer    = { getTime = function() return 0 end },
        system   = { setClipboardText = function(s) fake_clipboard = s end },
        image    = {
            newImageData = function(data)
                if data == "NOT-IMAGE" then error("decode failed") end
                return { getWidth = function() return 64 end,
                         getHeight = function() return 64 end }
            end,
        },
    }
    return saved
end

local function restoreLove(saved)
    for k in pairs(_G) do if type(k) == "string" and k:sub(1, 4) == "love" then _G[k] = nil end end
    for k, v in pairs(saved) do _G[k] = v end
end

local function dropFile(inspector, payload)
    -- Trivial "file" object exposing open/read/close (LÖVE DroppedFile subset).
    local f = { _payload = payload }
    function f:open()  self._o = true  end
    function f:close() self._o = false end
    function f:read()  return self._payload end
    inspector:filedropped(f)
end

local TestInspector = Test:extend("TestInspector")

-- ------------------------------------------------------------------
-- AtlasViewer
-- ------------------------------------------------------------------
function TestInspector:test_atlasviewer_defaults()
    local v = AtlasViewer.new()
    self:assertEquals(v.tile_w, 32)
    self:assertEquals(v.tile_h, 32)
    self:assertEquals(v.cols, 0)
    self:assertEquals(v.rows, 0)
    self:assertNil(v.hover_x)
    self:assertNil(v.hover_y)
    self:assertFalse(v:has_image())
end

function TestInspector:test_atlasviewer_tile_size_clamps_to_one()
    local v = AtlasViewer.new()
    v:set_tile_size(0, 0)
    self:assertEquals(v.tile_w, 1)
    self:assertEquals(v.tile_h, 1)
    v:set_tile_size(-50, -100)
    self:assertEquals(v.tile_w, 1)
    self:assertEquals(v.tile_h, 1)
end

function TestInspector:test_atlasviewer_in_bounds_without_image()
    local v = AtlasViewer.new()
    self:assertFalse(v:in_bounds(0, 0))
end

-- ------------------------------------------------------------------
-- Camera
-- ------------------------------------------------------------------
function TestInspector:test_camera_defaults()
    local c = Camera.new()
    self:assertEquals(c.zoom, 1)
    self:assertEquals(c.view_w, 1280)
    self:assertEquals(c.view_h, 720)
end

function TestInspector:test_camera_zoom_clamp()
    local c = Camera.new()
    c:setZoom(100)
    self:assertApprox(c.zoom, 10)
    c:setZoom(0.0001)
    self:assertApprox(c.zoom, 0.1)
end

function TestInspector:test_camera_screen_to_world_inverts_zoom()
    local c = Camera.new()
    c:setZoom(2)
    local wx, wy = c:screenToWorld(640, 360)
    self:assertApprox(wx, c.x)
    self:assertApprox(wy, c.y)
end

function TestInspector:test_camera_zoom_at_anchors_world_point()
    local c = Camera.new()
    local sx, sy = 800, 400
    local wx0, wy0 = c:screenToWorld(sx, sy)
    c:zoomAt(sx, sy, 1.5)
    local wx1, wy1 = c:screenToWorld(sx, sy)
    self:assertApprox(wx0, wx1, 1e-4)
    self:assertApprox(wy0, wy1, 1e-4)
end

-- ------------------------------------------------------------------
-- Inspector controller
-- ------------------------------------------------------------------
function TestInspector:setUp()
    self.savedLove = stubLove()
    -- Reset modules so load() sees the freshly stubbed love.
    for k in pairs(package.loaded) do
        if k == "lib.atlas_inspector" or k == "app.AtlasViewer" or k == "app.Camera" then
            package.loaded[k] = nil
        end
    end
end

function TestInspector:tearDown()
    restoreLove(self.savedLove)
    for k in pairs(package.loaded) do
        if k == "lib.atlas_inspector" or k == "app.AtlasViewer" or k == "app.Camera" then
            package.loaded[k] = nil
        end
    end
end

local function freshInspector()
    local Inspector = require("lib.atlas_inspector")
    local ins = setmetatable({}, { __index = Inspector })
    ins:load()
    return ins
end

function TestInspector:test_inspector_load_creates_viewer_and_camera()
    local ins = freshInspector()
    self:assertNotNil(ins.viewer)
    self:assertNotNil(ins.camera)
    self:assertEquals(ins.viewer.tile_w, 32)
end

function TestInspector:test_inspector_resize_updates_camera()
    local ins = freshInspector()
    ins:resize(800, 600)
    self:assertEquals(ins.camera.view_w, 800)
    self:assertEquals(ins.camera.view_h, 600)
end

function TestInspector:test_inspector_arrow_keys_resize_tile()
    local ins = freshInspector()
    ins.viewer:set_tile_size(32, 32)
    ins:keypressed("right", nil, false)
    self:assertEquals(ins.viewer.tile_w, 33)
    ins:keypressed("left", nil, false)
    self:assertEquals(ins.viewer.tile_w, 32)
    ins:keypressed("up", nil, false)
    self:assertEquals(ins.viewer.tile_h, 31)
    ins:keypressed("down", nil, false)
    self:assertEquals(ins.viewer.tile_h, 32)
end

function TestInspector:test_inspector_shift_uses_eight_px_step()
    local ins = freshInspector()
    _G.love.keyboard.isDown = function() return true end
    ins:keypressed("right", nil, false)
    self:assertEquals(ins.viewer.tile_w, 40)
    _G.love.keyboard.isDown = function() return false end
end

function TestInspector:test_inspector_filedropped_loads_image()
    local ins = freshInspector()
    dropFile(ins, "valid-png-bytes")
    self:assertTrue(ins.viewer:has_image())
    self:assertEquals(ins.viewer.cols, 2)   -- 64 / 32
    self:assertEquals(ins.viewer.rows, 2)
    self:assertEquals(ins.camera.zoom, 1)   -- camera reset
end

function TestInspector:test_inspector_filedropped_ignores_invalid_file()
    local ins = freshInspector()
    dropFile(ins, "NOT-IMAGE")
    self:assertFalse(ins.viewer:has_image())
end

function TestInspector:test_inspector_wheel_clamps_zoom()
    local ins = freshInspector()
    for _ = 1, 80 do ins:wheelmoved(0,  1) end  -- zoom in
    self:assertApprox(ins.camera.zoom, 10, 1e-3)
    for _ = 1, 80 do ins:wheelmoved(0, -1) end  -- zoom out
    self:assertApprox(ins.camera.zoom, 0.1, 1e-3)
end

function TestInspector:test_inspector_left_click_copies_hovered_tile()
    local ins = freshInspector()
    dropFile(ins, "valid-png-bytes")
    ins.viewer.hover_x, ins.viewer.hover_y = 2, 1
    ins:mousepressed(800, 200, 1)
    self:assertEquals(fake_clipboard, "(2, 1)")
end

function TestInspector:test_inspector_right_click_pans()
    local ins = freshInspector()
    local cx, cy = ins.camera.x, ins.camera.y
    ins:mousepressed(640, 360, 2)
    ins:mousemoved(700, 420, 60, 60, false)
    self:assertEquals(ins.camera.is_panning, true)
    self:assertApprox(ins.camera.x, cx + 60)
    self:assertApprox(ins.camera.y, cy + 60)
    ins:mousereleased(700, 420, 2)
    self:assertEquals(ins.camera.is_panning, false)
end

function TestInspector:test_inspector_hover_derives_from_world_position()
    local ins = freshInspector()
    dropFile(ins, "valid-png-bytes")
    -- Place world point (10, 10) under the mouse at screen centre by
    -- moving the camera so that (640, 360) → (10, 10) (zoom = 1).
    ins.camera:moveTo(10, 10)
    _G.love.mouse.getPosition = function() return 640, 360 end
    ins:update(0)
    self:assertEquals(ins.viewer.hover_x, 0)
    self:assertEquals(ins.viewer.hover_y, 0)
end

function TestInspector:test_inspector_tile_buttons_in_hud_adjust_size()
    local ins = freshInspector()
    ins.viewer:set_tile_size(32, 32)
    ins:draw()  -- populates self._tile_btns
    self:assertNotNil(ins._tile_btns["w-"])
    self:assertNotNil(ins._tile_btns["w+"])
    self:assertNotNil(ins._tile_btns["h-"])
    self:assertNotNil(ins._tile_btns["h+"])

    local w_plus = ins._tile_btns["w+"]
    ins:mousepressed(w_plus.x + 4, w_plus.y + 4, 1)
    self:assertEquals(ins.viewer.tile_w, 33)
    self:assertEquals(ins.viewer.tile_h, 32)

    local h_minus = ins._tile_btns["h-"]
    ins:mousepressed(h_minus.x + 4, h_minus.y + 4, 1)
    self:assertEquals(ins.viewer.tile_w, 33)
    self:assertEquals(ins.viewer.tile_h, 31)
end

function TestInspector:test_inspector_tile_buttons_respect_shift_step()
    local ins = freshInspector()
    ins.viewer:set_tile_size(32, 32)
    ins:draw()
    local w_plus = ins._tile_btns["w+"]
    _G.love.keyboard.isDown = function() return true end
    ins:mousepressed(w_plus.x + 4, w_plus.y + 4, 1)
    self:assertEquals(ins.viewer.tile_w, 40)  -- 32 + 8
    _G.love.keyboard.isDown = function() return false end
end

return TestInspector