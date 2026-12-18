# The Nexus Mods page

The text for the mod's Nexus page, https://www.nexusmods.com/cyberpunk2077/mods/41381 (published 2026-12-14), kept
here so it changes with the mod. Nexus uses BBCode, not Markdown: paste the
blocks below as they are.

## Brief overview (the 350-character field)

329 characters:

```
Heal with your hands in Cyberpunk 2077 VR. Take a MaxDoc, Bounce Back or Blood Pump from your chest with your off hand and use it: inhale it at your mouth, jab it into your chest, or squeeze. Buzzes at every step, a panel with your charges, a switch to turn the d-pad heal off, and left-handed support. For the Cyberpunk VR Port.
```

## Requirements (Nexus's own requirements section)

Nexus mods (add them by name in the requirements editor):
- Cyber Engine Tweaks (mods/107)
- redscript (mods/1511)
- RED4ext (mods/2380)
- Codeware (mods/7780). Note: "Without it the panel gets a plain frame instead of the game's."
- Mod Settings (mods/4885). Note: "Optional, recommended: the settings page. Without it the defaults are used."

Off-site requirement: Cyberpunk VR Port, https://github.com/dariulone/cyberpunk-vr-port. Note: "0.2.7 or later; tested on
0.3.0 and 0.3.1.5."

## Description

```
[size=5][b]Immersive VR Healing[/b][/size]

Heal with your hands in Cyberpunk 2077 VR. Instead of pressing d-pad up, you take the healing item from your chest with your off hand and use it: inhale a MaxDoc at your mouth, jab a Bounce Back into your chest, or squeeze the Blood Pump. Your controller buzzes at each step, and a small panel in the game's own style shows the item, its charges and what to do next.

A mod for the [url=https://github.com/dariulone/cyberpunk-vr-port]Cyberpunk VR Port[/url]. It does nothing outside VR.

[b]With VR port 0.3.1 or later:[/b] the port now has its own built-in healing, based on this mod, where you grab behind your left shoulder. The two work side by side: grab at your chest for this mod, behind your shoulder for the port's. This mod adds what the built-in one doesn't: the chest grab, left-handed play, the panel with your charges, a settings page, the d-pad heal switch, and weapon-wheel switches that don't use a charge.

[youtube]-iYjSx2MvDs[/youtube]

[size=4][b]Features[/b][/size]
[list]
[*][b]Three healing items, three gestures:[/b] the MaxDoc inhaler, the Bounce Back injector and the Blood Pump cyberware. All three use the game's own heal action, so charges, cooldowns, perks and heal amounts work exactly as with the d-pad.
[*][b]The real item in your hand[/b], held where the game's own heal animation holds it, with matching finger poses.
[*][b]Buzzes at each step:[/b] a click when you grab, a tap when it's ready, a stronger buzz when it heals, two knocks when it can't.
[*][b]A panel beside your hand[/b] with the item's name, its charges, the time to the next charge, how much it heals, and the next step.
[*][b]D-pad heal off switch:[/b] heal with your hands only. The VR port's weapon-wheel quick heal still works.
[*][b]Left-handed play:[/b] with the VR port's left-handed controls, your right hand does it all, mirrored.
[*][b]Mod Settings page[/b] for the reaches, the buzzes and the panel's size and place.
[*]Switching healing items on the VR port's weapon wheel no longer uses a charge.
[/list]

[size=4][b]How to heal[/b][/size]
Everything uses your [b]off hand[/b], which must be empty. Put it on the middle of your chest and squeeze the [b]grip[/b] to take out the healing item you have equipped. Keep squeezing to hold it; let go and it goes back.
[list]
[*][b]MaxDoc:[/b] bring it to your mouth and pull the [b]trigger[/b].
[*][b]Bounce Back:[/b] hold the [b]trigger[/b] to prime it, pull it at least 20 cm away from your chest, then jab it back in.
[*][b]Blood Pump:[/b] squeeze the grip at your chest to take hold of it, then pull the [b]trigger[/b].
[/list]
The full guide, with every buzz and every setting, is the README.md inside the mod's folder.

[size=4][b]Install[/b][/size]
[b]With Vortex:[/b] close the game, then install with Vortex and enable the mod. To uninstall, remove it in Vortex.
[b]By hand:[/b] close the game, then copy the zip's [i]bin[/i] and [i]r6[/i] folders into your Cyberpunk 2077 folder, merging the folders. To uninstall, delete [i]bin\x64\plugins\cyber_engine_tweaks\mods\ImmersiveVRHealing[/i] and [i]r6\scripts\ImmersiveVRHealing[/i].
Start the game in VR. The game's settings now have an [b]Immersive VR Healing[/b] page (with Mod Settings).

[size=4][b]Recommended VR port settings[/b][/size]
[list]
[*][b]Weapon plane: unticked[/b] in the VR port's launcher (its default). With it ticked, the Bounce Back is drawn see-through.
[*][b]For the most immersion:[/b] switch [b]D-pad heals[/b] off in the mod's settings, and hide the game's d-pad heal icon in the VR port's in-game VR settings, HUD section: switch off [b]Quick slots[/b] and [b]Consumables[/b]. The panel beside your hand shows the charges instead.
[/list]

[size=4][b]Known limits[/b][/size]
[list]
[*]The "for N s" over-time numbers on the panel are a best guess; the instant heal and the per-second rate are exact.
[/list]

[size=4][b]Reporting a problem[/b][/size]
Please post in the Bugs tab with both log files from [i]bin\x64\plugins\cyber_engine_tweaks\mods\ImmersiveVRHealing\[/i] ([i]immersive-vr-healing-live.log[/i] and [i]immersive-vr-healing-live.prev.log[/i]; each game start replaces them, so copy them first), what you did and what you expected, your VR port version, and whether you play left-handed.

[size=4][b]Source[/b][/size]
The source is on [url=https://github.com/professorx417/cyberpunk-2077-immersive-vr-healing]GitHub[/url], MIT licence. One exception: the hand poses are values sampled from Cyberpunk 2077's own heal animations; they belong to CD Projekt RED and are not covered by the MIT licence.

[size=4][b]Credits[/b][/size]
[list]
[*]The [url=https://github.com/dariulone/cyberpunk-vr-port]Cyberpunk VR Port[/url] by dariulone, whose hand, head, haptics and world-panel functions this mod is built on.
[*]Cyber Engine Tweaks, redscript, RED4ext, Codeware and Mod Settings, by their authors.
[/list]
Not affiliated with CD Projekt RED.
```

## Notes for the page

- **Video:** https://youtu.be/-iYjSx2MvDs, embedded in the description (`[youtube]-iYjSx2MvDs[/youtube]`); also add it
  under the page's Videos tab so it shows in the media strip.
- **Category:** probably "Gameplay" (or "Miscellaneous" if there's no VR category).
- **Version:** 0.2.0, the file `ImmersiveVRHealing-0.2.0.zip` from the GitHub release. Main file.
- **Permissions:** the source is MIT, so reuse is allowed with credit; set Nexus's permission options to match.
