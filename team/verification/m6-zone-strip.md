# M6-ZS: the zone strip and the first-visit odds panel (gui-designer gui-m6zone, opus, 2026-11-30)

The manager, 2026-11-30 (second ask after N13): "again for the zones UI. we should redesign it! make it smaller thing on the top or
something. maybe percentages appear in bottom right of screen fro anyone interested in that. only on first visit."
Decisions: `TEAM CALL M6-ZS-1..6` in `decisions.md`. (The brief called this N12; the playtest note is N13. N12 is boss selling.)

## What was built
- **Mockup** (FigCraft, not waited on for approval, as briefed): `requirements/m6-zone-strip/zone-strip.figcraft`, exported
  `phone-874x402-first-visit.png`, `phone-874x402-repeat-visit.png`, `desktop-1280x720-first-visit.png` beside it. Opened in the FigCraft app.
- **`Ui/ZoneCard.lua` rewritten** (same module name and API, so Main.client, EventBanner, ContractM5 are untouched):
  - `ZoneStrip`, top centre in the event slot: plate-blue studded strip, zone icon sticker off the left edge, zone name, hazard as an
    alarm-orange tag (hazard icon + name), "Bosses from X Power" + "You: Y" in the difficulty colour (plain outlined text since M6-ZS-7). NEW ZONE! (text) and the
    RARE RUSH / TITAN icons on its top edge. One or two rows; 286 x 57 design px at 874 x 402 (the old card was 350 x ~185-230).
  - `ZoneOdds`, the six tier chips with the zone's odds + the visitors line, first visit only, placed by a keep-out search
    nearest the bottom right (TEAM CALL M6-ZS-5).
  - No button, no dim, nothing `Active`; the old card's tap layer, ribbon panel, compact/owed banner logic are gone.
  - Motion from the kit: `Config.UiFun.TOAST` (0.15 s Back Out in, 0.12 s Quad In out); chips stagger in. Holds: strip
    `CARD_FIRST_S` 4 s / `CARD_REPEAT_S` 2 s, panel `ODDS_HOLD_S` 6 s (new key in `Config.Zones.M5`).
  - The poll moves the panel off the Huss button / hold bar if they come up under it (or lets it go), and moves the strip under the
    tutorial plate if that comes down over it.
- Nothing else opened the old card (no HUD button, no gate prompt): only `Zones.Entered` and the `HFB_ZoneCardShow` hook.

## First-visit rule and where the flag lives
- Odds panel: **first visit of each zone only.** The flag already existed: the saved per-zone list `zonesSeen` in the player record
  (`Data/Schema.lua` default `{}`, migrated in `Data/Migrations.lua`, written only by `Systems/Zones.checkEntered` under the
  "Zones" claim, kept on rebirth via `Config/Rebirth`). The server decides `first` and sends `odds` only then, so it survives
  rejoining. No new field, no new remote, no client-trusted flag.
- Strip: **every entry**; the first is two rows with the hazard (4 s), a repeat is one line without the hazard (2 s).
- Tutorial: a first entry while the tutorial holds is dropped (as M5's friction F5), its odds owed to the zone's next entry in the
  session (client memory; lost if the player leaves first).

## Placement measured (edit mode, design px; Studio's top bar inset is 0 in edit mode, see "Open")
| Viewport | Strip | Odds, button hidden (a gate crossing) | Odds, Huss button up |
|---|---|---|---|
| 874 x 402 | (294,10)-(580,67) | bottomRight, words 3 cols + visitors beside, (212,334)-(760,396) | aboveHuss, (224,68)-(772,130) |
| 640 x 300 | (261,14)-(613,73) | bottomRight, words 2 cols + visitors below, (341,290)-(716,403) | bottomRight, colour + percent only, (325,293)-(524,403) |
| 1024 x 768 | (294,9)-(580,66) | bottomRight, (227,586)-(775,648) | aboveHuss, (223,321)-(771,383) |
| 1280 x 720 | (439,10)-(726,67) | bottomRight, (511,587)-(1059,649) | bottomRight, (335,587)-(883,649) |
| 1920 x 1080 | (439,7)-(726,64) | bottomRight, (547,587)-(1095,649) | bottomRight, (367,587)-(915,649) |

On phones with the Huss button up, the bottom right is taken by the button's ring holder and the jump button: the panel goes just
above the Huss button (874 x 402) or to the bottom left of it with colour-only chips (640 x 300).

## Checks (studio lock held, edit mode, after a sync; StartAtReviewLine left true, no play mode run)
| Check | Before (old card, HEAD f8d46e4 ZoneCard.lua) | After |
|---|---|---|
| `checks/ScreensZoneCard.lua` (rewritten, S1..S13, 5 viewports) | 381 PASS, **121 FAIL** (no ZoneStrip, tap layer, no odds panel, card compact with the button up, not under the tutorial plate, string cut "Bosses from 25 Power" at 640 x 300) | **862 PASS, 0 FAIL**; 872 / 0 after M6-ZS-7 (S2b added) |
| `checks/ScreensM6.lua` (+ M9: strip and panel clear both columns, the Sell column and the Huss button) | not run on the old card (M9's first row needs a ZoneStrip) | **309 PASS, 0 FAIL** |
| `checks/TextFit.lua` (+ zone 4 and 6 strip and panel, rush + titan, T1..T6 at 4 viewports) | not run on the old card | **741 PASS, 0 FAIL** (same total as a run in the console from before my run; the pets agent ran TextFit while holding the lock after my edit, so that run likely already had these rows) |
| `checks/ContractM6.lua` | | 42 PASS, 0 FAIL |
| `checks/ContractM5.lua` (ZoneCard API stub F9) | | 56 PASS, 0 FAIL |
| `tools/check_skin.py`, `check_guard.py`, `check_labels.py`, `check_assets.py`, `check_nosteal.py`, `check_streaming.py`, `check_analytics.py` | 0 problems | 0 problems |

ScreensZoneCard rows: S1 strip shows, kind, at most two rows, holds name/hazard/Power/You, no chip in it, hold; S2 nothing tappable,
nothing over 70% wide or 40% tall; S3 panel on first entry, six chips + visitors, at the bottom right, holds longer; S4 both clear of
counters, both columns, Sell, save chip, Huss holder, hold bar, jump, thumbstick and each other, inside the screen; S4b same with the
button up; S4c the button comes up under the panel: moved off it; S5 repeat: one line, shorter, no hazard, NO odds; S6 under the
tutorial plate; S7 tutorial holds: nothing, odds owed, next entry shows them; S8 never over a fight; S9 one zone at a time; S10 the
walk and the debounce; S11 every zone with rush + titan: no cut text, studded, no stud under a glyph, no text under the floor;
S12 garbage; S13 real time: the strip leaves after its hold, the panel after its own, then nothing is left.
`HudViews.lua` was not changed: it is the HUD's own views; the zone pieces' overlap rows live in ScreensZoneCard and ScreensM6 M9.
`HudColumnsProbe.client.lua` now reports the `ZoneStrip` and `ZoneOdds` rects (not run: it is a play-mode probe).

## On-screen list for the orchestrator (UNVERIFIED until looked at)
Set `HFB_ZoneCardShow` to `4` (first visit) and later `2:repeat`, in play mode, at each size:
1. 874 x 402 phone, landscape: the strip top centre below Roblox's top bar, clear of the Power/cash plates and the right slot column;
   the odds panel under the Huss button, left of the jump button. Text readable on the Ice Blocks blue. Strip leaves after ~4 s, panel ~6 s.
2. 640 x 300 small phone: the strip fits between the plates and the right column; the panel at the bottom right (two columns of
   words); nothing over the thumbstick. Then stand at the bag (Huss button up) and walk through a gate: the panel's spot and the
   colour-only chips.
3. 1024 x 768 tablet and 1280 x 720 desktop: strip top centre, panel bottom right left of the Huss button.
4. A real first walk into a zone after the tutorial (stand-in profile): strip + panel; walk out and in after 20 s: strip only, one line.
5. Live top bar: in play mode the strip sits lower (TopbarInset ~58 px): with the Huss button up at 874 x 402 the "above the Huss
   button" spot may not fit under the strip; check the panel then goes elsewhere or is skipped, never over the button.
6. Feel: the slide in/out and the zone_card sound once; the chips' stagger.

## The manager's text rule (2026-11-30), applied here (TEAM CALL M6-ZS-7)
Relayed: "mockups of zone strip look good" and "if something is just text it should be transparent". Applied to the strip and
the panel: "You: Y" (was an ink tag), NEW ZONE! (was a white tag) and the visitors line (was a white well) are now outlined labels
straight on the studded surface (white, or the difficulty colour for You, with the kit's ink text stroke). The mockup was
updated to match and re-exported; built otherwise as drawn. New row S2b in ScreensZoneCard (no filled frame between those labels
and the surface). Rerun: ScreensZoneCard **872 PASS, 0 FAIL**; ScreensM6 309/0; TextFit 741/0 (text wells 607 -> 583: the
zone panels' visitors wells are gone, which also shows TextFit's zone rows run); check_skin and check_guard clean.
Kept as they are (carry meaning, not "just text"): the hazard tag (alarm orange = warning, with the hazard icon) and the six
rarity chips (tier colour). Question below.

Possible conflict to settle (not changed): `Kit.Text` calls `Kit.clearUnder` on every label on a studded surface (M5 W5, the
manager's M5 P4 "stud textures ... overlap ... where there is the text"; checked by TextFit T6 and S11 "no stud under a glyph").
It lays a plain patch of the surface colour under the glyphs, so the studs disappear behind the words. That patch may be what the
manager now sees as "the text has a background color ... covering up the studs". Removing it would undo an earlier manager rule
and loosen two checks, so it needs the manager's call.

### Follow-up list for the orchestrator: text-only elements on a filled box (from a grep of `Kit.Well`, `Hud.textBox`,
### `textWell = true` in `src/StarterPlayer/StarterPlayerScripts/Ui/`; each needs a look before changing)
Text only (candidates for "transparent"):
- `Ui/Hud.lua:519-520` `Hud.textBox`: white well behind wrapped text, used by `Ui/Confirm.lua:110` (ConfirmText),
  `Ui/EventBanner.lua:657` (CardText), `Ui/Rebirth.lua:126` (ConfirmText)
- `Ui/Rebirth.lua:249` NotReady well (the "not ready" line)
- `Ui/Rewards.lua:347` AmountWell (a day tile's cash amount), `Ui/Rewards.lua:548` NextWell (the "next reward" line),
  `Ui/Rewards.lua:715` MessageWell (group / invite card text)
- `Ui/Shop.lua:288` NameWell (the item name on a shop banner)
- `Ui/StarterOffer.lua:42` TitleWell (the title in the header)
- `Ui/Tutorial.lua:835` Well (the tutorial reward card's text)
- `Ui/Kit.lua:1917-1919` `Kit.SectionHeader` (plate-blue strip behind a header word)
- `Ui/Kit.lua:2773` the celebrate card's BigWell (the big number / line)
- `Ui/FunShow.lua:92`, `:142`, `:151` (the fun showcase wells; a check / showcase screen)
Mixed rows (text plus icons or buttons; the row box groups them, decide per row):
- `Ui/BagPanel.lua:60` Row and `:124` BagHero; `Ui/Upgrades.lua:511` Row_<track> and `:593`; `Ui/Kit.lua:2009-2011` `Kit.Row`;
  `Ui/Rebirth.lua:208` the three Column wells
Not text-only (pictures): `Ui/Kit.lua:2041` card Portrait well, `Ui/Kit.lua:2743` celebrate Picture, `Ui/Rewards.lua:687` EmblemWell.
The old zone card's "Bosses from 25K Power" well and visitors well (`git show f8d46e4:src/StarterPlayer/StarterPlayerScripts/Ui/ZoneCard.lua`,
lines 382 and 440) are gone with this redesign.

### Question (not changed): colour that carries meaning, and real buttons
- Rarity / tier chips `Ui/Kit.lua:1767-1770` `Kit.Chip` (zone odds, boss cards, fight plate), `Kit.RarityTag` (`:1964`), the gold
  BOUGHT tag `Kit.Tag` (`:1783`)
- The hazard tag in the strip (`Ui/ZoneCard.lua`, `mkTag` HazardTag, alarm orange)
- The NOT SAVING chip `Ui/Hud.lua:880` (alarm orange), the "!" badge `Ui/Kit.lua:1980`, the Huss let-go tag `Ui/HussButton.lua:371`
- The input glyph plate `Ui/Kit.lua:2956`, the progress bar back `Ui/Kit.lua:2075` (text on a bar)
- The tutorial speech plate `Ui/Tutorial.lua:768` and goal chip `:789` (over the world, not over studs)
- Every `Kit.Button` (real buttons keep their face)

## Open / not run
- Not looked at on screen; no play-mode run (StartAtReviewLine untouched, still true).
- Live TopbarInset (play mode) moves the strip down ~58 screen px; the edit-mode placement table is with inset 0.
- With the button up on the small phone the panel shows tier colour + percent only (no words): a Look question for the art-director.
- Toasts (bottom centre, short) may draw over the panel at 874 x 402; not treated as a keep-out.
- Owed odds after the tutorial last only for the session (TEAM CALL M6-ZS-4).
- Friction pass: the strip is read-only and short; nothing to tap. Feel pass (animator-vfx, audio-specialist): reuse of the toast
  slide and `zone_card` sound; no new sound needed. Look pass (art-director): not run.
