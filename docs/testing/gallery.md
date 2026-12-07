# Immersive Healing test gallery

VR captures taken during tests (the `.` / `...` shortcut), with what each shows. Images are in
`C:\Modding\cp2077\.captures\` (not in this repository).

## 2026-12-06, short panel dropped (every item 196 tall)

### 22:17:22 `vr-20261206-221722-397.jpg`
- MaxDoc Mk.5, 2/3 charges, full-height panel. "NEXT 0:10" now ends clearly above the notched corner (a clear gap
  under it). Left: name, "+132 HEALTH", the empty over-time row, then "BRING IT TO YOUR MOUTH" at the bottom.
  "2 /3" on one baseline. No overlaps.

## 2026-12-06, spacing fixes 1-3 (count 72, "/3" on the baseline, short panel without an over-time line)

### 22:09:49 `vr-20261206-220949-601.jpg`
- MaxDoc Mk.5, short panel (164), 2/3 charges so the timer shows. Left rows even: "MAXDOC MK.5", "+132 HEALTH",
  "BRING IT TO YOUR MOUTH" moved up into the empty row. "2 /3" reads on one baseline; more room on the right.
- **PROBLEM:** "NEXT 0:11" sits ON the notched corner: the notch's slanted line crosses the timer. The short panel
  is too short for the right column (the notch is taller than the ~30 units assumed).

## 2026-12-06, two-column panel (count on the right, 204 tall)

### 21:53:54 `vr-20261206-215354-069.jpg`
- MaxDoc Mk.1 beside the left hand (inside), full charges. Left: "MAXDOC MK.1", "+50 HEALTH", an empty row (no
  over-time heal), then "BRING IT TO YOUR MOUTH" (no icon). Right, right-aligned: big cyan "2" + "/2", "CHARGES".
- The right column sits at the right edge as intended; no overlap, even with the longest hint. No timer (full).

### 21:55:40 `vr-20261206-215540-979.jpg`
- **No healing panel**: a red-lit corridor with the Samurai Tablet held up in front; the left hand is empty and
  open. Nothing to judge about the panel.

## 2026-12-06, panel layout before the rework (full panel: heal numbers, timer, hint)

### 21:28:57 `vr-20261206-212857-086.jpg`
- Blood Pump panel in front of the chest, full charges. Left column only: "BLOOD PUMP" (red), big cyan "3" with
  "/3" and "CHARGES" beside it, "+80 HEALTH  +17/S FOR 6 S" (red), then the LT icon and "PUMP" (cyan).
- About the right third of the panel is empty; the text stops near the middle. No "NEXT" timer shown (full).

## 2026-12-06, first panel test (name + charges beside the off hand, drawn from Lua)

### 12:30:07 `vr-20261206-123007-133.jpg`
- Bounce Back held in the left hand (thumb up, "hold"); log 12:29:59 "SHOWN beside the left hand: BOUNCE BACK MK.5,
  3/3 (screen -1.02, 1.02; grid 3064 x 3080)".
- **The panel draws**: left of the hand, at wrist height, the game's tooltip_side shape (notched corner top right,
  stepped bottom right) in red with a dark fill; "BOUNCE BACK MK.5" in red caps, a big cyan "3", "/3" in red,
  "CHARGES" small under it. Reads as the game's own UI.
- Small at this distance: the name and "CHARGES" are hard to read; the panel sits a bit far left of the hand (the
  12 cm gap plus the panel's own width).

### 12:30:31 `vr-20261206-123031-895.jpg`
- MaxDoc held in the left hand, arm out, thumb up (log 12:30:25 "SHOWN beside the left hand: MAXDOC MK.5, 3/3").
- Same panel: "MAXDOC MK.5", cyan "3", "/3", "CHARGES", red notched frame. Sits left of the hand at about wrist
  height, about a hand's width to the side; the name updated with the item.
- Wrist HUD reads 295 (full health): heal amounts can't be measured until damaged.

## 2026-12-06, option C test (real item in WeaponLeft, RPl_Weapon) + thumb-swap poses

### 02:42:59 `vr-20261206-024259-734.jpg`
- MaxDoc held as the REAL item (log 02:42:42: AddItemToSlot returned true, "in WeaponLeft
  (Items.FirstAidWhiffV2), 0.02 s after the request"), "hold" pose.
- **Thumb extended straight up** (the new unpressed pose), fingers closed around the inhaler.
- **The inhaler looks solid**: the cyan body sits inside the fingers, the fingers wrap OVER it (drawn in front of
  it), the cap shows above the index finger, the mouthpiece pokes out at the bottom. No sign of the hand showing
  through it, unlike the spawned copy.

### 02:43:13 `vr-20261206-024313-557.jpg`
- MaxDoc still held, looking down, hand on the left, trigger NOT held ("hold", thumb up).
- Inhaler solid in the fist, cyan top above the fingers, mouthpiece out at the bottom. Right hand (gun hand) at
  the bottom of the frame, empty.

### 02:43:28 `vr-20261206-024328-836.jpg`
- **Gun drawn in the right hand (Nue, wrist ammo 010 / 0833) while the inhaler is held in the left.**
- Inhaler stays in the left fist (thumb up, "hold"), solid; both hands and both items drawn together without
  either showing through the other. No "left the slot" line in the log: drawing the pistol did not take the
  inhaler out (the grip was let go by the player at 02:43:31, then taken out again at 02:43:33 with the Nue in
  WeaponRight).

### 02:44:37 `vr-20261206-024437-748.jpg`
- Bounce Back held as the real item (log: injector, pulled away, trigger 0.00, "hold"), seen from below/inside of
  the hand.
- **The injector looks wrong here**: its large green body lies in FRONT of the fingers, along the forearm, the cyan
  cap end up by the thumb and the bottom cap near the wrist. It does not look gripped: the fingers are behind it.
  The inhaler in option C sat right; the injector may need its own check (different item root / pivot, or this
  is just the viewing angle).
- Thumb extended up (the "hold" pose).

### 02:44:54 `vr-20261206-024454-475.jpg`
- Bounce Back held, hand low and seen edge-on from above (log: trigger 0.00, "hold").
- The injector shows as a green tube lying along the top of the wrist/forearm, cap toward the knuckles. From this
  angle it looks outside the hand rather than in the palm; same doubt as 02:44:37.

### 02:45:00 `vr-20261206-024500-459.jpg`
- Bounce Back, trigger HELD (log 02:44:56-02:45:04: armed, "press" pose), hand raised in front.
- **This one looks right**: the injector stands in the fist like a handle, green body across the fingers, cap at
  the top with the thumb over it (thumb down = press), bottom cap below the little finger.
- So the injector's place may be fine and 02:44:37 / 02:44:54 are viewing angles from below / above. To confirm.

### 02:45:08 `vr-20261206-024508-281.jpg`
- The port's VR weapon wheel open, choosing a consumable (centre reads "Bounce Back Mk.5"-like), injector already
  put away (log 02:45:04); the equipped item then changed to MaxDoc (log 02:45:08). Wheel switch test, no item in
  the hand.

## 2026-12-06, revised press poses test (injector 0.600 s, inhaler 0.400 s)

### 02:15:54 `vr-20261206-021554-232.jpg`
- Bounce Back out, pulled away, trigger NOT held (log 02:15:5x: trigger 0.00, "hold" pose), hand turned so the
  palm side faces the camera.
- Injector in the fist, body along the fingers, cap above the index finger, yellow tip below the little finger.
  The hold pose, unchanged by the revision; the press pose is not in this frame.

### 02:16:12 `vr-20261206-021612-925.jpg`
- Bounce Back held, arm reaching forward, back of the hand to the camera, trigger NOT held (log: trigger 0.00,
  "hold").
- Only the injector's yellow/gold cap shows above the fist, the rest hidden by the hand from this angle.
  Nothing to judge about the press pose.

### 02:16:25 `vr-20261206-021625-566.jpg`
- Bounce Back held low and pointed down/forward, trigger NOT held, grip let go the same second (log 02:16:25).
- Injector in the fist, needle/yellow tip pointing down out of the bottom of the hand, cap at the top. Hold
  pose again; no press-pose frame yet in this test.

### 02:16:47 `vr-20261206-021647-746.jpg`
- MaxDoc inhaler out (taken out 02:16:31), held in front, trigger NOT held (log: trigger 0.00, "hold").
- Inhaler in the fist, cyan top above the index finger, mouthpiece out below toward the wrist, as at 02:07.
  Hold pose; no press-pose frame of the inhaler yet.

## 2026-12-06, placement fix test (spawn at the hand slot + pose place, then attach)

### 02:07:25 `vr-20261206-020725-811.jpg`
- MaxDoc inhaler out (log 02:07:19: "spawning the inhaler at its hold place on LeftHand", "in the hand
  (LeftHand, placed true)"; pose switching hold/press with the trigger at 02:07:24-26).
- **The inhaler is now IN the fist**: the cyan inhaler sits upright inside the closed fingers, its top standing
  out above the thumb and index finger, mouthpiece side toward the knuckles. Much better than 01:58-02:00.
- Looks plausibly held; how it lines up with the mouth for a puff is not visible from this angle.

### 02:07:42 `vr-20261206-020742-624.jpg`
- Same inhaler, hand turned a little (log: holding inhaler, trigger 0.00, "hold" pose).
- The inhaler stays in the fist as the hand turns: body inside the fingers, the cap / top above the
  index finger, the mouthpiece end poking out below the little finger toward the wrist. Holds its place.

### 02:07:54 `vr-20261206-020754-395.jpg`
- Inhaler held low in front, hand lowered and turned (log: let go at 02:07:55, just after the capture).
- Still inside the fist, same grip: top above the index finger, mouthpiece out below toward the wrist.
  Consistent across three angles.

### 02:08:17 `vr-20261206-020817-287.jpg`
- Bounce Back injector out, pulled away, trigger not held (log: injector, away=true, trigger 0.00, "hold").
- **The injector is now IN the fist**: the green/yellow body lies along the closed fingers, gripped like a
  handle, the plunger/cap end standing out above the thumb and index finger, the yellow tip below the little
  finger. Compare 01:59:37, where it hung below the wrist.

### 02:08:37 `vr-20261206-020837-297.jpg`
- Bounce Back with the trigger held: **"press" pose** (the thumb straightened up, as the game's press).
  The injector sits a little tilted in the fist, cap above the thumb, still in the hand. The press
  place (slightly turned against "hold") is in use.
- Note: the injector's cyan panel glows brightly, lit differently than the hand (the "scene" render layer
  vs the arm's own); not a problem here, just visible.

## 2026-12-06, step 4 test (finger poses + item placement)

### 01:58:40 `vr-20261206-015840-469.jpg`
- Left hand raised in front, fingers closed in a grip (the inhaler "hold" pose is applied: log
  01:58:34 "pose inhaler hold (19 of 19 bones matched)").
- **No inhaler visible** in the hand.
- Log at the same take-out: "the inhaler is in the hand (LeftHand, placed false)". The item was attached
  to the LeftHand slot but NOT moved to the pose's place, so it likely sits at the wrist origin, hidden
  inside the hand or forearm.
- Wrist HUD shows 295 (health) and 36.

### 01:59:04-01:59:07 burst `vr-20261206-015904-181.jpg` ... `-015907-919.jpg` (8 frames)
- Inhaler held (log: phase holding, kind inhaler, trigger 0.00 throughout; hand in the "hold" pose).
- **The inhaler shows, but at the wrist:** cyan pieces stick out of the back of the hand and under the wrist
  (frame 1 also shows an orange tip near the knuckles). It sits across the wrist, partly inside the hand, not
  in the palm. This matches "placed false": attached to LeftHand at the slot's own origin, without the pose's
  offset.
- The fingers are closed around nothing, a little ahead of where the item is.
- Frames 4 and 8 (`-015905-798`, `-015907-919`) are the same, the hand still.

### 01:59:37 `vr-20261206-015937-706.jpg`
- Bounce Back injector out and pulled away, hand in the "hold" pose (log: injector, away=true, trigger 0.00;
  the trigger went down at 01:59:38, a moment after the capture, and switched to "press").
- **The injector is clearly visible** (green/yellow body, Bounce Back colours), but it hangs **below the wrist**,
  pointing down and out from under the forearm, not in the closed fist above it. Same cause as the inhaler: at
  the LeftHand slot's origin, without the pose's offset ("placed false").
- The fingers are closed in the grip, empty, a hand-length ahead of the injector.

### 01:59:50-01:59:54 burst `vr-20261206-015950-979.jpg` ... `-015954-705.jpg` (8 frames)
- Bounce Back out and pulled away, trigger pressed and let go (log: armed / cancelled; cancelled at 01:59:55,
  pose back to "hold").
- **The press pose shows**: in frames 1 and 8 (`-015950-979`, `-015954-705`) the thumb is straightened up
  (the injector "press"); in frame 4 (`-015952-584`) the thumb is folded over the fist ("hold"). So the poses
  switch with the trigger as intended.
- The injector still hangs below the wrist, pointing down, outside the fist (same "placed false" cause).

### 02:00:09 `vr-20261206-020009-287.jpg`
- **No hand in view**: the camera looks at the open yard; the off hand is out of frame (log around then:
  injector held near the chest, trigger held, released at 02:00:14). Nothing to judge about the item or pose.
