-- Immersive VR Healing: heal in VR with your off hand instead of the d-pad.
--
-- THE PARTS (2026-12-06, version 0.1.0, steps 1-6 done; README.md has the full status):
--   modules\gestures.lua     grab at the chest, prime, use: the off hand's grip and trigger, the chest and mouth
--   modules\body.lua         the chest point (from the head) the grabs are measured against
--   modules\heal.lua         the heal (Heal.reds IVHHealDirect) and the redscript side's counters, logged
--   modules\held.lua, hand.lua, poses.lua   the item in the off hand (its LeftHand / RightHand slot) and the finger
--                            poses, mirrored for a left-handed player's right hand
--   modules\buzz.lua         the vibration hints
--   modules\panel.lua        the panel beside the hand (name, charges, timer, heal amounts, next step)
--   modules\heal_data.lua    the equipped item, charges, refill, and whether the game would refuse a heal
--   modules\settings.lua     the Mod Settings page (r6\scripts\ImmersiveVRHealing\Settings.reds)
--   modules\vrport.lua       the VR port's functions, called from Lua (no redscript declarations)
--   modules\game_events.lua  when the game itself heals, logged
-- Research only, logged with "Detailed log" on (Mod Settings > Troubleshooting): modules\slots.lua (the
-- attachment slots V can hold an item in, once per game start), body positions in
-- gestures.lua / body.lua, modules\skeleton.lua (every bone; switches on the port's bone capture),
-- modules\heal_amount.lua (heal amounts sampled over time, TweakDB walk), heal_data's refill samples.
-- Research behind it: C:\Modding\cp2077\reference\immersive-healing\RESEARCH.md
-- Shared facts (with proof): C:\Modding\cp2077\knowledge
--
-- Files this mod writes beside itself while the game runs (not shipped, git-ignored):
-- immersive-vr-healing-live.log and immersive-vr-healing-live.prev.log (below), CET's own log and db.sqlite3.

-- The version, in the log's first line. tools\release.ps1 checks it matches the zip it builds.
local VERSION = '0.2.0'

-- THE CRASH-PROOF LOG, as in Samurai Tablet (knowledge\troubleshooting.md: "CET's scripting.log loses
-- its last 9-15 seconds when the game crashes"). Everything this mod prints also goes to
-- immersive-vr-healing-live.log beside this file, flushed line by line. The previous game's file is kept as
-- immersive-vr-healing-live.prev.log. Set first, so every module's print() goes through it.
do
    local old = io.open('immersive-vr-healing-live.log', 'r')
    if old then
        local text = old:read('*a') or ''
        old:close()
        local prev = io.open('immersive-vr-healing-live.prev.log', 'w')
        if prev then prev:write(text); prev:close() end
    end
    local live = io.open('immersive-vr-healing-live.log', 'w')
    local rawPrint = print
    print = function(...)
        rawPrint(...)
        if not live then return end
        local parts = {}
        for i = 1, select('#', ...) do parts[#parts + 1] = tostring((select(i, ...))) end
        live:write(os.date('%H:%M:%S'), string.format(' %9.3f ', os.clock()), table.concat(parts, ' '), '\n')
        live:flush()
    end
    print('[ImmersiveVRHealing] live log started, version ' .. VERSION)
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
local Slots = require('modules/slots')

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
    -- Research: V's attachment slots, once per game start, only with "Detailed log" on.
    if Settings.get().detailedLog then Log.guard('slots', Slots.report, player) end
    Log.guard('heal_data', HealData.update, player, delta)
    Log.guard('heal', Heal.update, player)
    Log.guard('gestures', Gestures.update, player, delta)
    -- Research for the display (2026-12-06): the equipped item's TweakDB records and each heal's real amount.
    -- Only with "Detailed log" on (Mod Settings > Troubleshooting).
    local snap = HealData.snapshot()
    if Settings.get().detailedLog then
        Log.guard('amount', Amount.itemChanged, snap and snap.item and snap.item.name)
        Log.guard('amount', Amount.update, player, delta)
    end
    -- Step 6, first try: the item's name and charges on a panel beside the off hand while a heal is out.
    Log.guard('panel', Panel.update, player, Gestures.panelHand(), snap, Gestures.stage())
end)

registerForEvent('onShutdown', function()
    Log.info('init', 'shutdown')
end)
