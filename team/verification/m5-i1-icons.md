# M5-I-1 new icons (gui-designer, 2026-11-28)

Result: 6 new icons cut, 256x256 RGBA transparent, art in a 232 px box, matching the approved set. Spend 2.0 credits (balance 24.24 -> 22.24). Nothing uploaded, `Skins/*/Icons.lua` untouched.

## File -> wanted skin key (all in `assets-src/icons/m5/`)
- `pets.png` -> `pets` (HUD Pets button; the Penny Pig, replaces the rejected puppy `assets-src/icons/pets.png`; orchestrator: overwrite that file or re-point the key)
- `rewards.png` -> `rewards` (HUD Rewards tile, gift)
- `group.png` -> `group` (group join card; three people)
- `invite.png` -> `invite` (invite card; envelope, person, plus)
- `counter.png` -> `counter` (COUNTER! burst: fist in a starburst)
- `bossBag.png` -> `bossBag` (the punching-bag boss, `z1_t0`; plain red bag with a face, since `m5-world-fill.md` section 7 was not written yet; the art-director can ask for a redo)

## Not made (covered or not an icon)
- 2x Power / 2x Cash boost chips: covered by approved `power2x` and `cash2x` (the chip is a small UI frame in code around them).
- Day-7 boss card frame and `starter` rarity chip: UI frames and a grey chip colour, built in code from the kit, not icons.
- Tutorial arrow and beacon: approved `firstArrow` / `pointerArrow`. Alert: approved `stealAlert`/`hazard`. Zone pop-up: approved `zone1`..`zone6`.
- `team/requirements/m5-fun-ui.md` did not exist; `m5-design.md` lists no further icons. If its section 4 wants more, a second small sheet follows.

## Everything depicts something in this game
Pig = Penny Pig (`Names.pets.pet_cash`); no dog. Bag = the punching-bag boss.

## How
- Reference: montage of 8 approved icons (power, punchStrength, timer, lockShield, fastCarry, stealAlert, zone4, longLock) as `image_references`.
- `gpt_image_2_6`, 16:9, 2k, high, 1 image, 3x2 grid: 2.0 credits (estimated first). Job f4979855-b7c5-4cfb-89d8-c5045143c5f0. First pass accepted, transparent background, no watermark or text (viewed). Raw sheet: `assets-src/icons/m5/_sheet-raw.png`.
- Cut: PIL; column splits at the gaps (972, 1727 px), small stray specks dropped by component size, scaled to 232 px, centred.
- Check: `assets-src/icons/_m5-icons-sheet.png` (6 approved neighbours + 6 new, 96 and 48 px, light and dark). FigCraft: `team/pack/ui-kit/new-icons-m5-i1.figcraft` (opened), check PNG `team/verification/m5-i1-icon-check-figcraft.png`. All read at 48 px; rim and outline weight match.
- Unverified: in place in the HUD; art-director approval by PNG.

## Follow-up 2026-11-28: m5-fun-ui section 4 icons and the bag redo
- New (all `assets-src/icons/m5/`): `crown.png` -> crown (MAX tag), `chestClosed.png` -> chestClosed, `chestOpen.png` -> chestOpen (daily tiles; green lock plate, not gold, as the spec says). Section 4 lists nothing else new.
- `bossBag.png` REDONE to the art-director's block-out (`requirements/m5-world-fill/z1_t0_front.png`, 'Bag Brute'): red bag, angry dark brows and eyes, white cap, snapped grey chain and hook, dark base, a blue glove cube each side. Replaces the first plain bag.
- Second sheet: `gpt_image_2_6`, 16:9, 2k, 1 image, 2x2: 2.0 credits (balance 22.24 -> 20.24; total I-1 4.0). Job 0bb702a1-6c99-4ccf-8ffb-ac0aab33e714. Raw: `m5/_sheet2-raw.png`. First pass accepted, no text or watermark.
- Contact sheet and FigCraft check now show 6 approved + 9 new (`_m5-icons-sheet.png`, `m5-i1-icon-check-figcraft.png`). Total new icons: 9.
