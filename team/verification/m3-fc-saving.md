# M3-FC-2 save schema v3 (data-engineer, opus, 2026-11-28)

Spec: `requirements/m3-replan.md` section 4 row M3-FC-2; save shape `requirements/m3-feedback-contract.md` section 0
(tech-lead, written in parallel and read before coding); design `requirements/m3-feedback-design.md` 3.3, 5.3, 6.1.
Skill `roblox-data`; playbook `vault/playbooks/data-engineer.md` (checklists applied: migrate on version bump, newer
record never written by older code, failed load writes nothing, keys keep the user id).

Status: code and repo scans done. **Studio checks UNVERIFIED until the orchestrator's W2 wave gate runs them** (this
task took no `studio` lock, per M3-R6).

## What v3 is
| Key | Shape / default | Written by | Public | Rebirth |
|---|---|---|---|---|
| `upgrades` | `{ walk, carry, focus, hearts, mult, cash, vault }`, each int 1 .. `Config.Training.TRACKS[k].max`, all 1 | claim `"Training"` only | yes | reset (all 1) |
| `petsShown` | array, 0 .. `Config.Pets.FOLLOW_MAX` (3) distinct ids of `Ids.PETS`; `{}` = the Pets system's default pick | claim `"Pets"` only | yes | kept |
| boss/crate `variant` | optional, nil or one of `Ids.VARIANTS` (`"titan"`) | plain mutate (Carry/Base, M4-F10-1) | in bosses | follows the boss |

- Pet **ownership** is not saved (passes via MarketplaceService, as today). No "granted another way" pet exists in D.
- **Events: no per-player record** (contract section 0; TEAM CALL M3-FC-2-1 below). Nothing grows per event.
- Track list, maxima, pet ids, FOLLOW_MAX and variants are read at call time from `Ids` / `Config`; no number copied.

## Files
- `src/ServerScriptService/Data/Schema.lua`: VERSION 3; DEFAULTS, PROTECTED, PUBLIC; `Schema.CLAIMS`
  (`Training`, `Pets`); `Schema.REBIRTH_RESET = { "upgrades" }` + `Schema.rebirthReset(q)`; `Schema.defaultUpgrades`,
  `tracks`, `trackMax`, `followMax`, `isPet`, `isVariant`; validation of the three v3 keys; `Schema.clamp` (called by
  `reconcile` on load); the M1 `spots` view and `bossesFromSpots` carry `variant`.
- `src/ServerScriptService/Data/Migrations.lua`: step 2 (v2 -> v3) adds `upgrades` (track list frozen in the step)
  and `petsShown = {}`, clears the retired steal keys again; nothing owned changes.
- `src/ReplicatedStorage/Shared/Config/Data.lua`: `RECORD_WARN_BYTES` (1 MB) for the size check.
- `studio/checks/Saving.lua`: phase a protected list + `upgrades`, `petsShown`; phase c rewritten for v3; phase d new.
- Outside the four owned files, said plainly:
  - `Config/Rebirth.lua`: `RESET` + `"upgrades"`, `KEPT` + `"petsShown"`. The contract assigns these two edits to
    this task (the Rebirth check asserts RESET + KEPT name every schema key once).
  - `Data/Session.lua`: 4 lines merging `Schema.CLAIMS` into its claim table (and the API comment). Without them the
    contract's PROTECTED keys could not be written by anyone. `Data/*` is FC-2's in W2 (replan section 5).

## Load clamps (v3 keys only)
On load, after migration, `reconcile` -> `clamp` repairs a v3 value instead of refusing the whole record: non-table
`upgrades` -> all 1; missing / non-number / NaN level -> 1; fraction -> floor; < 1 -> 1; > max -> max (a lowered cap);
unknown keys dropped. `petsShown`: non-table -> `{}`; unknown, non-string and repeated ids dropped, first 3 kept. An
unknown `variant` is dropped, the boss kept. Each repair is printed as one `warn`. v1/v2 keys keep their M2 rule (an
invalid one gives a temp profile and nothing is written), checked in d6. Every mutate still validates, so a bad write
at run time is refused, not clamped.

## Write budget and lock: unchanged
No change to Store or the save path: one record per player, one `UpdateAsync` per write (load, autosave 60 s, leave,
receipt), the lock inside the record. The migration and the clamp write back in the load's own `UpdateAsync`.

## Size (DataStore value limit 4 MB)
v3 adds ~96 bytes (`upgrades`), <= ~40 (`petsShown`), ~18 per boss with a variant. Worst case measured offline (JSON,
17 placed bosses + 500 crate entries all with bought marks and variants, 200 receipt GUIDs, 40 flags, every track
maxed, 3 pets, lock): **74.6 KB**; with empty lists **0.5 KB**. A crate entry is ~123 bytes, so the 4 MB limit is
~34,000 crate entries. The crate is the only unbounded list (as in M2; not new); phase d8 measures the same case in
Studio against `RECORD_WARN_BYTES`.

## Backup and rollback before release
As Migrations rule 4: DataStore keeps hourly versions for 30 days. Before the release carrying v3, the manager shuts
down old servers after publishing (a v2 server gives a v3 record a temp profile and never writes it, checked c3).
Rollback = publish the previous build and restore keys with `ListVersionsAsync` / `GetVersionAsync` from before the
release hour; steps go to `manager-todo.md` with the release (not now: nothing is published).

## Handoffs (other owners)
- **M3-F6-1 Training**: write `upgrades` only with `Session.claim("Training")`. Rebirth reset: subscribe
  `Rebirth.onRebirth` and call `Session.mutate(player, Schema.rebirthReset, Session.claim("Training"))`
  (`Rebirth.op` is a plain mutate and cannot touch a protected key). Checked in d4.
- **M3-F9-4 Pets**: write `petsShown` only with `Session.claim("Pets")`; `{}` means "your default" (D 5.3: the three
  most recently bought).
- **M4-F10-1 Events/Carry/Base**: every place that rebuilds a boss entry must carry `variant`: `Systems/Base.lua`
  lines ~280, 285, 573, 577, `Systems/Rebirth.lua` 92, 95, `Systems/Income.lua` 110, 115 (today they copy fields one by
  one and would drop it).
- **Tech-lead (Net)**: `Profile.Changed` payload comment does not list `upgrades`, `petsShown` yet (they are sent:
  both are PUBLIC).

## Repo scans (2026-11-28, after the edits)
- `python tools/check_guard.py`: 95 studio scripts, 0 without the guard.
- `python tools/check_skin.py`: 116 files, 0 hits, 0 files that do not lex.
- `python tools/check_nosteal.py`: 267 files, 0 hits (4 pending in other owners' files, as before).

## Studio checks for the W2 gate (orchestrator, holding `studio`)
1. Sync: `require(game.ServerStorage.DevSync:Clone())()`
2. Edit mode install: `require(game.ServerStorage.DevSync:Clone()).run("checks/Saving.lua")`
3. Play mode, one call per phase (each well under 90 s):
   `require(game.ServerStorage.TmpChecksData.Saving)("a")` ... `("b")`, `("c")`, `("d")`
4. Cleanup in edit mode: `game.ServerStorage.TmpChecksData:Destroy()`

| Phase | Expected | Covers |
|---|---|---|
| Saving a | **52 PASS, 0 FAIL** (was 50: +upgrades, +petsShown protected) | lock, save/leave/rejoin, second session, protected fields, autosave, shutdown |
| Saving b | **20 PASS, 0 FAIL** (unchanged) | foreign lock, load error, failed save, receipts |
| Saving c | **23 PASS, 0 FAIL** | pre-removal v1 -> v3; real v2 -> v3 (every v2 value kept, written back with the lock); stand-in v4; newer record never written; bad version |
| Saving d | **42 PASS, 0 FAIL** | contract ids; fresh v3; round trip of upgrades, petsShown, variant (boss, crate, spots view); 13 refusals + set + variant; rebirth reset data and Config.Rebirth lists; clamps; v2 key still refuses; lock unchanged; size |
Also re-run `checks/Rebirth.lua` phase a: its "RESET + KEPT name every schema key exactly once" row must pass with v3.
