-- When the GAME heals (the d-pad, or the port's weapon wheel), step by step, with times. Pass 1 only watches.
--
-- The steps (game-2.5.reds; knowledge\game-data.md, "Healing"):
--   ConsumableStartupEvents.OnEnter (:566906)  animation starts, perk counter +1
--   ConsumableUseEvents.OnEnter     (:567774)  the use state; the heal lands at the item's castPoint
--   UseAction.StartAction           (:105527)  an item action starts (the Blood Pump's heal; see below)
--   ConsumableCleanupEvents.OnEnter (:568151)  done
-- The times between them, compared with castPoint / removePoint from heal_data, tell us how long the
-- game's own heal really takes in VR.

local Log = require('modules/log')

local E = {}

local startedAt = nil

local function since()
    if not startedAt then return '-' end
    return string.format('+%.3f s', os.clock() - startedAt)
end

local function watch(class, method, fn)
    local ok, err = pcall(ObserveAfter, class, method, function(...)
        Log.guard('game_events', fn, ...)
    end)
    if ok then
        Log.info('game_events', 'watching %s.%s', class, method)
    else
        Log.info('game_events', 'CANNOT watch %s.%s: %s', class, method, tostring(err))
    end
end

function E.init()
    watch('ConsumableStartupEvents', 'OnEnter', function()
        startedAt = os.clock()
        Log.info('game_events', 'GAME HEAL: startup (animation starts)')
    end)
    watch('ConsumableUseEvents', 'OnEnter', function()
        Log.info('game_events', 'GAME HEAL: use state entered %s', since())
    end)
    -- Run 1 watched the static ItemActionsHelper.UseHealCharge: it registered but never fired (knowledge
    -- game-data.md). Run 2 watches the item action instead. The Blood Pump heals through it: UseAction.StartAction
    -- names CyberwareAction.UseBloodPump<tier> (game-2.5.reds:105507-105546). Every item action is logged with its
    -- id, so this also shows what the items' heal-charge action is called.
    watch('UseAction', 'StartAction', function(self)
        local id, item = '?', '?'
        -- Run 2 read the field m_objectActionID and got an empty id; run 3 uses the getter (game-2.5.reds:27685).
        pcall(function() id = TDBID.ToStringDEBUG(self:GetObjectActionID()) end)
        pcall(function() item = TDBID.ToStringDEBUG(self:GetItemData():GetID().id) end)
        Log.info('game_events', 'ITEM ACTION started: %s on %s %s', id, item, since())
    end)
    watch('ConsumableCleanupEvents', 'OnEnter', function()
        Log.info('game_events', 'GAME HEAL: cleanup %s', since())
        startedAt = nil
    end)
end

return E
