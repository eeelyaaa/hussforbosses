# M8: "The Boss Book" (ships Saturday 2026-12-19)
Bag upgrades and the fusion machine ship the Saturday after (2026-12-26) if they are not ready on 19 December.

Planned by the producer on 2026-11-30 from `roadmap/roadmap.md` (sections 3 and 4). **None of M8 is specced to build level yet.** The roadmap is
the designer's paper plan; each feature below needs its own spec before it is built (section "Specs needed first"). Run it with
`/build huss-for-bosses until M8` once M7 is done and the manager has looked at what section "Waits on the manager" lists.

## The manager's words, per feature (verbatim, 2026-11-30)
| # | Feature | The manager said |
|---|---|---|
| 1 | Boss Book: all 36 (46 with Zone 7) as silhouettes until beaten, kept through rebirth, rewards per page and per zone | "boss book should definitely be a think. let's create icon for it and figcraft of the book itself drafted out so wee can add it" |
| 2 | Star bosses: after the first rebirth, a chance a win gives a starred boss with double income | "yes, let's do it." |
| 3 | Rebirth perks: pick one of three permanent perks each rebirth | "good idea. yes let's add it." |
| 5 | Bag upgrades you can see: the bag changes look and gains a combo at power milestones | "yes lets add this" |
| 4 | Boss fusion: three of the same boss into a bigger, stronger one | "heck yea, I love this idea. maybe there should be a fusion machine? and players carry their bosses in there" |
| 21 | Look only: two example bases off to the side (two storeys tall; extra spots), bosses on them | "I think I would like to see this built out before implemented. so maybe you can build an example of what one would look like two stories tall, and another example with extra spots. and put some bosses on them so it looks full. build it off to the side so I can see what it looks like and give feedback" |

Also from the manager: "I think lowkey we should add as much of this as we can right now."

## Waits on the manager's look (nothing in this milestone builds past these)
| Item | State | Needed |
|---|---|---|
| The Boss Book draft | A gui-designer is drafting it now: `requirements/boss-book/` (`boss-book.figcraft`, PNGs, `README.md`, three questions in `06-notes.png`) | The manager looks, answers the three questions, approves or changes. The Book icon is generated after that (Higgsfield credits: see below). The build of the Book starts after the approval |
| The example bases (#21) | A builder is building `Workspace.BaseExamples` now (`verification/m6-base-examples.md`) | The manager looks and answers. A two-storey plot or extra spots is **not a feature** until then; remove `BaseExamples` before publishing |
| Higgsfield credits | All 10.24 credits are planned for release art | A top-up for the Book icon and the M7 teaser image; the manager's call (cost stated first, balance reported after) |

## What M8 builds
| Order | # | Piece | Size (designer's paper, with checks) | Notes |
|---|---|---|---|---|
| 0 | 21 | Two example bases, look only | builder 0.5 day | Built before M8; the manager's feedback decides whether a feature follows. Not saved, not shipped |
| 1 | 1 | The Boss Book: a silhouette until beaten, kept through rebirth, a reward per page and a bigger one per zone, a specials page | art-director + gui-designer 2; scripter (opus) 1; checks 0.5 | Save field `book` (R0 starts the silent `seen` writer on day one). 46 zone creatures with Zone 7, plus specials. The icon and FigCraft draft come first |
| 2 | 2 | Star bosses: a chance on a win after the first rebirth for a starred boss with double income | scripter 1; animator-vfx + art-director 1; checks 0.5 | `variant = "star"`. Chance 2% + 1% per rebirth, at most 10% (the designer's proposal). Not gold, not champion teal. Odds on the rebirth screen |
| 3 | 3 | Rebirth perks: one of three permanent perks each rebirth | game-designer 0.5 (the perk table and a paper run); scripter 1.5; gui-designer 1.5; checks 0.5 | Save field `perks`. Players who already rebirthed get their picks on first join. Every perk is a new multiplier or option: through the economy sheet first |
| 4 | 5 | Bag upgrades: the bag changes look and gains a combo at power milestones | game-designer 0.5; modeler-3d 1; scripter (opus, with a security read) 1.5; animator-vfx + audio 1; checks 1 | Save field `powerBest`. The combo changes the server's punch judging: the highest-risk code after fusion |
| 5 | 4 | The fusion machine: carry three of the same boss into a machine; get a bigger, stronger one | game-designer 0.5; builder + modeler-3d 1; scripter (opus) 2.5; animator-vfx + audio 1; gui-designer 1; qa-exploit-reviewer (opus) 0.5; checks 1 | Destroys two bosses: a clear confirm and one write that cannot half-finish. Boss entry gains `fused`. The sheeted machine is built into the first drop as the teaser |

## Specs needed first (none exists yet)
| Spec file to write | By | Covers | Before |
|---|---|---|---|
| `requirements/m8-book-spec.md` | game-designer (opus), from the approved Book draft | Pages, page and zone rewards (numbers on the economy sheet), the specials page, claim rules, what a rebirth keeps, Zone 7's ten entries | Any Book code |
| `requirements/m8-star-and-perks-spec.md` | game-designer (opus) | Star odds and display, the perk table, the picks owed rule, the paper run | Stars and perks code |
| `requirements/m8-bag-upgrades-spec.md` | game-designer (opus) with the tech-lead's read of the burst report | Milestones, the bag looks, the combo rule, how the server judges it | Bag code |
| `requirements/m8-fusion-spec.md` | game-designer (opus) with the tech-lead (opus) | The machine in the hub, the carry-in, the three-to-one write, bought and special rules, the confirm | Fusion code |
| `requirements/m8-contract.md` | tech-lead (opus) | Calls and payloads between server and screens | Any wave that builds both halves |

## Dependencies
- M7 done (R0's save version 6 live; Zone 7 in place if the Book is to hold its ten entries; M7 part two can land before or with M8's first drop).
- Save: **version 7** (roadmap section 4): `book` filled in by the Book, `perks`, boss-entry `variant = star` and `fused`, and the empty tables M9 needs (`quests`, `owned`, `equipped`, `likes`, `rush`), since an empty default costs nothing. The data-engineer does it as the first M8 task, through the `roblox-data` skill, with its own check.
- Order inside the milestone: Book, Stars, Perks first (the 19 December drop). Bag upgrades and fusion follow and can ship on 26 December.

## Waves by week
| Week | Work | Roles (suggested model) |
|---|---|---|
| Week of 7 Dec (while M7 part two finishes) | The manager's looks (Book draft, example bases). The specs above. The Book icon (after the manager's yes and the credits). Save v7 | game-designer (opus), art-director (opus), data-engineer (opus), tech-lead (opus) |
| Week of 14 Dec, Mon to Wed | Book screen and server, Stars, Perks | scripter (opus), gui-designer (sonnet), animator-vfx (opus), audio-specialist (sonnet) |
| Week of 14 Dec, Thu to Fri | Checks, a security read, performance, the orchestrator's looks, the gate, save, commit | qa-exploit-reviewer (opus), performance-optimizer (opus), orchestrator |
| Week of 14 to 19 Dec, in parallel where files allow | Bag upgrades and fusion: models, the machine's world build, server | modeler-3d (opus), builder (sonnet), scripter (opus) |
| Saturday 26 Dec, if not ready on the 19th | Bag upgrades and fusion ship, with the follow-on card "THE FUSION MACHINE" | the same |

## Event card
Title pattern "THE BOSS BOOK + STAR BOSSES". The teaser shows the real book closed, with black cut-outs flying out of it and one outlined star. It hides
how many pages, the page rewards, what Stars pay and the machine. Submit it seven days ahead so it can be put forward for Roblox's featuring
(`vault/roblox-docs/experience-events-and-update-announcements.md`). A manager step.

## Gate (M8 is done when)
1. Save version 7 loads v6 records; the new keys are protected and kept through rebirth; its own check passes.
2. Every creature is a silhouette until beaten and shows by the server's record (`book.seen`); the Book survives rebirth; each page and zone reward is claimed once, by the server.
3. Star bosses: the chance is server-rolled, shown on the rebirth screen, never above 10%, never before the first rebirth; a starred boss earns double and keeps its mark through carry, place, sell and rebirth.
4. Perks: one pick per rebirth, owed picks offered on the next join, each perk applied by the server and kept through rebirth; the economy paper run is written.
5. The Book screen matches the approved FigCraft draft side by side at phone and desktop size.
6. (Drop two) Bag upgrades: the combo is judged by the server only; the security read finds no CRITICAL or HIGH. Fusion: three of the same boss go in, one comes out, in one write that cannot half-finish; a confirm shows first; bought and special rules hold.
7. No remote added without validation; the five quality passes ran for each feature; hub and plot triangles against the M6 numbers.
8. The orchestrator has looked at each screen and the machine; the place is saved; the game repo is committed. Fun, pace and sound are the manager's.

## Future notes, not in M8
- #18 "customize your layout": the manager: "yea like I said in the answer 13 ... as you enter the editor (only shows up when standing inside your own land) it brings camera above the plot and you can see all changes as you scroll through the options... etc." and, in #13, "allow people to purchase changes to their plots. like different holders, bags, designs, etc." A future update after M9.
- #21's feature (a second floor or extra spots): only after the manager's feedback on the example bases.
- #20 the season pass: `roadmap/season-pass-brainstorm.md`; no build until the manager approves.
