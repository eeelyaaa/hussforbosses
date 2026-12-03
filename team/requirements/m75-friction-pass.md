# M7.5 friction pass (pass 2, W3): the built code path of a player new to zone 7, on a phone

Game-designer (opus), 2026-12-03. Task M75-FRICTION (`m7.5-plan.md` W3). Method: read the BUILT code and skin text at commit 7fa99e9 against
`m75-friction-walk.md` and `m7.5-economy.md` section 7, not the reports' claims. No Studio turn (another agent had it). Fit at 640x300 is the
gui-designer's measured checks (ScreensM75 692/0, TextFit 1121/0, NoticeStuds 309/0 x5 in `verification/m75-merge.md`); here I judge the
words and the flow. Everything a person sees stays `UNVERIFIED` until the main session looks (`m75-merge.md` "On-screen checks owed").

Both skins: every new key the walk meets exists in `Skins/brickbrawl/Names.lua` and `Skins/stub/Names.lua` (zones[7], hazards[7], bags[7],
the ten creatures + `sp_scrap`, `special.sp_scrap.growsShort / grows / runner`, `zoneCard.pair`, `ui.stampede.start / packLost`,
`ui.rebirth.zoneBeaten / zoneNotBeaten`). The two new keys proposed below (F2, F3) must go in both too.

## Findings, ranked

| # | Rank | Where (file:line) | What the player meets | Smallest change | Owner |
|---|---|---|---|---|---|
| F1 | **BLOCKER** (for flipping `ZONE7` on Live; not for the W3 gate's code) | `Shared/Config/ZoneGoals.lua:51-65` (`nextGoal`) and its client twin `Ui/ZoneGoal.lua:148-160` (`ZoneGoal.goal`) | Run 1 with ZONE7 on: from 2.5M Power the chip, the HUD's only goal line, reads **ZONE 7: 25M**, 12.5x the first rebirth (2M), for the rest of the run. The rebirth shows only as the tile's badge. A first-session player (about 42 min to 2M on paper) is pointed at a goal they cannot reach in that run | Rule M75-FR-1 below: while the player can rebirth, the chip keeps the next zone only if its Power is at most `ZONE_PAST_REBIRTH` (1.5) x the rebirth's; else it shows REBIRTH. One Config number in `Config.ZoneGoals`; `Ui/ZoneGoal.goal` calls `Config.ZoneGoals.nextGoal` (or copies the rule) so client and server agree. Rebase the rows that assert "3M, 0 rebirths, seven zones -> zone 7 at 25M" (`m75-rebirth-2m.md` inline rows, `ScreensM7Goals` Z rows if any) to "rebirth 1 at 2M"; add rows: (3M, 0, 7) -> rebirth 1; (2.2M, 0, 7) -> zone 6; (22M, 1, 7) -> zone 7; (26M, 1, 7) -> rebirth 2; every six-zone row unchanged (ZoneGoals a, ScreensM7Goals with the Live flag set) | scripter (`Config/ZoneGoals.lua`, rows) + gui-designer (`Ui/ZoneGoal.lua`) |
| F2 | should | `Ui/Rebirth.lua:120-124` (`zoneLine`), `Skins/brickbrawl/Names.lua:380`, `Skins/stub/Names.lua:168` | The last line of the **YOU KEEP** list reads **"Zone 7 not beaten yet"**: a "not" in a list of things you keep reads as nonsense, says nothing about why it matters, and shows to a run-1 player at 2M who has never reached zone 6 | Words: `zoneNotBeaten = "Beat Zone {zone} once: specials go to level {n}"` (both skins; fill `n` with `Config.Upgrades.specialLevelCap({ zone }, zone)` at line 124 as line 121 already does). Show it only when `zonesBeaten` holds `count() - 1` (zone 6): before that `zoneLine` returns nil. `zoneBeaten` stays as is (it IS a kept thing) | gui-designer |
| F3 | should | `Ui/DropConfirm.lua:72-78`; Names `confirm` block `Skins/brickbrawl/Names.lua:444-448`, stub `:208` | The DROP card in a Stampede says the boss can be grabbed again in 8 s, and nothing about the pack. After DROP the pack fades with no word (`Controllers/Stampede.lua:13`, quiet end) and a re-grab never brings it back (`Systems/Carry.lua:65`). The one way to lose the pack by choice is the one with no warning | New key `confirm.dropPackLine = "\n\nYour raptor pack runs off. It won't come back for this carry."` (both skins); append it in `DropConfirm.open` when `Players.LocalPlayer:GetAttribute("Stampede") == true` and origin is "fight" (after the Titan line). Fit row at 640x300 for the Titan + pack case (two extra lines) | gui-designer |
| F4 | should | `Skins/brickbrawl/Icons.lua:53` (`zone7 = 0`); drawn by `Ui/ZoneCard.lua:307` and the chip / READY icon | The strip never prints "ZONE 7" (it shows the name Dino Studs, the hazard tag, NEW ZONE!); in zones 1-6 the zone badge is what ties the chip's "ZONE n" to the strip. For zone 7 both show the plain stand-in square | Upload the zone 7 badge (already owed in `manager-todo.md`'s upload list from M75-SETUP); no code change. If it cannot be made before the flag flips, use `zoneCard.zone` ("ZONE {n}") as the strip's first-visit title prefix for zone 7 only: not proposed unless the badge slips | art-director (badge) + main session (upload) |
| F5 | nice | `Skins/brickbrawl/Names.lua:132` (`underdog`; unchanged by M7.5, now on studs) | "UNDERDOG! Kim beat Nip Raptor at 2.5x their Power" can be read as Kim having 2.5x Power. The meaning is the boss was 2.5x stronger | `underdog = "UNDERDOG! {player} beat {creature}, {x}x stronger!"` (both skins; stub keeps its key name). NoticeStuds row re-run for the literal | gui-designer |
| F6 | nice, [look] | `Ui/Stampede.lua:27` (`Y = 0.26`, `HOLD_START_S = 2.2`) | The "STAMPEDE! Run it home!" plate is up for 2.2 s from the pickup, which is exactly when a carrier at 75 studs/s reaches the Big Stomp throat (room edge to throat: 0 to 170 studs = 0 to 2.3 s). It sits in the top third, where the lifted foot falls from (`STOMP.up_y` 36) | Look first (main session, 874x402 and 640x300, a pickup near the room's gate end). Only if it covers the falling foot: `HOLD_START_S` 2.2 -> 1.4 | gui-designer |
| F7 | nice | `Systems/RedPanda.lua` (no first-time line); economy 7.5 optional toast | The panda's job is told only in its Boss panel (`special.sp_scrap.runner`, "Every 45 s it runs to your fullest cash pad and collects it."), which a player opens only if they tap it. The dash, the slap and the cash rise are the only other teachers | Default: nothing. If the look or the playtest says the first dash goes unnoticed: a once-per-session toast `Rascal Ringtail grabbed your cash!` on the first `PandaRun` (no saved field: Save stays v7) | gui-designer |
| F8 | nice | Big Stomp first meeting: `Config/Hazards.lua:30-41`, `Controllers/Hazards.lua` (shadow) | Empty-handed, a stomp is a 2-stud push (low stakes); loaded, the boss drops and the DropPlate counts down, as in zones 1-6. Nothing names the hazard at the hit; the strip's "Big Stomp" tag shows while the player is IN the throat (gate 1436, throat 1436-1466), so it is read at the wrong moment | Default: nothing (the shadow warns 0.9 s; the economy 7.4 rule). Turn on the one-time "Watch the shadow! Go when the foot lifts" only if the on-screen walk records a hesitation | gui-designer |
| F9 | nice | `Config/Specials.lua:15-20` (`height` 9 / 9 / 6), `Config/Giant.lua:37` (`SPOT_HEIGHT` 9) vs `Config/Carry.lua:36` (`MAX_HEIGHT` 6) used by `Controllers/Base.lua:194` | Not a player issue: every placed boss draws at 6 studs; the special heights and the giant's spot height are unread, so the Config says something the game does not do | A comment on each unread row ("unread: every spot draws at Carry.MAX_HEIGHT; sizes by rarity are M8 BASE_RARITY"). No behaviour change | scripter |
| F10 | nice, for M75-LOOK | `Controllers/BossFx.lua:128, 1346`; `Skins/*/Effects.lua` has no `creatureFx.sp_scrap` | A special always gets the standing aura (`rec.special`); with no row the panda's aura falls back to the Rare tier colours, while Champ Roo has its own special colours. Not friction; a look call | Art-director's call in M75-LOOK: a `creatureFx.sp_scrap = { main, accent }` row or keep the fallback | art-director |

Read and found fine (no finding): the gate and READY path (`zoneGoal.ready` "ZONE 7 READY!", arrow 60 s, the gate is a goal not a lock);
the strip and odds panel (six tier rows in tier words or colour chips by size; "Bosses from 25M Power", "You: 15M" in the difficulty colour,
"Visitors from other zones: 31%"; the creature pair stays an attribute, TEAM CALL M75-UI-3, which supersedes walk item A5's "Nip Raptor or
Munch Fern 26%": the tier share is what the zones 1-6 panels show and the names do not fit at 640x300); the Stampede's tell (plate, three
raptors, speed lines, loop sound) and its end (PACK LOST on the screen plate AND the world label in studs, the scatter, the yelp; the pack
never re-arms on a re-grab); the panda's panel lines (growsShort "Earns like a Zone 7 Rare", the runner line); the NEXT WEEK card
(`nextWeek` + silhouette + `nextUnknown` "???"); bag 7 ("FOSSIL BAG", tier 7 / 7 from `Config.Bag.tierMax()`); the board Power row (the
HUD's fist icon + `Counters.short`, the same sign the HUD uses); the stud notices (wording unchanged, now plate blue or alarm orange on
studs); the first rebirth at 2M (tutorial step 13 "Rebirth at 2M Power for 2x Power", Rebirth screen "Reach 2M Power to rebirth", all from
Config). Gamepad: M7.5 adds no action (`docs/controls.md`); the odds panel, the Stampede plates and PACK LOST take no selection.

## Rulings on the open points

1. **The chip with ZONE7 on, run 1 and run 2: TEAM CALL M75-FR-1.** Rule: *the chip shows the next zone the player has not reached; once
   the player can rebirth, it keeps that zone only if the zone's Power is at most 1.5x the rebirth's requirement, else it shows REBIRTH.*
   Results: run 1, 2M to 2.5M: "ZONE 6: 2.5M" (2.5 <= 3); past 2.5M: "REBIRTH: 2M" (zone 7's 25M > 3M). Run 2, below 20M: "ZONE 7: 25M"
   (rebirth not ready, unchanged); 20M to 25M: "ZONE 7: 25M" (25 <= 30: the one-to-two-minute peek the economy run counted on, H2); past
   25M: "REBIRTH: 20M". Runs 3+: no conflict. **With six zones every run reads exactly as today** (the only ready-and-zone-ahead case is run 1
   at 2M to 2.5M, and 2.5 <= 3), so `ZONE_GOALS`, which is Live, does not change for players until `ZONE7` flips. Why 1.5 and not 1.25: the
   two real cases are exactly 1.25x, and a boundary on an exact product is fragile. Reversible (one number; a huge value restores the
   spec's rule). It reshapes `m7-spec.md` 6.1's sentence only for a case the spec did not foresee (a zone 12.5x past a ready rebirth).
2. **Six zones, run 1, 2M to 2.5M showing "ZONE 6: 2.5M": keep. TEAM CALL M75-FR-2.** Zone 6 is a new zone 25% away (a few minutes of
   bag time), the tile's badge hops for the rebirth, and the tutorial's step 13 already said "Rebirth at 2M". Covered by FR-1's rule; no
   change.
3. **The panda's placed height (6 studs, every spot boss at `Carry.MAX_HEIGHT`): fine. TEAM CALL M75-FR-3.** The panda's model is H 6.8,
   about avatar height; 6 on a spot is 12% smaller, which no player will see, and its own `Specials` row already says 6. Its dash reads at
   that size. Rarity by size on spots is M8's (`BASE_RARITY`, M8-LOOKS found the 6-stud cap); nothing to do in M7.5 beyond F9's comment.
4. **Stomp tolerance cap 3 (M75-HZ-5): keep; the pack is still worth having. TEAM CALL M75-FR-4.** By the shared hit rule (prints 12 x 8,
   body radius 1.25, one foot down 0.5 s of each 3.6 s cycle), a down print's hit area at the cap is about 35 sq studs for every carrier
   over 36 studs/s (56 at 27). A carrier running a straight line without reading the shadow is hit on about 11% of throat passes, with or
   without the pack (the pack's speed shortens the time over a print a little); one who reads the shadow, about 0 (a 3-stud-wide line
   between prints is never hit, and 24 of 36 studs are always clear). A hit costs the same drop either way, and with the pack it also ends
   it. Expected saving per zone 7 trip at a blind 11%: upgraded player 4.9 s x 0.89 = **about 4.4 s of 24.6** (18%), base player 21.8 s x
   0.89 = **about 19 s of 54.6**. Never worse than no pack. Before the cap the pack carrier at 80 could not be stomped at all, so "ends at the
   first hit" never happened for the top case; the cap gives back the risk the spec designed. Side effect, accepted: an upgraded carrier
   WITHOUT the pack (60 studs/s, tolerance 5 before) is also easier to stomp in zone 7 than before; zone 7 is meant to be the hardest lane.
5. **Tier aura rows for Tower Neck and Rumble Rex: not required. TEAM CALL M75-FR-5.** The pack's rule is a tier aura "the same for every
   creature of the tier" (`style-guide.md` section 5, item 2). BossFx draws the standing aura for every tier 5 and 6 creature from
   `Effects.tierFx[tier]` when the creature's row has no `main / accent` (`Controllers/BossFx.lua:128`, `:1346`), and the z7_t5 / z7_t6 rows
   (`Effects.lua:66-67`) carry `puff` only, so both get the tier aura by fallback, exactly the rule. An override row would only be for a
   creature-specific colour (as Star Golem's gold), which nothing asks for. Owed: the on-screen look at a roaming Tower Neck and Rex shows
   the aura (add to M75-ONSCREEN), and a `BossFx` row asserting `tier >= AURA_MIN_TIER` records for `z7_t5` / `z7_t6` if none exists (animator-vfx).
6. **Q-M75-GD-1 stays the manager's** (`manager-todo.md`, default keep the zone 7 income row). Nothing here changes it.

No new manager question: every call above is reversible display or a number inside the pack's scope.

## What only the manager's playtest can judge (pass 5; agents cannot)
1. From "ZONE 7 READY!" to the first zone 7 boss on the plot: a new place, or zone 6 with bigger numbers? Is the 1,436-stud walk out (24 to
   40 s) too long, about right, or unnoticed?
2. Big Stomp: did the shadow come in time every time, loaded at 75 studs/s? Did any hit feel unfair? Did you know what hit you?
3. The Stampede: did the speed feel like a reward or like losing control? When the pack scattered, did you know why? Did you ever drop on
   purpose, and did the card warn you (after F3)?
4. The pace of run 2's end: with the chip saying ZONE 7: 25M at 20M, did you push to see zone 7 or rebirth? Did the screen tell you enough
   to choose? In run 1 (after F1), did REBIRTH: 2M on the chip feel right once zone 6 was reached?
5. Rascal Ringtail: did you notice it collecting while you trained? Would you still buy Auto Collect?
6. Bag 7 at Strength 31: did the Fossil Bag feel like a step above the Star Bag, by look and by its thud?
7. Sound, all by ear: the 37 new sounds (stomp slam and near, the Stampede start, loop and scatter yelp, the panda's dash and slap, Rex's
   collapse, zone 7 ambience and music, `thud_bag7`): any too loud, too long, or missing at a moment that felt silent?
8. Rex and the ten signature fights: does each creature read as itself at phone size, and does any personality move hide the counter cue?

## Patterns applied
- `add-depth-behind-gates-protect-the-first-session.md` (multi-source): F1 keeps run 1's goal on its own rebirth; zone 7 stays a run-2+
  goal.
- `sources-sinks-and-expected-value.md` (docs): ruling 4's expected value of the pack against the stomp.
Unverified, said out loud: the 11% blind-pass hit rate is arithmetic on the hit rule, not a measurement; only the playtest and the live
PACK LOST rate (`m7.5-economy.md` 9, item 4) settle it.
