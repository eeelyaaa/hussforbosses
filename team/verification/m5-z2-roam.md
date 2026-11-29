# M5-Z-2: the roam server for the new zones (scripter-z2, opus, 2026-11-28)

Spec: the manager's G7 ("zones/regions should be longer and maybe little wider. not necessarily as much bosses in each
area. maybe just a few and if captured it respawns"), `requirements/m5-design.md` section 2 (and 3, 7), `m5-economy.md`
sections 4, 9, 10, 11, `m5-contract.md` section 3, `verification/m5-c1-contract.md` (the flip). Plan row M5-Z-2.
Studio: **not run** (W1 rule: only Z-1 holds the lock; every run below is G1's). Repo: the game repo only. Nothing committed.

## What changed
| File | Change |
|---|---|
| `Config/Zones.lua` | **`M5_LAYOUT = true`** (the contract's block copies `Zones.M5` into REGION, ROAM, FALLBACK_AREA in place); **INCOME zones 2-6** = m5-economy s10 (z2 10..600, z3 85..5,000, z4 720..43,000, z5 6,300..375,000, z6 50,000..3M; zone 1 and z1_t0 unchanged) with the header comment; `ROAM.FALLBACK` = `{ ROLLING = 2, LIFE_S = 60 }`; MIN_LIVE comment (TEAM CALL M5-Z2-1); `ROAM.POP_S 0.6`, `POP_RISE 1.2` (Z-3 asked, its defaults) |
| `Config/Events.lua` | `RUSH.ROLLING = 4`, `RUSH.STAGGER_S = 15` (s10; Roam reads these; `Zones.M5.RUSH_ROLLING` kept equal, asserted by Roam a) |
| `Systems/Roam.lua` | Anchors from `Zones.M5.ANCHORS` (zone 1: `z1_anchor` Chomp Frog + **`z1_anchor2` the bag boss z1_t0**, speed 3, walking a leash of 30 around along 50 / across -14 clipped to the roam area); 2 rollers a zone; **capture**: the first win on a roll captures it, no new fight on it (`'beaten'` for everyone), it leaves for everyone (x = true) when the last fight on it ends, next roll `RESPAWN_S` 6 after the leave, SPAWN_AWAY 20 from every player, fresh life; anchors per player (unchanged `anchorBack`, 10 s); MIN_LIVE = full count, natural leave only while the zone is whole; **Rare Rush extras** (`setRush`: up to `RUSH.ROLLING` rollers, first lives on the `STAGGER_S` grid farthest from the others; after the rush an extra leaves at its life's end and is removed); **Titan** spawns in the far half (along 110..190, 30 from every player), roams the whole area; `simulate` captures (opts.winShare), runs a rush (opts.rush), reports live counts, respawn gaps, leash, rush rolls; new reads `minLive`, `anchorsOf`, `areaOf`, `titanSpawnArea`, `zonePoint`, `rushOn`, `captureForCheck`; `get` adds `captured`, `extra`. Beaten stays keyed by UserId (SF1). |
| `Systems/Zones.lua` | **`Zones.Entered`**: server poll 10/s of each root; inward crossing of gate n's line (`Zones.gateZ`) inside the lane's width; not carrying, not fighting; 20 s debounce per zone keyed by UserId (stamped on a send); first = not in `zonesSeen`, added in the same step (`Session.mutate`, claim Zones); payload `{ zone, first, power = zone Common, odds + homeShare (first only, live rush row), rush?, titan? }`; pure `Zones.crossing`, `enteredPayload`, `checkEntered`; `stats.entered`, `stats.enteredSkipped` |
| `Systems/Events.lua` | unchanged (rush extras and the Titan's spawn live in Roam) |
| `studio/checks/Roam.lua` | phase a: M5 layout/numbers/anchors/rush-key rows, roam areas = bounds minus shoulder and throat, the leash, simulated hour with captures (live counts, respawn gaps, rolls, traffic), a simulated Rare Rush; live roster 19; phase c: C6 capture with another fight still holding it (SF1 kept), leave, respawn timing and distance, C8 the bag boss anchor (per player, backAt 10 s) |
| `studio/checks/Zones.lua` | phase a: the Starter never rolled; **new phase e**: Zones.Entered (pure rule, first card, out = nothing, debounce, repeat banner, carrying, fighting, rush odds) |
| `studio/checks/Events.lua` | phase a: the M5 rush/Titan values; **new phase r**: rush extras added at the start on the stagger grid, nothing removed at the end, extras gone after their life; Titan spawn far half, 30 from the player |
| `studio/checks/Curves.lua` | **new phase m5**: config read-back (m5-economy s11) + a Luau port of the tool's section 7 on the live Config, 30 seeds, medians vs the paper bands and the M4 floor; phase c's walk distance reads the zone step from Config (G0 list item) |

Tier-0 client sites (contract s2) read for crashes now that z1_t0 is live as a stand-in (swayer z3_t3 at tier 1 height):
`BossVisuals` uses `C.tier[tier] or C.white`, `Kit.RarityTag` clamps 1..6, `BossPanel` `C.tier[tier or 1]` (tier 0 -> nil fill: the
plate's default), Audio/BossFx fall back. None errors; the bag boss shows a white chip until B-2 (W2).

## Old-coordinate list (`verification/m5-g0-gate.md`) items I updated
- `studio/checks/Curves.lua:277` (`200 + 120 * (z - 1)`) -> `200 + Z.ROAM.FALLBACK_AREA.GATE_STEP * (z - 1)`; the M5 targets are the new phase m5.
- `studio/checks/ContractM5.lua:129-131` (D7): flips to FAIL by design now; **not my file**, patch below.
- `src/.../Systems/Roam.lua:152` (fallback rect): already read Config; unchanged, follows the flip.
- Not mine, left for their owners / G1: BuildHazards, BuildStrip, BuildSlice, BuildHub (Z-1), PlaytestBugs (Z-3 says done), HubMeasure / GreyboxMeasure (Z-1), World / BuildExtras / BuildZones (follow Config).

## Runs for G1 (after one sync; play mode on the stand-in profile via GateRun unless noted)
| Run | Expect | Notes |
|---|---|---|
| `ContractM5` (edit) | 56 / 0 **after the D7 patch** (else 55 / 1 at D7, by design) | |
| `Roam` a | about 28 / 0 | M5 rows; the hour must show captures >= 20, respawn gap 6.0..6.1 s, live never over full, natural slack >= -1; NOTE lines `LIVE share`, `TRAFFIC` (record B/s per player: budget < 1 KB/s, expect about 150-300 B/s, see below) |
| `Roam` b | 12 / 0 as at G0 | unchanged |
| `Roam` c | about 34 / 0 | C6 waits up to 25 s on Leave + Rejoin and up to 8 s on the respawn; C7 uses `Fight.miss('stall')` (run with `HFB_FightAttack = false`, F-1's rule) |
| `Zones` a | 9 / 0 | + the Starter row |
| `Zones` c | 4 / 0 | `Fight.miss('stall')`: `HFB_FightAttack = false` |
| `Zones` e (new) | 11 / 0 | teleports over gate 2 (into the throat for 0.3 s: a hazard hit could knock the root and add a crossing; re-run once if E2/E3 count is off by one). Its E7 calls `Roam.setRush(3, ...)` live: zone 3 gets 2 extras for up to 60 s (Roam a's live row ignores extras) |
| `Events` a | 16 / 0 | + the M5 values row |
| `Events` r (new) | 6 / 0 | about 30 s; sets `RoamLife 8` and clears it |
| `Events` s, s2, b, c, d, e | as at G0 | d: the rush now adds 2 extras to zone 2 (rolls unaffected) |
| `Curves` m5 (new) `{ phase = "m5", seeds = 30, hub = <Z-1's measured hub-to-gate-1 studs, else 160> }` | 25 / 0 | pure Luau, a few seconds; paper check below |
| `Curves` c | as before (M2-era policy) | only its zone step changed |
| `RoamClient` (Z-3) | Z-3's count | expects 19 live; relies on capture x = true, respawn as a new roll on the same id, `z1_anchor2`, backAt |

Paper check of the Curves m5 port's one simplification (no fight-back length factor, as the doc says under 0.5 s a trip):
`python tools/m5_design_numbers.py` section 7, 30 seeds, TUNED vs TUNED with `fight = "m4"` (run 2026-11-28 by me): zone 3
496 vs 470 s, zone 4 1,215 vs 1,243 s, zone 6 3,481 vs 3,460 s, income min 30 $27.7K vs $30.3K, min 60 $991K vs $1.11M,
Power min 30 122K vs 119K: every one inside `[p10 x 0.8, p90 x 1.25]`.

## Traffic (UNVERIFIED until Roam a runs)
Paper: 19 roamers (was 30) on longer legs (area 84 x 162; a mean leg about 60 studs at 3-5 studs/s, then a 2-4.5 s pause) give
about 1.3 legs/s plus about 0.5 spawn/leave entries/s, at about 80 B each: about 150-250 B/s per player (M4's roster about
twice that). The plan budget is <= 1 KB/s (expected under 420 B/s). Roam a prints the measured figure (`TRAFFIC` note).

## Patches wanted in others' files (for the G1 gate)
1. `studio/checks/ContractM5.lua` D7 (lines 129-131), replace with:
```lua
	C("D7 LIVE since M5-Z-2: M5_LAYOUT true, REGION / ROAM / FALLBACK_AREA = Zones.M5 (room end 200, width 92, gate step 200, rolling 2); gateZ(2) = 436",
		Z.M5_LAYOUT == true and Z.m5Live() and Z.REGION.ROOM_END == 200 and Z.REGION.ROOM_WIDTH == 92 and Z.ROAM.FALLBACK_AREA.GATE_STEP == 200 and Z.ROAM.ROLLING == 2 and Z.gateZ(2) == 436,
		("M5_LAYOUT=%s end=%s step=%s"):format(tostring(Z.M5_LAYOUT), tostring(Z.REGION.ROOM_END), tostring(Z.ROAM.FALLBACK_AREA.GATE_STEP)))
```
2. `studio/checks/Perf136Srv.lua:49-51` (PERF-1, W3): `FORCE z1` forces `z1_roam1..4`; only `z1_roam1..2` exist now (3 and 4 warn
   "ForceRoam ignored"). Use `for i, cid in ipairs({ "z5_t5", "z6_t6" })`, or force a rush first (`HFB_EventStart rush,zone=1`) to get four.
3. Any check that hard-codes the brief's zone 2-6 incomes (m5-economy s10 last line): none found in `studio/checks` by grep
   (`Events` reads `Config.Zones.INCOME`); G1 to confirm on the full suite.
4. Fight: none needed. A captured roll is refused through `Roam.isBeaten` -> `'beaten'` (no Fight.lua edit). If F-1 or the
   client would rather show a different word for "someone else caught it", that is a new refusal reason in `Fight.canStartRoamer`
   (F-1's file) reading `Roam.get(id).captured`.

## Repo scans (2026-11-28, after my last edit)
`check_streaming` 0, `check_labels` 0, `check_nosteal` 0, `check_assets` 193/193: clean. **Not mine, routed:**
`check_guard`: `studio/checks/ZoneWalk.lua` has no guard line (new file, Z-1's in-progress check per TEAM CALL M5-Z1-1);
`check_skin`: `Skins/stub/init.lua` does not lex (line 63 unbalanced `}`; someone's in-progress edit). Block balance (my scratch
lexer + function/if/do/repeat matching, if-expressions excluded) is ok on all nine files I touched.

## On-screen list for the orchestrator (phone emulator 874 x 402; UNVERIFIED until looked at)
1. Zone 1 walked end to end: **4 bosses** (Chomp Frog, the bag boss stand-in left of the lane past the log, 2 rollers); zone 3: 3.
2. Capture: `HFB_SetPower 1e6`, beat a roller in zone 1: it leaves with the burst (for you right after the carry hop), a new
   boss rises about **6 s** later somewhere at least 20 studs away.
3. The bag boss (`z1_anchor2`): beat it; it is gone for you and back after **10 s** with the spawn burst; it stays inside
   along 34..80 past gate 1 and X 164..222 (its leash).
4. Rare Rush: `HFB_EventStart rush,zone=1`: two more bosses appear at once in zone 1 (5 live); after `HFB_EventStop rush` they
   stay until their life ends, then leave and are not replaced.
5. Titan: `HFB_EventStart titan,zone=2,creature=z2_t4,now=1` standing at zone 2's entrance: it appears in the far half of the room.
6. Zone card trigger (server side only until ZC-1 in W2): walk over gate 2 and the Output shows nothing; G1 reads
   `Zones.stats.entered` (Zones e).

## UNVERIFIED
Everything above: no code here ran (no Studio lock in W1). Multi-player capture contention (two real players on one roller),
the respawn's look, and traffic with 8 players are published-only or need the two-device list.
