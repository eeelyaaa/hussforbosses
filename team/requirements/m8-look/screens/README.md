# M8 screens: mockups for the planning session (gui-designer, 2026-12-02)

**Status: mockups for the manager to approve or change. Nothing is built** (no `src/`, no `studio/`, no Studio, no Higgsfield, no uploads).
The art-director's boards for the same session (rarity on base spots, star looks, the fusion machine, bag upgrades) are one folder up,
`../README.md`; these frames are the screens that go with them.

## Files
- `boss-book-v2.figcraft`: the approved Boss Book draft with the manager's changes (the approved `../../boss-book/boss-book.figcraft` is untouched).
- `m8-screens.figcraft`: perks, stars, fusion, bag upgrades, the bigger base.
- PNGs: `book-*.png` and `m8-*.png`, one per frame (phones at 2x, desktop and notes at 1x).
- Rebuild (Git Bash, from `src/`): `bash rebuild_book.sh` and `bash rebuild_m8.sh`, then `bash export.sh boss-book-v2 book` and
  `bash export.sh m8-screens m8`. `prep_images.py` crops the real renders and writes the labelled placeholder slots into `src/img/`.
  Rebuilding replaces the files; edits made by hand in FigCraft are lost.

Every screen is drawn at 874 x 402 (the design frame), 640 x 300 (real px: the HUD at UIScale 0.732 with the 14 px floor, screens at touch fit
1.0) and desktop 1280 x 720. Built with the UI kit's helpers (`pack/ui-kit/src/kitlib.py`) and laid out from the live screens (`Ui/Rebirth`,
`Ui/BossPanel`, `Ui/BagPanel`, `Ui/Shop`). Pictures are real renders (`assets-src/renders`; Zone 7 and the red panda: the art-director's
concept renders in `m7-look/creatures`; bag upgrades: the art-director's `m8-look/renders/bags_upgrades.png`).
Pink "EXAMPLE" notes are mockup annotations, not game UI: every number they sit on is a placeholder for the game-designer's spec.
Checked on the build scripts: no game text under 14 px in any frame (640 x 300 in real px); buttons and tabs 44 px or more; nothing under
Roblox's top bar; screens sit inside the HUD columns.

## 1. Boss Book v2 (`book-*.png`)
| Frame | What it shows |
|---|---|
| `book-01-hud-book-tile-*` | Unchanged: BOOK top of the right column, SETTINGS the gear top right |
| `book-02-zone-page-*` | CAPTURED n / N (46 here: 36 + Zone 7, derived from the list). The reward well now has two lines: x3 spin tickets, and "+5% here, forever" (the permanent bonus, EXAMPLE). 640 x 300: both rewards as tags in the header |
| `book-03-creature-entry-*` | FIRST CAPTURED (date of the first place); BEATEN x9 stays as a stat (wins before capture count) |
| `book-03b-creature-entry-star-*` | The same entry once a Star copy was captured: the star mark before the name and on the big card, a STAR tag, the Star variant filled, "Star copy: double" in the facts |
| `book-04-overview-*` | Seven zone tiles (4 + 3), N = 46, "23 TO GO", specials not counted; Rascal Ringtail added as a silhouette |
| `book-07-zone-7-page-*` | **New.** Dino Studs, ten cells: two per tier for tiers 1 to 4, then Tower Neck (Legendary) and Rumble Rex (Mythic). Phone: one sideways row (6.2 visible + a scroll bar); 640 x 300: the same row; desktop: all ten in 2 x 5 |
| `book-05-moment-captured-*` | The NEW ENTRY moment now fires on the **first place in your own base** (after the landing thump), stamp CAPTURED; never during a fight or a carry |
| `book-05-moment-claim-phone-874x402` | The zone-complete ribbon shows both rewards |
| `book-08-notes-v2` | What changed, placeholders, checks |

Real renders replace the draft's grey blocks; silhouettes are the same render filled ink.

## 2. Rebirth perks
| Frame | What it shows |
|---|---|
| `m8-p1-perk-pick-*` | After the rebirth card (and on join while picks are owed): PICK A PERK, "1 OF 2 PICKS" in the header, three perk cards (icon, name, level now > next, a white well, a green PICK). The first card shows the gamepad focus ring and the hover state. X closes and the picks stay owed |
| `m8-p2-perks-owed-on-join-*` | A player who rebirthed before perks shipped: a plate-blue strip (not a modal) "2 PERK PICKS WAITING" with PICK, and a red "2" badge on the REBIRTH tile that stays until the picks are made |
| `m8-p3-rebirth-with-perks-and-star-odds-*` | The live rebirth screen with YOU GET listing "+1 PERK PICK" and two new strips: YOUR PERKS (owned perks with levels, "+1 TO PICK") and STAR BOSS CHANCE |

The three perks are EXAMPLES (Cash Flow +10% cash, Heavy Hands +10% bag Power, Quick Carry 8% faster carry); the perk table is the game-designer's.
**Options:** PICK takes it at once (drawn), or a second confirm. A perk card could show its full level ladder instead of "now > next".

## 3. Star bosses
| Frame | What it shows |
|---|---|
| `m8-p3-...` (above) | The odds line on the rebirth screen: "4% now > 5% next" (desktop adds "top 10%"), from the plan's 2% + 1% per rebirth, at most 10% |
| `m8-s1-star-on-the-pad-label-*` | The live world level label over a placed boss (sized in studs): normal, **option A** a new star mark, **option B** the existing rebirth star icon |
| `m8-s2-boss-panel-star-*` | The live boss panel for a Star boss: the mark before the name, EPIC + STAR tags, "x2" beside the income |
| `book-03b-...` (Book) | The Book entry with a Star copy |

The STAR tag is white with ink text (gold means Robux, teal means SPECIAL). The mark should echo the art-director's star look (their option A,
the star crown of three star-yellow stars).

## 4. Fusion
| Frame | What it shows |
|---|---|
| `m8-f1-fusion-confirm-*` | At the machine after the third boss goes in: "3 IN, 1 OUT", three cards (LV 4, LV 2, LV 1) + a bigger FUSED card, YOU LOSE / YOU GET wells, CANCEL (white: the bosses come back out) and FUSE (alarm orange: cannot be undone, as the rebirth confirm) |
| `m8-f2-fusion-result-*` | The result moment: a strip "FUSED! CARRY IT HOME", the fused card pops over the kit's impact star, then the boss lands on the player's head to carry home |

The fused size (1.5x) and income (x3.5) are EXAMPLES.

## 5. Bag upgrades
| Frame | What it shows |
|---|---|
| `m8-g1-bag-panel-milestones-*` | The live bag panel with a new well between the bag hero and Auto Punch: the bag now > next (the art-director's renders: the upgrade is worn on top of the tier bag), "BAG UPGRADE +1 / +3", a green BEST POWER bar (`powerBest`, the plan's save field), and the next reward (COMBO x2, steel bands) |

The milestone (10M best Power), the combo and the three steps are EXAMPLES.

## 6. Bigger base (M8b)
| Frame | What it shows |
|---|---|
| `m8-b1-bigger-base-sign-*` | The sign on the fence at the plot's back edge (a SurfaceGui sized in studs): BIGGER BASE, +10 BOSS SPOTS, cash price OR Robux, kept through rebirth; the prompt under it (touch: the icon; desktop: E). 640 x 300 shows the locked sign |
| `m8-b1b-bigger-base-sign-locked-phone-874x402` | Locked until rebirth 1: the padlock and "REBIRTH 1" replace the cash price; the Robux price stays |
| `m8-b2-bigger-base-panel-*`, `m8-b2b-...-locked-...` | What the prompt opens: a picture slot (a capture of the real expanded plot, taken once M8b is built), what it adds, WITH CASH (green; disabled with "REBIRTH 1 FIRST" while locked) and WITH ROBUX, RIGHT NOW (shop gold) |
| `m8-b3-shop-card-*` | The new BIGGER BASE pass card beside Extra Spots in the Shop (NEW badge); desktop shows it OWNED |

The prices ($2.5B, R$ 599, the plan's default) are EXAMPLES.

## New icons needed (cream placeholder slots in the frames)
1. Book icon (brief in `../../boss-book/README.md`)
2. Zone 7 badge (like zone1..6; waits on the theme pick)
3. Zone bonus (the permanent zone income bonus)
4. Star mark (or option B: reuse `rebirthStar.png`)
5. Perks (the owed strip, the rebirth screen)
6. One icon per perk (three in the examples)
7. Fusion (the machine's panel and the FUSE button)
8. Fused mark
9. Combo
10. Bigger base (the sign, prompt, panel and shop card)

## Questions for the manager
1. **Book, Zone 7 on a phone:** one sideways row of ten (drawn), or two rows of five that scroll down?
2. **Book, the zone bonus wording:** "+5% here, forever", or "kept on rebirth"?
3. **Perks:** one tap on PICK takes the perk (drawn), or a confirm first? And on join with picks owed: the strip and badge (drawn), or open the pick screen at once?
4. **Star mark:** A, a new star mark (to match the art-director's star crown), or B, the rebirth star icon you already have? B is cheaper but the same star already sits by a player's name for rebirths.
5. **Fusion:** where does the fused boss go: on your head to carry home (drawn), or straight to your crate? And can a bought boss, a Star boss or an already-fused boss go in?
6. **Bag upgrades:** milestones by best Power (the plan's save field, drawn) or by perfect bursts (the art-director's board example)?
7. **Bigger base:** the prompt opens a panel with both routes (drawn), or the prompt buys with cash straight away and the Robux route lives only in the Shop?
8. **Bigger base, Robux before rebirth 1:** the Shop card says "Opens at once, no rebirth needed" (the default reading of "immediately"). Right?
