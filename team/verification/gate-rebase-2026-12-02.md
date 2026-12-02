# GATE-REBASE, 2026-12-02 (scripter-rebase, Sonnet)

Re-baselines the check rows the overnight gate left failing because earlier approved, published changes were never carried into the checks
(`release-2026-12-02-overnight-gate.md`, section 5). Only `studio/checks/*` changed. No game code touched, no real game bug found. Nothing saved, published,
committed or pushed.

**Profile rule.** Stand-in profile only. Every session: gate installed in edit mode, then `HFB_SaveOff = true` and `HFB_AgentGuard = now + 1800` set as the LAST
edit-mode step and read back in the same call (`ARMED true 1800`). Every GateRun session moved to `HFB_Studio_GateStandIn` (`StandIn: OK ... first session temp`).
PlayStop moved to its own store `HFB_Studio_PlayStopCheck`. The manager's `HFB_Studio_Players` record was never loaded.
**End state.** Edit mode; Workspace attributes `HussForBosses` only; TmpChecks / TmpChecksData removed (Gate cleanup); studio lock released.
Run counts below are PASS/FAIL per fresh play session; each row ran at least twice on its final file.

| Row | Old expectation | New expectation | Why | Runs |
|---|---|---|---|---|
| BurstValues/a (4 fails) | r 1.5/2/3/5 won in 2/3/4/7 bursts (all-three) | the burst count is computed: `ceil(maxHealth / (Power x units x dmgMult))`, units 8 (three) or 4 (two), `dmgMult = (1/r)^2.5` above r 1 (read from the fight and checked against `Config.Fight.overPowerMult`). r <= 1 keeps the old table (asserted: mult 1, N = old count). r 1.5 = 6 bursts, r 2 = 15 won exactly. r 3 (59 bursts) and r 5 (350) cannot be played out: 3 bursts, the bar drop is checked to 1% against the formula, N x 1.02 s > 22 s asserted, fight ended with "run", 5.2 s wait for the pad | REL-FIGHT-1 (11-30): every punch above r 1 is cut; the old counts are the r <= 1 case. r 5's "fight starts" failed only because the r 3 fight was still running to the clock | 26/4 before; **40/0, 40/0, 40/0** |
| BurstValues/b (7 fails) | r 1.5/2/3/5 all-two won in 4/5/8/13 bursts | same rule; r 1.5 = 11 bursts won exactly; r 2 needs 29 x 1.02 = 29.6 s (a win with no margin, not played out), r 3 / 5 partial | REL-FIGHT-1. B22 rows unchanged and pass | 12/7 before; **38/0, 38/0, 38/0** (first run 37/1: my "past the 30 s clock" row was wrong at 29.6 s, reworded to the 22 s loop budget) |
| Huss/c (2 fails) | Hard (Power 20 vs 25, r 1.25): a tap deals 20 (health 230), a two deals 20 x 4 | M = 0.5724 (asserted from the config and the fight): tap deals 20 M = 11.45 (health 250 - 20 M), the two 80 M = 45.8. New row: the cut itself | REL-FIGHT-1 | 20/2 before; **23/0, 23/0** |
| FightClock/b (1 fail) | r 4, perfect releases: a win before the clock ("paper 17.9 s") | r 2 perfect still wins before the clock; r 4 perfect never wins: a loss (the clock's at 30 s in the first run, the hearts' at 11.9 s in the later three: both seen) | REL-FIGHT-1 (release-fight-difficulty.md: perfect wins to about r 2, loses from r 2.5) | 4/1 before; first run 6/0 (clock loss), then 5/1 (my row demanded reason "time"; a strike-driven heart loss is equally correct), then **6/0, 6/0** with the row "a loss, no win" |
| E2EM5 M10a (1 fail) | the Bag Brute is back >= 9.5 s after the win ("10 s") | back RESPAWN_S (3 s) after it leaves: a watcher task records the first time it is present and not beaten for the player; asserted 2.6 .. 6 s (measured 3.1, 3.0). Row 1 of M10a relabelled | REL-BOSS-1/-3: anchors follow the roll rule, `RESPAWN_S` 6 -> 3. The old row printed the elapsed time of the carry/place steps (8.1 .. 8.8 s), not the respawn | 23/1 before; **24/0, 24/0** |
| E2EG3 N6 (1 fail) | a new roll >= 5.6 s later | `RESPAWN_S - 0.4 .. RESPAWN_S + 1` (read from the config; measured 3.1) | REL-BOSS-3 | **22/0, 22/0** (both include N9) |
| E2EG3 N9 (1 fail) | `setPower(need)` then rebirth, Power must be < need | `setPower(need + 1)` | Not a game bug: PACE-2's first threshold (1M) equals the Power N6 set. `setPower` waits for "Power == v", so it returned at once, the rebirth reset Power to 0, and the still-pending `HFB_SetPower` hook put 1e6 back (N9 read 1000000, N10 saved 1000000). A value different from the current Power removes the race | **22/0, 22/0** |
| SkinCheck3/load (1 fail) | a save under the stub equals the record under brickbrawl (strip drops lock, leftAt, spots, carry) | the check now prints the differing keys; the only one was `playtime.day` (0 -> 20789, the day number the playtime rewards stamp at a join), a clock field. `strip` also drops `playtime.day`; every other key compared | not skin dependent. Printed diff: `rec.playtime.day: 0 -> 20789` (1 key) | 6/1 before; first run 6/1 with the diff, then **7/0, 7/0** (`save` 5/0 each time; `differing keys (0)`) |
| PlayStop | NOT RUN (it wrote the manager's `HFB_Studio_Players/player_28683760`) | its own check store: the play step refuses to run unless SaveOff or the AgentGuard is set (the start join is a temp profile) and refuses if the real profile is live; leaves that session, clears SaveOff, sets `STORE_BASE = "PlayStopCheck"` (DataStore `HFB_Studio_PlayStopCheck`, key `player_<id>`), joins, sets Power to a random value and stops with no save. Step 3 reads that store, then removes the record and the folder | the standing profile rule; same method as `checks/StandIn.lua` | **PASS 2 of 2**: "the Play stop saved the last change (power 758201.25 / 619361.25)", "released the lock (null)"; `moved to HFB_Studio_PlayStopCheck/player_28683760 (first session temp ...)`. Gate modes playstop1/playstop2 unchanged and work |

## Files changed (all `studio/checks/`)
BurstValues.lua, Huss.lua, FightClock.lua, E2EM5.lua, E2EG3.lua, SkinCheck3.lua, PlayStop.lua. `Gate.lua` / `GateData.lua` needed no change (no expectation lives there).
`check_guard.py`: 311 scripts, 0 without the guard.

## Left alone (as asked)
Curves/m5 (game-designer), UiFun A6/A8/A16, ScreensTutorial step 6, TutorialPhone 640x300.

## Notes for the next gate
- BurstValues/a runs about 66 s in the MCP (was about 75 s before; the lost fights no longer run to the clock) and still returns.
- FightClock/b r 2 now takes about 20 s (a win), r 4 ends at about 12 s by hearts.

## Curves/m5 re-baseline (scripter-curvesrun, 2026-12-02)
`Curves/m5` bands replaced from `requirements/m7-numbers.md` section 5 (milestones, income, Power, powerToZone, M4 floor medians; income at 120 min 11.41M / 16.675M / 27.19M, band 9.13M to 33.98M; M4 floor rules unchanged). Two fresh play sessions: **27 / 0, 27 / 0** (income at 120 min 16,602,500 = x1.00 of the median; floors pass; first boss 29 s, zone 6 at 3,580 s). `Curves/a-good10` twice: **5 / 0, 5 / 0** (4.395 and 4.400 per s vs paper 4.49). A first m5 run showed 26 / 1: CheckLib counted the stand-in `HFB_SaveOff` as a leftover; fixed in `CheckLib.lua` (ignored while `HFB_AgentGuard` is set).
