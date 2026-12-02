# Auto Collect pass: verification

Requirement: `team/requirements/auto-collect-pass.md`. Flag: `Config.Features.AUTO_COLLECT = { Studio = true, Live = false }`.
Server: scripter-autocollect (opus), 2026-12-01. Client card and feedback: gui-autocollect.

## Contract (server -> client; fixed 2026-12-01)

- Remote: `ReplicatedStorage.Remotes.Base.AutoCollected`, a RemoteEvent, **s2c only**, to the owner. Fetch with
  `Net.get("Base", "AutoCollected")`.
- Payload: `{ amount: number, spots: { number } }`
  - `amount`: cash added to the owner's cash by this collect, > 0. Fractional like `Base.Collected.amount` (pads settle in
    fractions): floor it for display. The `Profile.Changed` cash update arrives as for any cash change.
  - `spots`: the spot indexes (1..17, ascending) whose pads were emptied: redraw those pads empty as `onCollected` does.
- When: at most once per `Config.AutoCollect.EVERY_S` (10 s) per owner, only when the collect took cash (never with
  amount 0), plus once right after an in-game purchase (or the `PassOwned` hook turning it on). Never while the flag is off.
- Client limits (Config, read by the client): one `Counters.popCash(amount)` at the counter at most once per
  `Config.AutoCollect.FEEDBACK_MIN_S` (10); the collect sound at most once per `Config.AutoCollect.SOUND_MIN_S` (60); no
  `incomeCollect` feel per tick, no coin flight from pads. Walk-over `Base.Collected` keeps its full feedback.
- No c2s remote: nothing for the client to send.
- Ownership on the client: `Shop.State.passes.pass_auto_collect` (the existing shop state), as for every pass. Draw the card only
  when `Features.client("AUTO_COLLECT")`.
- Buying: the existing `Shop.Buy { key = "pass_auto_collect" }`. The pass id is `2105488880` (created 2026-12-01, OFF SALE until
  the release). While the flag is off on the server (or an id is 0), it answers `Shop.Grant { key, ok = false, reason = "unknown" }`
  and opens no prompt. While it is off sale, Roblox's prompt says it is not for sale (Studio checks never open a real prompt).
- Offline panel: when a "While you were away" summary has been pending 30 s (`OFFLINE_WAIT_S`) for an owner, the server pays it
  through `Offline.collect`, which sends the existing `Offline.Result { ok = true, amount }`; `Ui/Offline.onResult` already
  closes the panel and pops the cash on it. No client change needed for this.

## Check results (2026-12-01, scripter-autocollect, Studio MCP, `studio` lock held)

Place guard checked (`HussForBosses = true`, PlaceId 139279056607944). `src/` synced through DevSync, Gate `install`, the
check module installed by hand into `TmpChecks`. Every play call: `HFB_SaveOff = true` in edit mode, then `TmpChecks.StandIn`
(the stand-in store `HFB_Studio_GateStandIn`; the manager's profile was never loaded). End state: Gate `cleanup`, Workspace
attributes `HussForBosses` only, no TmpChecks. Nothing saved, nothing published.

### New: `studio/checks/AutoCollect.lua` (plan rows 1 to 8; row 9 = the repo scans below)
| Call | Result |
|---|---|
| AutoCollect/a | **19 PASS, 0 FAIL** (fresh play session) |
| AutoCollect/b | **10 PASS, 0 FAIL** |

| Plan row | What was measured |
|---|---|
| 1 flag off | `HFB_Flag_AUTO_COLLECT = off`: loop stopped, 0 ticks in 3 s at EVERY_S 1, cash unchanged, nothing sent; FeatureFlags copy false; Shop.Buy `unknown` with id 0 and with a real id. Flag back on: loop runs. (3 s at EVERY_S 1 instead of 30 s at 10: same number of ticks, fits the MCP's time limit.) |
| 2 owner, 3 bosses, +60 s | one collect within the real 10 s, spots {1,2,3}; cash +1843 = the collected amount; pads had 1748 plus 9.5/s while waiting; every pad 0; one `Base.AutoCollected`; per-spot stats rows sum to it |
| 3 not owned | 2.5 s at EVERY_S 1: cash unchanged, pads fill, skip `notOwned` |
| 4 other player, crate, carried | a stand-in second player's boss: padCash, stamp and cash unchanged; `tryCollect(stand-in)` = `gone`; crate boss stays in the crate; the boss carried off spot 3 keeps its pad cash (186 -> 186), spots listed {1,2} |
| 5 FirstCashCollected unset | reason `firstCollect`, cash unchanged, pads keep cash |
| 6 offline | LeaveAt 3 h: summary $68,400 pending; 2.5 s at OFFLINE_WAIT_S 4: nothing collected; then paid once through Offline.collect: $68,400 = the summary; nothing pending; a second Offline.collect = nil; cash +68,409.5 = 68,400 + 9.5 later fill |
| 7 pass turned on mid-session | `PassOwned` on: one collect at once, why `purchase`, cash + that amount |
| 8 rate | EVERY_S 0.5 for 10 s: 10 collects, min gap 0.517 s, events = collects; analytics at ANALYTICS_EVERY_S 4: 2 events, 4.17 s apart; config values 10 / 30 / true / 10 / 60 / 60 and the `auto_collect` sku |
| 10 purchase path | id 0: `unknown`, no prompt; ShopIds holds 2105488880; a real id opens a pass prompt (stubbed, never Roblox's) and `Passes.keyFor` maps it back |

### Exploit cases (plan) and their check rows
| Case | Row |
|---|---|
| No client remote; a client cannot trigger, speed or aim a collect | Net.lua has only the s2c entry; a/1 (flag off: nothing), a/3 (not owned: nothing), b/8 (rate) |
| Ownership only through Passes.owns | a/3, a/7, a/10 |
| Only the owner's own profile bosses | a/4 (stand-in player untouched; crate; carried) |
| No double pay (one mutate; offline only through Offline.collect) | a/2 (cash = amount = pads), b/6 (paid once, second collect nil, total = summary + fill) |
| Clock (future stamp = 0) | unchanged settle path; Base/b "a stamp 100 s in the future: the pad holds 0" PASS |
| Leaving mid-tick | `tryCollect` skips a player with no live profile (`noProfile`) or not in Players (`gone`, a/4) |
| On sale before release | Shop.Buy refused while the flag is off (a/1); the pass is off sale (main session) |

### Regression (same session, stand-in store)
| Call | Result | Note |
|---|---|---|
| Features (edit) | 14 PASS, 0 FAIL | |
| Base/a | 39 / 0 | |
| Base/b (income) | 15 / 0 | |
| Offline/a | 20 / 0 | |
| Offline/b | 9 / 0 | |
| Offline/c | 8 / 0 | first run 7 / 1 (row c1 "waited about 1 s": 0.418 s, threshold 0.5 s); re-run 8 / 0 (0.533 s). A timing margin in that row, not this change: the pass answers are delayed by the check's own seam |
| Saving/a | 60 / 0 | collects go through `Session.mutate` |
| Robux/a | 53 / 0 | row 45 changed on purpose (19 keys) |
| Robux/b | 10 / 0 | row 8 changed on purpose (12 passes) |
| Robux/c | 18 / 0 | |
Changed expectations: Robux a45, b8 and Pets.lua's Passes.KEYS row (12th pass). Pets.lua was not run.

Repo scans: `check_features.py` 24 flags, 1 on for Live, 0 problems; `check_guard.py` 293 scripts, 0 without the guard;
`check_skin.py` 0 hits (products 19); `check_analytics.py` 41 SKUs, 0 problems; `check_assets.py` 0 missing.

## UNVERIFIED until a real purchase in the published game
- The prompt shows R$ 99, the name "Auto Collect" and its icon (the pass is off sale until the release; until then Roblox's prompt says it is not for sale).
- A purchase in the game: `PromptGamePassPurchaseFinished` -> `Passes.hint` -> `UserOwnsGamePassAsync` true -> the GOT IT card and a collect within a second, then every 10 s.
- Ownership seen on the next join; a purchase on the game page while away applies on join.
- Dashboard Sales shows it; the `auto_collect` economy events and `ShopPurchase item = pass_auto_collect` appear in Analytics.
- Two players in one server: an owner's collect never touches the other's pads (checked with a stand-in player only).
- Phone, tablet, desktop, console: the client side (`+$N` pop at most every 10 s, sound at most every 60 s, pads drawn empty) is the gui agent's and is checked on screen by the main session.

## Gate (orchestrator, 2026-12-01)
- Server checks: AutoCollect/a 19/0, AutoCollect/b 10/0; regression Features 14/0, Base a/b 39/0, 15/0, Offline a/b/c 20/0, 9/0, 8/0, Saving/a 60/0, Robux a/b/c 53/0, 10/0, 18/0; the repo scans clean.
- Client checks: AutoCollectFeedback 22/0, ScreensC 6942/0 (five sizes), ScreensA 3025/0, ScreensB 990/0.
- Security read: `team/audits/auto-collect-security.md`, VERDICT PASS, 0 blockers. SF-2 (a tick error stopping the loop) fixed by the orchestrator: the tick runs in a pcall with a warning. SF-1 is a release step, not code: publish with the flag on, restart servers, THEN put the pass on sale.
- On screen (Play, stand-in profile, desktop): the shop shows the Auto Collect card third in the passes row with the real icon loaded (77865582015880), the name, the whole line, OWNED readable on the green card (the Studio stand-in owns the passes). NOT seen: the "+$N" pop every 10 s as an owner with placed bosses, the R$ 99 state for a non-owner, phone and tablet, controller.
- UNVERIFIED until a real purchase in the published game: the prompt (name, icon, R$ 99), the immediate collect, ownership on the next join.
GATE: PASS (with the unverified items above; flag on for Live for the manager's publish of 2026-12-01; the pass 2105488880 stays OFF SALE until the manager has published and restarted servers)
