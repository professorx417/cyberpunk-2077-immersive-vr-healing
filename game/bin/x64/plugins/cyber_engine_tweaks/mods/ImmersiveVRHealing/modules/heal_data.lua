-- The game's healing data, read live and logged when it changes. Pass 1 only reads.
--
-- How the game counts heals (game-2.5.reds; knowledge\game-data.md, "Healing"):
--   * One stat pool, HealingItemsCharges, counted in POINTS. Whole charges = pool points divided by the
--     stat HealingItemsRechargeDuration, which the game also calls the "use cost" (:224484-224526, :55113-55125).
--   * MaxDoc, Bounce Back and the Blood Pump share it.
--   * The equipped healing item: EquipmentSystem.GetData(player):GetActiveConsumable() (:60668, :96082). Its
--     record's castPoint / removePoint / initBlendDuration time the game's own heal (:566393-566417).
--   * The game refuses a heal when the d-pad-up hotkey is restricted, at 0 charges, in high-level states 3-5,
--     while carrying a body, or in focus mode (the scanner) (:259053-259077, :594767-594780).
--
-- What this pass wants to learn: whether all of that reads from CET, the real numbers, and how fast the pool
-- refills (logged as points per second between samples, and the time to the next charge from it).

local Log = require('modules/log')

local H = {}

-- Every healing stat in the enum (game-2.5.reds:2152-2164).
local STATS = {
    'HealingItemMaxCharges', 'HealingItemsCharges',
    'HealingItemsChargesDecayStartDelay', 'HealingItemsChargesDelayOnChange',
    'HealingItemsChargesRegenBegins', 'HealingItemsChargesRegenEnabled', 'HealingItemsChargesRegenEnds',
    'HealingItemsChargesRegenMult', 'HealingItemsChargesRegenRate',
    'HealingItemsEffectPercentBonus', 'HealingItemsRechargeDuration',
    -- 2026-12-06, research for the display (modules\heal_amount.lua): the stats the item card reads from the
    -- record (:2227-2229), here as the PLAYER's values, and the player's maximum health.
    'InhalerBaseHealing', 'InjectorBaseHealing', 'InjectorBaseOverTheTimeHealing', 'Health',
    -- The Blood Pump's buff lasts MaxDuration 6 with a "x CyberwareDurationBuff" modifier (TweakDB walk 12:33).
    'CyberwareDurationBuff',
}

local READ_EVERY = 0.25   -- seconds between reads
local POOL_EVERY = 2.0    -- seconds between refill samples while the pool isn't full

local state = {}

function H.reset()
    state = { t = 0, nextRead = 0, item = nil, charges = nil, stats = {}, refuse = nil,
              poolT = nil, poolV = nil, nextPool = 0, now = nil, full = nil }
end
H.reset()

local function try(fn, ...)
    local ok, v = pcall(fn, ...)
    if ok then return v end
    return nil
end

local function tdbString(id)
    return try(function() return TDBID.ToStringDEBUG(id) end) or tostring(id)
end

-- The equipped healing item: its record name and timings, and whether it is the Blood Pump.
local function readItem(player)
    local itemID = try(function() return EquipmentSystem.GetData(player):GetActiveConsumable() end)
    if not itemID then return { name = 'none (read failed)' } end
    local tdbid = try(function() return itemID.id end)
    if not tdbid then return { name = 'none' } end
    local name = tdbString(tdbid)
    if name == '' or name == '<none>' then return { name = 'none' } end
    local rec = try(function() return TweakDB:GetRecord(tdbid) end)
    local out = { name = name }
    if rec then
        out.cast = try(function() return rec:CastPoint() end)
        out.remove = try(function() return rec:RemovePoint() end)
        out.blend = try(function() return rec:InitBlendDuration() end)
        out.cycle = try(function() return rec:CycleDuration() end)
        out.itemType = try(function() return tostring(rec:ItemType():Type()) end)
    end
    -- The game's own Blood Pump check: the record's cyberwareType flat (game-2.5.reds:566914-566918).
    local cw = try(function() return TweakDB:GetFlat(name .. '.cyberwareType') end)
    out.cyberwareType = cw and (try(function() return NameToString(cw) end) or tostring(cw)) or nil
    out.bloodPump = out.cyberwareType == 'BloodPump'
    return out
end

local function readPool(player)
    local sps = Game.GetStatPoolsSystem()
    local id = player:GetEntityID()
    local points = try(function() return sps:GetStatPoolValue(id, gamedataStatPoolType.HealingItemsCharges, false) end)
    local max = try(function() return sps:GetStatPoolMaxPointValue(id, gamedataStatPoolType.HealingItemsCharges) end)
    return points, max
end

local function readStats(player)
    local ss = Game.GetStatsSystem()
    local id = player:GetEntityID()
    local out = {}
    for _, s in ipairs(STATS) do
        out[s] = try(function() return ss:GetStatValue(id, gamedataStatType[s]) end)
    end
    return out
end

-- Why the game would refuse a heal right now, or nil when it would allow one. Mirrors the game's own
-- checks as far as CET can read them; the rest (choice hubs, other left-hand actions) the game decides.
function H.refuseReason(player)
    local charges = try(function() return player:GetHealingItemCharges() end)
    if charges == nil then return 'charges unreadable' end
    if charges <= 0 then return 'no charges' end
    local restricted = try(function()
        return PlayerGameplayRestrictions.IsHotkeyRestricted(player:GetGame(), EHotkey.DPAD_UP)
    end)
    if restricted then return 'heal hotkey restricted' end
    local bb = try(function()
        return Game.GetBlackboardSystem():GetLocalInstanced(player:GetEntityID(), Game.GetAllBlackboardDefs().PlayerStateMachine)
    end)
    if bb then
        local defs = Game.GetAllBlackboardDefs().PlayerStateMachine
        local high = try(function() return bb:GetInt(defs.HighLevel) end)
        if high and high >= 3 and high <= 5 then return 'high-level state ' .. high end
        if try(function() return bb:GetBool(defs.Carrying) end) then return 'carrying a body' end
        if try(function() return bb:GetInt(defs.Vision) end) == 1 then return 'focus mode (scanner)' end
    end
    return nil
end

function H.snapshot()
    return state.now
end

local function logItem(item)
    Log.info('heal_data', 'equipped healing item: %s  type=%s  bloodPump=%s (cyberwareType=%s)  castPoint=%s removePoint=%s initBlend=%s cycle=%s',
        item.name, tostring(item.itemType), tostring(item.bloodPump), tostring(item.cyberwareType),
        Log.n(item.cast), Log.n(item.remove), Log.n(item.blend), Log.n(item.cycle))
end

function H.update(player, delta)
    state.t = state.t + (tonumber(delta) or 0)
    if state.t < state.nextRead then return end
    state.nextRead = state.t + READ_EVERY

    local charges = try(function() return player:GetHealingItemCharges() end)
    local cost = try(function() return player:GetHealingItemUseCost() end)
    local full = try(function() return player:HealingItemChargesAreOnMax() end)
    local points, max = readPool(player)
    local item = readItem(player)
    local refuse = H.refuseReason(player)
    state.now = { charges = charges, cost = cost, full = full, points = points, max = max, item = item, refuse = refuse }

    if not state.item or state.item.name ~= item.name then
        state.item = item
        logItem(item)
    end

    local stats = readStats(player)
    for _, s in ipairs(STATS) do
        if stats[s] ~= state.stats[s] then
            Log.info('heal_data', 'stat %s = %s (was %s)', s, tostring(stats[s]), tostring(state.stats[s]))
        end
    end
    state.stats = stats
    -- For the panel (2026-12-06): the stats, and the time to the next charge from the refill rate
    -- (HealingItemsChargesRegenRate is pool points per second: knowledge\game-data.md "Healing").
    state.now.stats = stats
    local rate = stats.HealingItemsChargesRegenRate
    if points and cost and cost > 0 and not full and rate and rate > 0 then
        state.now.toNext = (cost - (points % cost)) / rate
    end

    if charges ~= state.charges or full ~= state.full then
        Log.info('heal_data', 'charges %s -> %s  (use cost %s, pool %s / %s points, full=%s)',
            tostring(state.charges), tostring(charges), tostring(cost), Log.n(points), Log.n(max), tostring(full))
        state.charges, state.full = charges, full
    end

    if refuse ~= state.refuse then
        Log.info('heal_data', 'game would %s', refuse and ('REFUSE a heal: ' .. refuse) or 'ALLOW a heal')
        state.refuse = refuse
    end

    -- The refill: pool points per second between samples, and the time to the next charge from that.
    if points and not full and state.t >= state.nextPool then
        state.nextPool = state.t + POOL_EVERY
        if state.poolT and state.poolV and points > state.poolV then
            local rate = (points - state.poolV) / (state.t - state.poolT)
            local toNext = nil
            if cost and cost > 0 and rate > 0 then
                toNext = (cost - (points % cost)) / rate
            end
            if require('modules/settings').get().detailedLog then   -- every 2 s while refilling: detailed only
                Log.info('heal_data', 'refill: pool %s / %s points, %.3f points/s, next charge in %s s',
                    Log.n(points), Log.n(max), rate, Log.n(toNext))
            end
        elseif state.poolT and state.poolV and points == state.poolV then
            Log.once('pool-still', 'heal_data', 'refill: pool not moving at %s / %s points (not full)', Log.n(points), Log.n(max))
        end
        state.poolT, state.poolV = state.t, points
    elseif full then
        state.poolT, state.poolV = nil, nil
    end
end

return H
