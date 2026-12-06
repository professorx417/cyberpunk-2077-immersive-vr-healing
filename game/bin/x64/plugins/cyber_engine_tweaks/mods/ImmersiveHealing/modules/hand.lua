-- The off hand's finger pose while a healing item is out (step 4, 2026-12-06): "hold", or "press" while the off-hand
-- trigger is held. Poses from modules\poses.lua. Applied the way Samurai Tablet's grip does it (its grip.lua): every
-- frame VRReloadFingerSet for each bone, VRReloadFingerBlend(hand, 1), VRReloadFingerApply(hand, 1); released with
-- VRReloadFingerApply(hand, 0) and VRReloadFingerClear(hand). Hand 0 = left, 1 = right (port 0.2.7 pose_rig.rs:581-630).
-- The bone names are the left hand's, so only the left hand is posed (a left-handed off hand would need a mirror).

local Log = require('modules/log')
local VRPort = require('modules/vrport')
local Poses = require('modules/poses')

local H = {}

local s = { active = false, hand = nil, kind = nil, which = nil, warned = false }

-- Pose the hand: kind = 'inhaler' | 'injector', which = 'hold' | 'press'. Returns the pose (for the item's place).
function H.apply(kind, which, off)
    local set = Poses[kind]
    local pose = set and set[which]
    if not pose then return nil end
    if off ~= 0 then
        if not s.warned then
            s.warned = true
            Log.info('hand', 'finger poses are left-hand only: a left-handed off hand is not posed')
        end
        return pose
    end
    if not s.active or s.kind ~= kind or s.which ~= which then
        pcall(VRPort.VRReloadFingerClear, 0)
    end
    local matched = 0
    for _, p in ipairs(pose.fingers) do
        local ok, slot = pcall(VRPort.VRReloadFingerSet, 0, p[1], p[2], p[3], p[4], p[5])
        if ok and type(slot) == 'number' and slot >= 0 then matched = matched + 1 end
    end
    if matched == 0 then
        Log.once('pose-none', 'hand', 'NO finger bone matched (VRReloadFingerSet): hand not posed')
        return pose
    end
    pcall(VRPort.VRReloadFingerBlend, 0, 1)
    pcall(VRPort.VRReloadFingerApply, 0, 1)
    if not s.active or s.kind ~= kind or s.which ~= which then
        Log.info('hand', 'pose %s %s (%d of %d bones matched)', kind, which, matched, #pose.fingers)
    end
    s.active, s.hand, s.kind, s.which = true, 0, kind, which
    return pose
end

function H.release()
    if not s.active then return end
    pcall(VRPort.VRReloadFingerApply, s.hand or 0, 0)
    pcall(VRPort.VRReloadFingerClear, s.hand or 0)
    Log.info('hand', 'pose released')
    s.active, s.hand, s.kind, s.which = false, nil, nil, nil
end

function H.reset()
    if s.active then H.release() end
    s.warned = false
end

return H
