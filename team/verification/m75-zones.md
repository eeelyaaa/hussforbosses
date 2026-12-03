# M75-ZONES: zone 7 behind ZONE7 (scripter A, W1, 2026-12-02)

Spec: `requirements/m7.5-contract.md` sections 1, 2, 7 (quoted, not re-decided); numbers `m7-numbers.md` 2.1; economy rows `m7.5-economy.md` 8
(E1-E5, E7-E9). Mode autonomous; TEAM CALLs M75-Z-1..7 in `decisions.md`. Game repo only, nothing committed. Flags unchanged: ZONE7, RED_PANDA,
BAG7 stay `Live = false`.

## What changed
| File | Change |
|---|---|
| `Shared/Config/Zones.lua` | the 2.2 merge: Z7 POWER / INCOME rows merged into POWER / INCOME at load, always (the shipped rows byte for byte; ContractM75 C3) |
| `Systems/Income.lua` | the gate (same change): `baseOf` answers nil for a creature whose home zone is above `count()`; `bestZone` and the special's B clamp to `count()` |
| `Systems/Zones.lua` | `pickTier` / `mixRow` / `oddsRow` through the switch (cloned before the rush); `rollCreature(zone, r1, r2, rush, r3?)` picks one of `Ids.tierCreatures` at `SECOND_SHARE`, the third draw only when the tier has two; `expected` splits a two-creature tier; gate crossings 1..`count()`; `SetZonesBeaten` parse `isLive`; re-exports `Zones.count` / `isLive` |
| `Systems/Roam.lua` | `roll` / `rollWith` pass their stream's third draw; world boxes and keep-outs only in Workspace and `isLive`; spawnAll, spare, Titan, start print and `simulate` over `count()` (zone 7: anchor `z7_t1` + two rolling, read at start) |
| `Systems/Events.lua` | Titan / Rare Rush zone picks and the two hook zone args `isLive`; the Titan's tier 4 of zone 7 picks `z7_t4` / `z7_t4b` 50 / 50 (draw only when two); `titanCreatureWith(zone, r, r2?)` |
| `Systems/Rewards.lua` | the three clamp lines only (`highestZone`, day-7 full-star Epic, the daily cards) -> `count()`; zone 7's Epic = the FIRST creature |
| `Systems/ZoneGoals.lua` | `zoneCount()` = `Zones.count()` (fallbacks dropped) |
| `Config/Upgrades.lua` | `specialPriceZone(b, beaten, zoneCount?)` clamp 1..`count()`; `specialLevelCap` default `count()`; `LIVE_ZONES_DEFAULT` removed (no reader) |
| `Config/ZoneGoals.lua` | `threshold` / `nextGoal` default zoneCount = `count()` |
| `Controllers/Base.lua` | 705, 710 only: `BestZone` clamps -> `Config.Zones.count()` |
| `Controllers/ZoneLighting.lua` | zone of a position over `count()`; `ZoneLightForce` clamp 0..`count()`; a zone without a skin row uses the last row (never nil) |
| `Shared/TestHooks.lua` + `team/test-hooks.md` | `StompForce` (contract 7, M75-HZ's hook); the reserved list now `PandaEvery` only |
| `Skins/*/Names.lua` | zones[7] Dino Studs, hazards[7] Big Stomp (the builder's / scripter B's lines, landed now), the ten creature names from the approved sheets; stub mirror |
| `Skins/*/Models.lua` | the ten as STAND-IN rows (no asset call): each draws a real boss of the body type in `assets-src/models/m7/<id>.groups.json` at its tier height; same block in both skins |
| `studio/checks/Zone7Tables.lua`, `Zone7Roll.lua` | new (edit mode) |
| `studio/checks/Accept7.lua` | D1-D3 rebased (contract 2.2); P5 rebased; the play phase forces ZONE7 off for its run |
| `studio/checks/Roam.lua` | phase a's home-count table count-aware (it indexed a fixed six) |
| `studio/checks/Upgrades.lua` | roo1's default-zoneCount row expects `count()` |
Not touched: `Systems/Spin`, `SpinTable`, `Ui/Spin`, `Controllers/Spin`, `Controllers/Shop` (git diff empty), `Ids.lua`, `Net.lua`, `Features.lua`,
`Config/init.lua`, `Systems/Base.lua`, `Systems/Upgrades.lua`, `Controllers/Ambient.lua` (no edit needed), FROZEN files.

## Checks (Studio MCP, lock `scripter-m75zones`, 2026-12-02 ~20:40-21:12 local; one DevSync then edit mode; a second sync before the play batch)
| Check | Mode | Result |
|---|---|---|
| Zone7Tables (new) | edit | **42 PASS, 0 FAIL** (first run stuck in D on a cloned skin parented under Skins (WaitForChild); fixed, second run clean) |
| Zone7Roll (new; 700,000 on + 620,000 off rolls through `Roam.rollWith`, 33 s) | edit | **13 PASS, 0 FAIL** |
| ContractM75 | edit | **36 PASS, 0 FAIL, 1 PENDING** (H2 PandaEvery, W2). S1 POWER / INCOME and H1 StompForce now PASS (were PENDING) |
| Accept7 | edit | **29 / 0** alone. In a batch right after Zone7Roll the first run was 25 / 4 (C1-C4 "loads temp"); a by-hand load of the same record shape read `live`, and the rerun passed: treated as harness timing, not code |
| Features | edit | 14 / 0 |
| CheckSkin | edit | 13 / 0 (part 2 armed by the script was disarmed at once: `HFB_ForceSkin` cleared, `HFB_SkinCheck` removed) |
| `python tools/check_features.py` | repo | 29 flags, 13 on for Live, 0 problems |
| `python tools/gate_scans.py` | repo | **7 of 7 clean** (one check_skin hit in my StompForce doc string, "Big Stomp", fixed to "hazard 7") |
| FlagsOffM7 (every flag at its Live value from server start) | play | **16 / 1**: the FAIL is O10, the client half, because I did not install the `LiveSafetyProbe` client probe (NOT RUN, counted as a fail). Server: count 6, no `z7_anchor`, areas 1..6 only |
| Accept7 play (ZONE7 forced off by the check) | play | **10 / 1**: P0-P7 pass (a zone 7 record loads live, spot income 0, stand-in rows only, no Boss_z7 template, pads 0). FAIL = CheckLib's "every HFB_ attribute cleared" row, tripped by the 29 `HFB_Flag_*` I set in edit mode for the Live flag set (harness) |
| Roam a (flag off) | play | **29 / 1** (same harness row). 10,000 rolls per zone within 2 points; areas box x6; ZONE_MIX / rush rows as shipped |
| Zones a (flag off) | play | **8 / 1** (same harness row) |
| Base b (income, flag off) | play | **14 / 1** (same harness row) |
| ZONE7 ON probe (inline) | play | **7 / 0**: count 7; `Roam: 22 roamers; areas 1..7:box; 3 keep-outs`; z7_anchor = z7_t1 in the room (Z 1513); two rolling; `ForceRoam z7_roam1=z7_t4b` roams the second Epic; `perSecond(z7_t4b, 1)` = 1.6M; 2,000 live `Roam.roll(7)` 68.6% home 7 |
Every play: `HFB_SaveOff` + `HFB_AgentGuard` set as the LAST edit step and read back (SaveOff=true, Guard in the future); StandIn first, the
stand-in store `GateStandIn` (never the manager's profile). Cleanup: Gate "cleanup" (TmpChecks gone) and every `HFB_` attribute cleared; read back:
Workspace attributes `HussForBosses=true` only.

### Economy rows (m7.5-economy.md 8)
E1 Zone7Tables A1; E2 A9 (6,000,000 / 360,000,000 / 61,042,461,530 / 244,928,708,591); E3 Zone7Roll R3, R5 (exact EV 889,437.01); E4 R6 (zone 6
3.0%, zone 1 0 of 100,000); E5 Zone7Tables C13-C14 (50 / 50, 200M / 300M / 450M, EV 16.8M/s); E7 C9; E8 C10; E9 C11. E6 (Stampede) and E10 (panda)
are other tasks'.

## Flag-off proof (the Live game)
- Edit, both worlds by the hook: Zone7Tables B1-B11 (count 6, the shipped six-column rows, 36-id expected, no gate 7 crossing, Income 0 for a
  zone 7 id with no error, clamps to 6, ZoneGoals 6, Titan picks unchanged), Zone7Roll O1-O3 (**the random stream is unchanged**: 20,000 rolls of
  one seed equal a re-implementation of the shipped roll id for id; 600,000 rolls never give a zone 7 id), ContractM75 A2 / A4 / A7 / C1-C3, D (Spin).
- Play with every flag at its Live value from server start: FlagsOffM7 server rows, Roam a, Zones a, Base b, and an old save holding a zone 7
  creature (Accept7 play P2-P7): loads live, earns 0, never errors, no warning in the server output.

## Rebased check rows
- Accept7 D1 (Income 0 **with ZONE7 forced off**), D2 (clamps to `count(false)` = 6), D3 (the merged z7 rows equal Z7's), P5 (stand-in rows, no
  template), play phase forces ZONE7 off.
- Upgrades roo1: the default-zoneCount case `({2, 6})` expects `18, 7` when `count()` is 7 (ZONE7 on), `18, nil` off.
- Roam a: the home-share table no longer assumes six columns (it errored on `home[7]` with ZONE7 on).
- Not rebased (TEAM CALL M75-Z-3): the six-zone regressions (Roam F1 rows naming 6 x 6 and zone 3's rush row, Zones S5, Events D, Curves) assert
  the shipped six-zone world; they run with `HFB_Flag_ZONE7 = "off"` (or the full Live flag set) before Play. Run with ZONE7 on (the Studio
  default), Roam a's "Rare Rush zone 3: own 55" row reads 54.9 (the seventh column) and fails by design.

## NOT RUN
- ZoneGoals a, Rewards a-f, Upgrades a, Events a-d, Curves, Saving, SaveV6/V7 in play: not run in this batch (lease; the code they cover is checked
  by Zone7Tables B/C in edit, and the play rows above). The orchestrator's wave-end smoke should include them with the Live flag set.
- FlagsOffM7 O10 (client LiveSafetyProbe not installed).
- Studio lock lapse: my first lease (taken by the background acquire) ran out while I was still running edit-mode checks; the last Accept7 rerun and
  one debug load (stand-in store `Accept7Dbg`, key -9799 written and removed) ran after it lapsed, while `scripter-m75hz` may have held the lock. Edit
  mode only, no Play; nothing of theirs was touched as far as the log shows. Reported, not hidden.

## On-screen checks owed by the main session (computer use)
1. ZONE7 on (`HFB_Flag_ZONE7 = "on"` before Play): zone 7's roamers stand-in drawn (Nip Raptor drawn as Bop Bunny's model at 4 studs, etc.), the
   tag shows the zone 7 name ("Nip Raptor"), rarity chip, no missing-model box. Phone size.
2. Walk over gate 7: the zone pop-up for zone 7 (the strip / card UI is W2's; the server sends `Zones.Entered` zone 7).
3. Zone 7 lighting while the builder's row is missing: the last row is used (no error).
4. ZONE7 off: nothing of zone 7 anywhere (no roamer past gate 6, the six zones' odds card unchanged).

## Lines for other owners
- `Config/Analytics.lua` (owner: analytics): `FIRST_TIME` has EnteredZone2..6; zone 7's first entry calls `Analytics.firstTime(player, "EnteredZone7")`,
  which is silently ignored until `"EnteredZone7"` is added (a new key; not added here).
- `studio/SetupBosses.lua` / `studio/checks/StandIns.lua` (M75-SETUP, W2): with the ten zone 7 stand-in rows, StandIns' "zone stand-ins = 36 - real"
  row and SetupBosses' stand-in count see 10 more until the real rows land (that is M75-SETUP's swap; its own row expects no zone 7 stand-in).
- `Ui/ZoneGoal.lua` 133 (`#Ids.ZONES`) and `Ui/ZoneCard.lua` 804 / 808: M75-UI, as the contract lists.
- Studio flag default: ZONE7 is on in Studio, so any older check that assumes six zones must be run with the Live flag set (TEAM CALL M75-Z-3).
