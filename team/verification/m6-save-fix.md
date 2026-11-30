# M6-SAVE-FIX: audit A1 (P0), A2, A3. Data-engineer (opus), 2026-11-29
Code only: no Studio lock, no sync, no play session. Nothing here has run in Studio yet: every row below is for the wave gate.
Inputs: `requirements/m6-common.md`, `audits/m6-audit.md` A1-A3, `verification/m5-gate-run.md` (AgentGuard, stand-in store rule),
the `roblox-data` and `roblox-security` skills. Not touched: `Data/Schema.lua`, the creature id checks (A4, the contract task's).

## 1. A1: a joiner while a leaver is saving got no plot (P0)
**The audit's reading is right.** `onPlayerRemoving` ran `leave()` (the leaving hooks, then the final write, which yields: up
to 3 tries with 1 + 2 s backoff plus a 5 s budget wait each, and up to 30 s more for a leaver still loading) and only then set
`OwnerUserId = 0`. `assignPlot` ran once in `onPlayerAdded`, found nothing free, warned and returned; nothing called it again.

**Root cause:** the plot was released after the save, but the plot has nothing to do with the save. It is not in the record,
and no `onLeaving` hook reads it (checked: Analytics `sessionEnd`, `Boosts.leaveSettle` -> `Income.settleAt`, `Carry.lose`
work on the profile only). Every system checks `OwnerUserId == player.UserId` before acting, so an early release is safe.

**Fix (`Data/Session.lua`):**
- `leave(player, reason, onRelease?)`: `onRelease` runs once, **after the onLeaving hooks and `leftAt`, before the final
  write**. A leaver still loading releases at once (no profile, so nothing acted on its plot, and join fns never run once
  leaving). The no-session and second-leave paths and an errored leave still release. The `Leave` test hook passes no
  `onRelease`, so its `Rejoin` keeps the plot as before.
- `onPlayerRemoving` passes `releasePlot` (idempotent), marks the player `removed`, and disconnects as before.
- `claimPlot` (find and set in one step, no yield: two joiners can't take the same plot) and `assignPlot`, which yields only while
  every plot is owned. It checks again every `Config.Data.PLOT_POLL_S` (0.25 s) for up to `PLOT_WAIT_S` (40 s) and returns
  `ok | full | gone | noPlots`. This wait is now only a safety net, for example when the joiner's PlayerAdded arrives before
  the leaver's PlayerRemoving.
- `onPlayerAdded`: connects CharacterAdded first, waits for a plot, then spawns and loads (same order as before: plot, then
  profile). `full` means a kick with the skin line `Names.ui.reasons.serverFull` (patch below). `gone` (left while waiting)
  means nothing is taken. A claim that crossed a leave is released.
- Stand-ins take the same path: `Plots.seam.removePlayer` passes its release (stand-in leave fns, then the plot) to
  `Session.removeStandIn(fake, onRelease)`.
- No yield-order race is left. The only yields between "free" and "taken" are the joiner's poll; the claim itself is one
  synchronous step.

## 2. A2: Robux prompts for a profile that is not saving
- `Systems/Shop.lua`: `Shop.buy` refuses a **developer product** with reason `notSaving` while `not Session.isSaving(player)`
  (temp, lost or leaving profile). The refusal comes before the quote, so no prompt opens. `Shop.prompt` refuses a product too,
  for any other caller (`stats.refused["prompt:notSaving"]`). Passes still prompt: Roblox owns them, they are read from Roblox
  on every join, and the Starter Pack contents retry until written (`STARTER_RETRY_S`).
- Receipts (checked, unchanged): `Receipts.process` answers **NotProcessedYet** when `not Session.isSaving` (line 113), and
  `Purchases.record` answers `retry` unless `isLive`. That is two independent gates: no grant reaches a profile that can't save.
- Client: `Shop.Grant { ok = false, reason = "notSaving" }` is shown by the existing route (`Ui/Shop.onGrant` ->
  `Toasts.reason`; `notSaving` is not in its SILENT list). It needs the skin key below, otherwise it shows `reasons.generic`.
- Not done here: the persistent HUD chip (audit A2 part 2) belongs to UI-1 (`Ui/Hud.lua`). It reads `Profile.Changed.saving`
  (already sent: `saving = false` on a temp profile, `true` when the real one swaps in).

## 3. A3: hard-coded prices
- `Systems/Shop.lua`: `Shop.readPrice(key)` uses `pcall(MarketplaceService:GetProductInfo(id, GamePass|Product))` and reads
  `PriceInRobux` (an int of 1 or more). It tries `Config.Shop.PRICE_TRIES` (4) times with `PRICE_BACKOFF_S` {2, 4, 8}. An answer
  with no price (off sale) is not retried. Each key is cached for the server's life. `Shop.loadPrices` reads every shop key one
  after another at start, sends `Shop.Prices` to everyone, and retries the failed keys once `PRICE_RETRY_LATER_S` (300 s) later.
  A request does no lookup. Seams: `Shop.setInfoFn` (checks), `Shop.cachedPrice`, `Shop.pricesPayload`, `Shop._resetPrices`.
- `Shared/Net.lua`: **`Shop.Prices`**, both ways, rate 1, with a payload comment: c2s `{}` (read-only), s2c
  `{ prices: { [key]: number } }`. It is sent on join, after the start read, and on request. `Grant`'s reason list now includes
  `notSaving`.
- Client: `Controllers/Shop` listens and asks once after connecting (`robuxPrice(key)`, `_onPrices` validates key and value).
  `Ui/Shop.price` now reads: the server's price, then `Config.Shop.PRICES`, then the skin's `Names.ui.prices`. Every price
  button goes through `Ui/Shop.price` (Shop cards and packs, Spin, Pets, StarterOffer, BagPanel), so `Ui/Hud.lua` and
  `Ui/Kit.lua` are not touched. The Shop screen redraws on the controller's change. Spin, Pets, StarterOffer and BagPanel read
  the price when they draw.
- **Doc caveat (said once):** the official price-optimization page
  (create.roblox.com/docs/production/monetization/price-optimization, read 2026-11-29) shows its price-display example in a
  **client** script and doesn't say what the server's `GetProductInfo` returns under managed or regional pricing. A server read
  may give the base price, not each player's regional price. The design follows the brief as asked. The two-region test below
  decides it. If the numbers differ, the fix is a client-side `GetProductInfo` into the same `Controllers/Shop.robuxPrice`
  seam (one file).

## 4. Config and hooks
- `Config/Data.lua`: `PLOT_WAIT_S = 40`, `PLOT_POLL_S = 0.25`. `Config/Shop.lua`: `PRICE_TRIES`, `PRICE_BACKOFF_S`,
  `PRICE_RETRY_LATER_S`.
- New hook **`SlowSave`** (config, number 0..20 s): every `Data/Store` write (both backends; a load is a write too) waits that
  long before its first try. It is listed in `Shared/TestHooks.lua` and `team/test-hooks.md`. Use it only on the stand-in store
  with AgentGuard armed.
- `Session._test`: `assignPlot`, `releasePlot`, `plotOf` (fake joiners are tables `{ UserId, Name, gone? }`).

## 5. Patches wanted in others' files (G1 applies; `Skins/*/Names.lua` is CT-1/G1's)
`Skins/brickbrawl/Names.lua`, in `ui.reasons` (next to `generic`):
```lua
			notSaving = "Saving is paused. Try again in a moment.", -- M6-SAVE-FIX A2: a Robux product while the profile is not saving
			serverFull = "This server is full right now. Please rejoin.", -- M6-SAVE-FIX A1: the kick line when no plot frees in 40 s
```
`Skins/stub/Names.lua`, in `ui.reasons`:
```lua
			notSaving = "notSaving",
			serverFull = "serverFull",
```
Without them, the refusal toast shows `reasons.generic` and the kick shows Roblox's default text. Nothing errors.
UI-1 (`Ui/Hud.lua`): the persistent "not saving" chip from A2 (it reads `Profile.Changed.saving`). This is audit work, not mine.

## 6. Gate runs (stand-in store, AgentGuard armed; never the manager's profile)
| Run | Mode | Expected |
|---|---|---|
| `require(game.ServerStorage.DevSync:Clone()).run("checks/SaveFix.lua")` | edit, after a sync | **32 PASS, 0 FAIL**. Last line `SaveFix summary: 32 PASS, 0 FAIL`. Takes about 12 s (two held writes of ~3 s and 2 s, one 3 s load) |
| repo scans (rule 7) | files | all 7 clean (run here 2026-11-29: guard 179/0, skin 0 hits, streaming 0, labels 0, nosteal 0, assets 0 missing, analytics 0 problems) |
| `loadstring` of the changed files | edit | compile: `Data/Session`, `Data/Store`, `Systems/Shop`, `Systems/Plots`, `Shared/Net`, `Shared/TestHooks`, `Config/Data`, `Config/Shop`, `Controllers/Shop`, `Ui/Shop`, `checks/SaveFix`, `checks/SaveFixClient.client` (no parser outside Studio; reread by hand) |
| existing `Saving`, `Robux`, `Refusals`, `Plots8` | as before | unchanged counts (Saving's Leave/Rejoin hook keeps the plot: no `onRelease` on that path) |

SaveFix rows: 0a-0c preconditions (guard armed, 8 plots, none owned; the run stops before any profile if one fails).
A1.1-A1.10: 8 stand-ins fill the plots; a 9th waits and gets `full`; the leave with a held write (failNext x2) gives the joiner
the leaver's plot before the write returns, and the write still saves and releases the lock; the same with `SlowSave` 2 s;
release after the hooks and before the write; a leaver still loading releases in under 0.3 s; a joiner gone while waiting
takes nothing. A2.0-A2.9: temp, then leaving: Buy `notSaving` with no prompt, `Shop.prompt` refuses products, a pass still
prompts, receipts NotProcessedYet; back to live, the receipt is granted once. A3.0-A3.7: a lookup of 123 is cached with one
call; a failing lookup is tried 4 times and stays absent; off sale is one call; the payload, the Net entry and rate 1; the
client seam shows 123 and the skin fallback. Z: every plot free, the hook cleared, the store base restored.

**Real-play rows (rule 5), for the gate:**
1. `checks/SaveFixClient.client.lua` in StarterPlayerScripts, one fresh play session (stand-in store + AgentGuard). The
   TestReport `savefix` should show `srv = ui = the dashboard price` for each key with an id (2x_cash, fast_carry, pet_vault,
   cash_small, spin_10), matching the server's `Shop.cachedPrice(key)` in the same session, and `saving=false` (AgentGuard
   makes the profile temp).
2. In the same session, press a cash pack in the Shop: no Roblox dialog; the toast reads the `notSaving` line (with G1's key).

## 7. On-screen list for the orchestrator (computer use)
- Shop on a phone size (874 x 402) under AgentGuard: press any cash pack: a warn toast "Saving is paused. Try again in a moment.",
  no purchase dialog. Press a pass: Roblox's dialog opens (cancel it).
- Shop, Spin, Pets, Starter offer: every Robux number matches the Creator Dashboard (Rocket Duck reads 149, not 199).

## 8. UNVERIFIED
- Everything above until the gate runs it (Studio MCP was not connected for this task; nothing ran in Studio).
- A1 on a full live server: leave and join within the same second (two-device list).
- A3 under managed pricing: the number on each button against the price in Roblox's dialog on two accounts in different regions
  (see the doc caveat in section 3).
