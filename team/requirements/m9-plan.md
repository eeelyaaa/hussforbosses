# M9: "Champions" (two Saturdays in January: 2027-01-09 and 2027-01-16)

**Update 1 (regrouped 2026-11-30).** M9 is the last build milestone of **Update 1** (with M7, M8, M8b and the Huss Boxing Ring; `roadmap/roadmap.md`, section 1a). The Saturdays are its own pacing; Update 1 goes live in parts: the boss rush is an event; quests, gloves, likes and the group glove are quiet releases (`roadmap/roadmap.md`, 1b). Built behind its feature flags (`m7-plan.md`, W0-FLAGS). The group-join glove stays OFF on Live until M9's glove is released (already this plan's rule).

Planned by the producer on 2026-11-30 from `roadmap/roadmap.md` (sections 3 and 4); **updated the same day with the manager's second round of answers**. **None of M9 is specced to build level yet.** Run it with
`/build huss-for-bosses until M9` once M8 is done (M8b may ship before or after M9's first drop; M9's first drop does not wait for it). The designer sized it at 10 to 12 days and 9 roles.


## Added by the manager, 2026-12-02 (night): a glove shopkeeper in the middle (NOTE ONLY, not specced, not built)
"also make note for whatever milestone will sell gloves (i think 8) for them to make a shopkeeper in the middle that waves at you that will sell gloves"
- Gloves are sold in **M9** (this plan), not M8, so the note lives here; the M8 planning agenda points to it.
- **What to plan:** a shopkeeper character standing in the middle of the hub who waves at the player (an idle wave, and a wave when the player comes near) and opens the glove shop when approached or tapped. He is the way into the glove sales (and the Locker's cosmetics if that fits).
- **Map rule:** a new landmark in the hub is a layout change: his exact spot goes on a hub map mockup the manager approves before he is built or modelled.
- **Still to decide at M9's spec:** his look and name (art-director proposes; the manager picks), the wave and its trigger distance, how he works on a gamepad and on touch, whether the HUD also keeps a glove shop entry.

## Added by the manager, 2026-12-02: more cosmetics for sale (NOTE ONLY, not specced, not built)
"I think we will want to sell more cosmetic things, since no users are buying this with robux. maybe let's start selling custom
pads/punching bags as well with m9. note that down somewhere"
- **Why:** passes are not selling for Robux (0 pass sales as of the Tue 1 Dec check); cosmetics are the next thing to try.
- **What to plan with M9's gloves:** custom base PADS and custom PUNCHING BAGS as cosmetic items, sold for Robux, shown in the same Locker.
  Looks only: no Power, cash or fight advantage unless the manager says otherwise.
- **Before any build:** mockups of a first set (pad skins on a real base, bag skins on the real bag), a price per item, and the manager's
  yes per paid item (each is a new pass or product the pack never approved). Bag skins must sit with M8's bag upgrades (the upgrade is
  worn on top of the bag) and with the bag tiers; pad skins must sit with M8's rarity pads (the glowing tier rim).
- Bring it to the M8 planning session agenda as a look-ahead item.

## The manager's words, per feature (verbatim, 2026-11-30)
| # | Feature | The manager said |
|---|---|---|
| 10 | Daily quests, three a day, and a weekly chain | "yea good idea" |
| 19 | Glove skins and punch effects | First round: "yes that's good idea. let's come up with some!" Second round: "glove skins all sound good to me! we can give them in passes too in free pass maybe the very first one should be a free glove. like the shape b let's have a free glove? idk. maybe make the join the group reward a free glove instead of the cash as well." (the ideas are in `roadmap/glove-skins-ideas.md`: 15 gloves, 8 effects, every name a proposal) |
| 17 | Event-only pet or boss skin | "good idea. yes lets add. we can also have boss skins I guess as you said" |
| 13 | Visit and like bases, with like boards | "yes let's add this. with like boards. maybe in future update we can have 'customize your layout' update and allow people to purchase changes to their plots. like different holders, bags, designs, etc." |
| 11 | Weekly boss rush: five bosses, timed, a best-time board | "perfect idea" |

## What changed on 2026-11-30 (second round)
| Item | Now |
|---|---|
| Glove ideas (#19) | **All accepted** (15 gloves, 8 effects). Which are built first is the art-director's and designer's order, earned ones first; nothing is struck |
| Gloves in passes | Gloves may be season-pass rewards (M10). The free track's first tier is a free glove |
| The group-join reward | Becomes **a free glove instead of cash** (see "The group reward becomes a glove" below). Default yes; reversible |
| The season pass (#20) | Approved as shape B. It needs M9's Locker and gloves, so it is **M10** (`m10-plan.md`), not M9 |
| The example bases (#21) | Example B chosen: M8b (`m8-plan.md`). The like boards and the rush gate (M9) go in the hub's yard, which M8b does not touch |

## What waits on the manager
| Item | State | Needed |
|---|---|---|
| Glove and effect picks | All accepted; the order is the team's | Only what the manager wants first |
| Every paid item | A paid glove (Gold Bricks), effect (Gold Coins) or skin is a new pass or product the pack never approved | The manager's yes and a price per item (gold means Robux, so gold appears only on paid items) |
| The first event item | The designer's proposal: **earned, not sold**. A sold limited-time item needs the manager's yes, a price, a stated real end, and a benefit the giant does not give free | The manager's call |
| The boss rush question | Paid pets change fight speed; the fairness line allows it | Leave it, or a separate board. Default: leave it, one board |
| The group glove | Default: a 16th glove drawn for it ("Crew Mitts" is a placeholder name; the 15 already have unlock rules). Alternative: reuse one of the 15 | The manager may pick; otherwise a TEAM CALL |

## What M9 builds
| Order | # | Piece | Needs | Size (designer's paper, with checks) |
|---|---|---|---|---|
| 1 | 10 | Daily quests (three a day) and a weekly chain; a second tab on the Rewards screen; a missed day costs nothing | Save `quests`; the silent `stats` counters from R0 | game-designer 0.5; scripter 1.5; gui-designer 1.5; checks 1 |
| 2 | 19 | Glove skins and punch effects, a Locker screen; earned ones first; **the group glove** | Save `owned`, `equipped`; the Locker | art-director 1; modeler-3d 1.5; animator-vfx 1.5; scripter 1; gui-designer 1.5; checks 0.5 |
| 3 | 17 | Event-only pet and boss skins | The Locker; the Pets system accepts a second kind of ownership (pets are passes today) | scripter (opus) 1.5; modeler-3d 1; gui-designer 0.5; checks 0.5 |
| 4 | 13 | Visit and like bases; like boards in the hub's yard | Save `likes`; ordered stores `HFB_<Env>_Likes_All` and `HFB_<Env>_Likes_<weekId>` | scripter (opus) 2; builder 0.5; gui-designer 1; qa-exploit-reviewer 0.5; checks 1 |
| 5 | 11 | Weekly boss rush: five bosses, timed, a best-time board | Save `rush`; an ordered store per week | game-designer 0.5; scripter (opus) 2.5; gui-designer 1; animator-vfx + audio 1; qa-exploit-reviewer 0.5; checks 1 |

### The group reward becomes a glove (an M5 reward that exists today)
> **Superseded in part by the manager, 2026-12-01 (decisions.md REL-RWD-3, REL-RWD-4).** The group reward is ON for Live now, as cash + the 2x Power boost. Their words for M9: "when gloves come out with m9 we should allow already in group members to claim it. and new people obviously get cash boost and gloves at that point." So at M9 the glove is **added**, not swapped for the cash: a new claimer gets cash + boost + glove; a player who claimed before M9 (`groupRewarded` already true) claims the glove on its own. Use a separate saved mark for the glove, not `groupRewarded`. Where the bullets below say "replaced" or "OFF on Live until", this note wins.
- **The system:** `Config.Rewards.GROUP` (`minutes = 15`, `min = 1000`, `boost = "power2x"`, `seconds = 30 * 60`) and `Systems/Rewards` (`GroupClaim`: `IsInGroupAsync` at the claim, then cash and `groupRewarded` in one `mutate`, then the 2x Power boost), plus the Rewards screen's group card text in `Skins/brickbrawl/Names.lua`.
- **What changes:** the cash part is replaced by a glove written into `owned.gloves` in the same `mutate` as `groupRewarded`. The boost stays (the manager said "instead of the cash", nothing about the boost). Once per account, as today.
- **Checks that must change:** `studio/checks/Rewards.lua` (the grant rows: cash becomes glove), `ScreensRewards.lua` (the card's line), `ContractM5.lua` / `ContractM6.lua` if they pin the payload, `SaveV6.lua`'s record shape rows if they list the group fields.
- **Order:** it lands **with the glove system in M9, not before**: no glove skins exist yet, so there is nothing to grant. Until then the reward stays as built, and it stays **OFF on the Live server** (`ENABLED = { Studio = true, Live = false }`). The manager's optional todo "switch the group reward on Live" gets a note: wait for M9's glove, or players who claim the cash version first would have claimed the wrong reward. If the manager switches it on earlier anyway, a player who claimed the cash is also granted the glove at M9 (a TEAM CALL; reversible).
- **Policy:** unchanged: the docs neither allow nor forbid a group-join reward (`vault/roblox-docs/social-rewards-policy.md`, checked 2026-11-28, re-check by 2027-02-28).

## Specs needed first (none exists yet)
| Spec file to write | By | Covers | Before |
|---|---|---|---|
| `requirements/m9-quests-spec.md` | game-designer (opus) | The quest pool, the weekly chain, rewards on the economy sheet, what each counter reads | Quests code |
| `requirements/m9-cosmetics-spec.md` | game-designer (opus), art-director (opus) | All 15 gloves and 8 effects, how each is got, the group glove, which are passes' rewards (feeds M10), the Locker, what other players see, the Pets system's second kind of ownership | Locker and skins code |
| `requirements/m9-likes-spec.md` | game-designer (opus), qa-exploit-reviewer (opus) | The like rules, limits against alt accounts, the boards, how a visitor reaches another plot | Likes code |
| `requirements/m9-rush-spec.md` | game-designer (opus) | The five bosses, the timed run judged by the server only, the board, the week rollover, the paid-pets question | Rush code |
| `requirements/m9-contract.md` | tech-lead (opus) | Calls and payloads, the ordered stores | Any wave that builds both halves |

## Dependencies
- M8 done. Save version 7 already holds the empty M9 tables (`quests`, `owned`, `equipped`, `likes`, `rush`). If it did not, a version 7 task comes first through the `roblox-data` skill.
- R0's silent `stats` writers have counted since release, so quests and glove unlocks read real totals.
- Boss skins (#17) and boss-related gloves read M8's Book (captured pages). Order: quests, Locker and gloves (with the group glove), event skins, likes, the rush.
- Paid items need the manager's yes and a price before any dashboard change.

## Waves by week
| Week | Work | Roles (suggested model) |
|---|---|---|
| Week of 28 Dec | Specs and contract; art pass on the cosmetics | game-designer (opus), tech-lead (opus), art-director (opus), modeler-3d (opus) |
| Week of 4 Jan, Mon to Fri | Quests, the Locker, the first earned gloves and effects and the group glove, event skins | scripter (opus), gui-designer (sonnet), animator-vfx (opus), audio-specialist (sonnet), modeler-3d (opus) |
| Saturday 9 Jan | First drop: quests, the Locker, the earned cosmetics, the group glove, with its gate | orchestrator |
| Week of 11 Jan | Likes, the boards, the boss rush and its board | scripter (opus), builder (sonnet), gui-designer (sonnet), qa-exploit-reviewer (opus) |
| Saturday 16 Jan | Second drop: likes and the Boss Rush, card "BOSS RUSH: FIVE BOSSES, ONE CLOCK" | orchestrator |

## Event card
Title pattern "BOSS RUSH: FIVE BOSSES, ONE CLOCK". The teaser shows five black silhouettes in a row under a stopped clock reading "??:??". It hides which five, the board prizes and the gloves. Quests and likes need only an update announcement. A manager step.

## Gate (M9 is done when; checked for each drop)
1. The ordered stores exist, are named with `Config.Env`, and a board reads the right week; all writes are server-side.
2. Quests: three a day reset at midnight UTC, the weekly chain advances only by server-counted events, a missed day costs nothing, rewards come from the economy sheet.
3. The Locker: every item shows how to get it, in one line; equipped items show on other players; no item changes a number; paid ones are plain passes or products at a price the manager set, never a random box.
4. The group reward grants the glove (not cash) once per account in the same write as `groupRewarded`; a failed group check grants nothing; the changed check rows pass; it is still OFF on Live unless the manager switched it on.
5. Likes: given in the same server, both saves open, the limits hold against a second account, a like is never refused silently; the boards show the top ten.
6. The Boss Rush: five bosses fixed for the week, timed and judged by the server only, a leave or a failed save grants and records nothing; the best time is a write that cannot half-finish.
7. No remote added without validation; the security reads find no CRITICAL or HIGH; the five quality passes ran for each feature.
8. The orchestrator has looked at each screen at phone and desktop size; the place is saved; the game repo is committed. Fun, pace and sound are the manager's.

## Future notes, not in M9
- #14 tag-team fights: "maybe in a future update. not for now. but keep note." A note only.
- #18 "customize your layout": a future update after M9; the like boards come first.
- #20 the season pass: **M10**, `m10-plan.md`.
