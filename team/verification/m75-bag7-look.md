# M75-BAG7B evidence (builder, 2026-12-02): Fossil Bag (look 7A, PROVISIONAL)

Studio turn 21:54 to ~22:08 (lock builder-m75bag7, released). Look UNVERIFIED on screen (no computer use in a subagent).

## What changed
- `studio/BuildBags.lua`: tier 7 built when `Dressing.bags[7]` exists (`HAS7`); tiers 1..6 code path unchanged. Tier 7: 5 slabs (11 studs, 3.5 slabs), 4 amber Neon cubes (Amber1..4), crown (CrownPost1..4 1x2x1, CrownTip1..4 amber Neon, CrownEdge1..4 1x1x1), chain 2 links = 23 parts. Model name `Models.bags[7]`, else `Bag_Fossil`. Plots still clamp to tiers 1..6 (the swap is BagSwap's, flag-gated).
- `Skins/brickbrawl/Dressing.lua` and `Skins/stub/init.lua`: `bags[7]` row `{ height 11, body #EFE6CF, cap/base #4A3A3E, d1 #F2A93A, d2 #EFE6CF }`.
- `studio/checks/BagLook7.lua` (new, edit mode). TEAM CALL M75-BAG7B-1 in `team/decisions.md` (23 parts; +10 a bag over tier 6; worst case 184 vs 104; outside WorldHub's 960).

## Results (edit mode)
- BuildBags 0 failed: tiers 1..6 parts 8/9/10/11/9/13 (<=16), tier 7 23, body 11.0 centred, 8 Looks placed, stud audit 67 studded 0 bad 0 fractional, ZFIGHT 6551 boxes 0 pairs, tier 7 worst case 184 <= 184.
- BagLook7 PASS (0 failed): template Tier 7, ServerStorage only, anchored/no collide, 8 Neon all amber, pivot origin and chain top 7.5 for all tiers, crown 12, stud audit, z-fight 0 (6504 boxes), BAG7 off rows, bags 1..6 hash identical before/after (3514410216-208728237-1682276718-2044224958-3524194067-3352530183). The first run had a FAIL from an over-broad name match (zone 7 dressing has amber / crown-named pieces); fixed to the bag's own parts, rerun PASS (hash restored by hand from the first snapshot).
- WorldHub 25 passed (plots 912 <= 960, 64 bag parts apart); CheckSkin 13 passed; CheckPlace 0 failed; `check_guard.py` 387 scripts 0 without the guard.
- Flag-off proof (static): `Config.Bag.tierMax(false)` 6, `TIER(35, 6)` 6; plot Looks all Tier 1; 0 tier 7 models and 0 bag crown/amber parts in Workspace, 0 in ReplicatedStorage. The play proof (flag off at Strength 31+ shows tier 6; on shows 7) is scripter D's `checks/Bag7.lua`, NOT RUN by me.

## NOT RUN
Play mode (BagSwap with the real template, Bag7.lua W rows); SetStreamingModes / SeatOnHills order (BuildBags was rerun on the existing place; nothing in them changed).

## On-screen checks owed (main session, computer use)
1. Edit mode: set plot 1's `BagTier` look to tier 7 (or clone `ServerStorage.BagModels.Bag_Fossil` to the plinth frame) and view at 874x402 and desktop beside `team/requirements/m7-look/bags/board_bag7.png`: bone body, tar base and cap, red band, four amber cubes, crown of four posts with amber tips plus four edge plates, chain visible through the crown gap, 11 studs (one step above bag 6).
2. Beside an avatar and bag 6 (`bag6_vs_7A.png`): reads as the next bag at a glance; crown changes the top silhouette.
3. Amber cubes stick out 0.5 stud on the faces toward x=-2 (player side), z=2 and z=-2: confirm they are not hidden by the plot fence from the default camera.
## Lines for others
- M75-SETUP Models.lua: add `bags[7] = "Bag_Fossil"` (brickbrawl) and the stub's `"Bag_t7_stub"` row; BuildBags works with or without it.
