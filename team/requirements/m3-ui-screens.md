# M3-G: all 13 screens and the HUD rebuilt from `ui-kit/`; the 64 icons; binding
Tasks M3-00, M3-30 to M3-37 (gui-designer, sonnet; main session for uploads and dashboard), M3-38 (scripter, sonnet). Quality pass: **Function**, then Look (M3-23); Friction at M5.

## The brief (the pack and the manager's words)
Pack: `build-plan.md` M3 "UI": all 13 screens and the HUD parts rebuilt from `ui-kit/` in code, with the stud tile, tokens from the skin table, one `UIScale`, safe areas, glyphs per input; numbers on screens come from config, not the kit; "Icons: the 64 approved icons of board 04 (`ui-kit/04-icons.png`) uploaded to the group and checked in place on HUD screenshots over the Ice Blocks ground and the lane. No new icon is made; one that fails the in-place check is remade with board 04 as its reference." Manager (2026-11-26): **"UI elements look fine."** The plain versions the manager played at M2 stay good: the rebuild must not make anything he liked worse (TEAM CALL M3-P6: before-captures are the baseline). The Huss button and bar come from M3-05; the skull for Near impossible needs a skin key (carryover). The 19 pass and product icons are set in the Creator Dashboard by the main session (pack-approved).

## Work and who
| Id | Task | Owner | Model | Inputs | Owned files | Depends on | Checks | Evidence |
|---|---|---|---|---|---|---|---|---|
| M3-00 L | Baseline captures of the current screens and HUD (all 13 screens + HUD, phone 874 x 402 and 640 x 300, desktop), taken before any rebuild | main session (computer + studio) | n/a | the M2 test hooks `ScreensAShow/B/C`, `ScreensAVp` | `verification/m3-ui-before/` | none | files exist for every screen | `verification/m3-ui-before/README.md` |
| M3-30 | The kit layer: stud tile (UI tile at 16 px; judge the 30% dark L under text, lower to about 20% if busy), `UIScale`, safe-area insets, input glyphs, Montserrat Heavy check against the type board, the kit components (panel, button, chip, tag, counter, well) read from the skin table | gui-designer | sonnet | `ui-kit/01` to `03`, `Ui/Kit`, `Skins/*/Tokens` | `Ui/Kit*.lua`, `Tokens` UI block | none (runs in wave 1) | `UiStudProof` at 12, 16 px; no colour outside the token table | `verification/m3-30-kit.md` |
| M3-31 | Screens A rebuilt: HUD, boss panel, bag panel, offline earnings, rebirth (+ confirm), settings, toasts, counters (kit `phone-*`/`desktop-*` beside each) | gui-designer | sonnet | the kit exports, M3-00, M3-30, M3-05 | `Ui/Hud.lua`, `BossPanel.lua`, `BagPanel.lua`, `Offline.lua`, `Rebirth.lua`, `Settings.lua`, `Toasts.lua`, `Counters.lua` | M3-30, M3-05 | `ScreensA` extended; text >= 14 px at phone scale; targets >= 44 px; the Huss button >= 96 px; the 640 x 300 HUD in the emulator | `verification/m3-31-screens-a.md` |
| M3-32 | Screens B rebuilt: steal alerts (owner, thief, shield broken, with and without BOUGHT), confirms (sell, swap bought), the break-shield and steal-hold prompts; toasts and the steal alert checked together on a phone (carryover) | gui-designer | sonnet | kit exports, M3-30 | `Ui/StealAlert.lua`, `Confirm.lua`, `Prompts.lua` (+ the files M2-17 created) | M3-30 | `ScreensB` extended | `verification/m3-32-screens-b.md` |
| M3-33 | Screens C rebuilt: shop (19 products, instance count measured), lucky spin with odds before any button, spin result, starter pack | gui-designer | sonnet | kit exports, M3-30 | `Ui/Shop.lua`, `Spin.lua`, `StarterPack.lua` | M3-30 | `ScreensC` extended; odds list shown before a Buy; `Shop.setPromptFn` stubbed and passes forced with `PassOwned` | `verification/m3-33-screens-c.md` |
| M3-34 | Icons: cut the 64 board-04 icons (`tools/extract_icons.py`; a watermark holds the icon back and is reported, never removed), add the skull key for Near impossible, list in `assets.md` | gui-designer | sonnet | `ui-kit/04-icons.png`, `Skins/*/Icons.lua` | `assets-src/icons/*`, `Skins/*/Icons.lua`, `Names.lua` (skull) | none | 64 files + 1 key; sizes right | `verification/m3-34-icons.md` |
| M3-35 L | Upload the 64 icons to the group (pack-approved; computer use or the MCP), write the ids into `Icons.lua` and `assets.md`; then set the 19 pass and product icons in the Creator Dashboard (the brief's icons; main session, Chrome) | main session | n/a | M3-34 | `Skins/*/Icons.lua` ids, `assets.md` | M3-34 | every id loads (`PreloadAsync`) and belongs to the group | `verification/m3-35-icon-upload.md` |
| M3-36 L | Icons in place: HUD screenshots over the Ice Blocks ground and the lane; remake any icon that fails with board 04 as its reference (allowance below) | gui-designer + main session | sonnet | M3-35, M3-14 | icon files | M3-35, M3-31, M3-14 | each icon read at phone size | `verification/m3-36-icons-in-place.md` |
| M3-37 | Boss renders in the wells: the renders from M3-39 wired to boss panel, shop, spin screen and starter pack wells for the six bosses; the other 30 keep the stand-in well | gui-designer | sonnet | M3-39 | `Ui/BossPanel.lua`, `Shop.lua`, `Spin.lua`, `StarterPack.lua` portrait rows | M3-39, M3-31, M3-33 | six wells show a render | `verification/m3-37-wells.md` |
| M3-38 | Binding: screens read M2 systems (Bag.State, Offline.Summary resend, Shop.State, Zones.Pads); controllers for glyph and selection order on gamepad for every screen; `Input.on` (with M3-26) | scripter | sonnet | the screens, M2 contract | `Controllers/*` wiring only, `Main.client.lua` | M3-31 to M3-33 | gamepad select order on every screen; no unhandled nil | `verification/m3-38-binding.md` |

## Acceptance criteria
1. Every screen and the HUD are built from the kit with the skin's tokens: no default-grey, no colour outside the token table, no text under 14 px, no target under 44 px, the Huss button at least 96 px; one `UIScale`; safe areas hold at 874 x 402, 640 x 300 and a notch size.
2. Each screen beside its kit export at phone and desktop size (main session; `UNVERIFIED` until looked); nothing is worse than its M3-00 baseline in a side-by-side the manager can open.
3. 64 icons uploaded, loading and in `assets.md`; the skull key exists; each icon reads on the lane and the Ice Blocks ground.
4. Numbers on screens come from config.

## Risks
The kit's numbers are old in places (verify against config); the shop's instance count; busy tile under text.

## Not asked for (do not build)
New screens or features; new icons beyond remaking a failed one; changes to the plain looks the manager liked beyond matching the kit; motion and sound (M4); a settings page for the bar.

## Added 2026-11-26 (the manager, on the M2 HUD screenshot)
"all these UI elements should defeinitely have the stud UI texture on them as well."
Acceptance for every screen and HUD task in M3: every panel, tile, button and timer carries the kit's stud tile
(`Ui/Kit`, M3-30), including the Power and cash tiles, SHOP / REBIRTH / SETTINGS, the shield timer and the Huss
button. The flat white M2 buttons are placeholders and are replaced. The on-screen check lists each element and
says "stud tile visible" per device size. No flat UI surface passes the Look pass.
