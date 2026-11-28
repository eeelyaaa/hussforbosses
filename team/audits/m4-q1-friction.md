# M4-Q1 Friction walk-through: the first 15 minutes on a phone

Game-designer, 2026-11-28 (opus). Quality pass 2 (`vault/playbooks/quality-bar.md`), flow half. **Read-only, on paper:**
the client path a new phone player takes, read in code (`Main.client.lua`, `Controllers/` Arrow, Hold, Fight, Base, Carry,
BossVisuals; `Ui/` HussButton, HussBar, FightOverlay, Hud, Upgrades, Pets, BagPanel, Toasts, EventBanner; `Skins/brickbrawl/Names.lua`)
against `Config/` values. No Studio, no code edits. Times are estimates from Config and the walk/carry speeds, not
measurements; the scripted E2E (`verification/m4-integration.md` section 5) proves the path works, not how long a person takes.
The gui-designer half of M4-Q1 (device sizes, safe areas, gamepad) is not in this file.

Sources compared: `pack/brief.md` "The first session, minute by minute" (the spec), the manager's F1 to F11
(`decisions.md`, 2026-11-27/28), `requirements/m3-feedback-design.md`, `requirements/m2-first-session-funnel.md`,
`docs/controls.md`, captures `verification/m3-w5-look/`, `m3-w6-look/`, and the three scout notes of 2026-11-26.

**Before anything else: the manager's Studio account owns every pass** (`build-state.md`, TEAM CALL M3-FC-1-7): 2x Power,
2x Cash, Rocket Duck (run 30, carry 30), Auto Punch, Perfect Auto Punch, Extra Spots. Three pets follow them. Their first
session runs about twice as fast as a new player's and they will never see a non-payer's Pets screen. See "Watch for", item 1.

---

## 1. Timeline (a new player, no passes, phone; tapper and holder where they differ)

| Time | What the player sees | What they must figure out | Risk |
|---|---|---|---|
| 0:00 | Spawns on their plot facing the bag. Yellow arrow bouncing over the bag pad 5 studs ahead. Left: Power 0, $0, six tiles (Shop, Upgrades, Pets, Rebirth, Settings, Bag). Thumbstick, jump. No Huss button yet (it shows only on the pad). | Walk onto the pad. | none |
| 0:03 | On the pad: the red HUSS! button appears bottom right, a vertical bar beside it with a yellow band near the top, and a small ring-and-dot glyph pulsing on the button. | That the button is **pressed, held, and let go on the yellow band**. Nothing in words; the glyph is abstract; the bar has no fill until a press lasts 0.1 s. | **high** |
| 0:03 to 0:25 (tapper) | Each tap: one punch, a small star, "+1" pop. The button dims for 0.83 s after each tap; a tap pressed and lifted inside the dim does nothing, with no sign it was eaten (`Hold.finish`, `d < 0` -> cancelled `busy`). About 25 Power after 25 taps, 21 to 25 s. | Why every other tap does nothing. Whether holding does anything. | medium |
| 0:03 to 0:12 (holder) | A press over 0.1 s shows the white fill rising; let go on yellow (0.97 to 1.13 s at Power under 25) = PERFECT floats, three pips, "+8". 25 Power after 4 Perfects. Let go early (0.18 to 0.85 s) = one punch, the mark shows where it stopped. | That the yellow band is the target (the landed mark teaches it if they look at the bar). | low |
| ~0:25 | `ReachedFirstBossPower`: the arrow leaves the bag for the zone 1 anchor (Chomp Frog), 150 to 270 studs away **behind the 40-stud hub front wall**. Through walls only a white outline shows (`Highlight` AlwaysOnTop, fill off); the head is a 2.8-stud cube, a few pixels at that range. The Huss button disappears (off the pad). | Where to go. The pack's cue ("the number over Chomp Frog's pad, in sight from every bag pad, over the hub's low front wall") was lost when the walls went to 40 (M3-WL-2). What remains: the grey footpaths to the track and the lane chevrons. | **high** |
| 0:30 to 0:42 | Hub to gate 121 to 158 studs (5 to 6.6 s), the throat with the Rolling Log (crosses in 3 s, waits 1 s), then the room: 5 roamers with tags (rarity word, name, Power in the difficulty colour), the arrow over the anchor. | Which boss is theirs. Green Power = beatable; a yellow "40" Bop Bunny next to it also offers FIGHT. | medium |
| ~0:42 | Within the boss's half-extent + 6 studs the button returns reading FIGHT. Tier 1 bosses walk 5 studs/s and pause 1.5 to 3.5 s; FIGHT goes away when it walks out of range (one automatic retry on a `ring` refusal). | Catch a moving boss and press while in range. | medium |
| fight | Camera swings to a side framing (eases for 1.2 s). Plate: name, tier chip, FAIR, health 250, three hearts, RUN. The button is HUSS! with the bar again. A slot with no press costs a heart: client shows the miss at the bar's end (1.37 s), server at bar end + 0.5 s. Tapper: 10 taps of 25, about 9 s, no heart cost in the fair band. Holder: 2 Perfects, about 3.5 s. | Press soon after the camera moves. A hesitant first fight can lose two hearts before the first press. | medium |
| loss path | Out of hearts: the boss gloats, the player is knocked back, the plate vanishes. No words. That boss refuses this player for 5 s, silently (Fight refusals never reach `Ui/Toasts`). | Why they lost; that Power (bag) is the answer. | medium |
| ~0:50 | Win: the frog shrinks onto the head. Arrow moves to spot 1 at home, out of sight until the hub. Carry 18 studs/s. Inside the base a green SELL tile appears. | The way home (the way they came). Not to tap SELL (a confirm protects it). | medium |
| log on the way back | A hit drops the frog and pushes back 6 studs; walk into it within 5 s or it is gone (`Carry.GRAB_S`). | Go back for it while the log is still moving. | low to medium |
| ~1:05 | Empty spots glow; PLACE on the prompt. The boss thumps down, cash starts on its pad. Arrow to cash pad 1. **First moment of joy.** | none | low |
| ~1:15 | Walks over the pad, collects about $10 (`FirstCashCollected`). Arrow moves to the boss on spot 1. | | |
| 1:15 to 1:40 | BOSS prompt opens the panel: UPGRADE $30, grey (wallet $10). The arrow stays on the boss. New cash piles up on the **pad**, not in the wallet. | That they must walk back onto the pad, wait, collect again. The brief says the arrow sits on the boss "when the upgrade is affordable"; the code moves it there at once (`Arrow.stepFor` reads flags only). | **high** |
| ~1:45 | Upgrade ($30 -> income $1.25/s). `FirstBossUpgraded`: the arrow is destroyed for good. Starter Pack offer once (the manager owns it: not shown). | | |
| 1:45 to 5:00 | No arrow. A red "!" on UPGRADES once $100 is in the wallet (Speed level 2), about minute 3. The BAG tile and the bag prompt open the old bag panel, which sells the same Strength and Speed and says "The ring closes in 1.05 s." (the ring was retired at M3). | That cash buys upgrades (only the "!" says so). The next goal: Power for Bop Bunny (40) and zone 2 (250). Two screens sell the same two upgrades. | medium |
| 5:00 to 10:00 | Zone 2 at 250 Power: about 52 s of Perfects at Strength 1, about 3.5 min of taps. A tapper stalls here. Visitors appear in zone 1: a zone 2 creature is 3% of rolls (4 rolls a minute), with a red Power number and "from Sand Blocks"; a Legendary or Mythic is about 2% of rolls. | First rarity surprise (about 3 in 4 chance of a visitor and about 1 in 2 of a Legendary over 10 minutes of rolls, if the player is in zone 1 to see it). | low |
| Pets tile | Seven cards. A non-payer: three gold Robux buttons and **four "COMING SOON" plates** (pass id 0, Q12). Every portrait is the pet's name in a box (portrait ids 0, renders exist in `assets-src/renders/`). The manager: three OWNED / FOLLOWING, four COMING SOON. | Reads unfinished. | medium (look) |
| 15:00+ | First Titan no sooner than 15 min after the first player joined, then 1 in 15 a minute: about 29% by minute 20, 50% by minute 25, sure at 40. First Rare Rush 15 to 25 min after the first arrival. | In a 15-minute session **no event happens** unless forced (`HFB_EventStart`). | **high** for the playtest |

Paper totals against the brief's targets: first boss placed about 1:05 for a tapper, 0:55 for a holder (brief 0:52);
first upgrade about 1:45 (brief 1:27, the gap is the cash step above); zone 2 at 5 to 8 minutes (brief 4:40).

---

## 2. Friction points, ranked (worst first)

| # | Friction | Fix | Size | File | Changes the manager's spec? |
|---|---|---|---|---|---|
| 1 | After 25 Power the arrow goes behind a 40-stud wall, 150 to 270 studs off, outline only. A first-timer stands on the bag with no target. Same on the way home (spot 1 out of sight from zone 1). | **Beacon column** on the arrow for the `boss` and `home` steps: one thin hard-edged block (about 1.2 x 48 studs, arrow yellow, SmoothPlastic or Neon, no glow) standing up from the arrow, so its top clears the 40 and 32-stud walls. Sized in studs, so it shrinks with distance (the manager's label rule holds). Numbers in `Config.Funnel.ARROW.COLUMN`. | S | `Controllers/Arrow.lua`, `Config/Funnel.lua` | No: restores the pack's "in sight from every bag pad" cue that the tall walls removed. |
| 2 | Arrow points at the boss to upgrade while the wallet can't pay; cash sits on the pad. | `Arrow.stepFor`: stay on `cash` (cash pad 1) until the wallet holds the first boss's upgrade cost (`Config.Upgrades.COST(INCOME[creature], 1)`, $30 for Chomp Frog; read `p.cash` from the Profile.Changed the Arrow already listens to). | S | `Controllers/Arrow.lua` | No: it is the brief's own wording ("when the upgrade is affordable"). |
| 3 | Hold-and-release is taught by an abstract glyph only; a tapper never sees the fill and never learns the yellow band. | While the hold hint is on (no two or three yet this session), every one-huss release **pulses the yellow perfect band twice** (scale or flash of `S.perfect` in HussBar), so the eye goes to the target. If the playtest still shows tapping, step up to #11 (ghost fill). | S | `Ui/HussBar.lua` (`holdEnd`), `Ui/HussButton.lua` (pass the hint) | No (visual cue, no words). |
| 4 | Taps inside the 0.83 s dim are eaten with no answer: reads as a broken button. | A refused press during the dim gives a tiny shake of the button face (`Kit.shake(S.face, 3, 1)`, as `missed()` does at 6/2). Hold already knows the case (`counts.busy`, `cancelled busy`). | S | `Controllers/Hold.lua` (`finish`, the `d < 0` branch: `callView("missed")` or a new `refused`), `Ui/HussButton.lua` | No. |
| 5 | Fight loss and fight refusals say nothing. | Toast on `Fight.State` loss: "Too strong! Get more Power at your bag." and on refused `cooldown`/`beaten`: the existing "Wait a moment." One listener in Toasts, two skin strings (both skins). | S | `Ui/Toasts.lua`, `Skins/brickbrawl/Names.lua`, `Skins/stub/Names.lua` | No (feedback on a failure; quality-bar Feel list). |
| 6 | Stale words: the bag panel's "The ring closes in {s} s." (ring retired at M3); the rebirth screen and confirm list what resets without the seven new upgrades (design 3.3 asked for "your upgrades"). | `ui.bag.speedBody` -> "The hold bar fills in {s} s."; `ui.rebirth.resetsBody` and `confirmText`: "Punch Strength, Speed and every upgrade". Both skins. | S | `Skins/brickbrawl/Names.lua`, `Skins/stub/Names.lua` | No. |
| 7 | The bag's Power pop shows Strength x grade only; with 2x Power, the Strength Multiplier or a rebirth it shows half or less of what is added. The manager owns 2x Power, so every pop they see is wrong. | Multiply the pop by `BoostRead.get("power")` and `Config.Rebirth.POWER_MULT(rebirths)` (rebirths from Profile.Changed). | S | `Main.client.lua` (the `BurstClock.onBeat` pop) | No. |
| 8 | Pets screen has no pictures (names in boxes); 6 approved icons also unuploaded (`m4-integration.md` G10). | Upload the 7 pet portraits (`assets-src/renders/pet_<id>.png`) and the 6 icons under the group, paste the ids. Main session (computer use). | S | `Skins/brickbrawl/Icons.lua`, `assets.md` | No (approved upload route). |
| 9 | First fight: the camera swings for 1.2 s and a slot with no press costs a heart; a hesitant player can lose two hearts before acting. | First-slot grace: the first slot of a fight waits `FIRST_SLOT_GRACE_S` (1.5 s) longer before a stall counts, both sides. | M | `Systems/Punch` or `Systems/Fight` (stall), `Controllers/Hold.lua` (client miss), `Config/Fight.lua` | No (a timing tune of the team's own rule), but server authority: opus scripter. |
| 10 | A moving tier 1 boss walks out of FIGHT range while a phone player lines up. | The anchor (only) stops while a player who has not beaten it stands within its fight range + 4 studs, as a fought roamer already does. | M | `Systems/Roam` | Touches F5 ("walk around their region") lightly: the anchor still roams. Team call, logged. |
| 11 | If #3 is not enough: tappers. | Ghost fill: while the hint is on and the player is idle on the pad for 3 s, a faint fill rises to the yellow band and flashes, every 4 s. | M | `Ui/HussBar.lua` | No. |
| 12 | Two screens sell Strength and Speed (BAG panel and UPGRADES); six tiles from second one. | The bag sign and BAG tile open the Upgrades panel; Auto Punch toggles move into it; the BAG tile goes. Design 3.2 already says "the bag panel becomes the Upgrades panel". | M | `Ui/BagPanel.lua`, `Ui/Upgrades.lua`, `Controllers/Base.lua` (`openBag`) | No (finishes an existing TEAM CALL, M3-FB-3). |
| 13 | The pack's "trail of arrows on the lane pointing home" was never built; lane chevrons point away from the bases only. | Floor chevrons pointing home on the return side of the lane, shown while carrying. Scout notes: floor arrow trails in 2 of the 3 reference games (Steal An Egg, Throw Food; `unverified`, one look each). | M | builder `studio/BuildZones.lua` + a client toggle | No: it is in the pack (Markers row, first-session table 0:35). Owed spec. |
| 14 | No event in a 15-minute session; the manager can't judge F10 by playing. | Question, not a fix (section 4). | - | `Config/Events.lua` | **Yes** (F10 cadence): question. |
| 15 | Four "COMING SOON" pets. | Manager's prices (Q12), then create the passes. | - | dashboard, `Config/ShopIds.lua` | Manager-only. |
| 16 | A tap in the Hard band costs a heart; at Power 25 to 28, Bop Bunny (40) is Hard and also shows FIGHT. A tapper loses in three taps. | Q1 is still provisional: `ONE_HUSS_HEART_FROM` "hard" -> "veryHard". | S (one value) | `Config/Fight.lua` | **Yes** (Q1 is the manager's): question. |
| 17 | The "!" on Upgrades is Huss red (reads as an alert); the design and `Hud.badge` comment say green for "you can afford". | Pass `C.cashGreen` as the fill. | S | `Ui/Upgrades.lua` line 215 | No; Look owner (art-director) to confirm. |
| 18 | All 83 M4 sound keys are id 0: new events, UI and feel sounds are silent. Not friction, but the manager judges "more feedback" (F11). | Upload the picked takes (audio track). | M | `Skins/brickbrawl/Sounds.lua` | No (approved "YES to everything"). |

---

## 3. Fix before the playtest (S only, 8)

1. **Arrow beacon column** for the `boss` and `home` steps (`Controllers/Arrow.lua`, `Config/Funnel.lua`). Scripter, sonnet.
2. **Arrow waits for $30**: stay on the cash pad until the first boss upgrade is affordable (`Controllers/Arrow.lua`). Same task as 1.
3. **Pulse the perfect band** on a one-huss release while the hold hint is on (`Ui/HussBar.lua`, `Ui/HussButton.lua`). Gui-designer or scripter, sonnet.
4. **Eaten tap answers**: a small shake when a press is swallowed by the dim (`Controllers/Hold.lua`, `Ui/HussButton.lua`). Same task as 3.
5. **Loss and refusal toasts** (`Ui/Toasts.lua`, two strings in both skins). Sonnet.
6. **Stale strings**: bag panel ring line, rebirth resets lines (both skins' `Names.lua`). Sonnet.
7. **Bag Power pop counts boosts and rebirths** (`Main.client.lua`). Sonnet.
8. **Upload the 7 pet portraits and 6 icons** (main session; ids into `Icons.lua`, `assets.md`).

Each is reversible in one edit. After them: `check_skin`, `check_labels`, the FirstSession and ScreensC checks, then one look on the phone emulator at the arrow from the bag pad after 25 Power (the column must clear the wall).

## 4. For the manager's review

- **Events in the first session (F10, your call).** Today the first Titan cannot come before minute 15 and comes by minute 25 only half the time; the first Rare Rush comes at 15 to 25 minutes. Proposal: the first Rare Rush of a server at 10 +/- 3 minutes, then every 20 +/- 5 as now; the Titan unchanged (ultra rare is the point). For this playtest you can force either with `HFB_EventStart`.
- **Q1: does a tap in a Hard fight cost a heart?** Default "yes" (from Hard). Proposal "from Very hard", so a new player who walks up to the yellow 40 instead of the green 25 is not knocked out in three taps.
- **Q12 pet prices**: four COMING SOON cards until then.
- **M fixes 9 to 13** above (first-slot grace, the anchor waits, ghost fill if needed, one upgrades screen, the home trail the pack lists): scheduled after your playtest unless you want them first.
- **Six tiles from the first second** (Rebirth and Pets at spawn): the quality bar warns about "a menu with a game hiding behind it". Option: show Rebirth from 1M Power and Pets after the first boss placed. Your call: it changes what the HUD shows.

## 5. Five things to watch for while playing

1. **You play as a payer.** Your account owns 2x Power, 2x Cash, Rocket Duck and the rest, so Power and cash come twice as fast and you run at 30. Ask us to set `HFB_PassOwned` off for every pass for one session (or use a second account) to feel the real first 15 minutes.
2. **The first ten presses on the bag:** did you tap or hold? How many seconds to your first PERFECT? Did the pulsing glyph or the yellow band mean anything before then?
3. **At 25 Power:** did you know where to go when the arrow left the bag? Seconds from the bag pad to the zone 1 gate.
4. **The first fight:** hearts lost before your first press landed? Did the boss walk out of reach while you lined up?
5. **Minutes 2 to 10:** after the arrow was gone, did you always know the next thing to do? When did you first notice the "!" on Upgrades, and did you know cash buys upgrades?

## 6. Numbers to tune first

| Config | Now | Proposed | Why |
|---|---|---|---|
| `Funnel.ARROW.COLUMN` (new) | none | width 1.2, height 48 studs, `boss` and `home` steps only | fix 1; clears the 40-stud wall |
| `Carry.GRAB_S` | 5 s | 8 s | the first boss dropped at the log is often still under the log at 5 s (log waits 1 s, crosses 3 s) |
| `Zones.ROAM.SPEED[1]`, `[2]` | 5 studs/s | 4 | a phone player lining up a moving Common; still visibly walking (F2, F5) |
| `Zones.ROAM.PAUSE[1]`, `[2]` | 1.5 to 3.5 s | 2.5 to 4.5 s | same |
| `Fight.FIRST_SLOT_GRACE_S` (new) | 0 | 1.5 s | fix 9; the camera settle is 1.2 s |
| `Fight.ONE_HUSS_HEART_FROM` | "hard" | "veryHard" | Q1, the manager's |
| `Events.RUSH` first start (new `FIRST_S`) | 20 +/- 5 min after the first arrival | 10 +/- 3 min, then 20 +/- 5 | the manager's (F10) |
| `Punch.ZONE.W3_MAX_MS` | 80 ms (perfect 0.97 to 1.13 s at Speed 1) | keep; measure the median release offset in the playtest and set `RELEASE_BIAS_MS` from it | numbers section 8 already plans this |

What only the playtest settles: whether tapping players find the hold at all, how long the walk to zone 1 feels with the
tall walls, whether minutes 2 to 10 have a goal without the arrow, and whether the payer's pace hides a slow free pace.

Patterns applied: `vault/patterns/first-session-funnel-with-visual-cues.md` (docs), `end-the-first-session-wanting-more.md`
(docs), quality-bar first-time walk-through. Offered, not applied: floor trails (scout notes 2026-11-26, Steal An Egg and
Throw Food: `unverified`, one look each); `one-instruction-at-a-time-in-a-fixed-strip.md` (`unverified`) for the hold, not
offered as a fix because the pack says no tutorial text.

---

## Fixes applied (scripter-friction, 2026-11-28, sonnet)

S fixes 1 to 7 built as specified; fix 8 (uploads) is the main session's. Code only; checks below are written, run status in `decisions.md` / the report.

| # | Done | Files |
|---|---|---|
| 1 | Beacon column (1.2 x 48 studs, arrow yellow, SmoothPlastic, no glow) on the arrow for `boss` and `home` only; parented in/out of the arrow model per step. Top = lift + 4.8 + 48, over the 40-stud walls. `Config.Funnel.ARROW.COLUMN` | `Controllers/Arrow.lua`, `Config/Funnel.lua` |
| 2 | `Arrow.stepFor(flags, carrying, cash)`: after the first cash collected the arrow stays on `cash` until the wallet holds `Config.Upgrades.COST(Config.Zones.INCOME[Funnel.FIRST_BOSS], 1)` ($30); unknown wallet does not wait. Cash read from Profile.Changed | `Controllers/Arrow.lua`, `Config/Funnel.lua` (`FIRST_BOSS = "z1_t1"`) |
| 3 | `HussBar.pulsePerfect()` flashes the perfect band white and back twice (colour only); called from `holdEnd` (taps included) while the hold hint is on; `HussButton.holdEnd` passes `S.hint` | `Ui/HussBar.lua`, `Ui/HussButton.lua` |
| 4 | `Hold.finish` `d < 0` branch calls `view.refused()` -> `Kit.shake(S.face, 3, 1)`. Feel has no tap-refusal event (its shake is for failed Results), so no Feel call | `Controllers/Hold.lua`, `Ui/HussButton.lua` |
| 5 | Toasts listens to `Fight.State`: `loss` with no reason -> `ui.toasts.fightLost` ("Too strong! Get more Power at your bag."); death/leave say nothing; `refused` with `cooldown`, `closed` (the roamer's cooldown) or `beaten` -> "Wait a moment." (`reasons.cooldown`). Both skins | `Ui/Toasts.lua`, `Skins/brickbrawl/Names.lua`, `Skins/stub/Names.lua` |
| 6 | `bag.speedBody` -> "The hold bar fills in {s} s."; `rebirth.resetsBody` and `confirmText` -> "Punch Strength, Speed and every upgrade" (stub keeps its key echoes) | `Skins/brickbrawl/Names.lua` |
| 7 | Bag pop x `BoostRead.get("power")` x `Config.Rebirth.POWER_MULT(rebirths)` (rebirths from Profile.Changed); same product as `Systems/Bag.mult` | `Main.client.lua` |

Check rows: `studio/checks/HudViews.lua` (pure arrow steps, column config, toast and words, band pulse on/off and restore, refused shake), `FirstSession.lua` (6c, 9b, 11b column; 13a stays on cash $1 short, 13 moves at the price), `ClientPunch.client.lua` (A2 swallowed tap -> refused; A3 pop doubles with a local 2x boost and equals Strength x grade x rebirth mult). Repo scans: check_guard, check_skin, check_labels, check_streaming all clean.
Still for the main session: the phone-emulator look at the column from the bag pad after 25 Power.

Verified in Studio (scripter-friction, 2026-11-28, edit-mode sync then play): HudViews 287 passed 0 failed; FirstSession phase a, 25 PASS 0 FAIL (6c, 9b, 11b, 13a, 13 included); ClientPunch bag1 17 PASS 0 FAIL (A2 swallowed tap -> refused, A3 pop x2 with the boost). Not covered (no check can see it): the Fight.State toasts on a real lost/refused fight (strings and wiring only), how the column looks from the bag pad on a phone emulator (main session look), whether the band pulse reads. Two bugs found and fixed during the run: `FIRST_BOSS` read from the wrong table; the 13a row used the level 2 price. The gate's TmpChecks were reinstalled by `Gate install` (this run); the M4 gate's cleanup removes them.
