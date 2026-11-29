# M5-F-1: fights that fight back, server (scripter `scripter-f1`, opus, 2026-11-28)

Spec: the manager's P3 ("when fighting a creature, it doesn't seem to fight back if you punch it. Idk maybe we change
the mechanic a bit?"), built as `requirements/m5-design.md` section 1 (1.2 to 1.8) with the contract's payloads
(`m5-contract.md` section 1, `Config.Fight.ATTACK`). Rules: `m5-w1-common.md`. Skills loaded: `roblox-networking`,
`roblox-security`. Repo: the game repo only. Nothing committed.
**Studio: not run.** Code-only task (W1 rule 4: no lock, no sync; the Studio MCP was also disconnected this session).
Every row below is for G1 to run. Syntax was re-read and block-balanced against HEAD by script (no Luau parser here).

## What changed
| File | Change |
|---|---|
| `Systems/Fight.lua` | New section "attacks": per-fight `AttackState` (`f.attack`, nil when `HFB_FightAttack` is false), `Fight.attackOn / attackCurrent / attackSlot / stallAttack / attackRelease / attackTick / strike`; `Fight.Attack` sends (windup, countered, hit, moved; `mode`); `Fight.Watch` to players near the boss (kinds `windup`, `countered`, `attack`; one per 0.3 s per fight's boss; first time the server sends Watch); `applyBeat(..., counter)` = damage x `COUNTER_MULT` (x the brawler through Boosts damage), `Fight.Beat.counter`; `Fight.State started` gains `attackMode`, `windupS`; heart why `hit`; `Fight.stats.attacks`. Wind-up per attack: `HFB_FightWindup` (clamped 0.2..5), else `Tutorial.windupOverride(player)` (lazy require, pcall), else `Config.Fight.windupS(band, rebirths)` at fight start |
| `Systems/Punch.lua` | Calls the attack API: first slot from `Fight.onStart`, every slot after a landed fight release and after a strike's busy; `land` passes the judged release time (claimed, or receipt after a mismatch) and `expiry`; counter multiplies the Result's `gains` and the burst's beats; `Punch.Result.counter`, `why = 'hit'` on the strike's cancel; stall -> `Fight.stallAttack` (attacks on) or the M3 Miss (legacy); the resolve in the Heartbeat: cancel the open fight hold, busy `HIT_BUSY_S`, `Fight.strike`, next slot; dodge mode opens the next slot after a dodge; the one-huss heart only on the legacy path |
| `Systems/AutoPunch.lua` | Second lock: `AutoPunch.refuse` returns `place` while a fight runs whatever the context (`stats.fight`). Auto was already bag-only (`place` for context fight, and Punch's place rule refuses a bag down in a fight); unchanged otherwise |
| `Config/Fight.lua` | `ATTACK` gains `MOVE_MAX` 1, `STALL_LEAD_S` 0.35, `WATCH_GAP_S` 0.3, `WATCH_STUDS` 150, `HOOK_WINDUP_MIN_S` / `MAX_S`; comment: attacks are live, `ONE_HUSS_HEART_FROM` is legacy-only. Design values untouched |
| `studio/checks/FightBack.lua` (new) | Phases a, b, c, c2, d, e (below) |

## How the server judges (the trust rule)
- The schedule is the server's. Slots: fight start, each busy end after a landed fight release, each strike's busy end.
  First slot = attack (wind-up at `+ OPEN_LEAD_S` 1.0); then `GAP[band]` free slots; then the next attack (`+ LEAD_S`).
  `Fight.Attack windup` is sent when the slot is scheduled, so always >= 0.35 s before `windupAt`.
- A landed fight release is judged on **tr = the time its hold was judged with**: the client's stamp while the claimed
  hold is within `HOLD_SLACK_S` (0.15) of the receipt hold (the M3 rule, unchanged), else the receipt time.
  Counter = `tr` in `[windupAt - 0.05, strikeAt + 0.10]` **and** the up's receipt in `[windupAt - 0.05, strikeAt + 0.30]`.
  `tr` before the window = **moved** (once; then **pinned**). Late = nothing; the strike lands.
- Resolution at `strikeAt + RESOLVE_S` on the server's Heartbeat: no counter = **hit** (open fight hold cancelled,
  `Punch.Result` `cancelled` / `why = 'hit'`, busy 0.45 s, one heart `hit`, the next slot is the gap's first free one).
- A free slot with no press by slot open + barEnd + 0.5 s becomes an attack (wind-up at now + 0.35). No unseen hearts:
  hearts are lost only to strikes. A tap never costs a heart.
- **SF3 (minimum hold):** no auto hold can open in a fight (refused `place` at the down, twice), so SF3's auto floor has
  nothing to bind there; for a hand hold the slack rule itself gives receipt hold >= claimed hold - 0.15 >= the grade's
  minimum hold - 0.15, which is the SF3 floor. Rows c2 f2-f4 prove both edges of the slack on counters.
- Dodge mode (`MODE = "dodge"`, D 1.8): no release judging; holding at strikeAt (a hold started by strikeAt and still
  open at strikeAt + 0.10) = hit, else dodged (sent as `countered`, mode `dodge`, no damage bonus).

## The cheat ceiling (state it; QA-1 re-checks)
1. **Timing:** a modified client can let go at most just under `HOLD_SLACK_S` (0.15 s) later than an honest client on
   the same latency and still counter, and never with a receipt past `strikeAt + 0.30`. Row c2/f3 shows the ceiling
   (let go 0.24 s after the strike, stamp backdated 0.14: counter), c2/f4 the wall (0.17 backdate: judged at receipt,
   hit). Worth: about 0.15 s more hold on a counter = a perfect counter about two Punch Speed levels early (T steps
   0.07 s). Per counter at most three x 1.5 (x 1.5 brawler) = Power x 12 (x 18).
2. **No free counters:** every counter needs an accepted hold closing inside the window. A stamp inside the window
   received before it opened is refused (`future`, c2/f1); a stamp past the slack is judged at receipt (c2/f2); NaN / inf
   stamps are dropped (c2/f5); auto holds never open in fights (c2, e). Busy times and the gap rule still bound the rate.
3. **No dodging strikes:** the strike is the server's, at its own time; an open hold is cancelled (b, c4); an early
   release moves an attack once, then it is pinned (c8). The only way to keep a heart is a counter.
4. What a server cannot stop: a bot reading `Fight.Attack` (public, >= 0.35 s ahead) and tapping inside every window
   counters every attack, which a perfect-reflex honest player also does. Ceiling = perfect honest play + item 1.
5. Dodge mode only: an idle player is never hit (the design's stated weakness of the fallback).

## G1 run list (play mode, stand-in profile, `GateRun`; each well under 60 s)
Install `studio/checks/FightBack.lua` into `TmpChecks` (Gate/GateData install list; suggest `fresh = true` for b, c, c2
as Huss b..e2 had to be). `require(game.ServerStorage.TmpChecks.FightBack)({ phase = X })`:
| Run | Expect | What |
|---|---|---|
| FightBack a | 15 / 0 | design table per band (WINDUP_S, GAP), keys, TEAM CALL keys, rebirth factor 0/5/10/15, wind-ups shrink with boss Power, the Speed table of D 1.4 (rebirths 0 and 10), 15 fps arithmetic, remote and ids |
| FightBack b | 14 / 0 | first slot an attack (1.0 s, band wind-up), started fields, send-ahead, a tap counters (x1.5, no heart), gap 1, a free-slot tap normal and heart-free, next attack at busy end + 0.35, idle = hit at +0.30, hit busy + free slot + stall -> attack (no stall heart), hold through the strike cancelled why hit |
| FightBack c | 24 / 0 | early edge, late edge, late 0.11 = hit, received after RESOLVE = hit, lag 0.25 / 0.35 counters, 15 fps worst case at 0.60 s (lag 0 and 0.25), moved once then pinned and still counterable |
| FightBack c2 | 14 / 0 | forged: future stamp, past the slack, the ceiling, past the ceiling, NaN / inf, auto down in a fight |
| FightBack d | 18 / 0 | all six bands live: wind-up, GAP free slots, the next attack; rebirth 10 = 1.44 s, rebirths put back |
| FightBack e | 18 / 0 | Auto and Perfect Auto refused in fights; taps cost no heart at Hard; counter x brawler (check provider x1.5); tutorial override 2.0 and the hook outranking it; dodge mode (dodged, hit, no bonus); `HFB_FightAttack false` = legacy (no attacks, stall heart) |
| Huss a, b, c, d, d2, e, e2 | as G0 (30, 23, 22, 17, 6, 6, e2) | **with `HFB_FightAttack = false`** (phase c asserts the M3 stall and one-huss hearts, which now exist only on the legacy path) |
| CoreLoop a | as G0 (20/0) | with `HFB_FightAttack = false` |
| Refusals/a stall rows, NoDelay/a, Punch2/c, E2E E4/E5, SyncTest (old rows) | as G0 | with `HFB_FightAttack = false` (G0's list, `m5-w0-gate.md`) |
Fairness at 15 fps and `SendLag` on the **real client** is F-2's `SyncTest` (rows `e/windup-15fps`, `d/counter-not-lagged`)
and `FightBackClient`, run with attacks on; this task's server half is FightBack a (arithmetic) and c (stamps).

## Patches wanted in files I do not own (G1 applies)
1. `studio/checks/CheckLib.lua`, `L.begin`, after `ctx.hooks` is created (makes every old check run the legacy fight
   with no per-check edit; checks that want attacks pass `fightAttack = true` or set the hook, as FightBack does):
   ```lua
   if args.fightAttack ~= true then L.hook(ctx, "FightAttack", false) end
   ```
   (L.finish already clears every hook in `ctx.hooks`.) F-2's `FightBackClient` / M5 SyncTest rows and the future
   `E2E/m5` must pass `fightAttack = true`.
2. `team/test-hooks.md` + `Shared/TestHooks.lua` `FightAttack.doc`: "false: the M3/M4 fight rules (no attacks, no
   Fight.Attack; the stall heart 'stall' and the one-huss heart 'one' from Hard up), for the old checks. Unset or true = M5".
3. `Ids.HEART_WHY`: keep `stall` and `one` (the legacy path still sends them; the contract said retire "once no check
   reads them": Huss c, Refusals and NoDelay still do).
4. `Controllers/Watchers.lua` (`onWatch` returns on any kind but `hit`): the new `Fight.Watch` kinds `windup`,
   `countered`, `attack` reach other players and are ignored today. Owner for playing them: F-4 (contract "F-4 plays")
   or the gate; harmless until then.
5. `Gate.lua` / `GateData.lua`: add the FightBack rows above.

## On-screen list for the orchestrator (OS1; phone emulator 874 x 402, then 640 x 300)
1. `HFB_SetPower 30`, walk to the zone 1 anchor, fight: the boss winds up red ~1 s after the start (every fight, even an
   Easy one); let go during it: COUNTER! and the boss staggers; the damage number is 1.5x a plain one.
2. Hold through a wind-up: the bar breaks at the strike, a heart goes, the avatar flinches.
3. Do nothing after a counter: the next swing comes (free slot, then the stall makes it), never a silent heart loss.
4. `HFB_FightWindup 2.0`: the same with a long, easy-to-read wind-up.
5. Tap at once at the fight start: no COUNTER!, the boss's swing moves to the next slot and still comes.
6. A second player near the fight (two-client test, later): the watcher sees nothing new until Watchers plays the kinds.

## UNVERIFIED
- Everything above: no code of this task has run in Studio (W1 rule 4). The G1 runs decide.
- `Fight.Watch` delivery to other players (needs two clients; Watchers ignores the new kinds, patch 4).
- Server time with 8 players fighting (PERF-1, `Roam.simulate` with attack slots); `Fight.Attack` bytes (about 70 B a
  message, 2 per attack: under the plan's 0.2 KB).
- Feel and fairness on a real phone (two-device list); whether the wind-up reads and the counter feels like his move
  (the manager's playtest).
