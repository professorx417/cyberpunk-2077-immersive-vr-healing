# immersive-healing

Heal in VR with your off hand instead of the d-pad. Each heal goes **grab -> prime -> action**. The
grab is an off-hand grip at the center of the chest, which takes out the equipped healing item:
- the **MaxDoc inhaler** is primed at the mouth; the trigger is the action;
- the **Bounce Back injector** is primed by holding the trigger (anywhere, even at the chest); pulling
  it at least 20 cm away and pushing it back into the chest is the action;
- the **Blood Pump** cyberware is grabbed the same way; its trigger is the prime and the action at once.

All three share the game's one heal count. The off hand buzzes on each stage: a faint tick on the grab
(all three), a light tap on the prime (MaxDoc, Bounce Back), a solid thump when the heal works (all
three). A failure (no charges, or the game refusing) is two light taps, on the trigger pull. The
MaxDoc's trigger away from the mouth is a check: one tap if it's ready, two if it would fail.

**Status: steps 1-4, real healing with the item in the hand.** A successful gesture heals with the
game's own heal action, switching healing items on the VR port's weapon wheel no longer spends a
charge, and the off-hand trigger doesn't aim while a healing item is out or the Blood Pump is primed.
The equipped MaxDoc or Bounce Back is shown in the off hand: the real item, put in the `WeaponLeft`
slot (`Hold.reds`) and placed in the palm where the game's heal animation holds it, with finger poses
from that animation (thumb extended = not pressed, thumb down = pressed). Step 5, the buzzes
(`modules\buzz.lua`), is done and tested (2026-12-06). Not done yet: no chest display, no left-handed mirroring. Pass 1 (commit `2377e7b`) was a logging-only run.

**VR port setting:** the launcher's **"Weapon plane"** box must be **unticked**
(`xr_weapon_plane_as_scene=1` in `cyberpunkvrport\config\vrport.ini`, the port's default). With it
ticked, the Bounce Back is drawn see-through: the hand shows through it (tested 2026-12-06).

- **Prefix:** `ImmersiveHealing` (CET mod folder, redscript module, added fields and methods `m_ih...` / `IH...`,
  log lines)
- **Parts:**
  - CET Lua at `game\bin\x64\plugins\cyber_engine_tweaks\mods\ImmersiveHealing\`
  - redscript at `game\r6\scripts\ImmersiveHealing\` (`Heal.reds`). Run `tools\lint.ps1` before every
    launch: one redscript error disables every script mod.
- **Needs:** Cyber Engine Tweaks, redscript, and the Cyberpunk VR Port 0.2.7 for the hand, head and
  controller functions. The mod logs which port functions are missing and keeps running without them.

This folder is the only place the mod's files are edited; the game folder only links to them.

## Logs

`immersive-healing-live.log` beside `init.lua` is flushed line by line, so it survives a game
crash. The previous launch's copy is `immersive-healing-live.prev.log`. This is the same method
Samurai Tablet uses: see `C:\Modding\cp2077\knowledge\troubleshooting.md`, "CET's scripting.log loses
its last 9-15 seconds". Both files are git-ignored.

## Background

- Research, with sources: `C:\Modding\cp2077\reference\immersive-healing\RESEARCH.md`
- Shared facts with proof: `C:\Modding\cp2077\knowledge` (`game-data.md` "Healing", `vr-port.md`)

## Use

    C:\Modding\cp2077\modlink.cmd on immersive-healing
    C:\Modding\cp2077\modlink.cmd off immersive-healing
    C:\Modding\cp2077\modlink.cmd status
