# M5 Friction walk-through: the first 20 minutes on a phone (quality pass 2, flow half)

Game-designer, 2026-11-29 (opus). Board row M5-FR-1 (the row names `m5-fr1-friction.md`; the orchestrator asked for this
name). **Read-only, on paper:** committed base 651f35c, the client path a new phone player takes, read in code
(`Controllers/` Tutorial, Arrow, Hold, Fight, BossVisuals; `Ui/` Tutorial, HussButton, HussBar, FightOverlay, ZoneCard,
Rewards, Upgrades, Pets, Alerts, EventBanner, Toasts, StarterOffer, Shop; `Systems/` Tutorial, Shop, StarterPack, Fight;
`Skins/brickbrawl/Names.lua`) against `Config/` values. No Studio, no code edits. Times come from the measured runs
(`verification/m5-g3-gate.md` section 4, `m5-tutorial-live.md` section 5, `m5-w1-fixes.md`), the design arithmetic
(`m5-design.md`, `m5-economy.md`) and Config; nothing new was measured here. The device half (sizes, touch, gamepad) is
M5-FR-2, not this file.

Spec compared: the manager's G1-G16 and P1-P6 (`decisions.md`, 2026-11-28), `requirements/m5-design.md` sections 1-8,
`m5-economy.md`, the orchestrator's looks `verification/m5-w1-look/`, `m5-w2-look/`, `m5-w3-look/`.

**Work in flight while this was written.** `git status` shows TUT-FIX-2 (scripter-tutfix2) editing Controllers/Tutorial,
Controllers/Shop, Systems/Shop, Ui/Hud, Ui/ZoneCard, Ui/Rewards, Ui/Offline, Ui/EventBanner, Ui/StarterOffer, Ui/Shop. It
fixes the W3 look's three FAILs at the root: `Systems/Shop` sent a "GOT IT! ... OWNED" grant for every owned pass on every
join (`Passes.onChanged` ignored `fresh`; that card was the "opaque hole", see lessons LK-1), and every screen that opens by
itself now waits for the tutorial's end in one queue, shown one at a time. Rows below that depend on it say so.

**The manager plays as a payer and as a returning player.** Their save is tutorial-done (pre-M5) and owns every pass; they
will not see the tutorial or a non-payer's pace unless a session is started fresh. See "Watch for", item 1.

---

## 1. Timeline (new player, no passes, phone)

| Time | What the player sees | What they must figure out | Risk |
|---|---|---|---|
| 0:00-0:02 | Spawn on the plot facing the bag. HUD: Power 0, $0, six tiles (Shop, Upgrades, Pets, Rebirth, Settings, Rewards). The tutorial's State arrives about 2.2 s after the join (the client asks for it, TUT-FIX). At 651f35c a payer also got "GOT IT!" cards here (fixed in flight). | Nothing yet. | low (none once TUT-FIX-2 lands) |
| 0:02 T1 | 60% dim, a hole on the bag pad, yellow bouncing arrow, voxel arrow + beacon, plate "WALK TO YOUR PUNCHING BAG", progress strip. | Walk 5 studs. | none |
| 0:05 T2 | Hole on the HUSS! button: "TAP HUSS!". | Tap. | none |
| 0:08 T3 | Holes on button + hold bar, ghost fill to the yellow band: "HOLD... LET GO ON THE YELLOW!" | Hold and let go on yellow. A tapper gets the ghost every 3 taps; done after 8 releases anyway ("Nice! Keep practising"). Walking off the pad hides the button: the hole sits on nothing and the line still says TAP/HOLD. | low (off the pad: medium) |
| 0:13 T4 | Vignette, chip "POWER 8 / 10", line "GET 10 POWER". No arrow (by design). | Press until 10. **Then the goal is met but the line stays "GET 10 POWER" with the chip at 12 / 10, up to 6 s for a player who stands still** (`POWER_GOAL_WALK_CAP_S`), with nothing saying where to go. | medium |
| 0:19 T5 | "GO BEAT THE BAG BRUTE!", voxel arrow + beacon over the Brute (zone 1, along 50, left of the lane), Skip appears. Hub to the Brute about 8-10 s at walk 24, through the log throat (a walker gets a 2-stud push only). Zone 1 first-time card at the gate: at 651f35c it shares the top slot with the plate; in flight it is held until the tutorial ends. | Follow the arrow; press FIGHT in range (the Brute notices and holds 4 s, walks at 3). | low |
| 0:23 T6 | Fight camera, hearts, no line until the first wind-up (OPEN_LEAD 1.0 s). Then 40% dim, red, 2.0 s wind-up: "IT'S ATTACKING! LET GO TO COUNTER!". Non-counter hits cannot take the Brute under 10% (M5-G3-b). Missed: "LET GO WHILE IT'S RED!". | **That a tap counts as "let go".** A player who is not holding reads "LET GO" and has nothing to let go of. The scripted probe missed its first counter in both G3 runs. | **high** |
| T6 loss | 3 strikes (about 10-14 s of missing) = loss: knockback, the Brute refuses 5 s ("Wait a moment."), toast "Too strong! Get more Power at your bag.", tutorial back to T4 with "GET MORE POWER, THEN TRY AGAIN". | **Both messages are wrong for this loss**: the player has the Power (goal 10, they have it); they lost by not countering. T4 then passes on its own after 1.5 s + a walk and they go back without the real lesson. | **high** |
| 0:31 T7-T8 | Win: no line, the defeat. "CARRY IT HOME!", arrow + beacon over spot 1; near the log "WATCH THE ROLLING LOG! GO WHEN IT PASSES". Carry 18, home about 14 s. | Time the log. A hit drops the boss: "PICK IT UP AGAIN!" with the arrow on it, 5 s to grab (`Carry.GRAB_S`). If it is lost: back to T5 after 2 s, and for up to 10 s (the Brute's `ANCHOR_BACK_S`) the T5 target is the Chomp Frog (Power 25, `TARGET_ROAMERS` fallback). | medium |
| 0:58 T9-T10 | "PUT IT ON A SPOT" (glow), PLACE; the pad holds $25 welcome; "WALK OVER YOUR CASH". | | none |
| 1:00 T11 | Dim 60%, hole on the placed Brute, "UPGRADE YOUR BOSS: IT EARNS MORE"; open its panel (BOSS prompt), hole on UPGRADE ($15, wallet about $26). | Find the BOSS prompt under the dim (not checked on screen: the live run sent the panel payload). | low (UNVERIFIED) |
| 1:07 T12 | Hole on the Upgrades tile, then the Strength row: "SPEND CASH ON UPGRADES HERE" / "STRENGTH = MORE POWER EVERY HUSS". Strength 2 is $150; the wallet holds about $11: the row it points at is grey. | That it is a "later" buy. | low |
| 1:18 T13 | Pets tile 2.5 s "PETS GIVE YOU BONUSES", Rebirth tile 2.5 s "REBIRTH AT 10M POWER FOR 2X POWER". | | none |
| 1:24 T14 | Reward card "TUTORIAL DONE!" $100 + 2x Power 10 min, CLAIM; then Rewards opens with day 1 ready (5 min of income, at least $100). Scripted T1 -> done: 84.6 s; a person who reads: about 1:40 to 2:30. | CLAIM twice. | none |
| ~1:45 | **Pop-ups after the tutorial (in flight):** Rewards (opened by T14) -> when it closes, the held queue one at a time: the zone 1 "NEW ZONE!" card (now at home, out of context), the Starter Pack offer (held since T11's upgrade). At 651f35c: Rewards, then the offer. | Close two or three screens before playing. | medium |
| ~2:00 | **Free play. No arrow, no line, no goal on screen.** Upgrades "!" lit (Speed 2 $100 and Strength 2 $150 are affordable with about $211), Shop "!" lit (the Starter Pack, for a non-payer, every session until opened). 2x Power boost chip, 10 min. Power about 12-15. | **What next?** Nothing names "25 Power" or "Chomp Frog". The roamer tags show Power in difficulty colours (green/yellow/red), the only hint. | **high** |
| 2-4 min | Walk to zone 1 and challenge the Frog at about Power 13: r 1.9 = veryHard, **wind-up 0.85 s** (the tutorial's was 2.0), perfect zone x0.6, health 250, 3 hearts. A middling player needs about 13 s and faces about 4 strikes: a likely loss, toast "Too strong! Get more Power at your bag." (right this time). A loss costs a knockback and 5 s. At the bag first: 2x boost, a perfect = 16 Power, the Frog is green after 2-3 releases. | That the bag comes first; that the real wind-up is much shorter than the tutorial's. | **medium-high** |
| 3-6 min | Zone 1 loop: Frog $1/s, Bop Bunny 40, carry 14 s home; Strength 2 then Speed 2. The Brute on spot 1 earns $0.50-0.65/s (the weakest boss in the game is the first one owned). | | low |
| 5-10 min | Zone 2 at 250 Power (model, greedy: 1:14; a real player about 4-6 min). Walk 19 s out, carry about 25 s back past 2 hazards. 2x Power ends about 11:40. First upgrades screen visit with 9 rows, 7 grey. | | low |
| 10-20 min | Zone 3 at 2,500 Power (model 6-8 min greedy, real about 10-15): **27 s out at walk 24, 36 s carrying back past 3 hazards** (log, zone 2, zone 3); a hit drops the boss (5 s to grab). Rooms hold 3 bosses in 170 x 92 studs. Run Speed 2 is $300 (+1.5 studs/s). | Is the walk worth it (zone 3 Common $85/s vs zone 2 $10/s: yes, but nothing says so). | medium (playtest) |
| 15-20 min | First Rare Rush 15-25 min after the server's first arrival; first Titan no sooner than 15 min, then 1 in 15 a minute (about 29% by minute 20). **A 15-minute session usually sees no event** (M4-Q1 item 14, still unanswered and not in `manager-todo.md`). Rebirth bar at about 0.1% (10M). | | **high for the playtest** |
| any | Pets tile (non-payer): 3 cards with Robux prices (portraits now drawn), **4 "COMING SOON"** (Q12, pet prices). | | medium (look) |

Paper totals against the brief: first boss placed about 0:58 scripted (brief 0:52), first boss upgrade about 1:00 (brief
1:27), tutorial done 1:25 scripted / about 2:00 for a reader (design target under 2:30). Zone 2 at 4-6 min (brief 4:40).

---

## 2. M4-Q1 fixes: are they in? (base 651f35c)

| M4-Q1 # | Fix | Status |
|---|---|---|
| 1 | Beacon column on the arrow | IN: `Arrow.aim{column = true}` on every tutorial world step (`Controllers/Tutorial.aimWorld`) |
| 2 | Arrow waits for the first upgrade's price | SUPERSEDED: T11 is server-driven and the Brute's upgrade ($15) is affordable from the $25 welcome pad |
| 3 | Perfect band pulses while the hold hint is on | IN: `HussBar.pulsePerfect` (line 319, called at 354); the tutorial's T3 ghost fill adds the M4-Q1 #11 ghost |
| 4 | A swallowed tap shakes the button | IN: `Hold.finish` -> `callView("refused")` (line 368) |
| 5 | Loss and refusal toasts | IN: `Ui/Toasts` 179-187. **But see F2**: in the tutorial the loss toast says the wrong thing |
| 6 | Stale strings | IN: `bag.speedBody` "The hold bar fills in {s} s.", rebirth "every upgrade" |
| 7 | Bag pop x boosts x rebirth | IN: `Main.client.lua` 193 |
| 8 | Pet portraits and icons | IN (G16 uploads, `Ui/Pets` draws them) |
| 9 / 10 / 11 / 12 | First-slot grace / anchor waits / ghost fill / one upgrades screen | DONE by M5: `OPEN_LEAD_S` 1.0 + the tutorial's 2.0 s wind-up; bosses notice and hold 4 s (W1-FIX); T3 ghost; P5 one Upgrades screen |
| 13 | Home chevrons | DROPPED (G2, TEAM CALL M5-PL-5) |
| 14 | Events in a 15-minute session | **OPEN**: Config.Events unchanged (Rush 20 +/- 5 min, Titan >= 15 min); the question never reached `manager-todo.md` |
| 16 | Q1 one-huss heart | RETIRED by the counter (M5-GD-1) |
| 17 | "!" colour | The manager asked for "!" (G9); red by M5-G9-1 |

---

## 3. Friction points, ranked (worst first)

| # | Friction | Fix | Size | File | Changes the manager's spec? |
|---|---|---|---|---|---|
| F1 | **No next goal after the tutorial.** Rewards closes and the player has no arrow, no line and no target; the badges point at menus, not at the loop. The playbook entry "End the first session with goals in sight" (docs) asks for a clear next aim at onboarding's end. | S now: when the after-tutorial queue is empty, one toast "Next: get 25 Power, then beat a Chomp Frog!" (`ui.toasts.nextGoal`, `{power}`, `{boss}` from `Config.Zones.POWER.z1_t1` and the skin name). M later: keep T4's Power chip after the tutorial as a goal chip for the next boss up until the first non-Brute boss is placed. | S (+M option) | `Controllers/Tutorial.lua` (flush end) or `Ui/Toasts.lua`, both skins' `Names.lua` | S: no (feedback that closes G15's loop; TEAM CALL). M chip: adds a HUD element: **for the manager** |
| F2 | **The counter lesson's words.** "LET GO TO COUNTER" means nothing to a player who isn't holding (a tap counts, the line doesn't say so). A tutorial loss vs the Brute says "Get more Power" twice (toast + T4 line) when the Power was enough and the counter was missed. | Lines: `counter` "It's attacking! Tap or let go NOW!"; `counterRetry` "Too slow! Tap while it's red!". On a tutorial loss where the player's Power >= the boss's: a new sub `counterLost` "Tap while it's red to win!" instead of `winLost`, and the toast skips "Too strong" while the tutorial runs. | S | `Skins/brickbrawl/Names.lua` + stub (key echoes), `Systems/Tutorial.lua` (`onFightEnd`, `setStep` sub), `Ui/Toasts.lua` (skip fightLost while `Controllers/Tutorial.active()`) | No (the lines are the team's, M5-GD-9) |
| F3 | **The first real fight after the tutorial is a cliff.** Tutorial wind-up 2.0 s; the Frog at Power 13 is veryHard: 0.85 s, perfect zone x0.6, about 4 strikes in a middling fight. F1's toast sends most players to the bag first (with 2x Power, 2-3 perfects make the Frog green). | First F1. If the playtest shows first-Frog losses: M, a ramp for the first 3 fights after the tutorial (wind-up x1.3, `Config.Fight.ATTACK.NEWCOMER`). | M | `Systems/Fight`, `Config/Fight.lua` | Touches the fight rule (M5-GD-1, the team's): TEAM CALL, after the playtest |
| F4 | T4 holds 6 s with the goal met, "GET 10 POWER" still up, no direction (the walk rule needs a walk toward a gate nothing points at). | `POWER_GOAL_WALK_CAP_S` 6 -> 2 (the 1.5 s minimum stays, so T4 never flashes by). | S (one value) | `Config/Tutorial.lua` | No (team call M5-G3-c's own number) |
| F5 | **Pop-up chain at the tutorial's end** (in flight): CLAIM card -> Rewards -> the held zone 1 "NEW ZONE!" card at home -> the Starter Pack offer. Sequential, not stacked, but three to four screens before the player is let go. | Drop the held zone card instead of replaying it at home (`zonesSeen` is already written at the crossing, so zone 1's first card is simply skipped; or show the compact banner during the tutorial, under the plate). Starter offer timing: question (below). | S (card) | `Ui/ZoneCard.lua` (TUT-FIX-2's new hold branch) | Card: no. Offer timing: **question** (the pack: offer after the first boss upgrade) |
| F6 | **T2/T3 off the pad**: the Huss button hides, the hole has no target, the line says TAP/HOLD with nothing to press. | While T2/T3 and the button is hidden: show `walkToBag` with the bag arrow; back to the step's line when the button shows. | S | `Controllers/Tutorial.lua` (`showStep` n 2/3; `HussButton.instance().Visible`) | No |
| F7 | **Badges always lit.** Upgrades "!" shows whenever any of 9 tracks is affordable and never clears on open (`Config.Alerts.RULES.upgrades.clearOnOpen = false`): after the tutorial it is lit nearly all session. Shop "!" lights for an unbought Starter Pack every session (`SHOP.starterPackUnseen = true`): an offer badge, against Q-M5-8's default ("never to push an offer") and design 6. | `upgrades.clearOnOpen = true`, re-armed when a track or level becomes affordable that wasn't at the last close (Ui/Upgrades passes the affordable set's signature; Alerts drops `acked` when it gains a member). `SHOP.starterPackUnseen = false`. | S | `Config/Alerts.lua`, `Ui/Alerts.lua`, `Ui/Upgrades.lua` (`refreshTail`) | No: restores design section 6 and Q-M5-8's default |
| F8 | A screen the player opens mid-step (a tile tap at T1-T10) opens **under** the 60% dim (HUD DisplayOrder 1, tutorial 3): a dark shop with its close button dimmed; under a hole it reads as "the hole is opaque" (lessons LK-1). | While a modal that is not the step's own target is open: hide the dim and holes (keep the plate), resume on close. The step's own modals (Boss at T11, Upgrades at T12) keep today's behaviour. | S | `Controllers/Tutorial.lua` (`refresh`: `Hud.modalShowing()` vs the stage's target), `Ui/Tutorial.lua` | No |
| F9 | A dropped boss is lost after 5 s; the log waits 1 s and crosses in 3 s, so the boss is often still in its path; a zone 3 carry passes three throats. | `Carry.GRAB_S` 5 -> 8 (M4-Q1's proposal, never applied). | S (one value) | `Config/Carry.lua` | No |
| F10 | T5 after a lost carry: for up to 10 s the target falls back to the Chomp Frog (25) while the Brute is hidden for the winner. | `TARGET_ROAMERS` fallback only when the player's Power >= that boss's Power; otherwise keep the Brute (the arrow waits on its spot, it is back in <= 10 s). | S | `Systems/Tutorial.lua` (`bagTarget`) | No |
| F11 | No event in a 15-20 minute first session (Rush 15-25 min after the first arrival, Titan >= 15 min). | Question (section 5). | - | `Config/Events.lua` | **Yes** (F10 cadence) |
| F12 | Zone 3+ walk: 27 s out, 36 s back carrying, 3 throats, 3 bosses a room. Paper only. | Watch (section 6); levers: Run Speed track first price ($300), `ROLLING` 3. | - | `Config/Training.lua`, `Config/Zones.lua` | Zone size and boss count are the manager's G7 (Q-M5-2) |
| F13 | Pets: 4 of 7 cards "COMING SOON" for everyone. | Q12 prices, then the passes. | - | dashboard, `Config/ShopIds.lua` | Manager-only |
| F14 | Rebirth confirm is a 70-word paragraph (`ui.rebirth.confirmText`); rebirth at 10M is about an hour of greedy play away. Shown early (T13, the Rebirth tile), so the long goal is in sight. | Optional: split the confirm into three short lists (RESETS / KEEP / GET). | S | both `Names.lua`, `Ui/Rebirth.lua` | No |
| F15 | The first boss owned is the weakest in the game (the Brute, $0.50/s); T12 points at a $150 Strength row the wallet can't pay ($11). | None now: the tutorial's $100 and day 1's $100 cover Strength 2 by minute 2. Watch the earn feel. | - | - | - |

Not friction (checked): the tap and the hold are taught by T2/T3; the boss walks off (bosses notice and hold
4 s, W1-FIX); respawn is Roblox's default 5 s and no game system kills a player (only a reset or a fall; a reset while
carrying loses the boss, `Systems/Carry` Died, rare); day 1 is prompted by T14 itself; "four `!` at once" does not
happen for a new player (Rewards clears on claim, Pets only after a purchase, Rebirth at 10M): the problem is two that
never go out (F7).

---

## 4. Fix before the playtest (S only, 8)

1. **Next-aim toast** after the after-tutorial queue empties (F1). `Controllers/Tutorial.lua` or `Ui/Toasts.lua`, both skins. Gui-designer or scripter, sonnet.
2. **Counter words**: `counter`, `counterRetry`, new `counterLost`; no "Too strong" toast during the tutorial (F2). `Names.lua` x2, `Systems/Tutorial.lua`, `Ui/Toasts.lua`. Scripter, sonnet (server sub choice is one line).
3. **T4 cap 6 -> 2 s** (F4). `Config/Tutorial.lua`.
4. **Drop the replayed zone card** after the tutorial (F5, the card half). `Ui/ZoneCard.lua` (TUT-FIX-2's hold branch: drop instead of `afterTutorial`).
5. **T2/T3 off the pad** shows "Walk to your punching bag" + the bag arrow (F6). `Controllers/Tutorial.lua`.
6. **Badges**: Upgrades clears on open and re-arms on something newly affordable; no Shop "!" for the Starter Pack (F7). `Config/Alerts.lua`, `Ui/Alerts.lua`, `Ui/Upgrades.lua`.
7. **A player-opened screen** hides the tutorial dim and holes until it closes (F8). `Controllers/Tutorial.lua`, `Ui/Tutorial.lua`.
8. **`Carry.GRAB_S` 5 -> 8** (F9). `Config/Carry.lua`.

Each is reversible in one edit. 1, 2, 4, 5, 7 touch files TUT-FIX-2 is editing now: one owner, after it lands. After them:
ScreensTutorial, TextFit (new lines at 640 x 300), Tutorial a-h, TutorialLive walk + a new row "T2 off the pad", Alerts and
UiFun rows for the badges, CheckSkin (new keys in both skins). F10 (T5 target) is the ninth S; take it if there is room.

## 5. For the manager

- **Events in the first session (F10 cadence; still open from M4-Q1).** Today a first session of 15-20 minutes usually
  sees no Rare Rush or Titan. Proposal: the first Rare Rush of a server at 10 +/- 3 minutes after the first arrival, then
  every 20 +/- 5 as now; the Titan unchanged. For this playtest you can force one with `HFB_EventStart`.
- **Starter Pack offer after the tutorial.** The pack offers it after the first boss upgrade; that upgrade is now
  tutorial step 11, so it waits and appears right after the Rewards screen, as the second screen the player closes.
  Option: show it at the next boss upgrade after the tutorial instead (one more loop of play first). Default: as built.
- **A goal chip after the tutorial (F1, M).** The S toast says the next aim once. Option: a small chip under Power,
  "Next: Chomp Frog 25", that follows the next boss up until the first zone 1 boss beyond the Brute is placed, then the next
  zone's Common. It is a new HUD element, so it is your call.
- **Q12 pet prices**: four COMING SOON cards until then.
- **If first fights after the tutorial are lost** (F3): a newcomer ramp (first 3 fights' wind-ups x1.3). After the
  playtest, from what you saw.

## 6. Five numbers to tune first

| Config | Now | Proposed | Expected effect |
|---|---|---|---|
| `Tutorial.POWER_GOAL_WALK_CAP_S` | 6 s | 2 s | T4 never stands "met but waiting"; T1 -> T5 up to 4 s shorter; the 1.5 s minimum still shows the goal |
| `Carry.GRAB_S` | 5 s | 8 s | A boss dropped at the log can be grabbed after the log has passed (1 s wait + 3 s crossing); fewer lost bosses on 2-3 throat trips; no economy effect worth counting (a dropped boss is one trip) |
| `Events.RUSH` first start (new `FIRST_S`) | 20 +/- 5 min after the first arrival | 10 +/- 3 min, then 20 +/- 5 | A 15-20 minute first session sees one Rare Rush (the manager's, F10) |
| `Alerts.RULES.upgrades.clearOnOpen` | false (lit while anything is affordable) | true + re-arm on a newly affordable track/level | The "!" means "something new to buy", lit for minutes, not the whole session |
| `Alerts.SHOP.starterPackUnseen` | true | false | No offer badge; the Shop "!" waits for spin tickets / a newly on-sale pet (Q-M5-8 default) |

What only the playtest settles: whether a person counters on the first wind-up; how long a reader takes over T1-T14 (84.6 s
scripted); what a player does after Rewards closes; whether the first Frog fight is lost; whether zone 3's walk feels long or
grand; whether 3 bosses a room feel empty.

## 7. Five things to watch for while playing

1. **Play one session as a new non-payer.** Your save is tutorial-done and owns every pass (2x Power, 2x Cash, Rocket
   Duck run 30, pets). In Studio set `HFB_SaveOff = true` and `HFB_PassOwned` to every pass `=off` before Play, then
   `HFB_TutorialReset = true`: a fresh, unsaved player. Your real save is never touched.
2. **The first wind-up (T6):** did you let go or tap while it was red, the first time? What did you think "LET GO" asked?
3. **After the Rewards screen closed:** what did you do first, and how many seconds until you knew what to do next?
4. **The first fight after the tutorial:** which boss, your Power, won or lost; did the red wind-up feel too fast after
   the tutorial's slow one?
5. **Minutes 10 to 20:** the walk to zone 3 and back (any boss dropped at a hazard?), whether an event happened, and
   whether the Upgrades "!" ever went out.

---

Patterns applied: `vault/patterns/first-session-funnel-with-visual-cues.md` (docs), `end-the-first-session-wanting-more.md`
(docs, F1), `contextual-hud-show-what-matters-now.md` (docs, F7/F8), `menu-tile-badges-new-and-coming-soon.md` (unverified:
its own warning against an always-lit badge, F7), `one-instruction-at-a-time-in-a-fixed-strip.md` (unverified, F2/F6
wording), quality-bar first-time walk-through and "more than one pop-up stacked" (F5). Offered, not applied: none new.


## Fixes applied (W5-FIX-B, gui-designer, 2026-11-29; code written, nothing run: `verification/m5-w5-fix-b.md`)
- [x] #1 next-aim toast (F1): `Controllers/Tutorial.showNextGoal`, `ui.toasts.nextGoal` in both skins; Power from `Config.Zones.POWER[Config.Funnel.FIRST_BOSS]`, boss from the skin; shown once the queue is empty and nothing is open, after a finish or a skip. Rows: ScreensW5 W1, W4.
- [x] #2 counter words (F2): `counter`, `counterRetry`, new `counterLost`, the Huss tag `fightBack.letGo` "Tap or let go!"; a tutorial loss with the Power in hand shows `counterLost` and no "Too strong" toast (`Tutorial.enoughPower`, `Ui/Toasts`). Server half (a `counterLost` sub) not needed: the client picks the line from the Power. Rows: ScreensW5 W1; ScreensFight F1 still reads the skin's tag word.
- [ ] #3 T4 cap 6 -> 2 s, #4 zone card drop, #5 T2/T3 off the pad, #8 GRAB_S 5 -> 8: not mine (config / Controllers by the scripter).
- [x] #6 badges, UI half (F7): `Alerts.members` + Ui/Upgrades reports affordable `track:level` keys; opening Upgrades clears the "!", a newly affordable track or level lights it again (Config.Alerts was set by W5-FIX-A). Rows: ScreensW5 W7.
- [x] #7 a player-opened screen hides the tutorial dim (F8): `Ui/Tutorial.setDimHidden` (dim, vignette, rims, arrow, pointer; the plate stays), driven by `Controllers/Tutorial.refresh` from `Hud.modalShowing()` except the step's own Boss (T11) and Upgrades (T12) screens. Rows: ScreensTutorial W5.

## Verified at the M5 gate (scripter-g5, 2026-11-29; scripted, on screen UNVERIFIED)
- [x] #1 next-goal toast: ScreensW5 W4 (G5 fixed `showNextGoal` reading `Config.Funnel.FIRST_BOSS`; it lives at `Config.Funnel.ARROW.FIRST_BOSS`, so the toast never showed); TutorialLive E row "the next-goal toast shows once after the tutorial".
- [x] #2 counter words + `counterLost`: Tutorial/j 10/0, ScreensW5 W1.
- [x] #3 T4 cap 2 s: Tutorial b/g/h; the live walk's T4 now lasts about 2 s when the goal is met standing still.
- [x] #4 the zone card met during the tutorial is dropped, not replayed (patch P1 applied in G5): TutorialLive Z and E rows.
- [x] #5 T2/T3 off the pad: server sub `walkToBag` (Tutorial/j) + the client bag arrow and hole (patch P2 applied in G5; on screen UNVERIFIED).
- [x] #6 badges: ScreensW5 W7 (clears on open, re-arms on a newly affordable track/level, no Starter Pack Shop "!").
- [x] #7 a player-opened screen hides the dim: ScreensTutorial W5 rows (6070/0).
- [x] #8 `Carry.GRAB_S` 8: Hazards/b 26/0 (the check now waits GRAB_S + 1.5).
- [x] F10 first Rare Rush at 5 min: Events/a (FIRST_S 300), E2EG5 X5 (this server's clockStart scheduled it 300 s after the first arrival; shortened, it starts on its own).
