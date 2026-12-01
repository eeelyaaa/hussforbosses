# Release: the new-user playtest's UI findings (gui-designer gui-playfix, 2026-11-30)

The manager, 2026-11-30: "do a full playtest as a 'new user'. Look for issues in UI layouts ... make sure no buttons overlay like the 'claim
day 1 button'. make sure everything looks and works good." The orchestrator played a fresh profile at about 839 x 390 (mouse) and listed seven
findings. Decisions: `TEAM CALL REL-PT-1..7` in `decisions.md`. Check: `studio/checks/ReleasePlaytest.lua` (new; rows P1..P7 at 874x402,
640x300, 1024x768, 1280x720, 1920x1080, fake payloads only).

**Commit note:** the analytics commit `6f8df1a` (scripter-funnel's, 15:03) swept up this task's in-progress edits to `Ui/Rewards.lua`,
`Ui/Shop.lua`, `Ui/Pets.lua`, `Ui/Tutorial.lua` and part of `Ui/Hud.lua` (`Hud.openPanels`). Everything after it is uncommitted. Nothing of
this task was committed by me.

## Per item

### 1. The tutorial plate over every open screen (and the reverse)
- **Cause:** the overlay is its own ScreenGui (`HFB_Tutorial`, DisplayOrder 3) above the HUD's (1), so no modal can ever cover it. Since M5 W5 a
  player-opened screen hid only the dim, rims and arrow; the plate, its progress bar, the goal chip and Skip stayed by design, drawn over the
  screen's header (the "R...", "UPGRA..." titles, the Upgrades cash plate, against the X). The toasts (ZIndex 60) and the zone odds panel (55) sit
  above the screens' layer (50) inside the HUD, so they too could cross an open screen's header.
- **Fix:**
  - `Ui/Tutorial.lua` reads the open modals every frame (`Hud.openPanels()`, new in `Ui/Hud.lua`). A screen that is not the step's own (no hole's
    GUI target lives inside it; the target's `Modal_<name>` ancestor decides, not geometry, so a HUD tile under a big panel is not "in" it): the
    plate group (in a new full-screen `PlateWrap` holder), progress bar, goal chip, rims, arrow, edge pointer, dim / vignette and Skip all hide;
    they come back when it closes. The step's own screen (T11 boss panel, T12 Upgrades): hole, rims and arrow stay; the arrow never sits above
    the header's bottom; the plate goes above or below the panel where it fits, else hides; Skip hides. The controller is not touched (it still
    sets `setDimHidden` as before).
  - `Ui/Toasts.lua`: while a screen is open the toasts go above its panel (the top bar's free middle counts), else below it, else just under
    its header (clear of both outlines), never over the header; re-placed when a screen opens (`Hud.onModalOpened`) and after each toast.
  - `Ui/ZoneCard.lua`: the odds panel's ZIndex 55 -> 45 (under the screens' layer, still above the event slot).
  - Checked against the open screens: the zone strip and the event banner live in the event slot (ZIndex 40) and the HUD tiles (0), all under
    the screens' layer; the celebrate card layer (70) is above screens on purpose (reward and reveal cards).
- **Steps that point into a screen:** T11 (`bossPanel.upgrade`) and T12 (`upgrades.strength`): P1 rows "own screen keeps its hole, rims and
  arrow", "arrow under the header", "plate clear of the panel or hidden". T13 points at HUD tiles (not into a screen). No other step does.
- **Rows:** P1 (per viewport: 7 screens x T5 world step and T2 screen step, toasts per screen, T11 / T12 own screens, zone odds).
  Before 194 pass / 201 fail; after 395 / 0.

### 2. Rewards, day 7: the SPECIAL tag over "DAY 7"
- **Cause:** the chip hung on the tile's top edge, centred on it (`anchor 0.5, 0.5` at y -2): its lower half covered the DAY 7 label.
- **Fix (`Ui/Rewards.lua`):** the strip gets a band on top (the tag's height, its lift, both outlines in design px, and today's 6 px hop); the
  tag sits wholly above the day-7 tile, 2 px clear of the tile's outline. The strip moves down by the band; tiles keep their own positions.
- **Before (pre-change Rewards from `4980b44`, loaded as a throwaway module):** the tag overlapped DAY 7 vertically by 10.0 / 7.9 / 11.4 / 10.8
  / 15.2 px at the five viewports. **After:** P2 210 / 0 (tag clears the label, sits above the tile, inside the body or the scroll's canvas, in
  all 14 Rewards states).

### 3. Rewards, the claim buttons (the "claim day 1 button")
- **Cause:** gaps were measured from the button FACE, but the 3 px outline is screen px (4 design px on a phone) and the lip hangs 5 under the face:
  - CLAIM DAY n sat `th + 8` above the cards: its lip and outline **overlapped the cards** by 3.0 / 3.8 / 2.5 / 2.7 / 1.1 px (before) at the five
    viewports. This is the manager's "claim day 1 button".
  - the card buttons (CLAIM / JOIN / TRY AGAIN / INVITE) kept 8 design px from the face: 5.0 / 2.9 / 6.4 / 5.8 / 10.2 px from their outline to the
    card's right and bottom edges, short of the kit gap (8 / 5.9 / 9.4 / 8.8 / 13.2 needed); their top touched the sticker row (1 px or less).
- **Fix (`Ui/Rewards.lua`):** `cardGeom()`: the card button sits the kit gap (U.gap) + outline from the card's right edge, under the sticker
  row by the gap + outline; the card is as tall as button + lip + outline + gap; the message line stops the gap + outline before the button.
  CLAIM DAY / the next-reward line: the gap + outline under the tiles (or the days line), and lip + both outlines + gap above the cards.
- **Rows:** P3 in 14 states per viewport (day 1..7 claimable, claimed today with the timer line, group JOIN / CLAIM / TRY AGAIN / pending /
  claimed, invite unavailable, day 7 with everything claimed): four-side gap to the card, no label or sticker touched, CLAIM DAY gap above and
  below, timer line clear of the cards. After 365 / 0 (the place already held this fix when the first P run started; the before numbers above
  are from the pre-change module). ScreensRewards R11 still 250 / 0.

### 4. Shop: the orphaned BOUGHT CASH block and the lone spin card
- **Cause:** the grid put the 4th pack and the bought-cash well (span 2) on one row, the well a bare card-height box with little in it; a
  short last row (the spin card, the 4th pass) started at the first column.
- **Fix (`Ui/Shop.lua`):** every short row is centred (cards in whole design px, so rows centre to the pixel); bought cash is a full-width info
  strip under the packs (icon, title and amount on the left, the explanation wrapped beside it, as tall as its content).
- **Rows:** P4 (new player / Auto Punch owner / restricted): strip spans the full width; every row full or centred. Before 15 / 30, after 45 / 0.

### 5. Pets: the stat badge over the FOLLOW button
- **Cause:** the sticker hung on the portrait's bottom-right corner 8 px outside it, into the right column where the button starts; with the
  text floor on a phone it is wider than the portrait.
- **Fix (`Ui/Pets.lua`):** the badge hangs centred on the portrait's bottom edge, inside the portrait's column. Where its words on one line are
  wider than the portrait allows (the text floor makes them wider on a phone; at the badge's size 20 most are), they break at the first space
  onto two lines ("1.5x" over "DAMAGE"), the badge sits 10 px higher and the column stays the portrait's width (a first version widened the
  column instead: the pet names were then cut at 640 x 300, TextFit T1, and the last card no longer fitted the short window, ReleaseUi U6).
  The column gap is the old 8 px while the badge fits the portrait, the kit gap + outline if one ever widens it. Card bottom: lip + outline + 1
  under the button (the button crossed the card's bottom by 1 px at 640 x 300); the canvas keeps the outline room under the last card.
- **Check row changed (same words, not loosened):** ScreensPets "benefit in plain words, on a tilted sticker" now compares the words with the
  line break read as a space.
- **Rows:** P5 (owned/following and none owned): no badge over a button of its card; badge inside its card and the scroller. Before 0 / 20,
  after 20 / 0. Say so to the manager: the badges are now two-line stamps on the picture's bottom edge.

### 6. The REBIRTH tile "does nothing" during the tutorial
- **Not reproduced in code.** A play probe (fresh profile, SaveOff, AgentGuard, TutorialReset, then TutorialStep 5, removed after): at T5 the
  Rebirth tile is visible, `PlayerGui:GetGuiObjectsAtPosition` at its centre finds only the overlay's Vignette (a Frame, not Active) above the
  tile's Face, and `Rebirth.toggle()` opens the screen. Edit-mode at 839 x 390 (mouse and touch): no Huss hit area or other button over it.
  The cause of the silent tap is unknown (a real click was not possible: computer use is the orchestrator's).
- **Safety net (`Ui/Hud.lua`):** a screen tile (shop, upgrades, pets, rebirth, settings, rewards) whose press leaves no screen open after 0.35 s
  (when none was open before) shakes and shows a warn toast in the skin's words (`Names.ui.reasons.restricted`, "Not right now."); counted in
  `Hud.silentTaps`. Every other tile at each tutorial step: no gate in code stops them (Upgrades, Pets, Shop, Settings, Rewards open from their
  tile; the T13 tiles are only pointed at). BOOK does not exist yet.
- **Rows:** P6 (a tile that opens nothing shakes and says why; the REBIRTH tile opens its screen with no extra toast). Before 5 / 10, after 15 / 0.
- **Still to see on screen:** click REBIRTH at T1..T13 at 839 x 390; if it is silent there, the toast now says "Not right now." and the
  `Hud.silentTaps` count goes up: tell me the step.

### 7. The generic overlap row (P7)
In every screen and state the P rows drive (HUD; Rewards 14 states; Shop 3; Pets 2; Boss, Upgrades, Spin, Bag, Settings at 0 % and mixed,
Rebirth ready / not ready, RebirthConfirm, StarterOffer, Offline, DropConfirm), at 5 viewports: no two interactive elements (Kit buttons with
lip and outline, the X, toggles, slider tracks with their knob) overlap; no button crosses the outlined card or panel it sits on.
**Found (before), all fixed:**
- **Settings, every viewport:** the slider knob (26 wide + outline) at 0 % / 100 % hung over the "-" / "+" step buttons. Fix: the track is inset
  in its touch row by half the knob + outline; the drag maps to the track (`Ui/Settings.lua`).
- **Boss panel, 640 x 300:** UPGRADE's lip and outline reached PICK UP and SELL by 1 px. Fix: the row gap is lip + both outlines + 4 (never under
  12); the cap line starts under UPGRADE's lip (`Ui/BossPanel.lua`).
- **Pets, 640 x 300:** FOLLOW / BUY crossed the card's bottom edge by 1 px (see item 5).
- **Rewards:** none once item 3 was in (the CLAIM DAY / cards overlap was the one the manager saw).
P7: before 312 / 8, after 320 / 0.

## Check results (edit mode, after a sync each time; lock `gui-playfix`)
Repo scans after: check_guard 261 / 0 without the guard, check_skin 0 hits, check_labels 0, check_assets 0 missing, check_streaming 0,
check_analytics 0 problems, check_nosteal 1 hit (the known comment line `studio/BuildPlots.lua:197`, not this task's).
Workspace attributes at the end: `HussForBosses` only (cleared others' leftovers: HFB_SaveOff, HFB_AgentGuard, ScreensFightRun, HFB_WorldHubLog).
The play probe and the throwaway Rewards module were removed. Nothing saved, committed, pushed or uploaded.
| Check | Before | After |
|---|---|---|
| ReleasePlaytest (new, P1..P7) | 1101 / 269 (partly new code: Rewards was already synced) | **1370 / 0** (P1 395/0, P2 210/0, P3 365/0, P4 45/0, P5 20/0, P6 15/0, P7 320/0) |
| ReleaseUi | | 430 / 0 (a mid-run 429 / 1, U6 Pets at 640 x 300: the last card did not fit the short window whole; fixed, see item 5) |
| ScreensRewards | | 250 / 0 |
| ScreensPets | | 434 / 0 (one row changed, see item 5) |
| ScreensTutorial | | 6075 / 0 (mid-run: "hide clears every frame" failed on the new PlateWrap holder; hide() now hides it) |
| TextFit | | 1121 / 0 (mid-run: pet names cut at 640 x 300 while the badge widened the column; fixed, see item 5) |
| UiLook | | 376 / 0 |
| UiKit | | 505 / 0 |
| ScreensA | | 2935 / 0 (one run had 1 FAIL in N12 "a short hold (0.3 s) sells nothing", a timing row in Confirm, untouched here; passed on the rerun) |
| ScreensB | | 990 / 0 |
| ScreensC | | 5175 / 0 |
| ScreensM6 | | 365 / 0 |
| ScreensEvent | | 392 / 0 |
| ScreensFight | | 506 / 0 |
| ScreensZoneCard | | 872 / 0 |
| ScreensW5 | | 126 / 0 |
| HudViews | | 287 / 0 |
| ContractM6 | | 42 / 0 |
| UiFun | | 114 / 0 (1 known UNVERIFIED) |
| ScreensUp (alone) | | 5 FAIL "HUD slot shows the affordable badge" at 5 viewports: the known order-dependent row (`m6-text-transparent.md`, `release-ui-fixes.md`), run after a sync but in the same Studio session as the others |

## On-screen list for the orchestrator (UNVERIFIED until looked at)
1. Fresh profile at 839 x 390 and 640 x 300: at T2 and at T5 ("GO BEAT THE BAG BRUTE!") open Rewards, Shop, Upgrades, Pets, Settings, Rebirth:
   no white plate, progress bar, arrow, ring or Skip over the screen; the titles read whole; close it: the plate and Skip come back.
2. T11 (tap the placed boss) and T12 (UPGRADES): the ring and arrow on UPGRADE / the strength row; the arrow below the header; the plate above /
   below the panel or gone; the title and the X readable.
3. A toast while a screen is open (buy an upgrade with too little cash): it sits above the panel (in the top bar's middle) or under the header,
   never over the title or the X.
4. Rewards: day 1 claimable: CLAIM DAY 1 has a clear gap above the JOIN THE GROUP / INVITE cards; the cards' buttons have a gap on the right and
   bottom; the green SPECIAL tag sits above the day-7 tile, DAY 7 fully readable (also with day 7 as today).
5. Shop: scroll down: under the four packs a full-width BOUGHT CASH strip; the lone 4th pass card and the Lucky Boss Spin card centred.
6. Pets: each badge (2x POWER, 1.25x SPEED, 1.5x DAMAGE ...) hangs under the picture, clear of FOLLOW / FOLLOWING / BUY; scroll to the end
   at 640 x 300: the last card whole.
7. Settings: drag music to 0 and effects to 100: the knob stays clear of "-" and "+".
8. REBIRTH tile at every tutorial step (T1..T13): it opens the screen, or shakes with "Not right now." Say which step if it is the toast.

## Not run / not seen
- No real click, no device emulator, no screenshot (computer use is the main session's).
- TutorialLive (play-session tutorial probe) not rerun: its "plate" rows may now see `snapshot().plate == nil` while T11 / T12's own screen is
  open on a phone (the plate hides where it has no room). Read the plate row there as expected if so.
- The toast's fallback place (under the header, over the top of the body) covers part of a screen's body for its 2.6 s where neither above nor
  below the panel has room (edit mode has no top bar, so the checks see this case; a live phone has the top bar's middle).
