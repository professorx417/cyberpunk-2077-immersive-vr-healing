# Changelog

## 0.2.0 (2026-12-14)

- **New name: Immersive VR Healing** (was Immersive Healing). The mod's folders are now `ImmersiveVRHealing`, so if you
  installed 0.1.0 by hand, delete the old `bin\x64\plugins\cyber_engine_tweaks\mods\ImmersiveHealing` and
  `r6\scripts\ImmersiveHealing` folders first, or both copies load. Your Mod Settings choices start again from the
  defaults, and the logs are now `immersive-vr-healing-live.log` and `.prev.log`.
- **Left-handed play works.** With the VR port's left-handed controls, your right hand takes and holds the item, with
  the finger poses and the item's place mirrored. Tested with nothing drawn, fists out and a gun in either hand.
- The item now hangs on your off hand's own hand point instead of its weapon point, so nothing you have drawn gets in
  the way.
- Installs and uninstalls with Vortex. The user guide, this changelog and the licence are now inside the mod's own
  folder (`bin\x64\plugins\cyber_engine_tweaks\mods\ImmersiveVRHealing\`) instead of at the top of the zip.
- MIT licence. The hand poses, sampled from the game's own heal animations, are not covered by it.
- Tested on game 2.51 with VR port 0.3.0.

## 0.1.0 (2026-12-06)

First playtest build, named Immersive Healing: MaxDoc, Bounce Back and Blood Pump gestures, buzzes, the panel beside the hand, the Mod Settings
page with the "D-pad heals" switch, and the "Detailed log" switch.
