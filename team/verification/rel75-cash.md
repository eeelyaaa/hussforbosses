# Verification: REL75-CASH (cash earning 1.5x harder)
Date: 2026-12-03   Agent: scripter (scripter-rel75cash, then scripter-cash, opus)   Resources used: studio (lock `scripter-cash`, second turn)
Spec: `team/requirements/rel75-cash.md` (TEAM CALLs REL75-CASH-1 to 5) and TEAM CALL REL75-SP-1 (Starter Pack $100,000, the manager 2026-12-03).

**Status: built, rebased and run in Studio (results in "Studio runs" below).** Not saved to Roblox, not published, not committed.

## What changed (game repo `projects/huss-for-bosses`)
| File | Change | Spec |
|---|---|---|
| `src/ReplicatedStorage/Shared/Config/Income.lua` | `Income.EARN_SCALE = 1 / 1.5` + formula comment | 2.1 item 1 |
| `src/ServerScriptService/Systems/Income.lua` | `perSecond` return `base * EARN_SCALE * LEVEL_MULT * variantMult`; header formula. `baseOf` / `baseFor` untouched | 2.1 item 2 |
| `src/ServerScriptService/Systems/Shop.lua` | `amountFor`: `income * seconds / EARN_SCALE`, a value within `1e-6 + v x 1e-12` of a whole dollar snaps to it, then floor; floor `pack.min` kept; at `EARN_SCALE = 1` nothing divided or snapped; `incomePerSecond` untouched | 2.1 item 3 (REL75-CASH-4), precision differs from the spec, see below |
| `src/StarterPlayer/StarterPlayerScripts/Ui/ScreenFun.lua` | reveal: income x EARN_SCALE after the special's lookup; new `ScreenFun.rate` (two decimals below $1,000, as BossPanel) | 2.2 item 5 |
| `src/StarterPlayer/StarterPlayerScripts/Ui/StarterOffer.lua` | `income * EARN_SCALE`, two decimals below $1,000 ("$5.33/s") | 2.2 item 6 |
| `src/StarterPlayer/StarterPlayerScripts/Controllers/Base.lua` | `incomeFactor` no-boss fallback x EARN_SCALE; `baseIncomeAt` / `baseIncome` unscaled | 2.2 item 7 |
| `src/StarterPlayer/StarterPlayerScripts/Ui/BossPanel.lua` | `nextCostOf` non-special fallback: `Config.Upgrades.COST(Zones.INCOME[id], level)` when the row exists (old income-derived line kept as last resort) | 2.2 item 8 |
| `src/ReplicatedStorage/Skins/brickbrawl/Names.lua` | pack descriptions: 22 minutes / 90 minutes / 6 hours / 18 hours | 2.2 item 9 |

No new remote, no save change, no version bump. Not touched: `Controllers/Fight.lua`, `Config/FightCamera.lua` (another scripter's work).

## Code against the spec
Grep of `src/` for every reader of `Zones.INCOME`, `baseOf`, `baseFor`, `perSecond`, `Income.rate` and every `ops.addCash`:
- Every server cash source from income goes through `Income.perSecond`: `Income.rate` (pads, `settleOp`, collect, Auto Collect, Red Panda, Offline, `Rewards.incomePerSecond` for daily / playtime / group / inviter, `Shop.incomePerSecond`), `Base.sellValue`, `Base.lua` top earner. No second application found.
- `baseOf` readers are prices only: `Upgrades.cost`, `Base.payload` `nextCost` (line 225), the tutorial welcome (line 458). Unscaled, as the spec says.
- Client readers of `Zones.INCOME`: exactly the four spots the spec names plus `Controllers/Arrow.lua:108` (a price, left alone as the spec says). `BossPanel` `afterIncome` and `incomeAt` are ratios of the server's scaled income: correct by themselves.
- **No disagreement with the spec's economy.** Line numbers drifted a little (perSecond is at 141, amountFor at 297).
- **One precision point where the spec's formula was wrong (found by Rel75Cash D3/E1 in Studio):** the spec's flat `+ 1e-6` is smaller than the
  float error above about $4M, so large packs paid $1 under today's (measured: a $60,406,929,000 large pack gave ...999), and at scale 1 it
  changed amounts that sat within 1e-6 under a whole dollar. A relative `+ v x 1e-12` overshot by more than $1 at $1.4T. Built instead: snap to
  the nearest whole dollar only when within `1e-6 + v x 1e-12` of it, then floor; skip all of it at scale 1. D3 and E1 pass on 2,000 cases each.
- One note (display, by the spec's own rule): with `EARN_SCALE = 1` the reveal and the Starter Offer would read "$8.00/s" where today reads "$8/s" (two decimals below $1,000). Every number the server grants or sends is identical at 1 (row E1 below); only that format differs.

## Checks rebased (`studio/checks/`; expectation derived from `Config.Income.EARN_SCALE`, never a literal third)
| Check | Rows |
|---|---|
| Base | phase a: pad 60, collect 60, sell 40, timed-2x sale 40 / carrySell / spot sell / income 4, swap 20; phase b: income 1, pad 30, collect 30, whole seconds 10/11, cap 7,200 and collect, level 5 $200, rebirth $40, 2x Cash $40 / $120 / income 8; phase c bot's upgrade gain |
| ContractM6 | E7 perSecond(special) = 8 x ES (upgrade $240 unchanged) |
| ContractM7 | D4 rate x ES |
| Events | Titan income and sale x ES; B7 placed Titan's view income x ES |
| GiantA | d2 four-star rate = 2 x baseOf x ES |
| Rewards | f1 GD-1 table $/s and sell x ES (upgrade column unchanged); f2, f4, f5, f6, f8, f9, h1b, f20 ($72 -> 72 x ES) |
| Zone7Tables | C6 perSecond(z7_t6) = 12M x ES (baseOf rows unchanged) |
| Robux | row 5: pack = floor(income x seconds / ES + 1e-6), floors kept |
| Upgrades | pad $100 x ES; Base.State income 1.25 x ES (nextCost 40 unchanged) |
| E2E, E2EM5, CoreLoop | pad after 40 s / 30 s and the collect amount x ES; CoreLoop's client pad window [30 ES - 1, 32 ES] |
| ScreensC | Starter Offer income text = `("$%.2f/s"):format(INCOME[STARTER_CREATURE] x ES)` = "$5.33/s" |
| Curves | port: `inc()` and the upgrade payback x `p.es`; phase c's bot gain and swap gain x ES; read-back row `Income.EARN_SCALE`. **The m5 bands are still the M7 run at scale 1: they will FAIL slow until re-baselined from a fresh run** (session P9). The M4 floor run uses the same dial (`es` on both), so the floor rule keeps comparing the two tables, not the dial |
| **Rel75Cash (new, edit mode)** | A config, B section 7 items 1-2, C applied exactly once (every id x level 1/5/20 x variant x B x stars), D item 3 ($61,200) and every pack = today's dollars, **E1 the scale-1 row**, F pack strings, G source scan (EARN_SCALE read only where it should be) |

Checked and left as they are (they compute from the same functions, or assert tables / fake values): Offline, AutoCollect, RedPanda, Training, PlaytimeRewards, Pets, M6BugsServer, RelCarry, PetPrompts, Rotation, Playthrough, Tutorial, WelcomeCash, HudViews ($30 arrow), Zone7Roll (EV of the table), Accept7, ScreensA (fake info; the $53 fallback price is unchanged by the BossPanel fix), ScreensB, TextFit, ShopClient, ReleaseUi, ReleasePlaytest, Saving.

## Scans (run 2026-12-03, game repo root)
- `python tools/check_guard.py`: 401 studio scripts, 0 without the guard. PASS
- `python tools/check_features.py`: 29 flags, 16 on for Live, 0 problems. PASS
- `python tools/gate_scans.py`: 7 of 7 clean (guard, skin, labels, streaming, nosteal, assets, analytics). PASS
- `python tools/check_skin.py`: 259 files, 0 hits. PASS
- Luau compile: NOT RUN (no Luau compiler on this machine; the first sync compiles every module).

## Studio runs (2026-12-03, lock `scripter-cash`, stand-in profile `HFB_Studio_GateStandIn`, the manager's record never loaded)
Every play session: Gate `prepare` / `install` in edit mode, then `HFB_SaveOff` + `HFB_AgentGuard` set last in their own call and read back
(`ARMED true 1800`), then `GateRun({ ids = ... })` in one `run_script_in_play_mode`. "Studio shape" = no flag hooks; "Live shape" = the 13
Live=false flags forced `HFB_Flag_<NAME> = "off"` in edit mode before Play.

First sync found `Shared/TestHooks.lua` (another agent's uncommitted photo hooks) not compiling (line 137 had `"shot"` inside a string); the
file on disk had already been fixed by its owner, a second sync loaded. Not my file; not touched.

| Session | Mode / shape | Rows | Result |
|---|---|---|---|
| E | edit | `Rel75Cash` | first run 13/2 (D3, E1: the precision point above); after the fix **15/0** |
| E | edit | `ContractM6` / `ContractM7` / `Zone7Tables` / `ContractM75` / `Features` | M6 B1, B2 FAIL and M7 A3 FAIL: zone 7 ids now rollable (ZONE7 is Live), not cash; Zone7Tables **42/0** (C6 rebased), ContractM75 **37/0**, Features **14/0** |
| E | edit (Gate) | `ScreensA` 3030/0, `ScreensB` 990/0, **`ScreensC` 6950/0** (Starter Offer "$100,000" and "$5.33/s", shop card text, layout audits at every device size), `HudViews` 287/0, `TextFit` 1121/0 | PASS. Known non-cash fails in the same prepare: ScreensFight F11, UiFun A8, ScreensZoneCard S1, ScreensTutorial step 6 |
| P1 | play, Studio | `Base/a` 39/1 (the one: `HFB_WorldLog` / `HFB_WorldHubLog` left by the edit World checks, not by Base), `Base/b` **15/0**, `Upgrades/a` 22/2 (roo2, roo4: zone 7 special caps, not cash), `Offline/a` **20/0**, `Offline/r` **4/0** | sale $26.67; item 4 offline 2 h z5_t1 = **$21,119,999** (sheet $21,120,000; whole seconds floored); item 3 small pack **$61,200** |
| P2 | play, Studio | `Robux/a` **53/0**, `Robux/b` **10/0**, `Robux/c` **18/0** | packs today's dollars; Starter Pack $100,000 as bought cash, given once, web buyer on join |
| P3 | play, Studio | `Rewards/f` **29/0**, `Events/a` 18/1 (D 6.2 rush mix row, zone 7, not cash), `Events/b` **24/0** | Titan income x5 x ES |
| P4 | play, Studio | `Curves/m5` 20/7 (expected: old bands), `CoreLoop/a` **20/0**, `WelcomeCash/a` **10/0** | floors PASS on the first run |
| P5 | play, Studio | `Curves/m5` **27/0**, `E2E/all` **20/0**, `Curves/m5` **27/0** | after the re-baseline |
| P6 | play, **Live** | `Tutorial/b` **12/0**, `Tutorial/c` **9/0**, `Tutorial/d` **20/0** | item 5: T11 cash $200, $15 upgrade, T12 cash $185 >= Strength 2 $150, T14 +$100 (an earlier `Tutorial/d` alone failed d0: it needs b and c in the same session) |

**Not run this turn** (gate list; same functions, expected to pass): Offline/b, Offline/c, AutoCollect, RedPanda, Training, Pets, PlaytimeRewards,
Rewards/a..e, E2EM5, CoreLoop/b, RelCarry, Accept7, FirstSession, Rotation, PetPrompts, M6BugsServer. GiantA is not in the Gate's module list
(NOT RUN; its rate formula is covered by Rel75Cash C1).

**Curves/m5 bands, re-baselined** (`studio/checks/Curves.lua`; median = this port's 30-seed run at EARN_SCALE 1/1.5; p10 / p90 = the M7 bands
x the same ratio): milestones (s) FirstBossPlaced 25/29/34, Zone2 117/135/223, Zone3 420/464/587, Zone4 1238/1356/1487, Zone5 2495/2580/2724,
Zone6 3864/4137/4363; income ($/s) 5 min 36/49/91, 15 min 700/1046/1497, 30 min 6721/10362/14764, 60 min 176411/249375/396286, 120 min
5,345,422/7,812,000/12,736,957; Power 5 min 1307/1545/1789, 15 min 9539/10515/13933, 30 min 48958/59429/72663, 60 min 805056/977072/1177520,
120 min 24,146,038/28,011,481/35,340,711; powerToZone Power2 74/81/99, 3 363/393/422, 4 1242/1338/1416, 5 2506/2612/2760, 6 4200/4386/4602.
The port's zone 6 boss comes at 69 min (was 60), first-rebirth-scale Power at 120 min is x0.39 of before (Strength is bought with cash).

**End state:** Gate cleanup PASS (TmpChecks, probes, 15 HFB_ attributes removed), guard pair removed, Workspace attributes `HussForBosses` only,
`PreSaveFlagWorld` 3/0 **SAFE TO SAVE**, mode stop, lock released. Not saved.

## REL75-SP-1: Starter Pack $100,000 (the manager, 2026-12-03: "make the cash on starter pack much more. do like 100,000 cash")
- `Config/Shop.lua` `STARTER_CASH = 100000` (was 5000). A flat grant, not scaled by EARN_SCALE. Granted once per account
  (`starterPackGiven`): **players who already own the pack get nothing more** (Robux/c row 10, "not granted twice").
- Text: `Skins/brickbrawl/Names.lua` pack card "$100,000 and a Headbutt Ram. Kept through rebirth."; the Starter Offer reads the Config value
  through `Kit.commas` ("$100,000"); the grant card and toast use the server's amount. Comments in `StarterPack.lua`, `BoughtMark.lua`; the
  FunShow lab reads the Config value. Checks: `Robux` rows 6, 9, 10, 14; `ScreensC` offer amount and shop card text.
- It is bought cash, so it is kept through rebirth and spent after earned cash (the bought-cash rule), as the $5,000 was.
- **Creator Dashboard (main session, at publish):** the Starter Pack pass description must change from "$5,000 cash and one Headbutt Ram (a
  zone 1 Epic boss) delivered to your crate. Given once." to "$100,000 cash and one Headbutt Ram (a zone 1 Epic boss) delivered to your crate.
  Given once."

## On-screen checks for the main session (computer use; UNVERIFIED until looked at)
1. Starter Offer (phone 640x360 landscape and desktop): the cash well reads "$100,000" on one line inside the green well, the Headbutt Ram well "$5.33/s"; both fit (ScreensC's layout audit passed; not yet seen).
2. NEW BOSS reveal after a zone-1 fight win (phone): a Bag Brute (z1_t0) reads "$0.33/s", a Chomp Frog "$0.67/s", never "$0/s"; a spin reveal of a zone 2 boss two decimals; a zone 4+ boss "$X.XK/s" form.
3. Shop (phone and tablet): the Starter Pack card reads "$100,000 and a Headbutt Ram. Kept through rebirth." and fits; the four cash pack descriptions read "22 minutes / 90 minutes / 6 hours / 18 hours of your boss income." and fit the card; the amounts on the buttons equal yesterday's for the same bosses.
4. Boss panel (phone): a placed Chomp Frog L1 reads "$0.67/s" now, "$0.83/s" after; UPGRADE $30; SELL $13.33.
5. HUD / pads: a returning save's $/s and pad counters are a third lower; nothing reads "$0".

## Not checked
The rows listed "Not run this turn". Real purchases (published only). The Creator Dashboard descriptions of the four cash packs and the Starter Pack (spec section 5: the main session reads them). Live data (spec section 9).

## REL75-OFF-1: offline earnings 30 minutes (2026-12-04, scripter-cash, lock `scripter-cash`)
The manager (2026-12-04): "make offline earnings much smaller. like only 30 minutes. instead of 4 hours. that encourages people to buy the pet."
- **The value:** `src/ReplicatedStorage/Shared/Config/Base.lua` `PAD_CAP_S = 1800` (was **7200, 2 hours**, not 4 hours: the code had no 4-hour base).
  It is ONE value for what a pad holds online AND what offline pays (`Income.capSeconds` = PAD_CAP_S + the Pad Vault track + Vault
  Hamster's +4 h, `Config/Boosts` padCap). So pads also fill (stop filling) after 30 minutes while a player is in the game. Pad Vault track:
  +1 h a level as before (level 1 now shows "0.5 h", the top level 6.5 h). Vault Hamster unchanged (+14,400 s): a non-owner 30 min, an
  owner 4 h 30 min. No save change. A player away across the publish gets the new cap when they next join (the summary is worked out at the
  join from the saved leave time); cash already settled on a pad is never reduced.
- Not the same value, left alone: `Boosts.TIMED_CAP_S` 7200 (timed boosts), `PetPrompts.offlineCapped.OVER_CAP_S` 1800 (the "pads were full"
  prompt threshold, still "away longer than the cap by 30 min"), the rewards' "minutes of income", the tutorial (no cap text).
- **Texts:** `Skins/brickbrawl/Names.lua` Vault Hamster card `pets.desc.pet_vault` "Boss pads hold 4 hours more cash while you are away."
  -> "Pads hold 4 h 30 min of cash instead of 30 min." Unchanged because still true: the badge "PADS +4 HOURS", the offline prompt line
  "Vault Hamster: pads hold 4 hours more." No other player text stated the cap (the welcome-back panel and the pad counters read the
  server's values; the Pad Vault row reads Boosts). Comment updated in `Config/Offline.lua`.
- **Checks rebased:** Offline (3 h row label, c2 non-owner pays PAD_CAP_S, Offline/r: 2 h away on one z5_t1 = $5,280,000, was $21.12M),
  Base/b (capSeconds and the cap rows read PAD_CAP_S), Pets e5 (Boost_padCap = base + 14,400 = 16,200).
- **Runs:** edit Rel75Cash 15/0, Features 14/0, ScreensA 3030/0, ScreensC 6950/0, TextFit 1121/0, ScreensPets 474/0, ScreensM7Pets 369/0;
  play (stand-in, guard set in its own call): FirstSession 13/0, Offline/a 20/0, Offline/r 4/0 (total $5,279,999), Base/b 15/0.
  Saving/a 60/0 (one earlier run 59/1 on the ForceSave hook's power read after Base/b in the same session; not the cap; passed on the
  re-run in its own session), Pets a..e 24/28/17/9/13 /0 (Vault Hamster rows a5, SF2a, d3, e1..e6). Scans: gate_scans 7/7, features 0
  problems. End state: play stopped, runner and keys removed, `HussForBosses` only, PreSaveFlagWorld SAFE TO SAVE, lock released.
- **Creator Dashboard (main session, at publish):** the Vault Hamster pass (2098658341) description, if it states hours, should read
  "Your boss pads hold 4 more hours of cash while you are away: 4 h 30 min instead of 30 min."
