# Tutorial trail fix: extra and white slabs round the walking player (live bug)

2026-12-02, gui-designer (gui-trailfix). Live bug from the manager's phone playtest (T8 carrying the Bag Brute). Client-only; no flag.

## Causes (read from `Controllers/TutorialTrail.lua`, before the fix)
1. Dashes under/beside the player: the polyline was `{player, every route point more than PASSED_STUDS (5) away}`. Only points NEAR the player were dropped, not points BEHIND them, so a route computed a moment ago (re-laid at most every 1.2 s, and only after 6 studs of movement) kept waypoints behind a player who had walked on; the line doubled back through the player and dashes were laid at 6 studs along it, under and beside them. Dashes were also placed at fixed offsets from the player each 0.1 s, so they slid and popped as he walked.
2. White slabs: not another state. The "wave" and the idle pulse recoloured the tip WHITE, grew it 1.3x and lifted it 0.25: a dash with a black ink border, bigger and floating = the "white slab sticking up". Dashes are never rotated in code (flat lookAt), so the "tilt" is lifted slabs seen in perspective.
3. Lifted dashes: the ground ray excluded only the character, not the carried boss copy (workspace.HFB_ClientFx), other players' characters or effects, and accepted any hit within 3 studs, any normal, any CanCollide: boss parts, curb edges and pad rims raised the dash (and the player's own ground point `mine`).
4. Leftovers: a folder destroyed from outside left dead pooled parts (a Parent set on them would error).

## Fix
- Dashes are fixed on the route, counted back from the target (SPACING apart), so they do not slide; only those at least FIRST_STUDS (7) ahead of the player's nearest point ON the route (a later segment wins ties) and within MAX_AHEAD are laid. Anything within CLEAR_STUDS (5) of the player is skipped, never moved.
- One colour: tip always the arrow yellow over the ink slab. Wave and pulse only swell a dash (WAVE_GROW 1.15); no recolour, no lift (WAVE_LIFT removed).
- Ground ray excludes every player character, HFB_ClientFx (carried boss copies, effects), the first arrow and the trail; a hit counts only if solid, opaque, normal.Y >= 0.97 and within 1.2 studs of the route's height, else the route's own height. Dashes are always flat.
- Pool is dropped with a destroyed folder; `Trail.clear` already hides and destroys. T1, T5 and T8 share the code (same Trail.set path).
- Config `Tutorial.TRAIL`: FIRST_STUDS 7, new CLEAR_STUDS 5, WAVE_GROW 1.15, WAVE_LIFT and PASSED_STUDS removed.

## Checks (written; RUN STATUS below)
`studio/checks/TutorialTrail.client.lua` (installer `TutorialTrail.lua` unchanged): new `clean()` rows at T1, T5 hub, wandered, past the gate, T8 (no dash within 5 studs of the character, up-vector within 3 degrees of Y, tip yellow and ink slab ink, no other part, folder holds exactly 2 parts per shown dash); a 6 s walk toward the target at T8 with the boss granted, sampled every 0.15 s; rebuild (probeA to probeB) and `Trail.clear` leave nothing.

## UNVERIFIED
- Scripted checks: see "Run" below. Server flow checks Tutorial a-j and TutorialPhone: not touched by this change (client trail only); to run in the regression.
- On screen for the orchestrator (computer use): (1) Phone 874x402 and 640x300 emulator, T8 carrying a boss, WALK along the trail for 10 s: dashes appear only ahead, none under the feet, all yellow with black edge, all flat on the floor, the wave only swells them; (2) the same at T1 and T5; (3) walk across the curb by the path and past a plot pad: no dash lifted or tilted; (4) stop, turn around, walk the other way: the trail re-lays within about 1.5 s ahead of the new heading, nothing left behind.

## Run
NOT RUN: the studio lock was held by scripter-giantwire (queued, gave up the place; Studio MCP answers, mode stop). Run: sync, then `DevSync.run("checks/TutorialTrail.lua")`, play with HFB_SaveOff + HFB_TutorialReset + HFB_AgentGuard last, read "TTRAIL" lines. Code unexecuted: no Luau analyzer here either.
