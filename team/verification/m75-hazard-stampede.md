# M75-HZ: Big Stomp (hazard 7) and the Stampede (scripter B, opus, W1, 2026-12-02)

Spec: `requirements/m7.5-contract.md` 3 (quoted, not re-decided), `m7.5-plan.md` row M75-HZ, `m7.5-economy.md` E6.
Lock id `scripter-m75hz`. One Studio turn, about 20:43 to 21:00 PST.

## Status (second Studio turn, 2026-12-02 ~21:10-21:45 PST): everything ran. One real finding (b10, the client Clock), see below

### Play batch (fresh session per call; stand-in profile; the guard re-read inside every play script before anything ran)
- Backup first: `HFB_Studio_ProfileBackups/player_28683760_m75hz_2026-12-02`, read back deep-equal to the live record.
- The manager's key `HFB_Studio_Players/player_28683760` UpdatedTime was **1796273904519 before the first Play and after the last cleanup: unchanged**
  (read back between batches too). Every session printed `skin=brickbrawl` and `GUARD OK in play`.
- Zone 7 rows ran with ZONE7 on (Studio default; StompPlay/Stampede force it themselves). Regressions ran with `HFB_Flag_ZONE7 = "off"` set
  before Play (TEAM CALL M75-Z-3), so each of them has ONE expected FAIL: "every HFB_ attribute the check set is cleared | HFB_Flag_ZONE7"
  (the flag hook the runner set on purpose; not a game failure). Counts below are "pass / fail (of which the flag-hook artefact)".

| Check | Result |
|---|---|
| StompPlay a (register: flag on + model in Workspace; flag off unregisters, FlagWorld moved the REAL Hazard_7 out; flag off: a carrier on print 2 for a whole cycle never stomped, no Stampede attributes; flag back on re-registers; hazards 1-6 stay registered) | **9 / 0** |
| StompPlay b (timed hit at phase 0.903 = foot down; dropped, same uid, push 6.0 along, grace 8.000; one cooldown; three clear stretches never hit over a cycle; StompForce clear / hit; client probe 80 reports, 0 state mismatches, foot on the print while down, shadow 0 -> 1) | **16 / 1**: b10 FAILS (real, below) |
| Stampede a (speeds) | **16 / 0** |
| Stampede b (start rules) | **12 / 0** |
| Stampede c (ends) | **17 / 0** |
| Hazards a / b / c (ZONE7 off) | 27/1, 25/1, 8/1 (artefact only) |
| Base a / b | 38/1, 14/1 (artefact only) |
| RelCarry a, b, c, v1, v2, v3, v4, d1, d2, s1-s6 | 15/1, 9/1, 15/1, 11/1, 13/1, 8/1*, 9/1, 15/1, 11/1, 3/1, 5/1, 5/1, 3/1, 5/1, 4/1 (artefact only) |
| CarryStack a, b, c, d, e (e = M7 security H1, the held carrier) | 23/1, 12/1, 18/1, 13/1, 11/1 (artefact only) |
| CarryVisible (server + client probe) | **55 / 0** |
| Boosts: WalkSpeed a, Training a, b | 10/1, 22/1, 23/1 (artefact only) |

*RelCarry v3: the first run (third in a shared session) failed one more row, "Vf-2 setup: the anchor beaten again after the drop" (the fight
start saw the boss still on the head). Run again as the FIRST call of a fresh session it passed 8/1 (artefact only). It ran with ZONE7 off,
where no Stampede code runs past the flag read, so it is a session-order flake of that row, not this change. Logged for the RelCarry owner.

### Measured carry speeds (studs per second from sampled HumanoidRootPart positions over a 1.0 s window of a real Humanoid:MoveTo walk, after 0.35 s start-up; never pulled back by the movement check)
| Case | Expected | Measured |
|---|---|---|
| Fight carry started in the throat (no pack) | 27 | **25.8** |
| New fight carry in zone 7's room (the pack) | 45 | **43.6** |
| Pack + Rocket Duck | 56.25 | **57.9** |
| Pack + duck + walk 60 (93.75 before the clamp) | 80 (clamp) | **81.7** |
Server values at the same moments: Carry.speed / Humanoid.WalkSpeed / CarrySpeed attribute 27, 45, 56.25, 80; upgraded without the duck 60 -> 75
(E6); `toleranceFor(80)` = 6.667. Forged `Stampede` / `Boost_walk` attributes changed nothing (27, no pack).

### The real finding: b10, the client's Clock is 0.35 s behind the server in these sessions (not my file)
Round trip probe (40 echoes): RTT median 0.050 s; the client's raw `workspace:GetServerTimeNow()` agrees with the server within 0.008 s;
but `Controllers/Clock.offset()` = **-0.350 s**, so `Clock.now()` is 0.34-0.37 s behind. Cause: `Controllers/Clock` takes
`Zones.Clock.serverTime - GetServerTimeNow()` at RECEIPT as the offset whenever it is 0.25 s or more (TEAM CALL M1-14a); the join-time
`Zones.Clock` message arrives late while the client loads, so its delivery delay is mistaken for a test offset and kept until the next
resend (30 s). Every hazard (1-7) is drawn that much late on the client while it lasts; for the stomp the foot lands ~0.35 s after the
server's hit box starts (the shadow still warns 0.9 s). Likely the same on Live phones (slower loads, longer). Owner: whoever owns
`Controllers/Clock.lua` (not M75-HZ). Suggested fix (needs the orchestrator: it touches the `Zones.Clock` payload, which this wave keeps
unchanged): the server sends the hook offset itself, `{ serverTime = Zones.now(), offset = <ClockOffset hook or 0> }`, and the client sets
`offset = p.offset or 0` (GetServerTimeNow is already synced by the engine), instead of inferring it from arrival time.
The row stays FAIL in `StompPlay` b until that is fixed.

### Still NOT RUN
- Training c (Boosts: covered by WalkSpeed a and Training a, b; c left out for the time budget).
- Two real clients side by side (Studio's 2-player test needs computer use: main session).

---
## First Studio turn (kept for the record)
Status then: edit-mode rows PASS; the play batch NOT RUN (Studio collision; see "Incident")

## What changed (game repo `projects/huss-for-bosses`, nothing committed)
| File | Change |
|---|---|
| `src/ReplicatedStorage/Shared/Hazards.lua` | `STOMP_ID = 7` (IDS stays six), `stompCycle`, `stompPhase`, `stompState`, `stompFootLift` (the client's pose, pure), `volumes(7)` (down prints only), `reach(7)` = 14 |
| `src/ReplicatedStorage/Shared/Config/Hazards.lua` | STOMP comment; client look keys `up_y 36`, `fall_s 0.25`, `rise_s 0.6` (TEAM CALL M75-HZ-1). The contract's keys are unchanged |
| `src/ReplicatedStorage/Shared/Config/Boosts.lua` | `Boosts.STAMPEDE = { carryShare = { add = 0.25 }, walk = { mult = 1.25 } }` |
| `src/ServerScriptService/Systems/Hazards.lua` | hazard 7 registered only while the model is in Workspace AND `Config.Zones.isLive(7)` (AncestryChanged, `Features.onChanged`, the tag's removed signal); `StompForce` for hazard 7 only; hazards 1-6 code path unchanged |
| `src/ServerScriptService/Systems/Carry.lua` | Stampede, additive only (no line removed): `Carry.stampede`, `Carry.inStampedeRoom`; start in `begin` for a new 0 -> 1 fight carry in the room with ZONE7 on; end in `drop` (hazard = lost), the last `take`, `lose`, a wipe, a ZONE7 flip off, leave; provider `stampede`; attributes `Stampede`, `StampedeLostAt` |
| `src/StarterPlayer/StarterPlayerScripts/Controllers/Hazards.lua` | id 7: poses `Foot_k` (Model or part) and scales `Shadow_k` from `stompState(k, Clock.now())`; `Hazards.stompSnapshot()` for checks and W2 |
| `studio/checks/Stomp.lua` (edit), `StompPlay.lua`, `Stampede.lua` (play), `StompProbe.client.lua`, `StompInstall.lua` | new |
| `team/decisions.md` | M75-HZ section, TEAM CALLs M75-HZ-1..4 |

`Systems/Boosts.lua` needed no change (the provider is registered by Systems/Carry).

## Rows run (edit mode, after a sync, holding `studio`)
| Check | Result |
|---|---|
| `checks/Stomp.lua` | **25 PASS, 0 FAIL** (first run 24/1: row B3 assumed a flat-topped box; the shared body test is a capsule with the 1.25 body radius, so the row was rewritten to that rule, code unchanged) |
| `checks/ContractM75.lua` | 36 PASS, 0 FAIL, 1 PENDING (H2 PandaEvery, W2). G1-G5 and H1 (StompForce listed) PASS |
| `checks/HazardWay.lua` (hazards 1-6 on the real models) | 32 PASS, 0 FAIL |
| `python tools/check_guard.py`, `check_skin.py`, `check_features.py`, `check_streaming.py` | 0 problems each |

Stomp rows of note: T1-T3 windows and order (gate side first, 1.2 s apart, one foot down at a time); V1 boxes at world (218,1441) / (206,1451) / (194,1461) exactly; W1 narrowest way 12 studs (>= MIN_WAY 3), W2 24 of 36 clear at every slice and moment, W3 24 at the side prints; M1-M5 the builder's real `Hazard_7` (parked in `ServerStorage.FlagWorld.ZONE7`, TrackHome (206, 0.2, 1451), pads within 0.05, nothing collides).

INFO (the shared hit rule, TEAM CALL M75-HZ-4): a down print's effective hit area is 56.1 sq studs at 27 studs/s, 18.6 at 45 (Stampede), 6.6 at 56.25 (Stampede + Rocket Duck), **0 at 80**. A Stampede carrier is much harder to stomp, and at the clamp the stomp cannot hit at all. Same rule as the ice block and the anchor today.

## NOT RUN (each one FAILS until run)
- `StompPlay` a (register/unregister with the flag and with the model in / out of Workspace, flag-off no hit and no attribute) and b (timed hit while down, drop / push 6 / grace 8 / one cooldown, clear stretches over a cycle, StompForce clear / hit, the client probe: client state = stompState at its Clock, clock agreement, foot on the print while down, shadow 0 -> 1).
- `Stampede` a (measured 27 / 45 / 56.25 / 80 from real walks, 60 -> 75 upgraded, toleranceFor(80), forged attributes do nothing), b (flag off, push never starts or restarts, crate / spot never, Titan counts, room edges), c (hazard hit = lost with `StampedeLostAt`, re-grab no re-arm, next carry clears LostAt, DROP ended, placing the last ended, a stack of 2 hit = whole pile lost, death ended).
- Regressions: Hazards a-c, RelCarry all, CarryStack a-d and e (M7 security H1), CarryVisible, Boosts, Base a-b.
No measured speed exists yet: the numbers 27 / 45 / 56.25 / 80 are computed from Config only and are not evidence.

## Incident (for the main session): another agent's Studio commands ran during my lock
- At 20:43 I acquired `studio`, synced, ran the edit rows above, installed TmpChecks (Gate install, CarryStackInstall, StompInstall), then armed `HFB_SaveOff = true` and `HFB_AgentGuard` in their own call and read them back (`ARMED true 1800`, attributes: SaveOff, HussForBosses, AgentGuard only).
- The next call, `run_script_in_play_mode` (StandIn, then StompPlay a), started a session whose server printed `skin=stub` and `[HFB][offline] 28683760 away 13459 s, earned $537033 on 3 pads`, and it returned after 3.4 s with no line from StandIn or StompPlay.
- Afterwards Workspace held `HFB_ForceSkin = stub` and no SaveOff / AgentGuard, and `ServerStorage.HFB_SkinCheck` existed. A minute later both were gone again without my doing it.
- Studio's log history shows `Zone7Roll` (logged at 1796273804 and again 1796273852) and `Accept7` (1796273882) running while I held the lock (ARMED was at 1796273866). I ran neither. They are scripter A's (M75-ZONES) checks, probably calls that kept running in Studio after their side timed out.
- **The manager's Studio profile was written**: `HFB_Studio_Players/player_28683760` UpdatedTime 1796273904 (38 s after I armed), now cash 1,404,578.2, power 12,725, 3 bosses, v7. The offline earnings ($537,033) were most likely settled into it and saved at the leave. I took no backup first (the run was armed), and the newest backups (`g0..g5`, `w1fix`, `presave3`) are older, so I did **not** restore or write anything. Only the manager can decide whether to restore `presave3`.
- I stopped the batch, removed my probe (`StompInstall` remove mode), checked that play is stopped and that no `_HZ7Stand` or `_HZ7Floor` is left, and released the lock. Left as found: `HFB_AgentGuard` (set by DevSync's own `checks/` runs; I kept it because the profile still needs protecting), and `ServerStorage.TmpChecks` (Gate install; Gate `cleanup` removes it).

## How to run the rest (next Studio turn, after confirming no other agent's calls are still running)
1. Sync. Run Gate `install`, then `checks/CarryStackInstall.lua` and `checks/StompInstall.lua`. Read back the Workspace attributes: there must be no `HFB_ForceSkin` and no `ServerStorage.HFB_SkinCheck`.
2. Back up the profile (`HFB_ProfileGuard = "backup"`, tag `m75hz`), then arm SaveOff + AgentGuard as the last edit step in their own call and read them back.
3. One fresh play session per call: `require(TmpChecks.StandIn)(); require(TmpChecks.StompPlay)({ phase = "a" })`, then `b`; `Stampede` a, b, c; regressions through `GateRun({ ids = { "Hazards/a", "Hazards/b", "Hazards/c", "Base/a", "Base/b", "RelCarry/a", ... } })`, and CarryStack a-e as its header says. Check the server line says `skin=brickbrawl`.
4. `ProfileGuard verify` against the `m75hz` backup. `StompInstall` remove, Gate `cleanup`. End with Workspace attributes `HussForBosses` only.

## On-screen checks owed by the main session (computer use; UNVERIFIED)
- Zone 7 throat, ZONE7 on, phone and desktop: every shadow grows from nothing before its foot falls; the foot lands as the shadow is full; three feet go gate side, middle, room side; the foot never shows down while you can still step in.
- Carry a zone 7 boss in the room: you run visibly faster (45). Walk into a down print: the boss drops, `Stampede` clears. Re-grab: normal carry speed.
- Two clients (Studio's 2-player test): both show the same foot down at the same moment.
