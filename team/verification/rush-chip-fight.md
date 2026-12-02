# Rush chip over the fight clock (gui-rushchip, 2026-12-02)

BUG (manager, phone, published game): the event timer chip (Rare Rush / Titan) covers the fight clock under the fight plate.

Cause: `Ui/EventBanner.lua` yOffset() put the chip at fight-plate bottom + 6 design px, but the fight clock plate (`FightOverlay`, CLOCK_GAP 4, 32 px, centred)
hangs on exactly that row, and the chip's centre bias (96 px right of centre) put it over the clock's right half.

Fix (EventBanner.lua only, new `fightSpot`, used by the chip and by `EventBanner.chipSpot`): in a fight with the clock plate up, the chip goes on the clock's row, 8 px
right of the clock (and of the TIME! stamp while it shows). No room there (Huss button / hold bar limit, narrow phone): the row under the clock, clear of both.
Out of a fight: unchanged (the same fit/yOffset). No edit to FightOverlay/Hud/Kit: the clock rect is read from `FightOverlay.parts().clock.plate` / `.timeUp.plate` (already exposed).

Checks (edit mode, DevSync, stand-in; Studio lock held and released; place left in edit mode, nothing saved):
- NEW `studio/checks/RushChipFight.lua`: 370 passed, 0 failed. 874x402, 640x300, 1024x768, 1280x720, 1920x1080 x Rare Rush and Titan x clock calm / warn / urgent / TIME! stamp:
  chip clear of the clock or stamp, fight plate, hearts, Huss bar, Huss button + ring, LET GO tag, RUN, counters, tile stack; inside the screen; after the fight back at the slot's top.
- ScreensEvent 472/0, ScreensFight 506/0, TextFit 1121/0: PASS.
- E2E phase m4a (play mode, stand-in profile): NOT RUN here; the change is client layout only and the Titan banner rows are in ScreensEvent/RushChipFight. `UNVERIFIED`.

Chip place (design px, root coordinates; chip 84 x 32, clock 124 x 32 at y 132):
| size | clock | chip | where |
|---|---|---|---|
| 874x402 | (385,132)-(509,164) | (479,168)-(563,200) | row under the clock (right is held by the Huss button) |
| 640x300 | (386,132)-(510,164) | (422,168)-(506,200) | row under the clock |
| 1024x768 | (384,132)-(508,164) | (516,131)-(600,163) | same row, right of the clock |
| 1280x720 | (521,132)-(645,164) | (651,131)-(735,163) | same row, right of the clock |
| 1920x1080 | (521,132)-(645,164) | (653,132)-(737,164) | same row, right of the clock |

On-screen checks owed (main session, computer lock): fight vs any boss with a Rare Rush running (`EventBanner` debug or Calendar off): (1) 874x402 and 640x300: the clock number
readable, the chip just under it, not touching RUN or the Huss button; (2) 1280x720 / 1920x1080: the chip beside the clock on the same row, RUN at mid-left clear; (3) the last 10 s warn pop
and the TIME! stamp do not cross the chip; (4) after the fight the chip returns to the top centre. `UNVERIFIED` until looked at.
