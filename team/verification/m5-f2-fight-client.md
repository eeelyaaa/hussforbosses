# M5-F-2: the fight-back client (scripter-f2, 2026-11-28; sonnet)
Code only, no Studio run (wave rule). Everything below is UNVERIFIED until G1 runs it.

## What changed
- `Controllers/Fight.lua`: reads `Fight.Attack` (guarded: one attack at a time, `earlyAttack` if it beats `Fight.State`), keeps `current.attackMode/windupS/hearts`, and is the ONE emitter of `Controllers/FightEvents`:
  - `windup` from a Heartbeat step at `windupAt` on the SERVER clock (not on receipt), once per attack.
  - `countered`: predicted in the release's frame when Hold's `released` stamp (`meta.at`, server time) is inside [windupAt - EARLY_GRACE_S, strikeAt + LATE_GRACE_S] (mode counter); confirmed by `Fight.Attack countered` or `Punch.Result.counter` (Hold event `counter`), never raised twice per attack.
  - `hit`: predicted at strikeAt + LATE_GRACE_S when this player released nothing (`dodge`: hold open at strikeAt); cancels the open hold (`Hold.cancel("hit")`, no up sent), `Hold.hitBusy(HIT_BUSY_S)`, plays the boss `attack` move (not on the last heart: `lastHeart` plays), info `{hearts, last, holdCancelled, predicted, corrected}`; the server's `Fight.Attack hit` / `Fight.Heart why = hit` find it done, or raise it if they came first. A server `hit` after a predicted counter raises `hit` with `corrected = true`.
  - `moved` (server, or an unresolved telegraph replaced / never answered 2.3 s after strikeAt), `ended` (every `endFight`).
  - Heart handler: `why = hit` plays no second `attack`; other whys unchanged. Run, loss, win unchanged.
- `Controllers/Hold.lua`: `Hold.holding()`, `heldAt(serverT)`, `fillAt(serverT)` (F-3's strike line: the fill the bar will have at strikeAt), `hitBusy(s)`; `released` meta carries `at`; new event `counter`; `refused` carries `why`; no client Miss while `attackMode` is set (the server's stall is now an attack).
- Fight camera: `Fight.viewTans` measures the real camera's view scale with WorldToViewportPoint (fake cameras in checks keep the model), `BOX_PAD` 0.06, keep-in-view net (`KEEP_PERIOD_S` 0.2, `KEEP_MARGIN`, `KEEP_FOLLOW_S` 0.8) in `Config/FightCamera.lua`; `followCamera` is the settle loop made reusable.
- `AutoHold.lua`: unchanged (bag only; it already refuses in a fight).
- Checks: `studio/checks/FightBackClient.client.lua` (new), `FightCameraProbe.client.lua` gets a 2208 x 487 row.
- Input types: nothing new c2s; touch, mouse/key and gamepad all reach `Hold.press/release` (Input.onPunch/onPunchRelease), and the counter is judged on that release's stamp, so no input path is special.

## G1 runs (patches for others' files below)
1. Sync. Install the probe as `StarterPlayerScripts.HFB_FightBackProbe` (add `{ "HFB_FightBackProbe", "FightBackClient.client" }` to the probe list at `studio/checks/Gate.lua:87`), play, set `workspace.HFB_FightBackRun = "a"` (needs a character, no boss); read `FB|` lines / Profile.TestReport `fb_*`. Expected: 30 PASS / 0 FAIL (a 9, b 7, c 3, d 2, e 3, f 2 + 4 frame rows; `FB|summary`). Takes about 25 s: one call.
2. `FightCamera` a, a2, b, b2 (the probe now also projects 2208 x 487): expected every row PASS, including `real 2208x487` and the WorldToViewportPoint row. If the real row still fails, read `keepInView` in `Fight.log` and the `M126|setup` viewport line: say which defence moved it.
3. `SyncTest` 60/30/15 with wind-ups and the F-1 server: needs F-1; the client side asserts wind-up lateness <= 1/15 + 20 ms at 15 fps (row `e/windup-15fps`) and the counter at `SendLag 300,300` (row `d/counter-not-lagged`).
4. Scans run clean here except `check_skin`: `Skins/stub/init.lua: line 63: unbalanced '}'` is not this task's file.

## Patches wanted in others' files
- `studio/checks/Gate.lua:87`: add the probe pair above; `GateData.lua`: a `FightBackClient` row with `special` like `fightcamera` (set `HFB_FightBackRun`, wait for `fb_done`).

## On-screen list (orchestrator, phone emulator 874 x 402 then 640 x 300; `HFB_SetPower 30`, `HFB_FightWindup 2.0`, then default)
- Wind-up: the red cue appears the instant the boss starts (F-3/F-4 draw it from `windup`); the ring closes to meet the button at the strike.
- Let go inside it: COUNTER! appears in the frame of the release, not after a delay; the damage number is the server's.
- Hold through it: the bar drops at the strike (no punch), a heart goes, the boss plays its strike.
- Release too early: no COUNTER!; the boss still swings later (server 'moved' then a new wind-up).
- Fight camera on the 2208 x 487 window: the whole boss stays inside during the wind-up shake.
- Not seen by anyone yet: how it feels (the manager's playtest).

## UNVERIFIED
Everything: no Studio run. Specific risks: (1) the `windup`/`staggered` moves and the "!" block are F-4's, `hit` plays the existing `attack` move here, so if F-4's BossMoves also plays a move on `hit` it restarts the same one; (2) `info.bodyType` reads the boss model's `BodyType` attribute and is nil if there is none (Audio can derive it from `creatureId`); (3) `countered` carries no `damage` (it is raised before the beat); (4) the calibration assumes WorldToViewportPoint of a camera at the origin matches the camera's real scale; if the engine returns something else the factor clamps to 0.5 to 2 and BOX_PAD and the net still apply; (5) the 2208 x 487 failure's cause was never observed, only its symptom.
