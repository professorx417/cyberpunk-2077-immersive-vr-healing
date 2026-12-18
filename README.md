# Immersive VR Healing

Heal with your hands in Cyberpunk 2077 VR. Instead of pressing d-pad up, you take the healing item from your chest
with your off hand and use it: inhale a MaxDoc at your mouth, jab a Bounce Back into your chest, or squeeze the Blood
Pump. Your controller buzzes at each step, and a small panel in the game's own style shows the item, its charges and
what to do next.

A mod for the [Cyberpunk VR Port](https://github.com/dariulone/cyberpunk-vr-port). It does nothing outside VR.

**With VR port 0.3.1 or later:** the port now has its own built-in healing, based on this mod, where you grab behind
your left shoulder. The two work side by side: grab at your chest for this mod, behind your shoulder for the port's.
This mod adds what the built-in one doesn't: the chest grab, left-handed play, the panel with your charges, a settings
page, the d-pad heal switch, and weapon-wheel switches that don't use a charge.

**Video:** [see it in action](https://youtu.be/-iYjSx2MvDs). **Nexus Mods:**
[Immersive VR Healing](https://www.nexusmods.com/cyberpunk2077/mods/41381).

## Features

- **Three healing items, three gestures:** the MaxDoc inhaler, the Bounce Back injector and the Blood Pump
  cyberware. All three use the game's own heal action, so charges, cooldowns, perks and heal amounts work exactly as
  with the d-pad.
- **The real item in your hand**, held where the game's own heal animation holds it, with matching finger poses.
- **Left-handed play:** with the VR port's left-handed controls, your right hand does it all, mirrored.
- **Buzzes at each step:** a click when you grab, a tap when it's ready, a stronger buzz when it heals, two knocks
  when it can't.
- **A panel beside your hand** with the item's name, its charges, the time to the next charge, how much it heals,
  and the next step with the game's trigger icon.
- **D-pad heal off switch:** heal with your hands only. The VR port's weapon-wheel quick heal still works.
- **Mod Settings page** for the reaches, the buzzes and the panel's size and place.
- Switching healing items on the VR port's weapon wheel no longer uses a charge.

## Requirements

- Cyberpunk 2077 (tested on 2.51)
- [Cyberpunk VR Port](https://github.com/dariulone/cyberpunk-vr-port) 0.2.7 or later (tested on 0.3.0 and 0.3.1.5)
- [Cyber Engine Tweaks](https://www.nexusmods.com/cyberpunk2077/mods/107)
- [redscript](https://www.nexusmods.com/cyberpunk2077/mods/1511)
- [RED4ext](https://www.nexusmods.com/cyberpunk2077/mods/2380)
- [Codeware](https://www.nexusmods.com/cyberpunk2077/mods/7780) (without it the panel loses the game's frame and gets
  a plain one)
- [Mod Settings](https://www.nexusmods.com/cyberpunk2077/mods/4885) (recommended: without it the mod uses its
  defaults and nothing can be changed, including switching the d-pad heal off)

## Install

Download `ImmersiveVRHealing-<version>.zip` from
[Nexus Mods](https://www.nexusmods.com/cyberpunk2077/mods/41381) (with Vortex: "Mod Manager Download") or from the
[latest GitHub release](https://github.com/professorx417/cyberpunk-2077-immersive-vr-healing/releases/latest).

**With Vortex:** close the game, drag the zip onto Vortex's Mods page (or use "Install From File") and enable it.
To uninstall, remove it in Vortex.

**By hand:** close the game, then copy the zip's `bin` and `r6` folders into your Cyberpunk 2077 folder, merging the
folders. Nothing existing is replaced; the mod only adds its own `ImmersiveVRHealing` folders. To uninstall, delete
`bin\x64\plugins\cyber_engine_tweaks\mods\ImmersiveVRHealing` and `r6\scripts\ImmersiveVRHealing`.

Then start the game in VR. The game's settings now have an **Immersive VR Healing** page (with Mod Settings). The
version you're running is in the first line of the mod's log, and the [changelog](CHANGELOG.md) lists what changed.

## How to heal

Everything uses your **off hand**, which must be empty. Put it on the middle of your chest and squeeze the **grip**
to take out the healing item you have equipped. Keep squeezing to hold it; let go and it goes back.

- **MaxDoc:** bring it to your mouth and pull the **trigger**.
- **Bounce Back:** hold the **trigger** to prime it, pull it at least 20 cm away from your chest, then jab it back in.
- **Blood Pump:** squeeze the grip at your chest to take hold of it, then pull the **trigger**.

The [user guide](docs/USER-GUIDE.md) has the details: every buzz, every setting with its default, and how to
report a problem.

## Recommended VR port settings

- **Weapon plane: unticked** in the VR port's launcher (its default). With it ticked, the Bounce Back is drawn
  see-through.
- **For the most immersion:** switch **D-pad heals** off in the mod's settings, and hide the game's d-pad heal icon in
  the VR port's in-game VR settings, HUD section: switch off **Quick slots** and **Consumables**. The panel beside
  your hand shows the charges instead.

## Known limits

- The "for N s" over-time numbers on the panel are a best guess; the instant heal and the per-second rate are exact.

## Reporting a problem

Open an issue with both log files from `bin\x64\plugins\cyber_engine_tweaks\mods\ImmersiveVRHealing\`
(`immersive-vr-healing-live.log` and `immersive-vr-healing-live.prev.log`; each game start replaces them, so copy them
first), what you did and what you expected, your VR port version, and whether you play left-handed.

## Building from source

The mod is plain CET Lua and redscript: the files under `game\` are the mod, laid out as in the game folder. See
[docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) for how it works, the checks to run before a launch, and how the release
zip is built.

## Credits

- The [Cyberpunk VR Port](https://github.com/dariulone/cyberpunk-vr-port) by dariulone, whose hand, head, haptics
  and world-panel functions this mod is built on.
- The frameworks above, by their authors.

## Licence

MIT (see [LICENSE](LICENSE)), for the mod's own code and docs. One exception: the hand poses in
`game\bin\x64\plugins\cyber_engine_tweaks\mods\ImmersiveVRHealing\modules\poses.lua` are values sampled from Cyberpunk
2077's own heal animations. They belong to CD Projekt RED and are not covered by the MIT licence.

Not affiliated with CD Projekt RED.
