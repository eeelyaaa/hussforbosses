# M3-F9-6 Pets screen (gui-designer, 2026-11-28)
Pass: Function (Friction written in). Status: **code done, repo scans clean, UNVERIFIED in Studio** (no studio lock taken, no sync; the wave gate runs it).

## Built
- `Ui/Pets.lua` (was the stub): `open, close, isOpen, build, start, refresh, buy, toggle, owned, price, following, state, onState, onResult, reset` and seams `_setBuyFn`, `_setSendFn`, `buyCount`. Registers `Hud.onOpen("pets", Pets.open)` once; the shop's Pets entry calls `Pets.open()`.
- Screen: modal "PETS" (width min 780, screen less safe insets), a white strip (FOLLOWING n OF 3 + the rule), then 7 cards, two to a row, in a scroll. Card: studded panel-grey plate; name; portrait well on `petCard` (quiet stud tile, the pet render on it; while `Icons.pet_<id>` is 0 the same well carries the pet's name); benefit in 18 px heavy words; one-line studded well; state row:
  - not owned, pass id set: gold `R$` button, price `Config.Pets.PROPOSED_ROBUX` (display only); tap = `Controllers/Shop.buy(Config.Pets.PASS[id])`, once per tap (2 s gap), a refusal gives the skin's toast.
  - not owned, pass id 0 (pet_brawler, pet_guard, pet_focus, pet_vault today): "COMING SOON" plate, no button, never prompts.
  - owned: OWNED tag + FOLLOW ME / FOLLOWING (blue when on). 4th follow: shake plus toast "Only 3 pets can follow you. Tap FOLLOWING on one to make room." Sends `Pets.Show { shown }` (2/s), shows at once, reverts on `Pets.Result ok=false`.
- Reads `Pets.State`, `Pets.Result`, the shop controller's passes (owned = State or the pass); missing state = nothing owned/following, no error. Pets are fixed-benefit passes, nothing random, so no policy gate.
- Skins (both, same keys): `Names.pets` (7 names), `Names.ui.petsScreen` (title, strip, states, limit, reasons, benefit x7, desc x7); `Icons.pet_<id>` x7 = 0; `Tokens.colors.petCard` (stub grey) added for the art-director's ground (outside the file list, see decisions M3-F9-6-2).
- Benefit words are the real numbers: 2x POWER, 2x CASH, 1.25x SPEED, 1.5x DAMAGE, +2 HEARTS, PERFECT +25%, PADS +4 HOURS.
- Looked at `assets-src/renders/pet_contact_sheet.png`: seven pets on the light-blue ground, all readable at 96 px; the card ground matches. Portraits are not uploaded (id 0 for now).

## Repo scans (2026-11-28)
check_guard 0 missing (97 scripts); check_skin 0 hits; check_labels 0 problems; gate_scans 4 of 4 clean. No Luau analyzer on this machine: syntax unchecked by a tool.

## Studio run (orchestrator, wave gate; edit mode, after one sync)
`require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensPets.lua")`. Expect every line PASS, 0 FAIL. It covers, at five viewports: panel inside the screen, `Kit.studAudit` flat == 0 (every surface), text >= 14 px and targets >= 44 px (`Kit.audit`), 7 cards with skin names/benefits, prices from Config, COMING SOON for id 0, OWNED + Follow, strip count; once: Hud slot opens it, id-0 pet never prompts, double tap = one prompt with the pet's pass, owned never prompts, 3 follows then the 4th refused with a toast and no send, unfollow, refused Show reverts, bad payloads, no state yet.
Show hooks: `ScreensPetsShow` = mixed | full | none with `ScreensPetsVp` = phone | small | tablet | desktop | desktop2 (script clears both; run with neither to remove).

## On-screen checks (main session; UNVERIFIED until looked) at 874 x 402, 640 x 300, 1280 x 720 mouse
For each write "stud tile visible" or the fault:
1. `mixed`: strip, header, X, panel, cards, portrait wells, one-line wells, OWNED tags, Follow buttons all studded; text readable over the quiet tile (if busy, token `studTileQuietTransparency` only).
2. Card states: pet_power OWNED + FOLLOWING, pet_guard OWNED + FOLLOW ME; pet_cash and pet_zoom gold R$ price (349, 199); the other three COMING SOON.
3. Portrait wells show the pet's name (ids are 0), not a bare white square; name not cut off ("HEART HEDGEHOG" wraps to two lines).
4. `full`: strip reads FOLLOWING 3 OF 3; the toast explaining the limit shows below the counters and is not hidden by the panel.
5. 640 x 300: scroll reaches the 4th row; nothing under the top bar; buttons >= 44 px; close X reachable; nothing overlaps the thumbstick or Huss button (modal covers them, dim behind).
6. Gamepad: first button selected on open; B closes; D-pad moves across the cards in reading order.
7. Tap the HUD Pets slot: it opens (no shake).
8. Count: taps from HUD to a purchase prompt = 2 (Pets, price).

## Needs / list for the orchestrator
- Kit and Hud untouched. A `pets` icon for the HUD slot and the shop card is still missing (M3-31 report); the 7 portrait uploads (renders in `assets-src/renders/pet_<id>.png`) then set `Icons.pet_<id>`.
- `Shared/Skin.lua` SCHEMA does not list `Tokens.colors.petCard` (the view falls back if missing); owner of Skin to add.
- Prices: `Config.Pets.PROPOSED_ROBUX` pet_zoom 199 vs the live Fast Carry pass 149 (Names.ui.prices): set both at Q12.
- Not seen: Roblox's own purchase dialog and the real grant (published-game only, `UNVERIFIED`).
- Nothing committed. Repo: huss-for-bosses (ro-team untouched).
