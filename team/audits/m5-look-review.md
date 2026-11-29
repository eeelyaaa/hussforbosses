# M5 Look review (quality pass 4, M5-LK-1), art-director, 2026-11-29

Read-only. Nothing edited in `src/` or `studio/`, no Studio, base 651f35c. Judged against `pack/style-guide.md`, my M5 specs
(`requirements/m5-world-fill.md`, `m5-fun-ui.md`, `m5-bag-boss-look.md`), the M3-23 review, and the manager's M5 notes
(G1-G5, G8, G13, P4) plus the standing ones ("I like the tall walls and style", studs on every UI element, no flat dark-card look).

**What this review can and cannot say.** Every capture is a desktop window (about 1370 x 480 or 840 x 296). There is still
**no phone-size capture**, and **no capture of any screen after the fun pass** (UF-1/UF-2, RU-1, ZC-1, F-3): the manager's G4
"UIs need to be more fun" is judged from build reports only. Zones 1, 2, 4, 5, 6 have no capture after the fill. Those rows say
"no capture" and are neither PASS nor FAIL: they are UNVERIFIED until the wish-list shots exist.
Pixel values quoted were sampled from the JPGs.

## 1. Verdict per area

| Area | Verdict | Evidence | Why |
|---|---|---|---|
| Hub | **PASS** (1 look to confirm) | `m5-w3-look/hub-filled.jpg` (edit, H2) | Answers G3: gantry with pennants, lamp posts, ring, stalls, benches, trees, flower plates, terraces, clouds, hills over the back wall. Tall walls kept. M3 F5 (zigzag chevrons) and F7 (floating slab) are gone from view. The glove statue reads as a plain blue block on a plinth from this side (wish 2 decides) |
| Plots | **PASS, 1 LATER** | `m5-w2-look/fresh-player-no-tutorial.jpg`, `m5-manager-playtest/after-hud-badge-pets-icon.jpg` | M3 F6 done: blue gallows, ink chain, red bag with white cap reads as a hanging bag. A brown post with a blue slab fills the right third of the first frame a player sees (L3) |
| Zone 1 | **no fill capture** (build report) | `m5-w1-look/zone1-a.jpg` is before the fill; `m5-wf-world-fill.md` | Captures show the long room, no runway arrows (G2 PASS), no sign board (G5 PASS), but bare shoulders: taken before WF. Fill: 70 props, 22 toppers, 36 hangers by report |
| Zone 2 | **no capture** (build report) | `m5-wf-world-fill.md`, `m5-z1-zones.md` | 698 parts, World 39/0, ZFIGHT 0. Look unjudged |
| Zone 3 | **PASS, 1 LATER** | `m5-w3-look/zone3-gate.jpg` (edit, Z-a) | Lighthouse and mast over the walls, cream band, pilasters, red hangers, sand checker, toppers: reads "harbour" at a glance and no longer blocky. The anchor's chain is one solid ink bar that cuts the view in two (L2). Cyan lines are edit-mode selection boxes: confirm absent in play |
| Zone 4 | **no capture** (build report) | same | Only its gate towers are visible at the end of the zone 3 shot (pale ice, crowned): consistent |
| Zone 5 | **no capture** (build report) | `m5-g3-gate.md` | Neon trimmed 68 -> 40 after my spec's own recipes broke its cap. Whether it still reads lit is wish 11 |
| Zone 6 | **no capture** (build report) | same | Neon 53 -> 40; the Big Bag skyline piece unseen (wish 12) |
| Hazards | **1 PASS (log, M3), 3 seen in edit: PASS with L2; 2, 4, 5, 6 no capture** | `zone3-gate.jpg`, `m5-hz1-hazards.md` | M3 F12 built (cactus spikes, flukes, snow cap, basalt posts, meteor mast) by report. Anchor: stock, shank, arms visible; flukes small at gate distance |
| Bag Brute | **PASS (render); in play no capture** | `assets-src/renders/m5_models_sheet.png` | Matches the look sheet: red bag, white cap, hook, angry brow, stitched teeth, blue gloves, dark foot; same height and cube language as Chomp Frog. Tag chip patch (Starter grey) is in `BossVisuals.lua` 448-451 |
| Voxel arrow | **PASS (render); in play no capture** | `m5_models_sheet.png` bottom row | Amber rim, yellow scatter, pale shine column: on spec, belongs with the bosses (G1). Spin and bob are for the manager's playtest |
| Roamer tags | **FIX in captures; fixes landed, no capture after** | `m5-w1-look/zone1-*.jpg`, `m5-w1-fixes.md` | Chip plate is there (M3 F2 PASS: grey chip, white outlined COMMON, name, green Power). The captures show a tag 23% of screen height, one over the HUD, one with no boss: W1-FIX reports all three fixed (16% cap, HUD shrink-out, one position source). Not seen since (wish 6) |
| Pets (models, following) | **PASS** | `assets-src/renders/pet_contact_sheet.png`, `zone1-a.jpg` | M3 F3 done: three pets beside the avatar, about half its height, none between camera and avatar. M3 F11 done: Brawl Badger (grey, red gloves) no longer reads as a second panda |
| HUD | **PASS, 2 MUST** | `fresh-player-no-tutorial.jpg`, `after-hud-badge-pets-icon.jpg` | M3 F1 done: Shop gold, Upgrades green, the rest white with studs; Rewards tile and the red "!" badge fit the kit. Counters bigger. Fixes: the Pets tile shows the pale portrait render, weak on white (M3); icons fill only 62% of the tile (M3); numbers sit on studs (M2) |
| Upgrades | **no capture since the fun pass** | `m5-uf2-fun-screens-b.md` | M3 F8/F9 and the four coloured groups by report (ScreensUp 2301/0, TextFit 529/0). `mult` icon still the fist with an X (M3 F13 open, L5) |
| Pets screen | **FIX in the only capture (pre fun pass); no capture after** | `m5-manager-playtest/after-pets-screen.jpg` | G13 PASS: every card has its real render on `petCard`, text wells are clean (P4 fixed for body text). In the capture OWNED is gold (gold = Robux) and FOLLOWING is plate blue (blue = headers and bars): UF-2 reports both green; names and benefit words sit straight on studs (M2) |
| Shop | **no capture** | report | Featured gold banner, green OWNED tags by report |
| Rebirth | **no capture after P4** | `rebirth-screen.png` is the manager's before | P4 fix (text wells, no cut line) and the headline plate by report only. This is the screen the manager complained about: it must be in the package (wish 10) |
| Rewards | **no capture** | `m5-ru1-rewards-ui.md` | Nothing was ever run on screen. Cards 112 tall and the zone card 200 tall are deviations I accept (text floor wins over my 92 / 156) |
| Settings, Bag panel | **no capture** | report | Not on the wish-list (12 cap): lowest risk, FR-2's device pass sees them |
| Fight overlay | **no capture** | `zone1-fight-button.jpg` shows only the FIGHT button | Round red studded FIGHT button with ink outline is the kit's Huss button family: PASS. Prompt word fixed to FIGHT by report. Wind-up rim, ring, COUNTER!, hearts unseen (wish 5) |
| Zone card | **no capture** | report | wish 8 |
| Event banner | **no capture** | report | Not on the wish-list; seen if an event runs during shot 6 |
| Tutorial overlay | **FIX** | `m5-w3-look/tutorial-step1.jpg` | Plate, glove, progress bar, dim level (55%, spec 60) and white rim are on spec. Fixes M1, M4 below |
| Icons (M5 15) | **PASS, 1 LATER** | `assets-src/icons/_m5-icons-sheet.png` | One style, white rim, ink outline, readable small on light and dark. M3 F4 closed: the Pets icon is the pig. The group icon's round faces with skin tones drift from the cube-built set (L6) |

M3-23 fixes against the new captures: F1 PASS, F2 chip PASS (clamp unverified), F3 PASS, F4 icon made but not wired to the
tile (M3), F5 superseded by G2 (no arrows: PASS), F6 PASS, F7 not visible any more, F8/F9 no capture, F10 zone 3 PASS / others
no capture, F11 PASS, F12 zone 3 PASS / others no capture, F13 open.

## 2. Ranked FIX list

Tokens are the keys in `Skins/brickbrawl/Tokens.lua` (hex given for reference only: no hex outside `Skins/`).

| # | When | Owner | Fix (exact) |
|---|---|---|---|
| M1 | **MUST** | scripter (StarterOffer / Tutorial) | No other card may open while the tutorial is active. `Ui/StarterOffer.show()` returns false while `Controllers/Tutorial.active()`, and never builds for an owned pack (the capture shows it with OWNED). Same guard on `Rewards` auto-open and `Offline`. **Do not rewrite the hole** (README item 2 is a misread): the hole is a clear cut-out. Inside it, at the bottom, the grass and the pig are at full brightness, and the stud grid runs unbroken across the rim: the "opaque light panel" is the Starter card, undimmed where the hole crosses it, because the card draws under the dim. Items 2 and 3 of the README go away with the card |
| M2 | **MUST** (the manager's P4, still true for titles) | gui-designer (`Ui/Kit.lua`) | No stud tile under any glyph. P4 cleared body text only; header titles, card names ("MUSCLE MOLE", "2x POWER"), counter numbers and button words still sit on the grid (`after-pets-screen.jpg`, HUD crop). Add `Kit.clearUnder(label)`: a solid Frame behind the label, ZIndex between the stud tile and the text, colour = the surface's own fill, size = the label's `TextBounds` + 8 px each side and 3 px top and bottom, `UICorner` `radiusPx` (4). Call it from `Kit.Header`, `Kit.SectionHeader`, `Kit.Button` (text buttons), `Kit.Counter`, `Kit.Text` when its parent carries a stud tile. Studs stay on the rest of every surface. `Kit.studAudit` gains a row: 0 labels over a tile without it |
| M3 | **MUST** (G13 "pets button needs icon") | gui-designer | `Ui/Hud.lua` line 57: `SLOT_ICON.pets = "pets"` (`Icons.pets` 77162024803312, the outlined pig with cash wings on the M5 sheet), not `pet_cash` (the pale render, low contrast on the white tile). `Tokens.ui.iconBtnIconPx` 32 -> 40 (tile 52: icon 77% of the face, was 62%). Re-run HudViews and UiLook |
| M4 | **MUST** | gui-designer (`Ui/Tutorial.lua`) | T1 beyond the README's three: (a) the hole (about 118 x 120 px) frames only the plinth beside the avatar, not the bag the line names: target `bagPad` = the union of the projected `BagPad` and `Bag` model bounds + 10 px; (b) the arrow sat left of the hole on top of other content though "above" is first in the spec's order: use above (pointing down) whenever hole top minus plate bottom is 88 px or more (72 + 8 + 8), else the side farther from the avatar's screen position; (c) the three hard dim steps (6 px rings at 15 / 30 / 45%) cannot be told apart in the capture: confirm in shot 1, and if absent build them; (d) the speech plate must sit on a layer no modal can reach (it overlapped the card's top): tutorial ScreenGui `DisplayOrder` above the modal layer, under `HFB_FeelTop`; (e) the cash plate reads "$0" here and "0" in `fresh-player-no-tutorial.jpg`: one format, "$0" |
| M5 | **MUST** | gui-designer (`Ui/StarterOffer.lua`) | The offer card itself is off-kit: title "Starter Pack" in mixed case, white outlined, straight on studs. Title "STARTER PACK" Montserrat Black caps `type.name` 16, `ink` (#101820), in a white text well (as the Shop's featured banner). OWNED is never a button: where a pack is owned show the Shop's green tilted tag with the tick (`cashGreen` #2FB341), or nothing |
| L1 | LATER | orchestrator | Tags: no code change asked. Capture after W1-FIX (wish 6) and confirm: tallest tag 64 px or less at 874 x 402, none over the tile stack, none without a boss |
| L2 | LATER | builder (`studio/BuildHazards.lua`) | Hazard 3 chain: the solid ink bar becomes links, the plot bag chain's recipe: `Chain` stays as the posed proxy at Transparency 1; welded children 1 x 1 x 1 `ink` cubes every 1.5 studs along it (n = ceil(L / 1.5)), every third one `laneGrey` (#9AA3B2). Flukes 1.5x wider so they read from the gate |
| L3 | LATER | builder (`studio/BuildPlots.lua`), after the orchestrator names the part | The brown post with a blue slab at the right of the spawn frame (likely `NameBoardPostB` + `NameBoard`, lines 174-175, 224): move both posts and the board 6 studs outward along the driveway (plot-local y -1 -> -7, board -2 -> -8) so they stand at the driveway mouth, outside the default camera's cone at the bag pad. Check with shot 2 |
| L4 | LATER | builder, only if shot 2 confirms | Glove statue reads as a block: a white cuff band (`kerbWhite` #F2F4F7) 2 studs tall at the wrist, a thumb block one third of the width on the side facing the track, proud by 1 stud |
| L5 | LATER | gui-designer | M3 F13 still open: `mult` icon with "x2" lettering instead of the X |
| L6 | LATER | gui-designer | `group` icon: regenerate with square cube-built heads, no skin-tone shading, same three colours of shirt |
| L7 | LATER | gui-designer | Rebirth tile's empty progress bar is a bare ink dash under the label at 0%: hide the bar until progress is 1% or more |

For the manager at the review (taste, not mine to settle):
- Lawn brightness: the hub grass samples #89F93F in play against the token's #6CCB3F. Vivid by choice since M3; say if it is too hot.
- T1 darkens the whole world while the player walks (`walkToBag` is a "screen" step at 60%). It matches "screen goes darker"; 40% would keep the bag readable.
- The 3 s badge hop and the 0.18 s panel pop: nagging or right, snappy or slow.
- Hub: alive or cluttered with eight players; sway; the arrow's spin.

## 3. Capture wish-list (12; play mode unless marked; `HFB_SaveOff` on)

| # | Device | Set-up | What I judge |
|---|---|---|---|
| 1 | Phone 874 x 402 | Fresh profile, `HFB_TutorialReset`, pass ownership off if a hook allows, T1 on screen (after M1) | Hole on pad + bag, arrow side, three dim steps, plate, nothing else open |
| 2 | Phone 640 x 300 | Avatar on plot 1's bag pad, default camera, then turn to face the gate (2 frames) | HUD at the smallest size (tile labels touching, icons at 40), gallows, the name-board post (L3), ring vs glove (L4), hub busy or cluttered |
| 3 | Phone 874 x 402 | Upgrades open, `HFB_SetCash 5000` | The fun pass: coloured groups, tilted icons, NOW -> NEXT, pips, one pulsing button |
| 4 | Phone 640 x 300 | Pets open, 3 owned, 2 following | Green OWNED / FOLLOWING, shelf pictures, tilt, text fit |
| 5 | Phone 874 x 402 | Fight the Bag Brute (`HFB_SetPower 10`), frame at the wind-up (or `HFB_FxShow = "z1_t0:fightWindup"`) | Bag Brute in play, Starter chip, red rim, ring, hearts, Huss button |
| 6 | Phone 874 x 402 | Zone 1, avatar on the lane at u 60, default camera, 3+ roamers in view | Zone 1 fill, tags after W1-FIX (L1), voxel arrow if the first session is on |
| 7 | Phone 874 x 402 | Rewards open, `HFB_DailyDay 3`, day 3 claimable | 7-day strip, raised tile, chest icon, group and invite cards |
| 8 | Phone 874 x 402 | Walk into zone 3, or `HFB_ZoneCardShow = "3"` standing at its gate | Zone card over the world; zone 3 and the anchor in play (no selection boxes) |
| 9 | Phone 874 x 402 | Shop open (`HFB_FunShow = "shop"`), top of the list | Gold banner, ribbon, stickers, card colours |
| 10 | Phone 874 x 402 | Rebirth open at `HFB_SetPower 10000000` (ready) | P4 on the manager's own screen: wells, headline plate, white pulsing button |
| 11 | Desktop 1920 x 1080, edit | Zone 5, Z-b: (206, 8, 1106) -> (160, 6, 1146) | Lit and fiery with Neon at 40; prop pixel in shade V >= 0.30 |
| 12 | Desktop 1920 x 1080, edit | Zone 6, Z-a: (206, 10, 1236) -> (206, 16, 1436) | Space reading, heroes over the walls, the Big Bag over the end wall |

Still unseen after these: zones 2 and 4, hazards 2, 4, 5, 6, Settings, Bag panel, event banner. They stay UNVERIFIED on the board.

## 4. The manager's review package (best 10)

1. Hub, shot 2's second frame, beside M3's `m3-w3-look/hub-from-gate.jpg`: "fill it in" (G3).
2. Zone 1, shot 6, beside the manager's own `zone1.webp`: no runway arrows (G2), filled shoulders, chip tags that stay small (P2).
3. Zone 3 with its card, shot 8: a themed zone, no sign board, the pop-up instead (G5).
4. Bag Brute: `m5_models_sheet.png` top-left frame beside shot 5: the punching-bag boss, in a fight that fights back (G8, P3).
5. Voxel arrow: `m5_models_sheet.png` bottom-right frame (G1), said plainly if it was not caught in play.
6. HUD and plot, shot 2's first frame: Pets icon, Rewards tile, "!" badge, gallows (G9, G13).
7. Pets, shot 4, beside `after-pets-screen.jpg`: every pet pictured (G13).
8. Upgrades, shot 3, beside M3's `m3-w4-look/upgrades-screen.jpg`: "more fun" (G4).
9. Rebirth, shot 10, beside the manager's `rebirth-screen.png`: studs off the text, nothing cut (P4).
10. Tutorial T1, shot 1, then Rewards, shot 7, as one pair: darker screen with an arrow (G15), daily rewards (G10-G12).

## Rules and patterns applied
`vault/playbooks/art-director.md` (palette with jobs, the kit sheet is part of the guide, judge icons where they sit),
`vault/patterns/generated-looking-ui-tells-and-what-replaces-them.md`, style guide sections 3 and 6, `m5-fun-ui.md` 3.10 and 4.3,
`m5-world-fill.md` section 8.


## Fixes applied (W5-FIX-B, gui-designer, 2026-11-29; code written, nothing run: `verification/m5-w5-fix-b.md`)
- [x] M1 no card over the tutorial: done earlier by TUT-FIX-2 (StarterOffer / Rewards / Offline / grant card held; `m5-tutorial-live-2.md`). Not touched.
- [x] M2 no stud tile under any glyph: `Kit.clearUnder` (+ `Kit.studUnderText`, `Kit.studAudit` rows `underText`, `layoutSkipped`), called by `Kit.Text` and a sweep in `Kit.Scale`; Header, SectionHeader, Button, Counter, Text all reach it through `Kit.Text`. Padding: glyph + outline + 2 px (the orchestrator's number), not the review's 8 px / 3 px. Rows: UiLook S6, TextFit T6, ScreensFight F8 / F11, ScreensEvent E9, ScreensRewards R8, ScreensZoneCard Z6, ScreensW5 W3.
- [x] M3 `SLOT_ICON.pets = "pets"`, `iconBtnIconPx` 32 -> 40 (both skins). Rows: ScreensW5 W2. HudViews and UiLook re-run by G5.
- [x] M4 tutorial T1: (a)-(e) were done by TUT-FIX-2 (union target, arrow side rule, the three dim steps measured, the overlay's DisplayOrder, "$0"). Not touched; added the dim-hidden rule for a player-opened screen (friction F8).
- [x] M5 Starter card: the title is caps ink `type.name` in a white text well on the header (the modal's own title hidden); OWNED is the green tilted tag, never a button. Row: ScreensW5 W6 (skipped if the offer cannot open in edit mode).
- [ ] L1 to L7 left (LATER), as asked.

## Verified at the M5 gate (scripter-g5, 2026-11-29; scripted rows only, the look itself stays the orchestrator's)
- [x] M1 nothing opens over the tutorial: TutorialLive walk (real client) "M nothing else open" at every step and size; skip run 11/0 (held grant, offline, daily open after SKIP). On screen: UNVERIFIED.
- [x] M2 no stud tile under any glyph: UiLook S6 376/0 (HUD + five screens, five sizes), TextFit T6 589/0, ScreensW5 W3 166/0, ScreensFight F8, ScreensZoneCard Z6, ScreensRewards R8, ScreensEvent E9. G5 fixed `Kit.clearUnder`'s units (TextBounds is already screen px: patches were whole-face at 1920 x 1080 and short under scale 1) and the integer-offset rounding. Whether the patches read as clean blocks or as boxes: UNVERIFIED (look list 1).
- [x] M3 Pets tile `Icons.pets` at 40 px (60-85% of the face): ScreensW5 W2 at four sizes.
- [x] M4 tutorial T1 (union hole on pad + bag, arrow side, three dim steps, layer order, "$0"): TutorialLive T1 H/A/R/M rows.
- [x] M5 Starter card title well and OWNED tag: ScreensW5 W6 (ran, not skipped).
- [ ] L1-L7: LATER, untouched.
