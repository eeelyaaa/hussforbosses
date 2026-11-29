# M5-UF-1 + M5-UF-2: the fun pass over the screens (gui-designer, 2026-11-29)

Spec: `requirements/m5-fun-ui.md` section 3 (3.1 HUD chip and Huss ring, 3.2 Upgrades, 3.3 Pets, 3.4 Shop, 3.5 Rebirth, 3.6 Bag / Boss / Offline / Settings, 3.9 reveals), 4, 5, 6.
The manager's words (G4): "UIs need to be more fun. yes they're functional, but not as fun". Wave 3: no Studio, no lock, no sync. Code re-read for syntax and block
balance; the six repo scans pass (`check_guard`, `check_skin` 0 hits 0 lex failures, `check_streaming`, `check_labels`, `check_nosteal`, `check_assets`).
**Everything below is UNVERIFIED until G3 runs the checks and the orchestrator looks on the phone emulator.** `Ui/Kit.lua` and `Ui/Hud.lua` are untouched.

## What changed
| File | Change |
|---|---|
| `Shared/Config/UiScreens.lua` (new, auto-loaded) | every number of this pass: the four upgrade groups (track lists, accent token names), row / block / tag / button sizes, pet card numbers, shop numbers, rebirth, bag, ring, boost chip, reveal |
| `Ui/ScreenFun.lua` (new) | shared helpers: `word` (Names.ui.fun, falls back to the key), `corner` (72 px corner icon, title moves), `sticker`, `switch` (the sliding ON / OFF), `reveal` (rarity reveal card), `rebirthMoment`, `grantCard`, `groupCard`, `onWin` (first Rare+ tier per session, client memory), `start` (listens to `Fight.State` win; started by `Upgrades.start`) |
| `Ui/Upgrades.lua` | four groups (PUNCH, MOVE, FIGHT, CASH) with a coloured section strip; row = 64 px accent block with the tilted icon hanging 6 px over it, title + "LV n" tag, `Kit.nowNext` 26 px (NEXT in the accent), the words under it, pips (max <= 10 levels) or a bar, a green buy button with the cash icon, grey with the **saving strip** when it cannot be paid (pop + `pop` sound the moment cash reaches the price while open), the **MAX tag with the crown** (no grey button); the first affordable button holds the modal's pulse (priority 60); the buy moment (coin drain, burst at the block, block slam, pip pop, NOW -> NEXT swap, tag slam; MAX burst) fires once per Result; rows stagger in once per open; width 640 |
| `Ui/Pets.lua` | cards on a tilted `Backing` (1.5 deg, alternating; straight on hover and when just equipped), 128 px picture breaking the top edge on a blue shelf, 120 px pet, tilted benefit sticker by job colour (`Config.UiScreens.PETS.BENEFIT`), OWNED = cash-green tag with the tick (never gold), FOLLOWING = green with the tick, FOLLOW white, UNFOLLOW ALL styled with the swap icon, header pips for followers, equip moment once per confirmed follow (slam, burst, sticker hop) |
| `Ui/Rebirth.lua` | corner icon (rebirth arrows), headline plate "x2 POWER / +1 BOSS SPOT / x1.5 CASH" in the hero size, 24 px bar that fills with the shine on open, wells with icons (swap, locked, upgrade), **not ready: no button, a one-line well with the lock**; ready: white REBIRTH with the arrows holding the modal pulse; `Rebirth.Result` ok: modal closes, then `Kit.celebrate` star card, multiplier counting x1 -> x2, blue and white burst |
| `Ui/Shop.lua` | featured banner (Starter Pack while neither owned nor given, else the Large cash pack): gold plate, tilted 88 px icon over the top, name in a white well, gold price button, blue ribbon; card icons 80 px over the top; cash amount as a green tilted sticker on the icon; OWNED = green tilted tag with the tick; cards stagger in once per open; `Shop.Grant` ok = "GOT IT!" card (cash counted up, then six coins fly to the cash tile) |
| `Ui/Spin.lua` | every Lucky Spin result shows the rarity reveal |
| `Ui/StarterOffer.lua` | its two cards slam in 0.08 s apart on the first show |
| `Ui/Prompts.lua` | a prompt plate pops in (0.9 -> 1, Back Out) and its glyph plate hops, once per appearance |
| `Ui/BagPanel.lua` | corner icon; hero block: bag name, "Power per huss" as one 34 px red number, the next bag as a progress bar with its name, UPGRADES with its icon; the Auto Punch switch slides (0.10 s) and pops; the BAG tile was already gone (G2), and the idle 0.2 s polling loop that only fed it is removed |
| `Ui/BossPanel.lua` | the card slams on open; "earns now -> after" is `Kit.nowNext` in cash green; an upgrade runs the buy moment (coin drain, tier-colour burst, slam, cell pop, swap) once per `Boss.Result`; width 640 |
| `Ui/Offline.lua` | the amount in the hero size, cash green, rolling up from 0 in 0.8 s with ticks; Collect holds the pulse (80); collecting flies eight coins from the button |
| `Ui/Settings.lua` | the two toggles are the sliding switch; the slider handle pops when grabbed |
| `Ui/Counters.lua` | **boost chip** under the plate of the stat it boosts, one per active timed boost from `Boosts.State` (blue "13m", orange in the last minute, slam in, one delayed re-check at each change, no loop) |
| `Ui/HussButton.lua` | **breathing ring** (hard white ring + ink ring, scale 1.00 <-> 1.10 over 1.2 s, `Kit.attention` priority 20) while on the bag pad or in a fight, no hold, no wind-up ring, and **off while `Controllers/Tutorial.active()`** (T-2's note) |
| `Ui/FunShow.lua` | `rebirth`, `reveal`, `celebrate` now go through the real code; new values `upgrade`, `equip`, `grant`, `chip`, `ring`, `shop`, `revealspin` |
| checks | `UiFun.lua` (a UF section: 40 rows), `ScreensUp`, `ScreensPets`, `ScreensA`, `ScreensC` brought to the new shapes and extended |

Not changed on purpose: `Ui/Rewards.lua` (group / invite cards stay 112 tall: see "Not done"), `Ui/Confirm.lua` (opens with the Kit's 2.1; nothing pulses on it), `Ui/Hud.lua`,
`Ui/Kit.lua`, `Ui/Tutorial.lua`, `Ui/ZoneCard.lua`. The Bag Brute's "Starter" word: the m5-b2 patches are already in the code from G2 (`BossVisuals` 450, `Feel` 702, `Fight` 380,
`FightOverlay` 481, `BossPanel`); `Controllers/Fight.lua` 384 reads `Names.rarity.starter` for tier 0.

## G3: patches in files I may not edit (apply first, then sync)
1. **Names, both skins** (`Skins/brickbrawl/Names.lua`; the stub carries the same keys with the key name as value). Until it is applied the new words show as their key names
   (`lv`, `multFmt`, ...) and the NOW -> NEXT block falls back to the whole old effect line under the numbers.
   In `ui` add (new table):
   ```lua
   fun = { lv = "LV {n}", newBoss = "NEW!", multFmt = "x{n}", rebirthRibbon = "REBIRTH {n}!", youGot = "YOU GOT", rebirthSub = "Power on every huss",
     gotIt = "GOT IT!", thanks = "THANKS!", rebirthPower = "x{n} POWER", rebirthSpot = "+1 BOSS SPOT", rebirthCash = "x{n} CASH",
     rebirthNeed = "Reach {n} Power to rebirth", bannerStart = "BEST START", bannerCash = "MOST CASH", perHuss = "per huss", bagBar = "STRENGTH {a} / {b}" },
   ```
   In `ui.upgrades` replace `sections` and add `nn` (words under the numbers, then the NOW and NEXT strings; {a} = now, {b} = next):
   ```lua
   sections = { punch = "PUNCH", move = "MOVE", fight = "FIGHT", cash = "CASH" },
   nn = {
     strength = { label = "Power per punch", now = "x{a}", next = "x{b}" },
     speed = { label = "Seconds to fill the hold bar", now = "{a} s", next = "{b} s" },
     walk = { label = "Run speed", now = "{a}", next = "{b}" },
     carry = { label = "Carry speed, % of your run", now = "{a}%", next = "{b}%" },
     focus = { label = "Bigger Perfect zone", now = "+{a}%", next = "+{b}%" },
     hearts = { label = "Hearts in a fight", now = "{a}", next = "{b}" },
     mult = { label = "Power gain multiplier", now = "x{a}", next = "x{b}" },
     cash = { label = "Boss income multiplier", now = "x{a}", next = "x{b}" },
     vault = { label = "Hours of cash a pad holds", now = "{a} h", next = "{b} h" },
   },
   ```
   Stub: `fun` with every value = its key; `nn[track] = { label = "label", now = "{a}", next = "{b}" }`; `sections = { punch = "punch", move = "move", fight = "fight", cash = "cash" }`.
2. `Shared/TestHooks.lua` (line 109) and `team/test-hooks.md` (line 145): the `FunShow` doc gains `|upgrade|equip|grant|chip|ring|shop|revealspin`.
3. Audio (`Controllers/Audio.kitSound`), kinds this pass emits besides the ones U-1 listed: none new (`pop`, `tick`, `toggle`, `stamp`, `reveal`, `celebrate`, `fly`, `rebirth` (new: `rebirth_sting`)).
4. A Kit wish (frozen, not made): `Kit.tilt` refuses any object whose descendants carry body text, so a card with a text well cannot tilt itself. Pets tilts a sibling `Backing` plate instead (TEAM CALL below). If the Kit later allows `Kit.tilt(card, deg, "card")` on a card whose text is in wells, the Backing trick can go.

## G3 runs and expected result (one sync, after the Names patch)
| Run | Mode | Expect |
|---|---|---|
| `checks/UiFun.lua` | edit mode, then a play-mode batch (stand-in profile, `GateRun` norm) | the new "UF" rows PASS (about 40: source scan, accents, A14 OWNED not gold, A16 saving strip and MAX tag, A17 no REBIRTH button while not ready, A7 hero over ring, one buy / equip / rebirth / upgrade / collect moment per event, chips, ring, reveal once per tier, prompt pop once, reduced = no burst or flyer); timing rows that need live tweens print `UNVERIFIED` in edit mode, PASS in play; one row (ring hidden during a wind-up) prints UNVERIFIED when `windupStart` needs FightEvents' clock |
| `checks/ScreensUp.lua` | edit mode | 0 failed (group order, NOW / NEXT labels, level tags, pips, MAX tag) |
| `checks/ScreensPets.lua`, `ScreensA.lua`, `ScreensC.lua` | edit mode | 0 failed (Backing, sticker, shelf, hero block, no REBIRTH button while not ready, OWNED tag, featured banner, one Grant card) |
| `checks/TextFit.lua`, `UiLook.lua`, `HudViews.lua`, `UiKit.lua`, `ScreensRewards.lua`, `Alerts.lua` | edit mode | 0 fails (TextFit at 640 x 300 on Upgrades, Pets, Rebirth, Bag, Boss, Offline, Shop is the risk: see UNVERIFIED) |

## On-screen list for the orchestrator (phone 874 x 402, then 640 x 300, then 1920 x 1080)
Set `HFB_FunShow` to one value at a time (clear it between runs).
| Hook / action | Must see |
|---|---|
| open Upgrades with `HFB_SetCash 5000` | the panel pops in; PUNCH red, MOVE blue, FIGHT red, CASH green strips; a coloured block per row with a tilted icon; "LV 1" tags; NOW -> NEXT numbers bigger than the titles; pips; the first green button pulsing and nothing else |
| `HFB_SetCash 0`, Upgrades | grey buttons with a thin green strip; nothing grey is the biggest thing on a row |
| `HFB_FunShow = "upgrade"` | on the Walk row: coins leave the cash tile for the button, a burst at the block, the pip pops, numbers swap, the tag slams |
| every track at max (`HFB_SetStrength 30`, ...) | a blue MAX tag with the crown (the trophy until the crown id is wired: it is in `Icons.lua`) where the button was |
| `HFB_FunShow = "equip"` / Pets | big pets on a shelf over the card's top edge, tilted cards, tilted benefit sticker, green OWNED tag, FOLLOWING green with a tick |
| `HFB_FunShow = "shop"` | gold featured banner with a tilted ribbon, big icons, green amount stickers on the cash packs, green OWNED tags; no timer, no "% off" |
| `HFB_FunShow = "grant"` | the GOT IT! card, the cash counting up, then coins flying to the cash tile |
| Rebirth not ready / `HFB_SetPower 10000000` | headline "x2 POWER ... x1.5 CASH"; the bar fills with a shine; not ready: a one-line well with a lock and no big grey button; ready: a white REBIRTH button pulsing |
| `HFB_FunShow = "rebirth"` | star card, x1 counting to x2, blue and white burst |
| `HFB_FunShow = "reveal"` and `"revealspin"` | a grey square shakes, the boss slams in on its tier colour, the tier word huge, NEW! |
| bag panel (bag pad prompt) | a 72 px bag icon on the corner, a big red Power per huss, the next-bag bar filling, UPGRADES with its icon; the Auto Punch knob slides |
| boss panel (a placed boss) | the card slams in; "$x/s -> $y/s" in green; an upgrade runs coins, burst, swap |
| offline (`HFB_LeaveAt 3600`) | the amount rolls up in green; Collect pulses; eight coins fly to the cash tile |
| `HFB_FunShow = "chip"` | a blue "13m" chip under the Power plate, an orange "1m" chip under the cash plate; both gone after 6 s |
| stand on the bag pad / `HFB_FunShow = "ring"` | a white ring breathing around the Huss button; gone during a hold and a wind-up; gone while the tutorial shows a step |
| Settings | the two toggles slide; the slider handle pops |
| Reduced motion on, then any of the above | everything appears in place: nothing bounces, flies or pulses |

## Not done / decisions needed
- **Group and invite cards stay 112 tall** (spec 92): the sticker row, a 44 px button and the message well do not fit 92 at 304 wide at the text floor. Not changed.
- **`mult` icon regenerated with "x2" (F13, UF-1's)**: not done (a Higgsfield image and an upload; no credits spent this task). The Upgrades "Strength Multiplier" row still shows the old `mult` icon.
- **Rewards daily claim moment, group / invite THANKS card**: already built by RU-1; untouched.
- The boss-defeated card is Feel's (no change, as spec); the reveal comes 1.4 s after it for the first Rare-or-higher boss of each tier per session.
- Sounds: the primitives emit the Kit's kinds; `rebirth` is the one new kind this pass emits (`ScreenFun.rebirthMoment`).

## UNVERIFIED (everything; read these first on the first run)
1. TextFit at 640 x 300 on the Upgrades rows (title wraps beside the tag, NOW -> NEXT 26 px, pips, 132 px button), Pets cards (desc well narrower: the card's right column is 150 px at that size), Rebirth headline (three texts at 34 / 18 px in one plate), BagHero (three columns), the boost chip under the plate (26 px tall hang; it touches the first tile row's top).
2. `Kit.nowNext.set(..., true)` slides a ghost label inside the row; the row is a clean well, so the ghost may draw under the block's ZIndex.
3. The corner icon hangs 16 px above the panel; on the smallest phone that is over Roblox's top bar zone (the panel is centred in the band under it, so check the 640 x 300 capture).
4. Pets `Backing` tilt and the hover pop use `MouseEnter` on the plain holder frame; on touch it never fires (intended).
5. The Huss ring's z-order: it is built with the wind-up ring at ZIndex 1, under the bar and the button; the first look decides whether 6 px of gap reads as a ring or a glow.
6. `Counters` now requires `Net` and `BoostRead` (leaf modules); the `Boosts.State` listener is registered once at the first HUD build.
7. Published-only: purchase cards (`Shop.Grant` with a real purchase), the group / invite THANKS card, and the real `Boosts.State` timing belong on the two-device list.
