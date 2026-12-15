-- Real healing (step 1, 2026-12-06). The CET side of r6\scripts\ImmersiveVRHealing\Heal.reds:
--   * heal()  heals with the equipped item. ROUTE B since 2026-12-06: PlayerPuppet.IVHHealDirect runs the item's
--             own heal action with no animation, the game's UseConsumableEffector way. (Route A,
--             IVHRequestHeal, sent the d-pad's request and showed the game's heal animation on the VR arm.)
--   * update() logs the redscript side's counters, since redscript can't log to a file: heals this mod requested,
--     heal requests held back after a weapon-wheel switch (the wheel's switch no longer heals), and d-pad heals
--     blocked by the "D-pad heals" setting.

local Log = require('modules/log')
local Amount = require('modules/heal_amount')
local Settings = require('modules/settings')

local H = {}

local seen = { skips = nil, own = nil, dpad = nil }

local function call(player, method)
    local ok, v = pcall(function() return player[method](player) end)
    if ok then return v end
    return nil, v
end

-- Heal now. Returns true when the request went to the game (the game may still refuse it in its own steps).
function H.heal(player, what)
    if Settings.get().detailedLog then
        pcall(Amount.before, player, what)   -- research: health before, then sampled after (heal_amount.lua)
    end
    local ok, err = call(player, 'IVHHealDirect')
    if ok == true then
        Log.info('heal', 'HEALED (%s): the item\'s own heal action ran (route B, no animation)', what)
        return true
    end
    if ok == false then
        Log.info('heal', 'HEAL REFUSED (%s): no healing item, or its action said not possible', what)
    else
        Log.info('heal', 'HEAL call FAILED (%s): %s', what, tostring(err))
    end
    return false
end

function H.update(player)
    local skips = call(player, 'IVHWheelSkips')
    local own = call(player, 'IVHOwnHeals')
    if skips == nil then
        Log.once('heal-reds-missing', 'heal', 'redscript side not found (IVHWheelSkips): Heal.reds not compiled or not linked')
        return
    end
    -- -1 = the equipment data wasn't there yet (right after a load); counting starts from the first real value.
    if seen.skips ~= nil and seen.skips >= 0 and skips > seen.skips then
        Log.info('heal', 'WEAPON WHEEL SWITCH: its heal request was held back (%d so far), heal button now %s',
            skips, tostring(call(player, 'IVHLastSkipped')))
    end
    if seen.own ~= nil and seen.own >= 0 and own and own > seen.own then
        Log.info('heal', 'own heal requests so far: %d', own)
    end
    local dpad = call(player, 'IVHDpadBlocked')
    if seen.dpad ~= nil and seen.dpad >= 0 and dpad and dpad > seen.dpad then
        Log.info('heal', 'D-PAD HEAL BLOCKED by the "D-pad heals" setting (%d so far)', dpad)
    end
    seen.skips, seen.own, seen.dpad = skips, own, dpad
end

-- A new player (a save loaded): the counters live on the player's equipment data, so read them fresh.
function H.reset() seen = { skips = nil, own = nil, dpad = nil } end

return H
