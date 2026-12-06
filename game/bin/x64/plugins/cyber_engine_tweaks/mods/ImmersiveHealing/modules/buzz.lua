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
--   grab     kind 20: menu click           0.80 x 16, gap 12, 0.35 x 12  a sharp click
--   prime    kind 3:  grenade pin, holding hand  0.45 x 25              a light tap
--   success  kind 14: melee hit            1.00 x 35, then 0.50 x 55     a solid thump
--   failure  kind 11 TWICE, FAIL_GAP apart: melee parry (1.00 x 20, gap 35, 0.75 x 25)  two strong knocks
-- Changed by the user 2026-12-06 after the first runs: the grab was kind 1 (belt touch, 0.30 x 14), too faint to
-- feel after a few squeezes in a row; the failure was kind 3 played twice 0.12 s apart, too like the prime tap
-- (at the mouth the prime tap and the failure taps came together and blurred). Then the parry once (run 12:48):
-- "feels like a single vibration", its own two parts being only 35 ms apart. So it plays twice.
-- The port's own settings scale them all (vrport.ini xr_haptic_scale, xr_openxr_haptic_gain).

local Log = require('modules/log')
local VRPort = require('modules/vrport')
local Settings = require('modules/settings')

local B = {}

local KIND = { grab = 20, prime = 3, success = 14, failure = 11 }
local FAIL_GAP = 0.18        -- s between the failure's two knocks

-- VRHapticEvent's hands: 1 = left, 2 = right. The off hand: 0 = left, 1 = right.
local function handMask(off) return off == 1 and 2 or 1 end

local pending = nil          -- the failure's second knock: { at = seconds left, off = hand }

local function play(kind, off)
    local ok, err = pcall(VRPort.VRHapticEvent, kind, handMask(off))
    if not ok then
        Log.once('buzz-fail', 'buzz', 'VRHapticEvent FAILED: %s', tostring(err))
    end
    return ok
end

-- One buzz on the off hand: 'grab', 'prime', 'success' or 'failure'. A new one drops a failure's pending second knock.
function B.play(what, off)
    local kind = KIND[what]
    if not kind then return end
    pending = nil
    if not Settings.get().buzzOn then                -- Mod Settings: "Vibration hints" off
        Log.info('buzz', '%s (off in the settings)', what)
        return
    end
    local ok = play(kind, off)
    if what == 'failure' then pending = { at = FAIL_GAP, off = off } end
    Log.info('buzz', '%s (port kind %d, %s hand)%s', what, kind, off == 1 and 'right' or 'left',
        ok and '' or ': NOT PLAYED')
end

-- Every frame: the failure's second knock when it's due.
function B.update(delta)
    if not pending then return end
    pending.at = pending.at - (tonumber(delta) or 0)
    if pending.at <= 0 then
        local off = pending.off
        pending = nil
        play(KIND.failure, off)
    end
end

function B.reset() pending = nil end

return B
