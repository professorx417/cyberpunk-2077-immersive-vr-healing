-- Log lines in one shape: "[ImmersiveVRHealing] <area>: <text>". print() is the crash-proof one set in
-- init.lua, so every line lands in immersive-vr-healing-live.log at once.
--
-- guard() runs a step inside pcall: an error is logged (once per distinct message, so a broken step
-- every frame doesn't flood the log) instead of stopping the mod.

local L = {}

local seenErrors = {}

function L.info(area, fmt, ...)
    local text = select('#', ...) > 0 and string.format(fmt, ...) or fmt
    print('[ImmersiveVRHealing] ' .. area .. ': ' .. text)
end

-- Once per key: for things worth one line, not one per frame.
local once = {}
function L.once(key, area, fmt, ...)
    if once[key] then return end
    once[key] = true
    L.info(area, fmt, ...)
end

function L.guard(area, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then
        local msg = tostring(err)
        if not seenErrors[msg] then
            seenErrors[msg] = true
            L.info(area, 'ERROR %s', msg)
        end
    end
    return ok, err
end

-- A number with 3 decimals, or "-" for nil.
function L.n(x)
    if type(x) ~= 'number' then return '-' end
    return string.format('%.3f', x)
end

return L
