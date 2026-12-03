# M8: "The Boss Book" (ships Saturday 2026-12-19), and M8b: "The Bigger Base" (the expanded base, target Saturday 2027-01-02)
Bag upgrades and the fusion machine ship the Saturday after (2026-12-26) if they are not ready on 19 December. M8b is its own drop after them.

**Update 1 (regrouped 2026-11-30).** M8 and M8b are build milestones of **Update 1**, with M7, M9 and the Huss Boxing Ring (`roadmap/roadmap.md`, section 1a). The Saturdays above are each milestone's own pacing; Update 1 goes live in parts, each feature when its flag is switched on; the Book is an event, most other M8 features are quiet QOL releases ("not everything needs to be an event"; `roadmap/roadmap.md`, 1b). Everything is built behind its feature flag (`m7-plan.md`, W0-FLAGS): off for players on Live until its release. The save fields M8 adds may exist while the flags are off.

Planned by the producer on 2026-11-30 from `roadmap/roadmap.md` (sections 3 and 4); **updated the same day with the manager's second round of answers**
(`roadmap/manager-picks-2026-11-30.md`, last section). **None of M8 is specced to build level yet.** Each feature needs its own spec first (section
"Specs needed first"). Run it with `/build huss-for-bosses until M8` once M7 is done; M8b with `/build huss-for-bosses until M8b`.


## M8 starts with a planning session (the manager, 2026-12-02)
The manager's words: "make a note in m8 that more rare bosses should appear larger on the platforms in the base, and also, they should
look cooler. I think we should adjust each model a bit based on its rarity. maybe it shines or something a bit or has different color
outlines or something. idk. we cna think about that in m8. we should start m8 with a planning session with this and any other
outstanding questions/mockups before building m8."

- **No M8 build task starts before this session.** It is the manager and the main session, with mockups, before the producer plans M8.
- **Agenda item 1, rarity on base platforms (BASE-RARITY-2):** rarer bosses stand larger on their pads, and each model is adjusted a
  little by rarity so it looks cooler (the manager's ideas, not decided: a shine, a different colour outline). Bring mockups of the
  options per rarity on a real pad, with the size steps, to the session. This extends `m7-base-rarity.md` (flag `BASE_RARITY`, whose
  treatment pick is still open in `manager-todo.md`); decide there whether the two become one feature.
- **Agenda item 3 (look-ahead, the manager 2026-12-02):** cosmetics for sale with M9: custom pads and punching bags beside the gloves (`m9-plan.md`, top), so M8's bag upgrades and rarity pads are designed to sit with them.
- **Look-ahead (the manager, 2026-12-02 night):** a waving glove shopkeeper in the middle of the hub sells the gloves; gloves are M9, so the note is at the top of `m9-plan.md`. If the M8b bigger base moves the hub's middle, leave him a spot.
- **Agenda item 2:** every outstanding question and mockup at that time: the open rows of `manager-todo.md` (bag 7 look, base rarity
  treatment, Q-M7-GD-1, Q-M7-CT-1, sound picks, carry-stack points) and the M8 / M8b questions in this plan.


## The manager's M8 approvals, 2026-12-02 (after the boards in `m8-look/`): NOTES ONLY
"remember, just take note of all my answers and stuff, we don't build until i say so to build m8. right now just doing some approvals from my end."
**Nothing of M8 is built until the manager says "build M8".**

### World looks (`m8-look/README.md` questions 1-7), the manager's words
1. Size: "yea do recommended for size" -> ladder 1 (4 / 5.3 / 6.5 / 7.5 / 8.3 / 9 studs, the 9.5-stud width rule).
2. "cooler: let's do the recommended glowing tier pad, and also the tier outline. and top tier show too. for stars, do a star crown".
   OPEN for the planning session (said once to the manager): a Highlight outline cannot be on every placed boss (255 per client, 20 already
   budgeted for the black outline); which bosses get the tier outline (own plot only? top tiers? nearest N?) is the manager's pick.
3. "i think it's okay to include this in m8 - let's not add more than we need to since we're already doing regression. I will want to
   release m7 event tomorrow night or friday morning." -> all of rarity-on-pads is M8; nothing more is added to M7. M7 event: Thu 3 Dec night or Fri 4 Dec morning.
4. "yea they should change in zone too" -> bosses in the zones and carried bosses also show the rarity changes, not only base spots.
5. Star boss: "A" (the star crown).
6. Fusion machine: "B - with a cool animation of it dropping and landing on the ground." (The Fusion Ring; the fused boss drops in and lands.)
   NOTE (said once): the board flagged that B is a second ring in the hub beside the planned Huss Boxing Ring; the manager chose B.
7. Bag upgrades: "examples look good".

### Boss Book v2, the manager's words
- "remember icons on left side should be centered vertically on desktop. but layout with all icons looks good"
- "on phone, make sure the book looks centered on screen" (their screenshot: frame 02 at 640x300, the Book sits right of centre).
- "overall, yes all the designs look good! make sure whatever user has captured before already appears in book." -> on the Book's first
  load, every creature the player already has placed (and, for the spec to settle, has placed before: the save has no history of past
  placements, so the data-engineer says what can be backfilled) is captured at once.

### Screens (`m8-look/screens/README.md` questions 1-8), the manager's words
1. "I'd prefer multiple rows instead of sideways scrolling. scrolling vertically." (Zone 7 page, and any page with more than one row.)
2. "forever is fine"
3. "have them hold to choose. like" (sentence unfinished: hold-to-pick on the perk cards; the join behaviour, strip or straight to the pick screen, is still open).
4. "yea lets do new star mark"
5. "user needs to pick up and carry" (the fused boss is carried home; whether bought, Star or fused bosses can go in is still open).
6. "lets do by perfect bursts" (bag milestones).
7. "we should say bigger base requires rebirth 1 and a lot of cash. or the robux price. my wife has 2.5B cash it wasn't too hard for her to get. so cash should be a little harder to achieve." -> the sign says both routes; the cash price goes ABOVE $2.5B (the game-designer sizes it).
8. "yes" (Robux route open at once, before rebirth 1).

### New from the manager: fused models
"btw, for fused bosses, I want to create a new model for each of the existing ones. we should create fused designs. like something unique
about each of them. I guess for new models going forward we will also need to take this into account. along with all the animations."
-> every existing creature (36, plus Zone 7's and the specials the spec allows in) gets its own FUSED model with something unique, with its
moves; every new creature from now on is designed with a fused version. A large modelling task: size it in the fusion spec (modeler-3d,
animator-vfx) and bring fused design boards to the planning session before any is built.

## The manager's words, per feature (verbatim, 2026-11-30)
| # | Feature | The manager said |
|---|---|---|
| 1 | Boss Book | First round: "boss book should definitely be a think. let's create icon for it and figcraft of the book itself drafted out so wee can add it". Second round, after the draft: "boss book mockups look good! bosses should only be added into it when placed inside the base. "captured"" |
| 1a | The Book's three questions (answered by number) | "1. yea move it" (SETTINGS to the corner gear, BOOK takes a HUD tile). "2. yea - we can give both of those." (a finished zone gives the spin tickets AND a permanent bonus). "3. book should grow as we add creatures." |
| 2 | Star bosses | "yes, let's do it." |
| 3 | Rebirth perks | "good idea. yes let's add it." |
| 5 | Bag upgrades | "yes lets add this" |
| 4 | Boss fusion | "heck yea, I love this idea. maybe there should be a fusion machine? and players carry their bosses in there" |
| 21 | Bigger base | First round: "I think I would like to see this built out before implemented. so maybe you can build an example of what one would look like two stories tall, and another example with extra spots. and put some bosses on them so it looks full." Second round: "for layout - I like the expanded one. seems like we will have to expand the lobby, but ti should be fine. expanded base should be bought by large sum of cash. like very large requiring at least 1--2 rebirths. it's locked until rebirth 1. and then can be bought with cash. OR WITH ROBUX immediately in shop." |

Also from the manager: "I think lowkey we should add as much of this as we can right now."

## What changed on 2026-11-30 (second round)
| Item | Before | Now |
|---|---|---|
| Book: when a creature enters | When beaten ("found") | When first **placed in the player's own base**: "captured". Silhouettes until captured. Beaten but never placed stays a silhouette |
| Book: HUD | Draft question | BOOK takes a HUD tile (top of the right column); SETTINGS becomes the small gear in the top-right corner |
| Book: zone reward | Spin tickets, question whether to add a permanent bonus | **Both**: the spin tickets and a permanent bonus that survives rebirth (the draft's example: +5% income for that zone; the number is the game-designer's to confirm) |
| Book: size | 36, Zone 7 as a question | **One Book that grows**: 36 now, 46 with Zone 7, more with later creatures. The Book reads its creature list from the skin and config, never a fixed 36 |
| #21 two example bases | Look only | **Example B ("More spots": 27 spots, terraced, 126 deep) is chosen and becomes a real feature: M8b.** The two-floor example (A) is not chosen; its script stays for reference |
| #20 season pass | Waits for approval | Approved, as shape B: it is **M10** (`m10-plan.md`) |

## Waits on the manager
| Item | State | Needed |
|---|---|---|
| The Boss Book draft | **Approved as drafted** (`requirements/boss-book/README.md`, "Approved 2026-11-30"). Its frames say "found" and "beaten": the gui-designer updates the wording to "captured" and frame 05 (the NEW ENTRY moment now fires when the creature is placed) before the build, and adds a Zone 7 page with ten cells | Nothing. The Book icon is generated now (Higgsfield credits: below) |
| The example bases (#21) | Looked at; B chosen | Remove `BaseExamples` before publishing (`studio/RemoveBaseExamples.lua` stays in `manager-todo.md`). Script `studio/BuildBaseExamples.lua` is kept for reference |
| Higgsfield credits | All 10.24 credits are planned for release art | A top-up for the Book icon and the M7 teaser image; the manager's call (cost stated first, balance reported after) |
| The expanded base's prices | New | The Robux price (default R$599), see "Questions" in `manager-todo.md` |

## What M8 builds
| Order | # | Piece | Size (designer's paper, with checks) | Notes |
|---|---|---|---|---|
| 1 | 1 | **The Boss Book**: a silhouette until **captured** (first placed in the player's base), kept through rebirth, a reward per page, and per zone **both** spin tickets and a permanent bonus that survives rebirth; a specials page; the BOOK HUD tile and the corner gear | art-director + gui-designer 2; scripter (opus) 1.5; game-designer 0.5 (the zone bonus number and the economy sheet); checks 0.5 | Save field `book`: R0's silent writer already records captures on the place path from day one (the data-engineer has been told). The creature list comes from the skin and config: **no 36 in code or in a screen**; Zone 7's page has ten cells; the "n / N" count is derived. Icon and FigCraft draft exist |
| 2 | 2 | Star bosses | scripter 1; animator-vfx + art-director 1; checks 0.5 | `variant = "star"`. Chance 2% + 1% per rebirth, at most 10% (the designer's proposal). Odds on the rebirth screen |
| 3 | 3 | Rebirth perks | game-designer 0.5; scripter 1.5; gui-designer 1.5; checks 0.5 | Save field `perks`. Owed picks on first join. Through the economy sheet first |
| 4 | 5 | Bag upgrades | game-designer 0.5; modeler-3d 1; scripter (opus, security read) 1.5; animator-vfx + audio 1; checks 1 | Save field `powerBest`. Changes the server's punch judging |
| 5 | 4 | The fusion machine | game-designer 0.5; builder + modeler-3d 1; scripter (opus) 2.5; animator-vfx + audio 1; gui-designer 1; qa-exploit-reviewer (opus) 0.5; checks 1 | One write that cannot half-finish. **Its site in the hub is chosen with the tech-lead's M8b keep-out list** (below), so the re-layout never moves it |

### The Book's captured rule: what the spec must say (game-designer, `m8-book-spec.md`)
- Captured = the first placement in the player's **own** base. Selling a placed boss later does not un-capture. A boss in the crate or on the head is not captured yet. A boss that fusion makes counts when it is placed.
- Full base: a player with every spot full cannot place, so cannot capture. The spec says what the player sees (the existing "spots full" sign and the crate flow stay; nothing new is added) and does not change spot rules.
- The entry shows the win count and the first-captured date. Wins before capture still count in the stats.
- The zone's permanent bonus: an income bonus per finished zone that survives rebirth. Draft example +5% for that zone only. Additive or multiplied, the cap with six or seven zones, and whether it touches Champ Roo's rule: the designer sizes it on the economy sheet and the manager's yes is not needed unless it changes the pace. Seven zones at +5% each is a large permanent number: the paper run decides.
- The book-complete reward and a growing Book: the draft claimed it once at 36. With 46 the designer chooses between a reward per "edition" (36, then 46) or the zone rewards alone. Default: the zone rewards carry the growth; the book-complete reward is claimed once per edition.
- Specials (Champ Roo, the Giant, the weekly special, season creatures) sit in their own row, not counted, same captured rule.

## Specs needed first (none exists yet)
| Spec file to write | By | Covers | Before |
|---|---|---|---|
| `requirements/m8-book-spec.md` | game-designer (opus), from the approved Book draft | Pages, page and zone rewards and the permanent bonus (numbers on the economy sheet), the captured rule above, the specials page, claim rules, what a rebirth keeps, Zone 7's ten entries, the growth rule | Any Book code |
| `requirements/m8-star-and-perks-spec.md` | game-designer (opus) | Star odds and display, the perk table, the picks owed rule, the paper run | Stars and perks code |
| `requirements/m8-bag-upgrades-spec.md` | game-designer (opus) with the tech-lead's read of the burst report | Milestones, the bag looks, the combo rule, how the server judges it | Bag code |
| `requirements/m8-fusion-spec.md` | game-designer (opus) with the tech-lead (opus) | The machine in the hub, the carry-in, the three-to-one write, bought and special rules, the confirm | Fusion code |
| `requirements/m8b-hub-spec.md` | tech-lead (opus) with the builder | **The hub re-layout and the plot frame change (M8b); paper only. Written in the week of 14 December so the fusion machine, the like boards and the rush gate are placed on a layout that will not move** | The fusion machine's world build; all of M8b |
| `requirements/m8-contract.md` | tech-lead (opus) | Calls and payloads between server and screens | Any wave that builds both halves |

## Dependencies
- M7 done (R0's save version 6 live; Zone 7 in place if the Book is to hold its ten entries; M7 part two can land before or with M8's first drop).
- Save: **version 7** (roadmap section 4): `book` (captured), `perks`, boss-entry `variant = star` and `fused`, the empty M9 tables, and **a reserved `baseExpanded` flag (default false)** so M8b needs no second step; the data-engineer decides whether to reserve it here or take a version 8 with M8b (rule: no code that can place a boss on spot 18 ships before the world has it). Through the `roblox-data` skill, own check.
- Order inside the milestone: Book, Stars, Perks first (19 December). Bag upgrades and fusion follow (26 December). M8b after them.

## Waves by week
| Week | Work | Roles (suggested model) |
|---|---|---|
| Week of 7 Dec | The Book draft wording update, the icon, the specs, save v7 | game-designer (opus), art-director (opus), gui-designer (sonnet), data-engineer (opus), tech-lead (opus) |
| Week of 14 Dec, Mon to Wed | Book screen and server, Stars, Perks. **The M8b hub spec (paper only)** | scripter (opus), gui-designer (sonnet), animator-vfx (opus), audio-specialist (sonnet), tech-lead (opus) |
| Week of 14 Dec, Thu to Fri | Checks, a security read, performance, the orchestrator's looks, the gate, save, commit | qa-exploit-reviewer (opus), performance-optimizer (opus), orchestrator |
| Week of 14 to 19 Dec, in parallel | Bag upgrades and fusion: models, the machine's world build (on the keep-out list), server | modeler-3d (opus), builder (sonnet), scripter (opus) |
| Saturday 26 Dec, if not ready on the 19th | Bag upgrades and fusion ship, card "THE FUSION MACHINE" | the same |
| Week of 21 to 31 Dec | M8b build (below) | see M8b |
| Saturday 2 Jan 2027 | M8b ships if its gate passes | orchestrator |

## Event card
Title pattern "THE BOSS BOOK + STAR BOSSES". The teaser shows the real book closed, with black cut-outs flying out of it and one outlined star. It hides how many pages, the page rewards, what Stars pay and the machine. Submit it seven days ahead (`vault/roblox-docs/experience-events-and-update-announcements.md`). A manager step. M8b needs an update announcement, not a card: "your base can grow".

## Gate (M8 is done when)
1. Save version 7 loads v6 records; the new keys are protected and kept through rebirth; its own check passes.
2. Every creature is a silhouette until **captured** (first placed in the player's own base) and shows by the server's record; beaten-but-never-placed stays a silhouette; selling later does not un-capture; the Book survives rebirth; each page and zone reward (spin tickets and the permanent bonus) is claimed once, by the server; the zone bonus survives rebirth.
3. The Book reads its creature list from the skin and config: a check adds a fake creature to a test list and the Book shows n / N+1 with no code change; no literal 36 or 46 in `src/` outside Config.
4. Star bosses: server-rolled, shown on the rebirth screen, never above 10%, never before the first rebirth; double income; the mark survives carry, place, sell and rebirth.
5. Perks: one pick per rebirth, owed picks on the next join, applied by the server, kept through rebirth; the economy paper run is written.
6. The Book screen matches the approved FigCraft draft (wording updated to "captured") at phone and desktop size; the BOOK tile and the corner gear clear Roblox's top bar and the HUD columns at 874x402 and 640x300.
7. (Drop two) Bag upgrades: the combo is judged by the server only; the security read finds no CRITICAL or HIGH. Fusion: three go in, one comes out, one write; a confirm first.
8. No remote added without validation; the five quality passes ran for each feature; hub and plot triangles against the M6 numbers.
9. The orchestrator has looked at each screen and the machine; the place is saved; the game repo is committed. Fun, pace and sound are the manager's.

---

# M8b: "The Bigger Base" (example B made real)

**Why its own milestone, after the Book, and not a wave inside M8.** M8 is already nine to eleven days and ends with the fusion machine in the hub. The hub change is the riskiest piece in the roadmap: it is a world re-layout, the hub is already over its triangle line (81-88k against 70k, `handoff-m6.md` section 4), and every reader of the plot's size has to change at once. If it goes wrong it must not hold the Book back, and it needs its own gate and its own publish so a rollback is clean. It also must not happen before release (the hub is released as built in M6).

## What the manager decided (verbatim above)
Example B, 27 spots (17 + 10), terraced, 126 deep (`verification/m6-base-examples.md`). Locked until rebirth 1. Then bought with a very large sum of cash, sized so it takes at least one to two rebirths to afford. Or bought with Robux at once in the shop (a new paid item). The lobby grows to fit.

## What M8b builds
| Piece | Owner (suggested model) | Notes |
|---|---|---|
| The hub spec (`m8b-hub-spec.md`) | tech-lead (opus) with the builder | See "The hub, the proposal" below. Paper only. Names every file and check that reads the plot's size, the new budgets, the keep-out list |
| The unlock and the price | game-designer (opus) | The cash price on the economy sheet: at least 1 to 2 rebirths of income to afford; what rebirth keeps (default: the expansion is kept, since otherwise buying it with a very large sum is pointless); the rule "locked until rebirth 1" for the cash route; the **Robux route is open at once** (the manager's word "immediately": default reading, see `manager-todo.md`); the sign and the prompt wording; fairness (a paid shortcut to a bigger base is the same kind as Extra Spots, R$249) |
| Save | data-engineer (opus) | `baseExpanded` (reserved in v7, or v8); spots 18 to 27 accepted by the validator and used only when the flag is true; boss entries on spots 18 to 27 survive rebirth as spots 1 to 17 do |
| Server | scripter (opus) | `Config.Base` (`MAX_SPOTS` by flag, `PLOT_D`), `Systems/Base` (spot checks), `Systems/Carry` (the plot frame and the base margin), `Systems/Rebirth`, `Data/Session` (plot assignment), `BoughtMark`, the shop: a new game pass for the Robux route (a dashboard change the pack never approved: the manager's yes and price) and a server cash purchase; one write that sets the flag, never twice |
| World | builder (sonnet, exact values from the spec) | `BuildHub.lua`, `BuildPlots.lua`, the skyline behind the hub (`BuildSkyline.lua`), `SetStreamingModes.lua`, `ApplyShadows.lua`; rebuilt in the frozen order; the coordinate sweep and the z-fight scan |
| Client | gui-designer (sonnet) + scripter | A sign and prompt at the plot's back edge (what it costs, both routes, what it adds), a Shop card, the "locked until rebirth 1" state, placing on spots 18 to 27 (`Controllers/Base`, `Controllers/Pets` plot pets) |
| Feel and look | animator-vfx, audio-specialist, art-director | The reveal when the fence opens (terraces appear), a sound, the look beside example B |
| Checks | qa-exploit-reviewer (opus), performance-optimizer (opus) | Purchase paths (cash and Robux: no double grant, a failed save grants nothing, a Robux purchase made on the web page is granted on join), the flag, perf at **216 placed bosses** (8 plots x 27), a phone-size look |

## The hub, the proposal (the tech-lead confirms or replaces it)
Facts from `pack/base-layout/base-layout.md`: the hub is a walled yard 412 x 234 inside; 8 plots of 50 x 92, four along the back wall, two on each side; the entrances face the yard; the gate and the lane start at Z 236 and the lane layout is FROZEN (zone n gate at Z 236 + 200 (n-1)). Terraces of 126 deep do not fit: back-row plots would run into the side plots' corners.

- **Proposal: grow outward, keep the front.** The extra 34 studs go at the **back** of each plot (example B's terraces are at the back), so the walls move out 34 studs (the back wall back, the side walls out) and the yard, the track, the gate and the lane **do not move**. Then no zone, gate or Z-keyed check changes. All eight plots are built 126 deep (any slot can go to any player); the back 34 studs are fenced off with the sign until the owner buys.
- Fallback if the parts or triangles do not fit: the extension is built on the client only for a plot whose owner has the flag. More code, fewer parts for everyone else.
- **Worst case, said plainly:** if the tech-lead finds that growing outward cannot work, growing the yard moves the gate and the lane by 34 studs and shifts every zone, the end wall, the Big Bag and the Zone 7 room. That would be a rebuild of the whole map and is not recommended: it would be a separate decision for the manager.
- **Keep-out list:** the yard, the track, the gate, the meter tube, and the fusion machine's site stay untouched, so the fusion machine, the Huss Meter tube, the M9 like boards and the rush gate are built once.

## What M8b invalidates (the hub change is the risky part)
| Thing | What happens | Action |
|---|---|---|
| PERF numbers | Hub triangles, loaded parts at the hub gate (5,458 against 6,000, `m6-perf-h.md`), the skyline, and the **136 placed bosses** the last measurement used (a full server of 8 expanded plots holds 216, 59% more) | Re-measure; the budgets in the hub spec; the 216 case is the one that must pass |
| Release art shot in the hub | Shots that show the plot's back, the back wall or the hub's outer silhouette no longer match. The page art taken before M8b stays true for the released game until M8b ships | Re-shoot after M8b if the page shows those views (art-director lists which) |
| Checks | Everything that holds 50 x 92, 17 spots or the hub's size: Plots8, WorldHub, SeatOnHills, ZFIGHT, Carry plot-frame checks, Base, spawn and BoughtMark checks, ScreensM6 where the Base panel counts spots | Updated and re-run in a fresh session each |
| Readers of the plot frame | `Carry` (the base margin), `Base` controller and system, spawns and name boards, streaming (the hub's atomic parts), `PetsLook` plot pets (150-stud rule), `Analytics.TRIP_MARGIN`, the hub's part and triangle budgets, the skyline behind the hub | Listed in the spec; one owner per wave |
| Hills and skyline behind the hub | The back wall moves; the hills and dunes behind it move or shrink | Builder, in the spec |
| M7's hub pieces | The Huss Meter tube stands in the yard (kept by the keep-out list) | None if the keep-out holds |

## Gate (M8b is done when)
1. The spec exists and was followed; no file outside the spec's list changed.
2. The flag is saved once, survives rejoin and rebirth; a record without it loads; spots 18 to 27 hold bosses that survive rebirth like the first 17; a record from before M8b is untouched.
3. Locked until rebirth 1 for the cash route; the cash price is paid once by the server; the Robux route grants at once, once; a purchase made away from the game is granted on the next join; a failed save grants nothing.
4. All eight plots are 126 deep; the gate, the lane and every zone are exactly where they were (coordinate sweep); no coplanar faces; the fence and the sign read at phone size.
5. 216 placed bosses: triangles, parts and client script time against the budgets in the spec, reported beside the M6 numbers; the phone look passes.
6. No remote added without validation; the security read finds no CRITICAL or HIGH; the five quality passes ran.
7. Orchestrator's looks: a plot before and after expansion, from the entrance and from above, at phone size. The place is saved; the repo committed. `RemoveBaseExamples.lua` is still on the manager's before-publishing list until it has run.

## Future notes, not in M8 or M8b
- #18 "customize your layout": the manager: "yea like I said in the answer 13 ... as you enter the editor (only shows up when standing inside your own land) it brings camera above the plot and you can see all changes as you scroll through the options... etc." and, in #13, "allow people to purchase changes to their plots. like different holders, bags, designs, etc." A future update after M9.
- The two-floor example (A): not chosen. Its script, `studio/BuildBaseExamples.lua`, is kept for reference.
- #20 the season pass: now M10, `m10-plan.md`.

## Added 2026-11-30: the capture reward
The manager: "also maybe capturing something to your book gives you a small cash reward. so you can claim it from the book you know?" Each newly captured creature carries a small cash reward claimed from inside the Book (the draft's per-page claim). The game-designer sizes it by zone and tier in the Book spec; save v7 holds a per-creature claimed mark; the server pays on the claim, once.
