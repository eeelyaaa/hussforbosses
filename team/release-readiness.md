# Huss for Bosses: do I need to finish M7, M8 and M9 before release?

Producer, 2026-11-30, from the records. For the orchestrator to relay. Updated the same day after the manager's third round of answers: the release order is now a question the team does **not** decide (options in section 3).

**Update, same day (the manager's newest words; `requirements/roadmap/manager-picks-2026-11-30.md`):** M7 to M9 are **Update 1** and M10 is **Update 2**; Update 1 goes **live in parts**, each feature switched on when it passes its gate, not all of them as events; bug fixes can be published at any point; the manager always publishes and the main session saves the place and prepares the build (section 5). Section 3's two options are about M6 and M7 timing and stand as the record.

The manager asked: "do I need to finish m7 m8 and m9 before release the project?"

## 1. The team's position
**No.** M6 is the release build. M7 to M10 are updates after release: M7 is framed as an ongoing event, M8 to M10 as updates and events (`m7-plan.md` to `m10-plan.md`). Nothing in M6 needs them. The manager's later words ("I would like to get some of these features though in before release. so I think i'll try to get through m7 at a minimum") are a wish for timing, not a technical need: see section 3.

## 2. What IS needed before publishing (from the records)
| Item | State | Record |
|---|---|---|
| Save version 6 in the build | **In progress**: `Schema.VERSION = 6` and edits to `Data/Schema.lua`, `Migrations.lua`, `Session.lua`, `Systems/History.lua` are uncommitted in the game repo; `studio/checks/SaveV6.lua` exists; no `verification/m7-r0-save-v6.md` yet. The Book's record is changing to "captured on the place path" (the data-engineer has been told). It needs its own check passing, before and after, and a commit. Rule: no old code may be published over v6 later | `board.md` R0-1, roadmap section 4 |
| `RemoveBaseExamples.lua` | Not run. The example bases are Studio only; run it before publishing | `verification/m6-base-examples.md`, `manager-todo.md` |
| `RemovePhotoMode.lua` | Not run. The photo helper (`BuildPhotoMode.lua`, release-art shots) is Studio only; remove it when the shots are done | `studio/RemovePhotoMode.lua`, `test-hooks.md` |
| The review line | **Already removed** (the review line is gone from the place) | `build-state.md` 09:30 |
| Clear `HFB_` attributes from Workspace; save the place | Not done by the team: only `HussForBosses` may remain; save to Roblox, then publish | `two-device-checklist.md` |
| Page text pasted, questionnaire submitted | The manager's: description, content rating (paid item trading No; paid random items Yes for the spin), group description. Text written, nothing pasted | `release-page-text.md`, `manager-todo.md` |
| Release art | One capture taken (a base shot); icon, punch, Titan fight, carry and teaser not captured; no generation yet; the Higgsfield balance is 10.24 credits, all planned for release art | `release-art.md`, `assets-src/page/README.md`, `build-state.md` |
| The two-device checklist | Run **after** publishing privately (real phone, a second account, real purchases) | `two-device-checklist.md` |
| The M6 formal gate and the four quality reviews | **Not run.** G3 (K1-K29, S1-S18), Friction (device and flow), Feel and Look reviews. What ran: G1, G2, PERF-F, the security review and the orchestrator's looks (`handoff-m6.md`) | `handoff-m6.md`, `board.md` |
| Unlooked on screen | About fifteen groups of items from the M6 records nobody has looked at: tutorial line and spotlight, SELL panel, Rewards day-7 reveal, HUD at 640x300, heavy hits and bag chain, music and wind, the map in play, lighting, ambient life, creature motion (38), the shop under AgentGuard. The full list is `handoff-m6.md` section 4 | `handoff-m6.md` |
| Known failing budgets | Hub centre view 81-88k triangles against 70k; skyline 22,730 against 9,000; order-dependent check rows; Void Mantis reads like a robot; z5_t5 flop | `handoff-m6.md` section 4 |
| The manager's own playtest (pass 5) | Not done on M6 | `handoff-m6.md` section 2 |
| Releasing paid items: no stand-in creature | CR-S3 reports 0 stand-ins; confirm before publishing | `two-device-checklist.md` |

## 3. The release order: two honest options (the manager decides; the team does not)
The manager wants M7 "at a minimum" in before release **and** wants to publish today and run ads for 3 to 4 days at about 16 a day ("$10 on engagement $5 on plays"). M7 part one is four working days; part two four to five more (`m7-plan.md`). They cannot both happen as stated.

| | **A. Publish M6 now; M7 lands as the first update** | **B. Hold the release until M7 is built** |
|---|---|---|
| Publish | Today or as soon as section 2's list is done (save v6 first, about half a day; the manager's steps; release art) | After M7 part one's gate: Fri 4 Dec earliest (the plan's own date for part one); after part two: Wed 9 Dec earliest, latest Sat 12 Dec |
| Ads start | Right after publishing: 3 to 4 days of data before Saturday | After publishing: the days around 4 to 5 Dec (part one) or 9 to 13 Dec (both parts) |
| M7 | Part one is the first update and the "ongoing event" on Sat 5 Dec 14:00 UTC; part two Wed 9 Dec to Sat 12 Dec. Players who joined from ads meet an event already running | In the release itself; the first card is the launch |
| What it buys | Real players find bugs while M7 is being built; funnels and traffic exist when M7 ships; the event frames itself as an update, as M7 is already written | A bigger first impression (a giant, Boss Hours, Zone 7 on day one); no "update" to announce at launch |
| What it costs | Players see the M6 game first. The M6 gate and the four quality reviews are still not run. Launch-week faults outrank M7 (`m7-plan.md`) and may push a date. The Saturday 5 Dec date holds only if release prep and M7 W0 do not collide in the same days | Release waits 5 to 9 days. Ads money waits too. Bugs a live game would show are found later. M7 is built with no real players and no funnel numbers. The M6 gate would still be unrun unless added to the schedule |
| Risk | Two streams at once (release prep and M7 W0 to W3); a save or tutorial fault in launch week takes the team from M7 | A long wait with nothing live; a larger first drop with a larger first-day risk |
| What the manager does | The section 2 steps today; the ads plan (read Roblox's advertising standards page first: it is unread) | The same, a week later |

**Recommendation slot (the orchestrator confirms or changes):** A, because ads on a live game are how the bugs get found and M7 is already framed as an event.

Features not in M7 (M8 onward): "if we don't we can frame them like updates/events and have it release like that" is already how they are planned: each has an update announcement or Event card (`m8-plan.md`, `m9-plan.md`, `m10-plan.md`).

## 4. What is deliberately NOT needed before release
M7 (a wish, see section 3), M8 (Book, Stars, perks, bag upgrades, fusion), M8b (the bigger base: the hub must stay as released), M9 (quests, gloves, likes, the boss rush), M10 (the season pass); Zone 7; the red panda and the new creature; the Huss Meter and the calendar; any new pass or product; Event cards beyond the first; the Referral Rewards banner (after the game has been live a day); the group reward on Live; the season pass; the plot editor; tag-team fights.

## 5. Bug-fix builds: publish at any point (the manager, 2026-11-30)
The manager: "any bug fixes we are okay to publish/deploy at any point. we just won't wire in things for players unless we are in dev mode in studio to test it out." So the code line carries unfinished features behind flags (`Shared/Config/Features.lua`, `requirements/m7-plan.md` task W0-FLAGS), off for players on Live, and a fix can go out whenever it is ready. Before M7's flag module exists, there is nothing unfinished to leak: M6 is the code line.

**Who publishes: the manager, always (answered 2026-11-30: "just prepare for me to publish. I'll handle publishing, you can save.").** The main session saves the place to Roblox, prepares the build (the table below) and tells the manager it is ready. This is a rule for every release, quiet or event, not a question. Releases need not be events: "we can release any point"; a quiet release is a flag switched on in a prepared build, with at most a line in the update note.

**What a bug-fix build must pass before it is offered**
| # | Check | Evidence |
|---|---|---|
| 1 | The regression gate's play list and edit list (the M6 and later checks the milestone gates name) run and show 0 FAIL, or each FAIL is named as already known | `verification/` file for the build |
| 2 | The save checks: records of the current version and the one before load; no old code is published over a newer save version (v6 rule) | `SaveV6.lua` and the later save checks |
| 3 | The flag check: every flag on for Live is in the release set and has its gate file with `GATE: PASS`; every other flag is off for Live (`python tools/check_features.py`, Studio `checks/Features.lua`). Since REL75 (2026-12-03) 16 flags are on for Live, ZONE7 / RED_PANDA / BAG7 among them; the flags-off checks force a flag off by hook (the six-zone game) | The check's output |
| 4 | The fix itself has a check that fails before and passes after | The same file |
| 5 | Nothing from `BaseExamples`, the photo helper or `HFB_` attributes is left in the place (`two-device-checklist.md`) | The cleanup lines |
| 5b | The place is saved in its Live look (REL75-WORLD-1, 2026-12-03): `run("LiveWorld.lua")` puts every Live = true flag's world in place as a player's server makes it, then `run("checks/PreSaveFlagWorld.lua")` prints SAFE TO SAVE (every Live flag's world shown with its records, nothing of a Live = false flag shown or held, no stray record, no `HFB_` test hook; clear `HFB_AgentGuard` / `HFB_SaveOff` after the run). With `Workspace.PreSaveFlagWorldProof = true` it also proves a server start from that place: all off, back to the identical world, and a second start moves nothing. Before REL75-WORLD-1 the rule was the opposite (no flag world shown) | The check's output |
| 6 | The place is saved to Roblox | The orchestrator's note |
| 7 | A local commit in the game repo (never pushed without the manager) | The commit id on the board |

**After a publish.** A published update reaches servers that start after it; servers already running keep the old code until they shut down. "Migrate to latest update" (or shutting servers down) restarts old servers. Sources: own-game procedure in `projects/deja-kill/team/two-player-test.md` row 9.1, and the old-server behaviour recorded in `requirements/roadmap/m7-spec.md` (an old server reads a newer save as a temporary profile). **UNVERIFIED against the official docs: no digest in `vault/roblox-docs/` covers publish and server restart.** The live-ops role writes the digest before the first live bug-fix publish; until then, treat the line as the team's working belief.
