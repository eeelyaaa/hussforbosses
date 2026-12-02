# M7 W2: zone goals, Underdog, pet prompts (scripterC-m7w2, opus, 2026-12-02)

Spec `requirements/roadmap/m7-spec.md` 6.1-6.4 and 7; numbers `requirements/m7-numbers.md` 1.5-1.6 (they win); contract
`requirements/m7-contract.md` sections 1, 4, 8. Plan gate items 7 (zone goals, Underdog) and 10 (pet prompts). TEAM CALLs M7-W2C-1..6 in
`decisions.md`. Game repo only (plus one ro-team inbox note). Not saved, not published, nothing committed.

## 1. What was built
| File | What |
|---|---|
| `Config/ZoneGoals.lua` | `TOO_STRONG_RATIO = 2.5` (replaces `TOO_STRONG_BAND`, m7-numbers 1.5), `AWAY_PANEL_S`, `POLL_S`, `MINUTES_BUCKETS`; pure helpers both sides read: `threshold(n, zoneCount?)`, `nextGoal(power, rebirths, zoneCount?)`, `tooStrong(bossPower, playerPower)` |
| `Config/Underdog.lua` | `COUNT_MAX 999` added; ratio stays `Config.Data.HISTORY.UNDERDOG_RATIO` |
| `Config/PetPrompts.lua` | `KEYS.offlineCapped.ATJOIN = true` (TEAM CALL M7-W2C-1); comments |
| `Systems/ZoneGoals.lua` (new) | READY: flags `ZoneReady<n>` (one mutate), `Profile.Notice { kind 'zoneReady', n }` for the highest zone crossed, silent for zones already entered/beaten, waits for tutorial / fight / carry / Robux prompt / the away panel's first 20 s; zone 7 only at 7 zones; analytics `ZoneReady`. Hook `ZoneReadyReset` |
| `Systems/Underdog.lua` (new) | `Fight.decorate`: a win with `History.infoFrom(f).underdog` (ratio >= 2, not giant, not tutorial) gets `underdog = floor(ratio x 10)`; `Events.Announce underdog` under the 300 s per-player and 20 s per-server gaps (dropped, never queued; `task.defer` so the winner's Fight.State goes first); analytics `Underdog`. No reward. Hook `UnderdogGap` |
| `Systems/Offers.lua` (new) | Both tiles, every cap in order (`canShow`), `offers[key] = day` under claim Offers, pending tile for `OPEN_WINDOW_S`, `opened` from `Shop.OfferSeen { key, offer }` (own listener, own rate key), `bought` from `Shop.Buy.offer` + `Passes.onPurchased`; analytics `OfferShown` shown/opened/bought. Hooks `OfferForce`, `OfferReset` |
| `Systems/Offline.lua` | `Offline.capInfo` -> `cappedS` (least time every pad was full) and `vaultCash` (Vault Hamster owners); `offer = Offers.offlineCapped(...)` once per summary. All only while PET_PROMPTS is on |
| `Systems/Shop.lua` | `Shop.onOfferBuy(fn)` seam; `Shop.Buy.offer` handed to it after the prompt opened (attribution only; ignored with the flag off) |
| `Config/Analytics.lua` | + `Underdog`, `ZoneReady`, `OfferShown`, and scripter E's `CarryStack` (22 of 100) |
| checks | new `studio/checks/ZoneGoals.lua`, `Underdog.lua`, `PetPrompts.lua`, `GoalsInstall.lua`; rebaselined `Analytics.lua` a15/a16 and `ContractM5.lua` D12 (18 -> 22 custom names) |

What the client reads (no new remote): `Fight.State.underdog`, `Fight.State.offer`, `Offline.Summary.cappedS / vaultCash / offer`,
`Profile.Notice zoneReady`, `Events.Announce underdog`, `Config.ZoneGoals` helpers, `Config.PetPrompts.KEYS[k].freeTrack` with
`Upgrades.State.next[freeTrack]` (the free route's real price, listed first by Ui/PetTile).

## 2. Checks run (Studio MCP, lock `scripterC-m7w2`; DevSync 253 files, all my modules required clean in edit mode)
Stand-in profile every Play (`HFB_SaveOff` + `HFB_AgentGuard` set last in edit mode and read back).
| Check | Mode | Result |
|---|---|---|
| ZoneGoals/a | play | **25/0** |
| Underdog/a | play | **19/0** (first run 17/2: rows a10/a11 counted the deferred banners of rows a7-a9; check fixed with a settle wait, product unchanged) |
| PetPrompts/a | play | **27/0** |
| PetPrompts/b | play | **12/0** (first run 11/1: b11 used a `cap` variable the check had overwritten in b5; check fixed). b9 (the real LeaveAt summary path) NOTE-skipped: the stand-in had no boss on a spot; Offline/a (below) ran that path and logged one `OfferShown` at its 3 h LeaveAt |
| Features / ContractM5 / ContractM7 | edit | 14/0 / 56/0 / 28/0 |
| Robux a, b, c | play | 53/0, 10/0, 18/0 (c was 17/1 when run after b in one session: b's expected retired-receipt warnings; 18/0 with its own log window) |
| Offline a, b, c | play | 20/0, 9/0 (fresh), 8/0 (fresh; one earlier run 7/1 on c1's timing row "waited about 1 s": 0.449 s, then 0.649 s on rerun, a timing row not touched by this work) |
| Pets a, b, c / d / e | play | 24/0, 28/0, 17/0 / 9/0 / 13/0 |
| Analytics/a | play | 31/0 (a15 at 22 names) |
| FlagsOffM7 (26 Live-off flags forced off from server start) | play | 10/0, plus my rows: ZoneGoals.evaluate nil, Underdog no field, Offers.canShow 'off', no offer, Offline summary without cappedS / vaultCash / offer |
| `gate_scans.py` / `check_guard.py` / `check_analytics.py` / `check_features.py` | repo | 7 of 7 / 334 scripts, 0 without guard / 22 custom, 0 problems / 29 flags, 0 problems |

Seen, not mine: running `checks/Features.lua` in edit mode printed many "Attempted to call require with invalid argument(s)" stacks from
`Features.configured` inside `writeCopy` (old module instances after earlier syncs still listening to `HFB_Flag_*`); every row passed.

Left: Studio in edit mode, Workspace attributes `HussForBosses` only, Gate cleanup run (TmpChecks gone), lock released.

## 3. Lines for other owners
Scripter D (Ids / Net / TestHooks) had already landed `Ids.NOTICES zoneReady`, `Ids.EVENT_ANNOUNCES underdog` and the four hooks
(`ZoneReadyReset`, `UnderdogGap`, `OfferForce`, `OfferReset`): checks ZoneGoals a21-a23, Underdog a0/a14, PetPrompts a14 pass. The Net payload comments
(Profile.Notice zoneReady, Offline.Summary, Shop.OfferSeen, Shop.Buy) are in Net.lua's M7 block too. Nothing left to send.

## 4. On-screen checks owed (main session, computer use; UNVERIFIED)
1. Phone 874x402 and desktop: a stand-in with tutorial done, Power set (`HFB_SetPower`) from 200 to 300: the strip flashes "ZONE 2 READY!",
   the arrow points at gate 2; the chip then reads "ZONE 3 at 2,500". Start a fight first and set Power during it: nothing until the fight ends.
2. A boss more than 2.5x the player's Power (`HFB_SetPower` 8 against a zone 1 Common): TOO STRONG on its ring and the fight button; pressing
   FIGHT starts the fight.
3. Win at 2x or more (Power 10 against z1_t1): "UNDERDOG!" over the reveal and the server banner with the name and "2.5x".
4. Pet tiles with `HFB_OfferForce = "fightLost"` (stand-in that has left once and finished the tutorial, 5 minutes in or forced): lose two
   fights by hearts with the boss under 40% in a fair/hard/veryHard band: the second loss toast has the tile, free route first; tapping it
   opens Heart Hedgehog's card; nothing prompts until BUY.
5. `HFB_LeaveAt` = cap + 4,000 with a boss on a spot: "While you were away" shows "Your pads were full for 1 h 6 m" and the Vault Hamster
   tile; with the Vault Hamster owned, the "+$" line instead.
6. All M7 flags off: none of the above appears.

## 5. Open
- Published-only: analytics events (`ZoneReady`, `Underdog`, `OfferShown`) only count in a published game; Studio shows the calls are made.
- A real purchase from a tile is the published two-device checklist's (agents never buy).
