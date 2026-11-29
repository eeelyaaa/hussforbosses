# M5 model import (main session, 2026-11-28 23:46): Studio 3D importer, Creator "Huss for Bosses" selected, preset Last Imported
Models moved to `ServerStorage.BossScratch` (anchored, collision off). Exists only in the place until saved.
| Model | Texture | Meshes |
|---|---|---|
| arrow_voxel | 110415555418961 | Body 97226383534612 |
| z1_t0_atlas (Bag Brute) | 113112061048743 | Body 133892211961204, Upper 84581896071166, Head 120964791495910, Sig 86887274327743, FistL 105311667460403, FistR 136911108164789 |
Portrait z1_t0 image id 110849410048143 (decal 116178491705748), not wired.
TO WIRE (B-2, wave 2): `Skins/*/Models.lua` z1_t0 groups + textureId (stub skin keeps stand-ins, same keys), `M.arrow = { meshId = 97226383534612, textureId = 110415555418961 }`, `Icons` portrait key for z1_t0, SetupBosses for z1_t0 (Color white fix), Bag Brute pose values measured.
FINDING (G10, asset ownership): `MarketplaceService:GetProductInfo` on these new meshes reports Creator = User ixClassic (28683760) although the importer's Creator dropdown had "Huss for Bosses" ticked (options seen: Me, Deja Kill, Huss for Bosses, R-Classics, stellic | brand). So choosing the group in the importer does NOT put meshes under the group on this account, or GetProductInfo reports the uploader for meshes. Re-importing does not fix it. Decals and audio uploaded through the Creator Hub ARE group-owned. Question for the manager (manager-todo): whether user-owned meshes are acceptable for a group game (they load in the group's place), or the meshes must be uploaded another way (Creator Hub model upload under the group / Open Cloud). The G10 row stays FAIL-by-rule with this note.
