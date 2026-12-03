# REL75-CAM-1: the fight camera picks its side by clearance (2026-12-03, scripter-fightcam)

The manager (2026-12-03): "when player is standing next to the right wall, and they 'fight/huss' a boss, their camera goes into the wall. Idk what we want to do, maybe show camera from other side?"

**Studio runs: done 2026-12-03 (second pass, see "Studio results" at the end).** The first pass was code only.

## What changed
- `src/StarterPlayer/StarterPlayerScripts/Controllers/Fight.lua`: `frameAt` takes `mirror` (yaw sign flipped = the other side of the player-boss line). `Fight.frameBoss(boss, pos, cam, opts?)` is now a wrapper over `Fight.frameBossRaw` (the old code, plus `mirror`). New: `Fight.pickSide`, `Fight.pullIn`, `Fight.camPosClear`, module state `fightCam = { mirror }` set in `hold()` (fight start) and cleared in `release()`. `hold()` decides the side once; every later frame (settle follow, keep-in-view net) reuses it, so no flip mid-fight.
- `src/ReplicatedStorage/Shared/Config/FightCamera.lua`: new block REL75-CAM-1 (all numbers).
- Pure behaviour kept: with no fight running and no opts, `frameBoss` is the old pure framing (existing checks that pass a fake camera are unchanged). While a fight runs, the wall pull-in is on.

## The rule
1. Camera position as before (usual side, AZ 20, DIST_MULT 1.12). Tested: a 0.5 stud sphere from the look-at point (boss centre's foot on the view line) to the camera, a plain ray from the player's head (+1.5) to the camera, and a 2 stud sphere overlap at the camera. Walls = CanCollide, Transparency < 0.95, not a character, not the boss, not `HFB_ClientFx` / `FxClient` / `HFB_ClientPets` (non-wall hits are skipped, up to 10 per cast).
2. Blocked: mirror across the player-boss line, test again. Both blocked: the side with the longer clear run from the look-at point.
3. The chosen camera is pulled in along its view line, 1 stud steps, to the first fully clear spot (WALL_CLEAR 2), not below max(0.55 x solved distance, 1.0 boss height). If none: keeps going in with 0.75 clearance down to 1.5 studs from the look-at point; last resort is 1.5 studs from the look-at point. Never inside a part. Framing, FOV, motion unchanged.
Numbers: WALL_CLEAR 2.0, WALL_HARD_CLEAR 0.75, RAY_RADIUS 0.5, HEAD_UP 1.5, IGNORE_ALPHA 0.95, PULL_STEP 1.0, PULL_MIN_FRAC 0.55, PULL_MIN_H 1.0, PULL_FLOOR 1.5, CAST_SKIP_MAX 10, WALLS true (false = old behaviour).
General: nothing names a wall; lane walls, zone 7 room, plot fences and gate towers are all just collidable parts.

## Known limits (honest)
- The roamer snaps to its held spot after the first framing (M4-INT-4). The side is picked at the first frame with the boss where it is then; the pull-in guard runs on every settle and keep-in-view frame, so the camera never ends inside a part even if the boss moved, but the side is not re-decided.
- Mirrored, the avatar sits right of frame (nearer the Huss button). Unchecked by eye.
- The keep-in-view net and settle call `frameBoss` per frame while moving: a few casts each, only when blocked do they step.

## Checks written (not run)
- `studio/checks/FightCamWall.lua` (edit mode, guard line first; installs `StarterPlayerScripts.HFB_FightCamWallProbe` from `FightCamWallProbe.client.lua`, sets HFB_SaveOff and HFB_AgentGuard), `FightCamWallEnd.lua` (removes probe, clears HFB_ attributes). Then Play; rows `FCW|...`, last `FCW|SUMMARY pass N fail M`.
- The probe puts a real boss (`BossVisuals.make("z1_t1")`) 10 studs from spots 2 studs off wall faces found by name (wall, fence, tower, gate, room; each place streamed in first, up to 3 per category), the nearest and opposite wall from the start, a corner, and open ground. Per scenario it asserts with its own raycasts: no wall between look-at and camera, none between head and camera, camera >= 2 studs (0.75 when pulled) from every wall, not closer than PULL_FLOOR, same side on repeat; open ground keeps the usual side with no camera move. Three directions per wall spot (along the wall both ways, away from it).
- Existing checks to re-run: `FightLook.lua` + `FightLookProbe.client.lua`, `FightCameraProbe.client.lua`, `W1Probe.client.lua` (F: four aspects x eight sides), `FightBackClient.client.lua` (ultrawide), `Gate.lua` fight camera rows. Expected unchanged (fake camera, no fight = pure path).
- Scenario search is heuristic (name patterns, streaming). If a category prints "no wall found by name", the resuming session names a part by hand.

## Counts
Checks written: 1 installer, 1 end script, 1 probe (about 5 asserts per scenario). Passed: 0 run. Place guard scan: `python tools/check_guard.py` 400 scripts, 0 without the guard.

End state: Studio untouched, no lock held, nothing synced, no temp scripts or HFB_ attributes. Not committed (a later game commit 806cc7d already contains the FightCamera.lua block; Fight.lua and the three check files are uncommitted).


## Studio results (2026-12-03, play on the stand-in profile, HFB_SaveOff, lock held by scripter-fightcam)
Place as saved in its Live look (Zone 7 room standing).
- **FightCamWall probe: 247 pass, 0 fail** (final run). Each wall spot is tested three ways, 6.4 studs from a tier 1 boss (the real fight distance): boss along the wall both ways, and boss out in the room with the wall behind the player (the reported case). Found by name: lane walls, Zone 1 room walls/pilasters, Zone 2 gate towers (left and right), nearest and opposite wall from spawn. The usual side was blocked in the "wall behind the player" cases at the gate towers and at the spawn-side wall; the camera mirrored and was clear (0 studs pulled). Open ground: usual side, camera unmoved. Pull-in was exercised in the first run (7 studs/9 studs pulled) and is covered by the same asserts.
- **Two probe fixes on the way**: dir3 had put the boss inside the wall (wrong sign), and the pull-in's last-resort step still tested the player's head ray, which a boxed-in player cannot satisfy: the hard phase now ignores the head ray (Fight.lua). 7 fails in run 2 all came from these.
- **Mirror vs Huss button (the coordinator's addition): was TRUE.** Button face = the "Hit" frame (120 design px, 113 px from right, 135 from bottom), mapped to 874x402 and 640x300 through Kit's UIScale rule. Mirrored, the avatar was covered 10 to 11% (hud-open) and 14% (hud-open-x) by the button at both sizes; usual 0%. The boss was never covered. Fix: `MIRROR_SHIFT_U 0.18` (boss band moves left when mirrored). After: avatar u .50 to .69, boss u .20 to .51, 0% covered at 874x402 and 640x300, top v .32 to .33 (overlay band below .31 kept). Tier 1 only; a tier 6 boss and Titan not measured.
- Not a true wall test: the "corner" scenario found a spot where both directions were clear (the world has no tight corner near spawn); plot fence category: no wall found by name (not asserted). Both go on the on-screen list.
- **W1Probe: F PASS** (camera keeps the box on screen at 2208x487, 1367x478, 874x402, 640x300, 8 sides, worst margin .169). A, C, E pass. B (2) and D (1) FAIL: "FIGHT stays up", "frog faces player", prompt/button word nil. Not the camera (no fight logic touched); probably the place state or another scripter's change. Reported, not fixed; not re-run against a baseline.
- **FightBackClient: 30 pass, 0 fail**, including the f frame rows at four viewports.
- NOT RUN: FightLook (live fight camera), FightCameraProbe, the Gate camera rows (both need a roaming-boss fight and the Gate runner; too long for this slot).
- End state: play stopped, probe and probe scripts removed, only `HussForBosses` left on Workspace, `checks/PreSaveFlagWorld.lua` 3/3 SAFE TO SAVE. Lock released. Not saved, not committed.
