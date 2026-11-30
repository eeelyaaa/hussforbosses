# Boss Book: design draft (gui-designer, 2026-11-30)

The manager, 2026-11-30: "boss book should definitely be a think. let's create icon for it and figcraft of the book itself drafted out so wee can add it". The idea they said yes to (roadmap pick 1, `../roadmap/manager-picks-2026-11-30.md`): all 36 creatures as silhouettes until beaten, kept through rebirth, a small reward per page and a bigger one per zone; later Star bosses (pick 2) and skins (pick 17).

**Status: a draft for the manager to react to.** Nothing is built in code, nothing is uploaded, no icon is generated.

- Design file: `boss-book.figcraft` (one page, 16 frames). Rebuild: `bash src/rebuild.sh` then `bash src/export.sh` (rebuilding replaces the file; hand edits in FigCraft are lost).
- Built with the UI kit's own helpers (`team/pack/ui-kit/src/kitlib.py`), so the palette, stud tile, outlines, buttons, chips, panel and type are the kit's.
- Exports beside the file: phones at 2x, desktop and notes at 1x.

## Frames

| PNG | What it shows |
|---|---|
| `01-hud-book-tile-phone-874x402.png` | Where the Book opens from: BOOK at the top of the right column with the NEW badge; SETTINGS becomes a small gear plate in the top-right corner |
| `01-hud-book-tile-phone-640x300.png` | The same at the kit's UIScale 0.732 with the 14 px text floor: each column holds 2, REBIRTH and PETS wrap inward (the M6 rule) |
| `01-hud-book-tile-desktop-1280x720.png` | Right column centred, gear top right |
| `02-zone-page-*.png` | A zone page (Ice Blocks, 4 of 6): ALL + six zone tabs with counts + a locked Zone 7 tab; six cells by tier; zone progress on the studs; the zone reward well; CLAIM (the hero). 640 x 300: icon-only tabs, zone name and reward in the header, CLAIM beside the tabs, cells scroll sideways |
| `03-creature-entry-*.png` | Tap a found cell: big picture card, chip + tier, beaten count, best underdog win, first beaten date, a facts well (income, the signature move from the brief's move table, the underdog line), variants (normal, Star locked, skin slots empty), CLAIM PAGE |
| `04-overview-*.png` | The ALL tab: six zone tiles (count, six tier pips, done check), a specials row not counted in the 36 (Champ Roo, Bag Brute, the weekly special, the Giant), the book-complete well with its greyed claim "13 TO GO". 640 x 300: the content scrolls, the book-complete well is the row below |
| `05-moment-new-entry-phone-874x402.png`, `...-640x300.png` | After a first win: a plate-blue strip in the zone strip's manner ("NEW IN THE BOOK!", the picture, the name and chip) with a NEW ENTRY stamp, in the boss-beaten banner's place; a small book flies to the Book tile, which pops NEW. Not a modal, never shown during a fight |
| `05-moment-claim-phone-874x402.png` | CLAIM pressed: the card is stamped CLAIMED, +$5K pops, cash flies toward the cash counter; a zone's 6 / 6 adds the "ICE BLOCKS COMPLETE!" ribbon with its reward |
| `06-notes.png` | What each element is built from, what is new, placeholders, the three questions, the icon brief, what was checked |

Placeholders: light grey blocks are a capture of the real model, ink blocks its silhouette (labelled in the file); the cream square is the Book icon. The weekly special and the Giant show a "?" slot, not a silhouette, because no model of them exists yet. Every number (page and zone rewards, income, the underdog %) is a draft for the game-designer.

## Choices and why

1. **HUD: the Book takes the top of the right column; Settings moves to a small gear plate top right.** The manager's rule is two columns, one left one right, and each holds exactly 3 at 874 x 402 (the right one stops above the jump button). A seventh full tile would wrap into a second column on the main phone. Settings is the least-used slot and is a gear everyone recognises, so it can be small; the Book is something the player comes back to after every new win, so it gets a full tile, next to Rewards (both are "things waiting for you"). The alternative is in question 1.
2. **One panel, three views:** zone page (default, opens on the zone you are in), creature entry (tap a found cell, BACK returns), overview (the ALL tab). Same header, same close, same tabs, as the kit wants for every screen.
3. **Cells are the kit's boss card.** Found = filled with the tier colour plus the tier word (the shop-card rule). Not found = an empty studded slot, an ink silhouette, "???", the rarity chip and "TIER n" as the hint. Six in a row, Common to Mythic, so a zone reads as a ladder.
4. **One claim button per screen, green (it collects).** Unclaimed pages carry the kit's red NEW badge; the zone page's CLAIM takes every waiting page at once, the entry's CLAIM PAGE takes one. The book-complete claim is greyed with its reason until 36 / 36 (the kit's "greyed with a reason" state).
5. **Text-only lines sit straight on the studs** with the outline (counts, "ALL 6:", NEW IN THE BOOK!, SPECIALS); white wells only for body text and for the reward line; the button look only on buttons and tabs. Specials stay outside the 36 so a rotating weekly boss never makes the book impossible to finish.

## What the scripter and data-engineer will need (facts each element reads; not a schema)

| Element | Saved or server facts it reads |
|---|---|
| Cells, counts, overview pips, n / 36 | Per creature id (`z<zone>_t<tier>`, plus `sp_champ`, `z1_t0`): found or not; kept through rebirth |
| Beaten count | Per creature: total wins (all runs, so not reset by rebirth) |
| Underdog | Per creature: the best (lowest) player-Power to boss-Power ratio of a win, if any |
| First beaten | Per creature: the date of the first win |
| NEW badge on a cell, the HUD tile badge, CLAIM amounts | Per creature: page reward claimed or not; the page reward amount (Config) |
| Zone reward well and ribbon | Per zone: zone reward claimed or not; the reward (Config) |
| Book-complete well | Book reward claimed or not; the reward (Config) |
| NEW ENTRY moment | The server's first-win event for a creature (sent once, when "found" flips) |
| Variants row | Per creature: Star variant found or not (when Star bosses ship); skins owned per creature (when skins ship) |
| Specials row | Per special: met or not; the weekly special's id per week |
| Earns, signature move | Config income per tier/zone; the move line from the skin's names (`Skins/brickbrawl/Names.lua` would need the 36 move lines, today they live only in the brief) |

Claims are server calls; the client only shows. The Locked Zone 7 tab appears only once Zone 7 exists.

## Questions for the manager

1. **HUD:** the Book takes the top of the right column and Settings becomes a small gear in the top-right corner (drawn). Or keep 3 + 3 tiles and let the Book wrap into a second column, as the HUD already does on small phones?
2. **Rewards:** a little cash per page, 3 spin tickets per zone, 10 spin tickets and a gold Book trophy for all 36 (drawn). Or should finishing a zone give something permanent that survives rebirth (for example +5% income for that zone)?
3. **Specials and Zone 7:** specials sit in their own row and do not count toward 36 / 36 (drawn). When Zone 7 comes, should the total grow to 46 and the book reopen, or should Zone 7 be its own book?

## Icon brief (for the orchestrator; not generated)

Higgsfield, in board 04's style (style guide section 6, Icons): a thick closed book built from cubes and stud blocks, seen from the front and slightly above, a plate-blue cover with a studded edge, a red bookmark ribbon hanging out of the bottom, and a white cube silhouette of a plain blocky boss head (two ears, no particular creature) stamped on the cover; flat palette colours with one shadow tone, thick ink outline, white rim about 40 px at 1024, clear ground, no gloss, glow, gradient or letters. At 150 px the stamped head reads; at 64 px (drawn at 32 on the HUD tile) the blue book shape and the red ribbon must carry it alone. Judge it pasted on a phone screenshot over the Ice Blocks ground beside the Shop and Rebirth tiles. It is the 65th icon: the style guide says "no boss index in version 1, so no index icon", which this feature changes.

## Checked, and not

- Scripted, on a dump of the file: 0 game text under 14 px in any frame (640 x 300 included, in real pixels). Longest real names (Glacier Mammoth, Waddle Penguin, Plunder Parrot; zone Space Baseplate) wrap to two lines inside 116 px cells and fit their tiles.
- Looked at every export. Book touch targets are 44 px or more at 874 x 402 and, as drawn in real pixels, at 640 x 300.
- Found at 640 x 300: the HUD tiles are 36 real px at UIScale 0.732 (the live HUD's own scaling, not changed here), and the floored 14 px labels UPGRADES and REWARDS reach the screen edge. Check both in the emulator.
- Not checked, because nothing is built: anything in Studio or on a real phone; whether a gear in the top-right corner clears Roblox's top bar on newer phones and the player list on desktop; motion and sound (the animator-vfx and audio-specialist's Feel pass: the stamp pop, the fly-to-tile, the claim count-up and a page-turn sound).

## Approved 2026-11-30

The manager looked at the draft: "boss book mockups look good! bosses should only be added into it when placed inside the base. "captured"". The three questions above were answered by number:

| Question | The manager said | What it settles |
|---|---|---|
| 1. HUD | "1. yea move it" | SETTINGS becomes the small gear plate in the top-right corner (as drawn); BOOK takes the top of the right column |
| 2. Rewards | "2. yea - we can give both of those." | Finishing a zone gives the spin tickets **and** a permanent bonus that survives rebirth. The draft's example is +5% income for that zone: a number for the game-designer to confirm on the economy sheet |
| 3. Specials and Zone 7 | "3. book should grow as we add creatures." | One Book that grows: 36 now, 46 with Zone 7, more later. Specials stay in their own row, not counted. The Book reads its creature list from the skin and config, never a fixed 36; Zone 7's page has ten cells |

**New rule from the same message: "captured".** A creature enters the Book when it is first **placed in the player's own base**, not when it is beaten. Beaten but not placed stays a silhouette. Changes to this draft before the build (the gui-designer, wording only plus one frame):
- Every "found" and "beaten" label becomes "captured" ("NOT CAPTURED", "FIRST CAPTURED", "CAPTURED n / N"). The beaten count may stay as a stat line on a captured entry.
- Frame 05, the NEW ENTRY moment, now fires when the creature is placed on a spot, not after the win; it must not show during a fight or a carry.
- The silhouette cells' hint text stays (rarity chip and "TIER n"); it can add "place it in your base to capture it".
- The "n / 36" and "13 TO GO" texts become "n / N" from the creature list.
- The facts table's row "Per creature: found or not" becomes "captured or not", written on the place path. **The data-engineer has been told** (save v6 records captures on the place path; the key's name and shape are theirs).
Plans: `requirements/m8-plan.md`, `requirements/m7-plan.md` ("Changed by the manager's second round").
