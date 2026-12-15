# Developing Immersive VR Healing

Notes for working on the mod: how it is built, the checks to run, and where the research lives. For what the mod
does and how to install it, see the [README](../README.md).

## How it works

Each heal goes **grab -> prime -> action**. The grab is an off-hand grip at the centre of the chest, which takes out
the equipped healing item:
- the **MaxDoc inhaler** is primed at the mouth; the trigger is the action;
- the **Bounce Back injector** is primed by holding the trigger (anywhere, even at the chest); pulling it at least
  20 cm away and pushing it back into the chest is the action;
- the **Blood Pump** cyberware is grabbed the same way; its trigger is the prime and the action at once.

All three share the game's one heal count, and all three are held only while the grip is held.

- **The heal** is the game's own heal action (`Heal.reds`, `IVHHealDirect`), so charges, cooldowns, perks and the
  heal amounts all behave as with the d-pad. Switching healing items on the VR port's weapon wheel no longer spends a
  charge (`Heal.reds` section 2), and the off-hand trigger doesn't aim while a healing item is out or the Blood Pump
  is grabbed.
- **The item in the hand:** the equipped MaxDoc or Bounce Back is the real item, put in the off hand's own hand slot,
  `LeftHand` or `RightHand` (`Hold.reds`, `modules\held.lua`; weapon slots only as fallbacks), and placed in the palm
  where the game's heal animation holds it, with finger poses sampled from that animation (`modules\poses.lua`; thumb
  extended = not pressed, thumb down = pressed). For a left-handed player's right hand both are mirrored the way the VR
  port mirrors its own grips (the top of `poses.lua`). Why the hand slot: it moves with the hand holding the item and
  no weapon ever occupies it; a weapon slot can be taken (fists, a second gun), and an item hung on the other hand's
  slot lags behind when that hand moves fast.
- **The chest and mouth spots** are measured from the head (the VR view's position and rotation), not from the
  avatar's skeleton, whose bones don't stay near a real chest across standing, crouching and looking down
  (`modules\body.lua`, the comment above `B.chestPoint`).
- **The buzzes** (`modules\buzz.lua`) use the VR port's fixed haptic events: a click on the grab, a tap on the prime,
  a thump when the heal works, two knocks when it fails. The MaxDoc's trigger away from the mouth is a check: one tap
  if it's ready, the two knocks if it would fail.
- **The panel** (`modules\panel.lua`, drawn from Lua as a VR port world marker) shows the item's name, the charges,
  the live heal amounts, the time to the next charge and the next step with the game's trigger icon. It floats
  beside the hand for the MaxDoc and Bounce Back, in front of the chest for the Blood Pump. Colours follow the game's
  rule: names and actions cyan, information red; the charge count stays cyan (red at 0).
- **Settings** (`Settings.reds`, `modules\settings.lua`): a Mod Settings page, optional; without Mod Settings the
  defaults apply. The **"D-pad heals"** switch wraps `DefaultTransition.CheckActiveConsumable`, which only the
  d-pad-up heal checks call (`Heal.reds` section 3); the port's weapon-wheel quick heal is not affected.

## Parts

- **Prefix:** `ImmersiveVRHealing` (CET mod folder, redscript module, added fields and methods `m_ivh...` / `IVH...`,
  log lines).
- **CET Lua** at `game\bin\x64\plugins\cyber_engine_tweaks\mods\ImmersiveVRHealing\`: `init.lua` lists every module and
  what it does.
- **redscript** at `game\r6\scripts\ImmersiveVRHealing\`: `Heal.reds`, `Hold.reds`, `Settings.reds`.
- **Requirements, as checked:** the three `.reds` files compile against the vanilla game scripts alone. The Lua needs
  Codeware only for the panel's game frame (`inkImage.SetNineSliceScale`; without it, a plain frame). Missing VR port
  functions are logged, and the mod keeps running without them.

## Tools

The tools were written for the author's modding workspace and expect a few things outside this repository:

- `tools\lint.ps1`: checks the redscript against the game's scripts and every other installed script mod. One
  redscript error disables every script mod, so run it before every launch. It reads the game folder from
  `..\..\workspace.json` (`{ "gameDir": "<game folder>" }`) and needs redscript-cli 0.5.32 at
  `%USERPROFILE%\Documents\cyberpunk-modding-tools\redscript-cli-0.5.32\`.
- `tools\lint-lua.ps1`: checks the Lua for syntax errors (`-Warnings` for more), using the Lua language server from
  VS Code's Lua extension (`sumneko.lua`).
- `tools\release.ps1 -Version <x.y.z>`: builds `dist\ImmersiveVRHealing-<x.y.z>.zip` from committed files, in the game
  folder layout, with the user guide (as `README.md`), `CHANGELOG.md` and the licence (as `LICENSE.txt`) inside the
  CET mod folder. Nothing else sits at the zip's root, so Vortex installs all of it. It refuses on a version that
  differs from `VERSION` in `init.lua` or from the user guide's title, on a version with no changelog entry, on
  uncommitted changes, on tracked runtime files, or if either check fails, and it verifies every entry against its
  source afterwards.

**Making a release:**
1. Set the new version in `init.lua` (`local VERSION = '...'`) and in the user guide's title.
2. Add a `## <version> (<date>)` entry at the top of `CHANGELOG.md`.
3. Commit, then run `tools\release.ps1 -Version <version>`.
4. Test the zip with Vortex. **Switch modlink off before the zip goes into Vortex** (`modlink off immersive-vr-healing`,
   game closed): Vortex deploys as soon as a mod is installed or enabled, and with modlink's links still in place it
   deploys through them into this repository. On 2026-12-14 that left `.vortex_backup` copies and Vortex's own links in
   `game\` (cleaned up afterwards; git's files were unchanged). Then install, play one heal (the log's first line
   names the version), remove it in Vortex, and check the game folder: the mod's folders may stay behind with only the
   logs, `db.sqlite3` and Vortex's `__folder_managed_by_vortex` markers. Delete those, then `modlink on`.
5. Tag the commit `v<version>` and push.
- `tools\glbanim.ps1`: reads bone poses out of an animation exported with WolvenKit (used to build `poses.lua`).

In the workspace, the game folder only links to this repository's `game\` folders:

    C:\Modding\cp2077\modlink.cmd on immersive-vr-healing
    C:\Modding\cp2077\modlink.cmd off immersive-vr-healing
    C:\Modding\cp2077\modlink.cmd status

## Logs

`immersive-vr-healing-live.log` beside `init.lua` is written line by line, so it survives a game crash (CET's own
`scripting.log` can lose its last seconds). The previous launch's copy is `immersive-vr-healing-live.prev.log`. Both are
git-ignored. **"Detailed log"** (Mod Settings > Troubleshooting) switches on the research logging: body and hand
positions, the skeleton dump (which also switches on the VR port's bone capture), heal amounts and the refill samples.

## Testing

`docs\testing\gallery.md` lists the in-headset captures taken while building the panel. Tested on game 2.51 with VR
port 0.3.0 (2026-12-14), and before that on game 2.5 with port 0.2.8 (2026-12-06).

Left-handed play (the VR port's left-handed controls) tested 2026-12-14: the off hand is the right hand, the item hangs
on `RightHand`, and the finger poses and the item's place are mirrored. Tested with nothing drawn, fists out and a gun in
either hand (`docs\testing\logs\immersive-healing-handslots-2026-12-14-1900.log` and `...-weapons-2026-12-14-1908.log`).

Holstering a weapon and throwing a grenade while a healing item is out were never tested on purpose. No conflict is
expected: the item hangs on the hand slot, which holstering doesn't touch, and the off hand is holding the grip. Left to
player reports (decided 2026-12-14).

## Ideas to try later

- **The next-charge timer as a background fill** (2026-12-06; the countdown text already does the job, so only if
  it's cheap). The panel's background fills left to right as the next charge refills (progress = pool points into the
  current charge / points per charge). Wanted look: a second copy of the notched `tooltip_side_bg` fill in a brighter
  tint, clipped to the progress width, so it fills with the panel's own shape. Not checked: whether ink's clipping or
  mask widgets work when created from Lua and when the panel is a VR port world marker. Fallback: a plain rectangle
  that stops just short of the notch.

## Background

In the author's workspace, outside this repository:
- the research, with sources: `C:\Modding\cp2077\reference\immersive-healing\RESEARCH.md`;
- shared facts with proof: `C:\Modding\cp2077\knowledge` (`game-data.md` "Healing", `vr-port.md`).
