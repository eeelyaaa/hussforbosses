# REL-HUD-5: desktop HUD columns centred (gui-designer, gui-hudcenter, 2026-12-01)

The manager: "on desktop, put all the buttons keep them on the edges left and right, but move them centered. so they don't get covered by the players and the roblox build in chat. so just center position of the screens."

## Change
`src/StarterPlayer/StarterPlayerScripts/Ui/Hud.lua` placeNow, mouse only (`Kit.isMouse()`):
- Left block (Shop, Upgrades, Pets, and the SPEED chip on the Upgrades row): top = screen height / 2 - block height / 2, clamped between the old top (under the counters and the save chip) and the old lower limit. Slots counted by `wanted`, so a fight hiding them does not move the block; a slot leaving re-centres.
- Right column: it was centred in code already, but its lower limit was the phone's jump-button keep-out, which pushed it up on a mouse. On a mouse that limit is now the screen bottom less the edge margin, unless the Huss ring is in the column's way (then it still stops above the ring).
- Phones and tablets (touch): untouched. Edge margins unchanged. Anchored things follow (badges and the GIFT chip live in the slot holder, the SPEED chip is placed from the same top).

## Measured (studio/checks/HudDesktopCenter.lua, edit mode, screen px, stand-in payloads, 6 slots + chip + SELL/DROP)
| size | scale | left block y | left centre | right column y | right centre | screen centre |
|---|---|---|---|---|---|---|
| 1280x720 | 1.10 | 237..482 | 360 | 196..440 | 318 | 360 |
| 1366x768 | 1.17 | 252..513 | 383 | 207..469 | 338 | 384 |
| 1920x1080 | 1.65 | 356..723 | 540 | 293..661 | 477 | 540 |
| 2560x1440 | 2.20 | 475..964 | 719 | 391..881 | 636 | 720 |
Before: left block started right under the counters (y about 70); right column about 70 px higher than now at 1080. The right column's middle is 42 to 84 px above the centre because it stops above the Huss ring (TEAM CALL, REL-HUD-5): moving it lower would put the ring over the REWARDS or SETTINGS slot.
Touch (unchanged): 640x300 left y 47..187, 874x402 left y 60..283, 1024x768 left y 69..330.

## Checks (edit mode, studio lock held, synced; stand-in only)
- HudDesktopCenter (new): 192 passed, 0 failed (4 desktop sizes, 2 phones, 1 tablet: centring, edge margins, under the counters, off the top, SPEED chip level with UPGRADES, "!" badges on shop/rewards/speed on their tiles, GIFT chip anchor on REWARDS, overlaps with counters, Huss band, event slot, prompts, a slot leaving re-centres).
- SpeedChip 195/0. ScreensUp 3177/0 (smallest text 14.0 px).
- ReleaseSmallFixes 1023/0 and 1035/0 (one run 1020/3 and one 1022/1 on S3 "catcher is the top object" at phone 874x402, mouse-off layout my code does not touch; it passes on rerun and the first run after a sync at HEAD passed: timing).
- UiFun 111/3 (A6 Heartbeat in Kit, A8 badge beat x2): identical at HEAD (111/3 and 112/2), not from this change.
- TutorialPhone 184/2 (small phone 640x300 pointer right/above): identical at HEAD (184/2, 180/4), not from this change; desktop 1920x1080 rows pass.
- Gamepad (play, stand-in profile, HFB_SaveOff and HFB_AgentGuard set last and read back true/true): pass=78 fail=0 with the change (an earlier run: 77/1 on G7a, the probe-forced Skip link, timing; HEAD run: 77/0 with G7a UNVERIFIED). Probe and HFB_ attributes removed after.
Not saved, not published, not committed.

## On-screen checks (UNVERIFIED until someone looks)
Studio window at 1280x720, 1366x768, 1920x1080, 2560x1440 (mouse): both columns sit at the left and right edges, the left block's middle at the screen's middle height, the right column a little above it; nothing over the Power/cash counters, the Huss button and ring, the bottom-centre prompts; with the Roblox player list and chat open they no longer cover REWARDS or SHOP. A "!" badge on SHOP/REWARDS/SPEED follows its tile. During a fight the slots hide and nothing else moves. A phone size (874x402 or 640x300 emulator): HUD exactly as before.
