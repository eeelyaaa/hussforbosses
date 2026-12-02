# M7 W1 merge (scripter-w1merge, opus, 2026-12-02)

The cross-owner lines left open by W1 (`m7-giant.md`, `m7-meter-calendar.md`, `m7-giant-feel.md`, `m7-event-chip.md`), the two
regressions, and the wave-end smoke on the combined build. TEAM CALLs M7-MERGE-1..8 in `decisions.md`. Game repo only; nothing
in ro-team except one inbox note. Not saved, not published, nothing committed.

## 1. Lines applied
| Line (from) | Change | File(s) |
|---|---|---|
| Carry skips a giant win (giant 1) | `... and not (f :: any).giant` in `Carry.start`'s `Fight.onEnd` | `Systems/Carry.lua` |
| Giant's carry safety net | removed (`Carry.lose(player, "giant")`, `stats.carryUndone`) | `Systems/Giant.lua` |
| No BossCaptured for a giant win | the event comes from `Systems/Analytics`' own `onFightEnd`, not Carry: it now skips `f.giant` (GiantA/b: BossCaptured 0, was 4 per win) | `Systems/Analytics.lua` |
| Tutorial fallback target (giant 2) | `... and info.kind ~= "giant" and freeFor(player, x)` | `Systems/Tutorial.lua` |
| BossVisuals takenFor (giant 3) | `rec.kind ~= "giant"` | `Controllers/BossVisuals.lua` |
| Stand-in Models row (giant 4) | `C.sp_giant` = z1_t6 at 28 studs, `standIn = true, baseId = "z1_t6", scale = 28 / 14`, marked STAND-IN, both skins | `Skins/brickbrawl/Models.lua`, `Skins/stub/Models.lua` |
| Ids.SPECIALS (giant 5) | `{ Ids.SPECIAL, "sp_giant" }` (ALL_CREATURES 39) | `Shared/Ids.lua`; `Config/Giant.lua` comment |
| Names / Icons (giant 6) | `creatures.sp_giant = "Grumble Hill"` (PROVISIONAL); `ui.giantRefusals { tutorial, closed, wonThisHour }` (spec 1.6 wording); `portraitSpGiant = 0` both Icons; stub mirrors | `Skins/*/Names.lua`, `Skins/*/Icons.lua` |
| Upgrades LEVELS (giant 7) | `Config.Giant.LEVELS == false` -> `specialCap` refusal for the giant | `Systems/Upgrades.lua` |
| Analytics rows + calls (giant 8, meter-calendar) | `GiantWin { value win, rebirthBucket, dayOfEvent }`, `MeterFilled { value seconds, players }`, EventJoined comment; calls in `Giant.resolveWin` and `Meter` fill (once per fill). 18 custom names of 100 | `Config/Analytics.lua`, `Systems/Giant.lua`, `Systems/Meter.lua` |
| Fight button cooldown (giant 9) | `Ui/Toasts`: a refusal on `z1_giant` says the giant's own line; `closed` while `Events.State.giant` is up = the post-loss cooldown -> the usual "Wait a moment.", never "asleep". `{time}` from new `EventChip.giantNow()` | `Ui/Toasts.lua`, `Ui/EventChip.lua` |
| SEEN_REPORT stale | `"calendar"` (the Profile.Seen key); EventChip sends it | `Config/Calendar.lua`, `Ui/EventChip.lua` |
| Checks rebaselined | ContractM7 A3 (2 specials, 39), Analytics a15 (18 + samples), ContractM5 D12 (18) | `studio/checks/` |
| New check | `studio/checks/FlagsOffM7.lua` (flags-off smoke, play) | |

Not built (not in the lines): the fight button text "BEATEN. Next in 51:20" (spec 1.6 item 7).

## 2. Regressions
**Saving/a 59/1.** Cause: the a5 scan collects every Names value and flags a save KEY equal to one; gui-m7w1's new calendar word
`today = "today"` equals the save key `invites.today`. Renaming the Names key would not help (the value matches). Fix: the scan skips
identifier-shaped words (`^%l[%w_]*$`; only "today" and "tomorrow" in brickbrawl). Saving/a **60/0** (twice), b-e 20/0, 24/0, 47/0, 14/0.

**ScreensUp 5 FAIL "HUD slot shows the affordable badge".** Cause: check order, no product change. `Ui/Alerts` keeps state per module
instance; once an earlier edit check wires `Alerts.hook` (TextFit does, as do UiFun, ScreensRewards, ScreensW5, ScreensPlaytime,
RewardsBadge), opening the Upgrades panel acks the slot (clear-on-open, friction F7) and the badge goes, but the row asserted it with
the panel open. Reproduced: 3177/0 right after a sync, **3172/5** after TextFit in the same instances. Fix (`checks/ScreensUp.lua`): the row
runs on a fresh `Alerts.reset()` and is checked before the panel opens. Result **3177/0** in the hooked state and again after a fresh sync.

## 3. Smoke (Studio MCP, lock `scripter-w1merge`; one DevSync at start (244 files) and one after the Analytics fix (1 updated))
Stand-in profile every Play (`HFB_SaveOff` + `HFB_AgentGuard` set last, read back). "Fresh" = its own play session; FightBack and
Huss/c fresh sessions started from a wiped stand-in (`HFB_Wipe`), as the gate's order gives them.

| Check | Mode | Result |
|---|---|---|
| ContractM7 | edit | 28/0 (twice, before and after the second sync) |
| Features | edit | 14/0 |
| Calendar / Meter | edit | 49/0 / 34/0 |
| GiantFeel (edit rows) | edit | 31/0 |
| ScreensM7Chip / HudViews / RunButtonDesktop / TextFit | edit | 518/0 / 287/0 / 112/0 / 1121/0 |
| CheckSkin | edit | 13/0 |
| ScreensUp | edit | 3177/0 (see 2) |
| ContractM5 | edit | 56/0 |
| RelModelEdit (extra: SPECIALS grew) | edit | 8/0 |
| CoreLoop a, b | play | 20/0, 36/0 |
| Upgrades/a | play | 24/0 |
| Saving a-e | play | 60/0, 20/0, 24/0, 47/0, 14/0 |
| Events a, b, e, c, d | play | 19/0, 24/0, 12/0, 17/0, 9/0 |
| Huss a / c (fresh) | play | 30/0 / 23/0 |
| Rewards a-e / f (fresh) | play | 36/0, 16/0, 32/0, 18/0, 12/0 / 28/0 |
| Tutorial a; b, c, d (one session, c needs b); e, f, g, h, i, j (each fresh) | play | 18/0; 12/0, 9/0, 20/0; 9/0, 6/0, 5/0, 5/0, 6/0, 10/0 |
| FightBack a, b, c, d, e | play | 16/0, 14/0*, 24/0, 18/0, 18/0 |
| GiantA a, b, c, d (each fresh) | play | 21/0, 15/0 (after the Analytics fix: GiantWin 2, BossCaptured 0, fields rebirthBucket "0", dayOfEvent "1"), 10/0, 11/0 |
| Analytics/a (a15 = 18 names) | play | 31/0 |
| **All M7 flags off** (26 Live-off flags forced off from server start): FlagsOffM7 | play | **10/0**: every flag off on server and in the client copy; Events.State has no M7 key; no giant even with GiantForce; Fight.Start z1_giant 'bad'; no HussMeter, a paid release counts nothing; Profile.Seen refused 'off'; no M7 analytics |
| CoreLoop/a with all M7 flags off (same session) | play | 17 functional rows PASS; 3 harness FAILs by design (the 26 `HFB_Flag_*` hooks still set; the "GiantForce ignored" warning my O3 probe caused) |
| `tools/gate_scans.py` / `check_guard.py` / `check_features.py` / `check_skin.py` | repo | 7 of 7 clean (check_analytics: 18 custom, 0 problems) / 319 scripts, 0 without the guard / 29 flags, 0 problems / 0 hits |

\* FightBack/b was 13/1 ("spots changed with no place or collect") twice on a stand-in still holding a placed boss from Tutorial/d
(offline pad income moves `spots`); **14/0** on a wiped stand-in, as the gate's order runs it (before Tutorial). Order, not code.

Also seen: `checks/StandIns.lua` 11/2: (1) "z1_t0 resolves to its own model ... six groups" and (2) "BossStandIns: 1 templates, n=0"
(it now wants a `Boss_sp_giant` stand-in template, which only `studio/SetupBosses.lua` makes: a world step not run here; it goes with
the import). (1) is not from this merge (z1_t0 untouched). Not in the smoke list; for the import task.

Harness notes: CheckSkin leaves `HFB_ForceSkin = "stub"` (its part 2): my first GateAuto batch ran under the stub (CoreLoop/a 19/1
"server skin"), discarded and rerun under brickbrawl. GateAuto batches ran very slowly in wall time; the rest went through
`run_script_in_play_mode` one call each.

Left: Studio in edit mode, Workspace attributes `HussForBosses` only, Gate cleanup run (TmpChecks, probes, HFB_ attributes), my helper
modules and `HFB_GateAuto` removed, both `TutFixProbe` ScreenGuis removed from StarterGui (StarterGui empty), lock released.

## 4. On-screen checks owed (main session, computer use; UNVERIFIED)
1. Phone 874x402 and desktop, a giant up (`HFB_GiantForce = "start,s=300"` from the server command bar in play): the stand-in giant
   (Star Golem drawn at 28 studs) in zone 1's far half; nothing on the head after a win (no one-frame carry flash any more).
2. Giant refusals as toasts: Power ok but tutorial not done -> "Beat your first boss first."; after a win -> "You beat it this hour!
   Next in M:SS"; lose to it, tap FIGHT again within 5 s -> "Wait a moment." (not "asleep"); with no giant up (GiantForce stop) tapping a
   stale FIGHT -> "The giant is asleep. Back in ...".
3. Two Studio clients fighting the giant at once: neither sees it ghosted (takenFor).
4. Any size with all M7 flags off: no event chip, no meter bar, no giant, the HUD as the published build.

## 5. Not done / open
- `checks/StandIns.lua` BossStandIns row needs `SetupBosses` for sp_giant's stand-in template, or the real import (`m7-model-import.md`).
- `checks/ReleaseUi.lua` U2 (every ALL_CREATURES id resolves to a real-model portrait) was not run; with `portraitSpGiant = 0` and a
  stand-in row it may need the import or a stand-in allowance.
- Base.State still shows the zone cap for the giant if the manager picks a "no levels" option (Q-M7-GD-1 b-d); the server refuses.
