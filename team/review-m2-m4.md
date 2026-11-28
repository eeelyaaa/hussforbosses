# Huss for Bosses: your review, M2 to M4

Written 2026-11-28 by the producer, from the files in `team/`. Built from the pack you approved on 2026-11-25. Your own
words are the spec; where something here differs from the pack it is in section 5, with the reason.
Game repo: `projects/huss-for-bosses`. Last commit `612b32e` (M3 plus the M4 systems), local only, one ahead of GitHub.

**In one line:** everything you asked for is built and passes the scripted checks, but nobody has played a fight by
hand, heard a sound, or seen a Titan. That is what this review is for.

---

## 1. Start here (5 minutes), then a 15-minute playtest

### How to open it
1. Studio is already open on the place (Huss for Bosses, place 139279056607944). Do not open a second Studio.
2. Press **Play** (F5). The test profile was wiped at the end of the last check run, so you start as a new player
   (Power 0, $0). The place was last saved to Roblox at 06:52 on 2026-11-28; the Studio you have open holds newer
   changes. Save (Ctrl+S) when you finish.
3. Your Studio account really owns three old passes (2x Power, 2x Cash, Fast Carry), so you walk at 30, gain double
   Power, and three pets follow you. To play as a free player, set `HFB_PassOwned` to
   `pass_2x_power=off,pass_2x_cash=off,pass_fast_carry=off`.
4. **How to use a test hook:** Explorer, click `Workspace`, Properties, Attributes, add or edit the attribute with the
   exact name (type String unless it says number), press Enter. The game reads it, acts and (for most) clears it. If
   nothing happens, switch Explorer to the Server view. All hooks are in `team/test-hooks.md`.
5. Phone view: Test tab, Device, pick a phone (874 x 402, then the small one 640 x 300).

### The 15-minute script (in this order)
| Min | Do | What you should see | Hook if you want a shortcut |
|---|---|---|---|
| 0-2 | **Huss on the bag.** Walk to your plot's bag (arrow on the floor). Tap Huss (F, click, or the button): one huss, +1 Power. Then **press and hold**: the vertical bar beside the button fills. Let go in the yellow band = PERFECT, three hussies (+8). A little early or late = two. Far off = one. | Bar fills, PERFECT floats above the button, screen shake, the bag swings. No sound beyond the three huss voices you already know. | `HFB_SetPower` = number |
| 2-3 | **Upgrades screen.** Green Upgrades button (or E at the bag sign). Nine rows: Strength, Speed, run speed, carry speed, focus (wider perfect), hearts, Strength multiplier, Cash Boost, Pad Vault. Buy two. | Rows with price buttons; bought rows change "now -> next". | `HFB_SetCash` = 5000 |
| 3-4 | **Walk to zone 1.** Out the gate at the front wall (arrow). Throat with the rolling log, then the walled room. | Tall studded walls, per-zone floor colour, landmark in a wall bay, roaming bosses each with a rarity tag and Power. Walk time bag to gate about 5 to 7 s. | |
| 4-7 | **FIGHT a roaming boss.** Get Power 25 or more, walk up to the zone 1 Chomp Frog until the ground ring shows and the Huss button reads **FIGHT**. Press it. Release in the zone each slot. **Get hit** on purpose (let one slot pass): a heart is lost. **Win.** | Camera frames the boss and settles in about a second, wind-up, hit shake, heart loss feedback, defeat beat, boss lifts onto your head. | `HFB_SetPower` = 30 |
| 7-8 | **Carry home past the log.** Boss on your head, slower walk. Cross the log's gap. | Log has a warning, a way through exists; no hit if you time it. | |
| 8-9 | **Place and income.** On your plot, press E at a free spot. Wait 40 s. | $40 appears on the pad (Chomp Frog, level 1); collect by standing on the pad. | `HFB_ClockOffset` = 60 (jumps the pad clock) |
| 9-10 | **Pets screen.** White Pets button in the HUD. Seven cards, benefit in big words, price. | Cards show pet **names**, not portraits (portraits are not uploaded). | `HFB_PetForce` = `pet_power,pet_cash,pet_zoom,pet_brawler,pet_guard,pet_focus,pet_vault` (first three follow you, the rest stand at your bag) |
| 10-11 | **Settings.** Gear (or M). Toggle **Screen shake** and **Reduced motion**. | Shake stops when off; reduced motion softens flashes. | `HFB_FeelShow` = `hussThree`, `bossDefeated`, `playerHit`, `lastHeart`; `HFB_FeelOptions` = `shake=off` |
| 11-13 | **Titan and Rare Rush.** | Titan: a 30 s "coming" notice, then the big banner, a gold-white boss with arrival rings and a sky beam, then a small banner with a timer. Beat it, carry it, place it: it keeps a gold tint and pays 5x. Rush: blue plate "RARE RUSH ZONE 1". | Titan: `HFB_EventStart` = `titan,zone=1,creature=z1_t1,now=1` (set `HFB_SetPower` 100 first). Rush: `HFB_EventStart` = `rush,zone=1`. End: `HFB_EventStop` = `all` |
| 13-14 | **Auras and big attacks.** | Tier 5 and 6 bosses glow with cubes; tier 4 and up have attack effects. | `HFB_ForceRoam` = `z1_roam1=z6_t6`, then `HFB_FxShow` = `z6_t6:aura` (also `z6_t6:windup`, `impact`, `lastHeart`, `enrage`, `defeat`); `HFB_FxQuality` 0 to 3 |
| 14-15 | **The boss review line (the six bosses side by side).** Walk to the hub's **front-left corner behind plot 1** (about X 21, Z 228) and **hold E for 1.2 s** at the yellow pad. | You land 45 studs in front of the six bosses (Chomp Frog, Snap Scorpion, Bit Shark, Frost Byte, Ember Drake, Star Golem), each looping its 11 moves; a plate names the move. An R15 and an R6 avatar at the end show the punch clips. The "Back to the game" pad returns you. | |

Also worth one try if time: **rebirth** (`HFB_SetPower` 10000000, then N: the confirm screen lists what resets and
what you keep); **a second phone-size pass** of steps 1, 4 and 9 at 640 x 300; **gamepad** (Test tab, Controller
Emulator): d-pad through the HUD and the Titan banner; **two players** (Test tab, Clients and Servers, 2): player 2
sees your gloves and punches, and your pets.

Creature ids are `z<zone>_t<tier>`: `z1_t1` Chomp Frog, `z2_t2` Snap Scorpion, `z3_t3` Bit Shark, `z4_t4` Frost Byte,
`z5_t5` Ember Drake, `z6_t6` Star Golem. The other 30 are stand-ins (section 3). `HFB_GrantBoss` = `z1_t1` puts a boss
on your head; `z1_t1,variant=titan` a Titan. (Older notes say `chomp_frog`: that id is not used any more.)

### What to listen to (nothing has been heard)
Open `assets-src/audio/m4/candidates/index.html` in your browser. 84 slots, 103 candidates; each slot says which one
the build uses. Hear first: `01 perfect_sting`, `02 hit_medium`, `03 boss_defeat`, `04 titan_arrive`, `05 rush_start`,
`06 pet_equip`, `07 upgrade_buy`, `08 ui_press`, `09 music`. Paste back the picks the page shows. **None of these is in
the game yet:** the sounds are not uploaded, so the game is silent apart from the three huss voices and the old thuds.

### What to look at (pictures the team already took, all desktop size)
- `team/verification/m3-w3-look/hub-gate.jpg`, `hub-from-gate.jpg`: the hub (tall walls, plots, gate towers).
- `team/verification/m3-w4-look/upgrades-screen.jpg`; `m3-w5-look/hud-studs.jpg`, `throat-log.jpg`,
  `zone1-roamers.jpg`; `m3-w6-look/phone-hud.jpg` (the only phone-size capture).
- `team/verification/m2-six-bosses/m2_sheet_vs_picture.png`: the six bosses (top) against your picture (bottom).
- `assets-src/renders/pet_contact_sheet.png`: the seven pets. `assets-src/icons/_new-icons-sheet.png`: the new icons.

---

## 2. What was built against each of your notes

How it was checked: **Studio checks** = a script ran in Studio and printed PASS counts. **Seen** = the orchestrator
looked at a screenshot or play session. **NOT SEEN** = nobody has looked or heard.

### Your notes after M2 (2026-11-26)
| Your words | What exists | Checked how | Where to look |
|---|---|---|---|
| "maybe the other stud texture ... like this grey part I get from my surface converter" | Every built part uses Roblox's own legacy stud surface (what the converter's "Studs" applies), no texture asset. No flicker (M2-04 kept). | Studio: `StudLookCheck` 6/0 (5,613 of 5,639 visible parts). Seen: studs clear on floor, fences and walls in play at desktop size. **NOT SEEN:** side by side with your grey part at 5 / 40 / 100 studs and at graphics levels 1, 5, 10 (gate row G22) | `m3-10-stud-diagnosis.md`; `m3-w3-look/`, `m3-w5-look/` |
| "UI elements look fine" | Screens rebuilt in code on the approved kit with before/after baselines | Studio: `UiKit` 495/0, `ScreensA/B/C` 2167 / 0 fails, HUD, Upgrades, Pets, Event 356/0. Seen: HUD at phone size and Upgrades at desktop. **NOT SEEN:** Pets, Shop, Spin, Settings, Rebirth, Fight overlay, banner at phone size | `m3-w6-look/phone-hud.jpg` |
| "instead of you timing the click, you should time the let go ... tap = one, hold and let go on the bar = three, barely miss = two ... more power harder, rebirths easier" | Release huss: tap one, near two, perfect three; the perfect band narrows with Power (floor 35 ms) and widens 5% a rebirth. Server judges; hold glyph teaches it. Auto Punch releases for two, Perfect Auto Punch for three. | Studio: Huss a-e 30/23/22/17/6, `NoDelay` 10/0, `SyncTest` 60/30/15 fps PASS, end to end 20/0. Exploit review: 0 must-fix, cheat ceiling 1.11x. **NOT SEEN:** the bar and PERFECT float on a phone, by hand (a test client presses, a person has not) | `m3-03-huss-server.md`, `m3-04-huss-client.md`, `m3-05-hold-bar.md`, `audits/m3-06-exploit-review.md` |
| "run /build until M4 then give me everything i need to review ... even the m2 stuff" | This file. The M2 playtest list is folded in (section 3). | n/a | here |

### Your notes during M3 (2026-11-26)
| Your words | What exists | Checked how | Where to look |
|---|---|---|---|
| "take user really long to grab stuff since map is so big. maybe we need to increase walk speed" | Walk 24 (was 16), carry 18, Fast Carry 24; hub cut to 412 x 216 so bag to gate is 5.0 to 6.6 s. Hazards still leave a way through at the faster speed. | Studio: `WalkSpeed`, `Plots8` 20/0 (walk 5.7 to 7.0 s measured), `HazardWay` 32/0 | `requirements/m3-walk-speed.md`, `m3-43-hub-measure.md` |
| "map should be similar style to [Tsunami]" | Principles only: short trips, tall walls, readable zones. Scouted three games. | n/a (principles) | `vault/observations/2026-11-26-*` |
| "I like the tall walls and style" | Hub walls 40 studs, zone walls 32, two-tone checker, grass caps, gate towers, terraces, walled lobby, fenced plots. | Studio: `BuildHub` 21/0, `World` 30/0, z-fighting 0. Seen: hub in edit and play (PASS), zone 1 throat. **NOT SEEN:** zones 2 to 6 walls, floors and landmarks | `m3-w3-look/`, `requirements/m3-world-look.md` |
| "all these UI elements should definitely have the stud UI texture" | Every HUD tile, button, panel, well, chip carries the stud tile; audit enforces no flat surface. | Studio: `UiLook` 346/0, `Kit.studAudit`. Seen: HUD at phone size PASS. **NOT SEEN:** other screens (see above) | `m3-w6-look/phone-hud.jpg`, `m3-ui-look-pass.md` |

### Your feedback of 2026-11-27 (F1 to F10) and 2026-11-28 (F11)
| Your words | What exists | Checked how | Where to look |
|---|---|---|---|
| F1 "creatures should be mixed among their zones ... common can appear in epic" | One roll for all 36 creatures: own zone most likely, lower zones common, higher rare (zone 1 rolls a zone 2 creature 3% of the time). Visitors show their home-zone badge. | Studio: `Zones/a` 8/0, `Roam/a` 19/0. Seen: "Uncommon Bop Bunny" in zone 1 | `m3-feedback-design.md` s1 |
| F2 "walking animation" | Walk cycle for every boss, a pure function of its roam leg. | Studio: `MovesM3` 179/0. **NOT SEEN** walking on screen | `m3-f2-f3-motion.md` |
| F3 "bosses on the pads ... more animation" | Richer idle loops for placed bosses (breathing, glances, a cheer) | Studio: `MovesM3`. **NOT SEEN** | same |
| F4 "big bosses should have effects when they attach [attack]. aura ... research how other games" | Confirmed by you as attack. Hard-edged cube auras on tier 5 and 6, attack and charge effects on tier 4 and up, phone budget and quality governor. | Studio: `BossFx` 106/0. **NOT SEEN:** any aura or attack effect on screen | `m3-f4-auras.md`, `m4-f10-ultra-look.md` |
| F5 "walk around their region entirely ... square shouldn't be visible" | 1 anchor + 4 rolling roamers per zone roam the whole room; no pad square, a moving ring when near; FIGHT on the Huss button. Server owns the legs. | Studio: `Roam` a/b/c 19/12/25, `RoamClient` 19/0. Seen: roamers with tags in zone 1 | `m3-f1-f5-server.md`, `m3-w5-look/zone1-roamers.jpg` |
| F6/F7 "money for upgrades: speed, huss build up, power ... more health bars ... strength multiplier" | Upgrades panel, nine rows, all reset at rebirth (Q16). Hearts 3 to 6 shown in the fight overlay. | Studio: `Training` a/b/c 22/24/14, `ScreensUp` 1776/0, E2E buys through the real client. Seen: panel at desktop size | `m3-f6-upgrades-server.md`, `m3-w4-look/upgrades-screen.jpg` |
| F8 "NO STEALING ... removing passes shields anything like that" | Stealing, shield, lock, alerts, UI, checks and shop cards removed. 11 passes + 7 products remain. | Studio: `check_nosteal` 0 hits, `Saving/c`, `Robux/b`. **Not done on the dashboard:** five items still on sale (section 4a) | `m3-no-stealing.md` |
| F9 "buy pets with robux ... extra power, damage, 2x cash, 2x speed" | Seven pets as game passes, all benefits always on, three follow you. 2x Power, 2x Cash, Fast Carry are now pets; four new. Speed pet is 1.25x not 2x (Q14). | Studio: `Pets` a/b/c 24/27/17, `PetsClient` 36/0. Seen: three pets beside the avatar at phone size. **NOT SEEN:** the Pets screen; portraits are not uploaded | `m3-f9-pets-ui.md`, `assets-src/renders/pet_contact_sheet.png` |
| F10 "events ... ultra rare bosses spawning ... big server announcements" | Titan (about every 30 min, 5 min up, 2x Power, 5x income, once each) and Rare Rush (about every 20 min, one zone, 3 min), banners, server-wide stingers wired. | Studio: `Events` a-e all pass, banner on the real server PASS, E2E `m4a` 14/0 and `m4b` 9/0. **NOT SEEN:** the Titan, the banner, the arrival on screen; two real players on one Titan | `m4-f10-events-server.md`, `m4-f10-banner.md`, `m4-integration.md` |
| F11 "more feedback ... screen shakes ... getting hit" | Client Feel layer: shake, hit stop, flashes, damage numbers, hearts breaking, heartbeat on last heart, defeat beat, haptics. Settings toggles. | Studio: `Feel` 54/0 (a camera drift bug was found and fixed). **NOT SEEN:** any of it on screen; haptics never felt | `m3-feel.md`, `m4-integration.md` |
| "use file > save to roblox occasionally" | Saved on 2026-11-28 at 00:28, 01:17, 05:09, 06:04, 06:52, 10:18, 11:34. | n/a | section 6 |

---

## 3. Honest status

### The gates
| Gate | Result |
|---|---|
| M1 | 30 PASS, 11 UNVERIFIED looks |
| M2 | 27 of 27 scripted rows PASS; on screen 5 items UNVERIFIED (still on your list below) |
| M3 (22 rows, `verification/m3-gate-run.md`) | **19 PASS, 1 FAIL, 2 UNVERIFIED.** FAIL **G10** (58 assets owned by your user, not the group, section 4a). UNVERIFIED **G21** (paper) and **G22** (stud look by eye) |
| M4 gate | `team/verification/m4-gate-run.md`: 7 of 14 rows PASS, 3 FAIL, 4 UNVERIFIED. FAIL: (1) asset ownership: 58 of 151 ids are owned by your user account, not the group (all 151 load); (2) the fight camera cuts the boss off at an ultrawide 2208 x 487 window (phone and 1280 x 720 pass); (3) the pets client probe errors on the account's own pets (a test fault; the server pet checks pass, incl. the new fresh-profile check 8/0). UNVERIFIED: the two sound rows (all 83 new sound ids are 0: nothing uploaded, nothing heard), the two-player row, and the performance re-run after the last fixes. M4 pieces checked in `m4-integration.md`: AudioM4 62/0, SyncTest 60/30/15 PASS, BossFx 106/0, Feel 54/0, Events all phases 0 fail, ScreensEvent 356/0, end to end 20 + 14 + 9 all 0 fail |
| Friction walk-through (M4-Q1) | `team/audits/m4-q1-friction.md` (read from the code, not played). Its 7 small fixes are built and checked in Studio: a tall guide-arrow column visible over the walls, the arrow stays on the cash pad until the first upgrade is affordable, the perfect zone pulses after a tap (teaches hold-and-release), the button shakes on a swallowed tap, toasts for a lost or refused fight, stale words fixed, the Power pop counts boosts. Watch for: your account owns every pass, so you play about twice as fast as a new player and never see the Pets screen as a non-payer (test switch `PassOwned` off for one session); no event happens in the first 15 minutes unless forced with the hook |

### What nobody has seen or heard
- **Fights by hand.** Tests press through the real client, but no person has held the bar, felt the pacing, or lost
  a heart. Fun and difficulty are entirely unjudged.
- **Auras, attack effects, walk cycles, richer idles, the Feel layer** (shake, hit stop, slow-mo, flashes, damage
  numbers, heartbeat). Scripts say they run; the screen has not been looked at. Phone and pad vibration never felt.
- **The Titan** (arrival rings, sky beam, tint), **the event banner**, a Rare Rush. A second real player on one Titan.
- **The Pets, Shop, Spin, Settings, Rebirth, Fight overlay screens at phone size.** Only the HUD has a phone capture.
- **All sound.** 83 new sounds exist as files, are wired in code (AudioM4 62/0), and none is uploaded or heard. The
  music is unlicensed for shipping (section 4a). The huss voices from M1 are the only sound you have heard.
- **640 x 300** (the smallest phone) in any real capture.
- **Zones 2 to 6** on screen: walls, floors, landmarks, hazards. Zone 1 and the hub are the only ones looked at.
- **Stud look beside your grey part** (G22), at distance and quality levels.
- **M2 playtest list (still open):** fight camera and PERFECT float at phone size (O1); each of the six in a fight
  (O5); labels shrink and studs at phone size (O6); two clients (O7, steal parts retired since F8); real key, touch
  and pad presses (O8); crate TAKE by hand (E, X, tap).

### Performance (Studio numbers; a real phone is unverified)
| Line | Budget | Now |
|---|---|---|
| Triangles in view, 136 placed bosses, phone profile | 300k | 215k (was 765k before the distance budget) |
| Shadow draw calls, plots, phone | 120 | 73 |
| Scene draw calls | 150 | 54 |
| Client scripts per frame, phone | 2 ms | 0.88 ms |
| Server per tick, roam traffic | 1 KB/s per player | 0.06 ms, about 420 B/s |
| World parts | 6,000 | about 5,800 |
Real FPS, memory and heat on a phone were never measured; Studio on a desktop cannot say. Far placed bosses now draw
as coloured blocks (a look change you did not ask for, section 5).

### Known gaps
- **30 of 36 creatures are stand-ins**: the same-zone modelled boss at the right size, with its own name, numbers and
  rarity tag. "Bop Bunny" is a recoloured frog. They stay until you say yes on the six (4b).
- **Hazards 2 to 6 are simple**: they work and have a way through, but the cactus spikes, anchor flukes, ice collar,
  meteor band and lava tiles are not built. The rolling log (zone 1) is the finished one.
- **No zone arrow for events.** The banner says the zone in words; the floor arrow has no way to aim at a zone yet.
- **Sounds not uploaded**, so every new sound is silent. 29 Tier A files, then 30 and 107 more, are in
  `assets-src/audio/m4/final/` (`upload-list.md`). Creator Store music is the safe alternative to the Higgsfield tracks.
- **13 icons and portraits not uploaded** (7 pet portraits, and the icons pets, focus, vault, mult, event, titan,
  rareRush, sell): Pets cards show names, the HUD Pets slot uses the pig, some tiles have no icon. The dog "pets" icon
  was rejected by the art review (no dog in the game) and must be redone from the pig.
- **Upgrades rows are plainer than the kit** (title case, level bar): art review F8/F9, M4 polish, not done.
- **Pet prices**: the Pets screen shows live prices; Rocket Duck shows 149 (Fast Carry's real price), not the proposed 199.
- **Hit stop, slow-mo, camera pull** are ON past the style guide (4b).
- Studio-only: the boss review line and the grey slab over the hub's back wall (it is the review line). Remove before
  publishing (`studio/RemoveReviewLine.lua`).
- A stray default `Workspace.Part` (4 x 1 x 2, unanchored, at 495, 0.5, 409) is not made by any script (4c).
- Cross-server Titan callouts and Titan Hour: M5.

---

## 4. Decisions waiting on you (21)

Every one has the team's default already in the game. Say "change N" or give your answer; nothing waits on you to keep
building. Also in `manager-todo.md`.

### (a) Blocks publishing (4)
| # | Decision | Default in place | If you say otherwise |
|---|---|---|---|
| 1 | **Take the five retired steal items off sale.** Passes Long Lock 2100348165, Quick Hands 2101224215, Iron Grip 2101823523; products Instant Shield 3736424920, Shield Breaker 3736425030. Dashboard steps in `manager-todo.md` item 2a. | Still on sale; a buyer gets nothing. | "reuse": three of the pass ids become three new pets (no new passes to create). |
| 2 | **58 assets are owned by your user (28683760), not the group** (G10 FAIL): 7 pet textures, 29 pet meshes, 22 meshes of z2_t5, z3_t3, z4_t5, z5_t3, z6_t5. They load and work. | Left as is. | Re-import with the Importer's creator set to the group (the main session does it, about 20 minutes), or say "leave" to keep them under your account. Steps in `manager-todo.md`. |
| 3 | **Pet prices and four new passes** (Q12): Muscle Mole 349, Penny Pig 349, Rocket Duck 199, Brawl Badger 299, Heart Hedgehog 249, Zen Panda 199, Vault Hamster 149. | The three old ones keep their live prices; the four new ones use id 0 (shown "coming soon", never charged). | Say "pet prices ok" or give yours; the main session creates the four passes and renames and re-icons the three. |
| 4 | **Higgsfield music in a shipped game** (M4-01-2). | No music plays (ids 0). | "ok" and the main session uploads the two tracks; or a Creator Store track is chosen instead. |

### (b) Design (12)
| # | Decision | Default | If you say otherwise |
|---|---|---|---|
| 5 | **The six bosses: yes or no, so the other 30 get modelled** (Q8). Team notes: the Chomp Frog's brow, eyes and nostrils; the Star Golem reads stockier than your picture. | The 30 are stand-ins and wait. | A yes starts the 30 designs, models and 30 signatures in a later milestone. Notes become model fixes. |
| 6 | **Rebirth resets the new cash upgrades** (Q16). | Yes, resets run speed, carry, hearts, multipliers, vault. | "keep speed" keeps run and carry speed. One setting. |
| 7 | **Titan numbers** (Q15): about one per 30 min per server, 5 min up, 2x Power, 5x income, once each. | As written. | Config numbers; cross-server callouts come at M5. |
| 8 | **Speed pet is 1.25x, not 2x** (Q14): 2x would be 72 studs a second. | 1.25x. | "2x": one number. |
| 9 | **Tier 4 gets no standing aura** (Q-FX1): auras on tier 5 and 6 only, tier 4 has attack effects. | As written. | One number; more glow, more cost on phones. |
| 10 | **Hit stop, defeat slow-mo, camera pull** are on, past the style guide's "never" list (Q-FEEL1). | On. | Say which feels wrong; each is one Config line. Also say if the shake is too much or too little. |
| 11 | **Stalls and leaderboards in the lobby** (Q17): optional, not in the brief. | Not built. | A yes adds shop-stall doors and/or boards (boards need a leaderboard system: new work). |
| 12 | **Pets are passes, not an egg** (Q11). | Passes: no gamble, no odds screen. | An egg needs shown odds, a restricted-player route, duplicates. |
| 13 | **Hub size and the front wall** (Q9 and the 40-stud walls): the pack's front wall was low so zone 1 showed over it; now it is tall and zone 1 shows through the gate notch only. Hub cut to 412 x 216. | Tall wall, 412 x 216. | `FRONT_H` and `HUB_Z0` are single constants. |
| 14 | **Release huss rules** (Q1, Q5, Q6): a one-huss release costs a heart from Hard bosses up; the M2 strike rhythm stays; Auto Punch releases at two hussies, Perfect Auto Punch at three, same Power a second. | As written. | "never" or "always" for the heart; one setting. |
| 15 | **Cash comes 4 to 7 times faster than the brief's income line from minute 10** (Q4). | Game unchanged; the brief's line becomes the measured ranges. | A lower zone income table or dearer upgrades changes your tables. |
| 16 | **Info wells keep the quiet stud tile** (art review): wells under text use a lower-contrast tile so text stays readable. | Quiet tile. | Full tile everywhere; text gets harder to read. |

### (c) Small (5)
| # | Decision | Default |
|---|---|---|
| 17 | **Brief wording** from the M1 measurements ("about five bursts", "4 to 5 seconds") (Q2). | Your wording stays, numbers as measured. |
| 18 | **Two tiny particle images** (a white square and a star) (Q-FX2). | Probably not needed (an empty texture draws a square, being checked). Asked only if needed. |
| 19 | **The stray `Workspace.Part`** at 495, 0.5, 409: yours? | Left in place. Say "delete" and the main session removes it. |
| 20 | **Stray folders:** `C:\assets-src` (empty) and `C:\team\verification\m1-chomp-frog\` (4 duplicate renders). A safety check blocks the team deleting them. | Harmless. Delete in File Explorer. |
| 21 | **Listen and pick** from the listening page (section 1). | The page's default per slot. |

Withdrawn or answered: Q3 (your F5), Q7 (stud look reproduced from the built-in surface; no part needed), Q10 (no shields).

---

## 5. What changed from the approved pack (each is your words, reversible in one place)

| Change | Why (your words) |
|---|---|
| Release huss replaces the timing ring | "time the let go" |
| Stud look is Roblox's built-in stud surface, not a texture | "the other stud texture ... my surface converter" |
| Walk 24 (was 16), carry 18, hub 412 x 216 (was 412 x 234) | "map is so big ... increase walk speed" |
| Walls 40 in the hub, 32 in zones, two-tone checkers, grass caps, towers, terraces; hub front wall tall; zone 1 seen through the gate only | "I like the tall walls and style" |
| Vivid two-tone floors per zone (pack: grounds under 60% saturation); wood fences; footpaths; bigger arrows; lighting values changed | your tall-wall and Tsunami references |
| Zone floor cell 16 (not 8), 6 props a zone, mountains and a landmark in a wall bay | part budget 6,000 with 40-stud walls |
| HUD: white stud slots with Shop gold and Upgrades green; text floor boost 1.45; stud tile two copies and a 14 px floor | "stud texture on all UI" |
| No pad squares: bosses roam the whole room, FIGHT on the Huss button, a moving ring | F5 "square shouldn't be visible" |
| 36 creatures roll in every zone by rarity; the Lucky Spin does not mix | F1 |
| Stealing, shields, lock, alerts and six shop items removed; 11 passes + 7 products | F8 |
| Pets (seven passes), cash upgrades (nine rows, reset at rebirth), Titan and Rare Rush, event banner | F9, F6/F7, F10 |
| Auras and attack effects on bosses; walk cycles; richer pad idles | F2, F3, F4 |
| Feel layer: shake limits moved past the style guide; hit stop 60 ms, defeat slow-mo, camera pull ON | F11 "more feedback ... screen shakes" |
| Mix groups are six (UI, Gameplay, Pets, Events, Ambience, Music) not the brief's five | the sound map's own spec |
| Far placed bosses draw as coloured blocks, shadows off on flat pieces (performance) | "judge ... how the game performs" |
| A pulsing press-and-hold icon teaches the hold (icon, no words) | your release huss needs a teacher |
| Event clock starts at the first player's arrival; first Titan at least 15 min in | F10, so an empty server wastes nothing |
| Hazards 2 to 6 built simple; the 30 creatures are stand-ins | budget and your "yes on the six" gate |

---

## 6. What it cost

- **Higgsfield:** 10.72 credits in the build (7 icons 2.0; two music tracks 8.72). **Balance 24.24** (computed, not re-read).
- **Uploads done (group, mostly):** in the skin 151 ids load: 73 images, 58 meshes, 12 animations, 8 audio. 58 of those
  are under your user (4a). Plus the 19 passes and products created in M2, server size 8. Not uploaded: 15 icons and
  portraits, all 83 M4 sounds.
- **Commits (game repo, `projects/huss-for-bosses`):** `96bbb68` M0, `a70ff0f` M1, `02d1d52` M2 (+ `764b242`), `d4c4019`
  pack media, `a13bed4` your notes after M2, `612b32e` M3 + feedback + M4 systems (local, not pushed). The ro-team repo
  has uncommitted vault notes.
- **Saves to Roblox:** 2026-11-25 (several), 2026-11-26 00:17, 00:48, 01:44, 03:40, 03:42; 2026-11-28 00:28, 01:17, 05:09, 06:04, 06:52, 10:18, 11:34.
  Later changes (sync at 10:18, the M4 work) are in the open Studio and need a save.

## 7. What's next if you approve

M5 (quality passes, fixes only, nothing new), then M6 (release kit).
1. Re-run the M3 and M4 gates after your playtest fixes; close G10, G21, G22.
2. Friction walk-through on the smallest phone (touch, gamepad, keyboard), game-designer plus gui-designer.
3. Look review of the whole game against the style guide, including zones 2 to 6, hazards 2 to 6 detail, Upgrades rows to the kit.
4. Exploit review (Titans, events, pets, remotes, test hooks) and performance review on the finished game (8 simulated players).
5. Upload the sounds and the 15 icons and portraits; wire; the manager listens.
6. After your yes on the six: the 30 creatures (designs, models, signatures, 36 renders).
7. M5-F10-4: cross-server Titan callouts and Titan Hour (MessagingService).
8. M6: game page and group icon from real screenshots, playtest script, two-device checklist for the published-only checks (real Robux, badges, two phones); remove the review line.
