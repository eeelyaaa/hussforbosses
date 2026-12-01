# Fight camera: a touch further out, more of the boss's front (2026-11-30, scripter-fightcam)

The manager's words are in `decisions.md` (TEAM CALL 2026-11-30). Camera only. Looks are UNVERIFIED by eye: the orchestrator judges with computer use (`studio/checks/FightLook.lua`).

## The camera today (all of it was already named in `Shared/Config/FightCamera.lua`, which replaces `Config.Fight.CAMERA`)
SIDE_DEG 65 (turn from the player-boss line), ELEV_DEG 38, band u .30..76 and v .31..85 the boss's screen box is fitted into (BOX_PAD .06, MIN_DIST_H 1.5, AVOID_OVERLAP .04 turning SIDE up by SIDE_STEP 8 to SIDE_MAX 90 when the avatar covers the boss), FOV the camera's (70), settle 1.2 s then KEEP net. The DISTANCE is solved (bisection on the band), so it scales with boss size by itself (tier 1 about 12 studs, tier 6 about 32).
## New
`DIST_MULT 1.12` (was 1), `AZ_DEG 10` (was 0), in a marked block of FightCamera.lua. Hooks (client, Studio only, listed in `TestHooks.HOOKS` and `test-hooks.md`): `HFB_FightCamDist` multiplies the configured distance factor (1.2 = 20% further, never closer than the fit); `HFB_FightCamAz` is degrees ADDED to AZ_DEG (more = more behind the player = more of the boss's front; 40 gave a 16 to 41 degree angle). Both are read each frame, and a change re-frames within 1.2 s.

## Measured in Studio (play, stand-in profile, HFB_SaveOff; real viewport 1367x628, phone 874x402 by Fight.frameBoss with a fake camera). Angle = round from the line behind the player; margins are the smallest of u, 1-u, v, 1-v over the boss box and the avatar box (2.4 x 5.5 x 2.4); positive = all on screen
| Boss | | camera dist | angle | boss box u / v | avatar u / v | min margin |
|---|---|---|---|---|---|---|
| z1_t1 tier 1 (H 4) | OLD 874x402 | 11.7 | 64.6 | .43-.63 / .32-.83 | .20-.39 / .34-.82 | .172 |
| | NEW 874x402 | 12.8 (+9%) | 56.4 | .42-.61 / .33-.77 | .24-.40 / .38-.84 | .158 |
| | NEW real 1367x628 | 12.6 | 55.2 | .43-.62 / .34-.80 | .25-.41 / .39-.87 | .135 |
| z2_t6 tier 6 (H 14, box 8.8x18.4x17) | OLD 874x402 | 31.5 | 70.6 | .37-.61 / .33-.87 | .24-.30 / .76-.91 | .090 |
| | NEW 874x402 | 39.2 (+24%) | 53.1 | .44-.63 / .31-.76 | .35-.39 / .69-.82 | .177 |
| | NEW real 1367x628 | 36.9 | 56.2 | .42-.62 / .35-.83 | .32-.36 / .75-.89 | .107 |
Eight spots round the boss at the fight radius (874x402), worst margin: tier 1 OLD .061 / NEW .021, tier 6 OLD .138 / NEW .066: all on screen. The boss box top stays below v .31 (the fight overlay band). On screen the boss is about 12% (tier 1) and 17% (tier 6) smaller by height than before.
Walls: ray from the boss centre to the camera (everything but boss and avatar). Tier 1: clear, 0 of 8 spots behind a wall, old and new. Tier 6: an earlier run (before the final formula) hit `Workspace.Zones.Z2.Region.Guards.Room_L` 3.9 studs from the boss centre for old AND new at the live spot (6 of 8 spots both); the final run had the live spot clear and 2 of 8 spots behind a wall NEW against 0 of 8 OLD, because the camera is further out. The wall is a Guards part (maybe invisible): the orchestrator looks. Lever: lower `DIST_MULT`.
Hooks live: tier 1, distance 12.7 -> 20.1 with `FightCamDist` 1.5 (angle unchanged), angle 55 -> 41 with `FightCamAz` 40 and back when cleared (tier 6 the same: 36.9 -> 53.3, 56 -> 16).

## FightLook (for the orchestrator)
In edit mode holding the studio lock, after a DevSync sync:
```
workspace:SetAttribute("HFB_FightLook", "z1_t1")   -- optional; '<creatureId>[,titan]': z1_t1 (default), z2_t6 or z6_t6 (tier 6), "z3_t3,titan" for a Titan
require(game.ServerStorage.DevSync:Clone()).run("checks/FightLook.lua")
```
then start Play. Prints `FightLook: ready ...` in edit mode, then in play (server) `fight started` about 13 s after Play starts (10 s after the plot exists) and `FightLook: fight running (boss ..., roamer ...)` 2.5 s later, `fight alive at N s` every 15 s, and `the fight ended after N s` if it ends (a new one then starts). It sets HFB_SaveOff, arms the guard, `HFB_AutoRelease redline` (the client counters every attack so no heart is lost), `HFB_FightTimeS 120`, `HFB_RoamLife 3600`, installs `ServerScriptService.HFB_FightLookServer` (Studio only), puts the player's Power at 1/20 of the boss's (never wins), uses the zone's roamer `z<zone>_roam1`. Live tuning while it runs: set `HFB_FightCamDist` (1.2) and `HFB_FightCamAz` (20) on Workspace (the server command bar; they replicate). To end: stop Play, then `run("checks/FightLookEnd.lua")` (removes the script, clears every HFB_ attribute).
Held: seen alive at 35 s (tier 1) and about 45 s (tier 6) with no end and no heart lost; the MCP collects at most about 55 s of a play call, so 60 s was not seen end to end. The first attempt with `HFB_FightAttack false` lost the fight at about 11 s (stall hearts), hence redline. Each play's rows were collected through `run_script_in_play_mode`.
`studio/checks/FightLookProbe.client.lua` is the framing probe (installed as a StarterPlayerScripts LocalScript, removed after; rows `FLP|`, reported through Profile.TestReport `flp_n`).

End state: play stopped, probe and server script removed, 0 HFB_ attributes, lock released. Not committed.
