--[[
    conf.lua — runs BEFORE main.lua.
    Window, identity, and module toggles for the Atlas Inspector.
]]

function love.conf(t)
    t.version  = "11.5"
    t.console  = false
    t.identity = "atlas-inspector"

    -- Window
    t.window.title        = "Atlas Inspector"
    t.window.icon         = nil
    t.window.width        = 1280
    t.window.height       = 720
    t.window.minwidth     = 640
    t.window.minheight    = 360
    t.window.borderless   = false
    t.window.resizable    = true
    t.window.fullscreen   = false
    t.window.fullscreentype = "desktop"
    t.window.vsync        = 1
    t.window.msaa         = 0
    t.window.depth        = nil
    t.window.stencil      = nil
    t.window.display      = 1
    t.window.highdpi      = false
    t.window.usedpiscale  = true

    -- Modules: drag-and-drop needs image; clipboard needs system.
    t.modules.audio    = false
    t.modules.data     = false
    t.modules.event    = true
    t.modules.font     = true
    t.modules.graphics = true
    t.modules.image    = true
    t.modules.joystick = false
    t.modules.keyboard = true
    t.modules.math     = true
    t.modules.mouse    = true
    t.modules.physics  = false
    t.modules.sound    = false
    t.modules.system   = true
    t.modules.thread   = false
    t.modules.timer    = true
    t.modules.touch    = false
    t.modules.video    = false
    t.modules.window   = true
end