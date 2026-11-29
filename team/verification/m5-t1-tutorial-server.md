# M5-T-1: the tutorial, server flow (G15) and the onboarding funnel marks (G14)

Scripter `scripter-t1`, opus, 2026-11-29. Wave 2, code only (no Studio lock, no sync: `m5-w2-common.md` rule 4).
**Nothing here has run in Studio.** Every row below is UNVERIFIED until the G2 gate runs it.

The manager's words: G15 "a more in depth tutorial on first join where screen goes darker and arrow appears showing
user to right spot etc. basically showing them the loop"; G14 "add roblox funnel events at some point to track what
happens to users and when". Spec: `requirements/m5-design.md` section 8 (14 steps), 9.1 (19 onboarding steps);
contract `requirements/m5-contract.md` sections 0, 1, 3, 6, 7.

## What changed (game repo)
| File | Change |
|---|---|
| `src/ServerScriptService/Systems/Tutorial.lua` | Stub filled: the server-owned state machine (below), Advance / Skip handlers, Tutorial.State, the T14 reward, the TutorialStep / TutorialReset hooks, `decideJoin` (pure), `stats`, `state`, `advance`, `skip` seams. `STUB = false`. |
| `src/ServerScriptService/Systems/Funnel.lua` | Accepts the brief's 12 (`Ids.FUNNEL`, unchanged) AND the 19 `Config.Analytics.ONBOARDING` names; alias `FirstBagPunch -> FirstHuss`; every onboarding name's first mark goes to `Analytics.onboarding` once, only for an enrolled player (flag `OnboardingM5`, set with Joined in one write on a fresh join, the Wipe hook's profile, the TutorialReset profile); `Funnel.onJoined(fn(player, fresh))`; `Funnel.enrolled`. |
| `src/ReplicatedStorage/Shared/Config/Tutorial.lua` | Added `POLL_S`, `TARGET_ROAMERS`, `ADVANCE_MIN_S`, `CARRY_GONE_S`, `BACK_ON_LOSS`, `BACK_ON_RUN` (the rest is C-1's, unchanged). |
| `src/ServerScriptService/Systems/AutoPunch.lua` | Tutorial off only: `refuse` answers `'tutorial'` and `release` answers nil while `Tutorial.holdsBack(player, 'autoPunch')` (lazy require); `stats.tutorial`. |
| `src/ServerScriptService/Systems/Base.lua` | Pad welcome cash only: in `tryPlace`'s one mutate (claim `Tutorial`), the first new boss ever placed (origin fight or crate) gets `PAD_WELCOME_CASH` ($25) on its pad and `welcomePadCash = true`; then `Analytics.economy tutorial_pad_cash`. |
| `studio/checks/Tutorial.lua` (new) | Phases a to h (below). |
| `studio/checks/FirstSession.lua` | Rewritten for the funnel (the guided walk and the arrow are now the tutorial's). |

Not changed: `Ids.FUNNEL` (no gate patch needed: Funnel reads both lists), `Data/Session`, `Data/Schema`,
`Data/Migrations` (C-1's v3 seed is right: `flags.FirstBossPlaced -> tutorialDone, step 14, welcomePadCash`; checked by
reading, and by Tutorial a6/a7), `Systems/Roam` (no patch needed, see "Bag Brute").

## How it works
- **Who gets it** (decided at the join from `Funnel.onJoined(player, fresh)`; fresh = no Joined flag at load):
  done -> nothing; step 0 + brand-new + no FirstBossPlaced -> T1; step 0 and not brand-new (a save from before M5 that
  the v3 seed did not mark, or a v4 save that placed a boss) -> marked done, no reward, never shown; step 1..14 ->
  resume through `Config.Tutorial.RESUME` (6 -> 5, 7 -> 5, 9 -> 8). In Studio the Wipe hook's fresh profile is marked done
  the same way, so the older checks that wipe keep Auto Punch and the daily claim (TEAM CALL M5-T1-2); the tutorial's
  own fresh start is `HFB_TutorialReset` (or Wipe then `HFB_TutorialStep 1`, what checks/Tutorial does).
- **Steps complete on server state or server events only** (10 Hz poll of tutorial players + listeners): T1
  `Bag.onEnter` / `Bag.onOwnPad`; T2 an accepted bag release (`Punch.stats.lastResult`, the payload Punch sends); T3 a
  two/three bag release, or `HOLD.COMPLETE_AFTER` (8) releases in T3 (then T4 carries sub `holdNice`); T4 Power >= goal
  (10, the Bag Brute; after a loss the boss's Power); T5 `Fight.onStart` on any boss; T6 the release's `counter = true`
  or the fight's end; T7 `Fight.onEnd 'win'` (loss -> T4 with `winLost`, run -> T5); T8 carrying and
  `Carry.insideOwnPlot`; T9 Carry 'placed'; T10 an `Income.stats.collects` entry > 0 since the tutorial began; T11 a
  placed boss at level 2+. Only T12, T13, T14 take `Tutorial.Advance` (rows `doneBy = 'client'`): current step only
  (`stale`), at least `ADVANCE_MIN_S` after the step began (`early`), T14 = CLAIM.
- **Out of order** (D 8 "wandering"): what the player does is latched as a fact while the tutorial runs; a step whose
  fact is already true completes the moment it is reached (fight, win and place at T1, then the bag steps: T4..T9 at once).
- **T14 reward**: `$100` and `tutorialDone` in ONE claimed mutate (the once-guard), then `Boosts.addTimed('power2x', 600)`
  (Boosts owns its key; TEAM CALL M5-T1-3), `Analytics.economy tutorial_reward`, `TutorialComplete`. A second CLAIM: `stale`.
- **Skip** from `SKIP_FROM` (5): `{ confirmed = true }` exactly; done, no reward; `Analytics.custom TutorialSkipped(step)`.
- **Hold-backs** (`holdsBack`): Auto Punch (AutoPunch, this task), badges (client reads `Controllers/Tutorial.active`),
  Starter offer (patch P1 below), daily pop-up (R-1 already reads it, and `claimable` needs `tutorialDone`).
- **First fight winnable**: the goal is the Bag Brute's own Power (10), so the fight is Fair (r <= 1: health 100, a two
  release at Power 10-15 does 40-60, x1.5 countered); T6's wind-ups are `TUTORIAL_WINDUP_S` 2.0 s (`windupOverride`, also
  at T5 while the fight runs, because Punch's first attack slot can be scheduled before T5 -> T6). A loss is still
  possible (3 strikes): the design's loss path (back to T4) is built as written.
- **Bag Brute per player**: `z1_anchor2` is an ANCHOR in M5-Z-2's Roam: never captured, beaten per player for
  `ANCHOR_BACK_S`, and a held anchor still takes other players' fights. No Roam change and no new Roam API was needed;
  the tutorial's T5 target is the first of `TARGET_ROAMERS` live and not beaten by THIS player (Tutorial a10-a12).
- **Onboarding funnel** (`LogOnboardingFunnelStepEvent` through the `Systems/Analytics` stub; AN-1 fills it in W3, the
  stub prints `[HFB-Analytics]` in Studio and never errors): one place in code per step. Tutorial marks 2 OnBagPad,
  4 FirstGoodRelease, 5 ReachedFirstBossPower (Power >= 10), 6 EnteredZone1 (root past gate 1 inside the room),
  8 FirstCounter, 10 CarriedHome (synchronously in Carry's 'placed', before Base marks 11), 14 OpenedUpgrades,
  15 TutorialComplete. The older call sites give 1 Joined (Funnel), 3 FirstHuss (Punch's FirstBagPunch alias),
  7/9 (Fight), 11/18 (Base), 12 (Income), 13 (Upgrades). 16, 17, 19 are patches P2/P3 (AN-1 or the gate).
- **TutorialReset**: leaves the session with saving forced off (no write), joins again with SaveOff on (a temp fresh
  profile, never saved), restores SaveOff. The progress of that play session since the last autosave is not written
  (the hook's purpose). Leave + Rejoin hooks return to the stored record.

## For T-2 (client): what the server sends
`Tutorial.State` (owner, on join and every change, reliable): `{ step, done, skippable, goal?, sub?, line?, ones?,
target? }`. `line` and `ones` are additions (harmless extra fields): `line` = the `Names.ui.tutorial` key to show (the
sub if set, else the row's `line`); `ones` = one-huss bag releases so far in T3 (ghost after every
`HOLD.GHOST_EVERY`). `goal` only in T4. Subs sent by the server: `holdNice` (T4 after T3 by count), `winLost` (T4, kept
on T5 until a fight), `counterRetry` (T6 after a strike), `carryHazard` (T8 within 30 studs of the zone's hazard),
`carryDropped` (T8, dropped). `upgradesStrength` and `rebirthTile` stay client stages. Targets: T5 `{ roamerId }` (the
Bag Brute, else the Frog), T6/T7 `{ roamerId }` of the fight, T8/T9 `{ spotIndex }` (first free spot), T10/T11
`{ spotIndex, uid }` of the placed boss. After done: `{ step, done = true }`. `Tutorial.Result { action, ok, reason, step }`,
reasons `bad | stale | early | save`. Auto Punch downs during the tutorial are answered `Punch.Hold` reason
`'tutorial'`: the client's AutoHold should not send them while `Controllers/Tutorial.active()` (else one refusal per cycle).

## G2 runs (play mode, stand-in profile; `GateRun` with these ids, or one call each)
Install `Tutorial` and `FirstSession` into `TmpChecks` like the others. Phases b -> c -> d must run in that order in one
play session (one tutorial run); the rest are independent. Estimated seconds in brackets.
| Call | Expected |
|---|---|
| `Tutorial({ phase = "a" })` (15) | 16 rows + 2 finish rows, 0 FAIL |
| `Tutorial({ phase = "b" })` (20) | 10 + 2, 0 FAIL; prints `TUT time T1..T5` |
| `Tutorial({ phase = "c" })` (30) | 7 + 2, 0 FAIL; prints `TUT time T1..T8` |
| `Tutorial({ phase = "d" })` (40) | 15 + 2, 0 FAIL; prints `TUT time T1..T14` (the timed run; row d14 < 150 s) |
| `Tutorial({ phase = "e" })` (25) | 7 + 2, 0 FAIL (TutorialReset in memory, skip) |
| `Tutorial({ phase = "f" })` (45) | 4 + 2, 0 FAIL (rejoin resumes, pre-M5 save, Wipe) |
| `Tutorial({ phase = "g" })` (45) | 3 + 2, 0 FAIL (wandering) |
| `Tutorial({ phase = "h" })` (30) | 3 + 2, 0 FAIL (loss path) |
| `FirstSession({ phase = "all" })` (25) | 11 + 2, 0 FAIL |
GateData rows to add (gate file): `{ id = "Tutorial/a", module = "Tutorial", arg = { phase = "a" } }` ... `/h` (b, c, d
consecutive), and S21's text becomes "First session: funnel names once, 19 onboarding steps once, enrolled only".
Re-run after these: every check that Wipes then uses Auto Punch or the daily claim (they should be unchanged:
the Wipe profile is marked done), `E2EM5` (its fresh profile is now tutorial-done: no change expected), `Rewards a-d`
(R-1: claimable needs `tutorialDone`; their profiles are wiped = done), `ContractM5` (the stub rows: `Tutorial.STUB` is
now false; if ContractM5 asserts `STUB == true` that row is expected to flip).
Risks for the gate: d13 (funnel strictly in order) depends on poll timing (EnteredZone1 is polled at 10 Hz; the check
walks 24 studs past gate 1 and waits 0.4 s before the fight); a counter that is also the killing beat 1 would log 9
before 8 (not expected at Power 15).

## Patches wanted in other owners' files (for G2)
- **P1 `Systems/StarterPack.lua`** (the offer waits for T14): add a lazy `tutorialHolds(player)` like AutoPunch's; in
  `StarterPack.offer` after the first `return` guard: `if tutorialHolds(player) then heldForTutorial[player] = true return end`;
  in `start()`: `require(script.Parent.Tutorial).onStep(function(pl, _, done) if done and heldForTutorial[pl] then heldForTutorial[pl] = nil; StarterPack.offer(pl) end end)`;
  clear `heldForTutorial[p]` on PlayerRemoving. Until then the offer is sent after T11's upgrade, during the tutorial.
- **P2 `Systems/Rewards.lua` line ~502**: `Analytics.onboarding(player, "FirstDailyClaimed")` -> `Funnel.mark(player, "FirstDailyClaimed")`
  (the once flag and the enrolled-only rule live in Funnel; a direct call logs step 16 for players from before M5,
  which starts their funnel without step 1). Optional: `Tutorial.onStep(fn(p, _, done) if done then Rewards.sendState(p) end)`
  so day 1 shows claimable the moment T14 ends.
- **P3 (AN-1, W3)**: `Funnel.mark(player, "FirstTrackUpgradeBought")` on a successful `Upgrades.Buy` (Systems/Training)
  and `Bag.BuyStrength / BuySpeed`; `Funnel.mark(player, "Zone3BossPlaced")` in `Base.markPlaced` for zone 3.
- **P4 `Shared/Net.lua` comments**: `Tutorial.State` += `line: string?, ones: number?`; Punch.Hold reasons += `'tutorial'`.
- Not a patch, a gap: there is no c2s "Upgrades opened" remote, so T12 cannot check "the server saw Upgrades opened"
  (contract); it is guarded by step + `ADVANCE_MIN_S` instead (T12 grants nothing). If AN-1 adds `Upgrades.Open` for the
  Upgrade funnel, Tutorial.advance can require it.

## On-screen list for the orchestrator (OS2; phone emulator 874 x 402 then 640 x 300)
Set `HFB_SaveOff = true` in edit mode, play, then `HFB_TutorialReset = true` (the manager's record is never read or
written). Walk the whole tutorial by hand, timing it: T1 bag pad hole, T2 HUSS, T3 hold bar ghost after 3 taps, T4
Power chip, T5 voxel arrow over the Bag Brute (walk over gate 1: zone card shows), T6 2.0 s wind-up dimmed 40%, counter,
T7 win, T8 the log hint at the hazard, T9 spot glow, pad shows $25, T10 walk over cash, T11 upgrade ($15), T12 Upgrades
screen, T13 Pets/Rebirth tiles, T14 CLAIM ($100, 2x Power chip 10 min). Also: Skip from T5 (confirm), and
`HFB_TutorialStep 6` then stop/play is NOT a rejoin test on SaveOff (use the gate's phase f). Auto Punch toggle on
(if owned) during the tutorial: no auto releases.

## UNVERIFIED
Everything above (no Studio this wave). Also published-only: the onboarding funnel on the Creator Hub dashboard (AN-1's
two-device row).

## Lessons (also in `team/lessons.md`)
- A first-join feature changes what "a fresh profile" means for every older check that wipes: decide what the test
  wipe gives (here: done, no tutorial) and give the feature its own fresh-start hook.
