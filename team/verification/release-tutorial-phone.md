# Tutorial on phones: smaller overlay, always-obvious arrows (TUT-PHONE-1, TUT-ARROW-1), 2026-12-01
Agent `gui-tutorial-phone`. Edit-mode checks only (Studio lock held, nothing played, nothing saved or committed). Files: `Ui/Tutorial.lua`, `Shared/Config/Funnel.lua` (TUT_UI.PHONE and friends),
`Ui/Kit.lua` (+`Kit.setTextSize`), `Skins/brickbrawl/Names.lua` and `Skins/stub/Names.lua` (`ui.tutorial.distance`), `studio/checks/TutorialPhone.lua` (new).

## Share of the screen covered (T1 "walk to your punching bag", then T6 the fight), design px areas
| screen | banner before | after | dim before (opacity-weighted) | after | box before | after |
|---|---|---|---|---|---|---|
| 874x402 T1 | 8.6% | 3.5% | 95.2% (56.2%) | 0% | 4.8% | 0% |
| 640x300 T1 | 8.4% | 5.2% | 95.4% (56.4%) | 0% | 4.7% | 0% |
| 874x402 T6 | 11.7% | 5.4% | 65.2% (24.6%) | 0% | 23.1% | 18.3% (rims on the Huss button and hold bar only) |
| 640x300 T6 | 11.5% | 5.2% | 63.2% (24.1%) | 0% | 25.3% | 20.6% (same) |
Tablet 1180x820 and desktop 1920x1080: identical before and after (banner 5.7% / 4.0%, T1 dim 97% and box 3%). "Box" is the rim's bounding rectangle (it is hollow); on T6 what remains are the
Huss button and the hold bar, which are HUD pieces the player must find. The vignette on phones is bands of 4% of the short side at 25%.

## Checks
- `checks/TutorialPhone.lua` (new): 186 PASS, 0 FAIL. Covered-area limits, banner inside the notched safe area and one line at least 14 px, pointer on the right edge for left / right / above / behind
  (+ down-left / down-right) and clear of the banner, counters, tiles, Skip and the thumbstick and jump zones, arrow tip on the target's screen position, distance text, close = aside, a target that
  changes mid-step is followed, off screen turns the arrow into the pointer, hide clears. At 874x402, 640x300, 1180x820, 1920x1080.
- `checks/ScreensTutorial.lua`: 6008 PASS, 3 FAIL. The same 3 known fails as before (step 6 edge band at small phone 640x300, desktop 1280x720, desktop 1920x1080); with the phone class
  switched off the check gives 6062 / 3, so the 54 fewer passes are the per-Dim-cell "plain inactive Frame" rows (a phone world step now draws no dim cells). No row expectation changed.
- `checks/TutorialFixes.lua`: 29 PASS, 0 FAIL (after a fresh sync; run straight after ScreensTutorial it errors on stale Hud state in `FightOverlay:257`, an order effect of the checks).
- Edit-mode caveat: the camera is the Studio window, not the emulated screen, so on-screen targets in the checks are placed with `ViewportPointToRay`; the stand-in distance is `Tutorial.testDist`.
- Not run: play mode (see below). End state: Workspace attributes as found (HFB_AgentGuard belongs to another agent).

## On-screen checks for the main session (phone emulator in Play, HFB_SaveOff=true, stand-in store, new-tutorial test profile only; UNVERIFIED until looked at)
1. 874x402 notched and 640x300: T1 "WALK TO YOUR PUNCHING BAG": a short one-line banner at top centre, no dark dim, no white box; the world is plain; a yellow arrow bounces over the bag
   with "NN STUDS" under it; walk closer (under 14 studs): the arrow moves above the bag's box and the studs text goes.
2. Turn the camera away from the bag: a yellow edge arrow shows on the side the bag is, bouncing toward it; turn fully around: it sits near the bottom. It is never under the banner, the
   counters, the tile columns, the thumbstick or the jump button.
3. T3 (HUSS button / hold bar) and T11 to T13 (Boss panel, Upgrades, Rebirth tile): still dimmed with a hole and arrow (HUD targets, small).
4. T5 go to the boss, T6 the fight (no dim, rims on the Huss button and hold bar, the red edge flash visible), T8 to T10: arrow over or beside the target, pointer when off screen. When the target changes to
   another boss mid-step, the arrow moves to it.
5. Gamepad and keyboard (desktop): the same arrows. Tablet: T1 still has its box and dim as before.
6. Report: the game's own "hand + BAG" proximity prompt (not the tutorial's, not touched) is about 120 x 68 design px, 4% of the screen, in the middle; see the report for a suggested size.
