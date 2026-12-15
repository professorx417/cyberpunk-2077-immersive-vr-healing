# Immersive VR Healing 0.2.0

Heal with your hands in Cyberpunk 2077 VR. Instead of pressing d-pad up, you take the healing item from your chest
with your off hand (the hand that doesn't hold your gun) and use it: inhale a MaxDoc at your mouth, jab a Bounce
Back into your chest, or squeeze the Blood Pump. Your controller buzzes at each step, and a small panel beside your
hand shows the item, its charges and what to do next.

Thank you for trying it. Please report what feels wrong, not only what breaks.

## What you need

- **Cyberpunk VR Port 0.2.7 or later** (tested on 0.3.0 with game 2.51, and on 0.2.8 with game 2.5).
- **Cyber Engine Tweaks**, **redscript**, **RED4ext** and **Codeware**. Without Codeware the panel loses the
  game's own frame and gets a plain one.
- **Mod Settings** (recommended). It adds the Immersive VR Healing page to the game's settings, where everything
  below is adjusted. Without it the mod works with the default values, but nothing can be changed, including
  switching the d-pad heal off.

## Install

**With Vortex:** close the game, drag the zip onto Vortex's Mods page (or use "Install From File") and enable it.
Start the game in VR.

**By hand:**
1. Close the game.
2. Open the zip. It contains a `bin` folder and an `r6` folder.
3. Copy `bin` and `r6` into your Cyberpunk 2077 folder (the one that already has `bin` and `r6`), merging the
   folders. Nothing existing is replaced; the mod only adds its own `ImmersiveVRHealing` folders.
4. Start the game in VR.

This guide, the changelog and the licence are in the mod's folder,
`bin\x64\plugins\cyber_engine_tweaks\mods\ImmersiveVRHealing\`.

To check it loaded: the game's settings should have an **Immersive VR Healing** page (with Mod Settings), and the file
`bin\x64\plugins\cyber_engine_tweaks\mods\ImmersiveVRHealing\immersive-vr-healing-live.log` appears once you're in game.

## How to heal

Everything uses your **off hand**: the left hand, unless you play left-handed. It must be **empty**: a gun held with
both hands, or anything resting in that hand, stops the grab.

**Take it out:** put your off hand on the middle of your chest and squeeze the **grip**. A click buzz means you have
it. Keep squeezing to hold it; let go of the grip and it goes back. While a healing item is out, the off hand's
trigger is used for healing and doesn't aim.

**MaxDoc (inhaler)**
1. Bring it to your mouth. A short tap means it's ready.
2. Pull the **trigger** at your mouth: it heals (a stronger buzz).
- Pulling the trigger away from your mouth is a quick check: one tap if it's ready, two knocks if it isn't (no
  charges, or the game won't let you heal right now).

**Bounce Back (injector)**
1. Pull and **hold the trigger** to prime it (a tap). This works anywhere, even at your chest.
2. Keep holding, pull it at least 20 cm away from your chest, then jab it back into your chest: it heals.
- Letting go of the trigger before the jab cancels. Each dose needs a new trigger press.
- Coming back to your chest without the trigger held does nothing; pull away and try again.

**Blood Pump**
1. Squeeze the grip at your chest to take hold of it. It stays held only while you keep squeezing.
2. Pull the **trigger**: it heals.
- Letting go of the grip, or moving your hand away from your chest, lets go of it.

**The buzzes:** a click when you grab, a tap when it's ready, a stronger buzz when it heals, two knocks when it
can't. They can be switched off.

**The panel** shows the item's name, its charges (with the time to the next one), how much it heals, and the next
step with the game's trigger icon. At 0 charges it shows EMPTY and the time to the next charge in red. For the MaxDoc
and Bounce Back it floats beside your hand; for the Blood Pump, in front of your chest.

**Other changes**
- Switching healing items on the VR port's weapon wheel no longer uses a charge. Picking the item that's already
  selected still heals at once (the port's quick heal).
- The d-pad heal still works unless you switch it off (below).

## Settings (Mod Settings > Immersive VR Healing)

| Setting | Default | What it does |
|---|---|---|
| **Feel** | | |
| Vibration hints | on | The buzzes described above. |
| D-pad heals | on | Off: d-pad up no longer heals, only your hands do. The weapon wheel's quick heal still works. |
| **Where you grab and use** | | |
| Chest grab reach | 12 cm | How near the middle of your chest your hand must be to grab (6 to 25). |
| Chest spot: forward | 0 cm | Moves the chest spot forward or back if grabs are missed (-10 to 10). |
| Chest spot: height | 0 cm | Moves the chest spot up or down if grabs are missed (-15 to 15). |
| Mouth reach | 17 cm | How near your mouth the MaxDoc must be (8 to 30). |
| Bounce Back pull-away | 20 cm | How far to pull the Bounce Back from your chest before the jab (10 to 40). |
| **Panel** | | |
| Show the panel | on | The panel beside your hand. |
| Size beside the hand | 0.5 | MaxDoc and Bounce Back panel size. |
| On the inside of the hand | on | On: the side toward your other hand. Off: the outside. |
| Gap from the hand | 12 cm | How far beside the hand it floats. |
| Blood Pump panel size | 0.7 | |
| Blood Pump panel distance | 35 cm | How far in front of your hand. |
| Blood Pump panel height | 10 cm | How far above your hand. |
| **Troubleshooting** | | |
| Detailed log | off | Writes much more to the log. Leave it off unless asked for it in a bug report. |

Changes apply as soon as the game is unpaused.

## Recommended VR port settings

- **Weapon plane: unticked** in the VR port's launcher (its default). With it ticked, the Bounce Back shows
  see-through: your hand shows through it.
- **For the most immersion:** switch **D-pad heals** off (above), and hide the game's d-pad heal icon in the VR
  port's in-game VR settings, HUD section: switch off **Quick slots** (the d-pad hints, with the heal icon) and
  **Consumables** (the d-pad's consumables hint). The panel beside your hand shows the charges instead.

## Known limits

- **Not tested yet:** holstering a weapon (or the port's automatic holstering) while a healing item is out, and
  throwing a grenade while one is out.
- The "for N s" over-time numbers on the panel are a best guess; the instant heal and the per-second rate are exact.
- If you switch healing items in the inventory and press d-pad up within one second, that one d-pad heal is skipped.

## Reporting a problem

Please send:
1. **Both log files** from `bin\x64\plugins\cyber_engine_tweaks\mods\ImmersiveVRHealing\`:
   `immersive-vr-healing-live.log` (this game session) and `immersive-vr-healing-live.prev.log` (the one before). Each
   game start replaces them, so copy them before starting the game again.
2. Which item you had, what you did, and what you expected.
3. Your VR port version, and whether you play left-handed.

## Uninstall

**With Vortex:** remove the mod in Vortex.

**By hand:** delete these two folders from your Cyberpunk 2077 folder:
- `bin\x64\plugins\cyber_engine_tweaks\mods\ImmersiveVRHealing`
- `r6\scripts\ImmersiveVRHealing`

The mod writes its log files into its own folder while you play, so after removing it with Vortex that folder may
stay behind with only the logs in it. It's safe to delete.
