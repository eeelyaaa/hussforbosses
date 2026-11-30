# M6 UI-FIX-1: the right column clears the Huss button's holder on phones (gui-designer `gui-m6fix1`, 2026-11-30)
Fixes G1 gate FAIL 1 (`m6-g1-gate.md` section 6 item 1). The timing ring is NOT shrunk. TEAM CALL UIFIX1-1 in `decisions.md`.

## What changed
- `src/StarterPlayer/StarterPlayerScripts/Ui/Hud.lua` `place()` (now `placeNow`, wrapped by a re-entrancy guard): reads the Huss holder rect (design px: top, left, right) and, where it reaches under the right column and the whole column does not fit above it:
  1. **beside**: if the widest right-hand label fits in the room between the holder and the right edge margin, the right cells shrink to the label width (never under the 44 px face), no wrap;
  2. else **above only**: the column holds what fits above the holder;
  3. any slot without room moves to the end of the LEFT column (holder attribute `Overflow = true`, name `Tile_<slot>` unchanged, so Tutorial still finds it); the Sell slot takes the left column's first place when "left of the right column" would touch the holder.
  Desktop and tablet are unchanged (the F5 rule: whole column above the holder). `linkPad` groups by the column a slot is in now.
- Why the fallback was needed: the 14 px label floor makes SETTINGS/REBIRTH wider (about 70+ px) than the 60 px beside the holder at 874 x 402, so narrow cells alone cannot clear it there. At 640 x 300 there are 97 design px beside the holder and the labels (97) just fit.
- `studio/checks/ScreensM6.lua`: M1/M2 accept an Overflow slot in the left column, M2 also re-checks every column against the holder with Sell carried.
- `studio/checks/ScreensM6Probe.client.lua`: `ring` is now the holder rect, measured whether or not the button shows (the old read skipped a hidden button and printed "-"); adds `ringShown` and `ovf` (slots moved left).

## Result per size (edit mode, design px; holder / columns, with SHOP REBIRTH SETTINGS SELL carried)
| Size | Huss holder | Right column | Sell | Left column |
|---|---|---|---|---|
| 874x402 | (582,152)-(798,368) | REWARDS alone, (774,75)-(858,148), above the holder | (684,75)-(768,148), above the holder | UPGRADES, PETS, SHOP + REBIRTH, SETTINGS (Overflow), 2 columns (16,60)-(186,283) |
| 640x300 | (525,149)-(761,385) | REWARDS, REBIRTH, 97 wide, (761,57)-(858,249): touches the holder's edge, no overlap | in the left column (Overflow) | UPGRADES, PETS, SHOP, SETTINGS, SELL, 3 columns (16,64)-(332,256) |
| 1024x768 | (598,404)-(814,620) | 3 tall, (772,177)-(856,400) above the holder | beside it | as F5 |
| 1280x720 | (884,404)-(1100,621) | same | same | as F5 |
Fallback used: yes, SETTINGS and REBIRTH (874x402) / SETTINGS (640x300) and SELL (640x300) moved to the left column, because labels at the 14 px floor do not fit 60 px.

## Checks (Studio, edit mode, stand-in nothing: no play session was started, no profile touched)
- ScreensM6 **196 / 0** (was 182/3).  HudViews 287/0.  UiLook 376/0.  UiFun 114/0 (+1 UNVERIFIED).  TextFit 605/0.  ScreensTutorial 6061/0 (every `tile.*` hole resolves on the moved tiles).
- Column readers: ScreensZoneCard 400/0, ScreensEvent 388/0, ScreensFight 506/0, ScreensW5 166/0, ScreensB 990/0.
- Note: run checks one at a time. A `run_code` that times out keeps running and interleaves with the next check (shared Hud singletons): this made one batch look like dozens of false failures (face 39.6 px, vignette 0). Not a bug in the HUD.

## On-screen list for the orchestrator (UNVERIFIED until looked at; emulator 874x402 then 640x300)
1. 874x402: right edge shows REWARDS only; left has two columns of tiles (UPGRADES, PETS, SHOP and REBIRTH, SETTINGS). Tap the Huss button: the ring's start circle crosses no tile on the right.
2. 874x402 carrying a boss: SELL sits just left of REWARDS, above the Huss ring.
3. 640x300: right edge REWARDS and REBIRTH (labels not cut), the ring's outer start circle just reaches the tiles' left edge but does not cross them; SELL and SETTINGS in the left block.
4. Left block at 640x300 (3 columns, up to x 332): clear of the counters, of the zone card / event banner (they step aside), and of the thumb zone.
5. All tiles still look tappable (>= 44 px) and the tutorial arrow lands on REBIRTH / SETTINGS / REWARDS in their new places.
6. 1024x768 and 1280x720 look as before.
