# M75-LOOK: pass 4 (Look) for everything M7.5 added (art-director, 2026-12-03)

Against `pack/style-guide.md` and the M7 look boards (`requirements/m7-look/zone7/board_plan.png`, `board_view_gate.png`,
`bags/board_bag7.png`, `creatures/board_overview.png` + sheets). Evidence opened: all 7 captures in `verification/m75-looks/`
(desktop 1367x507, edit mode), `verification/m75-creature-models/lineup.png` and sheets, `verification/m75-world/`. Code read at
0ab13ba: `Skins/brickbrawl/Tokens.lua` zone7, `Dressing.lua` fill.zones[7] / zone7 / bags[7], `Lighting.lua` zones[7], `Effects.lua`
z7 rows, `Icons.lua`, `Ui/EventBanner`, `Ui/Toasts`, `Ui/ZoneGoal`, `Ui/Hud`, `Controllers/Feel` (BossCard), `Controllers/NameBoards`,
`studio/BuildZone7.lua`, `BuildZones.lua`, `BuildZone2/3.lua`. No Studio turn, no computer use: every "on screen" below is from the
main session's captures; what they don't show is listed UNVERIFIED.

## Verdict
**PASS with 1 FIX for M7.5 (F10, the panda's aura) and 1 asset to upload (F4, the zone 7 badge, made).** Zone 7 reads as the
seventh zone of the same game. Nothing found blocks the ZONE7 flip on look grounds; the on-screen items at the end are owed.

## Ranked findings

| # | Item | Ruling | Exact change | Owner |
|---|---|---|---|---|
| 1 | **F4 zone 7 badge** (`Icons.lua:53` `zone7 = 0`: plain square on the strip and chip) | **FIX: made, upload owed** | File `assets-src/icons/zone7.png` (256x256 RGBA, content 230 tall, 7 px white rim, same frame as zone1..6). Upload it as zones 1-6 were (Creator Hub, group Huss for Bosses, name `HFB icon zone7`), read the image id back through InsertService, then `Skins/brickbrawl/Icons.lua:53` `zone7 = <image id>` and a row in `team/assets.md`. Stub skin: no change (its icons are 0). | main session (upload); Icons.lua line: animator-vfx (M75-SETUP owner) or main session |
| 2 | **F10 the panda's aura** falls back to the Rare tier colours (`Controllers/BossFx.lua:128`, no `creatureFx.sp_scrap`) | **FIX** | `Skins/brickbrawl/Effects.lua`, after line 32 (`sp_champ = ...`): `sp_scrap = { main = C.rarity.special, accent = C.hussRed }, -- M75-LOOK F10: specials share the SPECIAL aura (champion teal + huss red), as Champ Roo`. `Skins/stub/Effects.lua:16`: add `sp_scrap = { main = grey, accent = light }` beside `sp_champ`. Reason: the aura is the rarity signal; a SPECIAL wearing Rare blue says "Rare". Both specials then share one aura, like every tier does (style guide 5, Glow 2: "the same for every creature of the tier"). | animator-vfx |
| 3 | Zone 7 palette, walls, stud look (item 1) | **PASS** | none | - |
| 4 | Palm/fern props and dirt ground outside the walls (item 1) | **PASS** (kit pieces, not new) | none | - |
| 5 | LEFT/RIGHT mirror vs `board_view_gate.png` (item 2) | **MANAGER** (recommend keep) | none unless the manager says mirror | manager |
| 6 | Ten creatures + panda: colours, Neon, phone read (item 3) | **PASS**, two on-screen checks owed | fallback fix in the check list below if Neon reads white | - |
| 7 | Bag 7 vs 7A and the 23-part call (item 4) | **PASS**; 23 parts endorsed | none | - |
| 8 | Stud notices and toasts (item 5) | **PASS** | none for M7.5 | - |
| 9 | Not-yet-studded surfaces from M75-NOTICE-STUDS (item 5) | 2 of 3 already studded; BossCard: **FIX, later list** (not M7.5) | `Controllers/Feel.lua` `buildCard`, after line 678 (`sc.Parent = f`): `if S.kit and S.kit.StudTile then S.kit.StudTile(f) end` | animator-vfx, next Feel task (rides any bug-fix build) |
| 10 | Board Power line (item 6) | **PASS** (code read; on screen UNVERIFIED) | none | - |

## 1. Zone 7 as one thing with zones 1 to 6
- **Palette** (`Tokens.zone7`, `Dressing.fill.zones[7]`): dry moss `#CDBF7E` (80% value, 38% sat) and fern `#93AE5A` (68%, 48%) grounds sit
  inside the guide's "60 to 90% value, under 60% saturation"; tar `#4A3A3E` is a walls-only dark like zones 5 and 6; bone structure;
  amber `#F2A93A` is Neon only (`neon = { pop, lamp }`) and is clear of alarm orange `#FF6A00` (hue 36 vs 25) and Huss red. No tier
  colour on a fence or plot. Lighting row 7 (`Lighting.lua:85`, `:130`) is a warm daytime valley in the same range as rows 1-6 (density
  0.27, phone 0.23): not dark, the next gate is not hidden. PASS.
- **Wall look** (gate view, creatures capture): tar walls with the bone band and bone caps, studded on every face, hangers and
  niches as zones 1-6, gate 7 is the standard arch in the zone's two greens. PASS.
- **Props and ground.** The smooth leaves are the M6 decoration kit, not new pieces: `BuildZone7.lua:371-373, 492, 498` place
  `Trunk_Curve`, `Frond_Fan` and `Tuft`, the same three mesh ids zone 2 and 3 use for their palms (`BuildZone2.lua:187-190`,
  `BuildZone3.lua:195-200`), zone 1 and 2 for tufts and the hub for reeds. Smooth foliage mixed with studs is the manager's pick
  (R1, direction A, 2026-11-29); the stud-texture rule of 2026-11-30 is about terrain-like pieces, and zone 7's hills are stepped,
  studded Block tiers (`BuildZone7.lua:502`, "never meshes"), its bones and rocks studded boxes. The ground outside the walls is the
  same `mk(R, "Dirt", ...)` call as zones 1-6 (`BuildZone7.lua:109` = `BuildZones.lua:144`), studded on top; from the top-down
  camera the studs are under a pixel, which is why it reads plain. PASS.
- Note, not a finding: the plan's ferns are low star-shaped tufts; the built shoulder ferns are 6-stud stems with an 8-wide fan, so
  in the capture they read as small palms (like zone 3's). That matches the kit and the plan's positions; whether it reads "fern"
  or "palm" is the manager's eye.

## 2. LEFT/RIGHT
In game the skull cliff (hero B) stands on the player's left and the ribcage (hero A) on the right, looking in from gate 7; the
mockup picture `board_view_gate.png` has them the other way. The build follows `board_plan.png` in its own frame and the six zones'
rule (odd zone: the bay at lower X, `BuildZone7.lua:85`), and lower X is on the player's right when walking +Z. So the plan and the
build agree; only the gate-view picture is mirrored.
**Recommendation: keep the build.** The plan is the spec and the pictures show the look (playbook, map mockup entry); the bays
alternate sides zone to zone, so zone 7 sits opposite zone 6's like every pair before it; mirroring means a rebuild of the room,
heroes, keep-outs and roam area and re-running the world checks, for no gain a player can see. Manager-todo line written.

## 3. The ten creatures and the panda
- Built = approved: `verification/m75-creature-models/lineup.png` puts the FBX lineup under the approved concept lineup at the same
  camera; colours, sizes and silhouettes match one for one. In the room (`z7_creatures.jpg`) they are coloured, feet down, step up
  by tier, Rex tallest with its red gloves.
- Colour families: each tier's pair reads apart (mustard / fern-berry, violet / sky, charcoal / blue, rose / forest, teal, burnt
  orange). Two greens (Munch Fern t1b, Spike Stego t4b) are two tiers and two sizes apart: fine. Body colours are not tier colours,
  as in zones 1-6 (the tier lives on chips, tags, aura and rim).
- Neon: only on Sail Back (sail edge, Rare, 1.2%), Spike Stego (plates and tail tip, Epic, 1.4%), Tower Neck (back spots, Legendary,
  0.5%) and Rex (spikes, Mythic, 1.1%); all under the guide's caps, no face glow, which is where the boards put amber. Triple Horn's
  frill dots are matte, as drawn. PASS.
- Phone read: at the capture's desktop size every creature is distinct against the dry-moss shoulders and the tar. Watch item (manager's
  eye): Swoop Ptero's sky blue and membrane white over the pale blue-grey lane and the sky.
- Aura: tier 5 and 6 auras use tier colours (M75-FR-5); the panda: FIX 2 above.

## 4. Bag 7 against 7A
`bag7_beside_bag6.jpg` beside `board_bag7.png` 7A: bone body, red band (`Tokens.bagRed`), tar cap and base, amber cubes on the faces,
crown on the cap with amber tips, one step taller (11 vs 10). Glow stays in one detail colour (8 Neon, all amber), as bags 5 and 6.
**23 parts: endorsed.** The crown is the board's one rule for "7 reads above 6 at a glance" (the top edge of the silhouette changes);
cutting it to fit the old 16-a-tier line would remove the thing that tells the tiers apart. Cost is measured: plots 912 <= 960,
worst case 184, z-fight 0 (`verification/m75-bag7-look.md`). PASS.

## 5. Stud notices
- `notice_underdog_studs.jpg`: plate blue stud plate, white heavy words with the ink outline, one stud grid, top centre clear of the
  counters; matches the HUD tiles, counters and the Huss button beside it. The three toast kinds: info = plate blue (was white),
  warn = alarm orange, good = cash green, all studded (`verification/m75-notice-studs.md`; NoticeStuds 1545 / 0). Text straight on
  the studs follows the live REL-UI-1 rule (manager, 2026-11-30). No red toast. PASS.
- The three surfaces the gui-designer left:
  - `Ui/ZoneGoal` "ZONE n READY!": the chip is a `Kit.Plate` (`ZoneGoal.lua:228`), studded by default (`Kit.lua:909-910`); READY only
    turns it green. Already compliant; confirm on screen.
  - `Ui/Hud` PlaytimeChip: built with `Kit.Chip` (`Hud.lua:1377`), which carries the quiet stud tile since M3-INT-6. Already
    compliant; its white fill is the chip's kit fill.
  - `Controllers/Feel` BossCard: a plain `Frame` with no tile (`Feel.lua:662-700`). It breaks the stud rule ("every panel, card,
    toast"), but it is Live since M3 and not an M7.5 addition: **later list**, FIX 9 above, one line.

## 6. Board Power line (code read)
`NameBoards.lua:104-148`: same SurfaceGui in studs (PixelsPerStud 50) as the name, so it shrinks with distance (world-label rule
kept, no BillboardGui, no Part). Font `Kit.Font()` (Montserrat Black, one family); number white with a 3 px ink stroke (name has 4),
the same text style as the name above it (the row's `0.38 x 0.76` share is 0.29 of the face); Power fist icon from `Icons.power`, the HUD's own (red fist, yellow burst), so the board
and the Power counter say the same thing. Size: on the 4-stud board the row is 1.16 studs = 57 px tall; icon
57 px, number 53 px (about 1.06 studs tall), under a name of up to 100 px (2 studs). Counter format `Counters.short` (12.7K, 1.2M),
the HUD's. Tokens: `C.white`, `C.ink` only. PASS; on screen UNVERIFIED (README "not looked at").

## 7. F4, the zone 7 badge (made)
- How zones 1-6 were made (`pack/concepts/higgsfield-log.md` round 3, job 28): generated in Higgsfield (`gpt_image_2_6`), one sheet of
  16 with the Brick Brawl icon sheet as the style reference, cut by `pack/ui-kit/src/cut_icons.sh` (alpha hardened, white rim grown
  outward, nothing inside redrawn), uploaded by the main session through Creator Hub (`team/assets.md` rows `HFB icon zone1..6`).
- Zone 7 made the same way: Higgsfield `gpt_image_2` (the `gpt_image_2_6` id is no longer in the catalog), 1:1, 1k, **low** quality
  (medium quoted 1.25 credits and the balance was 0.99), two references: the six cut zone badges side by side (style) and the
  skull cliff from the approved gate view (the real hero B landmark built in the zone: content). **Cost 0.5 credits (estimated 0.5,
  charged 0.5). Balance 0.99 -> 0.49.** Job `a02a7162-5359-4de1-8525-8bd6484e4b64`. One image, no retry, no text, no watermark.
- Subject: the bone stepped skull with amber eyes on a dry-moss slab with a tar edge and a small fern, in the set's cube style and ink
  outline. Cut locally the same way as `cut_icons.sh` (background flood from the corners, outline kept, 7 px white rim, framed like
  zone1-6: 256 canvas, content 13..243 x 14..241).
- Files: `assets-src/icons/zone7.png` (upload this one); source and evidence in `assets-src/icons/m75/`: `zone7_raw_higgsfield.png`,
  `zone7_ref_style.png`, `zone7_ref_skull.png`, `zone7_beside_zones1-6.png` (all seven on white, ink, ice blue and dry moss).
  Beside the six it reads as one set; the skull is a little wider than the ship and pyramid but inside the same frame.
- Judged on a board, not yet in place: the main session looks at it on the zone strip and the chip at 874x402 and 640x300 after the
  upload (icons are judged where they sit).

## On-screen checks owed (main session; UNVERIFIED until looked at)
1. After the upload: zone strip and the goal chip with zone 7 at 874x402 and 640x300: the skull badge, not a square; reads at 36 px.
2. Neon up close on Sail Back's sail, Spike Stego's plates, Tower Neck's spots, Rex's spikes: **amber, not white**. If white: set every
   `_Neon` MeshPart's `TextureID = ""` and `Color` to the amber `#F7B548` from the skin (the giant's route, `studio/SetupBosses`,
   animator-vfx), not a re-import.
3. After FIX 2: a roaming or placed panda shows the teal aura with red accent cubes, not Rare blue.
4. Zone 7 at phone size (640x300) from gate 7: lane, walls and the first creatures read; Swoop Ptero visible over the lane.
5. Board Power on a plot (the five items in `verification/m75-board-power.md`).
6. "ZONE 7 READY!" chip: green and studded.

## Only the manager's eye
- LEFT/RIGHT (keep or mirror).
- Do the shoulder ferns read as ferns or as zone 3's palms?
- The zone 7 badge (skull) as the zone's sign, and the panda sharing Champ Roo's aura.
- Motion and sound: Stomp and the Stampede, the panda's dash, Rex's fall-apart: not judgeable from stills.
