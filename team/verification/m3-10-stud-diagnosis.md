# M3-10: what the manager's Surface Converter "Studs" applies (tech-lead, 2026-11-26)

## Read back (Studio MCP, edit mode, studio lock held then released; place not modified, no test part needed)
Found `Workspace.Part` (plain Part, 4 x 1 x 2, at 495.4, 0.5, 409.3: in the StudProof strip area; the only grey part with all six faces studded; no "HUSS" part exists by name, sign is probably a SurfaceGui/other).
- Material Plastic, MaterialVariant empty, Color 0.639, 0.635, 0.647 (default Plastic grey), Transparency 0.
- TopSurface, BottomSurface, FrontSurface, BackSurface, LeftSurface, RightSurface: all `Enum.SurfaceType.Studs`.
- Children/descendants: none (no Texture, no Decal, no attributes, no MaterialVariant).
- Compare world: `MaterialService.Stud` (SmoothPlastic variant, baked colour map) plus Top/Bottom = Smooth on built parts. Other grey parts in the place (Plates, spawns, R6 dummy) carry the default Top=Studs, Bottom=Inlet.

## Conclusion
The plugin applies nothing but Roblox's built-in legacy SurfaceType Studs on every face of a Plastic part. The "light raised rim, dark inner shadow" is the engine's own stud mesh/shading, not an image. No asset ids, no owner to worry about, nothing to upload.

## Recipe for the builder (M3-11)
For each built part that should show the stud:
1. `Material = Enum.Material.Plastic` (SmoothPlastic hides legacy surfaces) and `MaterialVariant = ""` (a variant replaces the part's rendering and suppresses the legacy stud; do not set "Stud").
2. `TopSurface = Studs` (floors, tops). Add Front/Back/Left/Right/Bottom = Studs only for parts the manager wants studded on every face (the screenshot part has all six). Keep Bottom = Smooth for hidden undersides.
3. Part colour tints the stud correctly (it is per-part Color). The stud grid is world-aligned to the part's face, 1 stud = 1 stud, so sizes should be whole studs for clean rows.
4. Not for MeshParts or unions (legacy studs render only on Part/WedgeParts); keep the `Stud` variant or a Texture there.
5. Cost: zero extra instances, zero extra memory, no uploads. Cheaper than the variant (3 maps).
6. Remove SetupStud promotion from build scripts: `BuildSlice`/`BuildHazards`/`BuildReviewLine` currently force SmoothPlastic + variant + Smooth surfaces; swap to the above via one helper. Floors only studded on Top: a very large floor is one part, studs drawn by the engine.

## Risks
- Legacy studs may be culled/faded by the engine at long range and by lower graphics quality: not measured; the original M2-04 flicker (normal map fading) was a different mechanism. On-screen check owed: 10/40/100 studs, quality 1/5/10, phone-width.
- Neon/glass/other materials ignore studs; only Plastic.
- Parts at very large size (over 200 studs) still draw studs at 1:1 stud spacing: many studs, check frame time on the ground slabs.
- Terrain returned as a stud-surfaced "part" in the read: ignore.

## Fallback if the engine stud is judged too soft at range
A new baked-colour MaterialVariant (already exists: `worldColorBakedMapId`); keep it for MeshParts and as the fallback.

## TEAM CALL
Reproduce with SurfaceType Studs on Plastic (no variant); keep the Stud variant only for MeshParts/unions. Log in decisions.md.
