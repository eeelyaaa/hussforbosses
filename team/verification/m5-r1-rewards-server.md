# M5-R-1: rewards server (daily, group, invite) and timed boosts (scripter `scripter-r1`, opus, 2026-11-28/29)

Spec: the manager's G10 "lets add daily rewards.", G11 "group join reward too", G12 "invite a friend reward."; `m5-design.md`
sections 4-5; `m5-contract.md` sections 0, 1, 4; `vault/roblox-docs/social-rewards-policy.md` (2026-11-28). Skills applied:
roblox-security, roblox-data, roblox-networking. No Studio this wave (common rule 4): **nothing here has run yet**; G2 runs it.

## What changed (game repo, all files in my plan row)
| File | Change |
|---|---|
| `src/ServerScriptService/Systems/Rewards.lua` | Built from the stub (API kept). Daily: Quote (7 cards from the income now, key, 300 s), Claim (shape, quote live, same day, tutorial done, not fight/carry/tutorial; the daily update + cash + day 7 Epic to the crate in ONE mutate, then `Boosts.addTimed` for days 3/5 with no yield between). Group: once-flag, 10 s gap + in-flight guard, `IsInGroupAsync` only at the claim (pcall; `HFB_GroupMember`), grant + flag in one mutate, power2x 30 min. Invite: first ever join reads `ReferredByPlayerId` (10 x 1 s; `HFB_ReferredBy`; seam `_joinData`), welcome $500 + power2x 15 min at `tutorialDone`, credit written to the inviter's inbox at `FirstBossPlaced` in the first session, inviter's inbox polled at join (+5 s), every 120 s and at once when the invitee is in the same server; 1 credit per 60 s, 5 a UTC day. State (debounced 1 s, re-sent at UTC midnight), Result, analytics at every step, `DailyReset` hook. |
| `src/ServerScriptService/Data/Referrals.lua` (new) | The inbox: `HFB_<Env>_Referrals`, key `inviter_<id>`, `{ pending (<= 50, deduped), seen (last 500 credited invitees) }`; push / peek / take / restore, one UpdateAsync each with retries; memory backend in Studio for checks (`forceMemory`, inviter <= 0, SaveOff); `failNext`. |
| `src/ServerScriptService/Systems/Boosts.lua` | `Boosts.get(player, key, { without = "timed" })`, `valuesWithout`; a refresh whose timed set changed always settles at the old values (a boost end first seen by the safety-net loop is still paid at 2x); a boost's end is re-checked at its expiry + 0.1 s; **the offline gate** (contract "Owed: R-1"): pads settled at the boosted values at the leave, the timed income part shut at the join until a deferred settle at 1x (after Offline has computed its summary), then open. |
| `src/ReplicatedStorage/Shared/BoostRead.lua` | `timedLeft(state, key, now?)`, `timedMinutes(...)` for the HUD chip (display only). |
| `src/ReplicatedStorage/Shared/Config/Rewards.lua` | `DAILY_ENABLED`, `STATE_DEBOUNCE_S` 1, `STATE_TICK_S` 30; `GROUP.ENABLED { Studio = true, Live = false }`; `INVITE.ENABLED`, `FIRST_SESSION_ONLY` true, `SEEN_MAX` 500, `PUSH_TRIES` 3, `PUSH_RETRY_S` 30, `JOIN_POLL_DELAY_S` 5, `REPORTS_PER_SESSION` 40. Design numbers unchanged. |
| `src/ReplicatedStorage/Shared/Config/Boosts.lua` | `END_SLACK_S` 0.1, `SWEEP_AFTER_LEAVE_S` 30; `TIMED_OFFLINE` comment says where it is enforced. |
| `studio/checks/Rewards.lua` (new) | Phases a-e below. Refuses to run unless the profile is the stand-in (`GateStandIn`) or a temp one (it wipes). |

Offline: **no edit to `Systems/Offline.lua` is needed** for real joins (the gate makes `Income.mult` 1x while Offline computes
at the join). Optional patch P2 below fixes the Studio-only `LeaveAt` hook path.

## What the docs allow, and what is behind a switch
- Daily: no rule for or against; the analytics enum treats a daily login reward as ordinary (TimedReward). Built, on.
- Invite: the referral page documents and advises it (both sides, one per invitee, a cooldown). Built, on. Attribution
  only from `GetJoinData().ReferredByPlayerId` on the server (no `GetPlayersByInviteAsync` exists). The Creator Hub banner
  stays the manager's (after a day live).
- **Group: "common practice, not confirmed"** (no official page allows or forbids it; the Community Standards page was not
  reached). Built as G11 asks, but `Config.Rewards.GROUP.ENABLED.Live = false` (the safe side) until the manager answers
  Q-M5-R1 in `manager-todo.md`. Studio on, so it can be tested and looked at. Off: the State's `group.enabled` is false and
  a GroupClaim answers `state`.

## Abuse limits, stated honestly
- Self-invite: refused (own id). Alt accounts: each alt must be brand new to this game (never left it, never referred)
  and place a boss in its FIRST session; one credit per invitee for life (invitee's `referralDone` + the inbox's `seen`
  list); 5 credits per inviter per UTC day, 60 s apart. A person with several alts can still earn up to 5 credits a day.
- Join data can be forged by the client: a forged id only credits the named user (capped the same way); nobody can credit
  themselves, and no reward ever comes from a client-sent id over a remote.
- Group: leave-and-rejoin the group gives nothing (once-flag in the save); a new account claims once (starter-sized).
- Rollback: a daily/group grant and its flag are in one mutate, so a lost save loses both together (no double). An inbox
  credit taken and then not granted (the inviter left in between) is put back (`restore`); a server crash between take
  and the next save loses that one credit (the safe side).

## G2 runs (PLAY, stand-in norm: `HFB_SaveOff` in edit mode, GateRun calls StandIn first)
Install `studio/checks/Rewards.lua` into TmpChecks (patch P1 adds the GateData rows), then `GateRun({ ids = { "Rewards/a", "Rewards/b", "Rewards/c", "Rewards/d", "Rewards/e" } })` (one session; d needs the stand-in store live, not temp).
| Call | Expected | Approx s | Covers |
|---|---|---|---|
| Rewards/a | **36/0** | 12 | tutorial gate; 7 cards and mins; pure cards; wrong/expired key `stale`; every day 1-7 incl. the Epic to the crate, weeks; missed days pause; double claim `claimed`; week 2; highest zone; DailyReset; shown = granted; carrying `state`; UTC maths, rollover re-send; autoOpen once; State payload |
| Rewards/b | **16/0** | 8 | GroupMember false `notMember`, `wait` + seconds, true grants 15 min (>= 1000) + power2x 30 min, `once`, analytics, income at the claim, API error `error` (no grant), in-flight `wait`, live switch off, defaults, reports |
| Rewards/c | **30/0** | 15 | validReferrer junk; self-referral; not brand new; HFB_ReferredBy; never overwritten; join-data seam late value; tampered string; welcome once at tutorialDone; credit written once, dedupe; first session only; write failure then retry; inviter: credit amount + income2x, friend id, 60 s gap, cap 5 + waiting, next day, seen for life, analytics, restore, inbox full, inviter == invitee |
| Rewards/d | **18/0** (12/0 on a temp profile) | 22 | addTimed bad args, x2, stacking, 2 h cap, x pet = 4x, settle at the grant (1x) and at the end (2x, noticed at once), State; Leave settles at 2x; Rejoin + ClockOffset 600: offline summary at 1x, gate open again, pad holds the 1x stretch; reload of daily, flags, invites, referral keys, boost expiry |
| Rewards/e | **12/0** | 4 | fuzz: 9 malformed Claim payloads `bad`, a guessed key `stale`, GroupClaim extra keys never trusted, 6 + 4 malformed reports refused, 40 reports a session, nothing changed, Net rates, limiter drops the 3rd |
Counts include CheckLib's two `finish` rows and the stand-in row. Counts are my own count of the L.check lines; G2: trust the
FAIL list, not the totals, if they differ by one.

## Patches wanted in other files (G2 applies)
- **P1 `studio/checks/GateData.lua` (PLAY list):**
  `{ est = 12, id = "Rewards/a", module = "Rewards", arg = { phase = "a" } },` and the same for b (8), c (15), d (22), e (4).
- **P2 (optional, Studio-only accuracy) `src/ServerScriptService/Systems/Offline.lua`:** the `LeaveAt` hook recomputes
  mid-session with the gate open, so an `income2x` running then shows 2x in that summary. Lines 72 and 142:
  `local mult = Income.rebirthMult(if typeof(p.rebirths) == "number" then p.rebirths else 0) * Boosts.get(player, "income", { without = "timed" })`
  (line 142 uses `Session.get(player)` for `p`), plus `local Boosts = require(script.Parent.Boosts)`. Real joins are right without it.
- **P3 (recommended) `src/ServerScriptService/Systems/Shop.lua:186` `Shop.incomePerSecond`:** same `{ without = "timed" }`
  multiplier, so a cash pack bought during a 2x Cash reward is not doubled (the packs' measure lists no timed boost, D 4.1).
- **P4 (RU-1 / FX-2) `Ui/Rewards.lua`:** hide the group card when `State.group.enabled == false` and the invite card when
  `State.invite.enabled == false` (live servers: the group card is off until Q-M5-R1).
- Fixed forward in no one's file: nothing. No new test hooks (the five were listed by C-1).

## What the Rewards screen (RU-1) gets (it already codes to this; matches `Ui/Rewards.lua`)
- `Rewards.State` (join, any change debounced 1 s, UTC midnight, DailyDay hook): `{ daily { index, claimable, lastDay, weeks, nextDayAt, enabled }, group { rewarded, cash, boost, seconds, enabled }, invite { total, today, cap, cash, boost, seconds, welcome, enabled }, nowUnix, autoOpen? }` (`autoOpen` true on the first State of a claimable UTC day per session, never while the tutorial holds the popup).
- `Rewards.Quote` (c2s `{}` on open; also sent at join and after a claim): `{ quoteKey, expiresAt, day, index, claimable, cards[7] { kind, index, cash?, boost?, seconds?, creatureId? }, nextDayAt, nowUnix }`; all times unix seconds (compare with `workspace:GetServerTimeNow()`).
- Calls: `Rewards.Claim { quoteKey }`, `Rewards.GroupClaim {}`, `Rewards.GroupPromptReport { stage, status? }`, `Rewards.InviteReport { stage }`.
- `Rewards.Result`: `{ action, ok, reason?, index?, cash?, boost?, seconds?, uid?, creatureId?, friendUserId? }`. Reasons: daily `bad` `stale` (a new Quote follows) `claimed` `state` `save`; group `bad` `state` (also: switched off) `once` `wait` (+ `seconds` left) `error` `notMember` `save`. `inviteWelcome` and `inviteCredit` arrive unasked (`friendUserId` = the inviter for a welcome, the friend for a credit). Day 7 also sends `Profile.Notice { kind = "crateDelivered" }`.
- `Boosts.State` (C-1's) for the chip; `Shared/BoostRead.timedMinutes(state, key)`.

## On-screen list for the orchestrator (OS2, phone emulator, stand-in profile)
1. Rewards screen on a fresh stand-in day: `HFB_DailyReset = true`, `HFB_DailyDay = 20000`: day 1 raised with CLAIM; claim: cash flies, CLAIMED; `HFB_DailyDay = 20001`: day 2 ready without reopening the game.
2. Day 3 / day 5: the boost chip (once RU-1/FX-2 builds it) or the HUD Power/cash x2; day 7 (`HFB_DailyDay` stepped to the 7th claim): the Epic in the crate.
3. Group card: `HFB_GroupMember = false` then CLAIM: "Roblox is still updating..." + TRY AGAIN; after 10 s with `true`: granted, CLAIMED.
4. Invite card: counts line; `HFB_ReferredBy` only works with a fresh first-join profile (`HFB_TutorialReset` once T-1 lands), then the welcome toast at tutorial end.

## UNVERIFIED
- Everything above: written, not run (no Studio this wave). G2 runs a-e.
- Published-only (two-device list): a real `IsInGroupAsync` after a real `PromptJoinAsync`; a real invite from a phone and the
  friend's first join with `ReferredByPlayerId`; the credit reaching an inviter in the same server (two real players), in
  another server and offline (the inbox on the live DataStore); the analytics rows on the dashboard.
- The same-server credit path with two players is not in the check (Studio has one real player; a stand-in cannot be an
  inviter): a 2-player Studio test server could cover it (optional for G2).
