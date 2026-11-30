# Huss for Bosses: do I need to finish M7, M8 and M9 before release?

Producer, 2026-11-30, from the records. For the orchestrator to relay. Updated the same day after the manager's third round of answers: the release order is now a question the team does **not** decide (options in section 3).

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
