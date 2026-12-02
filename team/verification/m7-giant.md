# M7 W1: the giant and the Boss Hours, server (scripter A, opus, 2026-12-02)

Brief: `requirements/m7-w1-common.md`; spec `roadmap/m7-spec.md` 1.1-1.5 and 4.1; numbers `m7-numbers.md` 1.1-1.3 and 3 (they win);
contract `m7-contract.md` sections 0-5, 7 (W1 scripter A), 8. Flags `GIANT` + `BOSS_HOURS` (the giant: both), `CALENDAR` (Titan Hours,
Rush Weekend). Off on Live (unchanged), on in Studio.

## What changed (game repo `projects/huss-for-bosses`, nothing committed)
| File | Change |
|---|---|
| `src/ServerScriptService/Systems/Giant.lua` (new) | The Boss Hour clock (calendar time = `os.time()` + `CalendarOffset`; `Shared/Calendar.bossHour`, with a local copy only if that module is missing), spawn / leave of `z1_giant` through Roam, the 30 s late-start rule, banners `giantSoon` / `giantHere` / `giantLeaving` / `giantGone`, `Giant.canFight` (tutorial, closed, wonThisHour), `Giant.powerFor` (max(40, 1.5 x Power)), `Giant.resolveWin` (ONE claimed mutate: `events.giant` + the grant; first / star / back / boost; the boost is the Boosts claim's own write right after), the reveal through `Fight.decorate`, attributes `GiantWins` / `GiantWonHour`, hooks `GiantForce`, `SetGiant`, `SetSpecial`, `CalendarOffset`; a carry safety net (below) |
| `Systems/Fight.lua` | `Fight.decorate(fn(player, fight?, state, payload))` before every Fight.State send (started, refused, win, loss, run); the giant: refusals first in the order tutorial / closed / wonThisHour (flags off = `bad`, silent), Power from `Giant.powerFor` read once at start, band always `hard`, REL-FIGHT-1's cut read at the fixed 1.5, `f.giant` / `f.giantHour`; `Giant.resolveWin` before the win's Fight.State; a giant win whose write failed does not mark it beaten |
| `Systems/Roam.lua` | Kind `giant`: `Roam.spawnGiant(endsAt, loop?)`, `Roam.removeGiant()`, `Roam.giantLoop()` (6 waypoints on an ellipse in zone 1's far half, fitted to the keep-outs), `Roam.giantFace()`; shared like the Titan (holds not exclusive, never `taken`, never captured, not counted in the zone's live count, never in a roll, Rare Rush never touches it), notices nobody, steps round nobody, its box scaled to `ROOM_HEIGHT` 28; lands at the waypoint nearest the far wall facing away from it and stands its last `LEAVE_S` facing away (the animator's ask) |
| `Systems/Events.lua` | `titanRule` honours the Titan Hour windows (CALENDAR); Rush Weekend's 10 +/- 2 min gap (CALENDAR; an `EventTimes` rush override wins in Studio); `titanHourStart` / `rushWeekendStart` at a window's start; Events.State + `giant`, `giantNext` (GIANT + BOSS_HOURS), `titanHour`, `titanHourNext`, `rushWeekend`, `rushWeekendNext` (CALENDAR), times on the real clock; `Events.announceKey`, `Events.sendStateAll` |
| `Systems/Income.lua` | Specials earn like `Ids.SPECIAL_TIERS[id]` of B x `Specials.ROWS[id].incomeMult` x (1 + 0.25 x stars) (Champ Roo: `DAY7` tier / mult, unchanged at 0 stars); `Income.starMult`, `Income.starsOf`; `perSecond` gains `stars`; `rate` reads the owner's stars |
| `Systems/Base.lua` | `Base.payload` special spots + `stars` (only when > 0); sale value counts stars; re-sends the plot when `specials` changes; scripter B's line applied: the special's `levelCap` comes from `Config.Upgrades.specialCapShown(p.zonesBeaten, b.level)` (never below its own level; `capped` unchanged) |
| `Shared/Ids.lua` | `parseRoamer("z1_giant")`, `roamer(1, "giant")`, `SPECIAL_TIERS`, `parseCreature` / `rarityOf` for every `SAVE_SPECIALS` id, `isSpecial` covers `SAVE_SPECIALS` (TEAM CALL M7-A-1), `PORTRAIT_SPECIAL.sp_giant`, `EVENTS` + giant / titanHour / rushWeekend, `EVENT_ANNOUNCES` + the six W1 keys + `meterFull` (scripter B's), `GIANT`, `GIANT_ROAMER`, `GIANT_REFUSALS`, `GIANT_REWARDS` |
| `Shared/Net.lua` | The M7 block after Leaderboards: `Profile.Seen` (c2s, rate 1; scripter B handles), payload growth of Events.State / Announce, Fight.Start / State, Base.State. `FAMILY_COUNT` 19 |
| `Shared/TestHooks.lua`, `team/test-hooks.md` | `CalendarOffset`, `GiantForce`, `SetGiant`, `SetSpecial`, `MeterSet`, `MeterTarget` (B's, from the contract rows), `GiantShow` (the animator's line) |
| `Config/Giant.lua` | W0-GD values (ROOM_HEIGHT 28, LEAVE_S 2.5), `LOOP_PAUSE_S` 2, `LOOP_ACROSS` 0.55, `LEVELS` (Q-M7-GD-1) |
| `Config/Zones.lua` | `POWER.sp_giant` 40, `INCOME.sp_giant` 8 only |
| `studio/checks/ContractM7.lua`, `GiantA.lua`, `GiantInstall.lua` (new) | The checks below |

The giant's model is not in the place yet (modeler: `verification/m7-model-import.md`, import blocked). The server builds against the
fallback: no `Boss_sp_giant` template and no skin row, so `Roam.extent` uses a 4-stud box scaled to 28 (source `fallback`). Clients
draw nothing for it until the Models row exists (or Controllers/Giant's stand-in rig): see "Lines for other owners" 4.

## Checks (Studio)
Run 2026-12-02 (11:35-12:15 UTC) by scripterA-m7w1 holding the `studio` lock, in the open place (PlaceId 139279056607944, marker set),
after a DevSync of `src/` (244 files). Every play call on the stand-in profile: `HFB_SaveOff` and `HFB_AgentGuard` set as the last
edit step and read back before each Play (`SaveOff true Guard true` every time). Installed with Gate `install` + `checks/GiantInstall.lua`.

| Check | Mode | Result |
|---|---|---|
| `checks/ContractM7.lua` (A Ids, B Config, C the clock incl. Shared/Calendar agreeing with Giant's copy at 3,000 times, D rewards / income / rebirth, E Net and seams, F hooks) | edit | **28 PASS, 0 FAIL** |
| `GiantA` a: gate items 2 and 8 (warning, start on the hour, State on the real clock, same endsAt for a later join, the loop, shared / never taken / never rolled, leaving / gone, mid-hour 20 s left not shown / 300 s shown with 300 s left, last hour 213 with no next, after END nothing, flags off = nothing, GiantForce) | play | **21 PASS, 0 FAIL** |
| `GiantA` b: gate item 3 (refusal order tutorial / closed / wonThisHour; refusal State hard band; Power floor 40, 1.5x, read once; cut x0.363; first win: crate once, specials + events in one write, the reveal on the win's State, attributes, no carry; second claim refused; failed write grants nothing and the hour stays open; the retry wins a star) | play | **15 PASS, 0 FAIL** (first run 14/1: the induced failure's own warning counted; the check now discards that one expected line) |
| `GiantA` c: gate item 3 (loss on hearts, run, leave, timeout: nothing granted, the hour stays open) | play | **10 PASS, 0 FAIL** |
| `GiantA` d: gate item 4 (wins 2..5 a star each; x2 income at four; crate once; win 6 = +600 s 2x Power only; sold then won = back with 4 stars; hour ends mid-fight: the fight wins and counts for its hour; new start `closed`; rebirth keeps it) | play | **11 PASS, 0 FAIL** |
| Regression: CoreLoop a, b | play | 20/0, 36/0 |
| Events a, b, e / s, s2, c / d | play | 19/0, 24/0, 12/0 / 6/0, 10/0, 17/0 / 9/0 |
| Events r | play | 6/2 after Events/d in the same session (its rush extras were still alive); **8/0 alone in a fresh session** (GateData runs it after other calls; order-dependent, not M7) |
| FightBack a, b / c / c2 / d / e | play | 16/0, 14/0 / 24/0 / 11/7 after c in the same session, **18/0 fresh** (GateData marks it `fresh`) / 18/0 / 18/0 |
| FightClock p, a / b / c, d / n | play | 9/0, 8/0 / 6/0 / 7/0, 7/0 / 8/0 |
| Rewards a, b, c, e / d / f | play | 36/0, 16/0, 32/0, 12/0 / 18/0 / 28/0 |
| Saving a, b, c / d, e | play | **59/1**, 20/0, 24/0 / 47/0, 14/0. The one FAIL (a, "saved record holds ids only ... `.invites.today` key") is the skin-name scan matching the NEW `Names` row `today = "today"` (gui-designer's uncommitted edit, `Skins/brickbrawl/Names.lua` line 193), not this task: a Names value equal to a save key. For the gui-designer / orchestrator |
| `checks/Features.lua` (flags; GIANT / BOSS_HOURS forced off and on are also GiantA a15-a17) | edit | **14 PASS, 0 FAIL**. The console also shows stale "Attempted to call require" stacks from old Features module instances' edit-mode `AttributeChanged` listeners (earlier syncs' publish calls), unrelated to M7 |
| `tools/gate_scans.py` / `check_guard.py` / `check_features.py` / `check_skin.py` | repo | 7 of 7 clean / 0 without the guard / 29 flags, 0 problems / 0 hits |

Studio left in edit mode, Gate `cleanup` run (TmpChecks, TmpChecksData, probes removed), Workspace attributes `HussForBosses` only, lock
released. Not saved, not published, nothing committed.

Seen in the runs, for other owners: Analytics logs `BossCaptured` (tier 4) on every giant win, because Systems/Carry begins the carry
before Systems/Giant takes it off (line 1 below fixes both).

Lines received and applied (noted per the orchestrator): scripter B's `Config.Upgrades.specialCapShown(p.zonesBeaten, b.level)` in
`Base.payload`; the animator-vfx's two lines (`GiantShow` hook in TestHooks + test-hooks.md; the arrival at the waypoint nearest the far
wall facing away from it and its last LEAVE_S standing still facing away, in Systems/Roam).

## Lines for other owners (I did not edit these files)
1. **`Systems/Carry.lua` (no W1 owner; W2 scripter E / the orchestrator)**: the giant is never carried. In `Carry.start`'s
   `Fight.onEnd` listener replace the condition with
   `if state == "win" and player.Parent == Players and not (f :: any).giant then`
   Until then `Systems/Giant` takes such a carry off at once (`Carry.lose(player, "giant")`, counted in `Giant.stats.carryUndone`):
   the client sees the carry flash for a frame and Leaderboards' "bosses" board counts one capture. Both go with the line.
2. **`Systems/Tutorial.lua` (orchestrator)**: the fallback target must never be the giant (the tutorial refuses its fight). Line 355:
   `return info ~= nil and info.zone == 1 and info.variant == nil and info.kind ~= "giant" and freeFor(player, x)`
3. **`Controllers/BossVisuals.lua` `takenFor` (orchestrator / W2 ring owner)**: many players fight the giant at once, so another
   player's fight must not draw it "taken" (ghost): `... and rec.kind ~= "titan" and rec.kind ~= "giant" and rec.v ~= "titan"`
4. **`Skins/brickbrawl/Models.lua` and `Skins/stub/Models.lua` (modeler / orchestrator)**: until the import lands, a stand-in row so
   clients draw something at the server's 28 studs (the Titan's look rule; Roam scales the box to `Config.Giant.ROOM_HEIGHT` anyway):
   `C.sp_giant = { model = C.z1_t6.model, bodyType = C.z1_t6.bodyType, heightStuds = 28, groups = C.z1_t6.groups, textureId = C.z1_t6.textureId, standIn = true, baseId = "z1_t6", scale = 28 / C.z1_t6.heightStuds }`
   (after the M6 batch-A block, where `z1_t6` is real). The real row replaces it (`m7-model-import.md`).
5. **`Shared/Ids.lua`, the change that lands sp_giant's skin rows (the W2 Ids owner)**: `Ids.SPECIALS = { Ids.SPECIAL, "sp_giant" }`
   (contract 2). Until then `Ids.isSpecial` already answers for it (TEAM CALL M7-A-1).
6. **`Skins/*/Names.lua`, `Skins/*/Icons.lua` (gui-designer)**: `creatures.sp_giant`; the refusal lines (spec 1.6) for `tutorial`,
   `closed`, `wonThisHour`; `portraitSpGiant = 0` in both Icons (0 = the reveal fallback, never an empty frame).
7. **`Systems/Upgrades.lua` (scripter B)**, Q-M7-GD-1 option (b)-(d) as one value: in the special's cap branch (line 87)
   `if boss.creatureId == Config.Giant.CREATURE and Config.Giant.LEVELS == false then return "specialCap" end` (or the file's refusal form).
8. **`Config/Analytics.lua` (orchestrator)**: `GiantWin = { value = "win", fields = { "rebirthBucket", "dayOfEvent" } },` (spec 8) and
   the `EventJoined` comment `kind titan|rush|giant|titanHour|rushWeekend`. Then scripter A adds the call in `Giant.resolveWin`
   (removed now: `check_analytics` refuses a call without its row).
9. **The client (gui-designer, `Ui/FightOverlay` / the fight button)**: a loss puts the usual 5 s cooldown on the giant for that
   player, refused `closed` like any boss; while `Events.State.giant` is present, show the cooldown, not "The giant is asleep".

## On-screen checks owed (main session, computer use; UNVERIFIED until looked at)
1. Phone 874 x 402 and desktop, `HFB_GiantForce = "start,s=120"` in edit mode is not possible (state hook needs a server): in play,
   set it from the command bar of the server: the giant appears in zone 1's far half (stand-in or model), stands 2.5 s, then walks
   a slow loop; banners giantHere / giantLeaving / giantGone in order; nothing in zone 1's near half changes.
2. Walk to it and FIGHT: the ring reads hard; win (Power 50): the reveal card ("YOU KEPT IT!"), the giant in the crate, nothing on
   the head (watch for a one-frame carry flash until line 1 lands).
3. Two Studio clients (Test > 2 players): both fight it at once; neither sees it ghosted while the other fights (needs line 3).
4. `HFB_Flag_GIANT = "off"` mid-hour: the giant is gone, no banner, the chip has no giant row.

## Team calls (in `decisions.md`)
M7-A-1 .. M7-A-9 (below in decisions.md).
