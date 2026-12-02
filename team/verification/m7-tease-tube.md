# M7 W2: the Zone 7 tease and the hub meter tube (builder-m7w2, 2026-12-02)

Studio MCP, edit mode, lock held (released), synced `src/` first (249 files). Nothing saved, published or committed. Studio left in edit mode.
Quality pass: Function (this file). Look and the on-screen items below are UNVERIFIED until the orchestrator has looked.

## What was built
| File | Result |
|---|---|
| `studio/BuildZone7Tease.lua` | `ServerStorage.FlagWorld.ZONE7_TEASE`: Model `Cracks` (Atomic; 11 ink crack slabs + 11 Neon halos), Model `LooseBricks` (3), Configuration `BagSway` (data). 25 parts, 11 Neon. Nothing in Workspace; the wall is never touched. Re-run replaces its own folder only (run twice). |
| `studio/BuildMeterTube.lua` | `ServerStorage.FlagWorld.HUSS_METER`: Model `MeterTube` (Atomic, tag `HFB_MeterTube`), 21 parts, 1 Neon, tube 16 studs (TUBE_HEIGHT), centre hub (244, 174). Re-run replaces its own folder only (run twice). |
| `src/StarterPlayer/StarterPlayerScripts/Controllers/MeterTube.lua` | AUTO_START; reads `ReplicatedStorage.HussMeter`; fill in whole studs, beacon flashes on a new FilledAt, 1 s hold + 2 s drain at the rest, shake at >= NEAR_FRAC (off under Reduced motion / FxQuality 0), count on a SurfaceGui sized in studs (no BillboardGui). |

Tease design: the crack spine climbs Y 2..25 from X 201..205 with a left branch (X 191..200, Y 10..14) and a right branch (X 205..211, Y 18..21); all inside X 190..212 so it clears the pilasters (X 166..170, 214..218). Front face Z 1431.5, back Z 1433 (the checker cells' front). Halos 0.44..0.84 stud bigger, own depths. Bricks at X 196..200, 205..207, 209..211, Z 1426..1431 on the lane plate (Y 0.2), no collision, no query. The "???" strip slot is gui's.

## Checks (all edit mode)
| Check | Result |
|---|---|
| Tease sweep: end wall body found (Z 1434..1436); parts 25; Neon 11 (cap 40); bounds X 190.24..211.84, Y 0.2..25.64, Z 1426..1433.6 inside the wall run X 158..254; anchored, none collides/queries/touches; nothing in Workspace; the cracks overlap only cells, drips, base course and the invisible `End` blocker; bricks stand on ground Y 0.2 (ray); ZFIGHT 0 pairs (overlay copied in, whole-world scan of 6,493 boxes, tol 0.03, 0 pairs elsewhere) | 11 PASS, 0 FAIL |
| Tube sweep: footprint clear of any existing part (14 x 39 x 14 box, candidate 1); parts 21; Neon 1; bounds X 238..250, Y 0..25, Z 168..180; only Base, Pedestal, Posts, Panes, Cap collide; 13 studs from the track kerb; nothing in Workspace; ZFIGHT 0 pairs (scan 6,489) | 7 PASS, 0 FAIL |
| Flag off = nothing in Workspace: `workspace.FlagWorld` is nil, no `Crack_`/`Glow_`/`Brick_` part, no `MeterTube` model; the two folders exist only in ServerStorage | PASS |
| `checks/WorldHub.lua` | 26 PASS, 0 FAIL |
| `checks/World.lua` (world build set) | 40 PASS, 0 FAIL |
| `checks/WorldSky.lua` (Big Bag, 13 parts, untouched) | 15 PASS, 0 FAIL |
| `checks/WorldZ6.lua` (the end wall) | 21 PASS, 0 FAIL |
| `checks/ZoneLighting.lua` | 32 PASS, 0 FAIL |
| Controller pure functions in edit mode (`fraction`, `fillStuds`): 150/300 -> 0.5; over target -> 1; rest e=0.5 -> 1, e=2 -> 0.5, e=3.5 -> 0; 0.5 of 16 -> 8 studs | PASS |
| `tools/check_guard.py` 321 / 0; `tools/check_labels.py` 2 BillboardGui, 0 problems (mine adds none); `tools/check_skin.py` 0 hits | PASS |

Found, not mine: `check_skin` reports `Ui/FightOverlay.lua` line 790 "unclosed string" (gui-designer's half-written file). The sync did not stop on it.

Not run: play mode (the controller on a client, the flag path through FlagWorld, which does not exist yet). UNVERIFIED.

## Lines for other owners
- **Scripter D (`Systems/FlagWorld.lua`)**: (1) parent each `ServerStorage.FlagWorld.<FLAG>` child set as the contract says. (2) The Big Bag sway: while ZONE7_TEASE is on, read `Workspace.FlagWorld.ZONE7_TEASE.BagSway` attributes `Parts` (comma list of part names in `Workspace.Skyline.BigBag`), `Hinge` (Vector3), `Axis` (Vector3), `Tag` ("HFB_Sway"): for each named part set attributes `Hinge` and `Axis` and `CollectionService:AddTag(part, Tag)`; when the flag goes off, remove the tag and both attributes. `Controllers/Sway` then swings them (5 degrees, 2.4 s period, continuous: "now and then" would be a Sway change, not asked). The Big Bag's parts are never edited otherwise. (3) ZONE7 on removes the tease overlay (contract section 5). (4) The tube model is in the folder `HUSS_METER` as Model `MeterTube`; keep the tag.
- Gui-designer A: nothing needed (the tube draws numbers only). The "???" slot is theirs.

## On-screen checks owed (orchestrator, computer use; UNVERIFIED until looked)
To see the pieces in edit mode (FlagWorld is not running): run once, look, then remove:
`for _, n in ipairs({"ZONE7_TEASE","HUSS_METER"}) do local f = game.ServerStorage.FlagWorld[n]:Clone(); f.Name = "_Look_" .. n; f.Parent = workspace end`
then afterwards `for _, c in ipairs(workspace:GetChildren()) do if c.Name:find("^_Look_") then c:Destroy() end end`. (In play, `HFB_Flag_ZONE7_TEASE` / `HFB_Flag_HUSS_METER` = "on" once FlagWorld exists.)
| What | Camera (Studio command bar; set viewport to phone 874 x 402 for the second of each pair) | Should be seen |
|---|---|---|
| Hub, from the start line | `workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(206, 7, 228), Vector3.new(244, 14, 174))` | the tube to the right of the track on the lawn, between the gantry level and the glove; red fill (set `ReplicatedStorage.HussMeter` attributes in play to see it), sign facing the camera, nothing blocking the track or the gantry |
| Hub, side | `CFrame.lookAt(Vector3.new(180, 12, 196), Vector3.new(244, 14, 174))` | pedestal, glass, posts, ticks on the front, beacon; stud tops; no z-fight shimmer |
| Hub, from the gate | `CFrame.lookAt(Vector3.new(206, 12, 210), Vector3.new(244, 16, 174))` at phone size | the tube reads as a landmark at 40-60 studs (16 studs tall); the sign text is small by design (shrinks with distance) |
| Lane end | `CFrame.lookAt(Vector3.new(206, 8, 1400), Vector3.new(206, 14, 1434))` | crack climbing the end wall with a gold glow ring behind each slab, three bricks on the plate, none overlapping a pilaster; the wall beside it as built |
| Lane end, phone | same, viewport 874 x 402 | the crack and glow still read at this size |
| Lane end, side | `CFrame.lookAt(Vector3.new(180, 8, 1415), Vector3.new(204, 12, 1434))` | the slabs sit proud of the cells; a 1-stud gap behind the slabs over the missing cells is visible only from this side |
| Big Bag, from the lane | `CFrame.lookAt(Vector3.new(206, 14, 1405), Vector3.new(206, 70, 1476))` | the bag over the wall; with FlagWorld done and the flag on, it swings |
| Meter in play | play, flag on, set `ReplicatedStorage.HussMeter` attributes Count 0 -> 150 -> 270 (Target 300) | fill rises 2-stud steps, count "270 / 300", tube shakes at 270, beacon brighter; set RestUntil to now+600 and FilledAt to now: three flashes, drain over 2 s, sign shows 10:00 counting down |
Flag off (play, flags as Live): none of the above exists; the end wall is the M6 wall.

## Team calls
M7-B-1 (tube at hub (244, 174)) and M7-B-2 (sway as data) in `team/decisions.md`.
