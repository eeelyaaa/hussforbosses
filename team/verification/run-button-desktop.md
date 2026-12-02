# FIX-RUN: the fight's RUN button on desktop (gui-designer, gui-runbtn, 2026-12-02)

The manager (2026-12-01 evening): "the run button on pc kinda shows up over the chat, make it more in the middle of the left side when fighting a boss the run button. just a little lower."

## Change (run in Studio, see Results)
`src/StarterPlayer/StarterPlayerScripts/Ui/FightOverlay.lua`:
- New `FightOverlay.runTop(hudY)`: with a mouse (`Kit.isMouse()`), Run's top = max(Hud's place under the counters, screen middle height - Run height / 2, chat bottom). Chat bottom = top bar inset + 0.25 of the screen + 44 px input bar + 8 px gap (Roblox's default chat window: top left, about 0.25 tall). Touch and gamepad: returns Hud's place unchanged.
- `place()` and the Kit scale listener both use it, so a size or input-mode change re-places Run. X stays at the Hud's left edge value.
- `Ui/Hud.lua` not touched. The left slot stack (Shop/Upgrades/Pets, SPEED chip, save chip) is hidden during a fight, so the left edge's middle is free then.
New check `studio/checks/RunButtonDesktop.lua` (8 viewports: 4 desktop, 874x402, 640x300, 1024x768, gamepad layout; chat rect, fight plate, counters, Huss band, prompts, event slot, jump keep-out, any slot still showing).

## Results (run 2026-12-02 by scripter-curvesrun, edit mode, studio lock held; sync 241 files, compiled clean)
| Check | Result |
|---|---|
| `RunButtonDesktop` | **PASS 112 / 0** (8 viewports). Run's centre y vs screen centre: 1280x720 359/360, 1366x768 383/384, 1920x1080 539/540, 2560x1440 718/720; below the chat window in all four; 0 left slots showing. Phones 874x402 / 640x300 and tablet 1024x768 and gamepad: Run stays under the counters (y 60..110, 47..92, 69..128, 121..231). `runTop` works as written. |
| `HudDesktopCenter` | **PASS 192 / 0** |
| `TextFit` | **PASS 1121 / 0** (56 screens, 1272 labels) |
| `FightBackFx` | **PASS 380 PASS lines, 0 FAIL** |
| `ScreensFight` | **FAIL 505 / 1**: `small phone 640x300: F11 the TIME! stamp is clear of the Huss button and the bar and inside the screen [(384,132)-(548,178)]`. The first run of the session passed 506/0 and four later runs failed the same way, so it is timing dependent. NOT the RUN change: the stamp (`S.timeUp`, a fixed `CLOCK_W + 40` = 164 px wide plate under the fight plate, `FightOverlay.lua` line 455) at full size spans x 384..548 and the hold bar at 640x300 is x 533..569, y 149..333, so they overlap 15 px in x. The first run measured the stamp mid pop-in (smaller). Every other F-check at 640x300 passes, Run at 640x300 is (16,64)-(124,125), clear. Owner: the gui-designer (FightOverlay.lua, M5 W5 clock): shift or shrink the stamp at small widths, or measure after the pop in the check. I did not touch FightOverlay.lua. |

Check bug found and fixed while running Curves (not RUN related): `studio/checks/CheckLib.lua` "every HFB_ attribute the check set is cleared" counted `HFB_SaveOff` (the stand-in profile) as a leftover; it now ignores `HFB_SaveOff` while `HFB_AgentGuard` is true (AgentGuard was already ignored).

Status: the RUN placement is verified in Studio by the scripted checks. UNVERIFIED on screen (below). ScreensFight F11 at 640x300 is open (gui-designer).

## On-screen checks owed (UNVERIFIED)
Studio at 1280x720 and 1920x1080 (mouse), chat open and collapsed, in a boss fight: Run sits on the left edge near the screen's middle height, fully below the chat window and its input bar, clear of the fight plate, the counters and the Huss ring. After the fight the Run button is gone and the slots return. Phone 874x402 and 640x300, tablet 1024x768: Run still right under the Power/cash counters as before.
