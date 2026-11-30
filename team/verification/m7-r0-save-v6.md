# M7-R0: save version 6 (data-engineer, opus, 2026-11-30)
Resources: `studio` (Studio MCP, held as `data-m7v6`, released). Computer use: none. Stand-in stores only, with `HFB_AgentGuard`
armed: the manager's profile and the `HFB_Studio_Players` store were never read, written, migrated or wiped. The migration has
not run against any real data; the first real v6 write happens when a player next joins the published build.
Decisions: `TEAM CALL M7-R0-1` .. `M7-R0-7` in `team/decisions.md`. The manager's rule of 2026-11-30 ("bosses should only be
added into it when placed inside the base. 'captured'") is built as `book.captured` (section 1).

## 1. The v6 shape (new keys; every one protected, kept through rebirth, not sent to the client)
| Key | Type | Default | Written by (claim) | Size bound |
|---|---|---|---|---|
| `specials` | `{ [specialId] = { got = unix or true, stars = 0..4 } }` | `{}` | Rewards, Events (M7). Also `Schema.track`: a special that appears in bosses or crate gets `{ got = now, stars = 0 }` in the same mutate; never removed (a sold one stays owned) | ids in `Ids.SAVE_SPECIALS` / `Ids.SPECIALS` (3 today) |
| `events` | `{ [eventId] = { window = int hour index of the last win, wins = int } }`; an entry exists only after a first win | `{}` | Events (M7) | `LIMITS.eventKeys` 16, key <= 32 chars |
| `offers` | `{ [offerKey] = last UTC day shown }` | `{}` | Offers (M7 pet prompts) | `LIMITS.offerKeys` 16 |
| `powerBest` | number >= 0, highest Power ever | start Power | `Schema.track` in every mutate (no claim); never lowered | one number |
| `book.captured` | `{ [creatureId] = { first = unix (0 = before v6), n = placings } }`: **what the Book reads for found** | `{}` | `Schema.track` inside the place's own mutate: a boss uid newly on a spot (fight carry, crate take-out, swap, a grant to a spot; bought or earned). Not: a move between spots, the crate, a sale from the head, the rebirth's own re-placing | the creature ids the save accepts (37 + 3 specials today; 46 with zone 7 and the specials). Nothing assumes 36 |
| `book.beaten` | `{ [creatureId] = { first = unix of the first win, n = wins, r = best boss/player Power ratio, 2 decimals } }` | `{}` | Systems/History (claim History) at each fight win | same ids |
| `stats` | `{ wins, perfects, counters, carries, titans, underdogs, meterFills, giantWins }`, ints | all 0 | Systems/History: wins, counters, titans, underdogs at a fight's end; perfects (hand-judged PERFECT release) and carries (a fight boss carried home and placed) batched; meterFills and giantWins 0 until M7 | 8 ints |
| `flags` (exists) | M7's true-only keys (`ZoneReady2..7`, `MeterSeen`, `GiantSeen`, `CalendarSeen`) | - | Zones, Events | no schema change needed: the validator takes any string key <= 40 chars with value `true` (confirmed in `Schema.validate`) |

Validators (TEAM CALL M7-R0-3): `Schema.isCreature` = `z<zone>_t<tier>` with zone 1..`Config.Data.LIMITS.zones`, tier in
`Ids.TIERS`, the starter `z1_t0`, or a save special (`Ids.SAVE_SPECIALS = { sp_champ, sp_giant, sp_scrap }`). Used for bosses,
crate and both book maps; `zonesBeaten` / `zonesSeen` already read `LIMITS.zones`. Zone 7 is NOT in Config: a `z7_*` id and zone 7
are refused today and accepted once `LIMITS.zones = 7`. Unknown ids are refused, never dropped.
Files: `src/ServerScriptService/Data/Schema.lua`, `Data/Migrations.lua` (steps[5]), `Data/Session.lua` (prepare calls
`Schema.track`), `Systems/History.lua` (new), `Systems/Punch.lua` (one line: `History.perfect`), `Shared/Ids.lua`
(`SAVE_SPECIALS`), `Shared/Config/Data.lua` (`LIMITS.zones` comment, `specialStars`, `eventKeys`, `offerKeys`, `HISTORY`),
`Shared/Config/Rebirth.lua` (KEPT).

**Writes:** no new remote, nothing sent, no extra UpdateAsync. Every v6 change is a `Session.mutate` in memory, written by the
next save (autosave, leave, shutdown) in its one UpdateAsync. History batches perfects and carries and folds them in every
15 s and in `Session.onLeaving`, so they land in the leave's own write (row Saving/e e2).

## 2. The migration (v5 -> v6, `Migrations.steps[5]`)
- Adds the six keys at their defaults (frozen in the step). Nothing owned moves.
- `specials`: v5 records Champ Roo only as a boss entry (spot or crate; a carried one is still where it came from: the carry is
  never saved). One entry `sp_champ = { got = true, stars = 0 }` per special id found, however many copies; the boss entries
  stay exactly where they are. A Roo sold before v6 leaves no trace (no live v5 record exists).
- `powerBest = max(power, Rebirth.REQUIRED[rebirths])` (table frozen in the step).
- `book.captured` seeded from the bosses on spots (`first = 0`, `n` = how many of that creature are placed); the crate is not
  counted. `book.beaten` empty; `stats` 0.
- Idempotent: keys only when missing, a special only without an entry (row M6).
- **A v6 record read by v5 code:** `Migrations.run` refuses it and the load answers `newer`: temp profile, never written
  (row S18). Rollback: a place rolled back to v5 code puts every v6 player on a temp profile until v6 is back; nothing is lost.
  DataStore version history (one version per UTC hour, 30 days) is the backup; the manager uses "migrate to latest update"
  after publishing so no v5 server keeps running.

## 3. Rows, before and after
**Before:** a true v5 "before" run was not possible: another agent's sync had already pulled my in-progress files into the
place (Schema at v6 with the earlier `book.seen` shape) before I held the lock. The run against that intermediate code:
`SaveV6` **9 PASS, 13 FAIL** (every book, migration, id, round-trip and size row failed or errored). With `HFB_SaveOff` set (the
photo agent's) the stand-ins also became temp profiles; I cleared it for my runs and put it back after.
**After** (synced, 2026-11-30, Studio stopped between calls):

| Run | Mode | Result |
|---|---|---|
| `checks/SaveV6.lua` (new) | edit | **49 PASS, 0 FAIL**: V1-V6 schema, M1-M10 migration fixtures (typical v5, Roo owner with two Roos, mid-carry, powerBest, idempotent, v1 / v2 / v4 fixtures, v6 newer to v5 code), Z1-Z7 ids (z7 refused at 6 zones, accepted at 7, refused again), S1-S19 stand-in sessions (owners only, round trip, clean hop, crash hop with the lease, lock, powerBest, beaten, stats, batch, captured place/move/sell/bought, rebirth, one write per save), R1-R2 sizes, C1 cleanup |
| `checks/ContractM6.lua` | edit | 42 PASS, 0 FAIL (E1, E2, E3, E6 made version-relative, TEAM CALL M7-R0-7) |
| `checks/SaveFix.lua` (no `HFB_SaveOff`) | edit | 32 PASS, 0 FAIL (A1 leave/rejoin race, A2, A3) |
| `Saving/e` (new phase) | play | 14 PASS, 0 FAIL: fresh v6; every v6 key round-trips through the DataStore check store; beaten vs captured; the batch lands in the leave's write; server hop keeps `events.giant.window`; 0 writes for mutates, 1 per save, 1 per leave; a v5 Roo owner migrates in the load's one write |
| `Saving/a`, `b`, `c`, `d` | play | 60/0, 20/0, 24/0, 47/0 |
| `Rebirth/a`, `b`, `c` | play | 18/1*, 7/0, 8/0 ("kept exactly" passes with the six v6 keys) |
| `Offline/a`, `b`, `c` | play | 20/0, 9/0, 7/1* |
| `Rewards/a`..`f` | play | 36/0, 16/0, 31/1*, 18/0, 12/0, 27/1* |
| repo scans (`tools/gate_scans.py`) | files | 6 of 7 clean; `check_nosteal` 1 hit in `studio/BuildPlots.lua:197` (a comment in the builder's file, committed before this task; not mine, not changed). SaveV6's v1 fixture keys added to the scan's allow list beside Saving's |
| compile (`loadstring`) | edit | Schema, Migrations, Session, History, Punch compile |

\* The only FAIL in each starred call is "every HFB_ attribute the check set is cleared | HFB_Photo": `HFB_Photo` was set in the
place by scripter-photo's armed photo check before my session (GateRun also counts it as "hook left armed"). Every other row of
those calls passed. Not run: `MigrateV3` (it reads a backup of the manager's real profile; out of bounds for this task).

**Record size** (JSON bytes): fresh v5 676 -> fresh v6 874 (+198). Worst case (17 bosses, 500 crate, 200 receipts, 40 flags)
v5 76,917 -> v6 83,457 (+6,540) with a full book (46 captured + 46 beaten at 7 zones), 3 specials, 16 events, 16 offers,
stats at 1e12. Limits: `RECORD_WARN_BYTES` 1,000,000; DataStore 4,194,304.

## 4. v7 (M8), planned, not reserved (comment at the top of `Data/Schema.lua`)
`perks { [perkId] = level }`; `quests { day, list, allClaimed, week = { id, step, prog } }`; `owned { gloves, fx, skins, pets }`;
`equipped { glove, fx, skins }`; `likes { total, weekId, week, gaveDay, gaveTo (<= 10 ids) }`; `rush { weekId, bestMs, tries }`;
`book.star`, `book.fused`, `book.claimed`; the boss entry's `fused` (1 or 2); the variant value `star` in `Ids.VARIANTS`. One step.

## 5. Open
- The red panda's id `sp_scrap` is the roadmap's placeholder (the tech-lead's to name; free to rename until part two ships).
- The second-creature id form (`z7_t1b`?) is not accepted yet; `Schema.isCreature` gains one pattern when the tech-lead fixes it.
- M7 part two must also update `Ids.parseCreature` (the game's own parser still stops at zone 6) with `LIMITS.zones = 7`.
- M7's writers: giant/Boss Hours (`events`, `specials`, `stats.giantWins`), the meter (`stats.meterFills`), the pet prompts
  (`offers`), the day-7 rotation's stars (`specials`).
- History's counters are best-effort: a win in the same instant as a leave can miss the final write (one fight's counts).

## 6. Published-only (for the two-device checklist), UNVERIFIED
1. First join of a real account on the published build: the record in `HFB_Live_Players` is written as version 6 (Creator
   Dashboard Data Stores Manager, or a Studio read with `UseCache = false` of that key) with the six keys.
2. Server hop in the same Boss Hour (once M7 writes `events`): win on device A's server, teleport or rejoin into another server
   in the same hour: the fight button refuses.
3. After publishing, "migrate to latest update": no v5 server left (a v5 server gives a v6 player a temp profile, nothing lost).
4. BindToClose on a real shutdown: the History batch and the final write land within the 30 s.
