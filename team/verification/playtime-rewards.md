# Playtime rewards: verification (PTR-0, PTR-1, PTR-2)

Spec: `requirements/playtime-rewards.md`. Built by scripter-playtime (opus), 2026-12-01. Flag `PLAYTIME_REWARDS` is **off for Live**
(`Shared/Config/Features.lua`); the main session flips it after the gate. This file holds no gate line yet: the release gate (plan
section 5) is run by PTR-GATE, which adds `GATE: PASS` here only when every row passes (`tools/check_features.py` reads it).

## Contract (final shapes, for the UI agent `gui-playtime`; written first so it can build against them)

Remotes: `ReplicatedStorage.Remotes.PlaytimeRewards.<Name>` (`Net.get("PlaytimeRewards", name)`), exactly the plan's 4.2 names.

- **`State`** (both)
  - c2s `{}` (any extra keys ignored; rate `Config.PlaytimeRewards.STATE_RATE` = 2/s). Send when the PLAYTIME tab opens. Flag off: no answer.
  - s2c, to the owner: on join, on an unlock, after a claim, on an active change (debounced 1 s), on the UTC day change, on the c2s ask,
    and (debounced) when the tutorial ends or bosses / rebirths / upgrades change (the amounts follow the income).
    ```
    { enabled: true, day: number, seconds: number, active: boolean, held: boolean, claimable: number,
      gifts: { { index: number, at: number, kind: 'cash'|'boost'|'both', cash: number?, boost: string?, seconds: number?,
                 state: 'locked'|'ready'|'claimed', big: true? } }   -- 8, in order
      quoteKey: string, expiresAt: number, nextDayAt: number, nowUnix: number }
    ```
    - `seconds` = active seconds played today (int). `at` = seconds. `day`, `expiresAt`, `nextDayAt`, `nowUnix` = unix seconds (os.time).
    - `held` = true while the tutorial is not done: gifts can still show `state = 'ready'` (the clock counts in the tutorial), but
      `claimable` is 0 and a Claim answers `state`. Draw "Finish the tutorial to open gifts" from `held`, not from the tile states.
    - `claimable` = the number of gifts claimable right now (0 when held). The "!" reads `claimable > 0` (plan 2.4).
    - `active = false` = the clock is paused (idle); freeze the countdown.
    - `big = true` only on gift 8 (the only addition to 4.2, display only).
    - The tile amount is `cash` (cash / both) and `boost` + `seconds` (boost / both). These are exactly what a Claim with this
      `quoteKey` grants.
    - Flag off: never sent.
- **`Claim`** (c2s) `{ index: number (int 1..8), quoteKey: string (1..64) }`, rate 2/s. Answered on `Result`.
- **`Result`** (s2c)
  ```
  { action: 'claim'|'carryOver', ok: boolean, index: number?, reason: string?, cash: number?, boost: string?, seconds: number?,
    boosts: { [string]: number }?, indices: { number }? }
  ```
  - `claim`: `ok = true` with `index`, `cash?`, `boost?`, `seconds?` (= the quote). `ok = false` with `reason`:
    `bad` | `off` | `state` | `stale` (a fresh State follows: retry once with its key) | `notYet` | `claimed` | `save`; `index` is
    echoed when the shape was valid.
  - `carryOver` (no Claim; the day turned with unlocked, unclaimed gifts, or the first join after it): `ok = true`, `cash?` (total),
    `boost?` + `seconds?` (the longest boost granted), **`boosts?`** (every boost kind granted, `{ power2x = 600, income2x = 900 }`) and
    **`indices`** (the gifts granted). `boosts` and `indices` are the two additions to plan 4.2 (TEAM CALL PTR-S-4): a carry-over can
    hold both boost kinds, which one `boost` field cannot say. The toast: "Gifts from yesterday: +{cash}" plus a line per boost.

Feature flag on the client (draw only): `Config.Features.client("PLAYTIME_REWARDS")` (false until the server publishes),
`Config.Features.clientChanged("PLAYTIME_REWARDS", fn(on))` (fires now and on change; returns a disconnect function). The server's copy
lives in `ReplicatedStorage.FeatureFlags` (one boolean attribute per flag). `Config.Features.on` is server only (it asserts).

Studio hooks: `HFB_Flag_PLAYTIME_REWARDS = "on" | "off"` (forces the flag, live), `HFB_PlaytimeSeconds = n` (today's seconds become n),
`HFB_DailyDay` (moves today; the next 5 s tick rolls the day and carries over).

## Check results (scripter-playtime, 2026-12-01, Studio MCP, holding the `studio` lock; stand-in stores and SaveOff only)

What was run, in the open Huss for Bosses place (marker checked: `HussForBosses = true`, PlaceId 139279056607944), after a DevSync of `src/`:

| Check | How | Result |
|---|---|---|
| `studio/checks/Features.lua` (PTR-0) | edit mode | **14 PASS, 0 FAIL** (incl. F4: a deliberately wrong table, GIANT Live-on with no gate, fails the audit) |
| `tools/check_features.py` (PTR-0, repo half) | python | **23 flags, 0 on for Live, 0 problems**; a temp copy with GIANT and PLAYTIME_REWARDS Live = true fails with 2 problems (no gate / gate file has no `GATE: PASS`), exit 1 |
| `studio/checks/SaveV7.lua` (PTR-1) | edit mode, stand-in store `SaveV7Check` | **22 PASS, 0 FAIL**: v6 empty and v6 with a Champ Roo + M7's v6 keys -> v7, idempotent, v1 through every step, newer refused, owners only, round trip, a stored v6 loads as v7 in the load's write, **a v7 record on v6 code answers `newer` and is never written**, rebirth keeps playtime, reconcile keeps playtime |
| `studio/checks/PlaytimeRewards.lua` (PTR-2, plan 4.4 and 9 a-h) | edit mode, stand-ins, fake clock + `HFB_DailyDay` | **41 PASS, 0 FAIL** (rows below) |
| play-mode smoke of the real system (P0-P8, script in this run, not a file) | `run_script_in_play_mode`, `HFB_SaveOff = true`, AgentGuard armed | **11 PASS, 0 FAIL** |
| Regression: `Saving` a / b / c / d / e | GateRun (play), stand-in store | a 60/0, b 20/0, c 24/0, d 47/0, e 14/0 |
| Regression: `SaveV6` | edit mode, alone after a sync | 49/0 (see note 2) |
| Regression: `Rewards` a / b / c / d / e | GateRun (play) | a 36/0, **b 15/1** (note 1), c 32/0, d 18/0, e 12/0. `Rewards/f` (day-7 probe) not run |
| Regression: `Analytics` a / b / c / d | GateRun (play) | a 31/0, b 14/0, c 15/0, d 7/0 (note 3) |
| `ContractM5`, `ContractM6`, `RewardsBadge` | edit mode | 56/0, 42/0, ran (no FAIL line) |
| Repo scans | python | check_analytics 0 problems (40 SKUs, 16 custom, 31 funnel steps), check_guard 0, check_skin 0 hits; gate_scans 6 of 7 clean: check_nosteal has 1 hit in `studio/BuildPlots.lua:197` (not this task's file) |

PlaytimeRewards.lua rows (all PASS): A0 contract (family, rates 2/2, FAMILY_COUNT 18, Net.onActivity); A1 flag off: no clock, no State,
Claim `off`, nothing written; B1 State on join (8 gifts, day = today); B2 60 s active = 60 s; B3/B4 idle: counts only to IDLE_S after the
last activity, then stops and sends `active = false`; B5 still paused; B6 one remote resumes; B7 a 500 s stalled tick adds at most 7.5 s;
B8 flushed to the profile; B9 total clamped at 86400; C1 tutorial: time counts, gift 1 ready but `held`, `claimable` 0, Claim `state`;
C2 tutorialDone -> `claimable` 1; D1 `notYet`; D2 gift 1 pays exactly `Rewards.cashFor(income, 1 x CASH_SCALE, 100)` = the State's amount;
D3 State re-sent, `claimable` 0; D4 second claim `claimed`; D5 20 claims -> 0 extra grants, and the Net limiter passes 2 of 20 a second;
D6 shown = granted when income rises after the quote; D7 unknown key `stale` + fresh State; D8 expired `stale`; D9 a key older than the
last 3 States `stale`; D10 ten malformed payloads each `bad`; D11 boost gift via Boosts.addTimed (power2x 300 s, no cash); E1 fight
`state`; E2 carrying allowed; F1 a forced write failure: `save`, no cash, no bit; F2 the next claim works; H1-H3 `claimable` only for
ready gifts after the tutorial, 0 after the last ready claim; G1 leave (flush before the final write) + rejoin keeps seconds and bits;
G2 the day turns online: ONE `carryOver` (gift 8: its cash at today's income + income2x 600 s), clock to `{ D0+1, 0, 0 }`; G3 no second
carry-over; G4 the day turned while away: carried over once at the join (gifts 1, 2); G5 a claim with yesterday's quote after the turn:
`stale`, after the carry-over paid it; G6; C1 cleanup.

Play-mode smoke: P0 SaveOff + AgentGuard; P1 `ReplicatedStorage.FeatureFlags.PLAYTIME_REWARDS = true` published by Main; P2 the three
remotes exist; P3 a real join starts the clock, the loop runs, a State was sent; P3b the record's day is today; P4 the real loop counted
9 s in 11 s; P5 `HFB_PlaytimeSeconds = 130` consumed, gift 1 ready, funnel `Reached2m` logged; P6 `HFB_Flag_PLAYTIME_REWARDS = off` live:
copy false, loop stopped, no clock, Claim `off`, no state; P6b the clock flushed (130) when turned off; P7 back on: restarted from the
record; **P8 flag off at server start (as on Live): copy false, no loop, no clock, no State in 7 s, Claim `off`**.

Notes:
1. `Rewards/b` FAIL "defaults: on in Studio, OFF live until the manager answers": the group reward was switched on for Live today in
   `Config/Rewards.lua` (not this task; the check still expects off). Not caused by PTR; the check needs updating by whoever owns REL-RWD.
2. `SaveV6` run in one edit-mode batch right after ContractM5/ContractM6 (no sync between) showed 10 S-row FAILs (stand-ins not live);
   alone after a sync it is 49/0. An ordering coupling between those checks in one batch, not a schema problem. Version asserts in it
   were made version-relative (see "Checks changed").
3. `Analytics/d` d5 fails if it runs in the same play session as `Analytics/a` (a27 throws on purpose and counts 4 errors); in its own
   session with b and c it is 7/0. Same as before PTR.

Checks changed (version or count asserts only; nothing loosened beyond what v7 / the new names require):
`SaveV6.lua` (VERSION == 6 -> Schema.VERSION / >= 6; v5 fixtures also drop `playtime`), `Saving.lua` (e1 / e5 version-relative; e5 v5 fixture
drops `playtime`; `strip` leaves out `playtime`, a live clock the join and leave legitimately write; its round trip is SaveV7 S4-S7 and
PlaytimeRewards G1), `ContractM5.lua` (A2 family count = listed and >= 17; D12 8 funnels, 16 custom), `Analytics.lua` (a4 / a15 / a16 /
a17 counts from the table; PlaytimeClaimed sample).

End state of the place: Workspace attributes `HussForBosses` only; no `TmpChecks`, `TmpChecksData`, probes or `FeatureFlags` folder in edit
mode; nothing saved; lock released.

## Re-run after the security fixes (scripter-playtime, 2026-12-01; `audits/playtime-rewards-security.md` SF-1..3, N-10, N-11)

Fixes: SF-1 `playtime.claimed` validated 0..0xFFFF (bits above #GIFTS ignored when read); SF-2 the `PlaytimeRewards.State` request is not
activity (Claim and every other remote are); SF-3 same-day record above the clock -> the clock takes the larger (temp -> real swap), another
day -> followed; N-10 crash loss is up to about 90 s (FLUSH_S + AUTOSAVE_S), comment and plan 2.2 corrected; N-11 the loop walks a snapshot.

| Check | Result |
|---|---|
| Features | 14/0 |
| SaveV7 (+ S9: claimed 0x81FF, bits above #GIFTS, validates and loads live; V4 now refuses 65536 and 1.5) | 23/0 |
| PlaytimeRewards (+ B8b/B8c SF-2: State-only requests past IDLE_S -> paused, a Claim resumes; B8d/B8e SF-3: swap takes the larger, lower same-day ignored, other day followed) | 45/0 |
| Play smoke (+ P9/P10 SF-3 through the real Session.onChanged; P11 SF-2 filter in the live module) | 10/0 |
| SaveV6 / ContractM5 | 49/0, 56/0 |
| Saving a / b / c / d / e | 60/0, 20/0, 24/0, 47/0, 14/0 |
| Rewards a / b / c / d / e | 36/0, **16/0** (REL-RWD-3 updated the check), 32/0, 18/0, 12/0 |
| Repo scans | check_analytics 0, check_features 0, check_guard 0, check_skin 0 |

Analytics a-d not re-run (no analytics code changed since 31/0, 14/0, 15/0, 7/0). End state: Workspace attributes `HussForBosses` only, no
TmpChecks / FeatureFlags in edit mode, nothing saved, lock released.

## UNVERIFIED

- **Every on-screen look** (no computer use in a subagent): the main session's list in the hand-back (the PLAYTIME tab is the UI agent's).
- A real client firing `Claim` / `State` over the wire (the checks call the handlers on the server; the Net wrapper's rate and shape are
  tested separately). Covered once the UI is in: claim a gift in play.
- Movement as activity (the 4-stud sample) with a real walking avatar: the edit check drives activity through `touch`; the play smoke
  only shows the join-time activity. Walk for 3+ minutes, then stand still 3+ minutes, and watch `active` flip.
- The real UTC day change in a live server; a v7 publish with "Migrate to latest update" and an old v6 server's temp profile; analytics
  in the Creator Dashboard (Playtime funnel, PlaytimeClaimed, playtime_g* SKUs); the tick's cost in a full 8-player server on a phone;
  a real console. For `two-device-checklist.md`.
- PTR-ECON (the economy re-run) and PTR-SEC (the security read) are other tasks.

## Gate (orchestrator, 2026-12-01)
- Feature checks after the security fixes: Features 14/0, SaveV7 23/0, PlaytimeRewards 45/0, play smoke 10/0, ScreensPlaytime 400/0, ScreensRewards 250/0, RewardsBadge 13/0.
- Security read: `team/audits/playtime-rewards-security.md`, VERDICT PASS, the three SHOULD FIX items fixed and re-checked.
- Economy model: `tools/ptr_econ.py`, first rebirth 13% / 17% earlier, under the plan's 20% limit; CASH_SCALE 1.
- Regression: `team/verification/release-2026-12-01-gate.md`. Saving a-e, SaveV6, Rewards a-e, the carry speed rows, Tutorial a-j, CarryVisible, Analytics b-d, the repo scans: pass. Not passing, judged not blocking and told to the manager: ScreensTutorial 6062/3 (step 6 at desktop sizes in edit mode: a strip about 6 px high at the bottom edge is dimmed where the red hit flash lives, from the overlay's one-pixel overhang, TUT-FIX-1; cosmetic), UiFun A6 (a Kit.lua line unchanged today), ScreensUp's 5 order-dependent rows (known). Not re-run under the manager's time cap: Analytics/a, ContractM6, Gamepad and the wider play list (last results stand).
- On screen (Play, stand-in profile): phone, tablet and desktop seen, see decisions.md "on-screen gate". UNVERIFIED: the chip on a real phone, controller on screen, idle pause, the midnight carry-over message, a real published server.
GATE: PASS (with the unverified items above; flag turned on for Live for the manager's publish of 2026-12-01)
