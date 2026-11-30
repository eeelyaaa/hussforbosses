# Release UI fixes: the manager's seven UI items (gui-designer gui-relfix, 2026-11-30)

The manager, 2026-11-30, "few things for release" (verbatim in `decisions.md`, "ten fixes for release"). This record covers the seven UI items;
the DROP button and the carry bug are the scripter's. Decisions: `TEAM CALL REL-UI-1..7` in `decisions.md`.

**Status (second session, Studio open, lock `gui-relfix`): every check in the list RAN; results in "Check results" at the end.** The first
session wrote the code with Studio closed. Scripted rows pass; the on-screen list is still `UNVERIFIED` (computer use is the orchestrator's).

## Per item

### 1. "let's remove the background color from text boxes. let it be transparent"
- **Cause:** text lines sat in white wells (`Kit.Well`, quiet / text-well plates) and every label on a studded surface got a solid patch
  (`Kit.clearUnder`, "TextClear", M5 W5). The manager now names both: any colour behind text that hides the studs.
- **Fix (in the kit, so every screen follows):**
  - `Kit.Well` returns a bare box (`Kit.Bare`: same size and place, no fill, outline, tile or inset) unless `picture = true` (a slot that
    holds a picture or icon: the card portrait, the celebrate picture, the Rewards emblem).
  - `Kit.clearUnder` makes nothing (`Kit.CLEAR_OFF = true`; the old body is kept behind it). No patch anywhere: buttons, headers, counters,
    titles stand straight on their studs.
  - `Kit.Text`: a `plain` (ink) label whose ground is a bare box is turned into the kit's outlined words (`Kit.unplain`): heavy face, white
    (a colour that reads against ink keeps it, e.g. cash green), the ink outline. Body face goes too (TextFit T3: no body face on studs).
  - `Kit.measure` always measures the heavy face (a box measured for the narrower body face would cut the heavy words).
  - Text-only plates turned bare at their call sites: boss panel "Earns now / After" (`BossPanel.lua`), offline amount box (`Offline.lua`),
    pet descriptions and the follow strip (`Pets.lua`), both Settings row kinds (`Settings.lua`), shop card descriptions and the bought-cash
    box (`Shop.lua`), the Spin note and the Starter note (`Spin.lua`, `StarterOffer.lua`; both notes now measured for their height).
    Through `Kit.Well` / `Kit.Row`: every Upgrades row and its two notes, the bag rows and hero, the Rebirth columns and not-ready line.
- **Kept (colour carries meaning, or not a text box):** buttons, rarity / tier chips, tags (BOUGHT, OWNED, MAX, level tags), badges, the
  hazard LET GO tag, NOT SAVING chip, glyph plates, progress bars, `Kit.SectionHeader` (the Upgrades group accent), the Spin outcome columns
  (tier colour), the Starter offer's cash and boss blocks, Spin tickets (gold), Pets "coming soon" (disabled state), picture slots (boss panel
  picture, pet portrait, Rewards boss well, celebrate picture).
- **Left, and why (say so to the manager):** the sell / swap confirm's "Pic" slot (grey, holds the boss name and its chip; it is the
  picture slot of that card, with no picture); the event banner's white notice plate and the tutorial's instruction plate and goal chip: these
  float over the 3D world, so the plate is the surface itself (without it, text would sit on the world, against the kit's "text over the
  world gets a plate" rule). One word from the manager turns any of them bare.
- **Check rows changed (the manager's new rule, not a loosening; each now asserts the opposite of the old patch rule):**
  - `Kit.studUnderText` (read by TextFit T6, UiLook S6, ScreensZoneCard S11, ScreensEvent E9, ScreensFight F8 / F11, ScreensRewards R8,
    ScreensW5 W3 / W6): every glyph on a studded surface must stand straight on it (no TextClear patch, no fill of its own, no filled frame
    between) AND read: the ink outline with words >= 4.5:1 against it, or (ink words on a light button face) >= 4.5:1 against the face
    darkened by its stud tile. Row labels rewritten to say so.
  - TextFit T7: the named bare boxes now include every box above, per screen (`MUST_BE_BARE_IN`); only words whose ground is the bare box are
    judged (a bare row also holds buttons and chips).
  - ScreensW5 W3: rewritten: no patch on a button word, header title or counter number; a `Kit.Well` is bare and its plain word is white heavy
    outlined; a list-layout label wears no fill; the audit finds every glyph straight on the studs and readable.
  - UiKit: "well is a clean text well" -> "well is a bare box"; "list row is a white well" -> "list row is a bare box"; the well's token-colour
    row dropped (it has none). ScreensPets: DescWell and Strip are bare boxes.
- **Reads possibly worse without the background (plainly):** the long wrapped lines now in white heavy outlined text on the grey studded
  panel: shop card descriptions, pet descriptions, the Upgrades rows' effect lines and the two Upgrades notes, the Rebirth columns, the bag
  rows. Heavy is wider than the old body face, so some boxes are taller (measured) and the pet description, which truncates, may cut earlier.
  The Upgrades rows and Rebirth columns lose their white backgrounds that grouped them: rows are now told apart by their blocks, buttons and
  the gap only. Ink words on white buttons (the X, white tabs, PICK UP, SELL) now sit on the quiet studs with no patch.

### 2. "i captured a bumble brute and there was no picture"
- **Cause:** only seven portrait images were ever uploaded (`Icons.portraitZ1T1 .. portraitZ6T6` and the Bag Brute's `portraitZ1T0`;
  `portraitSpChamp = 0`). Every other creature, batches A to C and Champ Roo included, fell back to `Kit.Portrait`'s grey rarity silhouette.
  The Bumble Brute is one of those.
- **Fix:** `Kit.Portrait` first builds `Kit.ModelView`: a ViewportFrame holding a clone of the creature's REAL model (the same template the
  world draws, from `Controllers/BossVisuals.portraitModel`, new: taken from the tagged Persistent world boss on first use, works before init
  and in edit mode; a stand-in id draws its base's model, as the world does), facing the camera three-quarters on. The image, then the
  silhouette, are only fallbacks when this client has no model. The creature comes from `p.creatureId` or is read back from the portrait key
  (`Kit.creatureOfPortrait`). This covers the boss panel, `Kit.Card`, the celebrate / reveal card, the Rewards day-7 tile and its claim rise
  (a boss now rises as its model too, `Rewards.lua`), ScreenFun's reveal. The shop and the spin odds show no creature picture (names and
  tiers only), and the event banner shows event icons, so nothing changed there.
- **Check rows:** ReleaseUi U2: all 38 ids (`Ids.ALL_CREATURES`) resolve to a ViewportFrame with a model holding parts, never the silhouette;
  the boss panel's Portrait is that view for every id. ScreensM6's `nonEmptyPic` accepts the model view only with its camera and parts.
  NOT RUN.

### 3. "the border elements ... are cut off on the cards. specifically left side of cards. actualy this happens on pc too"
- **Cause:** the cards start at x = 0 inside a ScrollingFrame; the outline is a UIStroke drawn OUTSIDE the frame in screen px (3 px), so the
  scroll clipped it on the left (and at the top/bottom of the canvas). On a phone 3 screen px is about 6 design px, more than any margin.
- **Fix:** `Kit.edgePad()` = the outline in design px at the live scale + 2. Shop: a UIPadding (left, top) of that edge and the card width
  narrowed by 2 x edge. `Kit.ScrollList` (Upgrades): an "EdgePad" UIPadding on all four sides (+ lip at the bottom); Upgrades uses it (its
  own right padding is now that pad's right side + 12) and narrows `listW()`. Pets: the margin is `max(6, edge + 4)` (tilted card corners).
  The modal's own BodyScroll (Spin, Rewards and any tall screen) uses `max(4, edge)`.
- **Check row:** ReleaseUi U3: every outlined frame (cards, plates, buttons, lips) whose clip ancestor is a scroller: frame +- its stroke inside
  the window horizontally and the canvas vertically, Shop, Pets, Upgrades, Spin, five viewports. NOT RUN.

### 4. "the upgrade should show cash at the top next to the header. maybe near the x"
- **Fix:** `Hud.modal(name, { cash = true })` puts a copy of the HUD cash plate (`Counters.headerCash`: same `Kit.Counter`, cash green,
  cash icon, "$" + `Counters.short`) in the header left of the X; it follows `Counters.setCash` live (bumps on a rise). Its height is the
  header less the close gap (the icon is as tall as the plate so it stays inside the header); the title box stops before it. On for Upgrades
  and the boss panel (an upgrade is bought there too).
- **Check row:** ReleaseUi U4 (Upgrades, Boss; five viewports, 640 x 300 included): plate present, reads and follows setCash both ways,
  inside the header, left of the X, clear of the title, amount fits. NOT RUN.

### 5. "the x buttons on mobile to close UI's are not have a gap on the bottom cleanly"
- **Cause:** the X was `hh - 8` square and centred, and a kit button's lip hangs `U.lipPx` (5) under its face with a 3 px outline: the lip
  ended 1 px past the header's bottom edge (plus the outline).
- **Fix (one place, `Hud.modal` layout):** `Hud.closeGap()` = the small gap (`U.closeGapPx` or half `U.gap` = 4) and the outline in design px.
  The face is `hh - 2 gap - 2 outline - lip`, anchored top right at (gap + outline) from the header's top and right: face outline, face, lip
  and lip outline end one gap above the header's bottom. Every modal uses this header.
- **Check row:** ReleaseUi U5 on Boss, Upgrades, Shop, Spin, Pets, Bag, Rebirth, Settings, StarterOffer, five viewports: the X's bottom (lip +
  outline), top and right keep >= the gap to the header edges. NOT RUN.

### 6. "can't scroll down to the bottom of the shop on mobile. lucky boss spins don't show up nice."
- **Cause:** the Shop sized its view from the screen height less the header only (`dh - header - 2 pad - 24`), ignoring Roblox's top bar,
  the safe area and the modal's margins that the modal's own room takes. On a phone the view was taller than the modal's room, so the modal
  moved the shop into its BodyScroll: a scroll inside a scroll. A touch drag moved the inner list, whose lower part (the Lucky Boss Spin
  section) lay below the outer scroll's window and could not be brought up. The canvas also ended at the last card's edge (no room for the
  outline or lip).
- **Fix:** the Shop view is `Hud.modalRoom()` (the room the modal really has, as Upgrades already did); the canvas is top edge + content +
  bottom edge + lip + gap. Pets caps its list to `Hud.modalRoom() - strip` too and its canvas keeps the edge + a gap. Upgrades' list height
  counts its new edge padding. No element in the scroll is Active over the drag (buttons only); the nesting was what swallowed it.
- **Check row:** ReleaseUi U6 (Shop, Pets, Upgrades; five viewports, 874 x 402 and 640 x 300 included): the scroller is not nested in another
  scroller, scrolls vertically, its canvas holds the lowest element (bottom + outline), and scrolled to the end every spin card (Shop),
  pet card, the reset note (Upgrades) shows whole. NOT RUN.

### 7. "the little green indicators ... seem to start like halfway through? ... it's a bug should go in order."
- **Cause:** a layout order bug. The boss panel's level cells sat in a UIListLayout with no SortOrder set and every LayoutOrder 0, so the
  ties were ordered by Name: Cell1, Cell10..Cell19, Cell2, Cell20, Cell3..Cell9. Level 5 lit slots 1, 12, 14, 15 and 16: one green, a run
  of grey, greens in the middle, exactly the screenshot. Not an index bug and not a tween race (each build recolours every cell).
- **Fix:** no layout: cell i is placed at x = (i - 1) / 20 (and LayoutOrder = i). Upgrades' `Kit.Pips` already sorted by LayoutOrder.
  Note: this edit was picked up by the orchestrator's commit 07e15f1 while this task ran.
- **Check row:** ReleaseUi U7: levels 1..20 on z1_t1 and Champ Roo 1..10 under a cap of 10: left to right the cells are Cell1..Cell20 and
  exactly the first `level` are green; five quick upgrade results (3..7) without waiting end with cells 1..7 green in order. NOT RUN.

## Checks to run when Studio is open (all NOT RUN)
Sync first: `require(game.ServerStorage.DevSync:Clone())()`, then each with `.run("checks/<Name>.lua")`, edit mode, lock held.
| Check | Rows of this task | Note |
|---|---|---|
| `ReleaseUi.lua` (new) | U1..U7 | For "before": run it on the files of HEAD~1 of this change (U2, U3, U4, U5, U6, U7 should FAIL there; U1 too) |
| `TextFit.lua` | T6 (rewritten), T7 (wider) | |
| `UiLook.lua` | S6 (rewritten), S5 | |
| `UiKit.lua` | the well / list row rows | |
| `ScreensW5.lua` | W3 (rewritten), W6 | |
| `ScreensZoneCard.lua` | S11 (relabelled) | |
| `ScreensEvent.lua`, `ScreensFight.lua`, `ScreensRewards.lua` | E9, F8, F11, R8 (relabelled), R11 / R12 | |
| `ScreensPets.lua` | DescWell, Strip rows | |
| `ScreensM6.lua` | portraits | |
| `ScreensA.lua`, `ScreensB.lua`, `ScreensC.lua`, `ScreensTutorial.lua`, `UiFun.lua`, `ContractM6.lua` | regressions | |
| `ScreensUp.lua` | regressions | ALONE, in its own session (order-sensitive) |
Expect first-run failures to fix, most likely: T1 cuts where a box measured for body text now holds heavy words (Pets description
truncates by design; Spin / Starter notes are measured now), T6 on any plain ink label that sat directly on a grey studded panel with only
the patch to read on, U3 on a tilted or hanging piece I did not foresee.

## Repo scans (ran, 2026-11-30)
check_guard 260 scripts, 0 without the guard; check_skin 0 hits; check_labels 0 problems; check_assets 0 missing; check_streaming 0;
check_analytics 0 problems; check_nosteal **1 hit** in `studio/BuildPlots.lua:197` (a comment line, not this task's file; reported, not touched).

## On-screen list for the orchestrator (UNVERIFIED until looked at)
1. Boss panel (tap a placed boss), 874 x 402 and 640 x 300: the creature's picture is its 3D model (try Roll Beetle, a batch B/C creature
   such as the Bumble Brute, the Bag Brute, Champ Roo); level 5 shows five greens from the left; upgrade twice quickly; the cash plate in
   the header left of the X, the amount changes when you buy; the X has a clear gap above the header's bottom border; "Earns now / After"
   is white outlined text on the studs.
2. Shop, 874 x 402, 640 x 300 and desktop: the left outline of every card (left column) is whole; drag to the bottom: the Lucky Boss Spin
   cards show whole with a gap under them; the descriptions in white outlined text read on the gold / grey cards.
3. Upgrades, 640 x 300: the cash plate fits beside the title and the X; the section strips' left edge whole; rows read without their white
   backgrounds (effect lines, NOW -> NEXT, pips); scroll to the end.
4. Pets, 640 x 300: card outlines whole on both sides; descriptions readable; the follow strip.
5. Every modal's X (Bag, Rebirth, Settings, Spin, Starter offer, Rewards, Pets) at 640 x 300 and desktop: a gap under the lip; at desktop the
   X is smaller than before (the header is only 44 tall there).
6. Settings rows, the Spin note, the Starter note, the offline amount box, Rebirth columns: white outlined text on the grey studs; judge
   whether the long lines read.
7. A reward reveal (Champ Roo on day 7, a boss reward): the model shows in the picture.

Nothing saved, no commit, no upload, no play run. Workspace attributes not touched (Studio closed).


## Check results (2026-11-30, second session; edit mode, after a sync each time; lock `gui-relfix`)
### Fixes made while running
- **Rewards.lua syntax break (mine, first session):** a comment put mid-call swallowed the rest of the line (`Ui/Rewards.lua:491`, "Expected ')'");
  it was in commit 6f28464. Fixed (the orchestrator's commit b439f9b carries the fix). Every Ui module now requires cleanly (0 bad).
- **Coloured numbers on the studs (REL-UI-1 follow-up):** NEXT in the group accent and the bag's x-number in Huss red read under 4.5:1 on their ink
  outline once their white well was gone. `Kit.readableOnInk` lightens such a colour toward white just enough (same hue); `Kit.Text` applies it to
  any coloured word whose ground is a bare box, `Kit.unplain` to a coloured plain word. UiFun's accent row now expects `Kit.readableOnInk(accent)`.
- **Disabled button words (REL-UI-1):** the pale disabled text on a studded grey face read 3.9:1 with no patch (Spin's locked zone buttons, TextFit
  T6). A disabled button's label now gets the ink outline (shown only while disabled).
- **X touch target (REL-UI-5):** the first fix shrank the X face below 44 px on touch (ScreensA/B/C "touch target Close" 31.6..34.4 px, 82 + 24 + 42
  rows). Now `Hud.headerH()`: on touch the header grows so a full 44 px face, its lip, outlines and the gap fit; with a mouse the header is as before
  and the face shrinks (Hit area still 44). Every screen's own header-height helper (Pets, Shop, Spin, Upgrades) and `Hud.modalRoom` read it.
- **Title width:** the title box is sized from wherever the screen put it (Rebirth / Rewards corner icons move it): ScreensA "label inside panel Title".
- **Pets top edge (REL-UI-3):** the hanging portrait's outline ran 2 px above the canvas: the cards start `Kit.edgePad()` lower.
- **Spin columns:** sized within `Hud.modalRoom()`.
- **Check fixes (not loosening):** ReleaseUi U6 judges only the LAST row whole when scrolled to the end, and the Shop's spin card is `Card_spin_card`;
  U4 reads the cash plate again after a cash change (the screen can rebuild); ScreensC finds the Spin body wherever it is (it scrolls at 640 x 300 now).
- **DROP confirm** (the scripter's, bare text) added to ReleaseUi: U1, U5, no string cut, glyphs straight on the studs, DropText bare.

### Results (final code)
| Check | Before (first run this session) | After |
|---|---|---|
| ReleaseUi (new; U1-U7 at 5 viewports + DropConfirm) | 365 / 25 FAIL (U1 coloured NEXT / bag number, U3 Pets top, U6 check bugs) | **430 PASS / 0 FAIL** |
| TextFit | 1117 / 4 FAIL (T6 Spin disabled zone buttons) | 1119 / **2 FAIL**: toast rows at 1920 x 1080 only, flaky (2 to 4 different toasts per run; label and plate bottoms equal, 77.3 = 77.3, when measured alone after 2 frames and 0.5 s; toasts are untouched by this task). Not loosened; left for a look |
| UiLook | | 376 / 0 |
| UiKit | | 505 / 0 |
| ScreensW5 | | 126 / 0 |
| ScreensZoneCard | | 872 / 0 |
| ScreensM6 | | 356 / **9 FAIL**: all DROP layout rows of the scripter's REL-CARRY (M2d "DROP sits left of SELL" / "takes SELL's place" at 4 viewports, M9 "zone strip clears TilesS" at 640 x 300: the two-cell Sell row now reaches the strip). The portrait rows (38 creatures, model views) pass. Not mine to fix (Hud sell/carry part) |
| ScreensRewards | | 250 / 0 |
| ScreensPets | | 434 / 0 |
| ScreensEvent | | 392 / 0 |
| ScreensFight | | 506 / 0 |
| ScreensTutorial | | 6065 / 0 |
| UiFun | 113 / 1 (accent row) | 114 / 0 (1 known UNVERIFIED: the Upgrades open pop) |
| ContractM6 | | 42 / 0 |
| ScreensA | 3060 / 82 (X face, title) | 2935 / 0 (fewer rows: Bag and Rebirth scroll at 640 x 300 and labels in a scroll are not counted) |
| ScreensB | 966 / 24 (X face) | 990 / 0 |
| ScreensC | 5133 / 42 (X face), then 1355 / 1 (Spin body in the scroll) | 5175 / 0 |
| ScreensUp (after a sync, its own run) | | 3088 / **5 FAIL**: "HUD slot shows the affordable badge" at 5 viewports: the order-dependent row recorded this morning (`m6-text-transparent.md`: fails after other checks in the same session, passes in a fresh one). A fresh session was not possible here |
"Before" for U2, U4, U5, U7 on the old code was not measured (the place cannot run two versions of src side by side without disturbing the scripter's
tree); the first-session record gives the cause of each from the code.

### What the taller touch header costs (say so to the manager)
At 640 x 300 the header is about 13 design px taller, so Bag, Settings and Spin now scroll inside their panel there (as Rebirth already did). One
scroller each, with its bar; TextFit T5 (panel on screen) passes. 874 x 402 and larger are unchanged apart from the header.

### Reads worse without the background (plainly)
- Long wrapped white outlined lines on grey studs: shop and pet descriptions, Upgrades effect lines and notes, Rebirth columns, bag rows.
- Upgrades rows and Rebirth columns are no longer grouped by a white block; rows read as icon block + text + button only.
- NEXT numbers and the bag's Huss-red number are lighter than the token colour (lightened to read on the ink outline).
- Disabled buttons' words now carry an ink outline.

Workspace attributes at the end: `HussForBosses` only (cleared `HFB_AgentGuard` and a leftover `ScreensFightRun` = 2). No HussHud left in StarterGui.
Nothing saved, no play run, no upload. Repo scans after: guard, skin, assets, streaming 0 problems.
