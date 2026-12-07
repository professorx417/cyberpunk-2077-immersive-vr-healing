-- The off hand's healing gestures. Detected and logged since pass 1 (2026-12-05); since step 1 (2026-12-06) a
-- successful trigger REALLY heals, through the game's own request (modules\heal.lua). Since step 2 the off-hand
-- trigger doesn't aim while an item is out or the pump is held (applyBlock, at the end). Since step 3 the item is
-- shown in the off hand while it's out (modules\held.lua), and since step 4 the hand takes the game's own grip for it,
-- "press" while the trigger is held (applyPose). Since step 5 each stage buzzes (modules\buzz.lua). Still not done:
-- no display (6).
--
-- The agreed design (memory note immersive-healing-research; RESEARCH.md "The design so far"). The stages are
-- GRAB -> PRIME -> ACTION (named 2026-12-06):
--   * The off hand grabs at the CENTER OF THE CHEST, the same for both hands and every belt.
--   * Inhaler (MaxDoc):     grab at chest = take it out -> bring to the mouth = prime -> trigger = action (heal).
--   * Injector (Bounce Back): grab at chest = take it out -> press and HOLD the trigger = prime (anywhere, the
--                           chest included) -> pull >= 20 cm away and push back into the chest = action (heal on
--                           contact); trigger let go before contact = cancel. (Changed by the user 2026-12-06:
--                           the pull away is needed for the jab, not for the prime.)
--   * Blood Pump:           grab at chest (held while the grip is held and the hand stays near the chest)
--                           -> trigger = prime and action at once (heal).
--   * Buzzes: grab (same for all three), prime (MaxDoc, Bounce Back), success (same for all three).
--   * Failure (no charges, or the game refuses) is signalled on the TRIGGER PULL, for all three.
--   * Grip let go while holding an item = it goes back. After a use it stays in the hand for another.
--   * Off hand already holding something = can't take an item.
--
-- Where things are measured (port 0.2.7; see modules\vrport.lua):
--   * Chest (run 4): Body.chestPoint(), a point below the head turned about a neck pivot, fitted from run 3's
--     calibration holds (see modules\body.lua). Runs 1-3 used VRBodyBonePos(2), the avatar's Spine3, which
--     doesn't follow the real chest. That distance is still logged as "chestBone". Model space measured 1:1
--     with metres, so the thresholds are metres.
--   * Mouth: the port's own eating rule (reach.rs:451-452, 1208): the palm in world space within 0.17 m of
--     the view position lowered by 0.09 m.
--
-- Every number below is a first guess to be tuned from this pass's log.

local Log = require('modules/log')
local VRPort = require('modules/vrport')
local HealData = require('modules/heal_data')
local Body = require('modules/body')
local Skeleton = require('modules/skeleton')
local Heal = require('modules/heal')
-- How the item is shown in the hand: 'slot' = the real item put in the hand slot, drawn with the arms (option C,
-- modules\held.lua, 2026-12-06); 'spawn' = a spawned copy attached to the hand (modules\item.lua; the hand showed
-- through it). Both have the same functions.
local ITEM_MODE = 'slot'
local Item = ITEM_MODE == 'slot' and require('modules/held') or require('modules/item')
local Hand = require('modules/hand')
local Buzz = require('modules/buzz')
local Settings = require('modules/settings')

local G = {}

-- Run 4: from the new chest point. Run 3's chest holds all fell within 0.03-0.10 m of it (the gun hold the
-- farthest, 0.10); the nearest mouth hold (looking down) was 0.14 m away. So 0.12 takes every chest hold and
-- none of the mouth ones. (Runs 2-3: 0.30 from the avatar's chest bone, which never fit.)
-- CHEST_GRAB, MOUTH_NEAR and AWAY are the defaults; since 2026-12-06 they come from the Mod Settings menu
-- (modules\settings.lua: chestReach, mouthReach, pullAway), copied in at the start of every step().
local CHEST_GRAB = 0.12      -- m, palm to the chest point, to grab (take out an item / take hold of the pump)
local PUMP_LET_GO = 0.05     -- m beyond CHEST_GRAB before a grabbed Blood Pump lets go
local MOUTH_BELOW = 0.09     -- m below the view position (the port's eating rule)
local MOUTH_NEAR = 0.17      -- m (the port's eating rule): the inhaler is primed this near the mouth
local MOUTH_LEAVE = 0.03     -- m beyond MOUTH_NEAR before the inhaler counts as away from the mouth again
local AWAY = 0.20            -- m further from the chest than where the injector was taken out
local CONTACT = 0.05         -- m: back within this of the take-out distance = touching the chest
local TRIGGER_ON, TRIGGER_OFF = 0.6, 0.4
local TRACK_EVERY = 0.5      -- s between distance lines while something is held or primed
local SCALE_EVERY = 1.0      -- s between model-scale measurements
local HOLD_FOR = 1.5         -- s: a grip held this long, with the hand still, logs a CALIBRATION HOLD
local HOLD_STILL = 0.04      -- m the palm may drift during that hold
local BONES_EVERY = 30       -- s between lines of where the body points sit relative to the head

local s = {
    t = 0, grip = false, trigger = false,
    phase = 'idle',          -- idle | holding (an item is out) | pump (the Blood Pump is grabbed)
    kind = nil,              -- inhaler | injector | pump | none
    base = nil,              -- chest distance (m) when taken out
    away = false,            -- injector: pulled far enough from the chest
    primed = false,          -- inhaler: at the mouth; injector: trigger held while away
    off = 0,                 -- the off hand: 0 left, 1 right
    nextTrack = 0, scale = nil, nextScale = 0,
    leftHanded = nil,
    holdT = nil, holdAt = nil, holdLogged = false, holdCount = 0,   -- the calibration hold
    nextBones = 0,
}

local function sub(a, b) return { a[1] - b[1], a[2] - b[2], a[3] - b[3] } end
local function len(a) return math.sqrt(a[1] * a[1] + a[2] * a[2] + a[3] * a[3]) end

-- How many model units one world metre is, measured at the player (VRWorldToModel of two points 1 m apart).
local function measureScale(player)
    local p = player:GetWorldPosition()
    local a = VRPort.point(VRPort.VRWorldToModel(Vector4.new(p.x, p.y, p.z, 1)))
    local b = VRPort.point(VRPort.VRWorldToModel(Vector4.new(p.x + 1, p.y, p.z, 1)))
    if not a or not b then return nil end
    local d = len(sub(b, a))
    if d < 1e-4 then return nil end
    return d
end

local function kindOf(item)
    if not item then return 'none' end
    if item.bloodPump then return 'pump' end
    local name, typ = item.name or '', tostring(item.itemType or '')
    if typ:find('Con_Inhaler') or name:find('FirstAidWhiff') then return 'inhaler' end
    if typ:find('Con_Injector') or name:find('BonesMcCoy') then return 'injector' end
    if name == 'none' then return 'none' end
    return 'unknown(' .. name .. ')'
end

local function slotItem(player, slot)
    local ok, v = pcall(function()
        local item = Game.GetTransactionSystem():GetItemInSlot(player, TweakDBID.new(slot))
        if not item then return 'empty' end
        return TDBID.ToStringDEBUG(item:GetItemID().id)
    end)
    return ok and v or 'unreadable'
end

local function offBusy(player, off)
    local ok, holds = pcall(VRPort.VRHandHolds, off)
    return ok and holds == true, ok and '' or 'VRHandHolds failed'
end

-- Why a trigger pull would fail (no charges, the game refusing), or nil when it would heal. Checks only.
local function refusal(player)
    return HealData.refuseReason(player)
end

-- Step 1 (2026-12-06): the action, the trigger pull (or injector jab) that heals. Fails with the reason, or REALLY
-- heals through the game's own heal action (modules\heal.lua, Heal.reds). Step 5: buzzes success or failure.
local function useHeal(player, what)
    local reason = refusal(player)
    if reason then
        Buzz.play('failure', s.off)
        return 'FAIL: ' .. reason
    end
    if Heal.heal(player, what) then
        Buzz.play('success', s.off)
        return 'HEALING'
    end
    Buzz.play('failure', s.off)
    return 'HEAL REQUEST FAILED (see the heal line)'
end

local function distances(player, off)
    local out = {}
    local palmM = VRPort.point(VRPort.VRPalmModelPos(off))
    -- Run 4: the chest is the head-based chest point (body.lua). The avatar's chest bone is kept for comparison
    -- (logged as "chestBone"). Model space is 1:1 with metres (runs 1-3).
    out.chest = Body.chestDistance(off)
    local chestM = VRPort.point(VRPort.VRBodyBonePos(2))
    if palmM and chestM then
        out.chestModel = len(sub(palmM, chestM))
    end
    local palmW = VRPort.point(VRPort.VRPalmWorldPos(off))
    local view = VRPort.point(VRPort.VRViewWorldPos())
    if palmW and view then
        out.mouth = len(sub(palmW, { view[1], view[2], view[3] - MOUTH_BELOW }))
    end
    out.palmOk, out.chestOk, out.viewOk = palmM ~= nil, out.chest ~= nil, view ~= nil
    return out
end

local function d(x) return Log.n(x) end

local function track(dist, trig)
    Log.info('gestures', 'track: phase=%s kind=%s chest=%s m (chestBone %s) mouth=%s m trigger=%.2f away=%s primed=%s',
        s.phase, tostring(s.kind), d(dist.chest), d(dist.chestModel), d(dist.mouth), trig, tostring(s.away), tostring(s.primed))
end

local function step(player, delta)
    s.t = s.t + (tonumber(delta) or 0)
    local cfg = Settings.get()
    CHEST_GRAB, MOUTH_NEAR, AWAY = cfg.chestReach, cfg.mouthReach, cfg.pullAway

    local lefty = VRPort.leftHanded()
    if lefty ~= s.leftHanded then
        s.leftHanded = lefty
        Log.info('gestures', 'off hand is the %s hand (left-handed mode %s)', lefty and 'RIGHT' or 'LEFT', tostring(lefty))
    end
    local off = lefty and 1 or 0
    s.off = off
    local gripSlot = off == 0 and VRPort.SLOT_LEFT_GRIP or VRPort.SLOT_RIGHT_GRIP
    local trigSlot = off == 0 and VRPort.SLOT_LEFT_TRIGGER or VRPort.SLOT_RIGHT_TRIGGER

    if s.t >= s.nextScale then
        s.nextScale = s.t + SCALE_EVERY
        local scale = measureScale(player)
        if scale and (not s.scale or math.abs(scale - s.scale) > 0.01) then
            Log.info('gestures', 'model units per world metre: %.4f', scale)
        end
        s.scale = scale or s.scale
    end

    local grip = VRPort.slot(gripSlot) > 0.5
    local trigValue = VRPort.slot(trigSlot)
    local trig = s.trigger
    if trigValue >= TRIGGER_ON then trig = true elseif trigValue <= TRIGGER_OFF then trig = false end
    local gripDown, gripUp = grip and not s.grip, s.grip and not grip
    local trigDown, trigUp = trig and not s.trigger, s.trigger and not trig
    s.grip, s.trigger = grip, trig

    local now = HealData.snapshot()
    local item = now and now.item or nil
    local kind = kindOf(item)

    -- The research logging below (runs 2-3) only with "Detailed log" on (Mod Settings > Troubleshooting).
    if cfg.detailedLog then
    -- Run 3: is the whole-skeleton capture on, and does its index follow the rig order (once per player).
    Skeleton.check()

    -- Run 2: where the port's body points sit relative to the head, now and then.
    if s.t >= s.nextBones then
        s.nextBones = s.t + BONES_EVERY
        Log.info('body', '%s', Body.bonesLine())
    end

    -- Run 2: EVERY off-hand grip and trigger edge, whatever the phase, with the hand's full position.
    if gripDown or gripUp or trigDown or trigUp then
        local what = gripDown and 'GRIP DOWN' or gripUp and 'GRIP UP' or trigDown and 'TRIGGER DOWN' or 'TRIGGER UP'
        Log.info('body', '%s (phase %s, trigger %.2f): %s', what, s.phase, trigValue, Body.describe(off))
        if gripDown or trigDown then
            Log.info('skeleton', '%s %s', what, Skeleton.nearest(off, 8))
        end
    end

    -- Run 2: THE CALIBRATION HOLD. Grip held HOLD_FOR seconds with the hand still -> one labelled line. The
    -- tester holds the off hand flat on the chest's center, then at the mouth, and says the order afterwards.
    local palmNow = VRPort.point(VRPort.VRPalmModelPos(off))
    if grip and palmNow then
        if gripDown or not s.holdAt or len(sub(palmNow, s.holdAt)) > HOLD_STILL then
            s.holdT, s.holdAt, s.holdLogged = s.t, palmNow, false
        elseif not s.holdLogged and s.t - s.holdT >= HOLD_FOR then
            s.holdLogged = true
            s.holdCount = s.holdCount + 1
            Log.info('body', 'CALIBRATION HOLD #%d (grip %.1f s, still): %s', s.holdCount, s.t - s.holdT, Body.describe(off))
            Skeleton.logAll('HOLD #' .. s.holdCount, off)
        end
    else
        s.holdT, s.holdAt, s.holdLogged = nil, nil, false
    end
    end   -- detailedLog

    -- Only measure when something can happen: a grip edge, a trigger edge, or something held / grabbed.
    if not (gripDown or gripUp or trigDown or trigUp or s.phase ~= 'idle') then return end
    local dist = distances(player, off)
    if not dist.palmOk or not dist.chestOk or not dist.viewOk then
        Log.once('points-' .. tostring(dist.palmOk) .. tostring(dist.chestOk) .. tostring(dist.viewOk), 'gestures',
            'a point is not valid: palm=%s chest=%s view=%s', tostring(dist.palmOk), tostring(dist.chestOk), tostring(dist.viewOk))
    end
    local chest = dist.chest

    if gripDown then
        local busy = offBusy(player, off)
        Log.info('gestures', 'GRIP DOWN: chest=%s m (chestBone %s) mouth=%s m equipped=%s kind=%s portHolds=%s WeaponLeft=%s WeaponRight=%s',
            d(chest), d(dist.chestModel), d(dist.mouth), item and item.name or '-', kind, tostring(busy),
            slotItem(player, 'AttachmentSlots.WeaponLeft'), slotItem(player, 'AttachmentSlots.WeaponRight'))
        if s.phase == 'idle' and chest and chest <= CHEST_GRAB then
            if busy then
                -- No buzz here, on purpose (user, 2026-12-06): a grab with the off hand full stays silent.
                Log.info('gestures', '-> at the chest, but the off hand is busy: nothing taken')
            elseif kind == 'pump' then
                s.phase, s.kind = 'pump', kind
                Log.info('gestures', '-> BLOOD PUMP GRABBED; waiting for the trigger or the hand moving away')
                Buzz.play('grab', off)
            elseif kind == 'inhaler' or kind == 'injector' then
                s.phase, s.kind, s.base, s.away, s.primed = 'holding', kind, chest, false, false
                Log.info('gestures', '-> GRAB: TAKE OUT %s (charges=%s); taken at chest=%s m',
                    kind, now and tostring(now.charges) or '?', d(chest))
                -- The grab buzz only when the item really came out (the slot was free, the game accepted it).
                if Item.show(player, kind, item and item.name or '', off) then
                    Buzz.play('grab', off)
                else
                    Log.info('gestures', '-> the %s did not come out: no grab buzz', kind)
                end
            else
                Log.info('gestures', '-> at the chest, but no healing item to take (kind=%s)', kind)
            end
        end
    end

    if s.phase == 'holding' and gripUp then
        Log.info('gestures', 'GRIP UP: %s goes back (chest=%s m)', s.kind, d(chest))
        Item.hide('grip let go')
        s.phase, s.kind, s.base, s.away, s.primed = 'idle', nil, nil, false, false
    end

    -- The inhaler is PRIMED while it's at the mouth (buzz on arriving); the trigger heals only then. Leaving needs
    -- MOUTH_LEAVE more, so a hand on the edge doesn't buzz over and over.
    if s.phase == 'holding' and s.kind == 'inhaler' and dist.mouth then
        if not s.primed and dist.mouth <= MOUTH_NEAR then
            s.primed = true
            Log.info('gestures', 'INHALER PRIMED at the mouth (%s m)', d(dist.mouth))
            Buzz.play('prime', off)
        elseif s.primed and dist.mouth > MOUTH_NEAR + MOUTH_LEAVE then
            s.primed = false
            Log.info('gestures', 'inhaler away from the mouth (%s m)', d(dist.mouth))
        end
    end

    if s.phase == 'holding' and s.kind == 'inhaler' and trigDown then
        if s.primed then
            Log.info('gestures', 'INHALER TRIGGER at the mouth (%s m): %s', d(dist.mouth), useHeal(player, 'inhaler'))
        else
            -- Away from the mouth the trigger is a CHECK (user, 2026-12-06): the prime tap when a heal would work,
            -- the failure taps when it wouldn't, as the Bounce Back's trigger. Heals nothing.
            local reason = refusal(player)
            if reason then
                Log.info('gestures', 'inhaler trigger away from the mouth (%s m): CHECK: FAIL: %s', d(dist.mouth), reason)
                Buzz.play('failure', off)
            else
                Log.info('gestures', 'inhaler trigger away from the mouth (%s m): CHECK: ready', d(dist.mouth))
                Buzz.play('prime', off)
            end
        end
    end

    -- The injector (rule changed by the user, 2026-12-06): the trigger PRIMES it anywhere, right at the chest
    -- included. The HEAL needs it pulled AWAY (AWAY beyond where it was taken out) and brought back into the chest
    -- while primed. Coming back to the chest unprimed uses the pull up, so priming there can't heal on the spot.
    -- (Before: the trigger only primed after a pull away, so a quick re-prime after a heal often did nothing.)
    if s.phase == 'holding' and s.kind == 'injector' and chest and s.base then
        local touching = chest <= math.max(s.base + CONTACT, CHEST_GRAB)
        if not s.away and chest >= s.base + AWAY then
            s.away = true
            Log.info('gestures', 'injector PULLED AWAY: chest=%s m (taken at %s)', d(chest), d(s.base))
        end
        if trigDown then
            -- The trigger pull is the injector's prime, so a failure is felt here, not at the jab.
            local reason = refusal(player)
            if reason then
                Log.info('gestures', 'INJECTOR TRIGGER: FAIL: %s', reason)
                Buzz.play('failure', off)
            else
                s.primed = true
                Log.info('gestures', 'INJECTOR PRIMED (trigger held, chest=%s m, pulled away %s); %s', d(chest),
                    tostring(s.away), s.away and 'push it into the chest' or 'pull away, then push it into the chest')
                Buzz.play('prime', off)
            end
        end
        if s.primed and trigUp then
            s.primed = false
            Log.info('gestures', 'INJECTOR CANCELLED: trigger let go before the jab (chest=%s m)', d(chest))
        end
        if touching and s.away then
            if s.primed then
                Log.info('gestures', 'INJECTOR JAB at the chest (chest=%s m): %s', d(chest), useHeal(player, 'injector'))
                s.primed = false
            else
                Log.info('gestures', 'injector back at the chest unprimed (chest=%s m): pull away again to jab', d(chest))
            end
            s.away = false
        end
    end

    -- The Blood Pump is held like the items (user, 2026-12-06): letting go of the grip lets go of it, and so does
    -- moving the hand away. (Before, it stayed grabbed after the grip was let go, so a new squeeze at the chest found
    -- it still grabbed and gave no grab tick.)
    if s.phase == 'pump' and gripUp then
        Log.info('gestures', 'BLOOD PUMP LET GO: grip let go (chest=%s m)', d(chest))
        s.phase, s.kind = 'idle', nil
    end

    if s.phase == 'pump' then
        if chest and chest > CHEST_GRAB + PUMP_LET_GO then
            Log.info('gestures', 'BLOOD PUMP LET GO: hand moved away (chest=%s m)', d(chest))
            s.phase, s.kind = 'idle', nil
        elseif trigDown then
            Log.info('gestures', 'BLOOD PUMP TRIGGER: %s', useHeal(player, 'blood pump'))
        end
    end

    if cfg.detailedLog and s.phase ~= 'idle' and s.t >= s.nextTrack then
        s.nextTrack = s.t + TRACK_EVERY
        track(dist, trigValue)
    end
end

-- STEP 2 (2026-12-06): THE OFF-HAND TRIGGER DOESN'T AIM while a healing item is out or the Blood Pump is grabbed.
-- The port's SetVRLeftTriggerBlock(1) zeroes the game's left trigger for 300 ms (port 0.2.7 provider.rs:977-983,
-- xinput.rs:756-758), so it is called every frame of the hold. The port swaps the triggers along with the hands, so
-- the off hand's trigger is the game's left trigger in left-handed mode too (xinput.rs:471-472). It also blocks
-- melee blocking with that trigger while a heal is out, which is wanted.
-- Our own reading of the trigger is the physical controller's (shared slots 154 / 160, set before the block,
-- xinput.rs:874, 890), so the gestures still see every pull.
-- Never written 0: the belt grenade and the shotgun reload use the same block, so ours just runs out 300 ms after
-- the item goes back or the pump is let go.
local blocking = false

local function applyBlock()
    local want = s.phase ~= 'idle'
    if want then
        local ok = pcall(VRPort.SetVRLeftTriggerBlock, 1)
        if not blocking then
            Log.info('gestures', 'AIM TRIGGER BLOCKED (%s %s)%s', s.phase, tostring(s.kind), ok and '' or ': SetVRLeftTriggerBlock FAILED')
        end
    elseif blocking then
        Log.info('gestures', 'aim trigger released (runs out in 0.3 s)')
    end
    blocking = want
end

-- STEP 4 (2026-12-06): while an item is out, the off hand takes the game's own grip for it (modules\hand.lua,
-- modules\poses.lua): "hold", or "press" while the off-hand trigger is held. The item sits where that pose holds it.
local function applyPose()
    if s.phase == 'holding' and (s.kind == 'inhaler' or s.kind == 'injector') then
        local off = s.leftHanded and 1 or 0
        local pose = Hand.apply(s.kind, s.trigger and 'press' or 'hold', off)
        if pose then Item.setPlace(pose.item) end
    else
        Hand.release()
    end
end

function G.update(player, delta)
    step(player, delta)
    applyBlock()
    applyPose()
    Item.update(player, delta)
    Buzz.update(delta)
end

-- The off hand (0 left, 1 right) while a heal is out or the Blood Pump is grabbed, else nil (modules\panel.lua).
function G.panelHand()
    if s.phase == 'idle' then return nil end
    return s.off
end

-- Where the heal is, for the panel's hint: kind (inhaler / injector / pump), primed, pulled away. nil when idle.
function G.stage()
    if s.phase == 'idle' then return nil end
    return { kind = s.kind, primed = s.primed, away = s.away }
end

-- A new player (a save loaded): nothing is out or grabbed, so nothing stays blocked.
function G.reset()
    s.phase, s.kind, s.base, s.away, s.primed = 'idle', nil, nil, false, false
    s.grip, s.trigger = false, false
    blocking = false
    Item.reset()
    Hand.reset()
    Buzz.reset()
end

return G
