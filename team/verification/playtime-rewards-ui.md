# Playtime rewards UI (PTR-3): verification

Built by gui-playtime, 2026-12-01, to `requirements/playtime-rewards.md` section 6 and the contract in `verification/playtime-rewards.md`.
Files: `Ui/Playtime.lua` (new model), `Ui/Rewards.lua`, `Ui/Hud.lua` (chip), `Ui/Alerts.lua`, `Config/Alerts.lua`, `Config/UiScreens.lua` (PLAYTIME),
`Skins/brickbrawl/Names.lua` + `Skins/stub/Names.lua` (`ui.playtime`), `docs/controls.md` (3 rows), `studio/checks/ScreensPlaytime.lua`.

## Scripted results (edit mode, stand-in States, fake clock; no profile touched, no HFB_ attribute set)
- `checks/ScreensPlaytime.lua`: **400 passed, 0 failed** at 640x300, 874x402 + simulated notch (62/0/62/21 px), 1180x820, 1920x1080
  (P1 off, P2 states, P3 layout and text audits, P4 ticking and pause, P5 claims, P6 big gift, P7 badge, P8 chip, P9 gamepad link graph, P10 garbage).
- `checks/ScreensRewards.lua` (regression): 250 passed, 0 failed. `checks/RewardsBadge.lua`: 13 passed, 0 failed.
- `tools/check_skin.py` 0 hits; `check_guard.py` 288/288; `check_labels.py` 0 problems.
- Measured: the PLAYTIME body is 317 design px; the panel scrolls at 640x300 and 874x402 (as the DAILY tab already does), not at 1180x820 or 1920x1080.

## UNVERIFIED (needs eyes / a controller; list in the report to the main session)
Look of every tile state, the claim moments (cash, boost, big gift), chip look and hop, real device notch, controller emulator walk. Under edit mode
motion is reduced, so animations were not exercised.
