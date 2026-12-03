# M75-UI evidence (gui-designer A, 2026-12-02)
Status: CODE DONE, STUDIO CHECKS NOT RUN (the `studio` lock was held by M75-HZ with five agents queued ahead; I left the queue rather than wait). Nothing here is verified yet.

## What changed
- `Ui/ZoneGoal.lua`: zone count = `Config.Zones.count()`. `Ui/ZoneCard.lua`: `show` and the hook accept `Config.Zones.isLive`, rows from `Zones.oddsRow / mixRow`; each odds row gets a `Pair` attribute (`ZoneCard.pairText`) for two-creature tiers; panel stays six TIER rows (TEAM CALL M75-UI-3).
- `Ui/Rebirth.lua`: `Rebirth.zoneLine()` last line of YOU KEEP while ZONE7 on. `Ui/BossPanel.lua`: portrait gets `creatureId`; per-special one-line slot; the panda's runner line under the picture. `Ui/Stampede.lua` (new, AUTO_START): STAMPEDE! / PACK LOST plates from the own Player attributes.
- `Ui/Rewards.lua`, `Ui/Hud.lua`: no edit needed (NEXT WEEK card already draws any `nextSpecial` id; the zone chip lives in ZoneGoal).
- Outside the owned list, additive: `Ui/Kit.lua` (`creatureOfPortrait` reads `portraitZ7T1b`), `Ui/BagPanel.lua` (max tier = `Config.Bag.tierMax()`), `studio/checks/ScreensM7Goals.lua` (ZONE7 mirrored on the Studio hook).
- Skins (both): `Names` zone 7 / hazard 7 already there; added `bags[7]`, `creatures.sp_scrap`, `m6.special.sp_scrap`, `zoneCard.pair`, `ui.stampede`, `ui.rebirth.zoneBeaten / zoneNotBeaten`. Tokens: no change needed.
- `docs/controls.md`: section "Zone 7, the red panda and bag 7": no new action, gamepad column complete.
- `studio/checks/ScreensM75.lua` (new): N names, ON rows Z/G/R/B/W/K/S, OFF rows O1-O7, five sizes.

## To run (one Studio turn, then regressions)
`checks/ScreensM75.lua`, then ScreensA, ScreensB, ScreensFight, ScreensM7Goals, ScreensM7Pets, ScreensM7Chip, ScreensUp, TextFit, CheckSkin, Gamepad (six-zone ones with `HFB_Flag_ZONE7 = off`). A first run will likely need fixes (never executed; Luau unchecked).

## On-screen checks owed (UNVERIFIED until looked at)
Hook `HFB_ZoneCardShow = "7:first"`, ZONE7 on:
1. 874x402 and 640x300: zone 7 strip (Dino Studs, Big Stomp tag, NEW ZONE!, 25M line) and bottom-right odds panel with six tier rows; clear of HUD tiles, Huss button, meter, zone chip. The zone icon is a stand-in square (no `Icons.zone7`).
2. Zone chip "ZONE 7: 25M" then "ZONE 7 READY!" with arrow.
3. Rebirth card (N): last YOU KEEP line, both states, fits at 640x300 (column may scroll).
4. Boss panel at a placed z7 boss, z7_t1b and Rascal Ringtail: runner line under the picture, no overlap with buttons; portraits show real models.
5. Rewards NEXT WEEK card with `nextSpecial = sp_scrap`.
6. Bag panel at Strength 33 with BAG7: FOSSIL BAG TIER 7 / 7.
7. STAMPEDE! / PACK LOST plates (`Stampede.say`) top third, clear of the HUD.
8. ZONE7 off: today's screens (strip six rows, no Fossil Bag, COMING SOON).
9. Gamepad (emulator): L1/D-pad reaches Rebirth, Boss panel buttons, Rewards.
