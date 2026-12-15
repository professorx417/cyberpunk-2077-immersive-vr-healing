-- WHICH ATTACHMENT SLOTS V CAN HOLD AN ITEM IN (2026-12-14), logged once per game start with "Detailed log" on.
-- Its answer (log 2026-12-14 18:43) chose the hand slots modules\held.lua uses.
--
-- TransactionSystem.AddItemToSlot only accepts a slot record (AttachmentSlots.<name>) that V's character record lists
-- in `attachmentSlots`, read when V spawns (VR port 0.3.0 mods\tweaks\vrport\Character.Player_Puppet_Base.yaml:3-5).
-- Each record's `entitySlotName` says which of V's entity slots, and so which bone, it hangs from (V's entity slots
-- and their bones: knowledge proposal immersive-healing.md, "V's item slots").
-- This logs both, so we know which right-hand slots (Consumable, PropRight, RightHand ...) a healing item could use
-- in left-handed mode without a hook of our own. Two lines per record list: the slots, then their entity slots.

local Log = require('modules/log')

local S = {}
local done = false

local function try(fn)
    local ok, v = pcall(fn)
    if ok then return v end
    return nil
end

local function idName(v)
    if type(v) ~= 'userdata' then return nil end
    local s = try(function() return TDBID.ToStringDEBUG(v) end)
    if s and s ~= '' and s ~= '<none>' then return s end
    return nil
end

local function cname(v)
    if v == nil then return '-' end
    local s = try(function() return NameToString(v) end)
    if s and s ~= '' then return s end
    return tostring(v)
end

local function report(record)
    local list = try(function() return TweakDB:GetFlat(record .. '.attachmentSlots') end)
    if type(list) ~= 'table' then
        Log.info('slots', '%s.attachmentSlots: not readable', record)
        return
    end
    local names, bound = {}, {}
    for _, id in ipairs(list) do
        local n = idName(id) or tostring(id)
        names[#names + 1] = (string.gsub(n, '^AttachmentSlots%.', ''))
        local e = try(function() return TweakDB:GetFlat(n .. '.entitySlotName') end)
        bound[#bound + 1] = names[#names] .. '->' .. cname(e)
    end
    Log.info('slots', '%s: %d attachment slots: %s', record, #names, table.concat(names, ', '))
    Log.info('slots', '%s: their entity slots: %s', record, table.concat(bound, ', '))
end

-- Once per game start: the base player record and the record of the V that just spawned (if it differs).
function S.report(player)
    if done then return end
    done = true
    report('Character.Player_Puppet_Base')
    local own = try(function() return idName(player:GetRecordID()) end)
    if own and own ~= 'Character.Player_Puppet_Base' then
        report(own)
    else
        Log.info('slots', 'this V\'s character record: %s', tostring(own))
    end
end

return S
