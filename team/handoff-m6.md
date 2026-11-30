# Huss for Bosses: M6 ready for your playtest

Written 2026-11-30 by the producer, from the records only. Game repo HEAD `7d25d2b` (local, nothing pushed, working tree
clean at writing). The place was last saved to Roblox 06:58:50 on 2026-11-30.

**Read this first.** M6 as planned had a final gate (G3, rows K1-K29 and S1-S18) and four quality reviews (Friction device
half, Friction flow half, Feel review, Look review). None of them ran. What ran instead: G1 (wave 1) and G2 (wave 2) integration
gates, PERF-H and PERF-F, and the orchestrator's looks, each recorded. There is no `verification/m6-gate-run.md`. The M6
security review of the new server paths has not run either (slot in `two-device-checklist.md`). So pass 5 (your playtest) is
reaching you before passes 2, 3 and 4 were run as planned. Details under "Known gaps".

## 1. What you asked for, and what was done

Statuses: DONE / DONE, not looked at on screen / PARTLY / NOT DONE. "Not looked at" means a record shows scripted checks or
real-play measurements but no person or orchestrator looked at it on screen. Nothing here has been heard or felt by anyone.

| # | Your words (2026-11-29) | Status | What happened | Record |
|---|---|---|---|---|
| 1 | "if you research enough" (roautomation.dev as a pointer) | DONE | Research written first, then mockups. | `requirements/m6-map-research.md` |
| 2 | Mockups with Higgsfield/FigCraft of parts of the map, then build from them | DONE | 10 mockups, 6 boards and a contact sheet; you picked from it. 10.0 credits. | `requirements/m6-map-mockups.md`, `requirements/m6-map-mockups/` |
| 3 | "I strongly dislike the map ... decorations ... super blocky. no life" (layout stays) | PARTLY | Hub, plots, zones 1-6 and skyline rebuilt from the picked mockups; every build check passes (WorldHub 25/0, Z1 20/0, Z2 18/0, Z3 20/0, Z4 19/0, Z5 19/0, Z6 20/0, Sky 14/0); layout frozen. Orchestrator looked at entry views in edit mode and accepted. Partly because: hub centre view is 81-88k triangles against the 70k line, skyline models 22,730 against 9,000, nothing was walked and judged in play, and ambient motion was seen only by probes. | `verification/m6-b-hub.md`, `m6-b-z1.md` ... `m6-b-z6.md`, `m6-b-sky.md`, `m6-perf-h.md`, `m6-perf-f.md` |
| 4 | "for direction do all A. feel free to include some b extras a couple" | DONE | All A. Three B extras taken: pennant swags, wall windows with colour band, voxel skull panel on the zone 3 gate. Looked at in edit mode for zone 1 and zone 3. | `decisions.md` (R1-a, R1-b, M6-A3-11) |
| 5 | N1 line stretching across the screen in the tutorial | DONE, not looked at on screen | Cause found and fixed (dim cells placed by whole-pixel Offset). Measured 0 seams on 555 + 2,143 frames in real play. Nobody looked at it on screen. | `verification/m6-playtest-bugs.md` |
| 6 | N2 softer wind, nice background music | DONE, not looked at on screen | Wind 6 dB softer; free Creator Store music added. Nobody has heard it. | `verification/m6-au1-audio.md`, `m6-g1-gate.md` |
| 7 | N3 tutorial does not re-highlight the Huss button after stepping off the pad | DONE, not looked at on screen | 5 of 5 returns to the pad re-highlight in real play. | `verification/m6-playtest-bugs.md` |
| 8 | N4 buttons split into two columns, left and right | DONE | Three tiles left, three right on phones (looked at on the iPhone 17 Pro emulator and accepted). 640 x 300 and the ring passing over the bottom right tile were not looked at. | `verification/m6-g1-gate.md`, `m6-ui-fix1.md`, `decisions.md` (M6-ORC-HUD) |
| 9 | N5 show each boss's level above it on the base | DONE, not looked at on screen | "LV n" and name label in studs, shown within 70 studs. Its plate look depends on a patch in `Controllers/Base` that the records do not confirm was applied. | `verification/m6-playtest-bugs.md`, `m6-ui1-screens.md` |
| 10 | N6 invite friends, verify it gives cash | DONE, not looked at on screen | The reward path works by numbers in Studio; the card now says both sides and "Rewards on the way: n". A real invite can only be proven in a published game. | `verification/m6-playtest-bugs.md` |
| 11 | N7 day-7 boss unique and crazy | DONE, not looked at on screen | Champ Roo, a boxing kangaroo with a joey that jabs "huss huss huss". Day 7 grants it; claim checked in real play (25/0). Its level is capped by the highest zone you have beaten (3 / 6 / 10 / 13 / 16 / 20; M6-ORC-ROO): the panel says "Beat <zone> to unlock more levels" at the cap and "Level a / cap" under it (checked by script; not looked at on screen). Seen in the review place; the day-7 card and the reveal were not looked at. | `requirements/m6-design.md`, `verification/m6-d7-1-special.md`, `m6-g1-gate.md` |
| 12 | N8 after the tutorial, "gain power and beat a..." cut off and did not let you go farther | PARTLY | The cut-off toast did not reproduce at any size. Added a guide arrow after the tutorial (bag, then the Chomp Frog) and a 7 s next-goal toast, as the likely causes. Not proven to be the cause. | `verification/m6-playtest-bugs.md` |
| 13 | N9 wind only on the lane; lobby music differs from corridor music | DONE, not looked at on screen | Hub plays one track, lane and zones another, crossfade at the gate, wind only while running on the lane. Both ids load (G1). Re-entry position and the sound itself are unheard. | `verification/m6-au1-audio.md`, `m6-g1-gate.md` |
| 14 | N10 punching bag hit effect, small shake, chained husses amplify | DONE, not looked at on screen | Flash, shake and swing by grade; chain amplifies up to chain 6. | `verification/m6-fe1-feel.md` |
| 15 | N11 rare rush card had no image | DONE, not looked at on screen | Cause was stand-ins. All 36 creatures plus the special now have models (0 stand-ins) and a silhouette fills any empty picture. Cards not looked at. | `verification/m6-cr-s3-batch-c.md`, `requirements/m6-hud.md` |
| 16 | N12 is there no way to sell a boss | DONE, not looked at on screen | SELL $X on the placed boss's panel: two taps for ordinary bosses, hold-to-sell for precious ones. Sell sound is the cash sound (no sell-specific sound). | `verification/m6-playtest-bugs.md` |
| 17 | N13 zone entering card a bit smaller (asked again 2026-11-30: "smaller thing on the top ... percentages bottom right ... only on first visit") | DONE, not looked at on screen | Redesigned (M6-ZS): a small strip at the top centre on every entry (name, hazard, Power line, your Power; one line on repeats) and the odds panel at the bottom right on a zone's first visit only (saved zonesSeen). No button, no dim. ScreensZoneCard 872/0 on 5 sizes (old card 121 FAIL); text-only lines transparent (manager rule 2026-11-30). | `verification/m6-zone-strip.md`, `requirements/m6-zone-strip/` |
| 18 | N14 scorpion animations amazing; keep that quality | DONE, not looked at on screen | The scorpion walk is the reference: every creature has a trailing part that lags in the walk, feet planted by corner. Checks pass (MovesM6 438/0). Motion judged by nobody on screen. | `verification/m6-mo-fix1.md`, `m6-cr-s2-batch-b.md`, `m6-cr-s3-batch-c.md` |
| 19 | N15 hits on you need more than a glass sound, more for bigger and rarer bosses | DONE, not looked at on screen | One weight 1-4 (size, tier, rarity, Titan) drives shake, kick and 1-4 sound layers; the glass sound stays 12 dB under. Unheard and unfelt. | `requirements/m6-design.md`, `verification/m6-fe1-feel.md`, `m6-au1-audio.md` |
| 20 | N16 button look too much on some things | PARTLY | Only the HUD tiles were toned down. The art director's full list of where the look is overused (A-2) was never written; the other buttons were already on the quiet tile. | `requirements/m6-hud.md`, `decisions.md` (UI-1 call 3) |
| 21 | Blocker 1: steal items, "fix it please" | DONE | Long Lock, Quick Hands, Iron Grip, Instant Shield, Shield Breaker all read Offsale afterwards. | `verification/m6-dashboard.md` |
| 22 | Blocker 2: re-upload on the group account | DONE | Group route found (Studio Default preset, group creator). 14 old models re-imported plus all new ones; 206 of 206 mesh and texture ids read as group-owned by `GetProductInfo`. The group's inventory page was not re-read. | `verification/m6-model-import.md`, `m6-g1-gate.md` |
| 23 | Blocker 3: pet passes, "whatever you recommend" | PARTLY | Four new passes created at 299 / 249 / 199 / 149; three old ones renamed. Rocket Duck stayed at 149; the recommendation was 199. See contradiction 1. | `verification/m6-dashboard.md` |
| 24 | Blocker 4: music, "whatever is free on roblox" | DONE, not looked at on screen | Two free Creator Store tracks, referenced not uploaded; Higgsfield tracks dropped. Load test passed; nobody has listened. | `verification/m6-au1-audio.md`, `requirements/m6-sound-map.md` |
| 25 | Blocker 5: "use computer use if you need to" | DONE | Used (through your Chrome) for the dashboard and uploads. | `verification/m6-dashboard.md`, `m6-uploads-1.md` |
| 26 | "use the defaults" -> the other 30 creatures get modelled | DONE, not looked at on screen | 30 creatures in three batches, all in the game, 0 stand-ins. Stills of all 38 looked at; motion and effects not. | `verification/m6-cr-m1-models.md`, `m6-cr-m2-models.md`, `m6-cr-m3-models.md`, `m6-cr-s2-batch-b.md`, `m6-cr-s3-batch-c.md` |
| 27 | "put all the modeled bosses in one place so i can review them and their animations" | DONE | Review place at Z -400 with all 38 creatures cycling their moves; hold E / next F. Looked at in stills at G1, G2 and CR-S3. Name plates were broken (size 0) and fixed at the PERF-F look. | `verification/m6-g1-gate.md`, `m6-cr-s3-batch-c.md`, `m6-perf-f.md` |

Count: 8 DONE, 15 DONE not looked at on screen, 4 PARTLY, 0 NOT DONE.

Planned for M6 and not done (not your asks, but they were in the plan): A-2 button-look list, AU-2 point sounds for the new
map life, the four quality reviews, G3, the L5/L6 icons, and board rows AF-8 to AF-12 (not recorded as done).

## 2. How to look at it (about 15 minutes)

Setup, in Studio with the place open: Test tab, Device, a phone (874 x 402; try 640 x 300 later). Before Play set Workspace
attributes `HFB_SaveOff = true` and `HFB_TutorialReset = true`, so your real profile is never touched. Clear both when you stop.
Hook names are in `test-hooks.md`. The agents' checks arm `HFB_AgentGuard` for 30 minutes: if your join shows a temporary
profile, that is why.

| Min | Step | What to do | Judge (agents cannot) |
|---|---|---|---|
| 0-2 | Fresh look at the hub | Play. Stand at spawn, turn slowly, look down the lane and at your plot. | Does it read as alive and not blocky? Is anything moving that should? Does anything look wrong or out of place? Is the pace of the wind in the trees right? |
| 2-5 | Tutorial | Follow it to the end. Step off the pad and back on once. Watch the dim at screen edges. | No line across the screen (N1); the Huss button lights again (N3); the last toast reads fully and the arrow leads on (N8). Is it still clear? |
| 5-7 | Bag | Tap on the ring several times in a row. Then miss once. | Flash, shake and swing grow over a chain and reset on a miss (N10). Too much or too little? Does the hit sound match? |
| 7-10 | Zone 1: fight and carry home | Walk the lane. Fight the Chomp Frog or a roamer. Let a hit land. Carry the boss home past the hazard. | Hits on you: heavier for bigger bosses than the old glass sound (N15)? Wind only while running (N9)? Lobby and lane music differ and change at the gate (N2, N9)? Do the new creature walks and attacks look good (N14)? |
| 10-11 | Sell a boss | At your plot, tap the boss, then SELL. Try a bought or high-level one for the hold-to-sell card. | Easy to find (N12)? Is the confirm right? Does the sale feel and sound like something happened? |
| 11-13 | Zones 2-6 walk | Walk the lane to the end. (`HFB_GrantBoss z6_t1,to=2` or a carried boss helps you feel the path.) | Does each zone look different and alive? Anything floating, stuck on the path, hiding the way, or popping in at a gate? The zone card smaller (N13)? The two HUD columns reachable by thumbs (N4)? |
| 13-14 | Day-7 boss | Set `HFB_Day7Show` to `card`, open Rewards; then `claim`. Place Champ Roo. | Does it read as "unique and crazy" (N7)? The teal card and reveal; its panel line "EARNS LIKE A ZONE n EPIC". Upgrade it to its cap: is "Beat <zone> to unlock more levels" something to look forward to? |
| 14-15 | The review place | Hold E on the go pad at the hub's front-left (X 21, Z 227, behind plot 1's fence); you land at the line at Z -400. At each yellow stand: E holds a move, F goes to the next. Hold E on the return pad to go back. | Each creature: does the walk read, does the trailing part lag, do hits and the signature land, anything sinking into the floor? Which creatures should be redone? |

Things only you can judge: whether it is fun, the pacing, every sound (music, wind, heavy hits, bag hits, sell), the motion
of each of the 38 creatures, the HUD feel under your thumbs, and the map against the mockup you picked. The listening page for
the music and hit candidates is `assets-src/audio/m6/candidates/index.html` (one letter per slot); in-game picks are marked
`team pick` in the sound map.

Questions to answer after the playtest (from the records):
- Is hit weight 2 a big enough step from weight 1 on a phone? Is the knock-back welcome? Is chain 6 on the bag rewarding or too much? (`m6-fe1-feel.md`)
- Does the glass sound (`heart_break`, slot 000a) go entirely, or stay under the heavy layers? (`decisions.md`, M6-AU-0)
- Keep Champ Roo, or one of the two other concepts (Boombox Kong, Jackpot Mimic)? Its gloves are Huss red; gold if it reads as an avatar.
- Phones show the Huss ring's start circle over the bottom right tile. Accept, or narrower right tiles? (M6-ORC-HUD)

## 3. Every TEAM CALL of M6

Newest decisions are not first; rows follow the order in `decisions.md`. "Reverse" says what changing it costs. Where a call
sits in a record file instead of `decisions.md`, the file is named.

| Id | Decided | Why | Reverse |
|---|---|---|---|
| M6-PL-1 | One review stop (R1), at the mockups; world build waited for the pick. | Don't rebuild the world on a guess twice. | Done and past. |
| M6-PL-2 | Mockups are edits of our own captures, one reference each. | Keeps the real layout in every picture. | Past. |
| M6-PL-3 | World budget raised: hub 70k, zone room 55k triangles (were 60k / 45k). | Round shapes cost triangles. | One table in `m6-plan.md`; the shapes would need cutting. |
| M6-PL-4 | M5's PERF-2 moved after the hub rebuild. | Don't measure decoration about to be replaced. | Past. |
| M6-PL-5 | Zones built one at a time with a look before the next. | Catch a bad recipe once. | Past. |
| M6-PL-6 | Hub: own calm music, no wind. Lane and zones: more intense track and softer wind, only while running. | Reading of N2 and N9. | `Config.Audio`. |
| M6-PL-7 | One hit weight (1-4) drives feel and sound. | One source for N15. | One Config table. |
| M6-PL-8 | 30 creatures in three batches by zone pair. | Lessons from one batch reach the next. | Past. |
| M6-PL-9 | Boss selling built only if the bug pass found none. | No new systems unasked. | Past (it was built as the smallest version). |
| M6-A1-1 | Mockups image-to-image, 10 images, 10.0 credits. | Balance 20.24 to 10.24. | Past. |
| M6-A1-2 | Two directions for hub, plot, zones 1 and 3; A only for lava and skyline. | Credit limit. | Past. |
| M6-A1-3 | Mockup files in `requirements/m6-map-mockups/`. | Task brief's path. | Move files. |
| M6-A1-4 | Zone 5 mocked from a recoloured zone 1 capture. | No zone 5 capture existed. | Past. |
| R1-a | B extras: pennant swags, wall windows with band, voxel skull panel; no more. | Your "a couple". | Each is one build row. |
| R1-b | Smooth low-poly shapes may mix with studs; small lights allowed, tested first, off at low graphics. | You picked A without answering. | Two style-guide lines; lights off by flag. |
| M6-AU-0 | Music is an APM pair from one album; `heart_break` read as the glass cue and retired from the strike event; lane wind = soft earshot loop B. | Free store music; your "glass sound" note. | Swap ids in the skin; you confirm slot 000a. |
| M6-GD1-1 | Day-7 special is Champ Roo. | The one about punching. | Switch concept before render sign-off; later costs a model. |
| M6-GD1-2 | Earns like an Epic of the owner's best placed zone, kept through rebirth, uncapped (its LEVEL is now capped by M6-ORC-ROO); `/retro` watches share at day 28. | A fixed zone-6 copy would be 21x the paper income. | `Config.Rewards.DAY7`; cap 3 placed if share over 40%. |
| M6-GD1-3 | Hit weight = clamp(1 + size + mythic + Titan, 1, 4). | Bigger, rarer = heavier. | `Weights` table. |
| M6-GD1-4 | Bag flash/shake/swing by grade and beat; chain amp 1 + 0.15 per step, cap chain 6, Auto Punch capped. | N10. | Config caps. |
| M6-GD1-5 | Sell value 20 x income; two taps for ordinary, hold 0.8 s for precious. No upgrade refund. | Mis-sell protection. | `Config.Base`. Refund would be your call. |
| M6-CA1-1 | Creature cube size and height per tier. | Same density as the six. | Per creature re-model. |
| M6-CA1-2 | Triangle targets by tier 5k-13k, not 2k (orchestrator accepted). | The six measure 6.6k-18k. | Cube size up a step per tier if PERF fails. |
| M6-CA1-3 | Bipeds and chargers get hip-pivot legs. | Feet plant. | Re-rig. |
| M6-CA1-4 | Every creature has one trailing part that lags in the walk. | The scorpion's walk you praised. | Per move file. |
| M6-CA1-5 | Batch A gets its own atlas. | Free cells ran out. | Past. |
| M6-CA1-6 | Roll Beetle tucks and wobbles; gecko spins in yaw. | A pitch sinks into the pad. | Move file. |
| M6-CA1-7 | Champ Roo keeps Huss red gloves and headband. | It is the player's own. | Gold cuffs fallback. |
| M6-CA1-8 | Special chip colour is champion teal, not gold. | Gold means Robux in the UI. | One skin token. |
| M6-BUG-1 | Tutorial dim placed by Scale on whole pixels. | Cause of N1. | Revert one function. |
| M6-BUG-2 | Controller keeps last-drawn state in the module. | Cause of N3. | Revert. |
| M6-BUG-3 | After tutorial the arrow guides to the bag, then the first boss; this session only. | Likely cause of N8. | Config. |
| M6-BUG-4 | Invite card states both sides; inbox count shown. | N6 card said nothing. | Names + one block. |
| M6-BUG-5 | Selling placed bosses on the panel; precious need server `sure`. | N12. | Remove the button. |
| M6-BUG-6 | Level label "LV n" + name, 70 studs. | N5. | `Config.Perf.PLACED.LABEL_DIST`. |
| M6-CR-M1-1..5 | Batch A atlas 512; neon parts exported separately; bear logs forward; centre cubes 2 wide, Roo gloves moved; cobra hood in two golds. Ram is 292 triangles over cap, kept. | Read and silhouette tests. | Re-run Blender builder. |
| M6-A3-1 | Build spec file is `m6-map-build-spec.md`. | Task brief path. | Rename. |
| M6-A3-2 | Kit is 27 meshes plus one ripple tile; mesh ids per area up to 14. | A round kit cannot fit 6. | Plan line. |
| M6-A3-3 | Hub gate view reduced by merging, not by cutting the look. | Keeps the picked look. | Past. |
| M6-A3-4 | Wall-top trees, vines, mounds built with each area, not the persistent skyline. | They load everywhere otherwise. | Rebuild. |
| M6-A3-5 | Critters under 1.6 studs, one part each. | Never read as a boss. | Spec. |
| M6-A3-6 | Ground cover may lie in the roam area, at most 1.5 tall, never within 21 of lane. | Life at eye level. | Builder constants. |
| M6-A3-7 | Water and lava flow by one scrolling ripple tile. | Style guide allows slow drift. | Id 0 = bob only. |
| M6-A3-8 | L3 name-board posts slimmed; L4 cuff band. | Frozen plot layout. | Builder. |
| M6-A3-9 | Zone 1 windmill rotor rebuilt to turn. | Was still in M5. | Builder. |
| M6-A3-10 | Lights: PointLight only, range 12, caps by area, off on touch and low graphics. | Phone cost unknown. | `Config.Ambient.LIGHTS_ON_TOUCH`. |
| M6-A3-11 | B extras built as listed. | R1-a. | Builder rows. |
| M6-A3-12 | Lighting targets are starting values with reverts. | Not measured yet. | Per value. |
| M6-A3-13 | Zones 2, 4, 6 signatures: palm oasis and tents; igloo camp and ice arch; crater, dome, dish. | No mockups for them. | Builder. |
| M6-A3-14 | Dropped mockup details (fence caps, bench, crossed swords, seaweed, rocket tease, others). | Cost or clash. | Builder adds. |
| orchestrator, kit import | The kit's 27 meshes imported under the group as part of the map you asked for. | Free, group-owned. | Delete scratch folder. |
| M6-LT-1 | Warm shift #FFF8EC, haze 0.7, desktop rays 0.1, zone 5 orange. | Spec values were stale. | Each has a fallback. |
| M6-AMB-1 | Distance buckets 45/85/120 at 15/8/4 Hz; 0.32 ms deadline; colliding movers refused; hinge defaults. | Cap and safety. | `Config.Ambient`. |
| M6-SAVE-FIX-1 | Plot freed by `leave()` before the final write; joiner waits up to 40 s, then a kick line. | Audit P0 A1. | Revert in `Session`. |
| M6-SAVE-FIX-2 | Only products refused while not saving; passes still prompt. | Roblox owns passes. | `Shop`. |
| M6-SAVE-FIX-3 | Prices from `GetProductInfo` in their own read-only remote; skin list as fallback. | Audit A3. | One file. Two-region test decides. |
| M6-KIT-1 + rejection | Kit v1 rejected at the look (faceted lumps); redone on Opus as KIT-1b, about 12k triangles for one of each. | Not the round shapes in mockup A. | Past. |
| M6-CT1-1 | Special parses as zone 1 tier 4, rarity `special`, outside the 37. | No nil rows. | Ids. |
| M6-CT1-2 | Save v5 with a no-op step. | Older servers answer `newer`, not `invalid`. | Rollback note: don't publish older code once M6 is live. |
| M6-CT1-3 | Day-7 switch copies the M5 layout (`DAY7.LIVE`). | No empty claim. | Flag. |
| M6-CT1-4 | Special's income via `Income.perSecond(..., bestZone)`; client reads plot attribute `BestZone`. | No new remote. | Revert. |
| M6-CT1-5 | No new body type for the special; own signature module. | No empty move matrix. | Moves. |
| M6-CT1-6 | Wind run gate is flat speed 6 studs/s. | Above idle drift. | `RUN_SPEED`. |
| M6-CT1-7 | `Shared/Weights.lua` complete shared module; store music rows flagged. | One decision for feel and sound. | Module. |
| M6-REV (orchestrator) | Review place on the existing review line, all modelled bosses, Studio only. | Your request. | `RemoveReviewLine.lua`. |
| M6-AU-1 | Music two crossfading copies, paused on leave and resumed; bag chain kept in Audio; first of Feel or FightEvents plays the weight sound; wind decided every DECIDE_S; sale plays `cash_collect`. | No order dependence; no sell file. | Config/skin rows. |
| M6-UI-1 | HUD columns from one config table; special shows teal and SPECIAL; `Kit.Button{secondary}` added; NOT SAVING chip under counters; day-7 card; `WorldLabel.plate`. | Single sources; audit A2. | Per Ui file. |
| UI0-1 | Empty portraits show a rarity silhouette, not a viewport render. | Phone cost; never empty. | `Kit.Portrait`. |
| UI0-2 | HUD slot tiles use the quiet tile and a 44 px face. | N16 first cut. | `Kit.IconButton`. |
| M6-FE-1 | Weight rows applied inside `Feel.play`; knock-back is a real slide, clamped; dip is camera punch; other bags driven from `Punch.Burst`; reduced motion drops jitter and debris. | One place for all callers. | `Config`. |
| M6-D71-1..5 | Best zone excludes the carried boss and specials; settle layers; claim refuses a stale card; rebirth keeps specials; client income copy checked. | Economy correctness. | Revert per item. |
| M6-KIT1b | Kit via metaball and decimation, 10,033 triangles a set; fish faces sideways (BH-3 fixed). | Round look. | Rebuild. |
| M6-MO1-1..4 | Compass walks plant feet; ram and sphinx topple on their side; Bumble Brute and ram use their type's set; review place builds a slot per modelled row. | Feet and cost. | Moves. |
| M6-BH-1a..f | Swags use bays 2, 3, 5, 7; flat cards 0.3 off blocks; butterflies in 3 studs; footpath test below 6.5; zone 1 leaf #3FA23F; plot dressing names listed. | Fit and no z-fight. | Builder constants. |
| orchestrator, kit budgets | Hub kit budget 26k to 110k, plot 1.2k to 5k triangles. | Follows the round kit. | Table. |
| M6-G1-1..7 | Review line kept (your later request); merge same-time keys; neon placed by own pivot; special's panel shows short line; day-7 tile widens; HUD slot face floor 44 design px; fairness not re-run. | G1 integration. | Per item. |
| M6-UIFIX-1 | Right column cleared Huss holder on phones. | G1 FAIL 1. | Reversed by M6-ORC-HUD. |
| M6-MOFIX1-1 | Every legged walk keeps its lowest foot corner on the pad. | G1 FAIL 3. | `Lib.plantFeet`. |
| M6-MOFIX1-2 | Reel check measures against the guard's lowest over a loop. | Reference was moving. | The check. |
| M6-BH-2/3 | Moss clump moved; fish is a one-part model; hub budgets read new numbers. | Overhang; lookAt. | Builder. |
| M6-ORC-HUD | Phones keep 3 + 3 columns; ring may pass over the bottom right tile. | Your "one column left, one right". | Your call at playtest. |
| orchestrator, hub look | Hub accepted vs boards; lantern heads flat white to fix, board 2 camera note. | Look pass. | n/a |
| M6-PH-1 | `LIGHTS_ON_TOUCH` stays false. | A phone's light cost unreadable in Studio. | Flip after a real phone test. |
| M6-PH-2 | No settings cuts applied. | They change look. | n/a |
| M6-ORC-PERFH | Hub triangles cut by lighter meshes (KIT-1c), not fewer pieces. | Keep what you picked. | Re-import. |
| M6-BZ1-1..4 | Zone 1 pieces within d 4; pilaster rule; throat vines 6 tall; trail uses dirt path; lamp colour #FFC23D; zone budgets proposed. | Roam clearance. | Builder. |
| M6-BZ2-1..5 | Zone 2 lamp #FFB63D; tent posts 9.5; arch and dunes inside the shoulder; flower drifts of 3; banners 4 a wall. | Pale Neon renders white; counts. | Builder. |
| M6-BZ3-1..6 | Zone 3 palm 5.5 wide; clusters cut; boat 1.9 off lane; throat palm 4.6; lamp #FFB63D; chain dressing later built by G2 (M6-G2-7). | Roam edge, loaded parts. | Builder. |
| M6-BZ4-1..4 | Zone 4 floor crystals 1.5 tall; clusters cut; igloo placement; lamp amber; pond ice-blue not floor colour. | Ground cover limit. | Builder. |
| M6-BZ5-1..4 | Zone 5 trees use `mass` not near-black; dropped 3 pieces rather than enter clear strips; flames 1.5 tall; new zone5/zone6 skin tables. | No zone reads dark. | Builder. |
| M6-BZ6-1..3 | Neon spent in build order to 40; dish station reparented; shifted as one. | Neon cap 40. | Builder. |
| M6-BS-1..3 | Spire `mass`; skyline 22,730 triangles vs 9,000 (checks allow 25,000); Ambient moves far pieces by Home distance. | 18 hill mounds needed. | KIT-1c path to lighter hills. |
| M6-CA2-1..3 | Batch B family looks, own atlas, mammoth tusks deep ice; squid and kraken are a new floater type 7. | Zone families. | Per creature. |
| M6-CA3-1..5 | Batch C family looks; floor-contrast rules; anatomy tests first; own atlas; boar snout counts as muzzle. Legendary cap 14,000. | Batch B lessons. | Per creature. |
| M6-ORC-MODELS | Batch B/C animation and models moved up to Opus. | Sonnet came back 7 of 10. | Costs only. |
| M6-CRS2-1..10 | Corner rule on every move; floater hovers by lowest corner (0.075 H); floater guard 1.2 s; squid has two fists; fox own geo; crab walks yawed; turtle cannon nods; box-contact neon row; hand-written group data; parrot head-bob in idle. Held wind-up row left failing (closed by CRS3-7). | Pad safety. | Move files. |
| M6-CR-M3-1..5 | Newt paddle turned 35; hound tail leans; hydra necks diagonal and heads raised; ray tips; jelly strands fallback. | Read at 64 px. | Blender builder. |
| M6-CRS3-1..9 | Fight overlays pad-safe on the guard; mite squint is a head tip; jelly ring ticks; bat wings 20 degrees; boar guard 3 s; newt and hound fling tail up; mammoth row was the check; 2 s wait first creature; hand-written data. | Feet, readability, check faults. | Move files. |
| M6-G2-1..11 | `Moves.warm` spreads builds; Audio passes body type; floater wind-up cue already existed; Bit Shark boxes; plots row counts bags apart; tutorial overlay off at review place; anchor chain built; GROUPS_M6 extended; Ambient check scoped; gate edit order fixed; idle-all finding handed to PERF-F. | Integration gate. | Per file. |
| M6-PERFF-1 | Retired pad templates not animated. | 35 invisible models were playing. | `Fight.PAD_IDLE`. |
| M6-PERFF-2 | Placed and carried bosses warmed like roamers; rest pose for about a second first time. | Join hitch. | Revert. |
| M6-PERFF-3 | Review line runs only while a player stands at it. | Cost. | Studio only anyway. |
| M6-PERFF-4 | Ambient deadline kept per piece. | Peaks over 0.32 ms. | Constants. |
| M6-PERFF-5 | Streaming radius 448 to 384. | Zone loaded parts under 6,000. | `SetStreamingModes.lua` (320 was measured, not taken). |
| M6-PERFF-6 | Skyline meshes left as built. | Rendered cost under 4.5k. | Lighter hills via KIT-1c path. |
| M6-ORC-REV | Review plates keep stud size in attributes; driver restores it. | Plates were saved at size 0. | Driver file. |
| M6-SEC-1 | Champ Roo's upgrade priced at max(best placed zone, highest zone beaten). | Picking up the top boss made its levels cheap. | `Config.Upgrades.specialPriceZone`. |
| M6-ORC-ROO | Your Q-M6-SEC1, answered (c): Champ Roo's level capped by the highest zone ever beaten, 3 / 6 / 10 / 13 / 16 / 20 (none: 3). Kept through rebirth; one already above its cap keeps its level. | Uncapped, a day-7 player maxes it for about $116k and it out-earns every boss they carry home; each zone beaten now opens more levels. | Remove `SPECIAL_LEVEL_CAP` / `specialLevelCap` from `Config.Upgrades`. |
| M6-ROO-1..7 | The cap's build: one shared function; refusal `specialCap` on the old result; Base.State sends levelCap / capped / capZone; the panel's disabled UPGRADE and cap line (24 px taller); wording as briefed, toast "Beat a new zone to unlock more levels." | Server decides, panel only shows. | `decisions.md` M6-ROO-1..7. |

## 4. Known gaps and failing budgets

Failing or open, plainly:

| Item | Detail | Record |
|---|---|---|
| Hub centre view triangles | 81-88k against 70k. The hub's own world is 60.4-61.0k (passes); the rest is zone 1 seen through gate 1. | `m6-perf-f.md` |
| Skyline modelled triangles | 22,730 against 9,000 (checks allow 25,000). Rendered cost is 0.4-4.5k because far hills draw at low detail. | `m6-b-sky.md`, `m6-perf-f.md` |
| Order-dependent check rows | CoreLoop/a authority row; FightBack c, c2, d, e. Each passes alone in a fresh session and fails after other calls. Not loosened. The CoreLoop row prints no detail. | `m6-g2-gate.md`, `m6-perf-f.md` |
| z5_t5 defeat flop | Dips 0.14 studs under the pad on some frames (limit 0.05); fails in busy sessions, passes alone. Still open for the animator. | `m6-perf-f.md` |
| Void Mantis | Reads close to a robot biped from the front (orchestrator's look). | `m6-cr-s3-batch-c.md` |
| Magma Hydra | Near gold head stands close to the middle head at one angle (modeler's note); outer heads raised 2 cubes above the spec. | `m6-cr-m3-models.md` |
| Sounds wanted, not made | Newt fuse fizz, boar snort, gorilla eruption, jelly ring tick; no sell-specific sound. | `m6-cr-s3-batch-c.md`, `m6-g2-gate.md` |
| HUD check rows on phones | ScreensM6 M1/M2 (holder vs right column) failed at G1; after the 3 + 3 reversal no re-run is recorded. Expect them to still fail by design. | `m6-g1-gate.md` |
| Button look | A-2 list never written. | `decisions.md` |
| Ram | 292 triangles over its cap, kept. | `m6-cr-m1-models.md` |
| Phone lights | Off on touch until a real phone is measured. | `decisions.md` M6-PH-1 |
| Review line | Studio only; must be removed before publishing (`studio/RemoveReviewLine.lua`). All Studio counts carry its 373 parts, 156 draw calls and 255-325 shadow calls. | `m6-perf-f.md` |
| Not run | G3 gate, Friction (device and flow), Feel review, Look review, M6 security review, 300 s walk at render, Fairness (no fight file changed), PlayStop (standing rule), AF-8 to AF-12. | `board.md` |
| Group inventory | Mesh ownership read by `GetProductInfo` only (206/206); the group inventory page not re-read after the re-imports. | `m6-g1-gate.md` |
| Save version 6 | The release build saves v6 (M7-R0, 2026-11-30): `specials`, `events`, `offers`, `powerBest`, `book.captured` / `book.beaten`, `stats`; silent writers fill powerBest, book and stats from day one. A v5 server answers 'newer' to a v6 record (temp profile, nothing written): use "migrate to latest update" after publishing. Published rows UNVERIFIED. | `m7-r0-save-v6.md` |
| Paid items vs stand-ins | Audit A7: nothing paid may be on sale while a stand-in can come out. CR-S3 reports 0 stand-ins, so the risk should be closed; the release rule is on the checklist. | `audits/m6-audit.md` |

On-screen items nobody looked at (collected from each record's own list; the bracket is the record):

- Tutorial: no line while the hole moves or the dim fades; Huss spotlight back each time; the 7 s goal toast and arrow [`m6-playtest-bugs.md`].
- Placed boss panel: SELL two taps, hold-to-sell, gamepad hold A; level label shrinking with distance and gone past 70 studs [`m6-playtest-bugs.md`, `m6-ui1-screens.md`].
- Rewards: invite card lines fit at 640 x 300; day-7 teal tile, SPECIAL chip, silhouette, reveal [`m6-playtest-bugs.md`, `m6-g1-gate.md`].
- HUD at 640 x 300 and 874 x 402 with the ring over the tile; SELL beside the right column; NOT SAVING chip; event banner and zone card centred; zone card visitors line at 640 x 300 [`m6-ui-fix1.md`, `m6-ui1-screens.md`, `m6-g1-gate.md`].
- Heavy hits at weights 1-4, Titan hit, knock-back versus the fight camera, reduced motion; bag at chain 1, 3, 6; other players' bags; sell coins pop [`m6-fe1-feel.md`, `m6-g1-gate.md`].
- Music: tracks, crossfade seam, level against effects, wind softness and run gate, weight 3 and 4 hits against the glass sound [`m6-au1-audio.md`].
- Map: hub and plots at phone size beside boards 1 and 2 (lantern heads flat white, fish nose-first, awning scallops); zone 1 pond, windmill sails turning, great oak, throat tops; zones 2-6 in play; skyline bands from each gate; zone 6 dish, zone 5 lava falls and smoke; balloon and flock only move within 120 studs [`m6-b-hub.md`, `m6-b-z1.md` to `m6-b-z6.md`, `m6-b-sky.md`].
- Lighting: warm sun not yellowing grass, rays not washing the HUD, plot shade, zone 3 haze, zone 5 orange, phone view without rays [`m6-lt1-lighting.md`].
- Ambient life: sway, birds, butterflies, fish leaps, ripple scroll, reduced motion stops it, FxQuality 0, nothing shoves the character [`m6-amb1-ambient.md`].
- Anchor chain swinging in play and at 640 x 300; Bit Shark defeat flop on the floor; roamer first sight with no stutter; join hitch; streaming at 384 walking hub to zone 3 and back; placed boss's first second; plot entrance planters [`m6-g2-gate.md`, `m6-perf-f.md`].
- Review place: pause and resume when leaving and returning; the tutorial return step [`m6-g2-gate.md`, `m6-perf-f.md`].
- Creature motion for batch A, B and C: legged toes, ram, bear, stag, cobra, sphinx; squid and kraken floating; crab sideways; signatures landing on the named part; owl aurora; newt fuse; bat nod; boar snort; gorilla eruption; hydra bicker; mite squint; jelly ticks; hound, ray, mantis [`m6-mo-fix1.md`, `m6-cr-s2-batch-b.md`, `m6-cr-s3-batch-c.md`].
- Shop under AgentGuard: cash pack shows "Saving is paused", prices match the dashboard (Rocket Duck reads 149) [`m6-save-fix.md`, `m6-g1-gate.md`].

Contradictions between records are listed in the final report to the main session and in `team/manager-todo.md` where they need
your decision. Short version: Rocket Duck's price (149 live versus 199 in the plan); the old todo line that said the review line
is removed in M6 versus the kept review place; board rows that were still TODO after the work was done (fixed in `board.md`).

## 5. What it cost, and where things live

- Higgsfield in M6: 10.0 credits, all on the 10 map mockups (balance 20.24 to 10.24). Nothing was spent in the later stretch. Creatures, kit, special and the hit and wind sounds were made without Higgsfield (Blender, sound tools, the Creator Store; 0 credits). Whole build so far: about 24.8 of the approved 40.
- Uploads in M6: 16 audio files (hit weights, bag chain, lane wind; quota 1,878 of 2,000 left until 2026-12-12), the map kit's 27 meshes and the ripple texture, 14 re-imports, 30 creatures' models and textures, three atlases. Music is referenced, not uploaded.
- Dashboard in M6: five steal items off sale; four pet passes created; three renamed. Nothing published, no Robux spent.
- Game repo (`projects/huss-for-bosses`): all code, `studio/` scripts, `team/` records, commits 9e634bc to 7d25d2b for M6. Nothing pushed.
- Team repo (`ro-team`): vault inbox notes (uncommitted there); this game's M6 lessons are in `team/lessons.md` in the game repo.
- Exists only in the saved place: the `HussForBosses` marker, DevSync loader, imported meshes in `ServerStorage` scratch folders, the review line. Save the place after any change.
