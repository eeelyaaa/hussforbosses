# M5 W5-FIX-A: rules and logic (scripter-w5fixa, opus, 2026-11-29)

Base 651f35c + TUT-FIX-2's uncommitted tree. **Nothing ran**: no Studio, no lock, no sync (the brief). Luau was re-read and run
through a block-balance scan (every changed file balanced); there is no parser outside Studio. G5 runs everything below.

## 0. The fight clock interface (for the gui-designer and the audio-specialist: read this first)

**Server, `Fight.State`** (every state of a running or ending fight; `Systems/Fight.statePayload`):
| field | type | meaning |
|---|---|---|
| `endsAt` | number? | server time (`workspace:GetServerTimeNow()`) the boss wins at; **nil = no clock** (the tutorial's fight, T5/T6) |
| `timeLimitS` | number? | the limit this fight started with (`Config.Fight.TIME.LIMIT_S` 30, or `HFB_FightTimeS`) |
| `timeLeft` | number? | seconds left when this payload was sent (convenience; count from `endsAt`) |
| `clockHint` | true? | on `started` only: the profile's first clocked fight (saved flag `FightClockSeen`): show "Hurry! Beat it before time runs out!" at 10 s only then |
| `newcomer` | number? | on `started` only: 1..3 when the newcomer ramp lengthened this fight's wind-up (`windupS` already includes it) |
| `state = 'loss'`, `reason = 'time'` | | lost on the clock: same knockdown, knockback and 5 s cooldown as any loss. Line: "Time's up! Get more Power and try again." |

**Client, `Controllers/FightEvents`** (emitted by `Controllers/Fight`, on the server clock):
| event | when | info |
|---|---|---|
| `timeWarn` | once, at `WARN_S` (10) left | `{ fightId, endsAt, limitS, timeLeft, secondsLeft, clockHint }` |
| `timeUrgent` | at `URGENT_S` (5) left, then once per whole second: `secondsLeft` 5, 4, 3, 2, 1 | same (the tick each second) |
| `timeUp` | the `Fight.State` loss with reason `time`, just before `ended` | same, `timeLeft = 0` |
| `FightEvents.clock()` | any time | the running fight's clock info with `timeLeft` / `secondsLeft` computed now, nil when none |
The clock events never clear `FightEvents.current()` (fixed: `emit` used to clear it on any non-windup name). Config the client reads:
`Config.Fight.TIME = { LIMIT_S = 30, WARN_S = 10, URGENT_S = 5, TUTORIAL = false, HOOK_MIN_S = 3, HOOK_MAX_S = 120 }`.
Punch: a fight down or up received at/after `endsAt` is refused with reason **`over`** (`Punch.Hold` / `Punch.Result`).
Tutorial State subs added: **`counterLost`** (T4 / T5 after a tutorial loss with Power >= the boss's at the start; line = that key)
and **`walkToBag`** (T2 / T3 while off the own bag pad; line = T1's key: aim the bag arrow while it shows).

## 1. What changed (all in the game repo `projects/huss-for-bosses`)
| # | Item | Files |
|---|---|---|
| 1 | **Fight clock** (M5-GD-11): `f.endsAt = startedAt + LIMIT_S` unless `Tutorial.fightClockOff` (T5/T6); `Fight.clockTick` from Punch's Heartbeat ends the fight `loss/time` once no burst of it is landing (a release received before `endsAt` plays out and may win); no slot opens, no strike resolves, no expiry lands past `endsAt`; downs/ups after it refused `over`. `Fight.stats.ended` (win/loss/run/time), `droppedAfterTime`. Titan fights: same path, same clock (LIMIT_S = `ROAM.FIGHT_EXTEND_MAX_S`, so never past hardEnd). Analytics' `FightEnd` result needs patch P4 for `time` (`f.endReason`). | `Config/Fight.lua` (TIME, lagAllow, newcomerExtra), `Systems/Fight.lua`, `Systems/Punch.lua`, `Systems/Tutorial.lua` (fightClockOff), `Controllers/Fight.lua` (state fields + stepClock), `Controllers/FightEvents.lua` |
| 2 | **SF1** as adjusted: `Fight.attackRelease(..., allow)` judges on `rx` when `rx - tr > allow`, `allow = Config.Fight.lagAllow(ping) = clamp(ping + 0.10, 0.20, 0.35)`; `Punch` samples `GetNetworkPing` once a second per fighter, keeps 5 s, uses the max (`Punch.pingFor`, `HFB_PingOverride`), clears on leave. `Fight.stats.lagJudged`. | `Config/Fight.lua` (`ATTACK.LAG`), `Systems/Fight.lua`, `Systems/Punch.lua` |
| 3 | **SF3**: T12 `Advance` refused `bad` until the server received `Profile.ScreenOpened {screen='upgrades'}` at T11 or T12 this session. Tutorial connects its own `OnServerEvent` with its own limiter key (`Tutorial.ScreenOpened`, 4/s): a second `Net.onServerEvent` would spend Analytics' per-player rate twice. Seam `Tutorial.screenOpened(player, screen)`. | `Systems/Tutorial.lua` |
| 4a | **First Rare Rush at 5 min** after the first arrival: `Config.Events.RUSH.FIRST_S = 300`; `EventTimes` key `rushFirst`; an `EventTimes` that sets `rushEvery`/`rushJitter` without it keeps the old first rule (so QUIET and S2 are unchanged). | `Config/Events.lua`, `Systems/Events.lua` |
| 4b | **Newcomer ramp**: `ATTACK.NEWCOMER_EXTRA_S = { 0.40, 0.27, 0.13 }`: fight n of a profile's first three non-tutorial fights adds that to the band's wind-up, then nothing. **No schema change**: counted in the existing saved `flags` (`NewcomerFight1..3 = true`, the Funnel's `name = true` shape, validated and kept through rebirth already), only for a profile enrolled in the M5 onboarding (`Funnel.enrolled`), so a pre-M5 save (the manager's) never gets it. Schema has no fights field (checked). `HFB_NewcomerFights` overrides and writes nothing. | `Config/Fight.lua`, `Systems/Fight.lua` |
| 5 | Friction S: #3 `POWER_GOAL_WALK_CAP_S` 6 -> 2; #5 T2/T3 off the pad -> sub `walkToBag` (server); #8 `Carry.GRAB_S` 5 -> 8; #2 rule half: tutorial loss with enough Power -> sub `counterLost`; #6 `Alerts.RULES.upgrades.clearOnOpen = true`, `SHOP.starterPackUnseen = false`. **#4 lives only in `Ui/ZoneCard.lua` (client, the gui agent's)**: patch P1 below. | `Config/Tutorial.lua`, `Systems/Tutorial.lua`, `Config/Carry.lua`, `Config/Alerts.lua` |
| 6a | **EventGuide e8**: the probe gave the real banner an `endsAt` on the guide's seam clock (t = 1000), so the banner saw the rush 100 s in the past and drew nothing (`nobanner`). It now uses real server time and steps the guide until the button is watched (3 s max), with the banner's state in the detail. | `checks/EventGuideProbe.client.lua` |
| 6b | **Hub 6,516 parts > 6,000**: the docs (Instance streaming, read today) say an Atomic model streams in whole "when a descendant BasePart is eligible": zone 3's Atomic Region starts at its gate, Z 636, 506 studs from the hub centre, so all ~700 parts came in inside the 512 radius. **Lever: zone Regions Nonatomic** (parts stream on their own distance; no client code reads a Region, scan) **+ `StreamOutBehavior = Opportunistic`** (the docs' recommendation; frees what was walked past without memory pressure). Radius stays 512. Inside the hub nothing within 512 changes; down the lane, zone 3 past 512 stops loading. Estimate at the hub centre about 5.8k, at the hub gate (Z 222, radius to Z 734) about 6.0k: **tight**; the check measures both. If the gate still fails: radius 448 (zone 3 then out of the gate's reach except its first 50 studs), one line in `SetStreamingModes`. | `studio/SetStreamingModes.lua`, `studio/BuildZones.lua` (line 137 + header), `checks/World.lua` (G5 row expects Nonatomic), `checks/PerfStream.client.lua` (+ hub_gate, `STREAM_BUDGET` lines) |

Test hooks added (`Shared/TestHooks.lua` + `team/test-hooks.md`): `FightTimeS`, `PingOverride`, `NewcomerFights`; `EventTimes` key `rushFirst`.
`CheckLib.begin` now sets `HFB_NewcomerFights 3` (unless `newcomer = true`) and, for legacy checks, `HFB_FightTimeS 120` (unless `fightAttack` or `fightClock`), so the M2-M5 checks keep their wind-ups and no old fight is cut at 30 s.

## 2. G5 runs (sync first; then `SetStreamingModes.lua` once in edit mode)
| Run | Expected |
|---|---|
| `SetStreamingModes.lua` (edit) | PASS, 0 failed (new rows: "6 zone Regions Nonatomic", "StreamOutBehavior Opportunistic") |
| `checks/World.lua` (edit) | 0 FAIL (G5 rows now expect Nonatomic) |
| `FightClock/p` | 7 PASS, 0 FAIL |
| `FightClock/a` (fresh, ~36 s) | 0 FAIL: loss `time` at 30.0 +/- 0.1, 0 hearts, then `closed` |
| `FightClock/b` (fresh) | 0 FAIL: r 1 perfect win < 3 s; r 4 perfect win before the clock (the stand-in's Speed shifts the time; paper 17.9 s at Speed 1) |
| `FightClock/c` (fresh) | 0 FAIL: c1 win after endsAt, c2 refused + loss `time`, c3 no heart |
| `FightClock/d` (fresh) | 0 FAIL: tutorial no clock, normal 30, Titan 30 (needs `EventStart` to spawn `z1_titan`) |
| `FightClock/n` (fresh) | 0 FAIL: +0.40 / +0.27 / +0.13 / 0, tutorial none |
| `FightBack/a` | +1 row (lagAllow), 0 FAIL |
| `FightBack/c` | 0 FAIL: c5 / c6 / c7 now set `HFB_PingOverride` to their lag; **c6 is now the honest 300 ms row** (was lag 0.35: at the 0.35 cap one frame of jitter judges it on receipt, the doc's stated cost) |
| `FightBack/c2` | +2 rows: f4b SF1 a (steady forged 0.35 lag, 0 ms -> `hit`, `lagJudged` +1), f4c (same client in time -> counter); f3 ceiling still counters (claimed lag 0.14 < 0.20) |
| `FightBack/b`, `d`, `e` | unchanged, 0 FAIL |
| `Fairness` w1 rows (`SendLag` 250,350 etc.) | every row >= 4/5 expected **except watch lag 300**: its release edge is 350 ms, exactly the 0.35 cap with `PingOverride` 0.35; if it drops below 4/5 that is the cap's cost (game-designer's call), not a bug |
| `Tutorial/d` | +2 rows (d7b no ScreenOpened -> `bad`, d7c 'rebirth' does not count), d8 after `screenOpened('upgrades')` -> T13 |
| `Tutorial/j` (fresh, new) | 8 PASS: walkToBag on/off the pad, fightClockOff, tutorial fight endsAt nil, counterLost at T4 and kept at T5, cap 2 |
| `Tutorial/b..i` | unchanged (g3 / h3 read `POWER_GOAL_WALK_CAP_S`: 3 s shorter) |
| `Events/a` | +3 rows (FIRST_S 300, timing().rushFirst, clockStart firstRushIn), 0 FAIL |
| `TextFit` | same count; G9 rows now: Upgrades clears on open, Rebirth does not; an unbought Starter Pack shows no Shop badge |
| `CoreLoop`, `Hazards` grace rows | read `Config.Carry.GRAB_S` (now 8): unchanged code, 0 FAIL |
| `EventGuideProbe` (EGProbe = run) | e1-e8 PASS (e8 detail `banner rush visible=true`) |
| `Perf136` stream probe (`PerfStream.client.lua`) | `STREAM_BUDGET PASS hub parts<=6000` and `STREAM_BUDGET PASS hub_gate parts<=6000`; zone counts printed |
| `TutorialLive` (client) | T12 must still pass: the real Upgrades screen fires `Profile.ScreenOpened` (G3-e patch); if T12 sticks, the client opened Upgrades before T11 |

**Gate risk (all sessions):** a play session longer than 5 minutes now gets a Rare Rush unless `EventTimes` quiets it (`rushFirst=7200`);
GateRun batches are 110 s, but a long hand session is not.

## 3. Patches for other owners
- **P1 `Ui/ZoneCard.lua` (gui, friction #4)**: in the `Hud.tutorialHolds()` branch (line ~500) drop instead of replaying:
  replace the body with `stats.droppedForTutorial = (stats.droppedForTutorial or 0) + 1; return false` (the server already wrote
  `zonesSeen` at the crossing; the card's odds reach the player at the next normal crossing as the repeat banner).
- **P2 `Controllers/Tutorial.lua` (gui/TUT owner)**: while `State.sub == "walkToBag"` at T2/T3, aim the bag arrow (as T1) and drop the
  hole on the hidden button; `State.sub == "counterLost"` now comes from the server (the client's own `enoughPower` fallback can stay).
- **P3 `Shared/Net.lua` comments**: `Fight.State` gains `endsAt?, timeLimitS?, timeLeft?, clockHint?, newcomer?`, reason `'time'`;
  `Punch.Hold` / `Punch.Result` reason `'over'`; `Tutorial.State` subs `'counterLost'`, `'walkToBag'`; `Profile.ScreenOpened` also read by
  Systems/Tutorial (T12).
- **P4 `Systems/Analytics.lua` (AN owner) + `Config/Analytics.lua` comment**: `onFightEnd` line 577 maps every non-win/run to `loss`. The fight now carries `f.endReason` (set in `finish` before the listeners run): `local result = if state == "win" then "win" elseif state == "run" then "run" elseif f.endReason == "time" then "time" else "loss"`; the FightEnd row's comment: `result win|loss|run|time`. (The doc's "FightEnd outcome gains time"; /retro reads the time share by band.)
- **P5 `Ui/Alerts.lua` + `Ui/Upgrades.lua` (gui)**: the re-arm on a newly affordable track (W5-FIX-B lists it as done).

## 4. On-screen (orchestrator, phone emulator; `HFB_SaveOff` on)
1. `HFB_FightTimeS 14`, `HFB_SetPower 10`, fight a Chomp Frog: clock events at 10 and 5..1, `TIME!` loss and the cooldown.
2. `HFB_TutorialReset`: at T2 walk off the pad: the line reads "Walk to your punching bag" (arrow is P2); lose the Brute fight by holding
   through the strikes at Power >= 10: "Tap while it's red to win!".
3. Drop a carried boss at the log: 8 s to grab it.
4. Upgrades "!" goes out when Upgrades is opened; no Shop "!" for the Starter Pack.
5. Walk hub -> zone 3 -> hub at radius 512: watch zone 3's walls and gate appear (Nonatomic: by distance, not all at once).

## 5. UNVERIFIED
Everything (nothing ran). `GetNetworkPing` on the server (pcall'd; returns 0 with none) and whether it is one-way or round trip
(used as is: round trip only widens the allowance, the cap holds). Whether `StreamOutBehavior` is writable from the MCP's edit context
(pcall'd; the row FAILs if not: then set it by hand in Workspace properties and save). The hub-gate part count (estimate ~6.0k).
A real phone: streaming out at 512 and the clock under the fight plate.
