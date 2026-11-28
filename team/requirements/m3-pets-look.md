# M3-F9-1 Pet looks (art-director, 2026-11-27)

Spec: the manager's F9 (`decisions.md` 2026-11-27): "you should be able to buy pets with robux instead of creatures that
earn money. they are different benefits like extra power or damage or 2x cash or 2x speed stuff like that". Pet list,
ids and names: `m3-feedback-design.md` sections 5 and 9 (7 pets, each a game pass, up to 3 follow the player).
Look rules: `pack/style-guide.md` section 5 (creature rule, moving groups, originality) and section 3 (palette jobs).

**Block-outs are built and checked.** Every pet below exists as a buildable definition in the voxel builder's own
format, `requirements/m3-pets-look/pet_<id>.json` (written by `make_pets.py` beside it). They were run through
`tools/blender/build_boss.py` (headless Blender 5.3, nothing exported to `assets-src/`, nothing uploaded, the repo's
atlas registry untouched) and rendered:
- `m3-pets-look/blockout-sheet.png`: per pet, the portrait angle, front, side, and the 96 px icon size (bottom row).
- `m3-pets-look/blockout-lineup.png`: the seven beside Chomp Frog (a Common boss, 4 studs) and a 5-stud avatar block,
  floaters raised 1 stud.
- `m3-pets-look/card-background-test.png`: the 96 px portraits on three card colours (the pick is below).

The modeler-3d starts from these JSON files. Changing a cube is fine; changing a silhouette, a colour job, a group
name or a pivot is not (ask the art-director).

## 1. The pet rule (what makes them one family, and not bosses)

| | Bosses (section 5) | Pets |
|---|---|---|
| Cube | 0.2 to 0.41 studs by tier | **0.25 studs, every pet** |
| Height | 4 to 14 studs | **3 to 3.5 studs** (12 to 14 cubes); floaters ride 1 stud up |
| Proportions | head about a third, massive body | **head half the height or more**, body a rounded block, stubby feet |
| Corners | hard cubes | the body and head are **rounded blocks**: every box edge trimmed one cube (`rbox` in `make_pets.py`) |
| Face | angry brow, white eyes with ink pupils, open mouth, square teeth | **no brow, no teeth.** Eyes 2 x 2 ink with one white glint cube top-outer; a small ink smile (2 cubes, corners up) or a snout/bill in its place; one blush cube under each eye |
| Eye on a dark patch | n/a | reversed: white 2 x 2 with one ink pupil (badger); or the patch with one white glint (panda) |
| Fists | every boss punches with oversized fists | **no fists** except where the benefit is the fists (badger's gloves, mole's flexed paws) |
| Colour | 3 or 4 body colours, matte, scattered shades | the same: 2 or 3 close shades scattered, one accent that says the benefit, matte; Neon only on named parts |
| Motion | snappy fight moves | friendly loops only: hop or hover, one idle tell, never a fight move |

**The benefit tell.** Every pet carries its benefit as one big part, using the colour that already means that thing
in this game (style guide section 3), so the pet reads as its card at 96 px and from behind a running avatar:

| Benefit | Tell part | Colour, and its existing job |
|---|---|---|
| 2x Power | both arms up in a flex, red sweatband | Huss red: your punch (the Power plate) |
| 2x Cash | wings made of bills | Cash green: earned cash |
| Speed (Fast Carry, 1.25x run) | rocket on the back, goggles | flame Neon in arrow yellow / lava orange |
| 1.5x damage | two big boxing gloves up in guard | Huss red: the gloves on every avatar |
| +2 hearts | a cube heart standing on its back | Huss red: the hearts |
| Wider perfect zone | a square ring turning at its waist | Flash yellow: the timing band and a Perfect |
| +4 h pad cap | a little safe with a door | slate safe, gold handle, cash green inside |

Red stays the punch: the three red pets are exactly the three punch benefits (Power, damage, hearts). No red button,
plate or panel is added.

## 2. The seven

Ids, names and benefits are the designer's. Sizes are from the built block-outs (Roblox X wide, Y tall, Z deep).
Triangles: atlas route, hidden faces removed, all groups.

| Id | Name | What it is (what says the benefit) | Follow | Size (studs) | Grid (cubes, x y z) | Tris |
|---|---|---|---|---|---|---|
| `pet_power` | Muscle Mole | plum mole, big pink nose, red sweatband, both arms raised in a double-biceps flex with pink paws above its head | hop | 4.5 x 3.0 x 2.0 | 18 x 8 x 12 | 1,620 |
| `pet_cash` | Penny Pig | round pink pig, wide pale snout, folded ears, small curly tail, two stepped wings of cash-green bills | hover | 4.0 x 3.25 x 3.25 | 16 x 13 x 13 | 1,604 |
| `pet_zoom` | Rocket Duck | turquoise duck, long orange bill, ice-blue goggles pushed up on an ink strap, a white rocket with ink fins on its back, flame below | hover, leaning forward 10 deg | 2.5 x 3.5 x 3.25 | 10 x 13 x 14 | 1,612 |
| `pet_brawler` | Brawl Badger | warm-grey badger, white face and crown stripe, dark eye bands, two big red boxing gloves with white cuffs up in guard | hop | 3.0 x 3.25 x 2.5 | 12 x 10 x 13 | 1,488 |
| `pet_guard` | Heart Hedgehog | low dome of brown stepped spikes, tan face, pointed snout with ink nose tip, a red cube heart standing on its back | hop (low, short hops) | 3.0 x 3.25 x 3.75 | 12 x 15 x 13 | 1,736 |
| `pet_focus` | Zen Panda | white panda sitting cross-legged, paws together in its lap, tilted eye patches, ":3" smile, a flash-yellow square ring at its waist | hover, seated | 3.5 x 3.25 x 3.0 | 14 x 12 x 13 | 1,676 |
| `pet_vault` | Vault Hamster | caramel hamster, dark back stripe, puffed cheeks, cream muzzle, hugging a slate safe (gold corners, white dial, gold handle) | hop | 3.0 x 3.25 x 3.0 | 12 x 12 x 13 | 1,548 |

Silhouettes, each different filled solid black (checked on the front and side views of the sheet): the mole is a
**W** (arms up), the pig a ball with two **side flags**, the duck a **long beak in front and a rocket behind** (side
view), the badger a block with **two big squares in front**, the hedgehog a **low spiky dome with a heart on top**, the
panda a **triangle cut by a wide flat ring**, the hamster a **round head over a box**. Main colours never repeat:
plum, pink, turquoise, warm grey with red, brown, white with ink, caramel with slate.

### Notes per pet
- **Muscle Mole:** eyes stay the family 2 x 2 (moles have tiny eyes; this one is a pet). The sweatband is the head's
  top front row all round. Paws are pink, never red (red is the band only).
- **Penny Pig:** not a piggy bank: no coin slot, no cork, no stand. The bills are the wings, a lighter green stripe
  across each, a dark-green tip.
- **Rocket Duck:** turquoise, never yellow and never white (keeps it away from the rubber duck and from known cartoon
  ducks). Flame cubes `flame`/`flameCore` are Neon (Studio setup, like the drake's `lava`).
- **Brawl Badger:** fur is warm grey so it never reads as a second panda; the gloves carry the pet.
- **Heart Hedgehog:** brown and tan, on four feet, low: nothing like the famous blue upright hedgehog. Spikes are three
  shades scattered plus loose tip cubes, as in the JSON.
- **Zen Panda:** no clothes, no bamboo, no belt. The ring is Neon flash yellow (`ring`), the only glow on it.
- **Vault Hamster:** caramel with a dark back stripe, not orange-and-white (keeps it away from the famous cartoon
  hamster). The safe is part of `Body`; only its door moves.

### Front and side block-outs (generated from the JSON; the JSON wins if they ever differ)
Read: front seen from in front of the pet (`x` left to right on the page), side seen from the pet's left (front of the
pet on the page's left). `.` is empty. Letters are palette names, keyed per pet.

```
### pet_power  key: B=band, b=belly, L=blush, F=fur, f=fur2, I=ink, P=pink, p=pink2, W=white
z11 .....FFFFFFFf.....   ..fFffF.
z10 PpPpBBBBBBBBBBpPpP   .BBPpPBB
z 9 pPpPFfWIFFIWfFPpPp   .fFpPpFF
z 8 PpPpFfIIPPIIFFpPpP   PFFPpPFf
z 7 .fF.FLfIPPIFLF.Ff.   PLFFfFff
z 6 .Ff.fFfFIIFFFF.fF.   .FFFFfFf
z 5 .fF..fffFffFF..Ff.   ..FFfFF.
z 4 ..fFf.FFFFFF.fFf..   ...FfFf.
z 3 ..FfFFfbbbbfFFfF..   ..fFFfff
z 2 .....FFbbbbff.....   ..ffFFfF
z 1 ......fFfFFF......   ...FfFF.
z 0 ......PP..PP......   ..PPP...

### pet_cash  key: B=blush, C=cash, c=cash2, A=cashDark, I=ink, N=nostril, P=pink, p=pink2, S=snout, W=white
z12 ...p........p...   ..p..........
z11 ...pp......pp...   ..pp.........
z10 CC..PPPPppPP..CC   ..PPPPC......
z 9 CA.PpWIPPIWpP.AC   .pPpPPC......
z 8 .CCPpIIPPIIPPCC.   .PPPPpC......
z 7 .ccPppPPPPPPPcc.   .PPPPpc......
z 6 .CCpBpSSSSPBPCC.   SBPPPpCPPP..p
z 5 ...pPPNSSNppP...   NpPpPPPPpPP.p
z 4 ...pppSSSSpPP...   SPPPPppPppPp.
z 3 ....PppPpppP....   ..PPPPpPppP..
z 2 ....ppppPPPP....   ....PPppPPp..
z 1 .....PpPPpP.....   .....PPPPp...
z 0 ....PP....PP....   ....PP..PP...

### pet_zoom  key: B=belly, b=bill, I=bill2, F=flame, f=flameCore, i=ink, L=lens, R=rocket, T=teal, t=teal2, E=teal3, W=white
z13 .....E....   .......E.....
z12 ..WLEELW..   ..W...EE.....
z11 ..LLiiLL..   ..L.iiii.....
z10 .TWiTTiWT.   ...WTTTTE....
z 9 .EiiTTiiT.   ...iTTTTT..RR
z 8 .TbbbbbbT.   bbbTTTTET..RR
z 7 .TIIIIIIE.   IIITEEEET..RR
z 6 ..EETTEE..   ....EETE...RR
z 5 t.ttTTTt.t   .....tTTtttRR
z 4 tTtBBBBTtt   ....Tttttttii
z 3 tTtBBBBtTt   ....tTttttTii
z 2 tTTBBBBttt   ....ttttttTii
z 1 ..tTtTTT..   .....TtTTT.Ff
z 0 ..bbFfbb..   ..bbbb.....fF

### pet_brawler  key: B=belly, C=cuff, D=dark, F=face, f=fur, U=fur2, G=glove, g=glove2, L=gloveHi, I=ink, W=white
z12 .DD......DD.   ......DD..
z11 ..fffFFffU..   ....UfUU..
z10 .fDWWFFWWDf.   ...DffffU.
z 9 .fDWIFFIWDf.   ...DfUfff.
z 8 .fDDDFFDDDf.   ...DfffUU.
z 7 .fFFIIIIFFf.   ...FfffUf.
z 6 gGGLUffULGGg   ggGCfUfU..
z 5 GGGGUfffGGGG   GGGC.UffU.
z 4 GGggBBBBggGG   GGgCfUfUUf
z 3 gGGGBBBBGGGg   gggCUfffUU
z 2 ..ffBBBBUU..   ....UUffUf
z 1 ...UfUfff...   .....fUff.
z 0 ...DD..DD...   ....DDD...

### pet_guard  key: B=blush, F=face, f=face2, H=heart, h=heartHi, I=ink, S=spike, s=spike2, P=spikeTip, W=white
z12 ...HH..HH...   ..........HH...
z11 ...hhHHHH...   ..........HH...
z10 ...hHHHHH...   ..........HH...
z 9 ....HHHH....   ..........HH...
z 8 ..PPPHHPPP..   .......PP.PHP..
z 7 .PPsPPPssPP.   ......PPPSPPS..
z 6 ..SfFFFFFP..   ....FfPSSsPSSP.
z 5 PsFWIFfIWfSP   ...WfFSsPPSsPPP
z 4 PSfIIfFIIFsP   ...IFFsSSPsSPS.
z 3 .SFffIIFFFP.   IffFFFPSSsPSSSP
z 2 .PfBFffFBFS.   .ffBFFSPsSSPss.
z 1 ..SFFFfFFs..   ....FfsSSPsSS..
z 0 ..ff....ff..   .....ff...ff...

### pet_focus  key: D=dark, I=ink, P=pad, R=ring, W=white, w=white2
z12 ..DD......DD..   .....DD.....
z11 ...WwWWwWWW...   ....WwwW....
z10 ..WDDWWwwDDW..   ...DWWWwW...
z 9 ..WDWDWWDWDw..   ...DwWWWW...
z 8 ..wWDDIIDDWW..   ...WWWwWw...
z 7 ..wWWIWWIWwW..   ...wWWwww...
z 6 ...wWWwWWww...   ....wWwW....
z 5 ..DDWWwWWWDD..   ...DDDDw....
z 4 RRRRRRRRRRRRRR   RRRRRRRRRRRR
z 3 ..DDwDDDDWDD..   ..DDDDDww...
z 2 ..DDWDDDDWDD..   ..DDDDDwW...
z 1 ..DDDDDDDDDD..   ..DDDDDW....
z 0 ..PPDDDDDDPP..   ..PDDDD.....

### pet_vault  key: B=blush, C=cash, c=cream, D=dial, d=door, F=fur, f=fur2, H=handle, I=ink, P=pink, S=safe, s=safe2, T=stripe, W=white
z12 .fP......Pf.   ........ff..
z11 ..FFFTTFFf..   ......fFff..
z10 .FFWIFFIWFF.   .....FFFFFf.
z 9 .FfIIFFIIfF.   .....fFfFFF.
z 8 FfBfcPPcFBfF   .....BFfFff.
z 7 fFffcIIcFFFf   .....FfFffF.
z 6 FfFHSsSSHFfF   ..HHHHFfFf..
z 5 .FFsdDDdSFF.   DdSFFF.fFFf.
z 4 .FFSdIDHsFF.   DHsFFFFfFffF
z 3 ..FsddddSF..   .dSsSsfFFFff
z 2 ..FHsSSSHf..   ..HHHHffFFfF
z 1 ...fFTTFF...   .......FfFF.
z 0 ...PP..PP...   ......PP....
```

## 3. Moving groups and idles

Same route as the bosses: one mesh per group, rigid, moved by tweening group pivots in code (style guide section 5,
"How a cube boss moves"). Pivots are in the JSON (`groups`), in cube units, Blender axes (the builder's convention:
Blender `(x, y, z)` -> Roblox `(-x, z, y)`, front = Blender -y). Groups reuse the boss names so the move code can share
helpers. The whole model's pivot is the middle of the feet (floaters: the middle of the base).

| Pet | Groups | Tell group and its idle (animator-vfx owns timing; these are the look) |
|---|---|---|
| pet_power | `Body`, `Head`, `FistL`, `FistR` (pivots at the shoulders) | FistL and FistR take turns: a flex pump, 15 deg about the forward axis, every 2 s |
| pet_cash | `Body`, `Head`, `WingL`, `WingR` (pivots at the wing roots) | wings flap in two snapped poses every 0.25 s (like the flyer's beat, slower) |
| pet_zoom | `Body`, `Head`, `Sig` (rocket, pivot where it meets the back) | rocket shakes 1 deg at 12 Hz; flame Neon cubes flicker by scale 0.8 to 1.1; on a sprint of the owner the flame scales to 1.3 |
| pet_brawler | `Body`, `Head`, `FistL`, `FistR` (pivots at the glove cuffs) | a jab triplet every 3 to 5 s, 0.08 H out, on the rhythm of the manager's "huss huss huss" (style guide idle); in a fight it cheers by raising both gloves |
| pet_guard | `Body`, `Head`, `Sig` (heart, pivot at its base) | heart beats: scale 1.0 -> 1.15 -> 1.0 twice, every 1.2 s |
| pet_focus | `Body`, `Head`, `Sig` (ring, pivot at the panda's centre line) | ring turns slowly, one turn every 4 s, about the vertical axis |
| pet_vault | `Body` (safe included), `Head`, `Sig` (safe door, pivot at its hinge, the pet's right front edge) | door swings open 70 deg in 0.15 s every 5 to 7 s, shows the cash green inside for 0.6 s, snaps shut |

**Follow:** about 4 studs behind and to the side (designer). Hop pets: a hop of 0.5 studs in 0.3 s each step of the
owner's run, still when the owner stands, Head bobs the other way. Hover pets: 1 stud up, a 0.15-stud Sine bob on
1.4 s, lean 10 deg into the direction of travel (the duck always leans). In a fight they sit or float beside the
player and cheer (dressing only). The head is never scaled; the body squash stays within 0.9 to 1.1.

## 4. Triangle budget (proposal: 1,800 per pet, all groups)

- **Target 1,600, hard cap 1,800 triangles per pet** (atlas route, hidden faces removed, one mesh per group, 3 to 4
  meshes). Built block-outs: 1,488 to 1,736. All seven fit.
- Why it is cheap enough: the worst case in view is **8 players x 3 followers = 24 pets = at most 43,200 triangles**,
  about 6.5 Chomp Frogs (6,584 each as built). Up to 4 more owned pets per plot stand still on the plot (designer 5.3):
  draw those only within 150 studs, like placed bosses, with no idle.
- Why not lower: the face needs the 0.25 cube (eyes 2 x 2 = 0.5 studs, readable at 4 studs behind an avatar and at 96
  px). A 0.33 cube would halve the triangles but lose the glint and blush, which are what make them friendly.
- Draw calls: 3 to 4 meshes per pet, all on one shared texture (below), Neon parts separate as for bosses. The
  performance-optimizer measures 24 followers plus the M3-41 set on a phone; if it is too much, the first cut is
  other players' pet idles beyond 60 studs (stand still), not the models.

## 5. Colour tokens and the texture

- **The boss atlas is full.** `tools/blender/atlas_cells.json` holds 57 of 64 cells; the pets need 49 new colours.
  Pets get **their own atlas `pet-atlas.png`** (256 x 256, 32 px cells, same 12% darker edge) with its own registry
  `pet_atlas_cells.json` (`TEAM CALL` M3-F9-1c). `build_pet.py` should pass the registry path and the output name
  instead of the hard-coded ones in `build_boss.cell_registry` / `write_atlas`. Pet colours do not enter the boss atlas.
- Model colours live in the JSON palettes (as for bosses; they are in `tools/`, outside `src/`, so the skin rule holds).
- **New tokens for `Skins/brickbrawl/Tokens.lua`** (the gui-designer adds them; the skin check must still pass):
  ```lua
  petCard = hex("#D8E9FF"), -- the smooth ground behind a pet portrait (Pets screen, pass cards)
  pet = { -- Neon parts set at Studio setup (Color of the Neon part), like the drake's lava
      zoomFlame = hex("#FF8A1F"), zoomFlameCore = hex("#FFD84A"), -- = zone5.accent, arrowYellow
      focusRing = hex("#FFF36B"), -- = flashYellow (the timing band, a Perfect)
  },
  ```
- Names reused from the guide inside the palettes: Huss red `#E02A2A` (sweatband, gloves, heart), Cash green
  `#2FB341` (bill wings, safe inside), Shop gold `#FFC21A` (safe handle and corners, an object colour as icons are
  allowed), Flash yellow `#FFF36B` (ring), zone 1 dark `#5C6BA8` (safe), zone 3 plank `#8A5A3C` (spikes), zone 4 ice
  `#9FD8F5` (lenses), zone 5 lava `#FF8A1F` and arrow yellow `#FFD84A` (flame).

## 6. Pets screen portraits

- **Same framing as the boss portraits** (`tools/blender/render_portraits.py`): orthographic, azimuth 24 deg, elevation
  10 deg, bounding box framed square with a 10% margin, transparent background, 256 px and 512 px (`@2x`), sun 3.6,
  world 1.3. Pose: rest pose with the tell at its show pose (pig wings at the top of the flap, hamster's door open
  35 deg showing green, ring included, flame at 1.0). Floaters rendered without their hover offset.
- Files: `assets-src/renders/pet_<id>_portrait.png` and `@2x` (M3-F9-2).
- **Card ground: `petCard` `#D8E9FF`, smooth (no stud tile), 2 px ink outline, radius 4**, the render on top, the same
  build as the boss card on its tier colour. Pets have no tier, so no tier chip and no tier colour. Picked from three
  candidates in `m3-pets-look/card-background-test.png`: light gold muddied the hamster and hedgehog and the ring;
  panel grey flattened the pig and badger; light sky kept every pet and the yellow ring clear (`TEAM CALL` M3-F9-1b).
  The pass card around it stays as the kit says (panel grey, name, one line in a white well, gold price button).
- Real models only (manager's rule): the Pets screen and the shop's Pets band show these renders, never generated
  pet art.

## 7. For the modeler-3d (M3-F9-2)

1. Build from `requirements/m3-pets-look/pet_<id>.json` with `build_pet.py` (a wrapper on `build_boss.build_all`
   with the pet atlas). Keep ids, group names, pivots and palette names.
2. Neon at Studio setup: `flame`, `flameCore` (duck), `ring` (panda). Nothing else glows; faces never Neon.
3. Check per pet: triangles under 1,800; size within 0.25 studs of section 2; portrait reads at 96 px on `petCard`.
4. Deliver the renders above plus one sheet of all seven at the portrait angle for the art-director's review
   before import (M3-F9-3).

## Unverified, and who checks it
| What | Who | How |
|---|---|---|
| Pets read at 3 studs behind a running avatar on a phone | art-director (Look, M3-23) | main session screenshot, phone viewport, default camera |
| 24 followers plus plot pets hold the frame rate on a phone | performance-optimizer (M3-41) | the M3-41 set with 8 x 3 pets |
| The idles feel friendly, not busy | the manager's playtest | motion can't be judged from stills |
| No pet brings a known character to mind | the manager | look at `blockout-sheet.png`; the originality notes in section 2 say what was steered away from |

Patterns and rules applied: style guide sections 3 and 5 (palette jobs, creature rule, moving groups, originality);
art-director playbook "A small palette where every color has a job" and "Judge icons where they will sit; the game's
own renders first" (portraits checked at 96 px on candidate cards).
