# Modal dim edges (DIM-EDGES-1, gui-dimfix, 2026-12-02)
Bug (manager, phone, published): the grey dim behind any menu stopped ~6% short of the left and right edges and left the top strip (Roblox's buttons) undimmed.
Cause: `Hud.modal`'s `Dim` was `UDim2.fromScale(1,1)` of the modal frame, which fills the HUD root. The HUD ScreenGui (`IgnoreGuiInset = true`, ScreenInsets default) lays its root out inside the device safe area, so the dim covered only the safe area: bright notch strips at the sides. All modals (Upgrades, Pets, Rewards, Bag, Boss, Settings, Rebirth, Shop, Confirm, DropConfirm, Event, Calendar, FunShow...) go through `Hud.modal`, so one dim, one fix.
Fix (`src/StarterPlayer/StarterPlayerScripts/Ui/Hud.lua`): the Dim overhangs the root by `DIM_BLEED = 600` design px on every side (Position -600, Size 1 scale + 1200). Colour (ink), transparency (1 - dimAlpha), TextButton tap-to-close, draw order (bottom child of the modal frame, under the panel, above the HUD in the Screens layer), the tile catchers and Kit.openPop/closePop are unchanged. Panel and buttons are untouched (inside the safe area). Not moved to a new ScreenGui: a second gui could not sit above the HUD tiles yet under the panel (same ScreenGui for both).
Assumption to confirm on screen: Roblox does not clip a ScreenGui's children to its inset area (the old Tutorial fix needed a ScreenInsets None gui; this one relies on overhang).
## Checks (Studio edit mode, stand-in profile, all after sync)
- `studio/checks/ModalDim.lua` (new): 5 viewports (874x402, 640x300, 1024x768, 1280x720, 1920x1080) x with/without simulated notch x plain/stacked/no-dismiss: dim covers 0..vp, overhangs the root past every inset (>=100 px / the inset), colour+transparency kept, live button, under the panel, panel inside the safe area. 210 passed, 0 failed (one first run after a sync had 1 fail "modal did not open" at 1280x720 no-dismiss, a timing flake; rerun 210/0).
- ScreensUp 3177/0, ScreensRewards 350/0, HudViews 287/0, TextFit 1121/0.
- ScreensPets 464/5 and ScreensA 3020/5: NOT from this change. Same 5 fails with DIM_BLEED = 0 (Pets: "the panel is placed as Upgrades's" at 5 sizes); ScreensA: Rebirth confirm wording row at 5 sizes. Owners of those files (M7 W2) to look.
## On-screen checks owed (orchestrator, phone emulator with a notch, 874x402 landscape; UNVERIFIED until looked at)
1. Open Punching Bag / Upgrades / Pets / Settings: the grey dim reaches the left and right screen edges and covers the top strip (under Roblox's buttons) and the bottom; no bright strips.
2. The panel and its X stay inside the safe area; tapping the dim in a notch strip still closes the menu.
3. Open a Confirm card over a screen: both dims stack (darker), no strips.
4. Same at a 1024x768 tablet and desktop: unchanged look.
If a strip still shows: the overhang is clipped by the device inset; fall back to a ScreenInsets None dim gui drawn at DisplayOrder 1 with the HUD tiles dimmed by it.
