-- OPTION C (2026-12-06): the REAL healing item in the off hand, drawn with the arms. THE "SLOT" WAY.
--
-- r6\scripts\ImmersiveVRHealing\Hold.reds puts the equipped healing item itself into an attachment slot on the off hand
-- (the hand slot first; see "WHICH SLOT" below) with
-- the TransactionSystem's AddItemToSlot and ERenderingPlane.RPl_Weapon, as the VR port holds its grenades. Why: the
-- spawned copy (modules\item.lua, the "spawn" way) drew in the scene plane, so the hand showed through it.
-- It comes out again with RemoveItemFromSlot(false): back in the inventory, nothing spent.
--
-- Placing it in the palm: in VR nothing animates WeaponLeft into the grip, so the item's 'root' is set, every frame,
-- to where the heal animation holds it: the LeftHand slot's world transform with the pose's `item` place in it
-- (modules\poses.lua), expressed relative to the WeaponLeft slot it hangs on.
--
-- THIS IS AN EXPERIMENT: the log says what the game does to the item while it's held (it appears, it leaves the slot
-- because the game took it out, ...). The cases to test: holstering the gun, switching weapons, a grenade, a d-pad
-- heal, loading a save. Same interface as modules\item.lua, so gestures.lua can use either (ITEM_MODE).

local Log = require('modules/log')
local Poses = require('modules/poses')
local M = require('modules/item').math

local H = {}

local GIVE_UP = 2.0

local s = { kind = nil, slot = nil, slotName = nil, handSlot = nil, place = nil, present = false, waited = 0,
            item = nil, off = 0 }

local function forget()
    s.kind, s.slot, s.slotName, s.handSlot, s.place, s.present, s.waited, s.item = nil, nil, nil, nil, nil, false, 0, nil
    s.off = 0
end

local function call(player, method, arg)
    local ok, v = pcall(function() return player[method](player, arg) end)
    if ok then return v end
    return nil, v
end

-- The slot's world transform: position {x,y,z}, rotation {x,y,z,w}.
local function slotWorld(player, name)
    local slots = player:FindComponentByName(CName.new('ItemAttachmentSlots'))
    if not slots then return nil end
    local ok, done, wt = pcall(function() return slots:GetSlotTransform(CName.new(name)) end)
    if not ok or not done or not wt then return nil end
    local p = WorldPosition.ToVector4(wt.Position)
    local o = wt.Orientation
    return { p.x, p.y, p.z }, { o.i, o.j, o.k, o.r }
end

-- Put the held item where the pose holds it: root local (relative to the slot it hangs on) =
-- inverse(slot world) x (off hand world x place). The place is the left hand's; for the right hand it is mirrored
-- (Poses.placeFor).
local function place(player, obj)
    if not s.place then return end
    local wantPos, wantRot = M.worldPlace(player, s.handSlot, Poses.placeFor(s.off, s.place))
    local sp, sq = slotWorld(player, s.slotName)
    if not wantPos or not sp then
        Log.once('held-noslot', 'held', 'cannot place: a slot transform is not readable (%s / %s)', s.handSlot, s.slotName)
        return
    end
    local inv = { -sq[1], -sq[2], -sq[3], sq[4] }
    local lp = M.qrot(inv, { wantPos[1] - sp[1], wantPos[2] - sp[2], wantPos[3] - sp[3] })
    local lq = M.qmul(inv, wantRot)
    local r = obj:FindComponentByName(CName.new('root'))
    if not r then
        Log.once('held-noroot', 'held', 'cannot place: the held item has no "root" component')
        return
    end
    local ok, err = pcall(function()
        r:SetLocalTransform(Vector4.new(lp[1], lp[2], lp[3], 1), Quaternion.new(lq[1], lq[2], lq[3], lq[4]))
    end)
    if not ok then Log.once('held-setfail', 'held', 'SetLocalTransform FAILED: %s', tostring(err)) end
end

-- WHICH SLOT (2026-12-14). The slot only decides what the item hangs on and so what it moves with between our
-- updates: place() puts it in the off hand's palm every frame, measured from whichever slot it is.
--   1. The off hand's own HAND slot (LeftHand / RightHand: the hand bone itself). Registered on V (log 2026-12-14
--      18:43, "Character.Player_Puppet_Base: 90 attachment slots: ... RightHand, LeftHand ..."), never used by
--      anything the game equips, so no weapon is ever in the way, and it moves with the hand that holds the item.
--      Not yet seen: whether the game draws an item hung there like one in a weapon slot.
--   2. Fallbacks, in order, if the game refuses that: the off hand's own weapon slot; for the right hand,
--      Consumable (also registered on V, on the WeaponRight bone, never filled by the game); last, the OTHER hand's
--      weapon slot, which works but lags a frame behind the off hand when that other hand moves fast (left-handed
--      test 2026-12-14, fists out: "moves away a bit before it returns").
-- Why it matters: in the VR port's left-handed mode the off hand is the right one, and while V's fists are out the
-- game keeps its fists "weapon" in WeaponRight (the port leaves fists there on purpose: left_handed.rs:107). Fists
-- aren't pushed out: that changes the game's weapon state.
-- V's slots and their bones: knowledge proposal immersive-healing.md.
local SLOTS = {
    [0] = { 'LeftHand', 'WeaponLeft', 'WeaponRight' },
    [1] = { 'RightHand', 'WeaponRight', 'Consumable', 'WeaponLeft' },
}

-- Take the item out: put the equipped healing item into the first free slot that the game accepts. True when one did.
function H.show(player, kind, itemName, off)
    if not Poses[kind] then return end
    if s.kind then H.hide('replaced') end
    local slotName, slot, skipped = nil, nil, {}
    for _, name in ipairs(SLOTS[off] or SLOTS[0]) do
        local try = 'AttachmentSlots.' .. name
        local occupant = call(player, 'IVHItemInSlot', try)
        if occupant == nil then
            Log.once('held-noreds', 'held', 'Hold.reds not found (IVHItemInSlot): not compiled or not linked')
            return
        end
        if occupant ~= '' then
            skipped[#skipped + 1] = name .. ' holds ' .. occupant
        else
            local ok, err = call(player, 'IVHHoldItem', try)
            Log.info('held', 'AddItemToSlot(%s, %s) for the %s returned %s%s', itemName, try, kind, tostring(ok),
                err and (' (' .. tostring(err) .. ')') or '')
            if ok == true then
                slotName, slot = name, try
                break
            end
            skipped[#skipped + 1] = name .. ' refused'
        end
    end
    if not slot then
        Log.info('held', 'NOT taking out the %s: no slot took it (%s)', kind, table.concat(skipped, ', '))
        return
    end
    if #skipped > 0 then
        Log.info('held', 'the %s hangs on %s (skipped: %s)', kind, slotName, table.concat(skipped, ', '))
    end
    s.kind, s.slot, s.slotName, s.item, s.off = kind, slot, slotName, itemName, off
    s.handSlot = off == 0 and 'LeftHand' or 'RightHand'
    s.place, s.present, s.waited = Poses[kind].hold.item, false, 0
    return true
end

-- Put it away: back into the inventory.
function H.hide(why)
    if not s.kind then return end
    local player = Game.GetPlayer()
    local ok = player and call(player, 'IVHDropItem', s.slot)
    Log.info('held', 'the %s is put away (%s): RemoveItemFromSlot returned %s', s.kind, why or '-', tostring(ok))
    forget()
end

function H.setPlace(placeT) s.place = placeT end

function H.update(player, delta)
    if not s.kind then return end
    local obj = Game.GetTransactionSystem():GetItemInSlot(player, TweakDBID.new(s.slot))
    if not obj then
        if s.present then
            Log.info('held', 'THE %s LEFT THE SLOT while held: the game took it out (now in %s: "%s")', s.kind, s.slot,
                tostring(call(player, 'IVHItemInSlot', s.slot)))
            forget()
            return
        end
        s.waited = s.waited + (tonumber(delta) or 0)
        if s.waited > GIVE_UP then
            Log.info('held', 'GAVE UP: the %s never appeared in %s within %.0f s', s.kind, s.slot, GIVE_UP)
            forget()
        end
        return
    end
    if not s.present then
        s.present = true
        local name = '?'
        pcall(function() name = TDBID.ToStringDEBUG(obj:GetItemID().id) end)
        Log.info('held', 'the %s is in %s (%s), %.2f s after the request', s.kind, s.slotName, name, s.waited)
    end
    place(player, obj)
end

-- A new player (a save loaded): the slot went with the old player; forget without touching it.
function H.reset() forget() end

-- Whether the item is still held (gestures.lua can drop the "holding" phase when the game took it).
function H.holding() return s.kind ~= nil end

return H
