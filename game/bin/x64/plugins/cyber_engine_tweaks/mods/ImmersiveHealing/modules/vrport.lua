-- The Cyberpunk VR Port's functions this mod uses, in one place (the Samurai Tablet way: each is read from
-- Game on first use, because the port registers them after CET has loaded the mods).
--
-- Checked against the port's 0.2.7 source (C:\Modding\cp2077\reference\cyberpunk-vr-port at 6347b275):
--   rust\crates\cvr-ffi\src\natives.rs          the table of natives and their parameters
--   rust\crates\cvr-rig\src\vrik\hand_body.rs   VRPalmModelPos(right): model-space palm, W = valid;
--                                                VRBodyBonePos(slot): 0 hips, 1 spine, 2 chest, 3 neck,
--                                                4 head (W = 1 when known); VRViewWorldPos: W = valid
--   rust\crates\cvr-rig\src\vrik\reach.rs       VRHandHolds(side): the port holds something in that hand
--   rust\crates\cvr-rig\src\vrik\xinput.rs      the shared slots below (the PHYSICAL controllers; not
--                                                swapped for left-handed mode)
--
-- Hand numbers: VRPalm*(right) takes 1 = right, 0 = left. VRHandHolds(side) takes 0 = left, 1 = right.

local P = {}

-- Shared slots (xinput.rs:107-113, 873-891).
P.SLOT_LEFT_GRIP = 155       -- 1/0; 0 on a ladder or while the monowire owns the grip
P.SLOT_RIGHT_GRIP = 49       -- 1/0; same
P.SLOT_LEFT_TRIGGER = 154    -- analog 0..1
P.SLOT_RIGHT_TRIGGER = 160   -- analog 0..1

local NAMES = {
    'GetVRSharedSlot',
    'VRLeftHanded',
    'VRPalmModelPos', 'VRPalmWorldPos',
    'VRBodyBonePos',
    'VRBoneSnapCount', 'VRBoneModelPos', 'SetVRDiagCapture',
    'SetVRLeftTriggerBlock',
    'VRAttachToSlot', 'VRDetachFromSlot',
    'VRReloadFingerSet', 'VRReloadFingerBlend', 'VRReloadFingerApply', 'VRReloadFingerClear',
    'VRViewWorldPos', 'VRViewWorldRot',
    'VRWorldToModel',
    'VRHandHolds',
    'VRHolsterNear',
    'VRHapticEvent',       -- (kind, hands): one of the port's fixed buzzes; hands 1 = left, 2 = right (modules\buzz.lua)
    -- World markers (modules\panel.lua; rust\crates\cvr-render\src\world_markers.rs): a world point on the HUD canvas
    -- (x, y -1..1, y down; w 0 = can't draw now), and a HUD widget lifted to a world point's depth (w -1 hides it).
    'VRWorldMarkerScreenPoint', 'VRWorldMarkerAnchor',
}

for _, name in ipairs(NAMES) do
    local resolved
    P[name] = function(...)
        resolved = resolved or Game[name]
        if not resolved then error('VR port function unavailable: ' .. name) end
        return resolved(...)
    end
end

function P.missing()
    local out = {}
    for _, name in ipairs(NAMES) do
        local ok, found = pcall(function() return Game[name] end)
        if not ok or found == nil then out[#out + 1] = name end
    end
    return out
end

-- A shared slot's value, 0 when the port has none (never an error).
function P.slot(index)
    local ok, value = pcall(P.GetVRSharedSlot, index)
    return ok and tonumber(value) or 0
end

-- Left-handed mode: the port's own answer, false when it can't be read.
function P.leftHanded()
    local ok, v = pcall(P.VRLeftHanded)
    return ok and v == true
end

-- Vector4 -> {x, y, z}, or nil when W says it isn't valid or a number is broken.
local function finite(x) return type(x) == 'number' and x == x and math.abs(x) < math.huge end
function P.point(v)
    if not v or not v.w or v.w < 0.5 then return nil end
    if not finite(v.x) or not finite(v.y) or not finite(v.z) then return nil end
    return { v.x, v.y, v.z }
end

function P.report()
    local Log = require('modules/log')
    local missing = P.missing()
    if #missing == 0 then
        Log.info('vrport', 'all %d port functions found', #NAMES)
    else
        Log.info('vrport', 'MISSING port functions: %s', table.concat(missing, ', '))
    end
    Log.info('vrport', 'left-handed mode: %s', tostring(P.leftHanded()))
end

return P
