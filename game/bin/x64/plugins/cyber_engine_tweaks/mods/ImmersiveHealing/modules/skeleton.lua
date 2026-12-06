-- Every bone of the player's skeleton as a candidate reference point (run 3, 2026-12-06).
--
-- What exists to measure the body against:
--   * VRBodyBonePos(0..10): the port's 11 named points (hips, spine, chest = Spine3, neck, head, legs). Run 2
--     showed its "chest" is the spine behind the head, 0.33-0.35 m from a palm on the chest's front.
--   * VRBoneModelPos(index): EVERY solved bone of the skeleton, model space (hand_body.rs:688-700, port 0.2.7). It
--     is filled only while the port's diagnostic capture is on; the port's own mechanics (reload, hand collision,
--     menu, VRIK) switch it on, so it should already be. If VRBoneSnapCount() is 0 this module switches it on
--     itself with SetVRDiagCapture(1), the same call they make, and logs that it did.
--   * The game's attachment slots (ItemAttachmentSlots, slots, ...) are not extra points: each one sits on one of
--     these bones (Chest/PersonalLink/Splinter -> Spine3, Legs -> Hips, Head -> Head, MonoDiscTarget ->
--     LeftShoulder ...; read from the player's .ent, player_ma_fpp.ent.json).
--
-- The bone order: player_man_skeleton.rig and player_woman_skeleton.rig, 152 bones each, same names in the same
-- order (WolvenKit CLI, unbundle + convert serialize of base\characters\entities\player\*.rig, boneNames).
-- WHETHER VRBoneModelPos's index is this rig order is checked at start: bone 13 (Spine3) and 16 (Neck) are
-- compared with VRBodyBonePos(2) and (3), which the port takes from the same solved pose.

local VRPort = require('modules/vrport')
local Log = require('modules/log')
local Body = require('modules/body')

local S = {}

S.NAMES = {
    [0] = 'Root', 'Trajectory', 'Hips', 'reference_joint', 'Spine', 'LeftUpLeg', 'RightUpLeg', 'Spine1', 'LeftLeg',
    'RightLeg', 'Spine2', 'LeftFoot', 'RightFoot', 'Spine3', 'LeftShoulder', 'RightShoulder', 'Neck', 'LeftArm',
    'RightArm', 'Neck1', 'LeftForeArm', 'RightForeArm', 'Head', 'LeftHand', 'RightHand', 'LeftHandEnd', 'WeaponLeft',
    'RightHandEnd', 'WeaponRight', 'LeftHeel', 'RightHeel', 'LeftEye', 'RightEye', 'LeftInHandThumb', 'LeftInHandIndex',
    'LeftInHandMiddle', 'LeftInHandRing', 'LeftInHandPinky', 'RightInHandThumb', 'RightInHandIndex', 'RightInHandMiddle',
    'RightInHandRing', 'RightInHandPinky', 'LeftToeBase', 'RightToeBase', 'LeftHandThumb1', 'LeftHandIndex1',
    'LeftHandMiddle1', 'LeftHandRing1', 'LeftHandPinky1', 'RightHandThumb1', 'RightHandIndex1', 'RightHandMiddle1',
    'RightHandRing1', 'RightHandPinky1', 'LeftHandThumb2', 'LeftHandIndex2', 'LeftHandMiddle2', 'LeftHandRing2',
    'LeftHandPinky2', 'RightHandThumb2', 'RightHandIndex2', 'RightHandMiddle2', 'RightHandRing2', 'RightHandPinky2',
    'LeftHandIndex3', 'LeftHandMiddle3', 'LeftHandRing3', 'LeftHandPinky3', 'RightHandIndex3', 'RightHandMiddle3',
    'RightHandRing3', 'RightHandPinky3', 'Torso_COG_Control_JNT', 'Torso_LeftLeg_PoleVector_JNT',
    'Torso_World_LeftLeg_PoleVector_JNT', 'Torso_LeftLeg_Foot_IK_JNT', 'Torso_World_LeftLeg_Foot_IK_JNT',
    'Torso_RightLeg_PoleVector_JNT', 'Torso_World_RightLeg_PoleVector_JNT', 'Torso_RightLeg_Foot_IK_JNT',
    'Torso_World_RightLeg_Foot_IK_JNT', 'weapon_target_aim', 'legs_ik_A_master', 'arms_root_space',
    'Torso_World_LeftArm_PoleVector_JNT', 'Torso_World_LeftArm_Hand_IK_JNT', 'Torso_World_RightArm_PoleVector_JNT',
    'Torso_World_RightArm_Hand_IK_JNT', 'Torso_Hips_Control_GRP', 'Torso_Chest_Control_GRP',
    'Torso_Spine_DriverOffset_GRP', 'Torso_Spine1_Q_GRP', 'Torso_Spine1_R_GRP', 'Torso_Spine1_P_GRP',
    'Torso_Spine2_Q_GRP', 'Torso_Spine2_R_GRP', 'Torso_Spine2_P_GRP', 'Torso_Spine_Up_GRP', 'Torso_Spine1_Up_GRP',
    'Torso_Spine2_Up_GRP', 'weapon_target_up', 'leg_left_ik', 'leg_right_ik', 'arms_root_space_offset',
    'Torso_Hips_Control_Override_GRP', 'Torso_Chest_Control_Override_GRP', 'Torso_fppCamera_Control_GRP',
    'Torso_Spine_Driver_GRP', 'arms_chest_space', 'Torso_Hips_SpineRotatePoint_GRP', 'Torso_Hips_SpineAim_GRP',
    'Torso_Hips_SpineTarget_JNT', 'Torso_Hips_SpineTargetUp_GRP', 'Torso_Chest_SpineRotatePoint_GRP',
    'Torso_Chest_SpineAim_GRP', 'Torso_Chest_SpineTarget_JNT', 'Torso_Chest_SpineTargetUp_GRP',
    'Torso_fppCamera_Aim_JNT', 'Torso_fppCamera_Target_JNT', 'arms_chest_space_offset', 'Torso_Hips_RotatePoint_GRP',
    'Torso_Hips_SpineTargetAim_GRP', 'Torso_Chest_RotatePoint_GRP', 'Torso_Chest_SpineTargetAim_GRP',
    'Torso_fppCamera_UpOffset_GRP', 'arms_gun_space', 'Torso_Hips_Offset_JNT', 'Torso_Hips_SpineUpOffset_GRP',
    'Torso_Chest_Offset_JNT', 'Torso_Chest_SpineUpOffset_GRP', 'Torso_fppCamera_Up_GRP', 'arms_gun_space_offset',
    'Torso_Hips_Driver_GRP', 'Torso_Hips_SpineUp_GRP', 'Torso_Chest_Driver_GRP', 'Torso_LeftArm_PoleVector_JNT',
    'Torso_LeftArm_Hand_IK_JNT', 'Torso_RightArm_PoleVector_JNT', 'Torso_RightArm_Hand_IK_JNT',
    'Torso_Chest_SpineUp_GRP', 'arm_left_ik', 'arm_right_ik', 'Torso_Hips_SpineDriverOffset_GRP',
    'Torso_Hips_UpOffset_GRP', 'Torso_Chest_SpineDriver_GRP', 'Torso_Chest_UpOffset_GRP', 'arm_left_ik_offset',
    'arm_right_ik_offset', 'Torso_Hips_SpineDriver_GRP', 'arm_left_ik_weapon', 'arm_right_ik_weapon',
}
local COUNT = 152

local function sub(a, b) return { a[1] - b[1], a[2] - b[2], a[3] - b[3] } end
local function len(a) return math.sqrt(a[1] * a[1] + a[2] * a[2] + a[3] * a[3]) end

local checked = false

-- A new player (a save loaded): check again.
function S.reset() checked = false end

-- Once per player: is the capture on, and does the index follow the rig order?
function S.check()
    if checked then return end
    checked = true
    local ok, n = pcall(VRPort.VRBoneSnapCount)
    n = ok and tonumber(n) or -1
    if n == 0 then
        -- Run 3: 0 for about 70 frames after a load, then 295; logged once, not every frame.
        local ok2 = pcall(VRPort.SetVRDiagCapture, 1)
        Log.once('capture-on', 'skeleton', 'VRBoneSnapCount = 0: bone capture switched on with SetVRDiagCapture(1) (%s); waiting for bones',
            ok2 and 'ok' or 'FAILED')
        checked = false
        return
    end
    Log.info('skeleton', 'VRBoneSnapCount = %d (rig has %d)', n, COUNT)
    for _, pair in ipairs({ { 13, 2 }, { 16, 3 }, { 2, 0 }, { 22, 4 } }) do
        local a = VRPort.point(VRPort.VRBoneModelPos(pair[1]))
        local b = VRPort.point(VRPort.VRBodyBonePos(pair[2]))
        Log.info('skeleton', 'index check: bone %d %s vs body point %d: %s m apart', pair[1], S.NAMES[pair[1]], pair[2],
            (a and b) and string.format('%.4f', len(sub(a, b))) or '(not valid)')
    end
end

-- All bones, from the palm: distance, and the palm's offset from the bone along the head's heading
-- (forward, right, up). Several lines, 20 bones each, so a hold can be read bone by bone.
function S.logAll(tag, off)
    local palm = VRPort.point(VRPort.VRPalmModelPos(off))
    local frame = Body.headFrame()
    if not palm then Log.info('skeleton', '%s: palm not valid', tag); return end
    local line = {}
    local function flush(last)
        if #line == 0 then return end
        Log.info('skeleton', '%s bones %s: %s', tag, last, table.concat(line, '; '))
        line = {}
    end
    for i = 0, COUNT - 1 do
        local b = VRPort.point(VRPort.VRBoneModelPos(i))
        local entry
        if b then
            local d = sub(palm, b)
            if frame then
                entry = string.format('%d %s %.3f (f %.2f r %.2f u %.2f)', i, S.NAMES[i], len(d),
                    d[1] * frame.f[1] + d[2] * frame.f[2] + d[3] * frame.f[3],
                    d[1] * frame.r[1] + d[2] * frame.r[2] + d[3] * frame.r[3],
                    d[1] * frame.u[1] + d[2] * frame.u[2] + d[3] * frame.u[3])
            else
                entry = string.format('%d %s %.3f', i, S.NAMES[i], len(d))
            end
        else
            entry = string.format('%d %s -', i, S.NAMES[i])
        end
        line[#line + 1] = entry
        if #line == 20 then flush(string.format('%d-%d', i - 19, i)) end
    end
    flush('..151')
end

-- The off hand's own bones (they are always next to its palm, so they say nothing about where it is).
local function ownHand(name, off)
    local side = off == 0 and 'Left' or 'Right'
    local low = off == 0 and 'left' or 'right'
    return name:find('^' .. side .. 'Hand') or name:find('^' .. side .. 'InHand') or name == 'Weapon' .. side
        or name:find('^arm_' .. low .. '_ik') or name:find(side .. 'Arm_Hand_IK')
end

-- The n bones nearest the palm, one short line (for grip and trigger edges), the off hand's own left out.
function S.nearest(off, n)
    local palm = VRPort.point(VRPort.VRPalmModelPos(off))
    if not palm then return 'nearest: palm not valid' end
    local all = {}
    for i = 0, COUNT - 1 do
        local b = VRPort.point(VRPort.VRBoneModelPos(i))
        if b and not ownHand(S.NAMES[i], off) then all[#all + 1] = { i = i, d = len(sub(palm, b)) } end
    end
    table.sort(all, function(a, b) return a.d < b.d end)
    local out = {}
    for k = 1, math.min(n, #all) do out[k] = string.format('%s %.3f', S.NAMES[all[k].i], all[k].d) end
    return 'nearest: ' .. table.concat(out, ', ')
end

return S
