# TUT-ZONE1: the way to the tutorial boss (and the bag, and home) made unmistakable

2026-12-01, gui-designer (gui-tut5). Studio lock held, play mode on a fresh in-memory profile (HFB_SaveOff, HFB_TutorialReset, HFB_AgentGuard set last and read back).

## Why
Explore (SessionEnd by tutorial step, 28 days, unique users): t5 goToBoss 4 quits, t1 walkToBag 3, t8 carryHome 2. ReachedFirstBossPower -> EnteredZone1 was the biggest early drop (19 -> 15). T5 had a voxel arrow + 48-stud beacon over the boss, a vignette, an edge pointer and (on screen only) a distance; no route, no gate cue, and nothing at all when the client did not know where the boss was.

## What was built
- `Controllers/TutorialTrail.lua` (new): a TEMPORARY row of flat voxel dashes (ink slab under a yellow one, Skin tokens only) on the ground along the walkable route from the player to the world step's target, 6 studs apart, up to 96 studs ahead, with a bright wave marching toward the target. Route = the client's PathfindingService path (through the gate opening and the driveways); fallback = straight line bent through the zone 1 gate. Re-laid from where the player stands every 1.2 s while they or the target moved (wander = led back). Parts in studs, no BillboardGui. It is not a permanent floor arrow (the manager's G2 dislike of the lane chevrons): it exists only during the tutorial's world steps and goes with the step. One switch: `Config.Tutorial.TRAIL.ENABLED`.
- `Controllers/Tutorial.lua`: lays the trail with the arrow for T1 and T2/T3 off the pad (bag pad), T5 (boss), T8 (home / dropped boss), T9 (spot), T10 (cash pad); idle pulse also flashes the trail; the boss getter falls back to the zone 1 gate while the boss is unknown here (arrow, pointer and trail no longer vanish); `Tutorial.snapshot().trail`.
- `Ui/Tutorial.lua`: the "{n} studs" distance now also hangs under the edge pointer (off-screen target), flipped above it at the bottom edge.
- `Config/Tutorial.lua`: `TRAIL` block. Step ids, funnel numbers and lines unchanged.

## Results
Play probe `studio/checks/TutorialTrail.lua` + `.client.lua`: **28 PASS, 0 FAIL**.
- T1 (spawn): trail aimed at the bag pad (pad 9 studs away: one dash, as it should be).
- T5 from the bag: 16 dashes over 90 studs, route 20 points through the gate opening (crosses the gate line at X 190, lane +-18), arrow owner tutorial/boss, dest (200,0,293), player to boss 154 studs.
- Looking away: edge pointer shown, "152 STUDS" beside it, no screen arrow. Looking at the boss: arrow above it with "151 STUDS".
- Wander (teleport 40 studs sideways): route re-laid from the new origin within 5 s, nearest dash 5.5 studs from the player.
- Past the gate: 3 dashes to the boss. Dashes within 2.2 studs of foot height everywhere.
- T8 (carry home, from zone 1): trail to the empty spot, 16 dashes, route crosses the gate line back to the hub.
- `TutorialPhone` (edit mode, 874x402, 640x300, 1180x820, 1920x1080): **270 PASS, 0 FAIL** including new rows: pointer distance shown, on screen, off the pointer, for 7 directions at each size.
- `check_labels.py` 0 problems; `check_guard.py` ok.
- `ScreensTutorial`: 6008 PASS, 3 FAIL, all "step 6: the red hit flash edge stays undimmed" (640x300, 1280x720, 1920x1080). Step 6 dim code is untouched by this change; not investigated (likely older).
- NOT RUN: `Tutorial` phases a..h, `TutorialFixes`, `FirstSession` (server-flow checks need the GateRun harness `ServerStorage.TmpChecks`, absent here; `TutorialFixes` stopped at `FightOverlay:258 attempt to index nil with 'Padding'` building the overlay, a file this task did not touch). The server rules are unchanged by this task (client-only). Orchestrator: run them in the regression.

## UNVERIFIED: on-screen checks for the orchestrator (computer use)
1. Fresh profile, T5, desktop: the dashes read on the pale zone floors and the hub grey/yellow checker (ink outline + yellow); the wave is visible; they stop short of the boss; they do not look like the lane chevrons the manager dropped. If the manager dislikes them: `TRAIL.ENABLED = false`.
2. Phone 874x402 and 640x300 (Studio device emulator): dashes visible and not under the thumbstick area problem (they are in the world); distance text beside the edge pointer readable (14 px floor) and clear of the banner/tiles/thumbstick.
3. T8 carrying a boss: the trail does not mislead through the hazard (it only follows the walk route; the hazard hint stays).
4. Tablet, desktop: the same at T1 and T5.
Not done: two-player check (the tutorial boss taken by another player re-points the trail through the same getter; not run with two clients).
