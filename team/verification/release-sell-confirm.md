# release-sell-confirm (REL-SELL-1, REL-SELL-2), 2026-12-01, gui-sell-fix

Change: every boss sells by one hold on the shared card; the 3 s double tap is gone; the card has no timer.
Files: `src/.../Ui/Confirm.lua` (stronger = not swap), `Ui/BossPanel.lua` (SELL always opens Confirm.sellPlaced; armed code removed),
`Shared/Config/Base.lua` (SELL_CONFIRM_S removed), `Skins/brickbrawl/Names.lua` + `Skins/stub/Names.lua` (sellAsk removed), `docs/controls.md`,
`studio/checks/ScreensA.lua`, `ScreensB.lua`. Server unchanged.

Run (Studio edit mode, stand-in, no profile touched, no Play): after DevSync sync
- checks/ScreensA.lua: 3025 passed, 0 failed (replaces the N12 ordinary-double-tap rows: first-tap ask, second-tap send, 3 s timeout; the precious rows kept and now run for the ordinary case too)
- checks/ScreensB.lua: 990 passed, 0 failed (button text rows now "HOLD TO SELL $30" / "$240")
- CheckSkin.lua: 13 passed, 0 failed (skin keys match in both skins); part 2 not run (needs Play), disarmed.
New rows: panel SELL opens the hold card (nothing sent, no "Armed" ask) for common, bought, titan, level5+; card shows HOLD TO SELL and no "SELL FOR";
short hold sells nothing and card stays; still open 6.5 s after an early release; full hold = exactly one Base.Sell { spotIndex, sure = true };
carried Confirm.sell for z1_t1, z3_t3, z6_t6 shows HOLD TO SELL $30, early release keeps it, full hold sends exactly one Base.Sell {}; panel for z6_t6 shows HOLD TO SELL.
CoreLoop has no client sell rows (server only), untouched. End state: HFB_ attributes cleared, HussForBosses only.

UNVERIFIED (on screen, main session): phone/touch press and hold feel, gamepad A hold on the selected button, Enter hold, real server sale.
