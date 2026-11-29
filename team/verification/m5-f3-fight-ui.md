# M5-F-3: the fight overlay and the hold bar when the boss fights back (gui-designer, 2026-11-28)

Manager's words: P3 "it doesn't seem to fight back", G4 "UIs need to be more fun", P4 stud texture with text in clean wells.
Specs: `m5-design.md` 1.7, `m5-fun-ui.md` 3.7. Code against the hub `Controllers/FightEvents` only; `Controllers/Fight.lua` untouched.
Not run in Studio (wave 1: no lock). Everything below is UNVERIFIED until G1 runs it and the orchestrator looks.

## What changed (game repo only, uncommitted)
- `Ui/HussBar.lua`: `setWindup(info?)`, `windupShare()`, `updateStrike()`. While the boss winds up: the bar is 12 design px wider (centre fixed),
  its outline is `band.brutal` 3 px, a STRIKE LINE (4 px `band.brutal`, 1 px ink each side, 14 px wider than the track) sits at the fill the bar
  will have at `strikeAt` (idle: from now; a hold in progress: from its start; clamped to the top; hidden after the strike), and everything ABOVE
  it is tinted red (`DangerZone`, 0.45 transparent, under the yellow bands, over the fill). Meaning for a new player, with no words: red = too
  late, let go below the red line; the yellow band under the line is the perfect counter. ZIndexes renumbered (danger 4, near 5, perfect 6,
  centre 7, edge 8, strike 9).
- `Ui/HussButton.lua`: `windupStart(info, reduced)`, `windupEnd()`, `counterPop(mode, reduced)`, `update()`. Rim (face and lip stroke) turns
  `band.brutal`; a red ring (6 px + 2 px ink each side, `ImageLabel`s so the stud audit leaves them alone) closes from 1.6x to 1.075x on
  `FightEvents.progress` (the server's clock); a "LET GO!" tag (`band.brutal`, white outlined 20 px, in a clean text well) where PERFECT pops;
  COUNTER! / DODGE! 26 px flash yellow, 1.3x the PERFECT pop, star behind it, face flash. `floatPerfect` now shares `floatWord`. The ring is
  ZIndex 1, UNDER the hold bar (2): it closes behind the counter zone, never over it. Leaving fight mode clears a running telegraph.
- `Ui/FightOverlay.lua`: `build` subscribes to FightEvents (`windup`, `countered`, `hit`, `moved`, `ended`; disconnected in `destroy`) and drives
  the button and bar; hearts plate pop 1.08 once per wind-up; red edge flash (four bands, 0.25 s, 0.3 strength; reduced: soft fade from 0.75);
  hearts 28 px wide (cell 4; cell 3 for 7 and 8; the plate stays 82 px, rows re-spaced: name row y 3, health bar y 33, hearts y 52); the last
  heart beats (lub-dub 1.18 / 1.0 / 1.12 / 1.0, one cycle per `Config.Feel.EVENTS.lastHeart.pulse.period` = 0.85 s, in step with Feel's edge
  pulse; reduced: still with a white mark); a lost heart shakes the remaining hearts 3 px once; health bar tween 0.12 s with a 1.06 bump for a
  hit of 10 percent or more; the plate drops in 0.15 s and shakes 4 px (only in a running game, so edit-mode rect checks stay still).
  Seams for checks: `FightOverlay._reduced`, `FightOverlay._motion`, `HussButton.parts().progressFn`, `HussBar.setClock`.
- `studio/checks/ScreensFight.lua` (new): rows F1-F10 at 874x402, 640x300, 1024x768, 1280x720 mouse, plus an on-screen mode.

## Hooks wanted from others
- **Names (skin rule; not my file): `fightBack.letGo`.** G1 applies, then F1 passes and the tag shows (until then the tag stays hidden and F1's
  "letGo exists" row FAILS on purpose):
  - `Skins/brickbrawl/Names.lua` line 324: `fightBack = { counter = "COUNTER!", dodge = "DODGE!", letGo = "LET GO!" },`
  - `Skins/stub/Names.lua` line 206: `fightBack = { counter = "counter", dodge = "dodge", letGo = "let go" },`
- `HFB_FightWindup`: CONFIRMED in `Shared/TestHooks.lua` (line 100) and `test-hooks.md` (F-1 reads it in Systems/Fight; not run).
- Nothing needed in `Controllers/Fight.lua`. `Ui/Hud.lua` (U-1's) needs nothing: `FightOverlay.build` wires itself. If U-1 changes the plate's
  top or `Hud.place`, F7's "plate 82 px" and F3's rows will say so.
- Icon: the COUNTER burst icon (I-1) is not in `Skin.Icons`; the star behind the button stands in (flash yellow, same shape as PERFECT's).

## G1 runs (edit mode, after one sync; lock held by G1)
| Run | Expected |
|---|---|
| `checks/ScreensFight.lua` | PASS (about 210 rows per size x 4; a FAIL "F1 letGo exists" means the Names patch is missing) |
| `checks/TextFit.lua` | PASS as before (the plate rows changed: name row 28 px, hearts) |
| `checks/UiLook.lua`, `HudViews`, `HoldBar`, `ScreensEvent` | PASS as before (E10 uses the plate rect: still 82 px tall, same top) |
| `checks/HoldBar.lua` | check for ZIndex assumptions on the bar (renumbered): none known |
Repo scans run now: check_guard 144/0, check_streaming, check_labels, check_nosteal, check_assets clean; check_skin 0 hits (one file that does not
lex, `Skins/stub/init.lua` line 63, is someone else's in-progress edit).

## On-screen list for the orchestrator (phone emulator 874x402, then 640x300) UNVERIFIED
Hooks: set `ScreensFightShow` (`windup`, `hit`, `lastheart`, `reduced`) and `ScreensFightVp` (`phone`, `small`) and run `checks/ScreensFight.lua`;
or in play: `HFB_SetPower 30`, `HFB_FightWindup 2.0`, then a fight. Look for:
1. The red ring closing on the Huss button, passing BEHIND the hold bar; the rim red; "LET GO!" above the button; the bar wider with a red outline,
   a red line falling down it, red tint above the line, the yellow band still clearly yellow. Would a stranger let go? (the real test)
2. At 640x300 the bar is at least 14 screen px wide and the tag, bar and ring clear the plate, Run and the event banner (start a Titan event with
   the fight on).
3. COUNTER! pops 1.3x the PERFECT size, flash yellow, star behind; HIT: red edge 0.25 s; last heart beating with the plate pop on the wind-up.
4. `reduced`: ring static at button size, no pops, no plate drop, still last heart with a white box mark.
UNVERIFIED: all of the above plus the plate drop-in (running game only), the LET GO! tag's width on a real phone, whether a 12 px wider bar is
loud enough on a 5 inch screen (the manager's playtest answers it), `Kit.slam` / `Kit.burst` (U-1's) not used yet: local Back-ease and the star
stand in; swap when the kit has them.
