-- STEP 5 (2026-12-06): the off hand's buzzes, through the VR port's VRHapticEvent(kind, hands).
--
-- The port plays only its own fixed buzzes: a mod picks one by number, with no strength or length of its own
-- (port 0.2.7 rust\crates\cvr-rig\src\vrik\haptics.rs, cvr_haptics_play; strengths in state_globals.rs
-- CyberpunkVR_HapticProfiles; knowledge\vr-port.md "The port's vibration call has no strength or length").
--
-- The stages of a heal are GRAB -> PRIME -> ACTION (agreed 2026-12-06):
--   grab    the grip at the chest takes the item out, or takes hold of the Blood Pump      the same for all three
--   prime   MaxDoc: the inhaler reaches the mouth; Bounce Back: the trigger pulled (anywhere)  MaxDoc + Bounce Back
--   action  the trigger heals (Blood Pump: its prime and action are the same trigger pull)   the same for all three
-- A failure (no charges, or the game refusing) is felt on the trigger pull instead of the prime or the action.
-- MaxDoc's trigger away from the mouth is a check (user, 2026-12-06): the prime tap if a heal would work, else the
-- failure taps, so an empty item can be found without bringing it to the mouth.
--
-- The buzzes (port kind: what the port uses it for; strength x milliseconds, then any fade):
--   grab     kind 1:  belt touch           0.30 x 14                     a faint tick
--   prime    kind 3:  grenade pin, holding hand  0.45 x 25              a light tap
--   success  kind 14: melee hit            1.00 x 35, then 0.50 x 55     a solid thump
--   failure  kind 3 twice, FAIL_GAP apart                               two light taps
-- The port's own settings scale them all (vrport.ini xr_haptic_scale, xr_openxr_haptic_gain).

local Log = require('modules/log')
local VRPort = require('modules/vrport')

local B = {}

local KIND = { grab = 1, prime = 3, success = 14, failure = 3 }
local FAIL_GAP = 0.12        -- s between the failure's two taps

-- VRHapticEvent's hands: 1 = left, 2 = right. The off hand: 0 = left, 1 = right.
local function handMask(off) return off == 1 and 2 or 1 end

local pending = nil          -- the failure's second tap: { at = seconds left, off = hand }

local function play(what, off)
    local kind = KIND[what]
    local ok, err = pcall(VRPort.VRHapticEvent, kind, handMask(off))
    if not ok then
        Log.once('buzz-fail', 'buzz', 'VRHapticEvent FAILED: %s', tostring(err))
    end
    return ok
end

-- One buzz on the off hand: 'grab', 'prime', 'success' or 'failure'. A new one drops a failure's pending second tap.
function B.play(what, off)
    if not KIND[what] then return end
    pending = nil
    local ok = play(what, off)
    if what == 'failure' then pending = { at = FAIL_GAP, off = off } end
    Log.info('buzz', '%s (port kind %d, %s hand)%s', what, KIND[what], off == 1 and 'right' or 'left',
        ok and '' or ': NOT PLAYED')
end

function B.update(delta)
    if not pending then return end
    pending.at = pending.at - (tonumber(delta) or 0)
    if pending.at <= 0 then
        local off = pending.off
        pending = nil
        play('failure', off)
    end
end

function B.reset() pending = nil end

return B
