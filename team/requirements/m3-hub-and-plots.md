# M3-C: the full hub and the 8 plots, to `base-layout/`
Tasks M3-12, M3-13 (builder, sonnet), M3-22 (scripter, sonnet). Quality pass: **Function**, then Look at M3-23.

## The brief (the pack, as written)
`pack/base-layout/base-layout.md` is the spec (sections 2 to 5 and the 15 TEAM CALLs of section 8) and `build-plan.md` M3 "Built, World". Built as given: the walled yard 412 x 234 inside (back and side walls 16 tall, front wall 4 tall with the 36-wide gate opening and invisible blockers to 10), 8 identical plots in a U (4 back, 2 each side, one template turned to face the yard, never mirrored; fence, kerb white), per plot: name board, bag frame, plinth, bag pad and bag sign, lock pad and lock board, delivery crate and spots-full sign, 17 spot positions (two columns, an aisle, a back row; cash pads on the aisle side; ghost outlines for locked rebirth spots; the two pass spots absent until owned), lock shield walls, a spawn facing the bag; the track and white start line; the fallback spawn; scenery in the back corners and along the front wall. Everything on the 1-stud grid with the M3-11 stud look. Fill order 1, 8, 4, 5, 2, 7, 3, 6.

## Goal and player outcome
The real base: every plot is a place you can own, with its bag, boss spots, crate and lock, and you can see zone 1's first pads over the front wall.

## Work and who
| Id | Task | Owner | Model | Inputs | Owned files | Depends on | Checks | Evidence |
|---|---|---|---|---|---|---|---|---|
| M3-12 L | `studio/BuildHub.lua` (guard line first, re-runnable on an empty place): the yard, walls and blockers, track, start line, lane arrows in the yard, fallback spawn, back-corner and front-wall scenery from the Brick Meadow dressing table, zone 1 arch (two-line sign). Every measure that differs from the layout is reported with the measured run times. Removes the greybox slice it replaces (`BuildSlice`) and the strip pieces it makes redundant, keeping the test strip only if a check needs it | builder | sonnet | `base-layout.md`, `style-guide.md` section 4 and the hub text, `Skins/brickbrawl/Dressing`, M3-11 helper | `studio/BuildHub.lua`, `studio/lib/Hub*.lua`, `Skins/*/Dressing.lua` hub rows | M3-11 | counts per the M3 exit check (4 walls 16/16/16/4, gate opening, track, start line); `ZFIGHT` 0 pairs; sizes within 2% | `verification/m3-12-hub.md` |
| M3-13 L | `studio/BuildPlots.lua`: the plot template placed 8 times in the U at the positions in `base-layout.md` section 2; each with 1 bag pad, bag frame, name board, plinth, bag sign, 1 lock pad, 1 lock board, 1 shield (walls), 1 crate, 1 spots-full sign, 17 spot positions with cash pads on the aisle side, ghost outlines for the rebirth spots, a spawn facing the bag; named and attributed so `Systems/Plots` and the client find them (plot attribute `BagTier`, spot names as M1/M2). The plot's name board and bag frame stay under 4 studs where they stand in front of the bag pad (the carryover: the layout's "nothing over 4 studs" rule) | builder | sonnet | `base-layout.md` sections 3 and 4, M2 `Systems/Plots`, `Base` and client `Base.lua` names | `studio/BuildPlots.lua`, `studio/lib/Plot*.lua`, `Skins/*/Dressing.lua` plot rows | M3-12 | 8 plots, 17 spots each, 1 of each piece per plot, every spawn faces its bag; `Base`, `Steal`, `Shield` checks pass on plots 2 to 8 (not only plot 1) | `verification/m3-13-plots.md` |
| M3-22 L | Wiring carryover for the hub: plot fill order 1, 8, 4, 5, 2, 7, 3, 6 re-checked on all 8; the owner's catch radius against `base-layout.md` section 5 for the corner neighbours (plots 2 and 3, 6 and 7); raycasts and fight-spot checks exclude fence, wall and invisible-blocker parts by name or tag (CanQuery is not enough); a fight spot near a wall is exercised on a zone with a wall near a pad; the walk to the gate from all 8 bag pads timed | scripter | sonnet | M3-12, M3-13, `Systems/Plots`, `Zones`, client `Fight.lua`, `m2-carryover.md` World rows | `Systems/Plots.lua` (fill order only), `Shared/WorldTags.lua` (new), the raycast sites in client `Fight.lua`/`Carry.lua`, `studio/checks/Plots8.lua` | M3-13 | `Plots8`: fill order, catch radius, no ray hits a blocker, a fight near a wall frames both | `verification/m3-22-plots-wiring.md` |
| M3-43 L | The layout's M3 exit check measured: from all 8 bag pads the walk to the gate, the run to zone 1's fixed pad, the carry home with and without Fast Carry against the table (8.7 to 11.0 s; run 11.4 to 13.7; carry 15.2 to 18.3); the sight line over the 4-stud front wall from every bag pad to the fixed pad's number and the windmill; world sign text sizes on a phone (letter height at least distance / 20; buttons at least distance x 0.153); an invisible blocker keeps a player out of every fence and over the front wall; the lane corridors leave a carrier no way round a hazard (with M3-14) | builder | sonnet | M3-12 to M3-14, `studio/checks/GreyboxMeasure.lua` | `studio/checks/HubMeasure.lua` | M3-13, M3-14 | the table above; screenshots at phone size are `UNVERIFIED` for the main session | `verification/m3-43-hub-measure.md` |

## Acceptance criteria
1. The hub and plots match the layout in the scripted counts and within 2% in sizes; every change is reported.
2. All of the M2 base, steal and shield checks pass on every plot, not only plot 1.
3. Run times gate to gate and base to the fixed pad are inside the layout's table; the sight line holds from all 8 bag pads.
4. `UNVERIFIED` until the main session looks: the sight line and sign text at 874 x 402, the camera pull-in at the bag.

## Not asked for (do not build)
Shared stands or a safe zone; mirrored plots; a different plot count; new spot types; rebirth spots beyond the brief; plot customisation; a hub roof or interior; anything the layout's section 9 lists as optional.

## Changed by the manager's direction, for the M4 review (builder, 2026-11-26, M3-12c)
The manager's words (2026-11-26, spec): "make sure your taking notes of the map. the walls, the lobby, the fenced area. I like the tall walls and style". Read: `vault/observations/2026-11-26-{throw-food-for-animals,steal-an-egg,escape-tsunami-for-brainrots}.md` (tall studded walls enclosing the play space; a walled lobby; low studded fences around pens/plots; floor arrows). Principles only; no layout, model or asset copied.

| Pack says (`base-layout.md` section 2 and 8) | Built | Why |
|---|---|---|
| Back and side walls 16 tall | **24 tall** (about 5 avatars; the references are 5 to 8) | "I like the tall walls" |
| Front wall 4 tall so every plot sees zone 1's first pads, the windmill and the fixed pad's Power number over it | **24 tall, same as the others**; the 36-wide gate is the only way out and the only view out | The lobby reads as one enclosed space like the references; also removes the jump-over by being taller than any jump |
| Gate pillars 4 x 4 x 16, lintel 4 tall at Y 12..16 | Pillars 24 tall; lintel unchanged at Y 12..16; a **header** Y 16..24 fills the opening above the lintel | Arch flush with the wall top |
| Invisible blocker on the front wall line to 10 | Kept (14 tall, 4 thick) under the 24-tall wall; BuildSlice counts them | Belt and braces; costs nothing |
| Sight line from every bag pad over the front wall to zone 1's fixed pad | **Gone over the wall; only through the 36-wide gate** | Consequence of the row above. **M4 review: the manager decides** whether the front wall stays tall (first session then needs the arrows and the sign to lead out) or drops back to 4 with a stepped top. Reverting is one constant: `FRONT_H` in `BuildHub.lua` |
Plots stay where the pack puts them. Plot fences (M3-13) are LOW studded fences (waist high, the references' "this space is yours") and the walls the tall "the world ends here"; BuildPlots must keep fences well under the wall. Not done: the references' stepped grass overhang on the wall top (the 1-stud grass band stays), floor colour changes (the track, kerbs and 3 chevrons already lead to the gate).

## Changed by the manager's direction, for the M4 review (builder, 2026-11-28, M3-12d / M3-13: the world look)
Source: the manager's "I like the tall walls and style", "we need to use the stud texture that roblox games all use"; spec `requirements/m3-world-look.md` (its section 9 lists the pack differences). Built values and the extras the jump test forced:
| Spec / pack | Built | Revert |
|---|---|---|
| Hub 412 x 234, walls 16 / 4 (pack), 24 (M3-12c) | 412 x 216 (Z 18..234), walls 40, 8 x 8 two-tone proud block checker, 3-deep grass cap, merlons, drips, pilasters every 48 | `BuildHub` `Z0`, `WALL_R` |
| Fence 3 tall kerb-white every 4 | wood posts 2 x 2 x 4 every ~8, two rails; entrance posts 12 tall with the name board 16 x 4 in front | `BuildPlots` fence block |
| Fence blockers to 10 | 30 tall (the bag is a staircase) | `blk` height |
| (not in spec) | 10 invisible keep-off shells (terrace 1 and stack 1 sides) and 3 invisible 2-deep wall guards | `KeepOff` block in `BuildHub` |
| 17 spots per plot | 17 `Spot_k` + 17 `CashPad_k` built (11 to 15 ghosts, 16 and 17 pass spots: the client draws them by `Unlocked`) | |
| Lock pad, lock board, shield | not built (F8) | |
