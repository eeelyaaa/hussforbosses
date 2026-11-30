# M6 audit (`/audit`, M6-AUD; auditor, fable, 2026-11-29). Closes M5 H31, feeds K24

**Verdict: 1 P0, 9 P1, 12 P2. Nothing here stops wave 1.** The P0 is a published-only break in `Data/Session.lua`
(a file no W1 task owns): a player who joins while a leaver's save is still in flight gets no plot for the whole
session. Two P1s are inputs W1 tasks need before they write code (A4 for CT-1 / D7-1, A6 for FE-1 / AU-1).

**How this was established.** Paper audit of the working tree (base 1d70f36 plus the uncommitted M6-BUG diff), the
evidence files in `team/`, and the three manager screenshots in `verification/m6-manager-playtest/`. No Studio lock, no
play session, nothing run: the Studio MCP reported "Connection closed" at session start and the brief said read-only.
Every finding is "read from code" with its path. No capture set exists yet (M6-CAP is TODO), so the tells below cite the
manager's three screenshots and the M5 captures; everything else is on the orchestrator's list in section 9.
Agents cannot see or hear the game: feel, pacing and sound are questions in section 8, not verdicts.

**Audited against:** the manager's words (pack brief as changed by F8, G1-G16, P1-P6, N1-N16), `vault/playbooks/auditor.md`,
`quality-bar.md`, the genre patterns in `vault/patterns/INDEX.md`, and the docs digests named per finding. The spec is
not up for redesign: ideas that would change it are in section 7, optional.

Read: `Shared/Net.lua` (all), `Data/Session.lua` (join, leave, plots, load), `Data/Schema.lua` (validation lines),
`Systems/Receipts`, `Shop` (buy path), `Base` (the new placed sale), `Rewards` (M6 diff), `Carry` and `Hazards`
(movement and hit test), `Spin`, `Plots`, `Tutorial` (the new raw listener), `Config/` Data, Shop, ShopIds, Pets, Rewards,
Feel, Audio; client `Controllers/Feel`, `Audio` (wiring), `Base`, `Ui/Shop`, `Pets`, `Confirm`, `BossPanel`, `Toasts`;
`docs/controls.md`; the M5 exploit, look and friction reviews; `m5-gate-run.md`; `m6-plan.md`, `m6-gate.md`,
`m6-dashboard.md`. Not read: `Roam`, `Fight` and `Punch` beyond the SF1-SF3 fix lines (the exploit review covered them
at 651f35c), the `Ui/` screens' layout code (FR-M6's), `studio/` build scripts (being replaced).

---

## 1. Scores (1-5)

| Area | Score | One line |
|---|---|---|
| Onboarding and first session | 3 | A 14-step server-driven tutorial with funnel events on every step; the manager said "tutorial good". Three bugs in flight (N1, N3, N8), 13 of 14 steps were unseen at M5, and what follows the tutorial is one toast |
| Core loop | 4 | Bag, fight that fights back, carry past hazards, place, upgrade: complete and server-owned. Time to first upgrade about 1:00 scripted |
| Retention hooks | 3 | Daily track, offline cash, Rare Rush and Titan, rebirth, invite. No mid-session goal on screen after the tutorial; every pet is a Robux pass |
| UI on a phone | 3 | A real kit with scripted layout checks at four sizes. The HUD is being reworked (N4); the device pass (touch, gamepad, keyboard) has never been run |
| World and lighting | 2 | The manager's verdict: "super blocky. no life". Redecoration is planned (A-3, B-*); section 6 adds what the plan misses |
| Juice | 4 | 30+ feel events with camera, edge, haptics and sound, Reduced motion and a flash limiter. Gaps: the bag and heavy hits (planned), the new sale (A6) |
| Security | 4 | Every c2s remote typed, ranged, rate-limited and state-checked; SF1-SF3 confirmed in code, SF4 done on the dashboard. One low-gain movement gap (A9) |
| Saves | 4 | Session lock in the record, one UpdateAsync per write, receipts in the same write. One break around the leave (A1), one purchase gap (A2) |
| Performance | 3 | Triangles, draw calls and script time well inside budget. Loaded parts: over at the hub gate (planned) and unproven in the zones (A5). No real phone yet |
| Monetization vs policy | 3 | Odds shown, restricted players hidden from the spin, no urgency wording, retired items off sale. Prices on buttons are hard-coded (A3); a paid spin can still pay out a stand-in (A7) |
| Finish | 3 | One style, placeholder creatures (30 of 36) and an empty picture are the loudest tells; both planned |

Fairness line: present (`team/CLAUDE.md`: paid advantages allowed, no attacking products since F8). Everything on sale
(7 perk and pet passes, 4 new pet passes, Starter Pack, 4 cash packs, 3 spin bundles) sits inside it.

---

## 2. P0: breaks and exploits (1)

### A1. A player who joins while a leaver is still saving gets no plot, and never gets one
- **Evidence:** `src/ServerScriptService/Data/Session.lua:985-991` (`onPlayerRemoving` calls `leave(player, "leave")`
  first and frees the plot only after it returns); `:807-847` (`leave` waits up to 30 s for a profile still loading, then
  runs the final write: up to 3 tries with 1 + 2 + 4 s backoff and a 5 s budget wait each, `Config/Data.lua:19-21`);
  `:921-946` (`assignPlot` runs once in `onPlayerAdded`, finds no plot with `OwnerUserId == 0`, warns "no free plot" and
  returns; nothing calls it again). `Systems/Plots.lua:10-11`: every system refuses `'state'` for a player with no plot.
- **Why it matters:** the server holds 8 players and has 8 plots. On a full server Roblox fills a freed slot at once, so
  the joiner's `PlayerAdded` can land while the leaver's write is still in flight (a normal write is under a second; a
  slow DataStore makes it 10 s or more; a leaver whose own load never finished holds the plot 30 s). The joiner spawns
  at the hub's fallback SpawnLocation with no base: no bag pad, no tutorial target, every action refused, for the whole
  session. Studio never shows it (one player). Full servers are exactly where a game that is doing well lives.
- **Fix (one task):** in `onPlayerRemoving`, free the plot's `OwnerUserId` before the yielding `leave` only if no system's
  leaving hook reads the plot (check the `leavingFns` list first); otherwise keep the order and make `assignPlot` wait:
  when no plot is free, poll every 0.5 s for up to 30 s, then assign, then `toSpawn` the character again. If none frees
  in 30 s, kick with a plain "Server is full, please rejoin" line (a skin string). Either way the joiner must end with a
  plot or leave.
- **Owner:** scripter (opus: the save path). `Data/Session.lua` is not in any W1 row, so it runs beside W1 and is gated in G1.
- **Verify:** a new `Saving` row with stand-ins: fill 8 plots, start one leave with a held write (`Store.failNext` twice),
  add a ninth joiner during it: the joiner owns the freed plot within the wait and stands on its SpawnPoint; with no
  leave in flight the ninth is kicked with the line. Two-device list: leave and join on a full live server.
- **Source:** `vault/roblox-docs/datastore-shutdown-and-session-locks.md` (docs: the leave write yields);
  quality-bar "a system that half works". Evidence level: read from code; the timing on a live server is a prediction.

---

## 3. P1: player-facing quality and money (9)

### A2. A profile that is not saving can still open Robux prompts, and the only warning is a toast
- **Evidence:** `Systems/Shop.lua:254-300` (`Shop.buy` checks key, ownership, policy and the quote, never
  `Session.isSaving`); `Systems/Receipts.lua:113-116` (a receipt for a profile that is not live answers
  `NotProcessedYet`: correct, nothing is lost, the grant arrives on a later join); `Ui/Toasts.lua:159-166` (`notSaving`
  is a toast, gone in seconds).
- **Why it matters:** on a temp profile (load failed, or the lock is still held after a quick rejoin: up to 330 s) a
  player can pay for a cash pack or spin tickets and see nothing arrive, and can play a whole session that will be
  thrown away without knowing. Paid and got nothing is the complaint that reaches Roblox support.
- **Fix:** (1) `Shop.buy` refuses developer products with a new reason `notSaving` (skin line: "Saving is paused. Try
  again in a minute.") while `not Session.isSaving(player)`; passes may stay (Roblox owns them). (2) a small persistent
  HUD chip while `Session` state is `temp`, removed when the real profile swaps in.
- **Owner:** scripter (Shop, one branch), gui-designer (chip; `Ui/Hud.lua` is UI-1's in W1, so hand it the patch).
- **Verify:** `Refusals` row: stand-in on a temp profile, `Shop.Buy product_cash_small` -> `notSaving`, no prompt fn
  call. `HudViews` row for the chip at four sizes. Real play: `HFB_AgentGuard` join shows the chip.
- **Source:** `roblox-data` skill; `vault/patterns/purchase-prompts-one-at-a-time-grant-configured-contents.md` (own-dev).

### A3. Robux prices on buttons are hard-coded in the skin, not read from Roblox
- **Evidence:** `Skins/brickbrawl/Names.lua:268` (`prices = { pass_auto_punch = 249, ... }`, "display fallback;
  Config.Shop.PRICES wins when M2-18 fills it"); `Ui/Shop.lua:72-79` (reads `Config.Shop.PRICES`, which does not exist,
  then the skin list); no `GetProductInfo` anywhere in `src/` (grep: 0). `verification/m6-dashboard.md` B: the older
  passes have Managed pricing "Enabled", and the proposed 199 for Rocket Duck was not applied (live 149).
- **Why it matters:** with managed (regional) pricing on, Roblox charges different players different prices, so a fixed
  number on the button is wrong for some of them, and any dashboard price change makes it wrong for everyone until a code
  change. A shown price that differs from the charged price is a trust and policy problem on a game for 8 to 16 year
  olds. The four new pet passes already avoid it by showing BUY (`Ui/Pets.lua:82-99`).
- **Fix:** the server reads `MarketplaceService:GetProductInfo` once per key at start (pcall, retry, cache), sends the
  numbers in `Shop.State`, and the client shows them; where no number arrived the button reads BUY and Roblox's own
  dialog shows the price. The skin list becomes the Studio-only fallback.
- **Owner:** scripter (Shop), gui-designer (two readers).
- **Verify:** `Robux` check row with a stubbed info fn (price 123 -> the button reads 123; a failed call -> BUY).
  Two-device list: an account in another region sees the price its dialog charges.
- **Source:** `vault/patterns/purchase-prompts-one-at-a-time-grant-configured-contents.md` (own-dev: regional pricing
  and discounts change what is paid; "managed pricing means the manager will see different prices on different
  accounts"), `vault/roblox-docs/monetization-presenting-offers.md` (docs: honest offers).

### A4. The save refuses any creature id it does not know: the day-7 special must exist in `Ids` before anything grants it
- **Evidence:** `Data/Schema.lua:368, 396` (a boss or crate row whose `Ids.parseCreature(creatureId)` is nil makes the
  record invalid); `Data/Session.lua:643-646, 665` (an invalid stored record is "kept as is", the player gets a temp
  profile, and `invalid` is never retried); `Session.lua:244` (a mutate that leaves the profile invalid is refused).
- **Why it matters:** input for M6-CT-1 and M6-D7-1, before they write code. (a) If D7-1's grant runs before CT-1's id
  is in `Ids.parseCreature`, the claim is refused and day 7 pays nothing. (b) Tables indexed by tier 1..6 (income,
  Power, sell value, upgrade cost, portrait, model height) need a row for the special or they index nil at the first
  place, sale or panel open. (c) Once a live save holds the special, any server on older code (a rolling update, or a
  rollback of the place) reads that record as invalid: temp profile, not saving, for that session. Safe, but a rollback
  after M6 ships locks out every day-7 claimer until the new code is back.
- **Fix:** CT-1 adds the id to `Ids.parseCreature`, `Ids.rarityOf` and every tier-indexed reader in one commit, and bumps
  `Schema.VERSION` to 5 with a no-op migration, so an older server answers `newer` (the documented path) instead of
  `invalid`. D7-1's check places, upgrades, sells and saves the special.
- **Owner:** tech-lead (CT-1), scripter (D7-1). Already planned in outline (CT-1, D7-1); the version bump and the
  tier-table sweep are the missing lines.
- **Verify:** `ContractM6`: every function that takes a creature id answers for the special. `Saving`: round trip with
  the special on a spot and in the crate; a v4 reader given a v5 record -> `newer`, nothing written.
- **Source:** `vault/patterns/cross-server-handoff-by-token-and-records-that-keep-old-fields.md` (own-dev).

### A5. The 6,000 loaded-parts budget has only been met at the hub centre; the zone readings are over and were waved through
- **Evidence:** `verification/m5-gate-run.md:131-133`: hub centre 5,851, hub gate 6,142, **zone 1 mid 6,560, zone 3 mid
  7,519 "(Studio PC never streamed the hub out)"**; `:138` memory is "5,995 -> 5,972 MB (the Studio process)".
- **Why it matters:** K5 says "<= 6,000 at every place". The only zone numbers on file break it, and the reason given
  (Studio did not stream out) means the method cannot prove the budget anywhere a player has walked from. The
  redecoration adds parts to every zone. Memory measured as the whole Studio process says nothing about a phone.
- **Fix:** already planned (M6-PERF-H, M6-PERF-F, K5); add the method: PERF-H measures zone 1 and zone 3 mid after a
  real walk from the hub with the streaming settings a phone gets (`StreamOutBehavior` and radius as shipped, a client
  memory cap or `HFB_` hook that forces stream-out), and reports client memory by category (`Stats` memory tags), not the
  process. If stream-out cannot be forced in Studio, the row is UNVERIFIED and goes on the two-device list, not PASS.
- **Owner:** performance-optimizer. **Verify:** the budget table in `verification/m6-perf-h.md` has a zone row with the
  stream-out state stated.
- **Source:** `vault/roblox-docs/instance-streaming.md`, `performance-identify-and-improve.md` (docs).

### A6. Selling a placed boss (new, N12) answers with nothing
- **Evidence:** `Systems/Base.lua:525-573` (`trySellPlaced` pays and sends `Base.Result sell`);
  `Controllers/Feel.lua:1583-1590` (the `Base.Result` listener plays only `place`); `Config/Feel.lua:165-170` (rows for
  pickup, placed, collect, upgrade, pet: none for a sale); `Controllers/Audio.lua` (no `sell` branch; grep). The boss
  model simply disappears and the cash number changes.
- **Why it matters:** a sale is cash arriving and a boss leaving, the two things this game celebrates everywhere else.
  The manager asked for the feature in this playtest and will press it first. Quality-bar feel tell: "a purchase or
  reward with no celebration".
- **Fix:** a `bossSold` row in `Config.Feel.EVENTS` (coins from the spot to the cash counter, a light haptic, the boss
  shrinks out over 0.2 s) and `cash_collect` (or `cash_big` over a threshold) in Audio's `Base.Result` handler. Same for
  the carried sale, which has the same gap.
- **Owner:** animator-vfx (FE-1 owns `Feel.lua` and `Config/Feel.lua` in W1), audio-specialist (AU-1 owns `Audio.lua`).
- **Verify:** `FeelM6` row: `Feel.play("bossSold")` fires coins and haptic; real play: sell a placed boss, the cash
  counter bumps and a sound key is logged.
- **Source:** `vault/patterns/feedback-on-every-action.md` (docs, promoted); quality-bar feedback list.

### A7. A paid spin, the Starter Pack and day 7 can pay out a creature that is a stand-in with no picture
- **Evidence:** `Systems/Spin.lua:3-5` (the spin gives `Ids.creature(zone, tier)`); `review-m5.md` "Known gaps": 30 of
  36 creatures draw the zone's one modelled boss; `m6-manager-playtest/rare-rush-no-image.webp` (Mythic "Bloom Stag",
  empty picture); `Config/Shop.lua:30` (the Starter Pack's Ram, `z1_t4`, is one of the 30).
- **Why it matters:** the brief's Never list: "No picture of anything that is not in the content tables" and odds shown
  for what the spin gives. A player who pays 49 Robux and wins the zone's Legendary gets a frog with another name.
- **Fix:** already planned (CR-S1..S3, K16, K18). Missing line: a release rule for M6-PR-1's checklist: the game is not
  published, or the three spin products and the Starter Pack stay off sale, while `StandIns` reports more than 0.
- **Owner:** producer (PR-1). **Verify:** the checklist carries the line; `StandIns` 0 at G3.
- **Source:** `vault/patterns/paid-random-items-show-odds-before-purchase.md` (docs, promoted).

### A8. The device pass has never been run, and the controls table is behind the game
- **Evidence:** `review-m5.md` s3: "the device pass and the Feel review were not run"; `docs/controls.md`: no row for
  Upgrades, Pets, Rewards, the placed-boss SELL or the Upgrades screen's buy; all four D-pad directions are taken (shop,
  rebirth, settings, sell), so those screens are reachable on a gamepad only by walking the tile grid
  (`Ui/Hud.lua:509`).
- **Why it matters:** quality-bar friction tell: "a step nobody tested on mobile or console". The two-column HUD moves
  every tile, so the gamepad focus order changes too.
- **Fix:** already planned (M6-FR-M6). Inputs for it: add the five missing rows to the table; state how a gamepad
  reaches each tile after the HUD move and that B closes every screen including the new sale confirm
  (`Ui/Confirm.lua`, two-press variant).
- **Owner:** gui-designer. **Verify:** FR-M6's table has no empty cell.
- **Source:** `vault/patterns/action-by-input-table-and-shared-prompt-helpers.md` (own-dev, promoted).

### A9. A carrier can pass every hazard by being above it: the movement check is flat-only
- **Evidence:** `Systems/Carry.lua:26, 384, 396-423` (teleport and over-speed are judged on X and Z only);
  `Shared/Hazards.lua:262-282` (the hit test uses height, hazard volumes are 3.5 to 8 studs tall,
  `Config/Hazards.lua:15-23`); no height rule for a carrier anywhere (`Config/Carry.lua:31` `MAX_HEIGHT` is the model's
  size on the head).
- **Why it matters:** a modified client that holds its character 20 studs up at carry speed is never hit and never
  flagged. Gain: it never drops a boss, and saves the waits at up to three throats a trip. Low gain, no duplication, no
  currency. It breaks the brief's "no hazard that can be walked around" for cheaters only.
- **Fix:** in `checkMove`, a carrier whose root is more than jump apex + 4 studs above the lane floor for longer than
  1.5 s is pulled back to its last good position, the same path a teleport takes. Count it in `Carry.stats`.
- **Owner:** scripter. **Verify:** `Hazards` or `Carry` check row: a stand-in moved along the lane at Y + 20 at carry
  speed is pulled back; a jump over the log is not.
- **Source:** `roblox-security` skill; `vault/playbooks/scripter.md` (validate position and state). Read from code.

### A10. Three predicted stalls at the start that are not in the M6-BUG list
Predictions (auditor playbook: unconfirmed until a person is watched). All for M6-FL-M6 to confirm or drop.
- **A10a. An "E BAG" prompt sits inside the tutorial's first hole** (`m6-manager-playtest/tutorial-line.webp`: the
  prompt under "WALK TO YOUR PUNCHING BAG"). Pressing it opens the bag panel at step 1. Fix: `Ui/Prompts` hides every
  prompt kind that is not the current step's target while the tutorial runs. Owner: scripter (BUG's files).
- **A10b. The zone card says "Visitors from other zones: 24%"** (`zone-card.webp`). It is the only line on the card a
  new player cannot read. Fix for UI-1 while it shrinks the card (N13): cut the line or reword it to what it means for
  the player ("Some bosses here are from other zones"). Owner: gui-designer.
- **A10c. The Rare Rush reveal card lands in the middle of the screen during play** (`rare-rush-no-image.webp`: about
  30% of the width, over where the avatar walks). Fix for UI-1: the card obeys the same guard as the zone card (never
  during a fight or a carry, top slot, auto-dismiss). Check first whether it already does (on-screen list, item 6).
- **Source:** `vault/patterns/one-instruction-at-a-time-in-a-fixed-strip.md` (unverified: suggestion-grade),
  `contextual-hud-show-what-matters-now.md` (docs).

---

## 4. P2: polish and housekeeping (12)

| # | What | Evidence | Fix (one task) | Owner | Verify | Source |
|---|---|---|---|---|---|---|
| B1 | A returning player closes up to three screens before playing: the offline summary, the Rewards screen that opens by itself once a day, then the Starter Pack offer after the first upgrade | `Config/Rewards.lua:26` `AUTO_OPEN_DELAY_S = 5`; `Config/Shop.lua:40`; `audits/m5-friction.md` F5 | Show the daily claim inside the offline summary when both are due (one screen), or drop the auto-open in favour of the "!" on the Rewards tile. A TEAM CALL: the auto-open is the team's, not the manager's | game-designer, gui-designer | Real play on a day-2 stand-in profile: count screens before control | quality-bar "more than one pop-up"; `vault/roblox-docs/monetization-presenting-offers.md` (docs) |
| B2 | A failed or invalid load is only a server `warn`: nobody will know how many live players sit on temp profiles | `Data/Session.lua:645, 785` | One custom analytics event `SaveState` with the status (`temp`, `invalid`, `corrupt`, `newer`) through `Systems/Analytics` | scripter | `Analytics` row | `vault/patterns/update-safely-test-group-and-first-48-hours.md` (multi-source) |
| B3 | The rate limiter's table is re-created for a player whose event arrives after `PlayerRemoving`, and then never swept | `Shared/Net.lua:488-507` | `Net.rateOk` returns false when `player.Parent == nil` | scripter | read | `vault/patterns/strong-instance-keyed-tables-swept-on-removal.md` (own-dev, promoted) |
| B4 | Carried from M3-06 and still open: `Passes.setAskFn` and `Shop.setPromptFn` have no Studio assert; `Punch.stats.lastResult / lastSchedule / lastHold` are keyed by UserId and never cleared | `Systems/Passes.lua:161`, `Systems/Shop.lua:63`, `Systems/Punch.lua` | Assert `IsStudio` in both setters; clear the three on leave | scripter | read | `audits/m5-exploit-review.md` N11 |
| B5 | `Pets.OFFER = { fightLost = "pet_guard", offlineCapped = "pet_vault" }` is read by nothing | `Config/Pets.lua:70` (grep: no reader) | Delete it. If someone wires it later it is a Robux offer at the moment of a loss, which the brief's Never list forbids ("no prompt during a fight") in spirit; that is the manager's call first | scripter | grep | brief "Never" |
| B6 | A second raw `OnServerEvent` now exists (`Profile.ScreenOpened` in Tutorial); the exploit review's "one raw listener" line is out of date | `Systems/Tutorial.lua:922-931` (type-checked, own limiter: sound) | Note it in the next exploit review's remote table; no code change | qa-exploit-reviewer | n/a | `roblox-networking` skill |
| B7 | The new placed sale has had no exploit read. This audit's read: type, range, own plot, distance, tutorial done, the stronger confirm for bought and Titan bosses, value computed on the server, one mutate. Sound | `Systems/Base.lua:525-573, 674-680` | None. A `Refusals` row per refusal reason if BUG has not written them | scripter (BUG) | `Refusals` | read from code |
| B8 | About 280 sounds are preloaded in one call at join | `Controllers/Audio.lua:137-160` | Preload in two calls: the huss, UI and bag keys first, the rest after | audio-specialist (AU-1) | PERF-F: seconds from join to the first huss sound on the phone profile | `vault/patterns/assets-are-ids-verify-preload-republish-same-id.md` (own-dev) |
| B9 | The inviter inbox stores invitee user ids under the inviter's key, so an erasure request for the invitee does not match a key | `Config/Rewards.lua:68` `KEY_PREFIX = "inviter_"`; `Config/Data.lua:8` (the players store was designed to match) | One line in the release notes for live-ops: an erasure also clears `seen` and inbox entries by value | live-ops | n/a | `roblox-data` skill |
| B10 | Decorative stalls near spawn read as shops but do nothing (decision 18, a default) | `review-m5.md` s4 #18 | Input for A-3: give them a reading that is not "press me" (closed shutters, crates on the counter), or leave them out of the new hub | art-director | LOOK-HUB | quality-bar "a system that half works" |
| B11 | Loose ends the redecoration should sweep: the stray `Workspace.Part` at (495, 0.5, 409) and the cactus track's chevrons (decisions 27, 26: defaults "left", against "no need for those" arrows) | `review-m5.md` s4 | Input for A-3 and B-Z2: list both in "built as / dropped because" | art-director, builder | `World` | manager's G2 |
| B12 | Every one of the 7 pets is a Robux pass and tutorial step 13 points a new player at the Pets tile | `Config/Pets.lua:13-21`, `Config/Tutorial.lua:29` | None in scope: pets as passes are the manager's F9. See suggestion S2 | n/a | n/a | n/a |

---

## 5. Already planned: confirmed needed, not duplicated

| Finding | Evidence | Planned as |
|---|---|---|
| Hub gate 142 parts over the 6,000 budget | `m5-gate-run.md:132` | M6-PERF-H, K5; the review line's 78 at G1 (K23) |
| Empty picture on a reveal card | `rare-rush-no-image.webp` | UI-1, K16 |
| 30 of 36 creatures are stand-ins | `review-m5.md` | CR-A1..S3, K18 |
| Map decoration "super blocky. no life" | manager, 2026-11-29 | A-1, A-3, B-*, AMB-1, LT-1 |
| HUD tiles cover the left 23% of a phone screen; the zone card covers the avatar | `zone-card.webp`, `rare-rush-no-image.webp` | UI-0, UI-1, K12, K14 |
| A thin line across the tutorial dim; Huss not re-highlighted; the cut next-goal line; invite cash unproven; no level over a placed boss | N1, N3, N8, N6, N5 | M6-BUG, K20 |
| No music; wind too loud; a glassy hit; the bag does not react | N2, N9, N15, N10 | AU-0, AU-1, FE-1, K7-K11 |
| Meshes owned by the user account, loading only because they are Open Use | `m6-dashboard.md` C | OWN-1, K21 |
| Retired steal items on sale (exploit review SF4) | `m6-dashboard.md` A: all five Offsale | done (K22) |
| SF1, SF2, SF3 of the exploit review | `Systems/Fight.lua:650-661`, `:279, 614`; `Systems/Tutorial.lua:756, 795` | fixed at the M5 gate; confirmed present |
| Look review L2-L7 | `audits/m5-look-review.md` | A-3 (L2-L4), UI-1 (L5-L7) |
| Feel review and listen list never run | `review-m5.md` | FE-M6 |

---

## 6. World: points the plan in `m6-plan.md` does not carry (inputs for M6-A-3, not fixes)

1. **Critters must not read as bosses.** Bosses are voxel creatures that walk; so will the critters be. Rule for A-3: no
   critter taller than a third of the smallest boss, no tag, no difficulty colour (green, yellow, red), never inside a
   roam area. Source: `vault/patterns/color-is-a-gameplay-signal.md` (unverified: suggestion-grade).
2. **Motion is this game's word for danger.** Hazards are the things that move on the lane. Rule: no ambient motion inside
   a hazard throat or within one hazard length of its track, and nothing ambient in the hazard warn colour. Same source.
3. **Clearance over the lane.** A carried boss stands up to 6 studs above the head (`Config/Carry.lua:31`) and the
   phone camera sits behind and above it. Canopies, arches and banners over the lane and the plot driveway need a
   minimum height (boss top + camera), and nothing may stand between the default camera and the avatar on the lane. The
   plan's "blocked share under 15%" is a floor-area rule; this is the vertical one.
4. **Decoration costs nothing it does not need to.** Every non-walkable piece: `Anchored`, `CanCollide`, `CanTouch` and
   `CanQuery` false (the plan covers `CastShadow` only). Source: `vault/roblox-docs/performance-identify-and-improve.md` (docs).
5. **Judge each mockup and each built zone with the HUD on, at 874 x 402.** The two columns will cover both edges; the
   landmark and the life have to sit in the middle band a player actually sees. Source:
   `vault/patterns/greybox-then-build-from-the-players-view.md` (unverified), quality-bar walk-through.
6. B10 and B11 above (stalls that read as shops; the stray part and the cactus chevrons).

---

## 7. Suggestions (optional; each would change or add to the manager's spec; the manager picks)

| # | Idea | Pattern | Evidence level |
|---|---|---|---|
| S1 | A small goal chip under Power after the tutorial ("Next: Chomp Frog 25"), following the next boss up. Today the next aim is one toast (and N8 is cutting the line that got stuck) | `end-the-first-session-wanting-more.md`, `contextual-hud-show-what-matters-now.md` | docs |
| S2 | One pet earned by play (first rebirth, or the day-7 cycle), so the Pets tile is not a shop for a non-payer | `sell-speed-and-expression-keep-basics-free.md` | multi-source |
| S3 | A creature index: 36 silhouettes that fill in as bosses are placed. The manager's first note was "I want a lot of creatures"; the brief lists it under "Not in version 1" | none in the vault (see lessons) | none: an inference |
| S4 | Three small daily tasks beside the 7-day track (beat 5 bosses, 10 perfect bursts, place a Rare) | `quests-and-dailies-as-a-steady-drip.md` | docs |
| S5 | Badges for firsts (first boss placed, each zone's first boss, first rebirth, a Titan) | `badges-stubbed-in-studio-awarded-only-live.md`; `vault/roblox-docs/badgeservice-awarding.md` | docs |
| S6 | A soft shutdown on updates (teleport players to a fresh server instead of a kick), and a test group before each update | `update-safely-test-group-and-first-48-hours.md` | multi-source |
| S7 | Invite credit only once the friend reaches zone 2, to blunt the five-alts-a-day loop the exploit review measured (about two hours of income for 15 minutes of alt play) | `audits/m5-exploit-review.md` N5 | read from code |
| S8 | The day-7 special's reveal as the game's moment worth filming (already listed in the plan's suggestions) | `design-a-moment-worth-filming.md` (docs), `reveal-in-layers-dim-hero-burst-caption-send-home.md` (unverified) | docs / unverified |

---

## 8. Tells of a rushed game, the first-time walk-through, and questions for the playtest

### Tells found (quality-bar list)
| Tell | Found? | Screenshot or evidence | Status |
|---|---|---|---|
| Picture of an item that does not exist / empty picture | yes | `m6-manager-playtest/rare-rush-no-image.webp` | planned (K16, K18); A7 adds the release rule |
| An empty or blocky map | yes | the manager's words; `m5-w3-look/hub-filled.jpg` | planned |
| Two art styles in one scene | at risk | 30 creatures drawn as another creature | planned |
| Purchase or reward with no celebration | yes | the sale (A6) | new |
| A hit with no reaction | yes | the bag (N10), hits on the player (N15) | planned |
| Silence | yes | no music (N2) | planned |
| UI under thumbs or over the play area | yes | `zone-card.webp`, `rare-rush-no-image.webp` | planned (N4, N13); A10c |
| A broken or awkward prompt | yes | `tutorial-line.webp` (the line; the E BAG prompt in the hole) | N1 planned; A10a new |
| A step nobody tested on mobile or console | yes | no device pass (A8) | planned (FR-M6) |
| More than one pop-up | sequential, not stacked | B1 | new, P2 |
| A system that half works | yes | plot on a full server (A1); decorative stalls (B10) | new |
| World label that keeps its size with distance | not judged | `tools/check_labels.py` exists; the boss tag in `rare-rush-no-image.webp` cannot be judged from one frame | on-screen item 9 |
| Default grey frames, placeholder text, generated-looking UI | none found in the three frames or the kit code | | |
| Every feature the same weight | no: the Huss button and the bag are the centre | | |

### First-time walk-through (predictions; from the code path and `audits/m5-friction.md`, updated for M6)
Count to the first reward: one walk of 5 studs and one tap; about 5 to 8 s after the tutorial's first State, which
arrives about 2.2 s after the join. First boss placed about 0:58 scripted (brief 0:52). Nobody has timed a person.

| Step | What tells the player | Predicted stall | Confidence |
|---|---|---|---|
| Spawn, T1 walk to the bag | dim, hole, two arrows, one line | The E BAG prompt inside the hole (A10a) | medium |
| T2-T3 tap, then hold and release | hole on the Huss button, ghost fill | Stepping off the pad and back (N3, in flight) | confirmed by the manager |
| T6 the first wind-up | red rim, "Tap or let go NOW!" | Missing the first counter; the scripted probe missed it twice | medium |
| T8 carry home | arrow, log warning | A drop at the log; 8 s to grab | low |
| T11-T12 upgrade, Upgrades screen | holes on the boss and the tile | The tile moves in the two-column HUD (K13 covers the hole) | low after K13 |
| After T14 | one toast | "What now?" once the toast is gone (N8 in flight; S1) | high |
| First free fight | boss tag colour | Losing to a Frog at Power 13 with a 0.85 s wind-up after the tutorial's 2.0 s (the newcomer ramp eases it) | medium |
| Minute 5, first Rare Rush | banner, reveal card | A card in the middle of the screen while walking (A10c) | medium |
| Join on a full server | nothing | No plot at all (A1) | read from code |

Recommend one silent-observation playtest with two first-time players on a phone and this table as the sheet
(`vault/patterns/silent-observation-playtest.md`, multi-source). A row counts as confirmed when both hit it.

### Questions for the manager's playtest (agents cannot judge these)
1. Does the heaviest hit (weight 4) feel heavy or sickening on the small phone? Does weight 1 still feel like a hit?
2. Does the bag's swing on a chain feel earned, or busy by the tenth burst?
3. Lobby music against lane music: one family, and is the crossfade at the gate noticed in a good way?
4. With wind only while running, does standing still in a zone feel dead or calm?
5. After you sell a boss, did it feel like you got paid (after A6)?
6. Minutes 10 to 20 as a non-payer: is there always something you are trying to get?
7. On day 2: how many screens did you close before you could move, and did any feel like an advert?
8. The two columns: can both thumbs rest without covering a button you need in a fight?

---

## 9. For the orchestrator to look at on screen (phone emulator 874 x 402, then 640 x 300; none of this is verified)
1. **A1 after the fix:** two-client test, 8 plots filled by stand-ins, one leaves with a slow write, a real client
   joins: it stands on a plot's spawn, the tutorial's first hole is on its own bag.
2. **A2:** join with `HFB_AgentGuard` armed: a persistent "not saving" chip; pressing a cash pack shows the refusal line
   and no Roblox dialog.
3. **A3:** every Robux button in Shop, Pets, the Starter offer and the bag panel: a number that matches the dashboard,
   or BUY. Rocket Duck reads 149.
4. **A6:** sell a placed boss and a carried boss: coins fly, a sound key is logged, the boss shrinks out, the confirm
   closes; a bought boss needs the second press and the orange "TAP AGAIN" fits at 640 x 300.
5. **A10a:** tutorial steps 1 to 4 on a fresh profile: no prompt button other than the step's own.
6. **A10c:** `HFB_EventStart rush,zone=1` while carrying, and while in a fight: where the reveal card lands and whether
   it waits.
7. **B1:** a day-2 profile with offline cash due (`HFB_DailyDay` + 1, an away time over 60 s): count the screens before
   control, in order.
8. **A10b:** the zone card's lines at the new size: every line readable by someone who has not read the design.
9. **World labels:** walk away from a placed boss's level label (N5), a roamer's tag and the BAG sign: each shrinks with
   distance.
10. **Section 6, items 1-3,** on each LOOK frame: a critter beside a boss, motion near a hazard throat, a carried
    Titan under every arch and canopy.
11. **A8:** Controller Emulator: reach Upgrades, Pets and Rewards from the HUD, and B closes each, after the HUD move.
12. **A4:** the day-7 special through place, upgrade, panel open, sell confirm and a rejoin: a picture and a number
    everywhere, no blank.

## 10. Published only (add to M6-PR-1's two-device list; items the plan's list does not name)
- A1 on a full live server (leave and join within the same second).
- A3: the price on each button against the price in Roblox's dialog on two accounts (managed pricing).
- A quick rejoin to another server: how long the "not saving" state lasts and that the real profile swaps in.
- A real shutdown (an update with players in the server): every profile saved inside 25 s; what the player sees.
- `PolicyService` on a restricted account: no Spin button, no spin products.
- The four new pass icons and the 97 sounds cleared moderation; a pass bought on the game page while offline is
  honoured on the next join.
- A5: loaded parts and client memory on a real phone after walking hub to zone 6.
- The group card on Live while the group reward is off: hidden, not a dead button.
- A7's release rule: nothing paid is on sale while a stand-in can come out of it.

## Patterns and playbooks applied
Auditor playbook (cite the entry, facts apart from opinions, predictions marked, the brief is the spec), quality-bar
(tells, walk-through, feedback list), `feedback-on-every-action.md` (docs), `paid-random-items-show-odds-before-purchase.md`
(docs), `purchase-prompts-one-at-a-time-grant-configured-contents.md` (own-dev), `strong-instance-keyed-tables-swept-on-removal.md`
(own-dev), `action-by-input-table-and-shared-prompt-helpers.md` (own-dev), `silent-observation-playtest.md` (multi-source),
`published-two-device-checklist.md` (own-dev). Findings resting only on unverified patterns are marked suggestion-grade
where they appear (A10, section 6 items 1, 2 and 5).
