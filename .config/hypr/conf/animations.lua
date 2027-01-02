---@module 'hl'

hl.config({ animations = { enabled = true } })

-- Layer animation speeds are shared. Keep the desktop's 800 ms timing
-- except for the brief instant Rofi is entering or leaving.
hl.curve("layerSnap", { type = "bezier", points = { { 0.16, 1 }, { 0.3, 1 } } })

local function rofiTransition(event, direction, motion, fade, curve)
    local function setTiming(speed, opacity, easing)
        hl.animation({ leaf = "layers" .. direction, enabled = true, speed = speed, bezier = easing })
        hl.animation({ leaf = "fadeLayers" .. direction, enabled = true, speed = opacity, bezier = easing })
    end

    local timer
    local function restore()
        setTiming(8, 8, "default")
        timer = nil
    end

    restore()
    hl.on(event, function(layer)
        -- A new layer (including a wallpaper) takes priority over our timer.
        if timer then
            timer:set_enabled(false)
            restore()
        end
        if layer.namespace ~= "rofi" then
            return
        end
        setTiming(motion, fade, curve)
        timer = hl.timer(restore, { timeout = motion * 100 + 20, type = "oneshot" })
    end)
end

rofiTransition("layer.opened", "In", 1.6, 0.7, "layerSnap")
rofiTransition("layer.closed", "Out", 0.9, 0.8, "default")
