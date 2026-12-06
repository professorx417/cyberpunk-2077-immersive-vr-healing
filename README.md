# immersive-healing

Heal in VR with your off hand instead of the d-pad. The equipped healing item comes out
with an off-hand grip at the center of the chest:
- the **MaxDoc inhaler** goes to the mouth;
- the **Bounce Back injector** is pulled away, armed with the trigger held, and pushed into the chest;
- the **Blood Pump** cyberware is primed with the grip and fired with the trigger.

All three share the game's one heal count. A failure (no charges, or the game refusing) buzzes on
the trigger pull.

**Status: pass 1, logging only.** The mod changes nothing in the game. It writes down what it can
read and which gestures it detects, so the real numbers can be checked before anything is built.

- **Prefix:** `ImmersiveHealing` (CET mod folder, log lines)
- **Parts:** CET Lua only, at `game\bin\x64\plugins\cyber_engine_tweaks\mods\ImmersiveHealing\`
- **Needs:** Cyber Engine Tweaks, and the Cyberpunk VR Port 0.2.7 for the hand, head and controller
  functions. The mod logs which port functions are missing and keeps running without them.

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
