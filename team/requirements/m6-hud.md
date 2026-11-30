# M6 UI-0 (+ A-2 first cut): two-column HUD, smaller zone card, quieter slots, no empty picture (gui-designer, 2026-11-29)
Built in code (UI-0 and the HUD part of UI-1 together, at the orchestrator's brief). Nothing run in Studio: no lock taken, no sync. Luau re-read for syntax; repo scans clean
(guard 174/0, skin 0, streaming 0, labels 0, nosteal 0, assets 280/0, analytics 0 problems).

## What the manager said -> what was built
| Words | Built |
|---|---|
| "split it between left and right... up and down instead of rows, two columns" | `Ui/Hud.lua`: slots are two vertical `UIGridLayout` columns. LEFT `Tiles` (left edge, under the counters): SHOP, UPGRADES, PETS. RIGHT `TilesR` (right edge): REWARDS, REBIRTH, SETTINGS (top to bottom). `TilesS` = the SELL slot (only while carrying), a one-cell column just left of the right column. |
| "zone entering thing a bit smaller" | `Ui/ZoneCard.lua`: first-time card 440 -> 350 wide, about 72% of the old area (icon 96 -> 76, chips 132 -> 106, name 26 -> 22, rows 24 -> 22, well y 56 -> 48); repeat banner 340 x 46 -> 290 x 42. It also keeps clear of `TilesR`/`TilesS` on the right now. |
| "button look a bit too much on some things" | TEAM CALL UI0-2 below. |
| Rare Rush reveal: empty picture | `Kit.Portrait` (new): a key with no image draws a SILHOUETTE (head cube on shoulders block) in the slot's rarity colour darkened 55% toward ink; never the blank stand-in square. Used by `Kit.celebrate` (reveal card, day-7 card, every celebrate with a portrait) and `Kit.Card`. Pets already fell back to the name. `Kit.hasImage(key)` added. |

## Layout rules (design px, root 874 x 402 at scale 1; every number scales with Kit.scale)
- Face = the 44 px touch floor (was 52); cell = face + lip 5 + label + 8 (about 73 at scale 1), pad 2. Icon <= face - 6.
- LEFT column: x = 16 (+ notch), top = counters bottom + 12, bottom limit = root height - half the thumb zone (75 px): the resting thumb stays free. Capacity = floor of what fits (3 on 874 x 402; 2 on 640 x 300). More than capacity wraps into a second column toward the centre: nothing is cut or hidden.
- RIGHT column: right edge - 16 (+ notch), top >= the counters' top, bottom <= `Kit.keepOut` jump rect y0 - 4 (the jump button's 80 px + 22 px margin + 12 px gap). Phones: pushed up to sit just clear of it. Big screens: vertically centred (clear of Roblox's player list at the very top right). Capacity as above (3 on 874 x 402; 2 on 640 x 300, the 3rd wraps to a second column at the right edge's left, top of the screen, still clear of the Huss button which starts lower).
- Huss button, hold bar, fight overlay, event slot, toasts, tutorial plate: untouched. All tiles still hide while a fight plate shows (as before), so no new fight-overlay collisions.
- Gamepad: up/down walk a column; left/right cross at the same height; SELL is the right column's first stop; the event banner button links to the first slot of each column.

## Collision map (design, to be read back by the probe; expected by construction)
| Element | Left col | Right col | Sell col |
|---|---|---|---|
| Counters (top left) | below it | far | far |
| Huss button / ring (184 px left of the right edge, 142 up) | far | right col is 16..100 from the edge, Huss starts at about 124 | 100..190: stays above the Huss ring top at 874 x 402 (col y <= 288, ring top about 200 from bottom): CHECK on 640 x 300 |
| Jump keep-out | far | bottom clamped to y0 - 4 | same y as the right col |
| Hold bar | far | far | far |
| Event slot / zone card (top centre) | card clears it (placeDx) | card clears it (new) | card clears it |
| Thumb keep-out (bottom left) | stops 75 px above the bottom | far | far |
| Roblox top bar / chat | starts below the bar | starts at the counters' top | same |

## Tutorial arrow targets whose position changed (gate: holes must land on them)
Names unchanged (`Tile_<slot>`, found recursively by `Ui/Tutorial`): `Tile_rebirth` (left stack -> right column, 2nd), `Tile_rewards` (-> right column, 1st), `Tile_settings` (-> right column, 3rd), `Tile_shop`, `Tile_upgrades`, `Tile_pets` (stay left, now stacked vertically: shop, upgrades, pets). `Tile_sell` (-> its own column left of the right column). Whether Tutorial re-reads positions on resize is for `TutorialLive` to show.

## TEAM CALL UI0-1 (reveal rule): silhouette, not a viewport
Pick: rarity-coloured silhouette. A ViewportFrame of the drawn model needs the model loaded and costs a render per card on phones; the silhouette is instant, always non-empty and reads as "who is it?" on a reveal. A creature with a drawn portrait is unchanged.
## TEAM CALL UI0-2 (button look, first cut, A-2 owns the full list)
Toned down: the six HUD slot tiles (SHOP, UPGRADES, PETS, REWARDS, REBIRTH, SETTINGS, SELL) now use the quiet stud tile (1 layer, was 2: `Kit.IconButton` takes `quiet`) and the 44 px face (was 52) so they stop out-shouting the Huss button. Fill colours, lip, icon tilt and the Huss button are unchanged. Kept full: the Huss button and primary CTAs. Not touched (A-2/UI-1 to decide from CAP (c)): tabs, close buttons, chips, rows.

## Patches wanted in others' files (BUG scripter owns these; one line each)
- `Ui/BossPanel.lua:94` `Kit.Icon(pic, "portraitZ..T..", {...})` -> `Kit.Portrait(pic, key, { ..., fill = <the well colour> })` (no blank square on the Boss panel).
- `Ui/Rewards.lua:322` and `:460` `Kit.Icon(..., portraitFor(...))` -> `Kit.Portrait(...)` (day-7 / reward tiles).
- Edit-mode checks that read `root.Tiles` for a slot that moved: `ScreensA` (line 343 fixed to a recursive find), `ScreensB:160`, `ScreensEvent:179,220`, `ScreensFight:259` (the fight check wants the right column too: `TilesR`, `TilesS`), `HudViews` / `ScreensA:179` iterate only the left `Tiles`.

## Gate runs (expected)
- Real play: install `studio/checks/HudColumnsProbe.client.lua` as `StarterPlayerScripts.HFB_HudColProbe` (strip nothing but keep the guard line as the driver does), set `workspace.HudColProbe = "read"`, read the `hudcol` TestReport at 874 x 402, 640 x 300, 1280 x 720, 1920 x 1080. Expect: `hit` = [] at all four (no overlap among counters, columns, Huss, hold bar, event slot, jump); `small` = []; `L.n` 3 and `R.n` 3 (2 + wrap on 640 x 300); `tiles` has shop, upgrades, pets, rewards, rebirth, settings; with SELL carried `S.n` = 1. Zone card up: `cardHit` false.
- `TutorialLive` walk: each hole lands on its `Tile_*` (positions above). A fight with the overlay (tiles hidden, nothing new). `HFB_EventStart rush,zone=1` reveal: the picture frame is non-empty (silhouette `Silhouette` attribute for a creature with no portrait).
- Old edit-mode `Screens*`/`HudViews` rows listed above may need the column-aware reads.

## On-screen list for the orchestrator (computer use, Studio device emulator)
1. 874 x 402 phone, no touch controls shown: left column (SHOP, UPGRADES, PETS) and right column (REWARDS, REBIRTH, SETTINGS) read as two vertical stacks; right column's bottom is clear above the jump button; nothing touches the Huss button.
2. 640 x 300 small phone: right column shows 2 + one wrapped to its left; left 2 + one wrapped; labels fit; everything >= 44 px.
3. Tablet 1024 x 768 and 1920 x 1080: right column vertically centred; left under the counters.
4. Carry a boss: SELL appears left of the right column, aligned with its first row.
5. First entry to a zone: the smaller card; it does not cover either column or the Huss button (it yields as before).
6. Rare Rush reveal for a creature with no portrait: a dark rarity-coloured silhouette, never a blank square.
7. Gamepad: d-pad up/down in a column, left/right across.
UNVERIFIED: all of it (no Studio run). The 640 x 300 Sell-column vs Huss ring clearance is the one number to read.
