# M3-F9-3 pet import (main session, 2026-11-28 00:27)
Studio 3D importer, 7 FBX from `assets-src/models/pets/`, preset Last Imported, creator the group. All 7 green.
Models moved to `ServerStorage.PetScratch` (anchored, collision off). The importer uploaded one atlas copy per pet.
Exists only in the place until saved. Covered by TEAM CALL M3-R7 (pets are the manager's F9; listed for the review).

| Pet | Texture | Meshes |
|---|---|---|
| pet_power | 110221857072688 | Body 83900062237181, Head 81555873851374, FistL 126418237717738, FistR 133062544417882 |
| pet_cash | 126367386882295 | Body 87262301729968, Head 115980511955986, WingL 120256733943318, WingR 75492084214465 |
| pet_zoom | 82677085445930 | Body 132643929359479, Head 90286052640387, Sig 82927700775504, SigFlame 109583608307031 |
| pet_brawler | 81191028060902 | Body 123802319162478, Head 110336607731639, FistL 81029143070633, FistR 107855578339173 |
| pet_guard | 105246990030462 | Body 103025947236096, Head 87385762018804, Sig 118536482003718 |
| pet_focus | 107058375766290 | Body 113916653140794, Head 131446435277638, Sig 85921863847787 |
| pet_vault | 100991053607070 | Body 84116227671432, Head 101457264987030, Sig 81295943938305 |

Not done: portraits (7 PNG in `assets-src/renders/pet_<id>.png`) not uploaded yet; `Icons.pet_<id>` stay 0.
Not looked at next to an avatar yet. MeshPart Color still the importer grey: SetupPets must set white.
