# Release: the fight header names its numbers; toasts clear it (gui-fighthud, 2026-12-01)

The manager: "some bosses show different amounts than what they actually are when you fight them ... it'll show 10,000. but then the fight will be 100,000."
Cause: world label = POWER; header number = HEALTH = 10 x Power (Config.Fight.HEALTH_PER_POWER). Two stats, no names. See decisions FIGHT-HDR-1 and -2.

Files: Ui/FightOverlay.lua, Ui/Toasts.lua, Skins/brickbrawl/Names.lua + Skins/stub/Names.lua + Shared/Skin.lua (hudWords.hp = "HP"), studio/checks/FightHeader.lua (new), studio/checks/HudViews.lua (expects "HP 150 / 250").

Header now: row 1 `NAME  [fist] 10,000  [RARITY]  DIFFICULTY`; bar; row 3 hearts left, `HP 99,995 / 100,000` right. 82 px tall as before; 385 wide, widening to 430/480/540/600 only when a long name + band word + big Power need it.
Toasts: under the plate's resting bottom (and the clock pill), follow it every frame, narrow left of the hold bar during a fight; a cooldown/closed/beaten refusal is not toasted while a fight runs or shows.

Results (edit mode, 1920x1080 / 874x402 / 640x300; stand-in play for FightBack a; HFB_SaveOff set and cleared):
- FightHeader (new) 1029 / 0 (2-digit, mid, 7-digit with 8 hearts + longest name + Near impossible, 7-digit legendary; toasts 1..3, clock on/off, before and during the header)
- HudViews 287 / 0 (after updating 2 expectations), ScreensFight 506 / 0, ScreensM6 365 / 0, ReleasePlaytest 1370 / 0, ScreensUp 3093 / 0, TextFit 1121 / 0 (no flaky toast rows this run), FightBack a 16 / 0
- tools/check_skin.py 0 hits; tools/check_guard.py 272 scripts, 0 without the guard.
UNVERIFIED (looked at by eye only on screen): how the header looks (outline, fist at 22 px), toasts in a real fight on a phone.
