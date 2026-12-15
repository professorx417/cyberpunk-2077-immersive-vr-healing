-- STEP 3 (2026-12-06): the healing item in the off hand while it's out. THE "SPAWN" WAY: a spawned copy of the item.
-- Since 2026-12-06 the default is the "slot" way (modules\held.lua: the real item put in the hand slot, drawn with
-- the arms); this file is kept as the fallback (gestures.lua ITEM_MODE) and shares its placement maths (I.math).
--
-- What is shown: the game's own item entities, with the equipped item's own look:
--   inhaler (MaxDoc)       base\gameplay\items\consumables\inhalers\base_inhaler_item.ent
--   injector (Bounce Back) base\gameplay\items\consumables\injectors\base_injector_item.ent
-- The look is the item record's appearance name (Item_Record.AppearanceName). When that can't be read, MaxDoc
-- falls back to "medical_2" (the q003 "health" inhaler mesh) and Bounce Back to "injector___6" (the syringe's
-- "bounce_back" material), read from base_inhaler_item.app / base_injector_item.app with the WolvenKit CLI
-- (RESEARCH.md, "Models and animations"). The Blood Pump shows nothing: it is an implant.
--
-- How it is held: spawned with CET's exEntitySpawner exactly where it belongs (the LeftHand slot's world transform
-- with the hold pose's `item` place in it), then attached with the port's VRAttachToSlot to the player's
-- ItemAttachmentSlots, slot LeftHand (the hand bone, which follows the VR wrist; Samurai Tablet does the same). The
-- attach keeps it where it is, and its 'root' component is then set to the place again, which also corrects the
-- hand's movement during the spawn frames. The place is where the game's own heal animation holds it: WeaponLeft
-- relative to LeftHand (modules\poses.lua). It follows the pose (hold / press).
-- Collision: each look is one entPhysicalMeshComponent, a mesh with its own collision shape (unlike Samurai Tablet's
-- tablet). Whether that stays active while attached is not checked yet.
--   Step 3's first test (2026-12-06) attached to WeaponLeft with no offset, as the port's food does (reach.rs:455,
--   1197): the item sat at the wrist, inside the hand. In VR nothing animates WeaponLeft into the grip, so it stays
--   near the wrist; the animation's transform is what puts the item in the palm.
-- A left-handed off hand uses RightHand with the same (unmirrored) place: not right yet.
--
-- Spawning takes a few frames: update() attaches once the entity exists, and gives up after GIVE_UP seconds.

local Log = require('modules/log')
local VRPort = require('modules/vrport')
local Poses = require('modules/poses')

local I = {}

local ENTITY = {
    inhaler = [[base\gameplay\items\consumables\inhalers\base_inhaler_item.ent]],
    injector = [[base\gameplay\items\consumables\injectors\base_injector_item.ent]],
}
local FALLBACK_LOOK = { inhaler = 'medical_2', injector = 'injector___6' }
local GIVE_UP = 3.0

local s = { id = nil, kind = nil, attached = false, waited = 0, slot = nil, place = nil, placed = nil }

local function forget()
    s.id, s.kind, s.attached, s.waited, s.slot, s.place, s.placed = nil, nil, false, 0, nil, nil, nil
end

-- The entity's root component, the one an attachment moves. The game's item entities name it "root"
-- (base_inhaler_item.ent / base_injector_item.ent: an entPlaceholderComponent named 'root'; the look's
-- entPhysicalMeshComponent hangs under the entity). Step 4's first test looked only for the NAME
-- "entPlaceholderComponent", which is what Samurai Tablet's own tablet calls it, so nothing was found and the item
-- was never placed (log 2026-12-06 01:57:44 "no single root component found").
local function root(e)
    local found = e:FindComponentByName(CName.new('root'))
    if found then return found end
    found = e:FindComponentByName(CName.new('entPlaceholderComponent'))
    if found then return found end
    local ok, comps = pcall(function() return Game.VREntityComponents(e) end)
    for _, c in ipairs(ok and comps or {}) do
        if c:IsA(CName.new('entIPlacedComponent')) and c.parentTransform == nil then
            if found then return nil end
            found = c
        end
    end
    return found
end

-- Put the attached item where the pose holds it (local to the hand slot).
local function applyPlace(e)
    if not s.place or s.placed == s.place then return end
    local r = root(e)
    if not r then
        Log.once('no-root', 'item', 'cannot place the item: no single root component found')
        return
    end
    local p, q = s.place.pos, s.place.rot
    local ok, err = pcall(function() r:SetLocalTransform(Vector4.new(p[1], p[2], p[3], 1), Quaternion.new(q[1], q[2], q[3], q[4])) end)
    if ok then
        s.placed = s.place
    else
        Log.once('place-failed', 'item', 'SetLocalTransform FAILED: %s', tostring(err))
    end
end

-- Where the item sits, from the current pose (modules\poses.lua `item`).
function I.setPlace(place)
    s.place = place
    if s.attached and s.id then
        local e = Game.FindEntityByID(s.id)
        if e then applyPlace(e) end
    end
end

local function lookOf(itemName, kind)
    local ok, look = pcall(function()
        local rec = TweakDB:GetRecord(itemName)
        return NameToString(rec:AppearanceName())
    end)
    if ok and look and look ~= '' and look ~= 'None' then return look, 'item record' end
    return FALLBACK_LOOK[kind], 'fallback'
end

-- Quaternions as CET gives them (i, j, k, r) and as poses.lua stores them ({ x, y, z, w }).
local function qmul(a, b)   -- a * b, both { x, y, z, w }
    return {
        a[4] * b[1] + a[1] * b[4] + a[2] * b[3] - a[3] * b[2],
        a[4] * b[2] - a[1] * b[3] + a[2] * b[4] + a[3] * b[1],
        a[4] * b[3] + a[1] * b[2] - a[2] * b[1] + a[3] * b[4],
        a[4] * b[4] - a[1] * b[1] - a[2] * b[2] - a[3] * b[3],
    }
end
local function qrot(q, v)   -- rotate v by q
    local u = { q[1], q[2], q[3] }
    local function cross(a, b) return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] } end
    local t = cross(u, v); t = { 2 * t[1], 2 * t[2], 2 * t[3] }
    local c = cross(u, t)
    return { v[1] + q[4] * t[1] + c[1], v[2] + q[4] * t[2] + c[2], v[3] + q[4] * t[3] + c[3] }
end

-- Where the item belongs in the world right now: the hand slot's world transform, then the pose's place in it.
-- THIS IS WHERE IT IS SPAWNED, because the port's attach keeps an entity "where it is now" (port 0.2.7
-- entity_attach.rs:110-112). Step 3/4 spawned it at the palm with no rotation, and it froze there: at the wrist,
-- turned wrong (gallery 2026-12-06 01:58-02:00).
local function worldPlace(player, slot, place)
    local slots = player:FindComponentByName(CName.new('ItemAttachmentSlots'))
    if not slots then return nil end
    local ok, done, wt = pcall(function() return slots:GetSlotTransform(CName.new(slot)) end)
    if not ok or not done or not wt then return nil end
    local sp = WorldPosition.ToVector4(wt.Position)
    local so = wt.Orientation
    local sq = { so.i, so.j, so.k, so.r }
    local off = qrot(sq, place.pos)
    return { sp.x + off[1], sp.y + off[2], sp.z + off[3] }, qmul(sq, place.rot)
end

-- Take the item out: spawn it where the hold pose holds it (attached in update()).
function I.show(player, kind, itemName, off)
    if not ENTITY[kind] then return end
    if s.id then I.hide('replaced') end
    if not exEntitySpawner then
        Log.once('no-spawner', 'item', 'CANNOT SHOW the item: CET exEntitySpawner not available')
        return
    end
    local slot = off == 0 and 'LeftHand' or 'RightHand'
    local place = Poses[kind].hold.item
    local pos, rot = worldPlace(player, slot, place)
    if not pos then
        Log.info('item', 'cannot show the %s yet: the %s slot transform is not readable', kind, slot)
        return
    end
    local look, from = lookOf(itemName, kind)
    local t = WorldTransform.new()
    t:SetPosition(Vector4.new(pos[1], pos[2], pos[3], 1))
    t:SetOrientation(Quaternion.new(rot[1], rot[2], rot[3], rot[4]))
    local ok, id = pcall(exEntitySpawner.Spawn, ENTITY[kind], t, look)
    if not ok or not id then
        Log.info('item', 'SPAWN FAILED for the %s (%s): %s', kind, ENTITY[kind], tostring(id))
        return
    end
    s.id, s.kind, s.attached, s.waited = id, kind, false, 0
    s.slot, s.place, s.placed = slot, place, nil
    Log.info('item', 'spawning the %s at its hold place on %s: look "%s" (from the %s)', kind, slot, look, from)
    return true
end

-- Put the item away: detach and despawn.
function I.hide(why)
    if not s.id then return end
    local e = Game.FindEntityByID(s.id)
    if e then
        if s.attached then pcall(VRPort.VRDetachFromSlot, e) end
        pcall(exEntitySpawner.Despawn, e)
    end
    Log.info('item', 'the %s is put away (%s)', tostring(s.kind), why or '-')
    forget()
end

function I.update(player, delta)
    if not s.id or s.attached then return end
    s.waited = s.waited + (tonumber(delta) or 0)
    local e = Game.FindEntityByID(s.id)
    if not e then
        if s.waited > GIVE_UP then
            Log.info('item', 'GAVE UP: the %s did not appear within %.0f s', tostring(s.kind), GIVE_UP)
            forget()
        end
        return
    end
    local slots = player:FindComponentByName(CName.new('ItemAttachmentSlots'))
    local ok, attached = pcall(VRPort.VRAttachToSlot, e, slots, CName.new(s.slot))
    if ok and attached then
        s.attached = true
        s.placed = nil
        applyPlace(e)
        Log.info('item', 'the %s is in the hand (%s, placed %s), %.2f s after spawning', s.kind, s.slot,
            tostring(s.placed ~= nil), s.waited)
    elseif s.waited > GIVE_UP then
        Log.info('item', 'GAVE UP: could not attach the %s to %s (%s)', tostring(s.kind), s.slot, tostring(attached))
        pcall(exEntitySpawner.Despawn, e)
        forget()
    end
end

-- A new player (a save loaded): the old item went with the old world; forget it without touching it.
function I.reset() forget() end

-- Shared with modules\held.lua.
I.math = { qmul = qmul, qrot = qrot, worldPlace = worldPlace }

return I
