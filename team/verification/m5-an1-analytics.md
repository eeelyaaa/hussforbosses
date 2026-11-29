# M5-AN-1 (G14 analytics) and M5-EV-1 (event arrow): evidence for the W3 gate

Written by scripter-an1, 2026-11-29. **Nothing was run: no Studio, no lock (wave-3 rule). Every claim below is UNVERIFIED until the G3 runs.**
Docs: `vault/roblox-docs/analytics-funnels-and-events.md` (re-checked 2026-11-28, one day old; signatures, enums, limits used as written there).

## What changed
AN-1:
- `Systems/Analytics.lua` rewritten (was the stub): the one caller of `AnalyticsService`. API in its header: `onboarding`, `funnel`, `begin/endSession/session`,
  `shop`, `trip`, `upgradeOpened`, `upgradeBought`, `rebirthStep`, `economy`, `economyNow` (ending balance from the live profile), `padCollect`/`flush`
  (one `pad_collect` a minute per player), `custom` (with an optional once-key), `once`, `purchased`, `bucket`. Listeners in `start()`: Fight.onStart/onEnd
  (Trip FightStarted/FightWon, FightEnd, BossCaptured, EventJoined), Session.onJoin (ReturnedNextDay), Session.onLeaving (SessionEnd), Session.onChanged power
  (Rebirth Eligible), Passes.onPurchased (Shop Purchased for passes), `Profile.ScreenOpened` (pcall: needs the Net patch), a 0.5 s tick (Trip LeftBase, pad flush).
  Studio / SaveOff: validated, de-duplicated, rate-limited, logged (`Analytics.log`) and printed `[HFB-Analytics]`, never sent. Never errors (pcall around every
  public function and every send), never takes a client value, no names or ids in fields.
- `Config/Analytics.lua`: + `RATE_PLAYER`, `GLOBAL_SHARE`, `DEDUPE_CAP`, `FIELD_MAX_LEN`, `TICK_S`, `TRIP_MARGIN`, `BUCKETS`, `PRODUCT_SKU`, `TRACK_SKU`, `ECONOMY_FIELDS`, `FUNNEL_FIELDS`, `SCREENS`. The event table itself is unchanged (design 9).
- One-line call sites, each marked `AN-1`: `Training.lua` (upgradeBought), `Bag.lua` (strength/speed), `Upgrades.lua` (boss_upgrade, field tier), `Income.lua` (padCollect),
  `Offline.lua` (offline), `Spin.lua` (spin_use), `Base.lua` (sell_boss, Trip BossPlaced), `StarterPack.lua` (starter_pack), `Receipts.lua` (purchased, both closures),
  `Shop.lua` (Opened, ItemViewed, PromptShown), `Hazards.lua` (HazardHit on a carrier's drop), `Zones.lua` (Trip EnteredZone; PastHazard + new `Zones.crossingHome`),
  `Rebirth.lua` (rebirth_reset = the cash the reset removed, Rebirth.Rebirthed), `Fight.lua` (a `counters` tally on a counter, for counterRate).
  The tutorial patches P2/P3 of `m5-t1-tutorial-server.md` were already in (Rewards FirstDailyClaimed through Funnel.mark; Bag/Training FirstTrackUpgradeBought; Base Zone3BossPlaced).
- `studio/checks/Analytics.lua` (new), `tools/check_analytics.py` (new; runs now: 19 onboarding, 23 funnel steps, 35 SKUs, 9 custom events, 0 problems).
EV-1:
- `Controllers/EventGuide.lua` (new, AUTO_START), `Config/Funnel.lua` + `EVENT_ARROW`, `studio/checks/EventGuideProbe.client.lua` (new).
  Aims `Arrow` (owner `event`, rank 50) at the live Titan (`BossVisuals.roamState(roamerId).wanted`, name `event_titan`) or its zone's gate, a Rare Rush at its zone's gate (`event_rush`);
  clears for a fight, the tutorial, the event's end, this player having beaten the Titan, or arriving within 40 studs (rests until a banner tap or a new event). The banner tap: the module watches
  `EventBanner.snapshot().banner.face` and calls `reaim()` on its `Activated`. No edit of Arrow.lua or EventBanner.lua.

## Repo scans (run by me, all clean)
`check_guard` (161, 0), `check_skin` (0 hits), `check_streaming` (0), `check_labels` (0), `check_nosteal` (0), `check_assets` (0 missing), `check_analytics` (0 problems).
Luau was only re-read, not parsed.

## G3 runs (play mode on the stand-in store; install `Analytics` into `TmpChecks` like the others)
| Call | Expected |
|---|---|
| `Analytics({ phase = "a" })` (about 5 s) | 29 rows (a1-a29) + 2 finish rows, 0 FAIL. Covers: 19 onboarding once each; every funnel step; every one of 35 SKUs with flow/currency/amount/ending/type/sku; 9 custom events with fields; repeats not sent twice; bad values dropped; per-player and global rate limits; pad_collect summed; not live and SaveOff send nothing; a throwing sender and garbage never error; no player name in anything sent |
| `Analytics({ phase = "b" })` (about 8 s) | 11 rows + 2 finish, 0 FAIL: Training.buy -> upg_walk + Upgrade.Bought; Bag.buyStrength; Shop.buy starts the Shop session; Receipts cash_small + Purchased once; fake won/run fights through `Analytics.test.onFightStart/End`; SessionEnd; ReturnedNextDay 3 days and under a day; buckets |
| `python tools/check_analytics.py` | exit 0, 0 problems |
GateData rows to add: `{ est = 6, id = "Analytics/a", module = "Analytics", arg = { phase = "a" } }`, `Analytics/b`, a scan row `scan:check_analytics`; S-row text "Analytics: every design-9 event fires once with the right fields; nothing in Studio/SaveOff".
Re-run after the call sites: `E2EM5`, `Rewards a-d`, `Base a/b`, `Upgrades`, `Rebirth a-c`, `Robux a-c`, `Spin`, `Offline a/b`, `FirstSession`, `Tutorial a-h`, `Hazards`, `Roam`, `Events`: any new `[HFB]` warning would be mine. The gate's `ContractM5` Analytics rows asserted `Analytics.STUB == true`: it is now false (expected flip). `Analytics.log` is capped at 200: rows that compare `#Analytics.log` before/after break at the cap (mine do not).
Watch in a run: per call to a handler there is one `[HFB-Analytics]` print in Studio; a flood of `dropped:` warnings means a call site passes a bad name.

## Patches wanted in files other tasks own this wave (for G3)
1. **`Shared/Net.lua`** (gate-owned), family `Profile`: add
   `-- c2s. The Upgrades or Rebirth screen opened (the Upgrade and Rebirth funnels' step 1, G14). screen one of Config.Analytics.SCREENS ('upgrades'|'rebirth'); anything else is ignored. Server: Systems/Analytics.`
   `ScreenOpened = c2s("{ screen: string }", 2, "M5-AN-1"),`. The server handler is in `Analytics.start` behind a pcall: without the patch Upgrade.Opened and Rebirth.Opened are not logged, nothing errors. Check that `ContractM5` / the remote-count rows allow one more Profile entry (the family count stays 17).
2. **`Ui/Upgrades.lua`** (UI-fun): where the screen opens, one line: `pcall(function() Net.get("Profile", "ScreenOpened"):FireServer({ screen = "upgrades" }) end)`. **`Ui/Rebirth.lua`**: the same with `"rebirth"`. Fire on open only (not on refresh); the server rate is 2 a second and the funnel de-dupes per session.
3. **`GateData.lua`** rows above. 4. `team/test-hooks.md`: no new hook.
No patch for EV-1 (the banner tap needs none).

## On-screen list for the orchestrator (phone emulator 874 x 402, then 640 x 300)
- Hooks: `HFB_SaveOff = true`, play, `HFB_EventStart titan,zone=2,creature=z2_t2,now=1` (the plan's OS3 hook). With the tutorial done: a bouncing voxel arrow with its column in the hub pointing down the lane toward zone 2's gate; walk the lane: it follows the Titan once drawn (`event_titan`, boss lift) and rests within 40 studs. Tap the small `TITAN ZONE 2` banner: the card opens AND the arrow leads again. Start a fight: the arrow is gone; after the fight it returns while the Titan lives and this player has not beaten it. `HFB_EventStop`: the arrow clears. `HFB_EventStart rush,zone=3,...`: arrow to zone 3's gate.
- First minutes of a fresh tutorial with an event running: no event arrow (the tutorial's aim, rank 100, and the guard).
- The probe: install `studio/checks/EventGuideProbe.client.lua` as `StarterPlayerScripts.HFB_EGProbe` (guard line stripped), play, set `Workspace.EGProbe = "run"`; read `TestHooks.reports.egp`: rows e1-e8 all true (e8 = the banner button is watched). Tapping the banner by hand is the one UNVERIFIED part of e5.

## UNVERIFIED (all of it) and risks
- Nothing ran. Highest risks: `LogEconomyEvent` argument order and enum names (docs digest 2026-11-28; the sender passes `Enum.AnalyticsEconomyTransactionType[name].Name`, a failure is caught and counted in `Analytics.counts.errors`); `Session.onLeaving` still has the profile when `SessionEnd` reads it; `Carry.insideOwnPlot` at 2 Hz per player (cheap, unmeasured); the `Fight.onEnd` listener order against Roam/Events (independent).
- **Published only** (two-device list): confirm the events arrive in Creator Hub > Analytics > View Events after a publish: onboarding steps 1-19 of a fresh account, a Shop open -> prompt -> purchase, an upgrade, a fight, `pad_collect` once a minute, a SessionEnd after leaving. Funnels charts need about 24 h. Names are frozen at launch: do not rename after publishing.
- Session ids for `Rewards` and `Group` follow the design (`<userId>-<day>`, `<userId>-group`) and contain the user id; every other session is a GUID. If the manager wants no user id anywhere, switch those two to GUIDs (Rewards.lua, one place each).
- Rate estimate (design 9.4): a busy player about 16 calls a minute against 30 allowed; 8 players about 130 of the 252 the server allows.
