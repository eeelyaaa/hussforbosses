# Orchestrator look in PLAY MODE, 2026-11-28 06:03 (sync 147 scripts, syntax 0 bad). Viewport ~1355 x 300 desktop.
- hud-studs.jpg: HUD after the UI look pass. PASS: clear stud grid on every button and both stat tiles; colours gold/green/pink/orange/blue. Pets slot = label on pink (icon not uploaded).
- throat-log.jpg: hub->zone 1 passage: tall walls, voxel rolling log + striped track. PASS.
- zone1-roamers.jpg: zone 1: roaming bosses with rarity tag + name + Power ("Common Chomp Frog 25", "Uncommon Bop Bunny 40": rarity mix + stand-in visible), guide arrow. PASS for function.
- zone1-close-label.jpg: FAIL items:
  1. A roamer's world label is HUGE when the boss is near (fills a quarter of the screen, runs off-screen): clamp its on-screen size near the camera (labels must still shrink with distance: the manager's rule).
  2. The three following pets sit between the camera and the avatar and cover much of the lower-centre view: too big / too close. Scale them down and spread them wider and further back, or lower.
  3. Far labels overlap each other (two "Chomp Frog 25" stacked): stagger/limit to the nearest N.
- Not seen: FIGHT prompt on the Huss button (desktop has no on-screen Huss button; needs the phone emulator), a fight, auras, feel effects, Pets/Shop/Settings screens, phone sizes, zone lighting change, gamepad. `Workspace.BagSwap` Script exists only in the place (not in src). Leftover attributes HFB_HazardPartCount, HFB_BagLookParts.
PLACE SAVED to Roblox 06:04.
