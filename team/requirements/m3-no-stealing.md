# M3-F8: no stealing (tech-lead, 2026-11-27)

The manager's feedback of 2026-11-27, item 8, in their words: "change to NO STEALING allowed. that includes removing
passes shields anything like that". This is spec and outranks the pack: every steal, defend and lock-shield rule in
`pack/brief.md` (systems 7, 10, 13) and `pack/build-plan.md` is superseded. Evidence: `verification/m3-no-stealing.md`.
Decisions: `decisions.md`, TEAM CALLs M3-F8-1 to M3-F8-6.

## What was removed

| Area | Removed | What replaced the seam |
|---|---|---|
| Server systems | `Systems/Steal.lua` (745 lines), `Systems/Shield.lua` (523), `Data/Transfer.lua` (296) | nothing: no other system calls them now |
| Session | `Session.transfer`, the pending / outgoing / landed bookkeeping in `save`, the load's note resolution (it read another player's record before every load), `Transfer.beforeFinal` / `forget` on leave, `core.applyPair`, `core.serverId` | `save` writes `Schema.toRecord(p)`; the load only migrates and reconciles. `Session.onLeaving` stays (Carry uses it) |
| Base | `setLockCheck`, `setAlertCheck`, `isLocked`, the `stolen` origin refusals, the pending-transfer refusals on Swap, Sell and TakeCrate, reason `locked` | none needed: only the owner can touch a base, so no boss op waits on another player |
| Carry | origin `stolen`, `stolenFrom`, `Carry.setSlow` (the Iron Grip stagger) and `slowSpeed` in Carry.State | `Carry.walkSpeed(p)` stays and returns `Carry.speed(p)`; three origins: fight, crate, spot |
| Upgrades, Rebirth | the `locked` refusal; Rebirth's "a boss held by a thief / pending from a steal" refusal; `q.shieldReadyAt = 0` | Rebirth refuses only: not confirmed, power, max, carrying, fight, cooldown, save |
| Plots | the `Steal2` test hook and its commands; `resetChase` in `seam.moveTo`; `opts.shield` | the stand-in seam stays (Policy and other checks use it); fill order moved to `Config.Base.PLOT_FILL_ORDER` |
| Policy | `tradingAllowed` (IsPaidItemTradingAllowed: only the steal guard read it), `PolicyTrading` hook, `Config.Policy.DEFAULT_TRADING` | `Policy.get(p) -> { randomItemsRestricted }` for the spin, unchanged |
| Shop server | the `alert` busy reason, `product_shield_breaker` / `product_instant_shield` refusals and the held Breaker target | `Shop.busyReason`: prompt, fight, carry |
| Receipts | Instant Shield and Shield Breaker grants, stored charges, the `breakerCharged` notice | a receipt for a retired product id: PurchaseGranted, nothing granted, logged (TEAM CALL M3-F8-4) |
| Shop items | passes Long Lock (2100348165), Quick Hands (2101224215), Iron Grip (2101823523); products Instant Shield (3736424920), Shield Breaker (3736425030): 5 of the 19 | `Ids.PASSES` 7, `Ids.PRODUCTS` 7, `Config/ShopIds` 14 ids; the two product ids in `Config.Shop.RETIRED_PRODUCT_IDS`. "Lock Shield" in the task's list is the mechanic, not a shop item: there are five items |
| Remotes | family `Steal` (HoldStart, HoldCancel, OwnerPunch, Alert, Result, Flag, Punch) and family `Shield` (Raise, UseCharge, BuyBreaker, State, Broken, Result): 13 remotes, 2 families | `Net.FAMILY_COUNT` 11. Payload comments trimmed: Carry.State (no `stolenFrom`), Base.Result (no `locked`), Shop.State (no `tradingAllowed`), Shop.Grant (no `charge`), Profile.Changed (no `breakerCharges`), Shop.Buy, Base.Swap, Rebirth.Request |
| Config | `Config/Steal.lua`, `Config/Shield.lua`, `Config.Steal.WALK` sync in `Config/init`, `Config.Data.TRANSFER_NOTES_KEPT`, `ARRIVAL_KEEP_S`, `ARRIVAL_MAX`, the owner's chase speed (30) | `Config.Carry.WALK` is the only walk number; `Config.Base.PLOT_FILL_ORDER` |
| Save data (schema v2) | `transferNote`, `shieldReadyAt`, `breakerCharges` | `Migrations.steps[1]` (v1 -> v2), below |
| Client | `Controllers/Steal`, `Controllers/Shield`, `Ui/StealAlert`, `Ui/LockBoard`; the steal and break-shield prompts (Prompts wave B); the HUD's shield plate (top right) and `Hud.setShield`; the Shop's Instant Shield / Shield Breaker cards, "SHIELD IS UP", stored-charge text; Shop controller's `alert` guard and `breakerCharges`; Toasts' alert placement and the `Shield.Result` listener; Watchers' `Steal.Punch` (owner's punch at a thief); the Huss button's steal punch route in `Main.client`; Kit glyphs `steal`, `shield`; Avatar's lift stretch; Rebirth screen's "Shield Breaker charges" | the shop's third section is "THE LUCKY BOSS SPIN" (`Names.ui.shop.spinSection`), hidden for a restricted player; the Huss button: fight start, then hold |
| Skins (both, brickbrawl and stub) | Names: 5 product names and descriptions, `ui.shield`, `ui.alerts`, `ui.prompts`, `ui.lockBoard`, 4 notices, 5 shop strings, 11 reasons; Icons: 11 keys (steal, lockShield, shield, shieldDown, shieldBroken, stealAlert, longLock, quickHands, ironGrip, instantShield, shieldBreaker); Models: the `stealLift` clip (R15 and R6); Tokens: `shieldCyan` (and in `Shared/Skin`'s schema) | the 11 icons and 2 clips stay uploaded, unreferenced (`assets.md`) |
| World | `LockPad` and `LockBoard` in `studio/BuildSlice.lua` | `studio/RemoveRetiredPlotParts.lua` removes them from the open place |
| Test hooks | `SetCharges`, `Steal2`, `SaveFailBetween`, `PolicyTrading`, `ShieldClock`; report `steal2` | (both lists match: `Shared/TestHooks.lua`, `test-hooks.md`) |
| Checks | `checks/Steal.lua`, `checks/Shield.lua`, `checks/StealClient.client.lua`; Saving phase d (transfer by uid); Robux phase b (Shield Breaker); gate rows S10, S16, S18; the steal parts of Base, Rebirth, Hazards, Policy, Robux a/c, ScreensA/B/C, ShopClient, UiKit, BuildClips2 | Saving c loads a pre-removal v1 record; Robux b checks retired receipts; Base a checks no lock seam; `tools/check_nosteal.py` (gate row G18) |
| Docs | `docs/controls.md`: the steal hold, the lock shield, the thief punch and their remotes | |

## The migration (schema v1 -> v2, TEAM CALL M3-F8-2)
`Data/Migrations.steps[1]`, pure, inside the load's UpdateAsync (one write, lock taken as before):
- a "left" note that still carries its boss (`{ uid, to, entry }`: the other player's write was never confirmed) puts
  the boss back in this record's crate, with its level and bought mark, unless the record already holds that uid;
- a resolved "left" note (`{ uid, to }`) drops a stale copy of that uid from bosses and crate (the v1 load did the same);
- arrival notes (`{ uid, from }`) were evidence only; the boss is already in the record and stays;
- `transferNote`, `shieldReadyAt` and `breakerCharges` are dropped. Everything else is untouched.
Trade-off: if the other player's write did land, the boss can exist twice. Accepted: a loss is worse than a copy, and
the game has never been published, so only Studio test records have any v1 steal data.
The 60-day unresolved-evidence notes R1 and R2 (`build-state.md`, M2) go away with the transfer system: there are no
notes and no evidence windows left.

## Late receipts for the retired products (TEAM CALL M3-F8-4)
`Receipts.process`: a receipt whose ProductId is in `Config.Shop.RETIRED_PRODUCT_IDS` returns PurchaseGranted at once,
grants nothing, and logs a warn line. The item it paid for no longer exists, and NotProcessedYet would make Roblox
redeliver it forever. The game was never published, so no real purchase can arrive; any later one comes from before
the manager takes them off sale. A wholly unknown id still answers NotProcessedYet, as before.

## Not changed
Plots, base pads, income, carry, hazards, rebirth, the bag, the spin, cash packs, the Starter Pack, the 7 passes,
Carry.WALK / CARRY numbers, everything in the Punch and Huss files.

## Left for the owners of other files (no edits made there; `check_nosteal.py` lists them as PENDING)
- `Shared/Net.lua` line 79, a comment in the Punch family entry: "(Fight.Start, Steal.OwnerPunch)".
- `Controllers/Audio.lua` lines 11 and 212: comments "the M2 thief punch" (`singleHuss` itself stays: Watchers uses it).
- `Controllers/Hold.lua` line 8: comment "not a Steal punch".

## For the manager
The five items are still on sale on the Creator Dashboard: `manager-todo.md` has the steps to take them off sale.
