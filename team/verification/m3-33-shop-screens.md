# M3-33 Shop, Spin, Starter Offer + M3-32 reduced (Confirm, Prompts) (gui-designer, 2026-11-28)
Pass: Function. Status: **code done, repo scans clean, UNVERIFIED in Studio** (no studio lock taken, no sync; the wave gate runs it).

## Changed
- `Ui/Shop.lua`: passes grid is now Auto Punch, Perfect Auto Punch (Auto Punch owners), Extra Spots, Starter Pack + the **Pets card** (SEE THE PETS, calls `Pets.open()` through a lazy `pcall(require)`; nil-safe). The three pet passes (2x Power, 2x Cash, Fast Carry) are not cards. No removed item anywhere (7 passes + 7 products = 14 keys: 4 + the 3 pet passes, 4 packs + 3 spin tickets). Cards, description wells and the bought-cash well use `quiet = true` studs.
- `Ui/Spin.lua`: outcome columns, tier chips, note well, tickets plate studded (quiet). Odds before any button, unchanged; boss list unchanged.
- `Ui/StarterOffer.lua`: cash well, boss well, tier chip, note studded (quiet).
- `Ui/Confirm.lua`: Pic card, tier chip, BOUGHT tag studded (quiet); the text box (`Hud.textBox`, Hud's) gets `Kit.StudTile(well, nil, nil, true)` from here.
- `Ui/Prompts.lua`: glyph plate studded (quiet); the prompt plates were already Kit buttons.
- `Skins/brickbrawl|stub/Names.lua`: `ui.shop.petsTitle`, `ui.shop.seePets`, `ui.shop.desc.pets_card` (same keys both skins).
- Kit: **no change needed** (frozen). Wanted later: `Kit.studAudit(root, strict)` skipping the SMOOTH list, and `quiet` on `Kit.Well/Chip/Tag` (they force `studs = false`); here `Kit.Plate{quiet=true}` was used directly.
- Checks: `studio/checks/ScreensC.lua` (card counts 8 / 10 / 9 / 9, Pets card, no pet-pass cards, prices from `Config.Shop.PRICES` with skin fallback, `Ids.SHOP_KEYS` = 14, Pets entry source check, **`studCheck` on every shop, spin, offer screen**: strict walk plus `Kit.studAudit`, instance count printed, "stud tile on n of N surfaces"), `studio/checks/ScreensB.lua` (`studCheck` on every confirm and the prompts, three prompts exist). The purchase prompt is never opened: ScreensC drives the controllers with `_noSend(true)` and their `_on*` seams; no Roblox dialog, no `setPromptFn` needed client side (server `Shop.setPromptFn` stays in CheckLib).

## Repo scans (2026-11-28)
check_guard 0 missing (96); check_skin 0 hits; check_labels 0 problems; check_nosteal 0 hits (0 pending); gate_scans 4 of 4 clean.

## Studio run (orchestrator, wave gate; edit mode, after one sync)
`require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensC.lua")` and `.run("checks/ScreensB.lua")`. Expect 0 FAIL, "stud tile on n of n surfaces". A flat name from `Hud.modal` (Panel, Header, close) belongs to Hud's owner: list it, do not patch here. Legibility of 14 px ink text on the quiet tile over white wells (shop descriptions, notes, confirm text) is the thing to look at.
Show hooks (set the Workspace attribute, run, set "" and run again to remove): `ScreensCShow` = shop | shopNoAuto | shopRestricted | spin | spinNone | spinResult | spinRestricted | starter, `ScreensCVp` = phone | small | tablet | desktop | desktop2; `ScreensBShow` = sell | swapBought, `ScreensBVp` likewise.

## On-screen checks (main session; UNVERIFIED until looked) at 874x402, 640x300, 1280x720 mouse
Write "stud tile visible" or the fault for each:
1. Shop: panel, header, X; every card (Auto Punch, Perfect Auto Punch, Extra Spots, Starter Pack, Pets, four cash packs, Spin), each card's description well, each Buy button, the bought-cash well; the Pets card reads "PETS / SEE THE PETS" with a stand-in icon; no 2x Power, 2x Cash or Fast Carry card; description text readable on the tile.
2. Spin: zone buttons, six outcome columns, tier chips, note well, tickets plate, SPIN, three ticket buttons; odds visible before the buttons; the won column outline still reads.
3. Starter offer: cash well, boss well, tier chip, note, BUY.
4. Confirm (sell, swap bought): Pic card, tier chip, BOUGHT tag, text box, CANCEL and the green or orange button.
5. Prompts (place, grab, start): plate and glyph plate studded.
6. Touch targets >= 44 px at 640x300; scroll in the shop reaches the last card; nothing clipped. Tap SEE THE PETS with the Pets stub: nothing happens, no error.
Nothing committed. Repo: huss-for-bosses (ro-team untouched).
