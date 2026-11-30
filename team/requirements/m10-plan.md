# M10: "Season 1" (the season pass, shape B: the Stamp Card with a gold row and a season creature)

**Update 2 (regrouped 2026-11-30; the manager: "m10 should be second update along with anything else we find along the way").** M10 is the first build milestone of **Update 2**. Update 2 also carries a running list of what we find along the way, started in `roadmap/roadmap.md`, section 1a. M10 needs Update 1 (M9's Locker and gloves) built first and four weeks of real numbers (see below), so its date moves with Update 1. Built behind the `SEASON` flag (`m7-plan.md`, W0-FLAGS).

Planned by the producer on 2026-11-30 from `roadmap/season-pass-brainstorm.md` and the manager's second and third rounds of answers (`roadmap/manager-picks-2026-11-30.md`). **Not specced to build level.** Target: spec in the week of 18 January 2027, ships **Saturday 2027-02-06** (four weeks after M9's first drop, so real numbers exist). Run it with `/build huss-for-bosses until M10` once M9 is done.

## The manager's words (verbatim, 2026-11-30)
- #20, first round: "ooooo. yea we should brainstorm it, run it by me, and if I approve you build it."
- Second round: "for season pass. lets do what you recommend and try shape b. maybe we have a few paid options along the way. yes season final rewards never come back unless we have a sale in shop. yea season creature is fine."
- On gloves: "glove skins all sound good to me! we can give them in passes too in free pass maybe the very first one should be a free glove. like the shape b let's have a free glove? idk."
- Third round, on prices: "use the suggested range for everything. it's kids, they don't want to spend crazy amounts of robux, but I don't want it to feel 'free' if you know what I mean."

## Shape B, as the brainstorm defines it (the shape the manager approved)
From `season-pass-brainstorm.md`, column "B. Stamp Card, a free pass per event": length "As long as each event (8 to 9 days)"; tiers "5"; free track "All of it. Five stamps, five rewards. The giant's five wins is already this shape"; paid track "None at first. Later, if wanted, a 'gold row': one cosmetic per stamp"; progress "One stamp per Boss Hour win or per event task"; catch-up "Not needed: short and free"; price "Free. A later gold row at R$99 to R$149"; team cost "About half a day on top of the event itself"; paid item kind "Expression". The brainstorm's rules for any shape: every tier's contents shown before buying; nothing random; missions never need Robux; everyone is enrolled in the free track; the end date is the real end; the pass is a game pass or product with Roblox's own price prompt.

**The orchestrator's reading, to confirm in the spec:** "a few paid options along the way" = the gold row (one cosmetic per stamp, up to five). "Season final reward" and "season creature" = the fifth stamp's reward, a new creature. Default: the creature is on the **free** track's last stamp (earned, not sold), so the earner is never behind a paywall; the gold row carries looks only.

## Where it goes, and why
**Shape B does not need quests.** Its progress is event wins and event tasks, and the free core (cash, boosts, the giant's five wins) already exists. So the bare stamp card could run earlier. What the manager asked for cannot: a free glove at the first stamp, gloves and effects in the gold row, and boss skins need **M9's Locker and glove system**; the season creature rides the existing special pipeline. So it is **M10, after M9**, not inside it. The designer's timing advice (four weeks of numbers before building) also lands at 6 February. Cost: the brainstorm's "half a day" covered only the free card; a season screen, a gold-row pass, a creature and five cosmetic slots are new work (shape A was four working days: use that as the paper guess until the designer sizes it).

## What M10 builds
| Piece | Detail | Owner (suggested model) |
|---|---|---|
| The Stamp Card | 5 stamps per event; one stamp per Boss Hour win or event task (the designer lists the tasks for Season 1's event); a screen with stamps, rewards, the real end date and a claim; default home: a tab on the Rewards screen (the HUD has no tile left) | game-designer (opus), gui-designer (sonnet), scripter (opus) |
| Free track | Stamp 1: **a free glove** (the manager's wish). Stamps 2 to 4: cash in minutes of income, a 15-minute boost, a punch effect. Stamp 5: the season creature. Everyone is enrolled | game-designer |
| The gold row | One cosmetic per stamp (a glove, an effect or a boss skin from M9's list), all shown before buying, bought once as one pass or product | art-director, modeler-3d, scripter |
| The season creature | One new creature, earns under Champ Roo's rules (a special: kept through rebirth, the level cap, the price rule), under the specials' cap, shown on a plinth in the hub's yard; sits in the Book's specials row | art-director (opus), modeler-3d (opus), scripter (opus) |
| Never returns, unless a shop sale | After the season, its final reward and exclusive cosmetics are not earnable. They may come back **only in a stated shop sale** (a past-season sale at a fixed price, real dates, nothing random). The first sale is not part of Season 1 | game-designer, live-ops |
| The Event card | Title pattern after the event; teaser hides the creature and the gold row. A manager step | art-director, live-ops |

## Specs needed first (none exists yet)
| Spec file | By | Covers | Before |
|---|---|---|---|
| `requirements/m10-season-spec.md` | game-designer (opus) | Season 1's event and its five tasks, the five rewards, which items are season-only (default: the creature, the free glove and the gold row's cosmetics; cash and boosts repeat), the gold row's five items, catch-up (none, as B), what a player sees after the end, the sale rule and wording, the economy paper run, which of the manager's words each row serves | Any M10 code |
| `requirements/m10-contract.md` | tech-lead (opus) | Calls and payloads; pass or product per season; how the gold row's ownership is recorded and checked on join | Any wave that builds both halves |
| `requirements/m10-policy-check.md` | live-ops (sonnet) | The policy table below re-read against the live pages (the digests' re-check dates fall before this ships) | Any dashboard change |

## Dependencies
- M9 done (the Locker, `owned` and `equipped`, the gloves and effects, the Pets system's second ownership if a pet is in the gold row).
- M7's Boss Hours and event windows exist (stamps read them); M8's Book (a specials row).
- Save: **version 8** (or the next free one): `season = { id, stamps, claimed, gold }`, the shape is the data-engineer's. Cosmetics go in `owned`, the creature in `specials`. The gold row's ownership (a pass owned, or a product receipt recorded) is read on join.
- Dashboard changes (a gold-row pass per season, the sale items) need the manager's yes and are made at the approved figure (see the price table in `manager-todo.md`).

## Roblox policy checks for the paid track and the paid options
| Check | Source | State |
|---|---|---|
| Fixed contents shown before purchase; nothing random anywhere in it (a random reward bought with Robux is a paid random item: odds, 100% total, restricted players) | `vault/roblox-docs/paid-random-items-policy.md` (docs, checked 2026-11-25; re-check by 2027-02-25) | Met by design; a gate row |
| Honest dates: the stated end is real in every time zone (end at 12:00 UTC the next day, as the digest's example); no countdown that is inaccurate or restarts for the same item; no "last chance" or "buy before it's gone" wording; calm wording for minors ("View Item", "See Price") | `vault/roblox-docs/monetization-presenting-offers.md` (docs, checked 2026-11-19; **re-check by 2027-02-19: due before this ships**) | Re-read in `m10-policy-check.md` |
| A returning item in a sale must be a genuine discount (an item permanently "on sale" is a false one), must not be labelled "last chance", and the text must not claim "never again" if it can return | same page | Wording rule in the spec; "this season's reward" |
| An earner (the creature) must sit under the specials' cap and income rule; free earned, so no pay-for-power | brainstorm risk table; the game's fairness line | Spec row and gate |
| Ending a pass: Item For Sale off, owners keep it | Own game: `verification/m6-dashboard.md` (the five steal items were taken off sale on 2026-11-30) | Own-game evidence for the dashboard step only |
| Pass vs developer product for something bought once per season | `vault/patterns/pass-for-permanent-product-for-repeatable.md` (docs) | A per-season pass is the default; the tech-lead decides in the contract |
| Trading of paid items | `IsPaidItemTradingAllowed` (paid-random-items digest) | The game has no trading or gifting; confirm none is added for cosmetics |
| Whether Roblox places limits on timed passes, regional or managed pricing for a season pass, refunds or moderation actions on dated content, rules for spending by younger players | **UNVERIFIED**: in no digest | `m10-policy-check.md` reads the pages; the manager is told what is found |

## Gate (M10 is done when)
1. Save version 8 loads v7 records; its own check passes; the stamps, the claims and the gold-row flag survive rejoin and rebirth.
2. Stamps are counted by the server only; a claim is granted once; a leave or a failed save grants nothing; everyone is enrolled; the free glove is stamp 1.
3. Every reward is shown before buying; nothing random; the gold row is one price for five known items; the creature is on the free track (or the spec says otherwise with the manager's yes) and earns under the specials' rules.
4. The end date is real in every time zone; no inaccurate countdown; the wording passes `m10-policy-check.md`; after the end the exclusive items cannot be earned, and a sale (if one is run) is stated with real dates.
5. No remote added without validation; the security read finds no CRITICAL or HIGH; the five quality passes ran.
6. The orchestrator has looked at the screen at phone and desktop size; the place is saved; the repo committed. Fun and pace are the manager's. Every price comes from the table in `manager-todo.md`.

## Future notes
Shape A (four weeks, ten tiers, a paid track) stays a later decision with numbers. Shape C is not planned.
