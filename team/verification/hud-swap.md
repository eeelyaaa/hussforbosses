# HUD-SWAP: left and right button blocks reordered (gui-designer, gui-hudswap, 2026-12-02)

The manager: "is it possible on mobile for the speed button to be next to upgrades/below pets. and for the settings to bee above rewards? and on desktop, can you swap the positions ofthe shop and the upgrades buttons? so both the upgrades are at the top, and shop is below it then pets below that? swap them."

## What moved (`Ui/Hud.lua` placeNow / linkPad, `Config/UiScreens.lua` HUD_COLUMNS.RIGHT_ORDER)
- Desktop and tablet (left block is one column): UPGRADES, SHOP, PETS top to bottom; the SPEED chip beside UPGRADES (top row). Right column unchanged apart from the order below.
- Phones (touch, design height under 500: 640x300, 750x381, 874x402): the left block is always two columns: SHOP, PETS on row 1; UPGRADES, SPEED on row 2 (SPEED is the next grid cell, directly below PETS). Tile order is set in placeNow from whether the block wraps.
- Right column, all devices: SETTINGS above REWARDS above REBIRTH (RIGHT_ORDER settings 1, rewards 2, rebirth 3). 874x402 and larger: one column of three. 640x300 (room for two cells): SETTINGS, REWARDS in the edge column and REBIRTH in the next column toward the centre, left of SETTINGS.
- Gamepad: L1 lands on the top-left slot (UPGRADES on desktop, SHOP on phones). One column: D-pad right from UPGRADES reaches SPEED. Phone: SPEED is the last stop of the left walk (SHOP, UPGRADES, PETS, SPEED), so D-pad down from PETS reaches it. `docs/controls.md` updated.
- Not touched: tile sizes, badges, tutorial pointers (they find `Tile_<slot>` by name and follow the tile), the M7 pieces, the GIFT chip (hangs on REWARDS), the creator GIFT button.

## Did not fit as asked
At 640x300 the right column has room for two cells, so three in one column do not fit. The fallback asked for (REBIRTH left of REWARDS) puts REBIRTH under the Huss tap area (ScreensM6 M1 failed: tile (648,154)-(752,249) vs tap (577,201)-(709,333)). So REBIRTH sits left of SETTINGS instead (SETTINGS still directly above REWARDS). That also leaves the cell left of REWARDS free for the GIFT chip.
At 640x300 the SPEED chip (row 2, column 2) dips into the corner of the move-thumb zone, as UPGRADES (row 2, column 1) already does (the left block may enter half of the zone, LEFT_THUMB_KEEP); SpeedChip now checks the chip goes no lower than the left block's tiles.

## Measured (edit mode, screen px; studio/checks/HudDesktopCenter.lua)
| size | left block | right column |
|---|---|---|
| 640x300 | y 47..187, 2 cols (SHOP, PETS / UPGRADES, SPEED) | y 42..182, 2 cols (REBIRTH left of SETTINGS; REWARDS under SETTINGS) |
| 874x402 notch | y 60..208, 2 cols | y 61..284, 1 col of 3 |
| tablet 1024x768 | y 69..330, 1 col (UPGRADES, SHOP, PETS), chip beside UPGRADES | y 207..469, 1 col |
| desktop 1920x1080 | y 356..723, centre 540 (screen centre 540) | y 293..661 |

## Checks (edit mode, studio lock held, synced; Skin.Id brickbrawl; every HFB_ attribute cleared first)
- HudDesktopCenter 213/0 (expectations changed: chip level with UPGRADES; phone 2x2; one column UPGRADES, SHOP, PETS; SETTINGS above REWARDS; REBIRTH below REWARDS or left of SETTINGS where wrapped).
- SpeedChip 207/0 (expectations changed: level with UPGRADES; phone: directly below PETS; thumb rule = the left block's; gamepad: right from UPGRADES / down from PETS).
- HudViews 287/0, ScreensA 3025/0, ScreensB 990/0, ScreensC 6950/0, ScreensUp 3177/0, ScreensW5 126/0, ScreensPlaytime 400/0, ScreensRewards 350/0, ScreensM7Chip 635/0, TextFit 1121/0, ReleaseSmallFixes 1053/0, ContractM6 42/0.
- TutorialPhone 270/0 (one earlier run 268/2 on the small phone pointers, the known flake; also seen at HEAD). ScreensTutorial 6008 pass / 3 fail (step 6 red-flash edge at 640x300, 1280x720, 1920x1080), identical at HEAD (stashed and rerun); one run had 7 more timing fails in steps 7-9 at 874x402, not repeated.
- ScreensM6 361/4: the 4 are "every one of the 37 draws an image" (edit mode), identical at HEAD. Its M1 "Huss tap touches no slot" passes after dropping the spacer idea.
- UiFun 111/3 (A6, A8 x2): identical at HEAD.
- Gamepad (play, HFB_SaveOff and HFB_AgentGuard set in their own call and read back true/1796260665 before Play): pass=78 fail=0 (G2a lands on Tile_upgrades, G2c every slot reached, G7a Skip is up from the top slot).
- No overlaps: HudDesktopCenter checks each block against counters, Huss button and band, jump keep-out, event slot, prompts, and each other at all 7 sizes.
Place left clean: edit mode, Workspace attribute only HussForBosses, StarterGui and SoundService empty, no FeatureFlags, no probes, final code synced (0 changed on the last sync). Not saved, published, committed or pushed.

## On-screen checks for the main session (UNVERIFIED until someone looks)
- Studio at 874x402 and 640x300 (touch): left block 2x2 (SHOP PETS / UPGRADES SPEED, SPEED under PETS when the Run Speed chip shows); right column SETTINGS over REWARDS (and REBIRTH third at 874x402; at 640x300 REBIRTH left of SETTINGS); nothing over the counters, top bar, jump button, Huss ring, MOVE thumb.
- Tablet 1024x768 and desktop 1920x1080: UPGRADES+SPEED top row, SHOP, PETS below; right column unchanged order REWARDS... (now SETTINGS, REWARDS, REBIRTH).
- Tutorial pointers on SHOP, UPGRADES, REBIRTH, SETTINGS (restart the tutorial) point at the moved tiles; the "!" badge and the GIFT chip follow their tiles; the controller emulator: L1 then D-pad walk order matches the new layout.
