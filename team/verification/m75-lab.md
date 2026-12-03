# M75-LAB: the boss lab (animator-vfx `animator-m75lab`, 2026-12-02/03 night)

Studio turn 23:53:35 to 00:07:22 (waited from 23:09). Edit mode checks plus two short play sessions (SaveOff + AgentGuard armed, stand-in profile, cleared after). The lab is LEFT BUILT. Nothing saved, nothing committed.

## What the lab is
- `studio/BuildReviewLine.lua` extended (same `Workspace.ReviewLine` Persistent Model, same scripts, driver and stands as the M2-32 line). The line now holds 50 clones: zones 1-6 (36 + the bag boss `z1_t0`), zone 7's ten (`z7_t1..t6`, `t1b..t4b`), then SPECIALS (Champ Roo, giant, Rascal Ringtail). Sources are found in the Workspace, then `ServerStorage.FlagWorld` (Z7Templates), `HFB_FlagTemplates`, `BossStandIns`. Templates are never moved (check B).
- Eight big signs (ZONE 1 .. ZONE 7, SPECIALS) above the first boss of each group, 24 studs of extra room before each group; each boss has its own name plate and "now playing" plate (studs-sized WorldLabel) and a Stand with the E hold / F next prompts as before.
- The driver (`studio/review/Driver.lua`) plays the same BossMoves path as the game; it now also plays Rascal Ringtail's own moves (`bigScary`, `dash`, `slap`, `shadowBox`).
- Pads: STEP on them (Touched, server side, 3 s debounce, no prompt; `studio/review/Guard.lua`).
  - BOSS LAB pad in the hub: the script searches flat clear floor around the hub spawn; it landed at (219.9, 0.35, 168.0), 8 x 8 studs, yellow stud plate on a dark base, sign "BOSS LAB" (12 x 3 studs).
  - In the lab, in front of zone 1: BACK TO THE HUB (returns to the hub spawn), TO ZONE 7 and TO THE SPECIALS (jump pads, 1300 studs of line is a long walk). Landing spots are 12+ studs from every pad.
- Lab is at Z -400, floor top Y 100, X -455 .. 867 (floor 1363 x 95 studs). The arrival is at (-441, 100.4, -371).

## Guard (Studio only)
Unchanged mechanism: Guard.lua purges the lab and its scripts first thing in any non-Studio server (the sandbox test in BuildReviewLine runs it, PASS); everything is under ONE Model plus 3 scripts.
`RemoveReviewLine.lua` now also clears `HFB_StartAtReviewLine`. The main session must run it before any Save to Roblox a publish could come from.

## Results (Studio)
| Run | Result |
|---|---|
| BuildReviewLine | 0 failed, 50 bosses, 2 dummies, all feet on floor, every boss id has a stand, lab clear of the map (no foreign part in its volume), hub pad flat/clear, live-guard sandbox test PASS |
| `checks/ReviewLine.lua` (new; runs Build if absent, then A built, B Remove, C Build again) | 29 PASS, 0 FAIL, run twice. B: nothing of the lab left in the DataModel, hub digest identical before the removal and after (8113 parts), 50 templates unchanged, start switch cleared |
| Z7Moves | first run 143/9 (now merged-fixed down to 148/4), after my fixes 151 PASS, 1 FAIL (below) |
| Play 1 and 2 (server script moving the character onto the pads) | hub spawn (84, 3.2, 191) -> onto GoPad -> character at (-441.4, 103, -371) in the lab; later onto ReturnPad -> (206, 3.2, 160), 2.0 studs from HomeSpawn. Client probe: z1_t1 plate read idle -> walk with its Body y moving (101.21 -> 101.14 -> 101.09); z3_t3 idle by 13 s; plates are 14.6 x 2.6 STUDS (scale, so they shrink with distance) |

Seen in play: the move warm queue runs one creature at a time, nearest first, so far bosses read "- getting ready -" for the first minute after arrival (z7 and specials were still waiting at 18 s). Zone 1 moves start at once. It is the old driver behaviour (M6-PERFF-3), now over 50 creatures. The jump pads put you next to the group you want, whose plates fill in as the queue reaches it.

## Z7Moves fixes (Shared/Moves)
- Cause for z7_t3, z7_t4b, z7_t5 (E2): the walk was planted with `Lib.plantFeet`, then Moves' corner rule found the swinging FISTS under the pad at some keys and lifted the whole Body, so the feet hung 0.04 to 0.07 H up. `Z7.groundFeet` (new in `_z7.lua`) plants with `Lib.lowAt` (the check's own call) and draws the arms up to the pad; `Z7.legWalk` uses it. Result: lowest foot 0.0000-0.0002 H, each foot planted 77 of 96. Change is in `_z7.lua` only.
- z7_t2: `sig/z7_t2.lua` now gives its own walk (the charger's walk, hind legs planted with groundFeet, fists kept off the pad). Reason: Bonk Dome's FistL / FistR hang 0.37 H above the pad at rest (arms), the old walk dipped the Body 0.37 H to "plant" them and the corner rule undid it, so the hooves floated 0.125 H. Now the hind legs: lowest foot 0.0000, planted 77 of 96, lowest corner of the whole model -0.0001 H.
- Head off its seam at rest (z7_t2, z7_t4): already fixed by the merge scripter's change; no failure in this run.
- STILL FAILING: `E2 z7_t2` ("fewest 0 of 96"): the check's `FEET.z7_t2` lists FistL and FistR as feet. They are arms 0.37 H up and cannot stand on the pad. Fix is in the check file (not mine): `FEET.z7_t2 = { "LegL", "LegR" }`; with it the row measures 0.0000 H / 77 of 96. (Stretching the arms 0.37 H down to the pad would break the model.)

## On-screen checks for the main session (UNVERIFIED: nobody has looked)
1. Hub: the BOSS LAB pad at (219.9, 0.35, 168) (about 14 studs from the spawn at (206, 3, 160); screenshot it from the spawn: yellow stud plate, dark border, sign BOSS LAB). Is it where "the middle" feels right? It is the nearest flat clear spot found; moving it = change the search origin in BuildReviewLine.
2. Walk onto it (keyboard, then gamepad stick, then touch): you land in the lab at the start of the line facing the bosses. The lab is at the hub's north (Z -400), 100 studs up, so the camera will look at the sky above the hub only when you are there.
3. In the lab: zone 1 on the left, signs ZONE n above each group, zone 7 and SPECIALS at the right end (jump pads TO ZONE 7 / TO THE SPECIALS next to BACK TO THE HUB). Plates readable from the stand, shrinking with distance, now-playing text changing every move (idle, walk, windup, attack, ... name).
4. Zone 7 (ten) and Rascal Ringtail: every move plays; look for floating feet (z7_t2 walk), arms through the floor, neon colours, big moves hitting the neighbour (24 studs between groups, `0.7 H + 6` between bosses).
5. Walk onto BACK TO THE HUB: you return next to the spawn.
6. Screenshots: none taken (no computer use).

## Removal (before ANY Save to Roblox a publish could come from)
`require(game.ServerStorage.DevSync:Clone()).run("RemoveReviewLine.lua")` (edit mode, studio lock). Removes `Workspace.ReviewLine` (floor, bosses, stands, signs, plates, dummies, hub pad, lab pads, spawn markers), `StarterPlayerScripts.HFB_ReviewLine`, `HFB_ReviewLineDriver`, `ServerScriptService.HFB_ReviewLineGuard`, and clears `HFB_StartAtReviewLine`. Verify: `require(game.ServerStorage.DevSync:Clone()).run("checks/ReviewLine.lua")` (it removes and rebuilds; for a clean place run Remove last). The Live guard in Guard.lua is a second safety, not a replacement.
Rebuild: `run("BuildReviewLine.lua")`.

## Not run / notes
- Gamepad and touch stepping on the pad: not run (same Touched mechanism; needs the main session's look).
- Full Z7Moves after the final change: run once, 151 PASS 1 FAIL (the FEET row above). Other zones' move checks (MovesM6 etc.) were NOT re-run: the change touches `_z7.lua` (used by the 11 M7.5 signatures only) and `sig/z7_t2.lua`.
- Hooks: none left (HFB_SaveOff / AgentGuard cleared, LabProbe RemoteEvent and HFB_LabProbe script deleted, Workspace attributes = HussForBosses only, mode stop).
