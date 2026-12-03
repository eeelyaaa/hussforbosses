# M75-MOVES evidence (animator-vfx, 2026-12-02 night)

STATUS: CODE WRITTEN, NOTHING RUN. The Studio lock was held by others all night (queue of 6); per the coordinator the acquire was not held. Every row below is UNVERIFIED until the merge agent runs the list at the end. Only the Blender box measurement ran.

## Ran
- Headless Blender 5.3 (`tools/blender/m75_boxes.py`, scratch bounds): every FBX of `assets-src/models/m7/` read, per-group boxes (neon pieces merged into their group) -> `Shared/Moves/_geo7.lua` (pivots from the groups.json, boxes, feet, lie, back, hind, guard). Every leg group stands at floor 0.0; hips are at the leg-body seam.

## Built
- `Shared/Moves/_geo7.lua` (new, merged into Geo.creatures by `Moves/init.lua`), `_z7.lua` (helpers), `sig/z7_t1, t1b, t2, t2b, t3, t3b, t4, t4b, t5, t6, sp_scrap`.
- Personality moves as the briefs: Nip Raptor two snaps + foot scratch (idle) and snap-snap + jab; Munch Fern chomp, double leaf slap, hops, shivering hits; Bonk Dome paws/charge/headbutt + dizzy wobble (stars = puff cubes); Swoop Ptero fold, dive, face-plant; Club Tail one full spin + club swing (yaw ends at 360); Sail Back sail pops + flashAt before each attack; Triple Horn frill-shield wind-up then ram; Spike Stego body rattle then tail whip (yaw sweep); Tower Neck rear and hammer; Rumble Rex jab that cannot reach, looks at arms, headbutt, 0.8 s fall-apart defeat into a pile with one waving glove; Rascal Ringtail bigScary (1.7 s), dash loop, slap (impact 0.18), shadowBox, tail sway.
- `Controllers/Stampede.lua` (pack of z7_t1, V behind the carrier, speed lines, scatter, PACK LOST world label in studs), `Controllers/PandaMoves.lua` (new, not in the brief's file list: Big Scary every 14 s, PandaRun dash/slap/dash home, shadow-box on `bossDefeated`).
- `Controllers/Feel.lua`: Big Stomp slam (shake/haptic fade with distance, dust, ring, print flash, near-miss), Rex collapse, zone literal 6 -> `Config.Zones.count()`. `Config/Feel.lua`: rows stompSlam, stompNear, rexCollapse, table `Feel.M75`. `Skins/*/Effects.lua`: puff rows for the ten.
- Checks: `studio/checks/Z7Moves.lua`, `M75Feel.lua`.

## Run list for the merge agent (one Studio turn, after a sync, edit mode)
1. `checks/Z7Moves.lua` (expect INFO lines for stand-in rows), 2. `checks/M75Feel.lua`, 3. regressions `MovesM6`, `MovesM6Real`, `FightBackFx`, `Feel`, `FeelM6`, `M7Feel`, `GiantFeel`; six-zone ones with the Live flag set.
Likely first-run fixes: Rex defeat pile heights (`E3`), leg-walk plant fractions (`E2`), `Moves.check` of Munch Fern hit lengths.

## Measured / assumed cost
Not measured. Pack triangles: Nip Raptor 3,648 each; own pack 3 = 10.9 k, worst scene (own + two packs of 2) 25.5 k. Stomp: 1 snapshot read per 33 ms, <= 9 pooled parts per slam.

## On-screen checks owed (main session)
Zone 7 lane at 874x402 and 640x300: the shadow still reads while a slam's ring and flash play; shake strength at 10 / 60 studs; pack of three runs behind a carrier and scatters with PACK LOST over the boss (shrinks with distance); each of the ten fights once for its signature; Rex's pile and glove wave; panda Big Scary, dash/slap/home on a collect.
