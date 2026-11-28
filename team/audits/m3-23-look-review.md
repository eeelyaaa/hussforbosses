# M3-23 Look review (quality pass 4), art-director, 2026-11-28

Read-only review. Nothing edited in `src/` or `studio/`, no Studio. Judged against `pack/style-guide.md`, the approved kit
(`pack/ui-kit/phone-hud-base.png`, `phone-bag-panel.png`, `03-components-hud.png`), `requirements/m3-world-look.md`,
`requirements/m3-pets-look.md`, and the manager's words: "I like the tall walls and style", "all these UI elements should
definitely have the stud UI texture on them", and (standing rule) no flat dark-card AI look, show only real models,
icons generated.

Evidence: `verification/m3-w3-look/` (edit mode), `m3-w4-look/` and `m3-w5-look/` (play, desktop viewport about
1355 x 300, UI scale about 0.56), the asset sheets in `assets-src/`, and the scripted facts in `verification/m3-ui-look-pass.md`,
`m3-13-plots.md`, `m3-14-lane.md`, `m3-17-18-19-world.md`. **No capture is at phone size yet**, so every HUD and screen
verdict below is provisional until the wish-list shots exist. Pixel values quoted were sampled from the JPGs.

## 1. Verdict per area

| Area | Verdict | Evidence | Why |
|---|---|---|---|
| Hub | **PASS, 3 fixes** | `m3-w3-look/hub-from-gate.jpg`, `hub-gate.jpg` | Carries "tall walls and style": 40-stud two-tone checker walls, grass cap with merlons and drips, terraces, banded gate towers, vivid two-tone floor (no longer pale). Fixes: a grey slab floats in the sky over the back wall (F7); floor chevrons read as yellow zigzags, not arrows (F5); "Boss review line" label (known, remove before publish) |
| Plots | **PASS, 1 fix, 1 unverified** | `hub-from-gate.jpg`, `m3-w5-look/hud-studs.jpg` | Wood fences, white spots, green cash pads, gold crate, name boards on tall posts: one recipe, all eight alike. Fix: the bag reads as a red rectangle set in a blue slab, not a bag hanging from a frame as the kit draws it (F6). Name-board text was empty in edit mode: unverified |
| Zones / lane | **PASS for zone 1; zones 2 to 6 UNVERIFIED** | `throat-log.jpg`, `zone1-roamers.jpg` | Zone 1 throat is a proper 32-stud canyon, studs readable, hazard frame clear. Zone 1 walls share the hub's brick red by spec (zone 1 = hub). Only zone 2's tan gate towers have been seen; zones 2 to 6 walls, floors, landmarks and centre dashes have no capture (wish-list 8, 9) |
| Hazards | **PASS (log); 2 to 6 UNVERIFIED, known gaps** | `throat-log.jpg`, `zone1-close-label.jpg` | Rolling Log: stepped octagon, pale end, orange/ink run strip and frame: on spec. Builder notes cactus spikes, anchor flukes, ice collar, meteor band and lava basalt tiles are missing (F12) |
| Bosses (six) | **PASS** | `assets-src/renders/z1_t1..z6_t6_portrait.png` | Match the approved creatures: cube density, faces, fists, Ember Drake's rock club, Star Golem's halo and stars |
| Stand-ins | **PASS as stand-ins (BLOCKED: manager for the 30)** | `zone1-roamers.jpg` | "Bop Bunny 40" is a recoloured template, not a bunny. Acceptable until M3-B30; the manager must be told at the review that names over stand-ins are not their models |
| Roamer tags | **FIX** | `zone1-roamers.jpg`, `zone1-close-label.jpg` | Floating text with no plate: the tier word is plain coloured text (style guide: a tier chip, never a strip or bare word). Up close the 16 x 7-stud tag fills a quarter of the screen; far tags stack. A near clamp has landed in `Ui/WorldLabel.lua` since the capture but has not been seen on screen, and at 16 x 7 studs it still gives about 24% of screen height at 24 studs (F2) |
| Pets | **FIX (in play); models PASS, 1 polish** | `pet_contact_sheet.png`, `hud-studs.jpg`, `zone1-close-label.jpg` | Seven distinct, friendly, matte, real renders. In play they follow between the camera and the avatar, are as big as the avatar's torso and cover the lower centre (F3). Brawl Badger reads close to Zen Panda at 96 px (F11) |
| HUD | **FIX** | `m3-w4-look/hud-zoom.jpg` (before), `m3-w5-look/hud-studs.jpg` (after) | Studs now plainly visible on every tile and plate: carries the manager's stud request. But the slot colours break palette jobs (`Ui/Hud.lua` `SLOT_FILL`): Pets = `tierMythic` (pink, sampled `#FD3A7C`; a tier colour on a button is on the Never list), Rebirth = `alarmOrange` (orange means warning or can't-undo, and the kit draws the Rebirth tile white), Settings = `plateBlue` (plate blue is for headers and bars) (F1). Pets slot has no icon (id 0), and the generated pets icon is a dog the game doesn't have (F4). The Huss button, ring, pips and zone strip are not visible in any capture (desktop viewport) |
| Upgrades screen | **FIX (M4 polish)** | `m3-w4-look/upgrades-screen.jpg` vs `pack/ui-kit/phone-bag-panel.png` | Grey studded panel (sampled `#AFB9C3`, panel grey) and blue studded header are right. Off-kit: row titles in small mixed case, not Black caps; icons on plate-blue squares; level shown as an ink bar with no fill colour; rows look like a plain white list (F8, F9) |
| Pets, Shop, Settings, Rebirth, Bag, Boss panel, Fight overlay, Confirm, Spin, Offline, toasts | **Not judged: no capture** | code and checks only (`m3-ui-look-pass.md`: UiLook 316/0, Screens A/B/C/Up/Pets 0 fails, smallest text 14.0 px, stud alpha 0.55) | Scripted facts say the tokens, text floor and stud tile hold. I can't judge the look without a screenshot (wish-list 4 to 7) |
| Icons (new 12) | **PASS except pets; 1 polish** | `assets-src/icons/_new-icons-sheet.png` | Same style as board 04 (cube-built, ink outline, white rim), readable on light and dark at small size. Pets icon fails the real-models rule (F4). `mult` (fist with a yellow X) can read as "cancel" (F13) |

## 2. Ranked FIX list

Hex values live only in `Skins/*/Tokens.lua`; token names below are the existing keys unless marked new.

| # | When | Owner | Fix (exact) |
|---|---|---|---|
| F1 | **M3** | gui-designer | `src/StarterPlayer/StarterPlayerScripts/Ui/Hud.lua` line 57, `SLOT_FILL`: `pets = "white"`, `rebirth = "white"`, `settings = "white"`, `bag = "white"`. Keep `shop = "shopGold"`, `upgrades = "cashGreen"`, `sell = "cashGreen"`. White slots take the full 2-layer stud tile (not the quiet one) so they don't read as placeholder; label text stays white with ink outline below the tile; the icon carries the colour (purple arrows, grey gear, the pet). This is the kit as approved (`phone-hud-base.png`: Rebirth white with the plate-blue bar under it) and the guide ("white is everything else", "a tier colour on a button" is a Never). Update the line-55 comment to match |
| F2 | **M3** | scripter (BossVisuals), gui-designer (label look) | Roamer tag: `Controllers/BossVisuals.lua` `TAG_W, TAG_H = 10, 4.4`; `nearStuds = 30`; `maxDistance = 90` for roam tags; draw tags for the **nearest 6** roamers only; between 45 and 90 studs show the Power row only. Rows: tier chip 0.24 H, name 0.36 H, Power 0.40 H (1.5x name, difficulty colour, as now). The tier row becomes a **chip**: a Frame filled with `tier[n]`, `UIStroke` ink `#101820` thickness 2, `UICorner` 4 px equivalent (`UDim.new(0.12, 0)`), the tier word in caps Montserrat Black, white with ink outline, chip width = text width + 20% (not the full tag width). "TITAN" and "from <zone>" go in the name row, not the chip. Check: at 30 studs the name row is at least 14 px on an 874 x 402 phone |
| F3 | **M3** | animator-vfx (follow) | Pets in play: scale every follower model to **0.75** (`ScaleTo(0.75)`: 2.25 to 2.6 studs tall, about half the avatar). Follow slots relative to the owner's root, in the owner's frame (X right, Z back): slot 1 (-3.5, 0, 1.0), slot 2 (+3.5, 0, 1.0), slot 3 (+5.5, 0, 3.5). Nothing on the X range -2..+2 behind the avatar, so no pet sits between the default camera and the avatar. Hover pets +1 stud as now. In a fight the same slots, turned to face the boss |
| F4 | **M3** | gui-designer (Higgsfield, under 5 credits) | Pets icon: replace the dog on `_new-icons-sheet.png` (no dog exists in the game). Make it from the Penny Pig render (`assets-src/renders/pet_cash@2x.png`) cut out on clear ground with the board-04 white rim (about 40 px at 1024) and ink outline, Higgsfield image-to-image with the render and board 04 as references. Upload, set `Icons.pets`. Until then the slot shows the 64 px pig render itself, never the black square or a bare label |
| F5 | **M3** | builder | Floor arrows (hub track and every lane arrow, `chevron` function in `BuildHub.lua`/`BuildLane`/`BuildZones`): the 9-plate stepped chevron reads as a zigzag at the play camera. Replace with a **block arrow**, `arrowYellow`, Y 0.2..0.4, pointing +Z, centred on X 206 at centre z: shaft X 202..210, Z z-8..z+2; head three plates, X 194..218 Z z+2..z+5, X 198..214 Z z+5..z+8, X 202..210 Z z+8..z+11. 4 parts, no overlaps (ZFIGHT stays 0) |
| F6 | **M3** | builder | Bag frame (`BuildPlots` / `BuildBags`): the plate-blue Frame slab runs through the bag. Rebuild as the kit's gallows, bag-local (bag axis at x 0, z 0, plinth top Y 1): post `plateBlue` 2 x 14 x 2 at x 4..6, z -1..1, Y 1..15; beam 7 x 2 x 2 at x -1..6, Y 15..17; chain of ink `#101820` cubes 1 x 1 x 1 at x -0.5..0.5 from the bag's top to Y 15 (the bag hangs, bottom at Y 3 for an 8-tall bag). The post sits on the side away from the bag pad. Keep `Bag.Body` as the invisible proxy |
| F7 | **M3** | orchestrator (identify), builder (remove) | A grey slab floats over the back wall in `hub-from-gate.jpg` (top centre). Likely `Workspace.StudProof` (M1 proof strip, "delete it any time", `SetupStud.lua`) or a `Sight` leftover. Identify by MCP, then delete it from the place and from any script that rebuilds it. Same pass: list `ReviewLine` for removal before publish |
| F8 | M4 | gui-designer | Upgrades rows to `phone-bag-panel.png`: title "PUNCH STRENGTH  LEVEL 1" in Montserrat Black 16 px caps, ink on the white well, as the kit draws it; the description in Bold 14 px ink; icon 48 px straight on the well (drop the plate-blue square); price button `cashGreen` with the cash icon at 28 px and the price in 18 px Black, disabled grey only when the row is maxed or cash is short (as now) |
| F9 | M4 | gui-designer | Upgrades level bar: track `#3A4250`, fill `plateBlue`, 14 px tall, 2 px ink outline, "LEVEL n / max" 14 px white outlined on it (progress bars are plate blue, guide section 3) |
| F10 | M4 | builder (M3-15/16) | Landmarks are blocky stand-ins (decision M3-14-4). Build the six to the guide's recipes; until then show the manager the zone shots with that said |
| F11 | M4 | modeler-3d | Brawl Badger: fur `#8C7A6B` and `#7A6A5D` (warm grey-brown, spec says warm grey), keep white face and crown stripe and ink eye bands, so it no longer reads as a second panda beside Zen Panda at 96 px. Re-render portrait and the contact sheet |
| F12 | M4 | scripter | Hazards 2 to 6 extras (cactus spikes and flower, anchor flukes, ice snow cap and collar, meteor band and mast, lava's dark basalt tiles): `Controllers/Hazards.lua` poses welded children and reads part colours from the skin, as `m3-17-18-19-world.md` item 1 proposes |
| F13 | M4 | gui-designer | `mult` icon: the yellow X next to the fist can read as "no / cancel". Regenerate with "x2" lettering as a cube-built tag (Montserrat-style blocks) in place of the X, same style references |

Not fixes, for the manager at the review (taste calls, not mine to settle):
- **Quiet studs on wells and list rows.** The kit draws wells smooth; TEAM CALL M3-INT-6 put a quiet tile on them after "all these UI elements should definitely have the stud UI texture". Show both on one phone capture; the manager picks.
- **Stud strength.** The HUD now carries the tile at alpha 0.55 (2 layers). It reads as studs, not noise, in `hud-studs.jpg`; whether it is too busy at 640 x 300 is the manager's call.

## 3. Capture wish-list for the orchestrator (10 shots; play mode unless marked)

| # | Device | Set-up | What I judge |
|---|---|---|---|
| 1 | Phone 874 x 402 | Avatar on plot 1's bag pad, default camera, 3 pets owned (after F1, F3) | HUD slots, plates, Huss button, ring, pips, zone strip; bag; pets clear of the centre |
| 2 | Phone 640 x 300 | Same as 1 | Text floor, stud busyness, Settings tile vs thumbstick |
| 3 | Phone 874 x 402 | Zone 1 room, avatar 20 studs from a Common roamer, 3+ others at 40 to 90 studs (after F2) | Tag chip, near clamp, far stacking, ground ring, stand-in |
| 4 | Phone 874 x 402 | Fight started on Chomp Frog, one heart lost | Fight overlay, hearts, band word, Run, pets in fight slots |
| 5 | Phone 874 x 402 | Upgrades open, cash set by hook so one row is affordable and one is not | Green vs grey buttons, rows vs kit |
| 6 | Phone 640 x 300 | Pets screen open, 2 owned, 1 equipped | Pet cards on `petCard`, real renders, buttons |
| 7 | Phone 874 x 402 | Shop open, scrolled to the passes band, then the cash band (two frames in one file is fine) | Card colours by kind, gold buttons, icons at 64 px |
| 8 | Desktop 1920 x 1080, edit | Camera (330, 140, 300) looking at (206, 0, 650) | Zones 1 to 4: wall, floor and cap colours differ by zone; landmarks over walls |
| 9 | Desktop 1920 x 1080, edit | Camera (330, 140, 700) looking at (206, 0, 950) | Zones 4 to 6, lava and space reading not dark; end wall |
| 10 | Phone 874 x 402 | Zone 3 throat mid-swing, camera (206, 10, 480) looking at (206, 8, 520) | Anchor hazard look and the bay water |

Plus one MCP query, not a shot: the name and path of the slab floating above the back wall (F7).

## 4. The review package for the manager (best 8)
1. `hub-from-gate.jpg` re-shot after F5 and F7 (tall walls, terraces, plots).
2. `throat-log.jpg` (the canyon and the rolling log).
3. Shot 3 (zone 1 room with roamers and chip tags), saying plainly that non-six bosses are stand-ins.
4. Shot 1 (phone HUD at the bag with pets, after F1, F3, F4).
5. Shot 4 (a fight on phone).
6. Shot 5 (Upgrades) beside the kit's `phone-bag-panel.png`, with the wells-studded question.
7. `pet_contact_sheet.png` beside the six boss renders in one image (real models only).
8. Shot 8 (zones from above: wall colour per zone).

## Rules and patterns applied
`vault/playbooks/art-director.md` (palette with jobs, the kit sheet is part of the guide, judge icons where they sit),
`vault/patterns/generated-looking-ui-tells-and-what-replaces-them.md`, style guide sections 3, 4, 5, 6, 8; the manager's
rules: world labels shrink with distance, real models only, generated icons.

## Fixes applied (gui-designer, 2026-11-28; repo huss-for-bosses, nothing committed)
- [x] **F1** `Ui/Hud.lua` `SLOT_FILL`: pets, rebirth, settings, bag = `white`; shop `shopGold`, upgrades and sell `cashGreen` kept; line-55 comment rewritten. White slots go through `Kit.Button` without `ink`, so they carry the full 2-layer stud tile (alpha 0.55), not the quiet one. `studio/checks/UiLook.lua` S3 now expects those faces and measures `Kit.studAlpha >= 0.45` on every slot (white included). Result: UiLook 346/0 and all screen checks 0 fails (`verification/m3-ui-look-pass.md`, "Look review fixes").
- [x] **F4 (code half)** `SLOT_ICON.pets = "pet_cash"` (the Penny Pig portrait key, both skins already carry it at 0): the dog `Icons.pets` is no longer used by the HUD. Id 0 until the orchestrator uploads the render: the slot then shows the label only (no square). The Higgsfield pig icon is not made: the render itself is the icon.
- [ ] F4 upload: `Icons.pet_cash` still 0 in both skins (orchestrator).
- [ ] F8, F9, F13 are M4 (not done, as written).
- Not mine: F2 (scripter + label look), F3, F5, F6, F7, F10, F11, F12.
- Also (close plan W2-B, no uploads needed): gamepad selection order M3-38 (`Hud.linkPad`, row-major over the slots, hudSlotCols per row, re-linked on resize and fight hide/show). Icon and portrait wiring and the wells wait on `images.txt` rows that do not exist yet (7 icons, 7 pet portraits).

## Fixes applied (builder-lookfix, 2026-11-28; world items, files edited, Studio run UNVERIFIED, no lock after about 40 min)
- [x] F5 floor arrows, written: `studio/BuildHub.lua` (3 arrows, Z 130/170/210) and `studio/BuildZones.lua` (3 per zone, 6 zones): 4-part block arrow, `arrowYellow`, Y 0.2..0.4, X 202..210 shaft Z z-8..z+2, head X 194..218 / 198..214 / 202..210 on Z z+2..z+5 / +5..+8 / +8..+11. Zone lane centres moved from g+42/78/108 to g+40/72/102 (the old third head would end at g+119, past zone 6's lane end g+115 and under the next gate towers); dashes keep clear of the new extents. Parts: hub 27 -> 12, lanes 162 -> 72 (-105).
- [x] F6 bag gallows, written: `BuildPlots.lua` replaces the slab with `Bag.Frame` (Model) = `Post` plate-blue 2 x 14 x 2 Y 1..15 and `Beam` 2 x 7 x 2 Y 15..17, plot x 45..47; `BuildBags.lua` adds the ink `#101820` chain (1 x 1 x 1 cubes, lowest one cut to fit) in each of the six bag models, from the cap to the beam's underside. DEVIATION: the review puts the post at bag-local x 4..6 = plot x 50..52, on the right fence line (fence post and blocker at x 49..51, y 7..9 overlap it); the post goes 4..6 toward the plot's back (plot y 11..13) instead. Parts +8 Frame (net +8, the slab was 1) + 24 chain (3 per bag).
- [ ] F7 slab over the hub's back wall: NOT identified (Studio query needs the lock). Candidates from the code: `Workspace.Sight.WindmillStandIn` (`BuildSlice.lua` line 132, a 6 x 6 x 44 grey `K.tower` at X 127..133, Z 337..343, used by `checks/GreyboxMeasure.lua`) and `Workspace.StudProof`. Query to run: list parts in Workspace with Position.Y > 40 and not under Hub/Plots/Zones; ray from the camera (206,22,215) toward the top-centre of `hub-from-gate.jpg`. Then remove at the source script.
- [ ] ReviewLine: listed for removal before publish (`studio/RemoveReviewLine.lua` exists); left in place for the review.
