# M7: the seventh punching bag (Strength 31 to 35)
Art-director, 2026-12-02. The manager: "add a seventh bag for levels 31 to 35 in m7" (`m7-plan.md`, added 2026-12-01). Status: **three
options; the build uses 7A Fossil Bag, PROVISIONAL, until the manager picks.** No Higgsfield; built like bags 1 to 6.

Board: `m7-look/bags/board_bag7.png`. Renders: `m7-look/bags/bags_row.png` (bags 1 to 6 rebuilt from `studio/BuildBags.lua` and the
`Dressing.bags` rows, then 7A, 7B, 7C), `m7-look/bags/bag6_vs_7A.png` (bag 6 and 7A side by side with an avatar).

## The rule it follows
The style guide's bag rule: one silhouette for every tier (a stepped octagon of slabs, 4 studs wide, hanging by an ink chain), a bag-red
band two slabs tall, and **the material comes from the zones, in zone order**. So bag 7 is Zone 7's material, and its three options are
the three Zone 7 themes (`m7-zone7-themes.md`). The default follows the theme default, Dino Studs.

## What makes 7 read above 6 at a glance (all three options)
1. **One step taller: 11 studs** (6 is 10; the row goes 8, 8, 9, 9, 10, 10, 11). Lower and upper slabs 3.5 each.
2. **A crown no other tier has:** four upright 1 x 2 x 1 plates on the cap's corners and four 1 x 1 x 1 on its edges, leaving the
   chain's column free. It changes the top edge of the silhouette, which is what reads from the yard.
3. Glow in one detail colour only, as bags 5 and 6 (Neon cubes, no light, no particles).

## The three options
| | Name | Body | Base and cap | Detail | Crown |
|---|---|---|---|---|---|
| **7A** (default) | Fossil Bag | Bone `#EFE6CF` | Tar `#4A3A3E` | Four amber Neon `#F2A93A` cubes set in the bone | Bone plates, amber Neon tips |
| 7B | Gumdrop Bag | Mint `#BDEBD9` | Berry `#8A4B6E` | White icing drips from the upper slab's top edge | Candy pink `#FF5FA2` plates |
| 7C | Grid Bag | Grid ink-violet `#2B2A4A` | Panel `#3B3A66` | Three Neon cyan `#4FE3E0` seams down the slabs | Neon cyan plates |

Honest read of the renders: 7A reads as "the next one" mostly by its height, its crown and the amber; its bone body is lighter than 6's
violet, so beside 6 it looks different more than richer. If the manager wants it to look clearly more precious, the cheapest step up is
more amber (an amber cap in place of tar). 7C reads strongest at a glance but is dark (see the Zone 7 note on the never list).

## Brief for the builder (bag 7; whoever owns `studio/BuildBags.lua`)
- `Dressing.bags[7]` (skin) for 7A: `{ height = 11, bodyT = 0, body = #EFE6CF, cap = #4A3A3E, base = #4A3A3E, d1 = #F2A93A, d2 = #EFE6CF }`
  (d1 the amber Neon cubes and crown tips, d2 the crown plates). `Models.bags[7]` the model name.
- `BuildBags.lua`: `buildTier(7)`; the tier 7 detail branch: amber cubes at body-face positions (as the render script:
  `tools/blender/concepts_m7/render_bags.py`, function `bag`, `t == 7`), the crown on the cap; the chain count recomputed (two links at
  height 11). Part count: base 5 + 4 amber + 8 crown + 4 tips + 2 chain = 23: **over the script's check of 16 parts per tier**. Either
  raise that check for tier 7 (it is one model per plot, 8 in the hub) or merge the crown into four parts (each corner plate with its
  tip as one Neon-free part and the tips dropped). The art-director prefers keeping the tips; the performance-optimizer decides.
- The checks that assert six bags, `Bag.TIER`'s clamp, `Ids.BAGS`, `Systems/BagSwap`, the feel rows and the thud sound are as listed in
  `m7-plan.md` (not art).
- The manager approves the look (this board) before it is built in; until then the build may build 7A as PROVISIONAL behind the
  milestone's flag.
