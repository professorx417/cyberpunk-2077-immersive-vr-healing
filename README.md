# immersive-healing

Heal in VR with your off hand instead of the d-pad. Each heal goes **grab -> prime -> action**. The
grab is an off-hand grip at the center of the chest, which takes out the equipped healing item:
- the **MaxDoc inhaler** is primed at the mouth; the trigger is the action;
- the **Bounce Back injector** is primed by holding the trigger (anywhere, even at the chest); pulling
  it at least 20 cm away and pushing it back into the chest is the action;
- the **Blood Pump** cyberware is grabbed the same way; its trigger is the prime and the action at once.

All three share the game's one heal count, and all three are held only while the grip is held. The off
hand buzzes on each stage: a sharp click on the grab (all three), a light tap on the prime (MaxDoc,
Bounce Back), a solid thump when the heal works (all three). A failure (no charges, or the game
refusing) is two strong knocks, on the trigger pull. The MaxDoc's trigger away from the mouth is a
check: one tap if it's ready, the two knocks if it would fail.

**Status: steps 1-6 done; works on game 2.51 with VR port 0.3.0 (tested 2026-12-14; before that on 2.5 with
port 0.2.8, 2026-12-06).** A successful gesture heals with the game's own heal action,
switching healing items on the VR port's weapon wheel no longer spends a charge, and the off-hand
trigger doesn't aim while a healing item is out or the Blood Pump is grabbed. The equipped MaxDoc or
Bounce Back is shown in the off hand: the real item, put in the `WeaponLeft` slot (`Hold.reds`) and
placed in the palm where the game's heal animation holds it, with finger poses from that animation
(thumb extended = not pressed, thumb down = pressed). Step 5, the buzzes (`modules\buzz.lua`), is done
and tested. Step 6, the display (`modules\panel.lua`, drawn from Lua): a panel in the game's own style
shows the item's name and the charges, beside the hand on its inside for the MaxDoc and Bounce Back,
in front of the chest for the Blood Pump, with the live heal amounts, the time to the next charge and a
stage hint with the game's trigger icon (tested 2026-12-06). A Mod Settings page (`Settings.reds`,
`modules\settings.lua`) sets the vibration, the grab and use reaches, and the panel's size and place,
and has a **"D-pad heals"** switch: off, d-pad up no longer heals and only the gestures do (`Heal.reds`
section 3; the VR port's weapon-wheel quick heal still works). Not done yet: left-handed mirroring.

**Recommended for immersion:** switch off d-pad heals (above), and hide the game's heal icon on the HUD
with the VR port's own setting: in `cyberpunkvrport\config\vrport.ini` (or the port's in-game VR settings
panel), set the last number of `hud_element_quick_slots` (the d-pad cluster with the heal icon) and
`hud_element_consumables` (the game's consumables HUD piece) to `0`. Edit the ini only with the game closed; the port writes it. The panel
beside your hand shows the charges instead. Pass 1 (commit `2377e7b`) was a logging-only run.

**VR port setting:** the launcher's **"Weapon plane"** box must be **unticked**
(`xr_weapon_plane_as_scene=1` in `cyberpunkvrport\config\vrport.ini`, the port's default). With it
ticked, the Bounce Back is drawn see-through: the hand shows through it (tested 2026-12-06).

- **Prefix:** `ImmersiveHealing` (CET mod folder, redscript module, added fields and methods `m_ih...` / `IH...`,
  log lines)
- **Parts:**
  - CET Lua at `game\bin\x64\plugins\cyber_engine_tweaks\mods\ImmersiveHealing\`
  - redscript at `game\r6\scripts\ImmersiveHealing\` (`Heal.reds`). Run `tools\lint.ps1` before every
    launch: one redscript error disables every script mod.
  - Check the Lua too with `tools\lint-lua.ps1` (syntax errors; `-Warnings` for more). It uses the Lua
    language server from VS Code's Lua extension.
- **Needs:** Cyber Engine Tweaks, redscript, RED4ext, Codeware, and the Cyberpunk VR Port 0.2.7 or later (tested on
  0.3.0 with game 2.51) for the hand, head and controller functions. The mod logs which port functions are missing and keeps running
  without them. Mod Settings is optional (the settings page). Checked 2026-12-06: the three `.reds` files compile
  against the vanilla game scripts alone; the Lua needs Codeware only for the panel's game frame
  (`inkImage.SetNineSliceScale`; without it, a plain frame).
- **Playtest zip:** `tools\release.ps1 -Version <x.y.z>` builds `dist\ImmersiveHealing-<x.y.z>.zip` from committed
  files (game folder layout, plus `docs\PLAYTEST-README.md` as `ImmersiveHealing-README.md`), after both checks.
  "Detailed log" (Mod Settings > Troubleshooting) switches the research logging back on.

This folder is the only place the mod's files are edited; the game folder only links to them.

## Licence

MIT (see `LICENSE`), for the mod's own code and docs. One exception: the hand poses in `modules\poses.lua` are
values sampled from Cyberpunk 2077's own heal animations. They belong to CD Projekt RED and are not covered by the
MIT licence.

## Logs

`immersive-healing-live.log` beside `init.lua` is flushed line by line, so it survives a game
crash. The previous launch's copy is `immersive-healing-live.prev.log`. This is the same method
Samurai Tablet uses: see `C:\Modding\cp2077\knowledge\troubleshooting.md`, "CET's scripting.log loses
its last 9-15 seconds". Both files are git-ignored.

## Ideas to try later

- **The next-charge timer as a background fill** (user, 2026-12-06; the countdown text already does the job, so
  only if it's cheap). The panel's background fills left to right as the next charge refills (progress = pool
  points into the current charge / points per charge). Wanted look: a second copy of the notched
  `tooltip_side_bg` fill in a brighter tint, clipped to the progress width, so it fills with the panel's own
  shape. Not checked: whether ink's clipping / mask widgets work when created from Lua and when the panel is a
  VR port world marker. Fallback if clipping doesn't work: a plain rectangle that stops just short of the notch.

## Background

- Research, with sources: `C:\Modding\cp2077\reference\immersive-healing\RESEARCH.md`
- Shared facts with proof: `C:\Modding\cp2077\knowledge` (`game-data.md` "Healing", `vr-port.md`)

## Use

    C:\Modding\cp2077\modlink.cmd on immersive-healing
    C:\Modding\cp2077\modlink.cmd off immersive-healing
    C:\Modding\cp2077\modlink.cmd status
