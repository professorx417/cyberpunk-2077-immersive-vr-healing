-- RESEARCH (2026-12-06, for the display): how much a heal item really heals, live. Logs only.
--
-- What the game's own item card shows for an inhaler or injector (game-2.5.reds):
--   * two bars (ItemTooltipCyberwareWeaponModule, "itemWeaponBars", :462353): "Healing" (LocKey#96015) and
--     "Healing over time" (LocKey#96016), with a number each;
--   * the numbers are BASE values from the item's TweakDB record, not live (UIInventoryItemWeaponBars.MakeHealing,
--     :113913-114010): Healing = the first constant InhalerBaseHealing / InjectorBaseHealing modifier in the
--     record's OnEquip packages; Healing over time = InjectorBaseOverTheTimeHealing x the constant in
--     Items.BonesMcCoy70Duration. So perks (HealingItemsEffectPercentBonus, ...) don't show on the card.
--   * the heal itself is the item's "UseHealCharge" object action (ItemActionsHelper.UseHealCharge, :105220), whose
--     effects live in TweakDB only: the scripts stop there.
--
-- So this module, for the equipped item:
--   1. ON ITEM CHANGE: its name, tier, the card's two values as the game computes them, and a walk of the TweakDB
--      records behind its object actions (completion effects -> status effects -> packages -> effectors, stat
--      modifiers), every known property that has a value.
--   2. ON EACH HEAL (heal.lua calls before() / sent()): health just before, then at set times after, to measure
--      the instant and over-time amounts against the record and the player's stats.

local Log = require('modules/log')

local A = {}

local SAMPLE_AT = { 0.0, 0.1, 0.3, 0.6, 1.0, 2.0, 3.0, 5.0, 8.0, 12.0 }   -- s after a heal

-- TweakDB properties to try on every record met in the walk (a property a record doesn't have reads as nil).
local PROPS = {
    'objectActions', 'OnEquip', 'OnAttach',
    'actionName', 'actionType', 'completionEffects', 'startEffects', 'instigatorPrereqs', 'costs',
    'statusEffect', 'effectorToTrigger', 'recipient',
    'duration', 'packages', 'effectors', 'stats', 'statModifiers', 'statModifierGroups', 'statPools',
    'statusEffectType', 'gameplayTags', 'maxStacks', 'stackCount', 'removeOnStoryTier',
    'effectorClassName', 'prereqRecord', 'statPoolUpdates', 'statPoolType', 'statPoolValue', 'statPoolModifier',
    'usePercent', 'value', 'valueOverride', 'perSecond', 'delay', 'tickRate', 'applicationTarget', 'operationType',
    'statType', 'modifierType', 'refObject', 'refStat', 'opSymbol', 'column', 'curve', 'id', 'name',
    'uiData', 'localizedDescription', 'displayName', 'intValues', 'floatValues', 'nameValues', 'stats',
    'statModifierType', 'modifierValue', 'percentage',
    -- The over-time heal (2026-12-06, second run): ModifyStatPoolModifierEffector reads `poolModifier`
    -- (a PoolValueModifier record) and `modificationType` (game-2.5.reds:327059-327090); the record's fields are
    -- PoolValueModifier_Record's (:19512): startDelay, valuePerSec, rangeBegin, rangeEnd, enabled, ...
    'poolModifier', 'modificationType', 'startDelay', 'valuePerSec', 'rangeBegin', 'rangeEnd', 'enabled',
    'usingPointValues', 'delayOnChange',
}
local MAX_DEPTH = 7
local MAX_LINES = 600

local function try(fn, ...)
    local ok, v = pcall(fn, ...)
    if ok then return v end
    return nil
end

local function idName(v)
    if type(v) ~= 'userdata' then return nil end
    local s = try(function() return TDBID.ToStringDEBUG(v) end)
    if s and s ~= '' and s ~= '<none>' then return s end
    return nil
end

local function show(v)
    local n = idName(v)
    if n then return n end
    if type(v) == 'number' then return Log.n(v) end
    if type(v) == 'userdata' then
        local s = try(function() return NameToString(v) end)
        if s then return s end
        local p = try(function() return string.format('(%s, %s, %s)', Log.n(v.x), Log.n(v.y), Log.n(v.z)) end)
        if p then return p end
    end
    return tostring(v)
end

-- Walk one record: print each property with a value; follow record ids (single or in a list).
local function walk(id, depth, seen, out)
    if depth > MAX_DEPTH or seen[id] or #out >= MAX_LINES then return end
    seen[id] = true
    local pad = string.rep('  ', depth)
    out[#out + 1] = pad .. id
    for _, prop in ipairs(PROPS) do
        local v = try(function() return TweakDB:GetFlat(id .. '.' .. prop) end)
        if v ~= nil then
            if type(v) == 'table' then
                if #v > 0 then
                    local parts, ids = {}, {}
                    for i, x in ipairs(v) do
                        parts[#parts + 1] = show(x)
                        local n = idName(x)
                        if n then ids[#ids + 1] = n end
                        if i >= 12 then parts[#parts + 1] = '...'; break end
                    end
                    out[#out + 1] = string.format('%s  .%s = [%s]', pad, prop, table.concat(parts, ', '))
                    for _, n in ipairs(ids) do walk(n, depth + 1, seen, out) end
                end
            else
                out[#out + 1] = string.format('%s  .%s = %s', pad, prop, show(v))
                local n = idName(v)
                if n then walk(n, depth + 1, seen, out) end
            end
        end
    end
end

-- The card's two numbers, computed the game's way (UIInventoryItemWeaponBars.GetInstantHealing /
-- GetCumulativeHealing / GetInjectorDuration).
local function cardValues(name)
    local instant, overTime = nil, 0
    local pkgs = try(function() return TweakDB:GetFlat(name .. '.OnEquip') end) or {}
    for _, p in ipairs(pkgs) do
        local pn = idName(p)
        local stats = pn and try(function() return TweakDB:GetFlat(pn .. '.stats') end) or {}
        for _, st in ipairs(stats) do
            local sn = idName(st)
            if sn then
                local typ = show(try(function() return TweakDB:GetFlat(sn .. '.statType') end))
                local mod = show(try(function() return TweakDB:GetFlat(sn .. '.modifierType') end))
                local val = try(function() return TweakDB:GetFlat(sn .. '.value') end)
                if (typ:find('InhalerBaseHealing') or typ:find('InjectorBaseHealing')) and instant == nil then
                    instant = val
                end
                if typ:find('InjectorBaseOverTheTimeHealing') and val then overTime = overTime + val end
            end
        end
    end
    local durMods = try(function() return TweakDB:GetFlat('Items.BonesMcCoy70Duration.statModifiers') end) or {}
    local dur = durMods[1] and try(function() return TweakDB:GetFlat(idName(durMods[1]) .. '.value') end)
    return instant, overTime, dur
end

local s = { item = nil, samples = nil, t = 0 }

local function health(player)
    local sps = Game.GetStatPoolsSystem()
    local id = player:GetEntityID()
    local v = try(function() return sps:GetStatPoolValue(id, gamedataStatPoolType.Health, false) end)
    local m = try(function() return sps:GetStatPoolMaxPointValue(id, gamedataStatPoolType.Health) end)
    return v, m
end

function A.itemChanged(name)
    if not name or name == s.item then return end
    s.item = name
    if name:find('^none') then return end
    local rec = try(function() return TweakDB:GetRecord(name) end)
    local disp = rec and try(function() return Game.GetLocalizedTextByKey(rec:DisplayName()) end)
    local quality = rec and try(function() return tostring(rec:Quality():Type()) end)
    local instant, overTime, dur = cardValues(name)
    Log.info('amount', 'ITEM %s: shown as "%s", tier %s; card: %s %s, %s %s (over time %s x injector duration %s)',
        name, tostring(disp), tostring(quality),
        tostring(try(function() return Game.GetLocalizedText('LocKey#96015') end)), Log.n(instant),
        tostring(try(function() return Game.GetLocalizedText('LocKey#96016') end)), Log.n(overTime * (dur or 0)),
        Log.n(overTime), Log.n(dur))
    local out, seen = {}, {}
    walk(name, 0, seen, out)
    for _, line in ipairs(out) do Log.info('amount', 'tdb %s', line) end
    if #out >= MAX_LINES then Log.info('amount', 'tdb walk cut at %d lines', MAX_LINES) end
end

-- heal.lua: just before the heal request.
function A.before(player, what)
    local v, m = health(player)
    s.samples = { what = what, before = v, max = m, next = 1, t0 = s.t }
    Log.info('amount', 'HEAL %s: health before %s / %s', what, Log.n(v), Log.n(m))
end

function A.update(player, delta)
    s.t = s.t + (tonumber(delta) or 0)
    local h = s.samples
    if not h then return end
    local at = SAMPLE_AT[h.next]
    if not at then
        s.samples = nil
        return
    end
    if s.t - h.t0 < at then return end
    h.next = h.next + 1
    local v, m = health(player)
    if not v or not h.before then return end
    Log.info('amount', 'HEAL %s +%.1f s: health %s / %s (%+.1f since before, %+.1f%% of max)', h.what, at,
        Log.n(v), Log.n(m), v - h.before, m and m > 0 and (v - h.before) / m * 100 or 0)
end

function A.reset() s = { item = nil, samples = nil, t = 0 } end

return A
