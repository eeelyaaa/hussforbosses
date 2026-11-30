# M6-TXT: text-only lines are transparent, and the Rewards card buttons get a gap (gui-designer gui-m6text, 2026-11-30)

The manager, 2026-11-30: "also one thing I noticed on the UI's where it's just text. the text has a background color, and that ends up covering up
the studs. i think if something is just text it should be transparent." Second ask (relayed): "also check the buttons in the rewards UI the bottom of
buttons touches the bottom border of cards in a few places. it should have a small gap." And "keep patch": `Kit.clearUnder` is untouched.
Decisions: `TEAM CALL M6-TXT-1..3` in `decisions.md`. Scope: the first list ("text on a filled box") of `m6-zone-strip.md` only.

## The change, in one place
- `Kit.Bare(parent, p)` (new, `Ui/Kit.lua`): a transparent holder with the same size and position the well had: no fill, no outline, no tile, no inset;
  attribute `TextBare = true`. `Kit.Well(parent, { bare = true, ... })` returns it, so a call site changes by one word.
- The words in it are `Kit.Text`'s default: white, the kit's ink outline (`U.textOutlinePx`), the heavy face. The ink outline reads on any panel colour.
  Heavy face, not body: the body face on studs is what TextFit T3 forbids; outlined text is the kit's heavy face anyway (as ZoneCard's labels).
- `Hud.textBox` is bare by default (`p.well = true` keeps the old white well with plain ink body text, for a caller that needs the fill; none does now).
- The audits know bare boxes: `Kit.textAudit`'s "hidden text in a small scroll" still covers a `Scroll` inside a bare box (it only looked inside text wells).
- The M5 W5 plate under glyphs (`Kit.clearUnder`, "TextClear") is untouched: a label inside a bare box sits on the panel's studs, so it gets that patch
  like any other outlined label there (TextFit T6 "no stud tile under any glyph" still passes: 0 bare). Nothing about T6 or S11 changed.

## Per item
| Item | Result |
|---|---|
| `Hud.textBox` (`Hud.lua:519`) used by `Confirm.lua:110` ConfirmText, `EventBanner.lua:657` CardText, `Rebirth.lua:126` ConfirmText | CHANGED, in the helper. The three callers measured their box height with the body face; now the heavy face (`Kit.measure(..., false)`), so nothing overflows (the heavy face is wider, boxes a line taller where needed) |
| `Rebirth.lua:249` NotReady | LEFT: not just text, the well holds the locked icon beside the line |
| `Rewards.lua:347` AmountWell (a day tile's amount) | CHANGED (bare, white outlined). The tile colour (today green, claimed, last tile blue) is the tile's, not the well's. The line now uses the tile's width (box `1,-6`, label full) because outlined heavy text is wider than the Bold text on a well: "2x 15m" was cut at 640 x 300 (ScreensRewards R8) |
| `Rewards.lua:548` NextWell ("Next reward in ...") | CHANGED |
| `Rewards.lua:715` MessageWell (group / invite card text) | CHANGED; `messageWell` measures with the heavy face |
| `Shop.lua:288` NameWell (banner name on the gold plate) | CHANGED (white outlined name on the gold) |
| `StarterOffer.lua:42` TitleWell | CHANGED: outlined white title straight on the header (strong stroke, as `Kit.Header`). This reverses the M5 look review M5 note ("never white outlined text on the header's studs"); the manager's newer rule wins; ScreensW5 W6 rewritten for it (see below) |
| `Tutorial.lua:835` Well (the skip-confirm question on the confirm panel) | CHANGED |
| `Kit.lua:1917` `Kit.SectionHeader` | LEFT: the only user is the Upgrades screen, where the strip's colour is the group's accent (`Upgrades.lua:633-640` sets it; UiFun "group strip carries its accent"; the rows' blocks and NEXT numbers share it). Colour carries meaning, so it is a third-list item. If the manager wants the strip gone anyway: bare strip with the heading in the accent colour is a one-function change |
| `Kit.lua:2773` celebrate BigWell | CHANGED: the number and its sub line are bare. The number keeps `bigColor` (its meaning) with the ink outline; before, a colour that failed on white turned the whole well that colour and the number white. The sub line is white outlined. Default `bigColor` is white now (ink on an ink outline would vanish) |
| `FunShow.lua:92` (demo rows), `:142` (number demo, coloured numbers), `:151` (MAX tag + crown icon) | LEFT: FunShow is the dev showcase of the kit's pieces (opened by a test hook, never in a player flow); `:92` demonstrates `Kit.Well` itself, `:142` shows coloured numbers on a white ground, `:151` holds an icon |

## Rewards card buttons (second ask)
Cause: a `Kit.Button`'s lip hangs `U.lipPx` (5) below its face and the cards were 112 tall with the button at y 62, height 44: the lip ended 1 px from the
card's bottom edge (0.7 to 1.6 screen px at the five viewports). Fix (`Rewards.lua`): `CARD_H = 62 + 44 + U.lipPx + U.gap` = 119, i.e. the button's top, height,
lip, and the kit's own gap (`U.gap` 8, the same 8 the emblem and the button already keep to the card's other edges). No new number. The Group and
Invite cards are the only cards with buttons; the daily CLAIM button is in the body (its row already ends `+ 8`), the day tiles hold none.
Side gaps were already 8 (right) and far more (left); the check measures them too.

Other screens, same pattern (NOT fixed, unmeasured; listed for the orchestrator): `Shop.lua:136` `cardH()` ends `thH() + 10`, so the Buy button's lip leaves
5 px to the card edge (below the kit's 8) for every shop card, button at `Shop.lua:159`; `Pets.lua:377` Follow button in a pet card (placement `by`, check the
card height there); `BagPanel.lua:83` / `:153` and `Settings.lua:88` centre their button with `-2` and are not near an edge.

## Checks (studio lock held, edit mode; sync, then run; nothing saved)
New or changed rows (they failed before and pass after):
| Row | Where | Before | After |
|---|---|---|---|
| T7 text-only lines are bare boxes; a bare box has no fill / outline / tile / inset; its words carry the ink outline and are 4.5:1 or better against it; no filled frame between a bare word and the studs | `checks/TextFit.lua` (every screen, 4 viewports) | **16 FAIL** (Confirm, RebirthConfirm, Shop banner, Starter offer, 4 viewports each) | 0 FAIL |
| R11 every button in the Group and Invite cards keeps `U.gap` to the card's bottom and side edges | `checks/ScreensRewards.lua` (now 5 viewports, 1920 x 1080 added) | **5 FAIL** (bottom 0.7 to 1.6 px, needs 5.9 to 13.2) | 0 FAIL |
| R12 the seven amounts and any next-reward / message line are bare, white, outlined | `checks/ScreensRewards.lua` | **10 FAIL** | 0 FAIL |
| M6 TXT the event card text is bare, outlined white | `checks/ScreensEvent.lua` E6 | **4 FAIL** | 0 FAIL |
| M6 TXT the skip question is bare, outlined white | `checks/ScreensTutorial.lua` | **4 FAIL** | 0 FAIL |
| W6 the Starter title has no box, white with the ink outline (rewritten from "white text well, ink") | `checks/ScreensW5.lua` | **2 FAIL** | 0 FAIL |
"Before" = the same checks run on the files of commit 9adff57 (the UI before this task). The old W6 asserted the old look (white text well); it is replaced
by the stricter opposite (no box, outlined white), which is the rule change, not a loosening.

Text wells counted by TextFit (a drop is expected): **583 -> about 565** (16 bare boxes in the TextFit screens; the rest of the difference is the shared run's
other screens). Rewards, event card, tutorial and celebrate wells are outside TextFit and are counted by their own rows above.

Reruns after the change (final state): see "Final results" below.

## On-screen list for the orchestrator (UNVERIFIED until looked at)
Words white with an ink outline straight on the panel colour (this is the only thing that can read worse than before: long wrapped sentences in the heavy face):
1. Sell confirm (tap a boss for sale in the base, 874 x 402 and 640 x 300): the text beside the boss picture on the grey panel; the TextClear patch sits under the words.
2. Rebirth confirm (640 x 300 scrolls): the long paragraph in white outlined heavy; read it for weight and line count.
3. Event card (tap the Titan / Rush banner): the paragraph on the panel.
4. Rewards, 874 x 402 and 640 x 300: the seven tile amounts ("2x 15m" on the grey, "+$..." on the green today tile, blue / teal last tile), the "Next reward in" line, the Group and Invite card messages; and the new 7 px taller Group and Invite cards: a clear gap under JOIN / INVITE.
5. Shop featured banner: the name in white on the gold plate (contrast of white on gold with the outline).
6. Starter offer header: the title straight on the header.
7. Tutorial skip confirm (tap Skip): the question on the panel.
8. A celebrate card (claim a reward): the big number in its colour with an ink outline, the sub line in white.

## Final results (final code, edit mode, after one sync)
TextFit 1121 PASS / 0 FAIL (T7 included; text wells 583 before this task, 567 now in the same screens: 16 fewer); ScreensA 3082/0; ScreensB 990/0; ScreensC 5175/0;
ScreensM6 309/0; ScreensTutorial 6065/0 (+4 rows); ScreensZoneCard 872/0; UiLook 376/0; ScreensRewards 250/0 (R11, R12, five viewports); ScreensEvent 392/0;
ScreensW5 166/0; UiFun 114/0 (1 known UNVERIFIED: the Upgrades open pop); UiKit 505/0; ContractM6 42/0. Repo scans: check_skin, check_guard, check_labels,
check_assets, check_nosteal, check_streaming, check_analytics: 0 problems.
ScreensUp: 3065 PASS / 0 FAIL when run alone (before this change on the 9adff57 files, and after). Run in one session right after ScreensA/B/C it fails 10 rows
(the "mult NOW -> NEXT x2 | x2.1" row and the "HUD slot shows the affordable badge" row, at all five viewports): order-dependent state left by the earlier checks,
not text or button related (the same rows pass alone with this change). Worth a look by whoever owns ScreensUp / Alerts.
Edit mode only; no play run, nothing saved, no upload, no commit. The orchestrator committed (aafa0b7) while this task ran, so the first half of these changes
(wells) is already in HEAD and the second half (the Rewards card height, the amount width, the checks) is uncommitted. Workspace attributes left as `HussForBosses` only.
