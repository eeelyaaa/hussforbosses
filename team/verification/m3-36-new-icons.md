# M3-36 new icons (gui-designer, 2026-11-28)

Result: 7 new icons cut, matching the approved 64. Spend 2.0 credits (balance 34.96 -> 32.96). Nothing uploaded, `Skins/*/Icons.lua` untouched.

## Reused approved icons (no new art)
- `upgrade` (green arrow): covers Upgrades.
- `fastCarry` (winged boot): covers carry speed ("carry"); no new `carry`.

## New: file -> wanted skin key
`assets-src/icons/pets.png` -> pets (HUD Pets button) | `focus.png` -> focus (wider perfect zone) | `vault.png` -> vault (pad cap) | `mult.png` -> mult (strength multiplier; reads close to punchStrength, the x mark tells them apart; orchestrator may reuse punchStrength instead) | `event.png` -> event (banner) | `titan.png` -> titan | `rareRush.png` -> rareRush.
All 256x256 RGBA, transparent, art in a 232 px box (same as approved).

## How
- Reference: montage of 8 approved icons (power, punchStrength, timer, lockShield, fastCarry, stealAlert, zone4, longLock) uploaded to Higgsfield as `image_references`.
- Model `gpt_image_2_6`, 16:9, 2k, high, 1 image: 2.0 credits (estimated first). Job 7e3470bb-7534-48c4-8c86-e633375f8e0a. One sheet, 4x2 grid, 7 icons; came back with transparent background, so no remove_background cost. Cut by alpha components with PIL (scripts/extract_icons.py not needed: no background, no PDF).
- Prompt (abridged): sheet of 8 game icons, flat grey-blue background, match the reference style exactly (cube-built voxel objects, flat colours, one shade tone, thick dark ink outline, thin white rim, front-facing); per cell: pets = orange cube puppy head with red collar and paw print; focus = red/white bullseye with yellow arrow and sparkle; vault = grey steel safe, yellow dial, green plus; mult = red flexing arm with big yellow x; event = yellow megaphone, red sound lines, star; titan = purple horned boss head, red eyes, gold crown; rareRush = gold gem with red bolt and speed lines; no text.
- First pass accepted, no regenerations. No watermark or text on any icon (viewed full size).
- Check: `assets-src/icons/_new-icons-sheet.png` (5 approved neighbours + 7 new at 96 and 48 px on stud blue, 48 px on ink). FigCraft: `team/pack/ui-kit/new-icons-m3-36.figcraft` (opened in the app), check PNG `team/verification/m3-36-icon-check-figcraft.png` (88 and 44 px on stud blue #A6D8F5). All read clearly at 44 to 48 px; rims and outline weight match.
- Unverified: in place in the game HUD (needs the wiring).
