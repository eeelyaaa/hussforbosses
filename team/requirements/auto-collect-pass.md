# Auto Collect pass (R$ 99)

Owner: game-designer, 2026-12-01. Status: PLAN, build now (the manager: "we need a auto collect gamepass. 99 robux." and
"this should ber included asap. make the change now. with icon too. for auto collect cash"). Decision log: ACP-PLAN-1.
Price is the manager's (99). Fairness line: paid advantages allowed (brief, "Who it is for"); this one is convenience.

## Questions for the manager (the build uses the default if there is no answer)
1. Collect from anywhere in the server, or only while standing on your own plot? **Default: anywhere in the server.**
2. Sold as a plain pass card in the shop's passes row, or as a new pet? **Default: plain pass** (no new model).
3. Offline stays as today (pads fill to their cap while away, then the "While you were away" panel)? **Default: yes.**
4. Shop only, or also a point-of-need offer somewhere in the world? **Default: shop only** (no pop-up, no new offer).

## The rule (one paragraph)
While the owner of **Auto Collect** is in the server, every **10 s** the server collects the cash on every pad of the
owner's own placed bosses (spots 1 to 17, the day-7 special included) into their cash, wherever they are: on the lane,
in a fight, carrying. It never touches another player's pads, a boss in the crate, or a boss being carried (rate 0
anyway). It does **not** raise income (same settle as a walk-over collect, same multipliers) and does **not** run
offline: while away, pads fill to the owner's pad cap (2 h, Pad Vault and Vault Hamster raise it) exactly as today.
Walking over a pad still collects too. It waits until the player's first walk-over collect is done (funnel flag
`FirstCashCollected`, so the tutorial's pad step still teaches walking over a pad) and until a pending offline summary
is resolved (below). No toggle (TEAM CALL ACP-1: nothing to switch off; walking over pads still works).

## Interaction with what exists (numbers from Config)
- **Pad cap** `Config.Base.PAD_CAP_S = 7200` (2 h); **Pad Vault** track (`Config.Training.TRACKS.vault`, +1 h per level,
  2 h -> 6 h, costs 20K / 250K / 3M / 40M); **Vault Hamster** (`pet_vault`, +4 h, R$ 149; Boosts max 10 h).
- Online, with auto collect, a pad never gets near its cap (10 s vs 2 h+), so for an owner the **online** half of Pad Vault
  does nothing. Offline is untouched, so **Pad Vault and Vault Hamster keep their full offline value**. Vault Hamster's
  shop text already says "while you are away", so no offer promises what Auto Collect gives, and Auto Collect's text
  says "while you're in the game". Pad Vault's panel line ("Pads hold {a} h of cash") stays true. No rule change needed.
- **Offline summary** (`Systems/Offline`): `Offline.Collect` pays `min(earned, padCash)`, so draining pads first would make
  the panel pay 0. Rule: while `Offline.pending(player)` is set, auto collect skips that player; once the pending summary
  is **30 s** old (`OFFLINE_WAIT_S`) it calls `Offline.collect(player)` itself (one path, cannot pay twice) and the
  client's panel closes as on a Collect press (use the reply the panel already handles; if it has none, the server sends
  the existing summary message with `total = 0`, which the panel treats as done: the scripter checks which and says so).
- 2x Cash, Cash Boost, timed income2x, cash packs ("N hours of your boss income"), rebirth: unaffected.

## Economy (the three numbers that matter)
1. **Extra cash banked per hour, careful or casual player: about 0%.** A pad only loses money past its cap (2 h minimum),
   and anyone actually playing comes home every trip (1 to 4 min); Roblox's 20-minute idle kick ends a truly idle
   session long before 2 h. Pads skipped on a visit are collected next visit, nothing lost.
2. **Time saved: about 3 to 8 s per base visit, 2 to 4% of session time** (one pass along the 24-wide aisle and back row
   at run speed 24 studs/s; ~30 visits/h in zone 1, ~15/h deep zones). Cash also arrives about half a trip earlier, so
   HUD upgrades can be bought from the lane. Small compounding gain, under 2%.
3. **The one real gain: online AFK past the cap** (anti-idle tool plus Auto Punch): every hour online beyond the pad cap
   earns +1 h of full income instead of 0, e.g. a 6 h session at base cap: +4 h of income (mid game, ~$13.6K/s: +$196M;
   with Pad Vault at 6 h: +$0). Accepted: it is the pass's point and paid advantages are allowed.

**Price:** 99 is the lowest pass, equal to the Starter Pack; others are 149 (Rocket Duck, Vault Hamster) to 399. Against
their strength (Vault Hamster 149 gives +4 h offline; Auto Punch 249 replaces the core action) 99 fits: neither cheap nor
dear for a pure convenience pass, and a likely first purchase. Price unchanged.

## Build

### Config (ids only; names in the skin)
- `Shared/Ids.lua`: add `"pass_auto_collect"` to `Ids.PASSES` (after `pass_perfect_auto_punch`).
- `Shared/Config/ShopIds.lua`: `pass_auto_collect = 0,` (0 = stand-in, no MarketplaceService call). Only the main session
  changes it, to the real id, with `team/assets.md`, after creating the pass.
- New `Shared/Config/AutoCollect.lua`, registered in `Config/init.lua`:
  `PASS = "pass_auto_collect"`, `EVERY_S = 10`, `OFFLINE_WAIT_S = 30`, `NEEDS_FIRST_COLLECT = true`, `FEEDBACK_MIN_S = 10`,
  `SOUND_MIN_S = 60`.
- `Shared/Config/Features.lua`: `AUTO_COLLECT = { Studio = true, Live = false },` (Live = true only at release, with a
  `GATES` entry `team/verification/auto-collect-pass.md` carrying `GATE: PASS`).
- `Shared/Config/Analytics.lua`: `ECONOMY.auto_collect = { flow = "Source", type = "Gameplay", currency = "Cash" }`
  (summed, one event a minute at most, like `pad_collect`). Shop funnel unchanged: Opened, ItemViewed, PromptShown,
  Purchased with `item = "pass_auto_collect"`, source `tile`; `ShopPrompt` / `ShopPurchase` custom events as for every pass.
- Skin `Skins/brickbrawl/Names.lua`: `products.pass_auto_collect = "Auto Collect"`;
  `ui.shop.desc.pass_auto_collect = "Your boss pads' cash comes to you every 10 seconds while you're in the game."`;
  `ui.prices.pass_auto_collect = 99` (fallback only; the real price is read from Roblox). Any per-key grant-card text
  the shop's GOT IT card reads: `"Your pads now collect themselves every 10 seconds."`
- Skin `Icons.lua`: `autoCollect = 0` until uploaded (stand-in below). `Skins/stub/Icons.lua`: add the key.

### Server (`ServerScriptService/Systems/AutoCollect.lua`, started from Main)
- Ownership: `Passes.owns(player, "pass_auto_collect")` only. No saved field; read from Roblox each session like every
  pass. Schema stays v7. A purchase in the game: `Passes.onChanged(player, key, true, fresh=false)` runs one collect at
  once (same waits apply), so the buyer sees it work right after the prompt.
- One loop for the server (not a thread per player), every `EVERY_S`: for each player with the flag on
  (`Features.on("AUTO_COLLECT")`), owning the pass, profile live, plot owned, `FirstCashCollected` set, and no offline
  summary under 30 s old: **one `Session.mutate`** that, for each of `p.bosses` on a spot, settles with
  `Income.settleOp` at `Income.mult(player, p)`, adds the pad's cash to the total, sets `padCash = 0`, then
  `Session.ops.addCash(q, total, false)` (earned cash). Skip the mutate when `Income.onPad` is 0 on every pad.
- Add an `Income.collectAll(player): (number, {number})` helper for this (Income owns pad math); it records stats and
  marks `FirstCashCollected` like `record`, but sends **no** per-spot `Base.Collected`.
- Flag off: no loop work, nothing sent, shop card hidden. Passes still answer ownership (harmless).
- Remote: one new s2c event `Base.AutoCollected = { amount: number, spots: {number} }`, fired once per tick with
  amount > 0. No c2s remote at all: the client cannot start, speed up or aim a collect.

### What the player sees (client, `Controllers/Base` + `Ui/Counters` + `Feel`)
- On `Base.AutoCollected`: one `Counters.popCash(amount)` at the counter (no world point, no coin flight from pads),
  at most once per `FEEDBACK_MIN_S`; the listed spots' pads redraw empty (as `onCollected` does). No `incomeCollect`
  feel per tick; its sound at most once per `SOUND_MIN_S` (audio-specialist may pick a quieter tick). Not a flood.
- Walk-over collects keep their full current feedback.

### Shop entry (gui-designer; existing kit, `Ui/Shop.lua`)
- `CARDS_PASSES = { "pass_auto_punch", "pass_perfect_auto_punch" (owners only, as now), "pass_auto_collect",
  "pass_extra_spots", "pass_starter_pack", "pets_card" }`; icon map `pass_auto_collect = "autoCollect"`; card fill
  `cashGreen` (the cash accent, `UiScreens` BENEFIT colour for cash perks). Built only when
  `Features.client("AUTO_COLLECT")`.
- Same `card()` as Auto Punch: 80 px icon over the top, name, description well, gold buy button "R$ 99" (the price from
  `Shop.Prices`), OWNED tag when owned. The row-centring rule (REL-PT-4) already handles the extra card.
- Four devices: phone landscape (874 x 402 emulator), tablet (1024 x 768), desktop (1920 x 1080), console (1920 x 1080,
  gamepad): the card reachable by D-pad/stick, A buys, B closes the shop, description at the kit's text size (no
  smaller), nothing cut off at the edges. No new input: `docs/controls.md` needs no new row.

### Icon
- One icon, used in the shop and on the dashboard pass page (512 px PNG). **1 Higgsfield generation** (balance about 2
  credits: estimate the cost first; if it is more than the balance, ship the stand-in and tell the manager).
- Method (the manager's): a Studio screenshot of a real cash pile (`CashPile_B`) on a cash pad, improved in Higgsfield
  image-to-image. Prompt:
  > Game shop icon, square, transparent background. A chunky stack of green studded toy-brick cash bills on a square
  > studded cash pad, with three short curved green arrows lifting off the stack and flying up-right, as if the cash
  > collects itself. Plastic toy-brick look with visible round studs, bold black outline, bright saturated green and
  > gold, soft top light, slight 3/4 view, centred, fills the frame. No text, no letters, no hands, no characters, no
  > magnets, no dark card or frame behind it.
- **Stand-in (build is not blocked):** in game, the existing `Icons.cash` (126151825903225) with an "AUTO" sticker made
  in code (`ScreenFun.sticker`, `plateBlue`, as the shop's ribbons). On the dashboard, the existing
  `assets-src/icons/dashboard/` cash-pack-small icon until the generated one is uploaded.

### Exploit cases (qa-exploit-reviewer)
- No client remote; a client cannot trigger, speed or target a collect. Ownership only via `Passes.owns` (Studio:
  `PassOwned` hook; Live: Roblox).
- Only the owner's own profile bosses are read: never another player's pads, whatever the plot positions.
- No double pay: every collect (walk-over, auto, offline, sale, rebirth) is a settle-and-zero inside one serialized
  `Session.mutate`; the offline summary is paid only through `Offline.collect`.
- Clock: settle uses `Zones.now()`; a future stamp counts 0 (as today).
- Leaving mid-tick: the loop skips players without a live profile; nothing runs offline.
- Pass on sale before the feature is on: avoided by creating it **off sale** (below).

### Tasks (role, model)
| # | Task | Role | Model |
|---|---|---|---|
| 1 | Config entries, `Systems/AutoCollect`, `Income.collectAll`, offline wait, `Base.AutoCollected`, analytics, flag | scripter | opus |
| 2 | Shop card, skin names/desc/price fallback, stand-in sticker icon, client handler + feedback rate limit | gui-designer | sonnet |
| 3 | Icon: Studio screenshot, 1 Higgsfield generation, upload, set `Icons.autoCollect` | gui-designer (main session uploads) | sonnet |
| 4 | Review: authority, double pay, offline path | qa-exploit-reviewer | opus |
| 5 | Create the pass in the Creator Dashboard (name "Auto Collect", R$ 99, description below, icon), **off sale** until release; paste the id into `ShopIds` + `assets.md`; on-screen checks | main session | - |

Dashboard description: "Collects the cash on your boss pads for you every 10 seconds while you are in the game,
wherever you are. Does not raise income. While you are away, pads fill up to their limit as usual."
Release (the manager's call, one commit): pass on sale + `AUTO_COLLECT.Live = true` + the gate file.

### Scripted checks (Studio MCP, `studio/checks/AutoCollect.lua`)
1. Flag off: no collect for an owner after 30 s; no card data.
2. Hook-owned, 3 placed bosses, clock +60 s: within 10 s cash rises by exactly the sum of `Income.onPad`; pads 0;
   one `Base.AutoCollected`.
3. Not owned: pads keep filling, cash unchanged.
4. A second player's pads untouched; crate boss and carried boss pay 0.
5. `FirstCashCollected` unset: no auto collect.
6. LeaveAt hook 3 h: summary pending; no auto collect for 30 s; then `Offline.collect` pays the summary once; total cash
   = summary + later fill, never more.
7. Pass flipped on mid-session (`PassOwned` hook): one collect at once.
8. Over 10 minutes: at most 60 collects and 60 events per owner; analytics `auto_collect` at most 1 a minute.
9. Repo checks: `check_features.py`, skin scan (no names or ids outside `Skins/`), `check_guard.py`.

### On-screen checks (main session, computer use)
- Shop on phone, tablet, desktop, console emulator: the card, its icon (stand-in or real), text whole, R$ 99, OWNED.
- Gamepad: reach the card, A opens the prompt, B closes.
- An owner on the lane: one "+$N" at the counter every 10 s, no coin flood, no sound every tick; pads at home empty.

### UNVERIFIED until a real purchase in the published game
Prompt shows R$ 99 and the right name/icon; a purchase in the game starts collecting within 10 s; ownership seen on the
next join; a purchase on the game page while away applies on join; dashboard Sales shows it. Goes in
`team/two-device-checklist.md`.

## Assumptions and what only playtest data settles
- 10 s feels "automatic" without looking busy (the manager's playtest).
- Empty pads on owners' plots lose some of the "cash piling up" look for visitors; acceptable for the pass.
- Whether it sells as a first purchase at 99: `ShopPurchase` by item in `/retro`.
- Vault patterns applied: `vault/patterns/pass-for-permanent-product-for-repeatable.md` (docs),
  `vault/patterns/sell-speed-and-expression-keep-basics-free.md` (multi-source), wording per
  `vault/roblox-docs/monetization-presenting-offers.md` and `advertising-standards.md` (docs): no "only/just", no urging.
