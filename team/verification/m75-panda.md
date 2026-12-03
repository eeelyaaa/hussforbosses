# M75-PANDA: the red panda runner (`sp_scrap`) behind RED_PANDA (scripter C, W2, 2026-12-02)

Spec: `requirements/m7.5-contract.md` section 5 (quoted, not re-decided), `m7.5-plan.md` M75-PANDA, `m7.5-economy.md` 6 and 7.5. Mode
autonomous; TEAM CALLs M75-P-1..5 in `decisions.md`. Game repo only, nothing committed. Flags unchanged (RED_PANDA, ZONE7, BAG7 `Live = false`).
(The plan names this file `m75-red-panda.md`; the coordinator asked for `m75-panda.md`.)

**Status: code written, Studio NOT RUN.** I never got the `studio` lock: I was 5th in the queue behind scripter-m75hz's play batch, and
the coordinator stopped the task before my turn. No play or edit-mode check of mine has run. Every Studio row below is NOT RUN.

## What changed
| File | Change |
|---|---|
| `Systems/RedPanda.lua` (new) | The runner. One server loop (0.25 s poll), on only while `Features.on("RED_PANDA")` (`Features.onChanged` starts and stops it). Per player: a live profile (`Session.isSaving`: live, not leaving; never a temp, loading or lost profile), owns its plot, a `sp_scrap` boss on a spot and not carried. The in-memory timer starts when those hold and is dropped when one fails (leave, sell, crate, pick up, flag off); a rejoin, server hop or re-place starts it fresh. One run per `ROWS.sp_scrap.collectEveryS` (45; hook `PandaEvery`). It picks the placed boss with the most `Income.onPad` (ties go to the lowest spot, its own pad counts, the carried boss is skipped). If every pad is empty, that interval is used up. A run sets `PandaRun = "<spot>:<server time>"`, waits `dashS`, checks everything again (same boss on the same spot), then calls `Income.collect`. It waits while an offline summary is pending or not ready. One runner per player, so two pandas never double it. `PandaRun` is nil when stopped. No remote, nothing saved. Seams for checks: `stats`, `pick`, `placed`, `eligible`, `every`, `timerOf`, `_reset` |
| `Config/Specials.lua` | `ROWS.sp_scrap.dashS = 0.6` (the new key in contract 5); `collectEveryS` 45 kept under that exact name (BossPanel reads it) |
| `Shared/Ids.lua` | `PORTRAIT_SPECIAL.sp_scrap = "portraitSpScrap"`. `sp_scrap` joins `Ids.SPECIALS` through ONE commented line `-- table.insert(Ids.SPECIALS, "sp_scrap") -- M75-PANDA-JOIN`, placed before `ALL_CREATURES` is built (TEAM CALL M75-P-1) |
| `Shared/TestHooks.lua` + `team/test-hooks.md` | `PandaEvery` (config, number, 1..3600); the reserved list is now empty |
| `Config/Analytics.lua` | `"EnteredZone7"` added to `FIRST_TIME` |
| `studio/checks/Analytics.lua` | row c9b: one `EnteredZone7` FirstTime event, and its saved flag |
| `studio/checks/RedPanda.lua` (new) | phases a, b, c, off (rows below) |
| `studio/checks/RedPandaInstall.lua` (new) | installs RedPanda, Rotation, AutoCollect and FlagsOffM7 into TmpChecks, and the `HFB_LiveSafetyProbe` client probe (`RedPandaInstallRemove` removes the probe) |
| `studio/checks/Rotation.lua` | rebased: R1 reads the build as it is (Roo alone before the JOIN line, `{sp_champ, sp_scrap}` after it with RED_PANDA on); R2-R6 run with RED_PANDA held off; R7 restores `Ids.SPECIALS` to how it was |
| `team/decisions.md` | M75-P-1..5 |
No change was needed in `Systems/Rewards.lua`, `Config/Rewards.lua`, `Systems/Income.lua`, `Net.lua`, `Features.lua` or `Config/init.lua`. The rotation, the star rule and the Rare-of-B income were already generic. `Main` auto-starts `RedPanda`.

## What ran (repo only)
- `python tools/check_features.py`: 29 flags, 13 on for Live, 0 problems.
- `python tools/gate_scans.py`: PASS, 7 of 7 scans clean.
- `python tools/check_guard.py`: 372 studio scripts, 0 without the guard.
- `python tools/check_analytics.py`: 0 problems; `EnteredZone7` has 1 mark site (`Systems/Zones`).

## NOT RUN: exact ordered run list for the merge agent (one Studio turn)
Edit mode, holding `studio`:
1. Sync: `require(game.ServerStorage.DevSync:Clone())()`.
2. `workspace:SetAttribute("HFB_GateMode", "install"); require(game.ServerStorage.DevSync:Clone()).run("checks/Gate.lua")`.
3. `require(game.ServerStorage.DevSync:Clone()).run("checks/RedPandaInstall.lua")`.
4. Edit-mode checks: `ContractM75` (expect H2 PandaEvery PASS now, 0 PENDING), `Features`.

Then one fresh play session per line. Each time, set `HFB_SaveOff` and `HFB_AgentGuard` as the last edit step and read them back:

5. `require(TmpChecks.StandIn)(); require(TmpChecks.RedPanda)({ phase = "a" })`: about 25 s; rows K1-K6 and 1-5.
6. Same with `{ phase = "b" }`: about 35 s; rows 6a-c, 7, 8a-b, 9, 10, 11.
7. Same with `{ phase = "c" }`: about 25 s; rows 12a-b, 13a-e.
8. `require(TmpChecks.StandIn)(); require(TmpChecks.Rotation)({ phase = "a" })`.
9. `require(TmpChecks.StandIn)(); require(TmpChecks.AutoCollect)({ phase = "a" })`, then `{ phase = "b" }` in a new session.
10. GateRun `{ ids = { "Rewards/a", "Rewards/b", "Rewards/c", "Rewards/d", "Rewards/e" } }`, then `{ ids = { "Rewards/f" } }` (fresh).
11. GateRun `{ ids = { "Offline/a", "Offline/b", "Offline/c" } }`, then `{ ids = { "Analytics/c" } }` (c9b).
12. GateRun `{ ids = { "Saving/a", "Saving/b", "Saving/c" } }`, and `SaveV7`, `Accept7` play (W2DInstall).
13. Live flag set: every `HFB_Flag_<NAME>` forced to its Live value in edit mode. Then `FlagsOffM7` (the probe is installed by step 3), and in the SAME session `require(TmpChecks.RedPanda)({ phase = "off" })` (O1-O4).
14. Cleanup: `RedPandaInstallRemove = true` and run step 3's install again; Gate "cleanup"; clear every `HFB_` attribute; mode `stop`.

## Check rows the RedPanda check holds (each an assertion of the brief's security list)
- K: the config values, `every()` with the hook, `pick` (fullest pad, ties, own pad, carried boss, all empty), `placed()`, and no `*Panda*` remote.
- 1: no panda placed, nothing happens.
- 2: placed, the timer starts; the first run comes 2.0 to 2.6 s later with `PandaRun = "2:<t>"`; the collect lands dashS later; cash rises by exactly the amount; one `Income.stats` row (not auto); `pad_collect` sent once (a spy on `Analytics.padCollect`); the funnel mark is set.
- 3: one run per interval.
- 4: every pad empty, nothing happens.
- 5: two pandas still mean one runner.
- 6: on leave it stops at once and does nothing without a profile; on rejoin the timer starts fresh.
- 7: a REAL temp profile (rejoin with SaveOff) never runs.
- 8: the panda sold during the dash, so nothing is collected; placing it again starts a fresh timer.
- 9: the target boss moves during the dash, so nothing is collected.
- 10: the panda goes to the crate, so the runner stops.
- 11: rebirth keeps the panda placed and the interval goes on.
- 12: an Auto Collect owner: cash equals the sum of the collect rows, never more than the pads held plus their fill.
- 13: flag off: no loop, no PandaRun, nothing collected, Roo alone in the rotation; flag on: the panda's week, the star rule (no second copy), the income is a Rare of B x stars.
- off: under the Live flag set nothing runs, and there is no `Boss_sp_scrap` in Workspace.

## Lines other owners need
- **M75-SETUP / wave-end merge:** uncomment `-- table.insert(Ids.SPECIALS, "sp_scrap") -- M75-PANDA-JOIN` in `Shared/Ids.lua` in the SAME change that lands `Models.creatures.sp_scrap` (both skins) and `Icons.portraitSpScrap` (both skins; 0 = not uploaded). Then re-run Rotation (its R1 switches to the two-entry branch) and CheckSkin.
- **M75-UI (gui A):** the `Config.Specials.ROWS.sp_scrap.collectEveryS` key exists with that exact name (45). `PORTRAIT_SPECIAL.sp_scrap` has landed. `Names.creatures.sp_scrap` is "Rascal Ringtail" in both skins (already landed by gui A). The stub's Names builds from `Ids.ALL_CREATURES`, so after the JOIN line its explicit key must not clash.
- **M75-MOVES (client):** `PandaRun` = `"<spotIndex>:<server time>"` (`%d:%.3f`, `workspace:GetServerTimeNow()`). It is set once per run and is nil when the runner stops, so handle nil. The collect lands `dashS` (0.6 s) after that time, followed by the normal `Base.Collected`.
- **`Systems/Base.lua` / `Controllers/Base.lua` owner (W3 merge, a finding outside my files):** `Base.precious` (line 690) and the client line 813 treat only `Ids.SPECIAL` (Champ Roo) as precious. The giant and the panda sell without the strong confirm. Suggested fix: `Ids.isSpecial(b.creatureId)`. A question for M75-SEC.

## TEAM CALLs
M75-P-1 (the JOIN line), M75-P-2 (wait for the offline summary), M75-P-3 (an empty interval is used up), M75-P-4 (timer per player; nil PandaRun; re-check after the dash), M75-P-5 (`EnteredZone7`).

## On-screen checks owed (UNVERIFIED until the main session looks)
1. RED_PANDA on, a panda placed (`GrantBoss sp_scrap,to=3`) and `HFB_PandaEvery = 5`, phone size: the panda dashes to the fullest pad, slaps, comes back; the pad empties, the cash counter rises, the collect feel plays (that client half is M75-MOVES').
2. RED_PANDA off: the panda stands still and nothing is collected.
3. Rewards with the JOIN line in: the NEXT WEEK card shows the panda (M75-UI).
