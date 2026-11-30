# M9: "Champions" (two Saturdays in January: 2027-01-09 and 2027-01-16)

Planned by the producer on 2026-11-30 from `roadmap/roadmap.md` (sections 3 and 4). **None of M9 is specced to build level yet.** Run it with
`/build huss-for-bosses until M9` once M8 is done. The designer sized it at 10 to 12 days and 9 roles.

## The manager's words, per feature (verbatim, 2026-11-30)
| # | Feature | The manager said |
|---|---|---|
| 10 | Daily quests, three a day, and a weekly chain | "yea good idea" |
| 19 | Glove skins and punch effects | "yes that's good idea. let's come up with some!" (the ideas are in `roadmap/glove-skins-ideas.md`: 15 gloves, 8 effects, every name a proposal) |
| 17 | Event-only pet or boss skin | "good idea. yes lets add. we can also have boss skins I guess as you said" |
| 13 | Visit and like bases, with like boards | "yes let's add this. with like boards. maybe in future update we can have 'customize your layout' update and allow people to purchase changes to their plots. like different holders, bags, designs, etc." |
| 11 | Weekly boss rush: five bosses, timed, a best-time board | "perfect idea" |

## What waits on the manager
| Item | State | Needed |
|---|---|---|
| The season pass (#20) | `roadmap/season-pass-brainstorm.md`. The designer recommends **not yet**: run a free stamp card with the next two events, decide with four weeks of numbers (late January at the earliest). The manager said: "we should brainstorm it, run it by me, and if I approve you build it." | The manager's yes, no or "later", and two answers (may a season's last reward come back; is an earner fine on the paid track). **No build until the manager approves.** A pass needs M9's quests and skins first |
| Glove and effect picks | `roadmap/glove-skins-ideas.md` | The manager and the art-director pick which of the proposals to build first; earned ones first |
| Every paid item | Each paid glove, effect or skin is a new pass or product the pack never approved | The manager's yes and price per item (gold means Robux, so gold appears only on paid items) |
| The first event item | The designer's proposal: **earned, not sold**. A sold limited-time item needs the manager's yes, a price, a stated real end, and a benefit the giant does not give free | The manager's call |
| The boss rush question | Paid pets change fight speed; on a public best-time board it will be noticed. The fairness line allows it | The manager: leave it, or a separate board for players without speed pets. Default: leave it, one board |
| The example bases (#21) | Look only, from M8 | If the manager asks for a feature, it needs its own spec (not in M9 unless said) |

## What M9 builds
| Order | # | Piece | Needs | Size (designer's paper, with checks) |
|---|---|---|---|---|
| 1 | 10 | Daily quests (three a day) and a weekly chain; a second tab on the Rewards screen; a missed day costs nothing | Save `quests`; the silent `stats` counters from R0 | game-designer 0.5; scripter 1.5; gui-designer 1.5; checks 1 |
| 2 | 19 | Glove skins and punch effects, a Locker screen; earned ones first | Save `owned`, `equipped`; the Locker | art-director 1; modeler-3d 1.5; animator-vfx 1.5; scripter 1; gui-designer 1.5; checks 0.5 |
| 3 | 17 | Event-only pet and boss skins | The Locker; the Pets system accepts a second kind of ownership (pets are passes today) | scripter (opus) 1.5; modeler-3d 1; gui-designer 0.5; checks 0.5 |
| 4 | 13 | Visit and like bases; like boards in the hub (a total board and a weekly one) | Save `likes`; ordered stores `HFB_<Env>_Likes_All` and `HFB_<Env>_Likes_<weekId>` | scripter (opus) 2; builder 0.5; gui-designer 1; qa-exploit-reviewer 0.5; checks 1 |
| 5 | 11 | Weekly boss rush: a fixed gauntlet of five, timed, a best-time board | Save `rush`; an ordered store per week | game-designer 0.5; scripter (opus) 2.5; gui-designer 1; animator-vfx + audio 1; qa-exploit-reviewer 0.5; checks 1 |

## Specs needed first (none exists yet)
| Spec file to write | By | Covers | Before |
|---|---|---|---|
| `requirements/m9-quests-spec.md` | game-designer (opus) | The quest pool, the weekly chain, rewards on the economy sheet, what each counter reads | Quests code |
| `requirements/m9-cosmetics-spec.md` | game-designer (opus), art-director (opus) | Which gloves, effects and skins are built, how each is got, the Locker, what other players see, the Pets system's second kind of ownership | Locker and skins code |
| `requirements/m9-likes-spec.md` | game-designer (opus), qa-exploit-reviewer (opus) | The like rules, the limits against alt accounts, the boards, how a visitor reaches another plot | Likes code |
| `requirements/m9-rush-spec.md` | game-designer (opus) | The five bosses, the timed run judged by the server only, the board, the week rollover, the paid-pets question | Rush code |
| `requirements/m9-contract.md` | tech-lead (opus) | Calls and payloads, the ordered stores | Any wave that builds both halves |

## Dependencies
- M8 done. Save version 7 already holds the empty M9 tables (`quests`, `owned`, `equipped`, `likes`, `rush`). If it did not, a version 7 task comes first through the `roblox-data` skill.
- R0's silent `stats` writers have counted since release, so quests and glove unlocks read real totals.
- Boss skins (#17) and boss-related gloves read M8's Book (page unlocks). Order inside the milestone: quests, Locker and gloves, event skins, likes, the rush.
- Paid items (a gold glove, Gold Coins) need the manager's yes and a price before any dashboard change.

## Waves by week
| Week | Work | Roles (suggested model) |
|---|---|---|
| Week of 28 Dec | Specs and contract; art pass on the picked cosmetics | game-designer (opus), tech-lead (opus), art-director (opus), modeler-3d (opus) |
| Week of 4 Jan, Mon to Fri | Quests, the Locker and the first earned gloves and effects, event skins | scripter (opus), gui-designer (sonnet), animator-vfx (opus), audio-specialist (sonnet), modeler-3d (opus) |
| Saturday 9 Jan | First drop: quests, the Locker and the earned cosmetics, with its gate | orchestrator |
| Week of 11 Jan | Likes, the boards, the boss rush and its board | scripter (opus), builder (sonnet), gui-designer (sonnet), qa-exploit-reviewer (opus) |
| Saturday 16 Jan | Second drop: likes and the Boss Rush, with its gate and the card "BOSS RUSH: FIVE BOSSES, ONE CLOCK" | orchestrator |

## Event card
Title pattern "BOSS RUSH: FIVE BOSSES, ONE CLOCK". The teaser shows five black silhouettes in a row under a stopped clock reading "??:??". It hides which five, the board prizes and the gloves. Quests and likes need only an update announcement. A manager step.

## Gate (M9 is done when; checked for each drop)
1. The ordered stores exist, are named with `Config.Env`, and a board reads the right week; all writes are server-side.
2. Quests: three a day reset at midnight UTC, the weekly chain advances only by server-counted events, a missed day costs nothing, rewards come from the economy sheet.
3. The Locker: every item shows how to get it, in one line; equipped items show on other players; no item changes a number; the paid ones (if any) are plain passes or products at a price the manager set, never a random box.
4. Likes: given in the same server, both saves open, the limits hold against a second account, a like is never refused silently; the boards show the top ten.
5. The Boss Rush: the five bosses are fixed for the week, the run is timed and judged by the server only, a leave or a failed save grants and records nothing; the best time is a write that cannot half-finish.
6. No remote added without validation; the security reads find no CRITICAL or HIGH; the five quality passes ran for each feature.
7. The orchestrator has looked at each screen at phone and desktop size; the place is saved; the game repo is committed. Fun, pace and sound are the manager's.

## Future notes, not in M9
- #14 tag-team fights: the manager: "maybe in a future update. not for now. but keep note." Kept as a note only.
- #18 "customize your layout" (the plot editor that shows only on your own land, camera above the plot, changes as you scroll through the options, paid plot changes such as holders, bags and designs): a future update after M9; the like boards come first.
- #20 the season pass: only on the manager's approval (above).
