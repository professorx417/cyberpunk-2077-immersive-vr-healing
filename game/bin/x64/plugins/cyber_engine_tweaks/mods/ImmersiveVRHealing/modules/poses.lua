-- The hand poses for holding the healing items, taken from the game's own first-person heal animations: every
-- number below is a frame of those animations, nothing is hand-made. What is ours is only which frame each part
-- comes from.
--
-- Source: base\animations\items\player\consumable\pma_consumables.anims (male body), exported with the WolvenKit CLI.
-- FEMALE V uses the same numbers (checked 2026-12-16): pwa_consumables.anims sampled the same way at the same moments
-- (on player_woman_skeleton.rig) differs in 5 of the 110 values, by at most 0.0012 (about 0.2 degrees), with the
-- item's place in the hand identical, and the hand bones' lengths are the same on both rigs. Dumps kept in
-- C:\wkr\ihanims (poses-pma.txt, poses-pwa.txt). Export:
--   WolvenKit.CLI.exe export <pma_consumables.anims> -o <out> -gp "<game folder>"   (writes a .glb on
--   player_man_skeleton.rig), read with tools\glbanim.ps1:
--     glbanim.ps1 <glb> pose <clip> <seconds> "^(LeftHand(Thumb|Index|Middle|Ring|Pinky)\d|LeftInHand\w+|WeaponLeft)$"
--   (RESEARCH.md, "Hand poses from the heal animations").
-- Axes: WolvenKit's glTF turns them; RED = (x, -z, y), and the same for a quaternion's vector part. Checked on
-- WeaponLeft's rest transform, which then matches the rig's own bind transform exactly.
--
-- Format: the left hand's finger bones as parent-local quaternions { bone, x, y, z, w }, the format the port's
-- VRReloadFingerSet takes (as Samurai Tablet's grip and the port's grenade poses), and `item`: WeaponLeft's
-- transform relative to its parent LeftHand, i.e. where the game holds the item in the hand.
--
-- HOW EACH POSE IS BUILT (revised 2026-12-06 after the user's review: "unpressed" should have the thumb EXTENDED,
-- "pressed" the thumb DOWN, for both items):
--   * the four fingers and the in-hand helper bones from the settled grip (`grip`),
--   * the thumb's three bones (LeftHandThumb1, LeftHandThumb2, LeftInHandThumb) from the frame where the thumb is
--     extended (`thumbUp`, used for "hold" = unpressed) or down (`thumbDown`, used for "press"),
--   * the item's place from the settled grip, the same in both, so pressing doesn't move the item (the take-out
--     place was judged good).
-- The frames:
--   injector  injector_01      grip 0.400 s  (grip settled; the user judged the take-out place good)
--                              thumbUp 0.600 s (thumb straight: LeftHandThumb2 z +0.067)
--                              thumbDown 0.400 s (thumb bent over the cap: LeftHandThumb2 z -0.513)
--   inhaler   drug_inhale_01   grip 0.600 s  (grip settled)
--                              thumbUp 0.200 s (thumb raised before it comes down: LeftHandThumb2 z +0.135)
--                              thumbDown 0.400 s (thumb down on the canister, the game's heal moment: z -0.562)
-- History: the first press poses (injector 0.667 s, inhaler 0.733 s), then (0.600 s / 0.400 s) whole-frame, had the
-- injector the wrong way round (thumb down when unpressed) and the inhaler barely moving (both inhaler frames were
-- after the thumb had come down).
-- THE RIGHT HAND (a left-handed player's off hand, 2026-12-14): the poses below are the left hand's, turned into the
-- right hand's the way the VR port does it for its own grips:
--   * finger bones: the same quaternion under the right hand's name (P.boneFor). The two skeletons' finger bones
--     "differ only in the prefix" (port 0.3.0 mods\cet\CyberpunkVRPort_Reload\reload\reload.lua:163-171, forHand;
--     the same in rust\crates\cvr-ffi\src\mechanics\reload_core.rs:230, for_hand);
--   * the item's place in the hand (P.placeFor): "Behaviour-mirrored wrists have opposite local translations. The
--     item also needs a half-turn about its own X to retain its visible orientation" (port 0.3.0
--     mods\cet\CyberpunkVRPort_TacticalBelt\grenade\grenade.lua:1139-1145: x,y,z -> -x,-y,-z; i,j,k,w -> w,k,-j,-i,
--     which is q x (a half-turn about X)).
-- The port measured that rule on its grenades between the wrist bones; ours is between the LeftHand / RightHand
-- attachment slots, which follow the same bones. Not yet checked in the headset for our two items.

local P = {}

local injectorGrip = {
    { 'LeftHandIndex1', -0.090351, 0.004373, -0.283169, 0.954795 },
    { 'LeftHandIndex2', -0.000021, -0.000021, -0.392627, 0.919698 },
    { 'LeftHandIndex3', -0.000021, -0.000187, -0.523297, 0.852150 },
    { 'LeftHandMiddle1', 0.012509, 0.014182, -0.211833, 0.977123 },
    { 'LeftHandMiddle2', -0.000020, -0.000020, -0.631529, 0.775353 },
    { 'LeftHandMiddle3', -0.000021, -0.000021, -0.516673, 0.856183 },
    { 'LeftHandPinky1', 0.097558, -0.063866, -0.279795, 0.952953 },
    { 'LeftHandPinky2', -0.000021, -0.000021, -0.396890, 0.917866 },
    { 'LeftHandPinky3', 0.000105, -0.000021, -0.444940, 0.895561 },
    { 'LeftHandRing1', 0.037957, 0.018195, -0.185104, 0.981817 },
    { 'LeftHandRing2', -0.000021, -0.000021, -0.588871, 0.808227 },
    { 'LeftHandRing3', -0.000146, -0.000230, -0.488893, 0.872344 },
    { 'LeftInHandIndex', -0.753104, -0.041387, 0.059244, -0.653920 },
    { 'LeftInHandMiddle', 0.679384, 0.110116, -0.054427, 0.723429 },
    { 'LeftInHandPinky', 0.594946, 0.225208, 0.046268, 0.770182 },
    { 'LeftInHandRing', 0.642632, 0.169441, -0.050607, 0.745488 },
}
local injectorThumbUp = {     -- injector_01 at 0.600 s
    { 'LeftHandThumb1', -0.036086, 0.021678, 0.043298, 0.998175 },
    { 'LeftHandThumb2', -0.000022, -0.000022, 0.066640, 0.997777 },
    { 'LeftInHandThumb', -0.925278, 0.328901, 0.104742, 0.157206 },
}
local injectorThumbDown = {   -- injector_01 at 0.400 s
    { 'LeftHandThumb1', -0.038036, 0.019827, -0.005458, 0.999065 },
    { 'LeftHandThumb2', -0.000021, -0.000021, -0.512872, 0.858465 },
    { 'LeftInHandThumb', -0.925295, 0.328862, 0.104723, 0.157201 },
}
local injectorItem = { pos = { 0.068546, -0.028195, -0.023506 }, rot = { -0.199880, -0.634371, 0.504322, -0.550709 } }

local inhalerGrip = {         -- drug_inhale_01 at 0.600 s
    { 'LeftHandIndex1', 0.119706, -0.023570, -0.654665, 0.746009 },
    { 'LeftHandIndex2', -0.000021, -0.000021, -0.372705, 0.927950 },
    { 'LeftHandIndex3', 0.054653, -0.100092, -0.576641, 0.808999 },
    { 'LeftHandMiddle1', 0.127855, 0.103617, -0.624074, 0.763838 },
    { 'LeftHandMiddle2', -0.000021, -0.000021, -0.543814, 0.839206 },
    { 'LeftHandMiddle3', -0.006354, -0.057903, -0.454272, 0.888956 },
    { 'LeftHandPinky1', 0.066219, 0.115063, -0.736411, 0.663381 },
    { 'LeftHandPinky2', -0.000021, -0.000021, -0.376496, 0.926418 },
    { 'LeftHandPinky3', 0.040258, -0.053799, -0.227385, 0.971484 },
    { 'LeftHandRing1', 0.059468, 0.070572, -0.682133, 0.725381 },
    { 'LeftHandRing2', -0.000021, -0.000021, -0.410637, 0.911799 },
    { 'LeftHandRing3', -0.067665, -0.109698, -0.492841, 0.860520 },
    { 'LeftInHandIndex', -0.659848, 0.131648, 0.007708, -0.739737 },
    { 'LeftInHandMiddle', 0.634389, -0.116477, -0.004520, 0.764175 },
    { 'LeftInHandPinky', 0.660557, -0.112181, 0.093119, 0.736484 },
    { 'LeftInHandRing', 0.712321, -0.154718, 0.023149, 0.684197 },
}
local inhalerThumbUp = {      -- drug_inhale_01 at 0.200 s
    { 'LeftHandThumb1', 0.085743, -0.007386, -0.219020, 0.971918 },
    { 'LeftHandThumb2', -0.000022, -0.000022, 0.134624, 0.990897 },
    { 'LeftInHandThumb', -0.830824, 0.478814, 0.105643, -0.263263 },
}
local inhalerThumbDown = {    -- drug_inhale_01 at 0.400 s
    { 'LeftHandThumb1', 0.129935, 0.014456, -0.254168, 0.958283 },
    { 'LeftHandThumb2', -0.000021, -0.000021, -0.562145, 0.827039 },
    { 'LeftInHandThumb', -0.849882, 0.445878, 0.156263, -0.233401 },
}
local inhalerItem = { pos = { 0.048634, -0.002782, -0.016669 }, rot = { -0.197864, 0.704336, -0.646187, 0.217264 } }

local function join(a, b)
    local out = {}
    for _, p in ipairs(a) do out[#out + 1] = p end
    for _, p in ipairs(b) do out[#out + 1] = p end
    return out
end

P.injector = {
    hold = { fingers = join(injectorGrip, injectorThumbUp), item = injectorItem },
    press = { fingers = join(injectorGrip, injectorThumbDown), item = injectorItem },
}
P.inhaler = {
    hold = { fingers = join(inhalerGrip, inhalerThumbUp), item = inhalerItem },
    press = { fingers = join(inhalerGrip, inhalerThumbDown), item = inhalerItem },
}

-- A finger bone's name for the off hand: off 0 = left (as written), 1 = right ("LeftHandIndex1" -> "RightHandIndex1",
-- "LeftInHandThumb" -> "RightInHandThumb").
function P.boneFor(off, name)
    if off == 1 and string.sub(name, 1, 4) == 'Left' then return 'Right' .. string.sub(name, 5) end
    return name
end

-- The item's place in the off hand: the left hand's as written; for the right hand mirrored (see the top).
local mirrored = setmetatable({}, { __mode = 'k' })
function P.placeFor(off, place)
    if off ~= 1 or not place then return place end
    local m = mirrored[place]
    if not m then
        local p, q = place.pos, place.rot
        m = { pos = { -p[1], -p[2], -p[3] }, rot = { q[4], q[3], -q[2], -q[1] } }
        mirrored[place] = m
    end
    return m
end

return P
