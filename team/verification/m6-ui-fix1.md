# M6 UI-FIX-1 (redo): phones keep three slots left, three right (gui-designer `gui-m6fix1`, 2026-11-30)
G1 FAIL 1 first fix (narrow cells / Overflow to the left) was REVERSED by TEAM CALL M6-ORC-HUD in `decisions.md`: the manager's "two columns one on left one on right" holds on every size. The timing ring is not shrunk.

## What changed (`Ui/Hud.lua`, `studio/checks/ScreensM6.lua`, `ScreensM6Probe.client.lua`)
- No slot ever leaves its column: the Overflow / narrow-cell logic is gone. Phones: left UPGRADES, PETS, SHOP; right REWARDS, REBIRTH, SETTINGS (at 640 x 300 the third right cell wraps to the right column's left, as at M6 UI-0). Tablet / desktop keep the F5 rule (column stops above the holder).
- The three slot columns (`Tiles`, `TilesR`, `TilesS`) sit at ZIndex 0, under the Huss button (1) and the hold bar (2): the ring's start circle is drawn over a slot, never hidden behind one.
- Sell: the Sell column's cell loses its 8 px bar room (unused by Sell) when that is what keeps it off the holder (640 x 300: the cell was 3 px into it). Done on `gridS.CellSize` (a grid forces its cell size on its children).
- Teardown bug (`Parent property of Tile_rewards is locked`): placeNow no longer reparents anything, and counts only tiles that still have a parent; checked by destroying the gui and then changing the viewport (no error).
- ScreensM6 M1/M2 rewritten to the new rules: 3 + 3 and no `Overflow`; columns clear of counters / each other / jump keep-out; the Huss TAP area (the `Hit` button) touches no slot; the ring is drawn above the columns; every face >= 44 screen px; Sell is in its own column, left of the right column, touches no slot, not the tap area, not the ring's holder, >= 44 px tall. The probe keeps `ring` (the holder rect, read even when the button is hidden) and adds `tap`; its `hit` list now tests the tap area, not the holder.

## Result
- Sell clears the holder at 640 x 300 (after the trim): no exception to report.
- Edit-mode checks, one at a time: ScreensM6 269/0, HudViews 287/0, UiLook 376/0, UiFun 114/0 (+1 UNVERIFIED), TextFit 605/0, ScreensTutorial 6061/0, ScreensFight 506/0. Workspace attributes: `HussForBosses` and the AgentGuard only.

## On-screen list for the orchestrator (UNVERIFIED until looked at; 874x402 then 640x300)
1. Three tiles left, three right on both sizes; nothing moved across.
2. Tap the Huss button: the ring's big start circle crosses the bottom right tile (REBIRTH or SETTINGS) and is drawn OVER it, not behind it; the hold bar is still above the ring.
3. Tapping the tile under the ring's start circle still works (the holder takes no input; only the 120 px Hit area does).
4. Carry a boss: SELL just left of the right column, clear of every tile and of the Huss tap area (at 640 x 300 about 4 px above the holder's top edge).
5. 640x300: labels not cut.
