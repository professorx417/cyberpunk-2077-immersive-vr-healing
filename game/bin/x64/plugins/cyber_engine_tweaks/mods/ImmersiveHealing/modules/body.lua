-- Where the off hand is, in words that don't depend on which way the player faces (pass 1b, 2026-12-06).
--
-- Why: in the first run every grip measured 0.25-0.65 m from the port's "chest" point, VRBodyBonePos(2),
-- so either that point isn't the chest's surface or the grips weren't at the chest. This logs enough to
-- choose a chest point from data:
--   * the palm relative to the HEAD, along the head's heading (yaw only: forward, right) and straight up;
--   * each of the port's body points (0 hips, 1 spine, 2 chest, 3 neck, 4 head) relative to the head, the
--     same way, and the palm's distance to each.
--
-- Spaces (port 0.2.7): VRPalmModelPos and VRBodyBonePos are model space; VRViewWorldPos / VRViewWorldRot are
-- world space; VRWorldToModel converts. Model space measured 1:1 with metres in the first run (knowledge
-- vr-port.md). So the head and its directions are carried into model space and everything is measured there.
-- World axes: +Y forward, +X right, +Z up for an unturned quaternion (the game's convention).

local VRPort = require('modules/vrport')
local Log = require('modules/log')
local Settings = require('modules/settings')

local B = {}

local BONES = { [0] = 'hips', 'spine', 'chest', 'neck', 'head' }

local function sub(a, b) return { a[1] - b[1], a[2] - b[2], a[3] - b[3] } end
local function add(a, b) return { a[1] + b[1], a[2] + b[2], a[3] + b[3] } end
local function dot(a, b) return a[1] * b[1] + a[2] * b[2] + a[3] * b[3] end
local function len(a) return math.sqrt(dot(a, a)) end
local function norm(a) local l = len(a); if l < 1e-6 then return nil end return { a[1] / l, a[2] / l, a[3] / l } end
local function cross(a, b) return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] } end

-- Rotate v by the quaternion q (CET Quaternion: i, j, k, r).
local function rotate(q, v)
    local u = { q.i, q.j, q.k }
    local t = cross(u, v); t = { t[1] * 2, t[2] * 2, t[3] * 2 }
    return add(add(v, { t[1] * q.r, t[2] * q.r, t[3] * q.r }), cross(u, t))
end

local function toModel(w)
    return VRPort.point(VRPort.VRWorldToModel(Vector4.new(w[1], w[2], w[3], 1)))
end

-- The head's frame in model space: origin, forward and right along the heading, up. nil when not valid.
function B.headFrame()
    local v = VRPort.point(VRPort.VRViewWorldPos())
    local ok, q = pcall(VRPort.VRViewWorldRot)
    if not v or not ok or not q then return nil end
    local f = rotate(q, { 0, 1, 0 })
    local fFlat = norm({ f[1], f[2], 0 })
    if not fFlat then return nil end
    local rFlat = { fFlat[2], -fFlat[1], 0 }
    local o = toModel(v)
    local of = toModel(add(v, fFlat))
    local orr = toModel(add(v, rFlat))
    local ou = toModel(add(v, { 0, 0, 1 }))
    if not o or not of or not orr or not ou then return nil end
    return { o = o, f = sub(of, o), r = sub(orr, o), u = sub(ou, o), pitch = math.deg(math.asin(math.max(-1, math.min(1, f[3])))) }
end

-- A model-space point relative to the head: forward, right, up (metres).
function B.rel(frame, p)
    local d = sub(p, frame.o)
    return dot(d, frame.f), dot(d, frame.r), dot(d, frame.u)
end

local function fru(frame, p)
    if not frame or not p then return '(-)' end
    local f, r, u = B.rel(frame, p)
    return string.format('(f %.2f r %.2f u %.2f)', f, r, u)
end

-- THE CHEST POINT (run 4, 2026-12-06), from run 3's calibration holds
-- (docs\testing\logs\immersive-healing-run3-2026-12-06-0027.log):
--   * The avatar's skeleton can't be used: no bone stays within 0.21 m of a palm on the chest across standing,
--     crouched and looking down (standing the palm is 0.10 m ABOVE the avatar's Neck bone, crouched 0.22 m below).
--   * The head can: chest holds sat 0.24-0.39 m below the eyes and 0.09 m back to 0.06 m forward of them, the
--     spread coming from head pitch. The eyes turn about a neck pivot. Fitted from the holds standing (pitch +7)
--     and looking down (-58): the eyes sit PIVOT_FWD ahead of and PIVOT_UP above that pivot, in the head's own
--     pitched frame. From the pivot, every chest hold (standing, crouched, gun, looking down) lands near
--     CHEST_FROM_PIVOT along the heading, within about 0.06 m.
-- Head roll is ignored. Fitted from two looking-down holds only: a first estimate, to be checked by run 4's holds.
-- CHECKED 2026-12-06 against all 98 logged chest grips (within 0.2 m): the pitch handling holds (no growing error
-- looking down), but every pitch band had the palm about 0.04 m FORWARD and 0.05 m ABOVE the point (-30..-50 deg:
-- f +0.065 u +0.037; -10..-30: f +0.041 u +0.073; level: f +0.030 u +0.056), and 10 grips missed the 0.12 limit.
-- So the point moved forward 0.04 and up 0.055 (user OK): CHEST_F 0.06 -> 0.10, CHEST_U -0.19 -> -0.135.
local PIVOT_FWD, PIVOT_UP = 0.024, 0.166
local CHEST_F, CHEST_R, CHEST_U = 0.10, -0.02, -0.135

-- The chest point in model space, with the pivot (for logging). nil when the head isn't valid.
function B.chestPoint(frame)
    frame = frame or B.headFrame()
    if not frame then return nil end
    local th = math.rad(frame.pitch)
    -- the eyes from the pivot, pitched: forward and up along the heading
    local ef = PIVOT_FWD * math.cos(th) - PIVOT_UP * math.sin(th)
    local eu = PIVOT_FWD * math.sin(th) + PIVOT_UP * math.cos(th)
    local pivot = {
        frame.o[1] - ef * frame.f[1] - eu * frame.u[1],
        frame.o[2] - ef * frame.f[2] - eu * frame.u[2],
        frame.o[3] - ef * frame.f[3] - eu * frame.u[3],
    }
    -- The player's own nudge from the Mod Settings menu (chestForward, chestUp; 0 by default).
    local cfg = Settings.get()
    local cf, cu = CHEST_F + cfg.chestForward, CHEST_U + cfg.chestUp
    local chest = {
        pivot[1] + cf * frame.f[1] + CHEST_R * frame.r[1] + cu * frame.u[1],
        pivot[2] + cf * frame.f[2] + CHEST_R * frame.r[2] + cu * frame.u[2],
        pivot[3] + cf * frame.f[3] + CHEST_R * frame.r[3] + cu * frame.u[3],
    }
    return chest, pivot, frame
end

-- The palm's distance from the chest point (m), and its offset from it along the heading; nil when not valid.
function B.chestDistance(off)
    local chest, _, frame = B.chestPoint()
    local palm = VRPort.point(VRPort.VRPalmModelPos(off))
    if not chest or not palm then return nil end
    local d = sub(palm, chest)
    return len(d), dot(d, frame.f), dot(d, frame.r), dot(d, frame.u)
end

-- One line describing the off hand: where it is from the head, and how far from each body point.
function B.describe(off)
    local frame = B.headFrame()
    local palm = VRPort.point(VRPort.VRPalmModelPos(off))
    local parts = { 'palm@head ' .. fru(frame, palm) }
    if frame then parts[#parts + 1] = string.format('headPitch %.0f deg', frame.pitch) end
    local cd, cf, cr, cu = B.chestDistance(off)
    if cd then
        parts[#parts + 1] = string.format('palm@chestPoint %.3f m (f %.2f r %.2f u %.2f)', cd, cf, cr, cu)
    end
    local dists = {}
    for i = 0, 4 do
        local b = VRPort.point(VRPort.VRBodyBonePos(i))
        local name = BONES[i]
        if b and palm then
            dists[#dists + 1] = string.format('%s %.3f', name, len(sub(palm, b)))
        else
            dists[#dists + 1] = name .. ' -'
        end
    end
    parts[#parts + 1] = 'palm->bones: ' .. table.concat(dists, ' ')
    return table.concat(parts, ' | ')
end

-- Where the body points sit relative to the head (logged now and then, to see if they track the body).
function B.bonesLine()
    local frame = B.headFrame()
    if not frame then return 'bones@head: head frame not valid' end
    local out = {}
    for i = 0, 4 do
        out[#out + 1] = BONES[i] .. ' ' .. fru(frame, VRPort.point(VRPort.VRBodyBonePos(i)))
    end
    return 'bones@head: ' .. table.concat(out, ' ')
end

return B
