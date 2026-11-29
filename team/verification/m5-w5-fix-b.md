# M5 W5-FIX-B: UI fixes (gui-designer, sonnet, 2026-11-29)

Base 651f35c plus the uncommitted TUT-FIX-2 tree (not undone: its queue, its `Kit` line and its Tutorial overlay changes stand). **Code and check rows only: no Studio, no lock, no sync, nothing run.** No Luau parser outside Studio: every edited region was re-read for syntax. G5 runs everything below. Nothing committed.

Inputs: `audits/m5-look-review.md` (MUST fixes), `audits/m5-friction.md` (#1, #2, #6, #7), `verification/m5-uf2-fun-screens-b.md` (corner icon, `Kit.tilt`), `requirements/m5-fight-rules-2.md` and the scripter's `Fight.State` fields (`endsAt`, `timeLimitS`, `timeLeft`, `clockHint`, loss reason `time`; read from `Config/Fight.lua` and `Systems/Fight.lua` in the tree: `verification/m5-w5-fix-a.md` did not exist yet).

## 1. What changed

| File | Change |
|---|---|
| `Ui/Kit.lua` (unfrozen for this task) | `Kit.clearUnder(label)`, `Kit.clearOf`, `Kit.clearSweep`, `Kit.glyphRect`, `Kit.studUnderText(root)`, `Kit.contrastless`; `Kit.Text` calls `clearUnder`; `Kit.Scale` sweeps every label added under its root (deferred); `Kit.studAudit(root, true)` gains `underText`, `layoutSkipped`, `underChecked`, `underPatched`. Header, SectionHeader, Button, Counter and every card name reach it through `Kit.Text`. `Kit.tilt` untouched (see 5). |
| `Skins/brickbrawl/Tokens.lua`, `Skins/stub/Tokens.lua` | `iconBtnIconPx` 32 -> 40 |
| `Ui/Hud.lua` | `SLOT_ICON.pets = "pets"` |
| `Ui/StarterOffer.lua` | title in a white text well (caps, ink, `type.name`) on the header, the modal's own title hidden; OWNED = green tilted tag, never a button |
| `Ui/FightOverlay.lua` | the clock plate, the TIME! stamp, `setClock / clearClock / clockUpdate / clockState / clockShowing / timeUp / timeUpShowing`, seam `FightOverlay._now`; reads `Fight.State` itself (read-only) for the time loss |
| `Ui/Toasts.lua` | the time-loss toast; no "Too strong" in the tutorial when the Power was enough; toasts drop below the clock |
| `Controllers/Tutorial.lua` | `showNextGoal`, `enoughPower`, `counterLost` line, `Ui.setDimHidden` from the poll, the end-of-tutorial goal flag (queue-aware: after the held screens) |
| `Ui/Tutorial.lua` | `setDimHidden`, `dimHidden` (dim, vignette, rims, arrow, pointer off; plate stays) |
| `Ui/Alerts.lua`, `Ui/Upgrades.lua` | `Alerts.members`; Upgrades reports its affordable `track:level` keys |
| `Ui/ScreenFun.lua` | the corner icon's hang is clamped to the room under Roblox's top bar |
| `Skins/brickbrawl/Names.lua`, `Skins/stub/Names.lua` | `tutorial.counter`, `counterRetry`, `counterLost` (new), `fightBack.letGo` "Tap or let go!", `toasts.nextGoal / clockHurry / timeUp` (new), `fightClock.timeUp / secs` (new). Same keys in both skins |
| Checks | `UiLook` S6, `TextFit` T6, `ScreensFight` F8 + F11, `ScreensEvent` E9, `ScreensRewards` R8, `ScreensZoneCard` Z6, `ScreensTutorial` W5 rows, **new `ScreensW5.lua`** (W1-W7) |

Repo scans after the edits: `check_guard` 0 without the guard, `check_skin` 0 hits, `check_streaming` 0, `check_labels` 0 problems, `check_nosteal` 0 hits, `check_assets` 280 ids, 0 missing.

## 2. How the stud fix works (and why it cannot drop a button below the UiLook threshold)
- A solid Frame `TextClear` (no stroke, so `Kit.studAudit` does not count it as a surface), a sibling of the label, between the stud tile and the text in ZIndex. Colour = the surface's own fill (follows hover, press, disabled, a toast's fade). Rect = the label's `TextBounds` + the outline's thickness + **2 px** each side (the orchestrator's number; the review said 8 px / 3 px), clamped to the label's box; inside an AutomaticSize surface (counter, chip, toast) it stays inside the label's own box so the surface does not grow. Corner = kit radius - 1.
- The stud layer itself is untouched: same alpha, tile size and cover, so S2 (`alpha >= 0.30`, tile >= 14 px, covers the face) reads what it read before. Studs stay on every frame, margin and button body.
- Labels in a text well, a solid fill or a hole get nothing. A label in a **list layout** cannot take a sibling: one auto-sizing in X wears the fill on its own background (`SelfClear`; the fight plate's boss name and band word), any other is listed in `layoutSkipped` and fails the S6 row. **Expect G5 to find a few of those**: build them by hand (a transparent holder frame around the label) and re-run.
- If the label shares the tile's ZIndex (a direct child of the surface at the default 1) the label is raised to tile + 2 and the patch sits at tile + 1.

## 3. The G5 runs (edit mode unless noted; sync first)
Expected: every row 0 FAIL. New row counts are unknown until the first run; `TextFit` 0 cut at 874x402, 640x300 and desktop is the bar.

| Run | What it proves | Expect |
|---|---|---|
| `checks/ScreensW5.lua` (NEW; add `{ id = "edit:ScreensW5", file = "checks/ScreensW5.lua" }` after `edit:BagBoss` in `studio/checks/GateData.lua`: not my file this wave) | W1 Names parity and the audit's words; W2 Pets tile = `Icons.pets` at 40 px (60-85% of the face); W3 patches on a button word, header title and counter number (rect, colour, ZIndex between tile and text, stud alpha unchanged, follows disabled / enabled / new text, none in a text well, auto-X label in a layout wears the fill), `studAudit` finds no bare glyph; W4 the toast text from Config + skin; W5 the corner icon vs the top bar at 4 sizes; W6 the Starter title well (SKIP, printed, if the offer cannot open in edit mode); W7 the badge re-arm | 0 FAIL |
| `checks/ScreensFight.lua` | F11: no clock without `endsAt`; calm / warning at 10 / urgent at 5 (ring when reduced, none in motion) / TIME!; one tick a second; clock clear of the hold bar, Huss button, its ring, the LET GO tag, Run and the event slot at 874x402, 640x300, 1024x768, 1280x720; a toast below it; the stamp outlives the plate and is clear of the Huss button and the bar; stud audit, text fit, 14 px on the drawn clock; F8 now has the S6 row | 0 FAIL |
| `checks/UiLook.lua` | S6 on the HUD and the five screens at five sizes; S2 threshold unchanged (min alpha line); S3 slot faces with the 40 px icons | 0 FAIL |
| `checks/TextFit.lua` | 0 cut at 874x402, 640x300, desktop with the longer counter lines, the toast, the clock; T6 on every screen it builds | 0 FAIL |
| `ScreensTutorial`, `ScreensRewards`, `ScreensEvent`, `ScreensZoneCard`, `HudViews`, `UiFun`, `UiKit`, `ScreensUp`, `ScreensPets`, `ScreensA/B/C` | every existing Screens* check keeps passing; the new `Kit.Text` patch must not change a layout row | 0 FAIL |
| `TutorialLive` (play) | the walk still holds with the dim-hidden rule; T6 line fits the plate; the goal toast shows after CLAIM and the closed Rewards | 0 FAIL |
| `CheckSkin` | both skins carry the same Names keys | 0 FAIL |

Things a first run is most likely to show (read these first): (a) `S6` bare labels in a list layout (section 2); (b) a layout row that moved because a label was raised or a patch counted in an automatic size; (c) `TextFit` on the longer tutorial line "It's attacking! Tap or let go NOW!" in the plate at 640x300 and on the Huss tag "TAP OR LET GO!" (measured, auto-width, 28 px tall); (d) in edit mode `TextBounds` can be 0 until the label is drawn: the new rows wait 0.15 s, and a patch hides while it is 0.

## 4. On-screen list for the orchestrator (computer use; phone emulator 874x402 and 640x300; hooks)
1. **Studs vs text** (the manager's P4): HUD at rest (Power and cash numbers, tile labels, the Huss button word); `HFB_FunShow = "shop"`; Upgrades with `HFB_SetCash 5000`; Pets (`HFB_FunShow = "equip"`); Rebirth open at `HFB_SetPower 10000000`; Rewards with `HFB_DailyDay 3`. Every title, card name, number and button word on a small clean block of its surface colour, studs visible all round it and on every margin, button body and frame. Judge whether the patches read as clean or as boxes.
2. **Pets tile**: the outlined pig icon, 40 px, on the white tile.
3. **Starter card**: `ScreensCShow = "starter"` (edit mode, `ScreensCVp`), or in play after the first boss upgrade: the STARTER PACK title as caps ink in a white well on the blue header; no OWNED button.
4. **Fight clock**: play, `HFB_SaveOff`, `HFB_SetPower 10`, `HFB_FightTimeS = 14` (scripter's hook, clamped 3..120) and fight a Chomp Frog (not the tutorial): blue clock under the plate, orange at 10 with a pop (and the "Hurry!" toast on the profile's first clocked fight), red and pulsing at 5 with a tick each second, then the red TIME! stamp and the toast "Time's up! ..." with the knockdown. At 874x402 and 640x300 it must sit between the plate and the toasts, nowhere near the hold bar or the Huss button. Repeat once with Settings > Reduced motion on: a white ring on the clock, no pulse. The tutorial's Brute fight shows no clock.
5. **Counter words**: `HFB_TutorialReset`, `HFB_TutorialStep = 6` (with `HFB_FightWindup 2`): the line "It's attacking! Tap or let go NOW!"; the tag over the Huss button "TAP OR LET GO!". Lose the tutorial fight with Power 10+: the T4 line "Tap while it's red to win!", no "Too strong" toast.
6. **Next-goal toast**: finish or skip the tutorial (`HFB_TutorialStep = 14`, CLAIM, close Rewards): a green toast "Next: get 25 Power, then beat a Chomp Frog!" once the held screens are done.
7. **Dim hidden**: during T1-T10 tap the Shop tile: the dim, hole, rim and arrow go while Shop is open and come back when it closes; the plate stays. At T11 stage 2 and T12 stage 2 the step's own screen keeps its dim.
8. **Upgrades "!"**: with cash, open Upgrades: the "!" clears; it stays out until a track or level you could not afford becomes affordable.
9. **Corner icon**: Rebirth and the bag panel at 640x300: the icon no longer reaches into Roblox's top bar.

## 5. Not done, and why
- `Kit.tilt` still refuses a card that holds body text. The look review does not permit tilting text, and the art director's fun-UI spec says "never a text well or body text". Pets keeps its tilted `Backing` plate.
- Friction #3 (T4 cap), #4 (replayed zone card), #5 (T2/T3 off the pad), #8 (`Carry.GRAB_S`) are the scripter's and are not in this task.
- The review's L1-L7 are LATER.
- No new sound key: the clock reuses the kit kinds `pop`, `tick` (with `{ kind = "clock" }`, which Controllers/Audio plays as its count tick: rate-limited, so the urgent tick may drop a beat under a busy mix) and `stamp`. If the manager wants a distinct clock tick it is one new key for the audio-specialist.

## 6. UNVERIFIED
Everything above on screen (no capture of anything after the fun pass exists). The patches' look (clean block vs box), the 2 px padding on the heaviest outlines, `TextBounds` timing in edit mode, the layout-parent labels, the raised ZIndex of labels that shared the tile's level, the Starter card (`ScreensW5` W6 may skip), `Tutorial.showNextGoal` timing after a long queue, the urgent tick through `Controllers/Audio`. A real phone.
