-- The player's settings (2026-12-06), from the Mod Settings menu: r6\scripts\ImmersiveVRHealing\Settings.reds,
-- a ScriptableService whose fields Mod Settings fills in. Read every READ_EVERY seconds through the scriptable
-- service container; the defaults below apply until it is found (or without Mod Settings, when the class keeps its
-- own defaults, the same as these). Distances arrive in centimetres and are kept here in metres.
--
-- Use: local S = require('modules/settings'); S.get().chestReach (metres), S.get().buzzOn, ...

local Log = require('modules/log')

local S = {}

local SERVICE = 'ImmersiveVRHealing.ImmersiveVRHealingSettings'
local READ_EVERY = 0.5

-- name in Settings.reds -> { default, centimetres? }
local FIELDS = {
    buzzOn = { true },
    dpadHeals = { true },   -- used by Heal.reds itself; read here only so the log shows it
    chestReach = { 12.0, true },
    chestForward = { 0.0, true },
    chestUp = { 0.0, true },
    mouthReach = { 17.0, true },
    pullAway = { 20.0, true },
    panelOn = { true },
    handScale = { 0.5 },
    handInside = { true },
    handGap = { 12.0, true },
    pumpScale = { 0.7 },
    pumpAhead = { 35.0, true },
    pumpUp = { 10.0, true },
    detailedLog = { false },   -- the research logging (gestures, heal_amount, heal_data refill lines)
}

local values = {}
for k, f in pairs(FIELDS) do values[k] = f[2] and f[1] / 100 or f[1] end

local s = { t = 0, nextRead = 0, found = nil, last = {} }

local function service()
    local ok, svc = pcall(function()
        return Game.GetScriptableServiceContainer():GetService(CName.new(SERVICE))
    end)
    if ok then return svc end
    return nil
end

local function read()
    local svc = service()
    if (svc ~= nil) ~= s.found then
        s.found = svc ~= nil
        Log.info('settings', s.found and 'settings found (Mod Settings menu > Immersive VR Healing)'
            or 'settings service not found: using the defaults')
    end
    if not svc then return end
    local first = next(s.last) == nil
    local unread = {}
    for k, f in pairs(FIELDS) do
        local ok, v = pcall(function() return svc[k] end)
        if not (ok and v ~= nil and type(v) == type(f[1])) then
            unread[#unread + 1] = string.format('%s (%s)', k, ok and type(v) or tostring(v))
        end
        if ok and v ~= nil and type(v) == type(f[1]) then
            local value = f[2] and v / 100 or v
            if value ~= s.last[k] then
                if s.last[k] ~= nil then
                    Log.info('settings', '%s = %s (was %s)', k, tostring(v), tostring(f[2] and s.last[k] * 100 or s.last[k]))
                end
                s.last[k] = value
            end
            values[k] = value
        end
    end
    if #unread > 0 then
        Log.once('settings-unread', 'settings', 'COULD NOT READ (defaults used): %s', table.concat(unread, ', '))
    end
    if first then
        local parts = {}
        for k, f in pairs(FIELDS) do
            local v = values[k]
            parts[#parts + 1] = k .. '=' .. tostring(f[2] and v * 100 or v)
        end
        table.sort(parts)
        Log.info('settings', 'values: %s', table.concat(parts, ' '))
    end
end

function S.update(delta)
    s.t = s.t + (tonumber(delta) or 0)
    if s.t < s.nextRead then return end
    s.nextRead = s.t + READ_EVERY
    read()
end

function S.get() return values end

-- A new player (a save loaded): look the service up again; the values stay.
function S.reset()
    s.nextRead = 0
end

return S
