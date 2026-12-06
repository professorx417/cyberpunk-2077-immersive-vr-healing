-- Immersive Healing: heal in VR with your off hand instead of the d-pad.
--
-- STATUS: STEPS 1-2 (2026-12-06). A gesture's trigger pull really heals (modules\heal.lua with
-- r6\scripts\ImmersiveHealing\Heal.reds), switching healing items on the VR port's weapon wheel no longer
-- spends a charge (Heal.reds), and the off-hand trigger doesn't aim while a healing item is out or the Blood
-- Pump is primed (modules\gestures.lua, applyBlock). STEPS 3-4 (testing): the inhaler or injector is shown in the
-- off hand while it's out (modules\item.lua), with the game's own grip from its heal animations, "press" while the
-- trigger is held (modules\hand.lua, modules\poses.lua). Nothing buzzes yet. Pass 1 (2026-12-05 to 06, commit 2377e7b) was logging only; these still log:
--   modules\vrport.lua       which VR port functions are there (port 0.2.7)
--   modules\heal_data.lua    the heal count, the charge pool and its refill, the equipped healing item
--                            and its timings, and whether the game would refuse a heal right now
--   modules\game_events.lua  when the game itself heals (the d-pad), step by step
--   modules\gestures.lua     the off hand's grips and trigger pulls at the chest and the mouth, and what
--                            the mod WOULD do (take out, use, fail, cancel, prime)
--   modules\body.lua         (run 2) the off hand relative to the head and to the port's body points, on every
--                            grip and trigger edge and on a CALIBRATION HOLD (grip held 1.5 s, hand still)
--   modules\skeleton.lua     (run 3) all 152 skeleton bones as candidate reference points: every bone on a hold,
--                            the nearest 8 on each grip / trigger press
--   modules\heal.lua         (step 1) sends the heal; logs our heals and the wheel switches held back
-- Research behind it: C:\Modding\cp2077\reference\immersive-healing\RESEARCH.md
-- Shared facts (with proof): C:\Modding\cp2077\knowledge
--
-- Files this mod writes beside itself while the game runs (not shipped, git-ignored):
-- immersive-healing-live.log and immersive-healing-live.prev.log (below), CET's own log and db.sqlite3.

-- THE CRASH-PROOF LOG, as in Samurai Tablet (knowledge\troubleshooting.md: "CET's scripting.log loses
-- its last 9-15 seconds when the game crashes"). Everything this mod prints also goes to
-- immersive-healing-live.log beside this file, flushed line by line. The previous game's file is kept as
-- immersive-healing-live.prev.log. Set first, so every module's print() goes through it.
do
    local old = io.open('immersive-healing-live.log', 'r')
    if old then
        local text = old:read('*a') or ''
        old:close()
        local prev = io.open('immersive-healing-live.prev.log', 'w')
        if prev then prev:write(text); prev:close() end
    end
    local live = io.open('immersive-healing-live.log', 'w')
    local rawPrint = print
    print = function(...)
        rawPrint(...)
        if not live then return end
        local parts = {}
        for i = 1, select('#', ...) do parts[#parts + 1] = tostring((select(i, ...))) end
        live:write(os.date('%H:%M:%S'), string.format(' %9.3f ', os.clock()), table.concat(parts, ' '), '\n')
        live:flush()
    end
    print('[ImmersiveHealing] live log started (steps 1-4: real heals; wheel switch no longer heals; aim blocked; item in the hand; grip poses)')
end

local Log = require('modules/log')
local VRPort = require('modules/vrport')
local HealData = require('modules/heal_data')
local GameEvents = require('modules/game_events')
local Gestures = require('modules/gestures')
local Skeleton = require('modules/skeleton')
local Heal = require('modules/heal')
local Amount = require('modules/heal_amount')
local Panel = require('modules/panel')
local Settings = require('modules/settings')

local started = false   -- the first frame with a player has run its checks

registerForEvent('onInit', function()
    GameEvents.init()
    Panel.init()
    Log.info('init', 'loaded; waiting for a player')
end)

registerForEvent('onUpdate', function(delta)
    local player = Game.GetPlayer()
    if not player then
        if started then
            started = false
            Log.info('init', 'player gone (main menu or loading)')
        end
        return
    end
    if not started then
        started = true
        VRPort.report()
        HealData.reset()
        Skeleton.reset()
        Heal.reset()
        Gestures.reset()
        Amount.reset()
        Panel.reset()
        Settings.reset()
    end
    -- The player's Mod Settings choices first, so every step below uses this frame's values.
    Log.guard('settings', Settings.update, delta)
    Log.guard('heal_data', HealData.update, player, delta)
    Log.guard('heal', Heal.update, player)
    Log.guard('gestures', Gestures.update, player, delta)
    -- Research for the display (2026-12-06): the equipped item's TweakDB records and each heal's real amount.
    local snap = HealData.snapshot()
    Log.guard('amount', Amount.itemChanged, snap and snap.item and snap.item.name)
    Log.guard('amount', Amount.update, player, delta)
    -- Step 6, first try: the item's name and charges on a panel beside the off hand while a heal is out.
    Log.guard('panel', Panel.update, player, Gestures.panelHand(), snap, Gestures.stage())
end)

registerForEvent('onShutdown', function()
    Log.info('init', 'shutdown')
end)
