# Release UI small fixes: the Rebirth card, the tutorial banner, one-tap tile switching (gui-designer gui-smallfix, 2026-12-01)

The manager, verbatim (2026-12-01): "fix the three small things". TEAM CALLs SMALL-1..3 in `decisions.md`.
Files: `Ui/Rebirth.lua`, `Ui/Tutorial.lua`, `Ui/Hud.lua`, `Ui/Kit.lua` (the `Kit.testInsets` seam); new check `studio/checks/ReleaseSmallFixes.lua`.

## How it was tested
Studio MCP, lock `gui-smallfix`, DevSync synced. Edit-mode checks with fake payloads (no remote, nothing saved). Plays on the Gate stand-in with
`HFB_SaveOff` and `HFB_AgentGuard` armed; the manager's profile was never loaded. End state: play stopped, Gate cleanup run, Workspace attributes
`HussForBosses` only, Gamepad probe removed, no TmpChecks, nothing saved, committed or published (by this agent).
Limit: a script cannot press a button, so a tap is `Modal.tileTap(tile)` (what the catcher's Activated runs); the catcher's place and that it
is the top GuiButton at the tile's centre are asserted with `GetGuiObjectsAtPosition`. Studio's emulator notch is not reproduced by the HUD
viewport override: `Kit.testInsets` stands in for it (phone: 62 left and right, 21 bottom; 640x300: 44 / 15).

## 1. Rebirth card (phone)
Cause: 64 px headline + bar + three measured text columns + button (about 330 design px) against about 237 px of room on a phone, so the modal's
whole body scrolled and the bottom line sat below the fold. Now: compact layout and only the columns scroll (see SMALL-1).
ReleaseSmallFixes S1, five sizes (874x402, 640x300, 1024x768, 1180x820, 1920x1080) x no inset / notch x REBIRTH ready / not ready (20 plays):
the card, every element outside the columns and the columns' window are inside the safe rectangle; the card does not scroll as a whole; the
REBIRTH button (ready) is whole, at the touch minimum and clear of the jump button's keep-out; the headline, bar and bottom item do not move while the
columns scroll; scrolled to the end the last column shows whole.
Measured: 874x402 columns window 179 / 183 px of 199 (no notch), 158 / 162 with the notch; 640x300 115 / 127 px of 219 (no notch), 100 / 112 of 250
(notch); 1024x768, 1180x820, 1920x1080 fit without scrolling (layout as before).

## 2. Tutorial banner gap
S2: 1920x1080, 1180x820, 1024x768, 874x402, 640x300 x cash $25 and $987,654,321,012 x the shortest and longest tutorial line x with and without
Skip (40 plays): the glove (rotated box) and the plate keep `ui.gap` (8 design px, 0.6 tolerance) to the counter row; the banner is inside the screen,
under Roblox's top bar, clear of the counters, the right-hand tile columns and Skip. First run found 7.2 to 7.3 px (pixel rounding at a fractional
scale; +1 px added) and the banner over the Rewards tile at 640x300 with the huge number (fixed: the banner stops at the tile columns).

## 3. One tap switches screens
S3 at 874x402, 1920x1080 and 640x300: every ordered pair of Upgrades, Pets, Rewards, Shop, Settings, Rebirth (36 pairs x 3 sizes): a live catcher
over the tile, exactly over it (3 px, tiles hop on their attention beat), the top GuiButton at its centre; one `tileTap` leaves exactly the chosen
screen open, and the own tile only closes. The dim still just closes. The Rebirth confirm card (stacked) has no catchers and refuses a tile tap,
the confirm and the card under it stay open. A fight showing (tiles hidden) leaves no live catcher; a hidden tile (the tutorial's) has none.
Gamepad: `Hud.padMenu` with Settings open closes it and moves the selection to the HUD menu.

## Check totals
| Check | Result |
|---|---|
| ReleaseSmallFixes (new, edit) | 1035 / 0 |
| HudViews | 287 / 0 |
| ScreensM6 | 365 / 0 |
| ScreensUp | 3093 / 0 |
| ReleasePlaytest (overlap sweep P1-P7) | 1370 / 0 |
| TextFit | 1121 / 0 |
| ReleaseUi | 430 / 0 when run alone (2 U4 false FAILs when run right after ReleasePlaytest in one session: header cash text, shared Counters state) |
| Gamepad (play) | two runs, the tool's 50 s limit ends a run at G8d: every row through G8 PASS or UNVERIFIED, except G7a FAIL once and PASS once (the probe forces the step-1 Skip visible, timing); G9, G10 and the totals line not reached |
| Tutorial a / b / c (play) | 18/0, 12/0, 9/0 |
| tools/check_skin.py, check_guard.py | 0 hits, 0 without the guard |
Final rerun after the last sync: see the line at the end of this file.

## On-screen checks (UNVERIFIED until looked at; computer use is the orchestrator's)
1. Phone emulator (iPhone 17 Pro 874x402), open REBIRTH with Power under and over 10M: the three columns end above the bottom edge and the notch; the
   bottom line / REBIRTH button is whole, centred, clear of the jump button; drag in the columns scrolls them and nothing else; the bar and the button stay.
   Same on 640x300 (smaller window, about 100 to 127 px). Tablet and desktop: unchanged look.
2. Tablet emulator (iPad Air 1180x820) first join: the banner's glove is clear of the cash counter by a visible gap; also 1920x1080 and a phone.
3. With Pets open tap REWARDS: Rewards opens at once; then SHOP, UPGRADES, REBIRTH, SETTINGS the same; tap the open screen's own tile: it closes;
   tap empty space: it closes. Rebirth card, press REBIRTH (the NOW? card), tap another tile: nothing happens. During the tutorial tap a tile it
   restricts: the screen closes and the "Not right now" toast shows (as a first tap does).
4. Controller emulator: open a screen, press L1 (it closes, selection on the first slot), D-pad to a slot, A.
- Final rerun after the last sync (Heartbeat catcher follow): ReleaseSmallFixes 1035/0, HudViews 287/0, ScreensM6 365/0, ReleasePlaytest 1370/0, ScreensUp 3093/0, TextFit 1121/0; check_skin 0 hits, check_guard 0.
