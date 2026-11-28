# M3-F1-1 + M3-F5-1: rarity mix and roaming bosses, server (scripter, opus, 2026-11-28)

Spec: the manager's F1 ("a common one can appear in epic etc ... rarity thing") and F5 ("bosses should be able to walk
around their region entirely not just the square they spawn on. that square shouldn't be visible"), built from
`requirements/m3-feedback-design.md` 1-2 (D) and the contract `requirements/m3-feedback-contract.md`.
Studio: **gate** (no studio lock taken, as briefed; the Studio MCP was also not connected this session).
Status: **CODE DONE, Studio UNVERIFIED**. Nothing below has run in Studio; the numbers are from a Python mirror of the
same logic (`roam_mirror.py`, scratchpad, not in the repo) and must be confirmed by `checks/Roam.lua` phase a.

## Files (game repo)
- `src/ServerScriptService/Systems/Roam.lua` (stub filled): roamers, rolls, legs, lives, holds, beaten, sends, Titan/rush API, `simulate`.
- `src/ReplicatedStorage/Shared/Roam.lua`: leg math (`at`, `legEnd`, `heading`, `walking`) + range (`groundHalf`, `range`), area (`point`, `inRect`, `segmentHits`, `pointBlocked`), `pickTarget`, `pickSpawn`, `pause`, `nextLeg`, `hash`.
- `src/ServerScriptService/Systems/Zones.lua`: the one roll `Zones.rollCreature` (+ `mixRow`, `oddsRow`, `pickHome`, `expected`); retiring pads roll the mix; `Zones.pad(roamerId)` = Roam's pad view; `markBeaten` routes roamers and records the HOME zone.
- `src/ServerScriptService/Systems/Fight.lua`: start entry only (`canStartRoamer`, `roamSpot`, `standAtRoamSpot`, `beginRoamer`, routing in `canStart`/`begin`, the `Fight.Start` handler takes `roamerId`, `local Ids`/`Roam` requires).
- `src/ReplicatedStorage/Shared/Config/Zones.lua`: `ROAM` tunables added (TRIES, TICK_S, LAG_S, HOLD_FACE, PLAYER_IN_ZONE, BOX_TOLERANCE, FALLBACK_AREA, EXTENT_FALLBACK). Bounds and weights untouched.
- `src/ReplicatedStorage/Shared/TestHooks.lua` + `team/test-hooks.md`: hooks `ForceRoam`, `RoamLife`.
- `src/ReplicatedStorage/Shared/Patrol.lua`: header only (RETIRING, callers listed).
- `studio/checks/Roam.lua` (new), `studio/checks/Zones.lua` (pad rolls may be any zone's creature now).

## How it works (server authority)
- **Roll:** home zone by `ZONE_MIX[z]`, tier by `ROLL_ODDS[z]`, any of 36. Rare Rush rows from `Config.Events.RUSH` (rows stay 100).
- **Per zone:** `z<z>_anchor` (the Common, never leaves) + `z<z>_roam1..4` (60 s lives, first lives end at 15/30/45/60 s), 30 in all. Leave: `x = true` for 0.5 s, then the next roll at a point >= 20 studs from players in the zone.
- **Legs:** server-owned, chained from the previous leg's pause end (`t = p + 0.3`), speed 5/4/3 by tier band, pause per D (>= 1.5 s, so >= 1.8 s standing at each target with the turn: BM's 0.6 s holds). Targets >= 12 studs away, >= 10 from the zone's other targets, legs cross no `HFB_RoamBlock`. Position at time T = `Shared/Roam.at(leg, T)` on both sides; only leg changes are sent.
- **Area:** the zone's `HFB_RoamArea` box (M3-F5-2) if present, else REGION on the strip frame (gate of zone n at Z 236 + 120 (n-1), along 34..114, across +/-34 of X 206, ground Y 0). The area already excludes the shoulder and the throat (hazard track). Startup prints `Roam: 30 roamers; areas 1:box|fallback ...`.
- **Fight start** (`Fight.Start { roamerId }`, `padId` still accepted): `bad` (not a live roamer) -> `dead` -> `carrying` -> `running` -> `knocked` -> `beaten` -> `ring` (flat distance to the server position, nearest over the last 0.3 s, > ground half-extent + 6 + 1.5, or > 10 studs vertically) -> `closed` (loss/run cooldown). Net's rate limit (2/s) first.
- **A fight** holds the roamer for everyone (leg `f = true, s = 0`, `b - a` points at the latest fighter); its life extends while held, at most +30 s, then it leaves even mid-fight (that fight keeps its creature and still pays). After the last fight: one pause, then it walks on (or leaves if its life is over).
- **Beaten:** anchor for `ANCHOR_BACK_S` (PadFastBack honoured), a roll once; `Zones.RoamBeaten` to the owner; `cleared` when a roll that player beat is replaced. `zonesBeaten` gets the creature's home zone.
- **Streaming:** the server makes no instance per roamer. Clients draw clones of the Persistent `Boss_*` templates (tag `HFB_Boss`); the server reads them only for box sizes (x skin `scale` for stand-ins, x `TITAN.SCALE`).

## Numbers (Python mirror of the same rules; to be confirmed by Roam.lua phase a)
| Check | Result |
|---|---|
| 10,000 rolls per zone vs ZONE_MIX x ROLL_ODDS | worst creature 0.925 pp, worst home-zone share 0.540 pp (limit 2) |
| Simulated hour, positions every 0.1 s (1,071,873 samples) | 0 outside the area |
| Standing time at each target | min 1.80 s (BM needs >= 0.6) |
| Rolls per zone per hour | 236 (D 1.5: 240, minus fight extensions) |
| `Zones.Roam` | 2.70 sends/s, 3.54 legs/s, about 348 B/s per player; 8 players about 2.7 KB/s server upload; full set about 3.1 KB once per join |
The contract's estimate was about 1.5 KB/s for 8 players; the measured rule set sends about twice that (more legs: shorter
pauses than its 5-12 s assumption). Still small. Reliable event, never over 1 KB per leg (largest leg about 120 B).

## Repo scans (2026-11-28)
`check_guard` 104 scripts, 0 without the guard. `check_skin` 0 hits, 0 lex failures. `check_streaming` 0. `check_labels` 0
problems. `check_nosteal` 4 hits, all in `studio/BuildPlots.lua` (M3-13's assert lines naming the retired lock parts; not mine).

## For the orchestrator's W3 wave gate (exact runs, each play call well under 60 s)
1. Edit mode: sync `require(game.ServerStorage.DevSync:Clone())()`; `CheckPlace.lua`, `CheckSync.lua`.
2. Install the checks (Gate `install`), then add Roam next to them:
   `local m = Instance.new("ModuleScript"); m.Name = "Roam"; m.Source = "return function(...)\n" .. game:GetService("HttpService"):GetAsync("http://127.0.0.1:34874/studio/checks/Roam.lua", true) .. "\nend\n"; m.Parent = game.ServerStorage.TmpChecks`
3. Play start; server output must show `Roam: 30 roamers; areas ...` and no `[HFB]` warning (a `HFB_RoamArea is ... REGION says` warning means the builder's box and REGION disagree: report to M3-F5-2).
4. Play calls, one each: `require(game.ServerStorage.TmpChecks.Roam)({ phase = "a" })` (rolls, the simulated hour, payload numbers; expect a few seconds), `({ phase = "b" })` (refusals, about 6 s), `({ phase = "c" })` (core loop on a roaming boss, about 15 s). Every row PASS; copy the NOTE lines (AREAS, ROLLS, LIVE) here.
5. Still pass with pads kept: `TmpChecks.Zones` a/b/c, `TmpChecks.CoreLoop` a/b, `TmpChecks.Refusals` a/b, `TmpChecks.Huss`, `TmpChecks.Punch2`.

## What M3-F5-3 (client) must know
- `Zones.Roam` `{ full?, legs }`: keep a leg per id; `c`/`v` arrive with a new roll or a full set; `x = true` = play the leave burst and drop it (the next roll comes as a new leg with `c` 0.5 s later); `f = true` = held by a fight (stand at `a`, face `b - a`). Position = `Shared/Roam.at(leg, Clock.now())`; walk with `Roam.walking(leg, now)` / `Roam.heading(leg)`.
- Ground: legs are ground points under the boss's feet (template pivot = feet). Range ring radius = `Roam.range(Roam.groundHalf(sizeX, sizeZ), ROAM.FIGHT_RANGE_PAD)` from the drawn model's box (same formula as the server; the server allows `SLACK` more).
- Send `Fight.Start { roamerId = id }`. Refusal reasons now include `beaten`. `Fight.State.padId` carries the roamer id (no separate `roamerId`/`variant` fields yet, below).
- `Zones.RoamBeaten` `{ full?, beaten = { { id, backAt? } }, cleared? }`: fade those to this player only; anchors come back at `backAt`.
- Draw from the six Persistent `Boss_*` templates (stand-ins via `Skin.creature`), client-side clones only; the pads (`Zones.Pads`, `Shared/Patrol`) keep running until you switch, then tell the orchestrator so the pad half and `Patrol.lua` can be deleted.

## Flagged to other owners (not changed)
- `Fight.State` payload (`statePayload`, not the start entry): add `roamerId` and `variant` from the fight record (`f.roamerId`, `f.variant` are set). Tech-lead / Fight owner.
- Loss knockback on a roamer (Fight.finish, not mine) pushes the player out of the fight range from the held position via the pad view; it does not check walls (a roamer stays >= 4 studs off a side wall, the push is about 10 studs). M3-22 / Fight owner.
- `Patrol.lua` callers to move: `Controllers/BossVisuals` (M3-F5-3), `studio/checks/ClientA.client.lua`, `Punch2.lua`, `CheckLib.nearBoss` (pads). `Controllers/Arrow`, `Watchers`, `Fight` (client) still look for `HFB_BossPad`.
- Builders: keep the six `Boss_*` templates (tag `HFB_Boss`, Persistent) in Workspace when the pads go (M3-17): the server reads their boxes.

## UNVERIFIED (on-screen, main session, after M3-F5-3)
Roaming bosses walk the whole zone room on a phone; no square under them; a fought boss stops and faces the fighter for
other players too; a leave and arrival burst; a zone 3 visitor in zone 1 with its badge.
