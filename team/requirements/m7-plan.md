# M7: the first update, "The Giant + Boss Hours", an ongoing event in two parts
Part one ships Saturday 2026-12-05 14:00 UTC. Part two ("The wall cracks") targets Wednesday 2026-12-09, latest Saturday 2026-12-12.
**Part two is now M7.5 (2026-12-02): see `requirements/m7.5-plan.md`; the part-two waves and gate below are kept for history.**

**Update 1 (regrouped 2026-11-30).** M7 is the first build milestone of **Update 1** (M7, M8, M8b, M9 and the Huss Boxing Ring; `roadmap/roadmap.md`, section 1a). The dates above are M7's own pacing. Update 1 goes live **in parts** (the manager, 2026-11-30): each M7 feature is switched on when it passes its gate; the Giant + Boss Hours and Zone 7 are events, the other pieces quiet (`roadmap/roadmap.md`, 1b). **M7 is built behind feature flags** (W0-FLAGS below), so nothing of it is wired for players on Live until its release.

Rewritten by the producer on 2026-11-30 from `roadmap/roadmap.md` (section 7 lists the edits) and `roadmap/m7-spec.md`.
Where those two differ from this file, the spec wins. The manager's words are the spec: `roadmap/manager-picks-2026-11-30.md`.

## The manager's words
- 2026-11-30, first message: "we should do something cool like this as a first update for this saturday let's say" (a Roblox Event card
  with a mystery teaser), and "I want this game to have a good core loop that is replayable, and events that keep people wanting to play and
  keep going ... so that they can have something to look to".
- 2026-11-30, M7 as a milestone: "add it as a milestone I can run in another chat with build command."
- 2026-11-30, direction: "i want to improve the core loop of the game. so if we need to build m7 now and advertise it as a 'ongoing event' then
  let's do that. and we can think of some other improvements maybe more creatures and another zone for next update. but yea go ahead and fix our
  spending issues. and try improving the core loop."
- 2026-11-30, on the list of 21: "I think lowkey we should add as much of this as we can right now, and maybe make the koala weekly thing and new
  zone a part of the first update." (Read: the "koala weekly thing" is #9, the weekly day-7 special; the manager asked for a red panda.)
- 2026-11-30, zones: "ok don't block, keep going." So zones are not locked.
- Picks in M7, verbatim: #6 "good idea we should add" (Zone 7, ten creatures) · #7 "yea I like this idea." (the giant and Boss Hours) ·
  #8 "good idea. let's add" (the calendar) · #9 "good idea we should add one. add one based on a red panda" · #12 "wow this is actually
  great idea. let's add it" (Server Huss Meter) · #15 "good idea! add" (Underdog) · #16 "yes. let's add!" (pet prompts).

## Build lines
| Line | Does |
|---|---|
| `/build huss-for-bosses until M7` | Runs R0, then part one, then part two, in order. Part two's server and world work starts only after part one's gate passes. This is the default. |
| `/build huss-for-bosses until M7` plus "stop after part one" in the same message | The orchestrator stops at the gate between the parts (section "Between the parts") so the manager can publish part one first. A later `/build huss-for-bosses until M7` picks up at part two from `team/build-state.md`. |

The model for every launch is set by the orchestrator (root `CLAUDE.md`, "Models"). The suggestions below start from the rule: opus where a mistake
is expensive (server authority, saving, economy numbers, security), sonnet for well-specified work, fable for cold reads and open design.

## Rules for this milestone
- **Save version 6 is the first task (R0, `roadmap/roadmap.md` section 4).** It holds `specials`, `events`, `offers`, the new ids, and the silent
  `powerBest`, the Book's record (`book.seen`: written when a creature is first PLACED in the player's own base, not when it is beaten; see "Changed by the manager's second round" below) and `stats` writers. It goes through the `roblox-data` skill with its own check. One win per Boss Hour cannot live in
  true-only flags without one flag per hour, and it must survive a server hop, so the earlier "no new save key" assumption is dropped. Nothing else
  in M7 builds on a record that is not v6 yet.
- Part one's gate does not wait for part two. Part two starts its server and world work only after part one's gate.
- Nothing sold in the event. The end date on the card is the real end (Sunday 13 December whole in every time zone; the clock runs to Monday 12:00 UTC).
- No remote is added for the giant or the meter. Anything new on the wire is validated (type, range, rate, state, distance) and in `Shared/Net.lua`.
- Everything the player sees or hears comes from `Skins/brickbrawl/`; no display string, colour literal or asset id outside it. World labels shrink
  with distance (the manager's rule); the HUD chip and list use text straight on the studs.
- The Roblox Event cards (part one's, then part two's) are dashboard changes the pack never approved: they wait in `manager-todo.md` for the manager's yes
  (or the manager creates them), with the exact text and image. Publishing is the manager's; part one must be live before 14:00 UTC on 5 December.
- If launch week turns up a save or tutorial fault, that fix outranks M7: the orchestrator says so and the manager decides whether a date moves.
- Everything else as `team/CLAUDE.md` and `vault/playbooks/autonomous-build.md`: the five quality passes, the stuck rule (a failed task goes one model up),
  local commits at accepted steps, never pushed. The Studio place is the open one with the `HussForBosses` marker; nothing is launched.
- The manager's picks are built as given. Every **(proposal)** in `m7-spec.md` is the designer's, open to strike; the build uses it and logs it as a
  `TEAM CALL` until the manager answers (see "Answers").

## What M7 builds
| Piece | Part | Detail (spec section) |
|---|---|---|
| R0, the save step | first task | Save version 6 (roadmap 4). Declares the new ids (`sp_giant`, the red panda's id, `z7_t1` .. `z7_t6`, four second creatures) and `SPECIAL_LEVEL_CAP`'s seventh entry |
| The giant (#7) | one | One new event creature, about twice a Mythic's height (the animator and the triangle budget set the real size). The art-director proposes three looks and a name in this game's own style; nothing that resembles a known character. Creature pipeline, group-owned. Spec 1.7 |
| Boss Hours (#7) | one | Every hour on the hour, live for 10 minutes. Start 2026-12-05 14:00 UTC (1796479200); the last Boss Hour starts 2026-12-14 11:00 UTC; the event is over at 12:00 UTC (1797249600). 214 Boss Hours. Server's `os.time()`; every server computes the same hour with no messaging. Spec 1.1 |
| The fight | one | Zone 1's room. The giant's Power is 1.5 x the player's own, floor 40; the fight always uses the `hard` band, whatever the ratio (the floor alone put a new player in the brutal band); open once the tutorial is done. 30-second clock. One win per player per Boss Hour, saved. Spec 1.2 to 1.5 |
| Rewards | one | First win: the giant goes to the crate as a special (earns like an Epic of the player's best zone, kept through rebirth, Champ Roo's price rule and level cap). Wins 2 to 5: one star each, +25% of the giant's own income each (x2 at four stars). A player who sold the giant and wins again gets it back with its stars. Later wins: 2x Power for 10 minutes each. Nothing is sold. Spec 1.3 |
| Calendar (#8) | one | The HUD chip and the list. Titan Hours daily at 01:00, 11:00 and 19:00 UTC for 60 minutes; Rush Weekend Saturday 00:00 to Monday 06:00. The chip shows whichever is running or next; during the event the giant wins ties. Live from part one. Spec 4 |
| Zone goals | one | The next-zone chip; "ZONE n READY" (a burst, the guide arrow, `flags.ZoneReady<n>`). **TOO STRONG REMOVED by the manager 2026-12-02** ("get rid of the 'too strong' labels ... it just says very hard or near impossible"): no label, no ratio logic; the difficulty words stay. No zone is locked. Zone 7 joins the chip in part two. Spec 6.1 to 6.3 |
| Underdog (#15) | one | A first win at 2x Power or more: a server-wide "UNDERDOG!" callout, no cash. Spec 6.4 |
| Server Huss Meter (#12) | one | Server-counted bag releases fill one shared bar; full = 2x Power for 5 minutes for everyone present; rests 10 minutes. A bar at the bag and a stud tube in the hub. Spec 5 |
| Pet prompts and bonus chips (#16) | one | The two prompts the pets record lists as never built (`fightLost` Heart Hedgehog, `offlineCapped` Vault Hamster), with hard caps, as a tile inside a screen already open; bonus chips that show each paid effect where it works. Nothing new is sold. Spec 7 |
| The day-7 rotation (#9) | one | `Config.Rewards.DAY7.ROTATION`; the rule; next week's special shown as a black silhouette ("COMING SOON" until part two). Spec 2.1 |
| The cracked wall | one | The lane's end wall shows cracks and a glow, three loose bricks, the Big Bag sways; the zone strip shows a seventh slot "???". Built by the builder in about an hour |
| `SPECIAL_LEVEL_CAP` | one | `{ 3, 6, 9, 12, 15, 18, 20 }`, shipped with part one so no player ever sees a cap go down (proposal, spec 3.3) |
| Zone 7 (#6) | two | Room, ten creatures in six tiers, Big Stomp hazard, the Stampede carry (proposal), the Big Bag moved 200 studs down the lane, every table 1 to 6 gains a 7. Spec 3. **Leaves the Boss Book count open** (see "Changed by the manager's second round") |
| The red panda special (#9) | two | The runner: earns like a Rare, collects the fullest cash pad every 45 s while its owner is online (proposal). Spec 2.3 |
| The Event cards | one, two | Part one: "THE GIANT + BOSS HOURS", subtitle "Something huge wakes up on Saturday.", teaser: the real hub wall and zone 1 gate with the giant blacked out, two lit eyes, "???"; the after-launch text adds "And something is cracking the wall at the end of the lane...". Part two: a short card "THE WALL CRACKS: ZONE 7", created in part one's launch hour. Text in `release-page-text.md` section 5 (the producer adds the part-two line and the second card) |

## Waves
Days are calendar days. Studio work takes turns through the lock; code tasks run beside it.

### R0 and part one (Mon 30 Nov to Fri 4 Dec)
| Wave | Work | Roles (suggested model) |
|---|---|---|
| **W0-FLAGS** (first task of W0, with R0, before any feature code; the tech-lead specs, the scripter builds; the flag rule is also in `team/CLAUDE.md`) | **The feature-flag module.** The manager, 2026-11-30: "we just won't wire in things for players unless we are in dev mode in studio to test it out." Purpose: bug fixes can be published at any time from the same code line without leaking unfinished features. Spec and build:<br>1. One module, `Shared/Config/Features.lua`: a named flag per feature of M7 and later (e.g. `GIANT`, `BOSS_HOURS`, `CALENDAR`, `ZONE_GOALS`, `UNDERDOG`, `HUSS_METER`, `PET_PROMPTS`, `DAY7_ROTATION`, `ZONE7`, `RED_PANDA`, then `BOSS_BOOK`, `STARS`, `PERKS`, `BAG_UPGRADES`, `FUSION`, `BIG_BASE`, `QUESTS`, `GLOVES`, `LIKES`, `BOSS_RUSH`, `BOXING_RING`, `SEASON`). Each flag is `{ Studio = true, Live = false }`, read through `Config.Env` (`Studio` or `Live`, which the game already has). **Off for players on Live, on in Studio.**<br>2. **One value turns a finished feature on for Live**: change that flag's `Live` to `true` at its release, and only then (the release is the manager's; the change is a commit).<br>3. **A test hook** (`HFB_Flag_<Name>` = "on" or "off", Studio only, through `Shared/TestHooks.get`, listed in `test-hooks.md`) forces a flag either way in Studio, so a check can run a feature off and on.<br>4. **Server-side enforcement.** `Features.on(name)` is read on the server; the client gets the value only as a read-only copy for drawing. A client can never turn a flag on. Every remote of an off feature **refuses** (a normal "not available" result, nothing written, nothing thrown) and every server system of an off feature does not start its timers, rolls or events.<br>5. **Nothing of an off feature is visible to players.** No HUD tile, chip, button or list row; no Event or calendar entry; no string in a screen. The client builds a feature's UI only when its flag copy is on. **World pieces**: the Zone 7 wall crack and glow, the "???" slot in the zone strip, the hub meter tube, the fusion machine, the ring and the bigger base's plots are placed by `studio/` scripts into a folder that **does not exist on Live while the flag is off** (the flag decides whether the world script's folder is parented to Workspace, or, if the piece is part of a saved world, the piece is hidden: `Transparency` 1, `CanCollide` false, and removed from streaming, then shown by the same flag). A piece that would look broken when off (a cracked wall with nothing behind it) is built so its **off look is the released M6 look**: the intact wall. The builder's task names, per piece, what off looks like.<br>6. **Saved fields may exist while a feature is off** (save v6 already adds silent ones); an off feature reads and writes nothing else.<br>7. **A check that fails if a flag is on for Live without its milestone's gate passed.** `studio/checks/Features.lua` (and a repo scan) reads `Config.Features` and a small table `GATES = { <flag> = "<verification file that holds the passed gate>" }`; any Live-on flag whose gate file is missing or shows a FAIL fails the check. It runs in every gate and in the bug-fix build list (`release-readiness.md`, section 5).<br>8. Tests: each feature's own check runs with its flag forced on; one smoke check runs with **all M7+ flags off on Live** and proves the game plays like M6 (no new remote answers, no new HUD element, no new instance outside the allowed list).<br>Done when: the module and the hook exist, the Features check passes (flags off on Live; a deliberately wrong Live-on flag makes it fail, shown once), the smoke run with all flags off equals M6, and `team/CLAUDE.md` still matches. | tech-lead (opus) specs (`requirements/m7-flags.md`), scripter (opus) builds, qa-exploit-reviewer (opus) reads the server enforcement |
| **R0** (today or Tue first thing; half a day) | R0-1 save v6 and its check. R0-2 the contract: new Config keys (Events, Meter, Calendar, Offers, Zones 7 entries), confirm no new remote, the ids | data-engineer (opus), tech-lead (opus) |
| **W0**, Tue 1 Dec | Final numbers and the edge cases (leave mid-fight, two clients, server start mid-hour, rejoin, rebirth) and a paper re-run of the economy for the Titan Hours, the meter and the giant's income. Creature looks, name options, model, import (group route). Teaser picture. Event card text to `manager-todo.md`. The Boss Book FigCraft draft is already made; no work here | game-designer (opus), art-director (opus), modeler-3d (opus), orchestrator (import, art) |
| **W1**, Wed 2 Dec | Server: the hourly clock, the roamer, the scaled fight, rewards and stars, after-event Titan Hours (scripter A). The meter and the calendar windows, `SPECIAL_LEVEL_CAP` (scripter B, a second agent). The giant's moves, arrival and defeat (animator-vfx). The HUD chip and the hours list (gui-designer) | scripter A and B (opus), animator-vfx (opus), gui-designer (sonnet) |
| **W2**, Thu 3 Dec | Underdog, zone goals (chip, READY, TOO STRONG), the day-7 rotation and its NEXT WEEK card, pet prompts and bonus chips (gui-designer; the server-side cap and record by the scripter). The cracked-wall teaser and the hub meter tube (builder). Sound for the arrival, the win, the meter and the callouts. Checks for every new rule, a security read of the new server paths, a two-client run, performance at the hub with the giant present | gui-designer (sonnet), scripter (opus), builder (sonnet), audio-specialist (sonnet), qa-exploit-reviewer (opus), performance-optimizer (opus) |
| **W3**, Fri 4 Dec | The orchestrator's looks on screen at phone sizes. A whole Boss Hour by test hook. Fixes. Part one's gate. `handoff-m7.md` (part one) and the published-only steps added to `two-device-checklist.md`. Save, commit | orchestrator, producer (sonnet) |

### Part two (starts Tue 1 Dec where roles are free; its server and world work after part one's gate)
| Wave | Work | Roles (suggested model) |
|---|---|---|
| **P2-W0**, from Tue 1 Dec, in parallel with part one | The manager picks the theme (default Dino Studs). **P2-ART2: the art-director also proposes one new creature idea, not a mantis and not close to any of the 38 existing creatures (the manager picks; see "Changed by the manager's second round").** Creature briefs to models: art-director sheets, modeler-3d builds the eleven creatures (ten and the red panda) and imports by the group route. No file shared with part one | art-director (opus), modeler-3d (opus) |
| **P2-W1**, Sat 5 to Sun 6 Dec, after part one's gate | The tables (`ROLL_ODDS`, `ZONE_MIX`, `POWER`, `INCOME`, the gate formula's end, `specialPriceZone`'s clamp, hazard list, the Titan's and Rare Rush's zone pick, the strip, the id parser's second-creature case). The lane's end rebuilt, the Big Bag moved 200 studs | tech-lead (opus), scripter (opus), builder (sonnet) |
| **P2-W2**, Mon 7 Dec | Big Stomp, the Stampede, the creatures' moves, sound, the red panda's runner server rule. The economy paper run (zone 6 to the first zone 7 boss; a full zone 7 plot against the track costs; the Titan case) | scripter (opus), animator-vfx (opus), audio-specialist (sonnet), game-designer (opus) |
| **P2-W3**, Tue 8 to Wed 9 Dec | Full regression, performance on a phone-sized budget, a security read of the new server paths, the orchestrator's looks, part two's gate, `handoff-m7.md` part two. Save, commit | qa-exploit-reviewer (opus), performance-optimizer (opus), orchestrator, producer (sonnet) |

Cut order if part two runs short, first to last (each cut is clean; the giant and Boss Hours are never cut): the second creature of four tiers
(six creatures instead of ten); the Stampede; then part two moves to Saturday 12 December. If the manager wants all of it on Saturday anyway, the
same order applies and, if still short on Thursday night, Zone 7 itself moves to part two (which is the split above).

## Between the parts: the manager's steps
Nothing here blocks the build unless the manager asked to stop after part one.
1. Publish part one before Saturday 5 December 14:00 UTC (the manager's), after the cleanup in `two-device-checklist.md` (`Workspace.BaseExamples` is Studio-only and goes before publishing; no `HFB_` attribute left on Workspace).
2. Use "migrate to latest update" after each publish: an old server shows a temporary profile to a player with a newer save (safe, but it reads as lost progress).
3. Create part one's Event card (needs the game public) and, in the launch hour, part two's short card.
4. Part two's publish is the manager's too, with the same migrate step.

## Gate, part one (part one is done when)
1. R0: save version 6 loads an empty v5 record and a v5 record with a Champ Roo; `Schema.reconcile` keeps the new keys; every new key is in `Schema.PROTECTED` with one owner in `Schema.CLAIMS` and in `Config.Rebirth.KEPT`; its own check passes before and after.
2. A Boss Hour starts on the hour by the server's clock, lasts 10 minutes, and a client that joins mid-hour sees the same time left (two clients agree within a second). A server that starts mid-hour with more than 30 s left shows the giant with the right time left.
3. The giant's Power is 1.5 x each player's own (floor 40) and always uses the `hard` band; one win per player per hour; a second claim in the same hour is refused by the server in the order `tutorial`, `closed`, `wonThisHour`; nothing is granted on a loss, a leave or a timeout; a failed save write grants nothing and does not use up the hour.
4. First win puts the giant in the crate once; wins 2 to 5 add one star each and the giant's income rises 25% of its own per star (x2 at four stars); a player who sold it gets it back with its stars; later wins give the timed boost and nothing else; all of it survives rejoin and rebirth as stated.
5. No remote added without validation (type, range, rate, state, distance); the security read finds no CRITICAL or HIGH.
6. The HUD chip and list fit at 874x402 and 640x300, cover no HUD tile, the Huss button or the zone strip, and use the manager's text rule; times in the list are the player's local time from the server's clock.
7. Zone goals: the chip, READY (once per zone per player, never in the tutorial), TOO STRONG (the fight still starts) and UNDERDOG (2x or more, server-judged, per-player and per-server caps, no reward) behave as the spec says; no zone is locked.
8. The event ends at its stated end and the chip switches to Titan Hours; a server that starts after the end never shows the giant.
9. The meter fills from server-counted releases only (no client count, fight punches excluded); its target follows the player count and can go down mid-fill, never up; the rest lasts 10 minutes; the reward adds time under the 2-hour cap.
10. The pet prompts respect their caps (1 per session, 1 per UTC day, 3 days per tile, never in a first session or the first 5 minutes of a session, never during a fight, a carry or another prompt, not if the pet is owned or its price did not load); the free route sits beside each and is listed first; the bonus chips show on the spots the spec lists.
11. The rotation shows next week's special as a silhouette ("COMING SOON" until part two); a second Champ Roo is never granted: the star rule applies from part one; `SPECIAL_LEVEL_CAP` is the seven-entry table.
12. Hub triangles in view and client script time with the giant present are measured and reported against the M6 numbers; the cracked wall stays inside the part budget.
13. The orchestrator has looked at: the giant in zone 1 (the review line is gone from the place; the look is by test hook in zone 1), a whole Boss Hour by test hook on a phone size, the chip in the hub and in a fight, the meter bar and tube, a pet tile and the bonus chips. Motion, fun and sound are the manager's.
14. Full regression (the gate's play and edit lists) has no new failure; the place is saved; the game repo is committed.

## Gate, part two (part two is done when; `m7-spec.md` 3.9)
1. Gate 7, the room, the hazard and the moved Big Bag are built by script on an empty lane end and pass the coordinate sweep; no coplanar faces.
2. Ten creatures (or six, if cut) and the red panda are on the zone's creature list with moves, portraits and names in the skin.
3. Every table in spec 3.3 is in Config; `ROLL_ODDS` and `ZONE_MIX` rows total 100; a 100,000-roll check matches them.
4. The Lucky Spin's picker and odds are unchanged, byte for byte.
5. Stampede: on at pickup in zone 7, off at the first hit; speeds measured; Carry's checks pass at 37.5 studs a second.
6. The red panda collects one pad per 45 s for an online owner only; rotation and star rules as in the spec.
7. Full regression; hub and zone 7 triangles and script time against M6; a security read of the new server paths; the economy paper run is written.
8. The orchestrator has looked at: the zone at phone size, the hazard, one carry home with and without a hit, the red panda on a plot. Fun, pace and sound are the manager's.
9. The place is saved; the game repo is committed; the manager's steps (publish, migrate, the second card) are in `manager-todo.md`.

## Changed by the manager's second round (2026-11-30; `roadmap/manager-picks-2026-11-30.md`, last section)
Only what the answers change. Nothing else in M7 moves.
| Item | What changes in M7 | Where |
|---|---|---|
| The Boss Book's "captured" rule | A creature enters the Book when it is first **placed in the player's own base** ("captured"), not when it is beaten. So the silent Book writer in R0 hooks the **place path** (`Systems/Base`), not the win. Wins stay counted (`stats` and the entry's win count), because the Book shows them once a creature is captured. The key's name and shape are the data-engineer's call (today `Data/Schema.lua` has `book.seen[id] = { first, n, r }`, written by `Systems/History` at a win). **The data-engineer has been told** (the orchestrator, at the manager's request). A v5 record that already holds placed bosses gets those ids marked captured on its first load as v6; crated bosses count once placed | R0-1 |
| One Book that grows | Part two leaves the Book's count open: Zone 7's ten creatures and any later creature go into the same creature list the Book reads (`Config.Zones` and the skin's names), with **no new literal 36 or 46 anywhere**. The Book is 46 with Zone 7 (the specials row is not counted). Zone 7's page has ten cells (four tiers hold two creatures): nothing may assume six cells a zone. The Book's code is M8's; M7 only keeps the door open and names the list in `handoff-m7.md` | Part two, P2-W1 |
| A praying mantis (new idea), then dropped | The manager: "new creature idea: praying mantis." Zone 6 tier 5 is already Void Mantis, so the orchestrator asked. **The manager answered: "oh okay if we have a mantis let's think of something else. not a mantis."** No mantis. New W0 task in part two (P2-ART2): the art-director proposes **one new creature idea that is not a mantis and not close to any of the 38 existing creatures** (the 36 zone bosses, the Bag Brute and Champ Roo: a different animal or thing, silhouette, colour and setting), with a name and a sheet; the manager picks. It takes one of Zone 7's ten slots (or is held for a later event creature if the manager prefers), so the id table does not grow | P2-ART2 |
| The group-join reward | Unchanged in M7 (it becomes a free glove with the glove system in M9). M7 does not touch `Config.Rewards.GROUP` | - |

## Answers (what the manager has said, and what the build still assumes)
| Question | Status and what the build uses |
|---|---|
| Zones open or locked? | **Answered: open** ("ok don't block, keep going"). Goals, no gate. |
| Champ Roo's level cap by zone | **Decided** (TEAM CALL M6-ORC-ROO, built). Zone 7 opens levels 19 and 20 (proposal, part one). |
| The plain patch under labels (`Kit.clearUnder`) | **Answered: it stays.** |
| The review line | **Removed.** M7 does not use it; the giant is looked at in zone 1. |
| What is the giant? | The art-director proposes three looks; the build uses the art-director's first as the working look, marked PROVISIONAL, until the manager picks. No season, so it can return; the card does not promise it never will. |
| What time on Saturday? | 14:00 UTC (6 AM Pacific, 9 AM Eastern). Unchanged. |
| Does rebirth feel good? Is one hour to zone 6 the pace wanted? | Not answered. M7 changes neither. |
| Zone 7's theme | The manager picks one of three (spec 3.1). Default **Dino Studs**. |
| The red panda's name | The manager picks (spec 2.3). Default **Rascal Ringtail**. |
| A new creature idea (the mantis was dropped) | Answered: "not a mantis". The art-director proposes one new idea, not a mantis and not close to any of the 38 (P2-ART2); the manager picks. Default if unanswered by Tuesday: the art-director's first choice takes a Zone 7 slot. |
| The Book's count | Answered: one Book that grows (36 now, 46 with Zone 7). M7 leaves it open. |
| The designer's six open questions | In `manager-todo.md`, "Roadmap questions", each with its default. |
| Smaller defaults the build uses and logs | Titan Hours at 01:00, 11:00, 19:00 UTC; no koala; the two extra prompts (`fightTimeout`, `longCarry`) are not built; the Lucky Spin does not gain zone 7. |

## The Huss Boxing Ring: a marked slot (Update 1, not in M7)
The manager, 2026-11-30: "have like a 'huss boxing ring' in the middle. where players fight each other ... we somehow take their power into account ... I'd like to have this in with first major update/event." The game-designer writes `roadmap/boxing-ring-spec.md`; the producer does not design it. It is part of Update 1. Its flag is `BOXING_RING` (W0-FLAGS). It gets its own milestone line and size once the spec exists; until then **SLOT: size and place in the order unknown.** (Note for the spec: F8 stands, "nothing is taken from another player"; the ring is a new kind of fight and the designer decides how power counts and what is staked.)

## After M7
The rest of the roadmap is in `roadmap/roadmap.md` sections 1 and 3: M8 `requirements/m8-plan.md`, M9 `requirements/m9-plan.md`.

## The Huss Boxing Ring (spec ready 2026-11-30)
Spec: `requirements/roadmap/boxing-ring-spec.md` (section 5 has the exact plan edits; not yet merged into the tables above). Two steps, each behind its own switch: A `ring` (the ring moved beside the lane, a sparring partner at your own Power, three belts; about 5 role-days; beside part two, with an Event card) and B `ringDuels` (player matches, extra hearts by Power ratio capped at +3, a per-server RING CHAMP crown, streaks, a capped daily boost; about 4 role-days plus a two-device run; one part later, quiet). Step B needs a saved `ring` key in a published save version before its switch goes on. Defaults the build uses until the manager says otherwise: paid pets do nothing in the ring; the ring swaps places with the pond; the sparring partner is Champ Roo; no weekly ring board; 2x Power for the day's first three matches.

## Added by the manager on 2026-12-01: carry more than one boss, unlocked by rebirth (an M7 goal)
Their words: "we should add upgrades to carry limit. maybe with rebirth 1 we allow carrying 2. rebirth 2 we allow carrying 3 at a time. make that an m7 goal."
- **The rule as said:** carry limit 1 with no rebirth, 2 from rebirth 1, 3 from rebirth 2 ("maybe": the numbers are a starting point, the manager's to confirm).
- **Not specced yet. The M7 chat writes the requirement before building it** (game-designer for the rule, scripter on opus for the server: carrying is server authority and touches the save's carry state). Questions the spec must answer, each with a default for the manager:
  1. Rebirth 3 and later: stays at 3, or keeps growing? (Default: stays at 3.)
  2. How a second boss is picked up: only after going back out and winning another fight while still carrying the first? (Default: yes; a win while carrying adds to the stack if under the limit, otherwise the existing "hands full" refusal.)
  3. What a hazard hit or DROP does: drops the whole stack, or the top one? (Default: the whole stack, each with the usual 8 s grab window.)
  4. Carry speed with 2 or 3: unchanged, or slower per boss? The Carry Speed track and the Fast Carry pass must keep meaning what their text says (see REL-CARRY-14: the manager kept the slowdown because of them).
  5. How it looks: stacked on the head (the height limit of the carried model, the LEVEL labels, the outline budget, what other players see through `Controllers/CarryOthers`, added 2026-12-01).
  6. Placing at home: one press places all, or one at a time?
  7. Where the player learns it: the Rebirth screen's reward lines ("Carry 2 bosses at once"), which makes rebirth worth more.
- **What it touches:** `Systems/Carry` (one carried boss today), `Systems/Fight` (start a fight while carrying), `Systems/Hazards`, `Controllers/Carry` and `CarryOthers`, the Player attributes that publish a carry (REL-CARRY-12 publishes ONE: `CarryState`, `CarryCreature`, ...), `Ui/Rebirth`, the save (carry is in-session state; check what a leave while carrying two does), analytics (Trip funnel), `docs/controls.md`.
- **The manager's answers, 2026-12-01 (their words: "it should stay at 3. hazards drop whole stack. no change in carry speed. stacked on head. place one by one."):** question 1: the limit stays at 3 from rebirth 2 on. Question 3: a hazard hit (and DROP) drops the whole stack. Question 4: carry speed does not change with 2 or 3 bosses. Question 5: stacked on the head. Question 6: placed one by one. Still open: question 2 (how the second boss is picked up; the default stands unless the manager says otherwise) and question 7 (where the player learns it).
- **With REL-BOSS-1 (2026-12-01, bosses are now first come, first served for the whole server):** carrying more per trip means each player takes more bosses out of a shared zone per trip. Check the roster and respawn numbers against it.
- Behind a feature flag in `Shared/Config/Features.lua` like every M7 feature (off for Live until its release).

## Added by the manager on 2026-12-01: a seventh punching bag for Strength 31 to 35 (an M7 goal)
Their words: "add a seventh bag for levels 31 to 35 in m7".
- **Why it is needed:** the bag's look changes every five Punch Strength levels (`Config.Bag.LEVELS_PER_TIER = 5`, `Bag.TIER` clamps to 6). LVL-1 (2026-12-01) raised Strength's max from 30 to 35, so levels 26 to 35 all show bag 6. A seventh bag gives 31 to 35 their own.
- **What it takes:** a seventh bag model in the Brick Brawl stud style, built like the other six (headless Blender voxel builder in `tools/blender/`, imported and set up by `studio/BuildBags.lua` into `ServerStorage.BagModels` with attribute `Tier = 7`); `Ids.BAGS` gains the seventh id; `Bag.TIER`'s clamp goes from 6 to 7; `Systems/BagSwap` clamps to 7; the skin's entries for the new bag (name if bags are named, colours, the bag sign) in `Skins/brickbrawl/` and the stub; a seventh thud sound (`thud_bag7` beside `thud_bag2..6` in `Config/Audio.lua`, sourced by the audio-specialist: Creator Store or earshot, measured, the manager picks from a listening page) or a stated reuse of bag 6's; the feel rows that are per bag (flash, swing, dust in `Controllers/Feel`); checks that assert six bags.
- **Look:** it should read as clearly above bag 6 at a glance (art-director; one style, no new art direction). The map and model rules apply: the manager approves the look before it is built in (a render or a FigCraft board), no Higgsfield 3D.
- **Note on who sees it:** with the first rebirth at 1M (PACE-2) a first-run player is around Strength 20 (bag 4) when they rebirth, and a rebirth resets Strength. Bag 7 is a late, multi-rebirth sight.
- No save change (the bag tier is derived from the Strength level). No feature flag needed unless it ships with other M7 pieces: it only changes a look.

## Added by the manager on 2026-12-01 (evening): bosses in a base show their rarity (an M7 goal)
Their words: "bosses when in base should somehow show rarity. maybe with a color of something maybe of the level little indicator to give more rarity to what's in bases".
- **What is asked:** a boss standing on a base pad shows its rarity at a glance, so a base reads as more or less rare. The manager's own idea for how: colour, possibly the colour of the small level indicator the pad already has. The how is open; the manager picks from options.
- **To do first:** the gui-designer and art-director offer two or three treatments on a mockup (FigCraft, real boss models, the style guide's rarity colours), the manager picks, then it is built.
- **Rules that apply:** world labels shrink with distance (no BillboardGui that keeps its screen size); it must read on a phone; other players see it too (a base is looked at by visitors); one style with the rarity colours already used on the rarity reveal and the Sell row.
- No save change expected (rarity is derived from the boss). Behind a feature flag if it ships with other M7 pieces.

## Added by the manager on 2026-12-01 (evening): the fight's RUN button sits over the chat on PC (an M7 fix)
Their words: "the run button on pc kinda shows up over the chat, make it more in the middle of the left side when fighting a boss the run button. just a little lower."
- **What is asked:** on desktop, during a boss fight, the RUN button moves a little lower, toward the middle of the left side, so it no longer overlaps the Roblox chat window.
- **To check when building:** the chat window's size on desktop (open and closed), the same button on phone, tablet and console (the manager named PC only: other devices keep their place unless they overlap too), the thumb zone on touch, and the fight overlay's other pieces at the new spot. Seen on screen at desktop size with the chat open before it is called done.
