# M3-34 icons (gui-designer, 2026-11-26)

Result: 64 of 64 icons cut, none held back; contact sheet `team/verification/m3-34-icons/sheet.png`; upload list `team/verification/m3-34-icons/upload-list.md`.

- Source: the cut, rimmed, transparent PNGs the kit board was built from (`team/pack/ui-kit/src/icons/*.png`, and `team/pack/concepts/brick-brawl/parts/icon-*.png` for the 8 round-2 icons plus Lucky Spin: Power, Cash, Huss glove, Shop, Rebirth, Upgrade, Lucky Spin, Lock shield). `parts.json` confirms these are exactly the files placed on board 04, so no re-export from `ui-kit.figcraft` was needed (the 23 MB file was not opened). Nothing inside an icon was redrawn.
- Export: ffmpeg (Lanczos, fitted, centred, transparent padding). In-game: `assets-src/icons/<skinKey>.png`, 256x256 RGBA, art in a 232 px box. Native art was 274 to 515 px, so every icon is scaled down or about 1:1 (none upscaled). Dashboard: `assets-src/icons/dashboard/<skinKey>.png`, 512x512, art in a 400 px box inside the circle, 19 files.
- Names = skin keys (board order, matching `Icons.lua`).
- Watermark/credit check: read the contact sheet at full size; no watermark, credit or text on any icon. Held back: none.
- Skull "Near impossible": it IS on board 04 (Status row, 9th). Key `nearImpossible` already exists in both `Skins/brickbrawl/Icons.lua` and `Skins/stub/Icons.lua` (declared at M1-02, id 0); file `nearImpossible.png`. The M2 "no skin key" carryover is already closed on the Icons side; display name is a Names.lua matter and was not touched. No new icon made.
- Icons.lua: no edit needed, both skins already hold all 64 keys at id 0 (stub ids 0 by design). Ids go in at M3-35.
- Not done (by brief): uploads, new icons, screens, `assets.md` rows (added at upload).
- Unverified: icons read in place on lane and Ice Blocks ground (M3-36). Transparency verified by the sheet (blue ground shows around rims).
