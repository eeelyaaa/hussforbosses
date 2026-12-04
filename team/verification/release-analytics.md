# Release: analytics funnels and events before the ad test (scripter-funnel, opus, 2026-11-30)

The manager: "make sure all funnel events are wired" ... "everything is set up and ready for ads". This file: every funnel and event
the code defines against what a new player does in the first session and the first week, what was wrong, what was fixed or added,
the check rows, and what only a published game can confirm. Decisions: `decisions.md` TEAM CALL REL-AN-1 to REL-AN-4.

Read first: `vault/roblox-docs/analytics-funnels-and-events.md` (checked 2026-11-13, re-checked 2026-11-28, note added today).
The rules that matter here: server only, published games only (nothing reaches Roblox from Studio); only the first time a step is
logged counts; **logging a later step marks every earlier step complete**, so a step logged without the steps before it fills the
funnel; filters and breakdowns work on step 1 only; 10 funnels x 100 steps; 100 custom event names; 3 custom fields; 120 + 20 x CCU
calls a minute; charts take up to 24 hours.

Every call goes through `Systems/Analytics` (the one caller of AnalyticsService): validated, de-duplicated, rate-limited (per player
bucket 40 + 30/min, server budget 0.9 x (120 + 20 x CCU)), every public function under `pcall` (analytics can never break gameplay),
no client value, no names or ids in fields. In Studio and with `HFB_SaveOff` it prints `[HFB-Analytics] ...` and sends nothing.
`python tools/check_analytics.py` (repo scan): **0 problems** after the changes (19 onboarding, 23 funnel steps, 35 SKUs, 15 custom
events, 12 FirstTime marks; every name has a server call site; nothing else touches AnalyticsService; nothing on the client does).

## 1. The table

Status: WIRED / WIRED BUT WRONG (why) / DEFINED NOT FIRED / MISSING. "Before" is the state at the start of this audit; "Now" after
the fixes. Server = fired from server code (S) or a client report the server validates and rate-limits (C, analytics only, never grants).

### 1a. Onboarding funnel (LogOnboardingFunnelStepEvent; once ever per player: Funnel's saved flag; enrolled players only)
| # | Step | Fired from | Once? | Src | Before | Now |
|---|---|---|---|---|---|---|
| 1 | Joined | `Funnel.lua` joinFresh (Session.onJoin, fresh profile only; enrols) | ever | S | WIRED | WIRED |
| 2 | OnBagPad | `Tutorial.lua:452` (FACT_MARKS row, `Bag.onOwnPad`) | ever | S | WIRED | WIRED |
| 3 | FirstHuss | `Punch.lua:438` (FirstBagPunch, alias in `Funnel.ALIAS`) | ever | S | WIRED | WIRED |
| 4 | FirstGoodRelease | `Tutorial.lua:453` (a two/three grade bag release) | ever | S | WIRED | WIRED |
| 5 | ReachedFirstBossPower | `Bag.lua:330`, `Tutorial.lua:454` | ever | S | WIRED | WIRED |
| 6 | EnteredZone1 | `Tutorial.lua:455` | ever | S | WIRED (tutorial only; see note A) | same |
| 7 | FirstFightStarted | `Fight.lua:988` | ever | S | WIRED | WIRED |
| 8 | FirstCounter | `Tutorial.lua:456` | ever | S | WIRED (tutorial only) | same |
| 9 | FirstBossBeaten | `Fight.lua:289` (win) | ever | S | WIRED | WIRED |
| 10 | CarriedHome | `Tutorial.lua:457`, `:711` | ever | S | WIRED (tutorial only) | same |
| 11 | FirstBossPlaced | `Base.lua:326` markPlaced (any origin: fight, crate, spin, starter pack) | ever | S | WIRED | WIRED |
| 12 | FirstCashCollected | `Income.lua:281` | ever | S | WIRED | WIRED |
| 13 | FirstBossUpgraded | `Upgrades.lua:121` | ever | S | WIRED | WIRED |
| 14 | OpenedUpgrades | `Tutorial.lua:765` (T12, after the server saw Profile.ScreenOpened) | ever | S | WIRED (tutorial only) | same |
| 15 | TutorialComplete | `Tutorial.lua:787` (CLAIM, one write) | ever | S | WIRED (see note B: skippers) | same |
| 16 | FirstDailyClaimed | `Rewards.lua:521` | ever | S | WIRED | WIRED |
| 17 | FirstTrackUpgradeBought | `Training.lua:229`, `Bag.lua:300` | ever | S | WIRED | WIRED |
| 18 | Zone2BossPlaced | `Base.lua:330` | ever | S | WIRED | WIRED |
| 19 | Zone3BossPlaced | `Base.lua:332` | ever | S | WIRED | WIRED |
Steps 1..19 contiguous, names frozen, 19 of 100. A returning player from before the funnel is never enrolled (no step logged).
A player whose load failed gets a temp profile: it has no Joined flag, so Joined is logged again (Roblox ignores a repeat).

Note A (a real path skips steps): the tutorial-only steps (2, 4, 6, 8, 10, 14) are marked only while the tutorial runs. A player
who skips (allowed from T5) never logs 6, 8, 10, 14, 15; any later step they reach marks those complete on the dashboard (the docs'
rule). Note B: so **TutorialComplete counts skippers who later claim a daily or buy a track upgrade.** Read it with the custom event
`TutorialSkipped` (value = the step they skipped at): completions = TutorialComplete minus skippers who went on. Not changed: the
funnel must stay a straight line, and a branch goes in a custom event (the docs). Out-of-order marks (walking into zone 1 before
the Power goal) likewise count the skipped step complete; the funnel reads "did this step or any later one".

### 1b. First-time actions outside the funnel (custom event FirstTime, field `what`; once ever, enrolled only) (NEW, REL-AN-2)
| what | Fired from | Before | Now |
|---|---|---|---|
| StarterPackShown | `StarterPack.lua:172` (Shop.OfferSeen, once per session, only after the server sent the offer) | DEFINED NOT FIRED (Funnel.mark printed only) | WIRED |
| FirstPerfectLanded | `Punch.lua:441` | DEFINED NOT FIRED (print only) | WIRED |
| FirstStrengthBought | `Bag.lua:298` | DEFINED NOT FIRED (print only) | WIRED |
| FirstFightLost | `Analytics.lua` onFightEnd (loss or the clock; a run is not a loss) | MISSING | WIRED |
| EnteredZone2..6 | `Zones.lua:402` (every gate entry; the saved flag keeps it once) | MISSING (zone 2 entry) | WIRED |
| FirstRebirth | `Analytics.lua` rebirthStep "Rebirthed" | MISSING | WIRED |
| FirstSpin | `Spin.lua:108` | MISSING | WIRED |
| FirstPurchase | `Analytics.lua` purchased (any confirmed pass or product) | MISSING | WIRED |
Not made onboarding steps on purpose: zone 2 entry, a rebirth, a spin or a purchase have no fixed place in the line, and an
out-of-order step would mark earlier ones complete. The Explore page gives unique users per `what`.

### 1c. Recurring funnels (LogFunnelStepEvent; 7 + onboarding = 8 of 10)
| Funnel.Step | Fired from | Session | Src | Before | Now |
|---|---|---|---|---|---|
| Trip.LeftBase | `Analytics.tick` (inside own plot, then 10 studs out) | new GUID | S | WIRED | WIRED |
| Trip.EnteredZone | `Zones.lua:400` | current trip | S | WIRED BUT WRONG: logged with no trip open (from the spawn, from the hub) -> a new session with step 2 only, which fills LeftBase | WIRED (only inside a trip) |
| Trip.FightStarted | `Analytics.lua` Fight.onStart | current trip | S | WIRED BUT WRONG (same orphan) | WIRED |
| Trip.FightWon | `Analytics.lua` Fight.onEnd win | current trip | S | WIRED BUT WRONG (same orphan) | WIRED |
| Trip.PastHazard | `Zones.lua:428` (a carrier crossing a gate homeward) | current trip | S | WIRED BUT WRONG (same orphan) | WIRED |
| Trip.BossPlaced | `Base.lua:327` markPlaced | current trip, ends it | S | WIRED BUT WRONG: every placement (a crate boss, a spin boss, a moved boss) opened a session with step 6 only, filling all five steps | WIRED (only in a trip with FightWon) |
| Shop.Opened | `Shop.lua:412` (Shop.Open), or synthesised by a card tap with no shop open (source offer/pointOfNeed) | new GUID | S | WIRED | WIRED |
| Shop.ItemViewed | `Shop.lua:365` (Shop.Buy received) | current | S | WIRED | WIRED |
| Shop.PromptShown | `Shop.lua:256` after the prompt call succeeded | current | S | WIRED | WIRED (+ ShopPrompt event) |
| Shop.Purchased | `Receipts.lua:67/76` (product granted), Passes.onPurchased (pass confirmed by Roblox) | current, ends it | S | WIRED BUT WRONG: a pass confirmed twice (a repeated purchase hint) logged a second Opened+Purchased | WIRED (a pass once per server visit) |
| Upgrade.Opened | Profile.ScreenOpened "upgrades" (`Analytics.start`) | new GUID | C (validated: one of 2 screens, rate-limited) | WIRED | WIRED |
| Upgrade.Bought | `Training.lua:224`, `Bag.lua:296`, `Upgrades.lua:123` | current | S | WIRED BUT WRONG: logged with no Opened (bag buys, boss-panel levels) -> orphan sessions read as 100% conversion; boss levels are not the Upgrades screen | WIRED (tracks only, only after Opened) |
| Rewards.Opened | `Rewards.lua:976` (Rewards.Quote, once a day per server) | `<userId>-<utcDay>` | C (validated) | WIRED | WIRED |
| Rewards.DailyClaimed | `Rewards.lua:515` | same | S | WIRED | WIRED |
| Group.CardShown / PromptShown / Joined | `Rewards.lua:631/634/637` | `<userId>-group` | C (validated, budget per session, once per stage) | WIRED | WIRED |
| Group.Rewarded | `Rewards.lua:605` (the server's own claim) | same | S | WIRED | WIRED |
| Invite.Pressed / PromptShown | `Rewards.lua:649/654` | GUID per press | C (validated, budgeted) | WIRED | WIRED |
| Rebirth.Eligible | `Analytics.checkEligible` (power or rebirths changed) | `<userId>-r<n>` | S | WIRED BUT WRONG: not on join, so a player eligible since an earlier visit had no step 1 on this visit | WIRED (also on join) |
| Rebirth.Opened | Profile.ScreenOpened "rebirth" | same | C (validated) | WIRED BUT WRONG: opening the screen before eligible logged step 2 and marked Eligible complete | WIRED (only after Eligible) |
| Rebirth.Rebirthed | `Rebirth.lua:193` | the rebirth number it went from | S | WIRED | WIRED (logs Eligible first if this visit had not) |
Client-reported steps (C) only touch that player's own funnel, never grant anything, and are checked (type, one of a list,
rate, once per stage). A spoofed Group.Joined inflates one player's own funnel row; the group reward itself is the server's check.

### 1d. Economy (LogEconomyEvent; 2 currencies of 5, 5 transaction types of 20, 35 SKUs of 100)
All 35 SKUs have a server site (scan above). Sources: pad_collect (summed, one a minute), sell_boss, offline, daily_d1..d7,
tutorial_reward, tutorial_pad_cash, group_reward, invite_inviter, invite_welcome, cash_small..huge, starter_pack, spin_1/3/10.
Sinks: upg_* (9 tracks), boss_upgrade (field tier), rebirth_reset, spin_use. **WIRED.** Amounts must be > 0 and balances >= 0
(else dropped, never sent).

### 1e. Shop and purchases (what the ad test needs per item)
| What | Before | Now |
|---|---|---|
| Which pass or product was prompted | MISSING (Shop funnel steps carry no item; step filters apply to step 1 only) | ShopPrompt { item, kind, source } at `Shop.lua:256` |
| Which pass or product was bought | Products: the IAP SKU only; passes: MISSING | ShopPurchase { item, kind } in `Analytics.purchased` (products per receipt; a pass once per server visit) |
| Spin | spin_use sink, spin_* IAP: WIRED | + FirstTime FirstSpin |
| Starter offer shown | DEFINED NOT FIRED (StarterPackShown printed only) | FirstTime StarterPackShown (once ever) |
| Starter offer bought | WIRED (starter_pack economy, Shop.Purchased source offer) | + ShopPurchase item pass_starter_pack |

### 1f. Rewards, events, retention, errors
| What | Event | Before | Now |
|---|---|---|---|
| Daily claim by day | custom DailyClaimed (value = day 1..7, weeksBucket) + daily_dN + Rewards funnel | WIRED | WIRED |
| Group reward / invite | Group, Invite funnels; group_reward, invite_*; custom ReferralCredited | WIRED | WIRED |
| Titan / Rare Rush | custom EventJoined (kind titan/rush, zone; once per event: its end time); BossCaptured kind titan | WIRED | WIRED |
| Fights | custom FightEnd (result win/loss/run/time, band, counterRate), BossCaptured, HazardHit, BossDropped | WIRED | WIRED |
| Session start with day number | ReturnedNextDay only (days >= 1 since the last leave) | MISSING | SessionStart { visit first/return, gap 0/1/2-6/7+, rebirthBucket }, value = days since the last leave (cap 30). Days since the FIRST join need a save field; not added on release day: use the dashboard's own retention page (D1/D7 by cohort) |
| Session end | custom SessionEnd (minutes, phase = tutorial step or loop, highest zone, rebirths) | WIRED | WIRED |
| Save failures | MISSING (warn only) | ServerIssue saveFailed (where = the save's reason), stopsSaving (lockLost/newer/corrupt), tempProfile (locked/error/...): `Session.lua` |
| Refused remotes | MISSING (Net dropped silently) | ServerIssue remoteRate / remoteShape (where = Family.Name), from `Net.onServerEvent` through `Net.onDropped` |
ServerIssue is once per player per server visit per (kind, where), so an exploiter's flood is one event per remote.

### Counts
| Status | Before | Now |
|---|---|---|
| WIRED | 19 onboarding + 14 funnel steps + 35 SKUs + 10 custom = 78 | 19 + 23 + 35 + 15 custom = 92, plus the 12 FirstTime marks |
| WIRED BUT WRONG | 9 funnel steps (Trip EnteredZone, FightStarted, FightWon, PastHazard, BossPlaced; Shop.Purchased; Upgrade.Bought; Rebirth.Eligible, Rebirth.Opened) | 0 |
| DEFINED NOT FIRED | 3 (StarterPackShown, FirstPerfectLanded, FirstStrengthBought: printed, never sent) | 0 |
| MISSING (from the brief's list) | 9 (first fight lost, zone 2 entry, first rebirth, item per prompt, item per purchase, session start, save failures, refused remotes, first spin) | 0 (day number since first join: by design, see 1f) |
Known, documented, not changed: note A/B (skippers and out-of-order steps fill tutorial-only steps).

## 2. Files changed (game repo `projects/huss-for-bosses`)
- `src/ReplicatedStorage/Shared/Config/Analytics.lua`: 5 custom names (15 of 100), FIRST_TIME, ISSUE_KINDS, GAP_BUCKETS.
- `src/ServerScriptService/Systems/Analytics.lua`: orphan guards (Trip, Upgrade, Rebirth), a pass confirmed once, shopPrompt,
  firstTime, issue, SessionStart, Eligible on join, FirstFightLost, Net.onDropped hook.
- `src/ServerScriptService/Systems/Funnel.lua`: FIRST_TIME names are marks; FirstTime sent for enrolled players.
- `src/ServerScriptService/Data/Session.lua`: `issue()` (lazy, pcall) at stops-saving, save failed, temp profile.
- `src/ReplicatedStorage/Shared/Net.lua`: `Net.onDropped` (server only, pcall) at the rate drop and the non-table drop.
- One line each: `Systems/Shop.lua:256` (shopPrompt), `Systems/Zones.lua:401-403`, `Systems/Spin.lua:108`.
- Not touched: Carry, Fight, Base, Ui/Hud (scripter-relfix's files).
- Checks: `studio/checks/Analytics.lua` (a15-a17 re-pinned 10 -> 15 names, b1/b5 open the screen / trip first, b8/b8b/b9, new
  phases c and d), `studio/checks/ContractM5.lua` D12 (10 -> 15), `studio/checks/E2EG3.lua` N11 (Upgrade.Bought and Trip rows to
  the new rule), `tools/check_analytics.py` (shopPrompt, the helpers' custom events, every FirstTime name has a site).
- Also: `Analytics.reset` (checks only) writes a "reset" marker in `Analytics.log`; `studio/checks/GateData.lua` gained `Analytics/c`
  and `Analytics/d`; `studio/checks/FirstSession.lua` row 10 expects the one FirstRebirth mark.
- Note: the orchestrator's commits 63572fa and 9f7646a picked up part of these source edits while they were in progress.

## 3. Check rows (RUN in Studio 2026-11-30, holding `studio` as scripter-funnel; play on the stand-in: `HFB_SaveOff` + `HFB_AgentGuard`,
GateRun's StandIn, "agent guard on: temp profile, the HFB_Studio_Players store is not read or written"; the manager's profile never loaded)
| Check | Before (rows) | After: result |
|---|---|---|
| `Analytics/a` (API, limits, no-op paths) | 31 rows (a15-a17 pinned to 10 names) | **31/0** (a15-a17 re-pinned to 15 names, every new name sampled) |
| `Analytics/b` (call sites, handlers) | 13 rows | **14/0** (b1 opens the Upgrades screen first, b5 starts a trip first, b8b SessionStart added, b9 counts ReturnedNextDay only) |
| `Analytics/c` (NEW: REL-AN-1 and -2) | none | **15/0**: c1 orphan Trip steps not sent (4 counted); c2 BossPlaced needs FightWon; c3 Upgrade.Bought needs Opened, boss level no step; c4 Rebirth Opened before Eligible dropped, Rebirthed logs Eligible first; c5 a pass twice = 1 ShopPurchase, 2 receipts = 2; c6 ShopPrompt item/kind/source; c7 ServerIssue once per pair, Net.onDropped wired; c8-c10 FirstTime once, saved flag, none for an un-enrolled player; c11 SessionStart first visit; c12 Shop.prompt with the real product id 3736423996 and a stub dialog sends one ShopPrompt; c13 no errors |
| `Analytics/d` (NEW: audit of the run's log) | none | **7/0** after the real tutorial run and after the skip run (no step twice between resets, no orphan GUID step, every name known, 0 errors) |
| `Tutorial/b,c,d` (the real first minutes, scripted client) | 40 rows | **12/0, 9/0, 19/0**; d13 onboarding 1..15 each once, in order |
| `Tutorial/e` (skip at T5) | 9 rows | **9/0**; TutorialSkipped value 5 once; no later step logged |
| `FirstSession/all` | 13 rows | **13/0** (row 10 now expects exactly one FirstRebirth mark at the first rebirth, nothing else) |
| `E2EG3/all` (the loop after the tutorial) | 22 rows | **22/0** (N11 Upgrade and Trip rows to the new rule) |
| `ContractM5` (edit) | 56 rows | **56/0** (D12 at 15 names) |
| `tools/check_analytics.py`, `tools/check_guard.py` | 0 problems | 0 problems; 260 studio scripts guarded |
First runs that failed and why: `Analytics/c` c12 assumed a stand-in id 0 (the product ids are real now) and c13 read the cumulative
error count (phase a's throwing sender); both rows corrected to test the real case. `Analytics/d` d2 counted Joined twice across a
check's own `Analytics.reset` (a harness artifact); `Analytics.reset` now writes a "reset" marker the audit honours. `FirstSession` 10
failed on the new FirstRebirth mark (expected behaviour; row updated, not loosened). Rows that failed only on `HFB_WorldLog`,
`HFB_BuildPlotsLog`, `HFB_BuildHubLog` (build logs already in the place's Workspace when this run started) passed after those were cleared.

### The real first minutes, as the server log printed them (`[HFB-Analytics]`, Tutorial/b-d in one play session)
`SessionStart` (first) -> onboarding Joined 1 -> OnBagPad 2 -> FirstHuss 3 -> FirstGoodRelease 4 -> `FirstTime` FirstPerfectLanded ->
ReachedFirstBossPower 5 -> Trip LeftBase -> EnteredZone1 6 -> Trip EnteredZone -> FirstFightStarted 7 -> Trip FightStarted ->
FirstCounter 8 -> FirstBossBeaten 9 -> FightEnd, Trip FightWon, BossCaptured -> Trip PastHazard -> CarriedHome 10 ->
tutorial_pad_cash -> FirstBossPlaced 11 -> Trip BossPlaced (one session, steps 1-6) -> pad_collect -> FirstCashCollected 12 ->
FirstBossUpgraded 13 + boss_upgrade -> OpenedUpgrades 14 -> tutorial_reward -> TutorialComplete 15.
After the tutorial (E2EG3): FirstTrackUpgradeBought 17 (Upgrade.Bought not logged: no screen opened, orphan), daily_d1 +
Rewards.DailyClaimed + DailyClaimed + FirstDailyClaimed 16, FirstTime EnteredZone2 / EnteredZone3, a second trip, Rebirth Eligible ->
Rebirthed (session r0) + rebirth_reset + FirstTime FirstRebirth, SessionEnd at the leave.
Seen in the E2EG3 run: one Trip.EnteredZone was an orphan because the script teleports across a gate before the 0.5 s LeftBase poll
sees the plot left. A walking player crosses 10 studs of margin long before a gate, so this is a teleport artifact; if real trips
show many LeftBase without EnteredZone on the dashboard, look here first.

End state: Gate cleanup (TmpChecks and probes removed), Workspace attributes `HussForBosses` only, place not saved, lock released.

## 4. Only a published game can confirm (added to `two-device-checklist.md` F38b and `manager-todo.md` "After publishing, before ads")
- That any event reaches Roblox at all (Studio sends nothing; the module's live path is `not RunService:IsStudio()` and no SaveOff).
- How long it takes: the docs say up to 24 hours for charts; the "View Events" tool in the digest was not found in today's docs.
- The Funnel page (onboarding + 7 funnels as tabs), the Explore page (custom events), the Economy page; filters on step 1 only.
- (Not a risk: a leftover `HFB_SaveOff` cannot silence a live server, since `TestHooks.get` returns nil outside Studio.)

## 2026-12-03 funnel and error read before the M7.5 release (main session, Creator Hub; live version V1117; data updated Dec 3 9:00 AM)
Onboarding, by user. Last 7 days: 284 joined; last 1 day: 174 joined.
| Step | 7 days | 1 day |
|---|---|---|
| OnBagPad | 93.3% | 94.3% |
| FirstHuss | 90.9% | 92.5% |
| EnteredZone1 | 78.2% | 80.5% |
| FirstBossBeaten | 74.3% | 75.3% |
| CarriedHome | 66.6% | 66.7% |
| FirstBossPlaced | 64.8% | 64.9% |
| FirstBossUpgraded | 55.6% | 54.6% |
| TutorialComplete | 51.8% | 50.6% |
| FirstTrackUpgradeBought | 45.8% | 43.7% |
| Zone2BossPlaced | 33.5% | 29.3% |
| Zone3BossPlaced | 16.9% | 11.5% |
Biggest single-step losses (1 day): Zone3 from Zone2 -60.8%, Zone2 from track upgrade -32.9%, FirstBossUpgraded -15.2%, CarriedHome -11.5%, EnteredZone1 -10.8%.
Other funnels, 1 day: Trip 150 left base -> 113 placed (75.3%; PastHazard loses 8.3%). Playtime: of 92 who reached 2 min, 54% reach 5 min, 28% 10 min, 6.5% 60 min. Rewards: 90 opened, 72 claimed (80%). Shop: 56 opened, 39 viewed an item, 39 prompts shown (the funnel has no purchase step). Rebirth: 8 eligible, 6 rebirthed.
Error report, 1 day: 31 errors and warnings, down 79.6% on the day before. Server "Failed to load sound: Request asset was not found" 14 (first seen V773, Dec 1); client "Failed to load object. PBR textures may not be visible" 7 (since V130); client "Failed to load sound: Timedout" 4; one each: the hub music fallback warning, "Infinite yield possible on WaitForChild" (new in V1117), a DataStore queue warning. No script error from game code in the list.
Baseline for Friday: the release cuts cash earned to two thirds, which acts on FirstTrackUpgradeBought and the Zone2 / Zone3 steps. Compare these numbers after the publish.
- Follow-up, same day: the top error's asset is `rbxassetid://111`. That id exists only in the team's own check `studio/checks/PermRate.lua` (a fixture id, written 2026-12-01, the day the error was first seen); the place holds no Sound with it and no `src/` file names it. So the 14 errors are the team's Studio check runs, not players: the error report counts Studio sessions. Nothing in the game to fix. The other low counts may be partly ours for the same reason.

## Error report read, 2026-12-04 08:30 PST (main session; Creator Hub > Analytics > Errors, last 1 day)
- 269 errors and warnings in the day (the page shows +691%). The count includes the team's own Studio check sessions, which were heavy on 2026-12-03.
- 108 client "Failed to load sound: Requester does not have permission for Asset" (first seen Dec 1): 100565015513028 (thud.bag1 take 1), 102868997347663 (zone_first), 125394734917664 (reveal_sting), 136249719598141 (heartbeat), 87223302898724 (zone_repeat), 97014618743804 (voice_z2).
- 93 client "Failed to load sound: NetFail" (since Dec 3): 100565015513028 and 86760244798184 (lane_wind).
- 23 MeshContentProvider "could not fetch": 104030367016856, 108300744517076 (cash pile), 119762815649935, 120681702255370. 14 sound timeouts, 12 PBR texture, 5 animation failed to load.
- Singles: one discarded Remotes.Punch.Burst invocation, one "[HFB] Loading: timed out after 28 s", a few "Character cannot be changed as Player is being removed" server warnings.
- No script error (no nil index, no stack trace from game code) in the list. The game already drops a sound that fails to load, so players are not stuck; they miss those sounds.
- Proposed fix is BUG-PERM-1 (`asset-permissions-audit.md`): grant universe 10779089797 on each failing asset. Not done: a dashboard change the pack did not approve; asked the manager.

### BUG-PERM-1 grants tried, 2026-12-04 08:38 PST (main session, manager's yes in chat)
- Creator Dashboard > asset > Permissions > Experiences > Add experiences > 10779089797, on five assets of three kinds: 100565015513028 (thud), 102868997347663 (zone_first), 125394734917664 (reveal_sting), 108300744517076 (CashPile_S mesh), 107079293119205 (Jab3 R15 animation).
- Every one answered "Already added" as soon as the id was entered. The page sent only `check-permissions` reads, no write. So the game already has access to these group-owned assets and nothing was changed.
- Result: the audit's proposed fix is ruled out. A missing experience grant is not the cause of "Requester does not have permission". The other nine ids were not opened; same owner, same kinds.
- Cause still open. Next evidence: the error report after the 9:00 publish, filtered to the new version only (no Studio sessions of ours on it yet), and the client console (F9) in the live game on a fresh join.

## After the publish, 2026-12-04 ~09:45 PST (main session)
- Live version read back from the error report's version filter: **V1274** (before: V1117).
- Store descriptions updated on the Creator Dashboard and read back after a reload: Small / Medium / Large / Huge Cash Pack = "22 minutes / 90 minutes / 6 hours / 18 hours of your current boss income, at least $2,500 / $10,000 / $40,000 / $120,000."; Starter Pack = "$100,000 cash and one Headbutt Ram (a zone 1 Epic boss) delivered to your crate. Given once."; Vault Hamster = "Vault Hamster is your pet: boss pads hold 4 hours more cash while you are away (4 h 30 min instead of 30 min), kept through rebirth." Slip: the first save of Small Cash Pack held the new and old sentence together for about a minute; corrected and read back.
- Error report, V1274 only, first ~45 minutes: 14 entries, one row: client "Failed to load sound: Requester does not have permission for Asset", rbxassetid 102482344408023 (`stampede_scatter`, uploaded 2026-12-02, group-owned). No script errors, no other rows.
- That asset also shows the game "Already added" under Permissions > Experiences. So real clients on the live version get the permission error on a sound the game has access to. Cause open (BUG-PERM-2). The Stampede scatter plays without its sound for those players; nothing else is affected.

### BUG-PERM-2 dig, 2026-12-04 ~10:05 PST (main session)
- How the sound loads: `stampede_scatter` is in `Config.Audio.TIER_A_M75`, so every client preloads it at join while ZONE7 is on (`Controllers/Audio.lua` ~2432, `preloadList`). A failed status marks the id dead for the session (`markDead`), so the scatter is silent for that client until they rejoin. The FALLBACK row (pop_deflate) only covers an id of 0, not a dead id.
- Its four tier-A siblings uploaded the same night, same group, same way (stomp_warn, stomp_foot, stampede_start, gate7_open) show no error on V1274.
- The count on V1274 was 14 at ~09:45 and still 14 at ~10:05, one row, one id. It is not growing with joins, so it is not "every client, every join". It looks like one burst, most likely at the 9:00 restart when every client rejoined at once.
- Dashboard: the game is "Already added" on this asset too. DevForum threads report the same message on group-owned audio with correct permissions and name heavy simultaneous loading as one cause; no confirmed fix there.
- Not established: the cause. Could not be reproduced from Studio (Studio loads as the owner and succeeds, 37/37 on 2026-12-02).
- Suggestion for the next release, not built: retry a failed preload once after a few seconds before `markDead`, and let a dead id use its FALLBACK row. Harmless if the denial is real, a fix if it is a load burst.

Correction (main session, 2026-12-04 09:40 PST): the clock times written in the two entries above ("~09:45", "~10:05") were guesses and are wrong. By the commit times the two V1274 error reads were at about 09:12 and 09:20, so the count held at 14 for about eight minutes, not twenty. The "one burst" reading is weaker for it; read again later.
Second correction, same author: the two earlier reads were at about 09:08 and 09:11 (before commits eaf32ca and 678c2b8), not 09:12 and 09:20. Third read at 09:39 PST: still 14, one row, V1274. So the count has held for about 30 minutes by the clock. The report can lag, so this is "no growth seen", not proof.
