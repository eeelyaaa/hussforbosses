# M6-BX: two example bases, look only (builder `builder-m6examples`, opus, 2026-11-30)

The manager (2026-11-30), on "a second base floor or extra spots": "I think I would like to see this built out before implemented. so maybe
you can build an example of what one would look like two stories tall, and another example with extra spots. and put some bosses on them so it
looks full. build it off to the side so I can see what it looks like and give feedback".

Nothing is implemented: no system, config, plot or `BuildPlots.lua` change. Two static showpieces, Studio only.
Scripts: `studio/BuildBaseExamples.lua` (re-runnable: removes and rebuilds `Workspace.BaseExamples`), `studio/RemoveBaseExamples.lua` (run before
publishing), `studio/review/ExamplesGuard.lua` (installed as Script `ServerScriptService.HFB_BaseExamplesGuard`).
State: built in the open place, **not saved** (the place is the manager's to save), not committed.

## Where it is and how to get there
- **Floor** X -170..-20, Z 254..430, top Y 0, off the hub's front-left corner. Checked clear: no part within 10 studs of it (Y -6..60), no terrain.
  Away from the lane and zones (X 78..334), the hub (X -6 and up) and the left band 2 hills (end near Z 225). Z 254..430 is inside zone 1's
  lighting band along the lane (Z 236..436), so it gets the meadow look, never zone 2's.
- Both examples face +Z, entrances on Z 390. **Example A** X -150..-100, **Example B** X -90..-40 (8 studs between the fences).
- **Getting there in play:** no hub gate faces that way, so a pair of hold-prompt pads (as the review line had): **GoPad** in the hub's front-left
  floor strip behind plot 1's fence at **(44, 0, 227)** (sign "HOLD E / BASE EXAMPLES" facing the yard), hold E 1.2 s; you land at
  **(-95, 0, 418)** facing the examples. **ReturnPad** at **(-79, 0, 418)**, to your right on arrival, takes you to the hub spawn.
  Command bar shortcut in play: `game.Players.LocalPlayer.Character:PivotTo(workspace.BaseExamples.ArriveSpawn.CFrame + Vector3.new(0, 4, 0))`.
- `BaseExamples` is one Model with ModelStreamingMode **Persistent**, so it is all there when you arrive. On a live server the guard deletes
  `BaseExamples` and itself before anything else (checked in a sandbox with no place marker, as the review line's L1 row).

## What each example shows, and the choices made
Both start from a **copy of the real plot** (Plot3, cloned, every tag, attribute and script stripped), so the ground floor is exactly today's
base: fence and through-rails, name board (it reads "TWO FLOORS" / "MORE SPOTS" where an owner's name goes), bag with its tier-1 look, bag sign,
crate, spots-full sign, spawn plate, the 17 spots with cash pads, and the plot dressing (swing tree, awning, lantern, dumbbells, bush, flowers,
bunting, bird, the two entrance planters). A studded sign in front of each (SurfaceGui sized in studs, no BillboardGui) and an R15 dummy in front
of each driveway for scale.

### Example A, "Two floors": 28 spots (17 + 11)
- An **upper deck over the back half** (plot y 45..93, so over spots 7 to 17), 1 thick, top **Y 11**, grass like the plot floor, studded.
  It overhangs the fence line by 1 so its railing stands on the plot's own fence line.
- **Brick pillars** (2 x 2) only in the 2-stud gaps between spot rows, at both sides (y 46, 66, 76) and one in the aisle centre (y 66); a
  brick beam under the deck's front edge. No pillar stands on a spot, a cash pad or the aisle's walk lines.
- **Stair**: up the middle of the aisle toward the back, **6 wide, 11 steps of 1 stud, treads 2** (about 27 degrees), arriving at the deck's
  front edge. A stepped brick cheek each side, 2 studs above each tread (low enough to see over). The aisle keeps an 8-wide lane each side of
  the stair to the front cash pads.
- **Railing** round the deck: the plot fence's own recipe (2 x 2 x 4 posts, two 1 x 1 rails), open over the stair.
- **Deck spots**: the plot's own pattern repeated upstairs: two columns of 3 (cash pad on the aisle side) and a back row of 5 (cash pad in front).
- **Headroom**: placed bosses are never drawn taller than `Config.Carry.MAX_HEIGHT` = 6 (Controllers/Base), so every tier can stand under the
  deck; no "small tiers only" rule is needed. Tallest clone under the deck: top Y 7.79 against the underside at Y 10 (2.2 clear). A player
  (about 5.5 tall) has 9 studs under the deck.

### Example B, "More spots": 27 spots (17 + 10)
- **Choice: terraced rows stepping up toward the back.** Picked over a wider plot (the 50-wide slots of the hub stay, and a third column would
  close the aisle) and over a flat third row (the back would hide behind the front). Every boss is in view from the entrance.
- Today's plot exactly as it is to the back row (spots 13 to 17), then the plot goes **34 studs deeper (126 instead of 92)**: two steps up, a
  level at **Y 3** with a row of 5 spots, two steps up, a level at **Y 6** with a row of 5. Every riser is **1 stud, the whole width (52)**, so
  you can walk up anywhere. Each row has its cash pads in front, as today's back row. Fence posts and rails on both levels, the back fence on top.
- Cost the manager should know: a 126-deep plot does not fit the hub's 92-deep plot slots. Built for real, it means a hub re-layout (or the
  terraces inside 92 by giving up depth elsewhere).

### Filled so it looks full
- **45 boss clones** from the 38 real creature models in the place (every `Boss_<id>` with a CreatureId: the 36 zone bosses, Chomp Frog's
  tutorial form and Champ Roo), about one spot in six left empty: A 23 of 28, B 22 of 27. Small ones at the front, big ones at the back and up
  top. Each faces its cash pad as `Controllers/Base` turns a placed boss, scaled as the game scales one (6 max). Two were still wider than a spot
  after that and were shrunk to 8.5 wide: z5_t2 (on A's Spot_7) and z6_t3 (on B's Spot_15). Renamed `Show_<id>`, every tag, attribute and
  script stripped, anchored, CanCollide / CanQuery / CanTouch off. Static.
- **23 cash piles** (the kit_e CashPile_S / M / B meshes from `ServerStorage.KitScratch`, white, the m6b atlas as TextureID, turned on the back-row
  pads) on about half the filled spots' pads, S, M and B in turn.

## Rows (edit mode, the build's own checks, last run 2026-11-30)
All PASS, 0 FAIL:
- creature models found to copy: 38; cash pile templates S / M / B present.
- **no overlap with existing geometry**: 0 parts within 10 studs of the floor, 0 terrain voxels; go pad and its sign overlap nothing in the hub,
  no path, track or driveway within 7.
- zone 1 lighting band (Z 236..436).
- **no leftover tags**: 0 tags, 0 attributes, 0 scripts under BaseExamples; the game's tag counts unchanged (HFB_Spot, CashPad, BagPad, Crate,
  PlotEntrance, PlotSpawn, NameBoard, SpotsFullSign, Boss, AmbSway, AmbPath, AmbLight); no Model named `Plot<n>` or `Boss_*` under it.
- **every clone anchored** and non-colliding (45); each on its own spot; no two clones' boxes overlap; under the deck every top below Y 9.5.
- **stairs walkable**: A 11 rises of 1.0, treads 2, 6 wide, last step level with the deck (Y 11); B rises 1/1/1/1/1/1, treads >= 2, 52 wide.
- guard on a live server with no marker deletes BaseExamples and itself, no error; it never reads the marker.
- **z-fight 0**: WallKit's scan, 6,842 boxes, 0 pairs touching BaseExamples (0 in the whole place).
- stud look audit: 350 parts, 344 studded, 6 smooth, 0 bad.
- `python tools/check_guard.py`: 248 studio scripts, 0 without the guard. Workspace attributes after: `HussForBosses` only.

**Part count: 777** (Example A 242, Example B 189, boss clones 314, cash piles 23, floor, pads and signs 9). Studio only, not in any zone budget.

## On-screen list for the orchestrator (UNVERIFIED until someone has looked; a subagent has no computer use)
Edit mode is enough (everything is static). Camera lines (command bar, `workspace.CurrentCamera.CFrame = ...`, FieldOfView 70):
1. Both from the arrival point: `CFrame.lookAt(Vector3.new(-95, 8, 428), Vector3.new(-95, 4, 340))`
2. A from its entrance at player height: `CFrame.lookAt(Vector3.new(-125, 6, 400), Vector3.new(-125, 6, 330))` (also at 874 x 402, the phone)
3. A from above: `CFrame.lookAt(Vector3.new(-80, 70, 420), Vector3.new(-125, 2, 340))`
4. A's stair: `CFrame.lookAt(Vector3.new(-112, 9, 372), Vector3.new(-125, 10, 345))`
5. A on the deck: `CFrame.lookAt(Vector3.new(-125, 17, 343), Vector3.new(-125, 13, 300))`
6. A under the deck: `CFrame.lookAt(Vector3.new(-118, 5, 352), Vector3.new(-130, 3, 305))`
7. B from its entrance at player height: `CFrame.lookAt(Vector3.new(-65, 6, 400), Vector3.new(-65, 6, 280))` (also at 874 x 402)
8. B from above: `CFrame.lookAt(Vector3.new(-20, 70, 420), Vector3.new(-65, 2, 320))`
9. B's terraces close: `CFrame.lookAt(Vector3.new(-65, 9, 318), Vector3.new(-65, 6, 270))`
10. Both from the side (hub side): `CFrame.lookAt(Vector3.new(-10, 14, 330), Vector3.new(-120, 6, 330))`
11. The go pad in the hub: `CFrame.lookAt(Vector3.new(60, 6, 227), Vector3.new(44, 2, 227))`
Look for: A reads as the same base grown upward in brick, not a parking garage; the deck's thin 1-stud slab and the 44-stud span between side
pillars (does it need more pillars or a thicker edge?); bosses on the deck visible over the railing from the entrance; how dark it is under the
deck; B's terraces reading as steps up, every boss visible from the entrance; the cash piles sitting on the pads; boss clones not clipping the
railing or the deck; any z-fighting the scan cannot see (mesh on part: cash piles on pad tops).
Not looked at by the builder: any of it on screen, play mode, walking the stair and terraces with a real character, the pads' prompts.

## Questions the manager's look should answer
1. Two floors or more spots, or both? Which one feels more like "my base got bigger"?
2. A: is the stair in the middle of the aisle right, or should it run along a side fence so the aisle stays open?
3. A: deck over the back half, or over the whole back two thirds? Under the deck: too dark or cramped for the camera?
4. B: are terraces worth a deeper plot (the hub would need re-laying out for 126-deep plots)?
5. How many extra spots feels right (A adds 11, B adds 10), and should they come with rebirths, the Extra Spots pass, or something new?
