# M3-B: the world's stud look from the Surface Converter plugin
Tasks M3-10 (tech-lead, sonnet), M3-11 L (builder, sonnet). Quality pass: **Function** and Look check by the art-director at M3-23.

## The brief (the manager's words, 2026-11-26)
"maybe the other stud texture instead of this one. like this grey part I get from my surface converter" (screenshot: a grey part converted by the plugin's "Studs" surface: square studs with a light raised rim and a dark inner shadow, read clearly at a distance). Replace the world's baked stud MaterialVariant look with that look; find what the plugin applies and reproduce it in the repo's build scripts; keep M2-04's no-flicker result.

## Goal and player outcome
The ground, walls and built parts read as clear square studs from near and far, like the manager's grey part.

## Work and who
| Id | Task | Owner | Model | Inputs | Owned files | Depends on | Checks | Evidence |
|---|---|---|---|---|---|---|---|---|
| M3-10 L | Diagnosis: find the converted part (ask via `manager-todo` Q8 only if it is not in the open place or the plugin is not installed; default PROVISIONAL: reproduce from the screenshot's description), read what the plugin set on it (SurfaceType/Texture/Decal/SurfaceAppearance/MaterialVariant, image ids, tile size, which faces), say whether it works on every face and on rotated parts, how it behaves at quality levels 1, 5, 10 and at 5, 40 and 100 studs, and whether it can be reproduced from a script in edit mode without the plugin (only what the plugin applies; no decompiling the plugin, no copying its assets: reproduce the look with our own image) | tech-lead | sonnet (opus if two attempts fail) | the screenshot in `decisions.md` 2026-11-26 note 1, `m2-world-fixes.md`, `verification/m2-04-stud.md`, `studio/SetupStud.lua`, `Tokens.stud` | `verification/m3-10-stud-diagnosis.md` | none | the report names the exact properties and a recipe | `verification/m3-10-stud-diagnosis.md` |
| M3-11 L | Reproduce the look in `studio/SetupStud.lua` and the build helper every world script uses (`apply stud` in one place); our own stud image (Blender/ffmpeg/PIL, no plugin asset), upload to the group (pack-approved), update `Tokens.stud` and `assets.md`; re-run the strip; keep the no-flicker result: `StudDistance` at 5, 40, 100 studs and levels 1, 5, 10 still passes; test a rotated part and tiles across neighbouring parts | builder | sonnet | M3-10 report, `m2-world-fixes.md` | `studio/SetupStud.lua`, `studio/lib/` stud helper, `assets-src/stud/*`, `Tokens.stud` in both skins, `studio/checks/StudDistance.lua` | M3-10 | `StudDistance` PASS; a screenshot sheet at three distances beside the manager's grey part; `SetupStud` can run on an empty place | `verification/m3-11-stud.md` |

## Acceptance criteria
1. The stud on a built part looks like the plugin's grey part (square studs, light rim, dark inner shadow) in a screenshot pair.
2. No flicker at 5, 40, 100 studs and quality 1, 5, 10 (`StudDistance`).
3. Every world script reaches the look through the one helper, so M3's parts get it by default; the style guide's smooth list stays smooth.
4. Nothing in the repo copies the plugin's assets or code.

## Risks
The plugin's look may be a legacy surface type that behaves differently on rotated parts or on new materials; a 2-stud ground variant may be needed (style guide section 13).

## Not asked for (do not build)
A different stud shape than the plugin's; stud on UI (the UI tile is the kit's); a per-player stud setting; anything from the plugin's own files.

## M3-11 as built (builder, 2026-11-26): the helper every build script uses
`studio/lib/StudLook.lua` is the ONE place the look is applied. A `studio/` script loads it with the 3-line snippet in the file's header (it fetches the module over the sync; a studio script cannot `require` another). No build script sets `Material`, `MaterialVariant` or a `*Surface` itself any more.
```lua
StudLook.apply(part, opts?)   -- Block Part / WedgePart: Plastic, MaterialVariant "", Top = Studs, Bottom = Smooth, the four sides Studs when the part is >= 1 stud tall (else Smooth)
                              -- cylinder / ball Part, MeshPart, UnionOperation: SmoothPlastic + the `Stud` variant, all faces Smooth (legacy studs cannot draw there)
                              -- opts.smooth = true  -> the style guide's smooth list (SmoothPlastic, no variant, all Smooth);  opts.neon = true -> Neon, no variant
                              -- opts.faces = "top" | "all" | {"Top","Front",...} overrides which faces carry studs
StudLook.tree(root, opts?)    -- apply to every BasePart under root; opts.skip(part) -> true leaves one alone
StudLook.audit(root, opts?)   -- no changes: { parts, studded, variantMesh, smooth, invisible, bad = {...}, fractional = {...} }; opts.skip, opts.smoothNames
StudLook.variantName          -- "Stud"
```
In the build scripts: `mk(...)` / `part(...)` / `rect(...)` call `StudLook.apply(p)` for visible parts and `StudLook.apply(p, { smooth = true })` for invisible blockers; `BuildSlice.mk` also takes `o.stud` (the opts) per part. Hub / lane / zone builders of M3-12+ do the same, and end with `StudLook.audit(root)` (see the checks in BuildSlice and BuildStrip). Size parts in whole studs on X and Z (the audit lists the exceptions as `fractional`). Part `Color` tints the studs. A part meant to be smooth (neon lava, glowing rims, signs) gets `smooth` / `neon`.
Check: `studio/checks/StudLookCheck.lua`. Evidence: `verification/m3-11-stud-look.md`. Acceptance 1 and 2 (the screenshot pair, no flicker at 5/40/100 and quality 1/5/10) are on-screen checks owed to the main session. Acceptance 4 holds: no image, no upload, no plugin file. `Tokens.stud` is unchanged (its world map ids still feed the `Stud` variant for MeshParts); the plan's "our own stud image, upload" is dropped because the look is the engine's own.
