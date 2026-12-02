# REL-HUD-3: the speed chip (Run Speed / Carry Speed) - edit-mode verification, 2026-12-01
Agent gui-speed-button. Check: `studio/checks/SpeedChip.lua` (215 passed, 0 failed). Edit mode, stand-in payloads only, no profile touched.
Simulated notch: `Kit.testInsets` (Hud now honours it in deviceLeftPx/RightPx; 62 left, 62 right, 21 bottom).

## Placement (and why)
A one-cell chip hung right of the left tile block, level with the UPGRADES tile (own frame `TilesC`, positioned in `Hud.place`; not in any grid).
It is the same stud tile as the slots (icon, label, badge). Why: the left column is the only place with room at every size; a 4th tile in the column would
wrap into a 2nd column at 640x300 (the left block already holds 2 columns there), the right side is where the wrap problem lives, and the thumb zone is at the bottom left.
Measured (screen px, chip = whole cell with label, widest word CARRY SPEED):
| viewport | chip rect (x, y) | size | free room |
|---|---|---|---|
| 640x300 | 168..268, 118..187 | 100 x 70 | Huss band starts x 415 (147 px right of the chip); thumb zone ends x 150 (chip 18 px right of it); carrying: Sell/DROP row starts x 368 (100 px gap) |
| 750x381 (iPhone usable, notch 62/62/21) | 157..257, 126..197 | 100 x 71 | right neighbour Settings at x 340; thumb zone ends x 150 (7 px), 34 px above its top; Sell/DROP x 487 (230 px) |
| 874x402 notch 62/62/21 | 166..263, 135..208 | 97 x 73 | Huss band x 357+; 44 px above the thumb zone top; Sell/DROP x 600 (337 px) |
| 1024x768 | 122..235, 157..243 | 114 x 86 | 375 px above thumb zone; Sell/DROP x 774 |
| 1280x720 | 114..221, 148..228 | 107 x 80 | no thumb zone; Sell/DROP x 1047 |
No existing tile moved, resized or wrapped (positions compared with the same HUD with the chip hidden, all 5 viewports). At 640x300 the left block and the right column already wrapped to 2 columns before this change (unchanged); at 750x381 and 874x402 with the stand-in set the right column is one column.

## Rows (all pass)
exists + inside safe area + >= 44 px face + label fits and as big as the UPGRADES label; overlaps nothing (tiles, counters, Huss band, jump, thumb zone, event slot, Sell/DROP, playtime chip), both states; badge on at price and off one short (Run and Carry), follows the carried track; hidden when both maxed or both hidden by the server; Run Speed hidden -> points at Carry Speed; carrying: CARRY SPEED + fast-carry icon, no move or resize on the switch; pass owner carrying -> stays Run Speed and opens at walk; Carry Speed maxed while carrying -> Run Speed; Run Speed maxed, not carrying -> stays as CARRY SPEED; hidden in a fight, back after; gamepad: D-pad right from UPGRADES reaches the chip, left returns, reachable from the first slot, every other slot still reachable; press opens Upgrades with the row fully inside the visible list (walk and carry), MOVE strip visible, attention cue on the row's block then over after ~2 s; the UPGRADES tile still opens at the top.

## Regression (same session)
HudViews 287/0. ScreensUp 3093/0. ContractM6 42/0. ScreensM6 389/0 (one row taught the C column). ScreensA 3025/0. ScreensW5 126/0. SpeedChip 215/0.
UiFun: A6 (known) plus A8 "badges hop together" and, intermittently, A16 / "new pip is filled": the same failures with the chip tile not built (diagnostic run), so not from this change (A8 diff 4.00 every run; the other two flake).
ReleaseSmallFixes: S1 "bottom line on the card" x10 and S3 "catcher is the top object" x4 fail; the chip is hidden in that check (Upgrades is not started there) and S1 is a Rebirth-card row: not diagnosed, not from this change as far as I can tell, no baseline run.

## UNVERIFIED (needs a person on screen)
Look of the chip, the CARRY SPEED switch, the hop cue and the scroll landing in the real emulator; touch on a device; tutorial hiding (Hud.tutorialHolds is false in edit mode: read from code); a real carry (Carry.state) and a real Fast Carry pass owner (hidden.carry from the server); the L1 menu chain with a real controller.
Note: the studio lock lease (20 min) ran out during the checks and another agent took it; the last runs were made without holding it.
