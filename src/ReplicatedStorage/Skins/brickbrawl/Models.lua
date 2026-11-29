--!strict
-- brickbrawl / Models: model name per id (creatures, bags, hazards, gloves, props). Structure (moving-group names, pivots, heights per tier) stays in Shared/Moves
-- M1-03 (modeler-3d): creatures.z1_t1 and gloves, per contract F. Mesh ids wired at M1-17 (atlas route, B4) from the Studio import (assets.md).
-- The meshes come from tools/blender/ (build_boss.py, build_gloves.py); the pivots in numbers are in
-- assets-src/models/z1_t1.groups.json and gloves.groups.json. bags, hazards and clips are filled by their owners.
local M: any = {
	creatures = {
		z1_t1 = {
			model = "Boss_z1_t1",
			bodyType = 2,
			standIn = false,
			heightStuds = 4,
			-- mesh id per group, atlas route (one mesh per group)
			groups = {
				Body = 124930310883753, Head = 111961754367044, Sig = 110959131671988,
				FistL = 123078999255876, FistR = 109820571392209,
			},
			-- the shared atlas (boss-atlas.png, uploaded by the importer); every atlas MeshPart carries it as TextureID, Color white (B4, M1-17)
			textureId = 116542096217311,
		},
		z2_t2 = {
			model = "Boss_z2_t2",
			bodyType = 3,
			standIn = false,
			heightStuds = 5.3,
			-- M2 import 2026-11-26 (main session, Studio 3D importer, creator the group); shared atlas HFB Boss Atlas M2b (fix-pass re-import 2026-11-26)
			groups = { Body = 86635252190823, Head = 92480351659598, FistL = 110304413948016, FistR = 76594033350875, TailA = 84620791590064, TailB = 109535509730296 },
			textureId = 131662969906561,
		},
		z3_t3 = {
			model = "Boss_z3_t3",
			bodyType = 5,
			standIn = false,
			heightStuds = 6.8,
			-- M2 import 2026-11-26 (main session, Studio 3D importer, creator the group); shared atlas HFB Boss Atlas M2b (fix-pass re-import 2026-11-26)
			groups = { Body = 72958695042638, Upper = 120223582736801, Head = 101148513208139, FistL = 119929680357524, FistR = 99980588152630 },
			textureId = 131662969906561,
		},
		z4_t4 = {
			model = "Boss_z4_t4",
			bodyType = 1,
			standIn = false,
			heightStuds = 8.3,
			-- M2 import 2026-11-26 (main session, Studio 3D importer, creator the group); shared atlas HFB Boss Atlas M2b (fix-pass re-import 2026-11-26)
			groups = { Body = 121945055273244, Head = 116859351158815, FistL = 72856501334740, FistR = 87415690784851 },
			textureId = 131662969906561,
		},
		z5_t5 = {
			model = "Boss_z5_t5",
			bodyType = 3,
			standIn = false,
			heightStuds = 10.9,
			-- M2 import 2026-11-26 (main session, Studio 3D importer, creator the group); shared atlas HFB Boss Atlas M2b (fix-pass re-import 2026-11-26)
			groups = { Body = 105363820205535, Head = 73984879618041, FistL = 127795680987940, FistR = 75544402492491, TailA = 81054688719818, TailB = 91636845515290 },
			textureId = 131662969906561,
		},
		z6_t6 = {
			model = "Boss_z6_t6",
			bodyType = 1,
			standIn = false,
			heightStuds = 14,
			-- M2 import 2026-11-26 (main session, Studio 3D importer, creator the group); shared atlas HFB Boss Atlas M2b (fix-pass re-import 2026-11-26)
			groups = { Body = 80783494035999, Head = 118805192049060, FistL = 87353624750499, FistR = 120847069623083, Sig = 104123716997259 },
			textureId = 131662969906561,
		},
	},
	-- M3-18/19 (W1-A): the model names the world builds. bags[tier] = a model in ServerStorage.BagModels (studio/BuildBags.lua), cloned as `Look` under
	-- each plot's Bag by the tier swap (plot attribute BagTier); hazards[id] = the tagged model (HFB_Hazard, HazardId) under Workspace.Zones.Z<id>.
	bags = { "Bag_Starter", "Bag_Sand", "Bag_Plank", "Bag_Ice", "Bag_Lava", "Bag_Star" },
	hazards = { "Hazard_Log", "Hazard_2", "Hazard_3", "Hazard_4", "Hazard_5", "Hazard_6" },
	gloves = {
		model = "Gloves",
		groups = { GloveL = 76241603600658, GloveR = 110446020050450 },
		textureId = 116542096217311, -- same atlas; Color white
	},
	-- M3-F9-5 (pets, F9): one row per pet id (Ids.PETS). model = the template name under ReplicatedStorage.PetTemplates (built by studio/SetupPets.lua);
	-- groups = mesh id per moving group (one mesh per group, Body is the root); textureId = that pet's atlas copy (each pet's importer upload).
	-- Structure (follow pose, idle tells, pivots) stays outside the skin: Config/PetsLook and studio/data/<id>.groups.lua.
	pets = {
		pet_power = {
			model = "Pet_pet_power",
			groups = { Body = 83900062237181, Head = 81555873851374, FistL = 126418237717738, FistR = 133062544417882 },
			textureId = 110221857072688, -- M3-F9-3 import 2026-11-28 (team/verification/m3-f9-pet-import.md)
		},
		pet_cash = {
			model = "Pet_pet_cash",
			groups = { Body = 87262301729968, Head = 115980511955986, WingL = 120256733943318, WingR = 75492084214465 },
			textureId = 126367386882295, -- M3-F9-3 import 2026-11-28 (team/verification/m3-f9-pet-import.md)
		},
		pet_zoom = {
			model = "Pet_pet_zoom",
			groups = { Body = 132643929359479, Head = 90286052640387, Sig = 82927700775504, SigFlame = 109583608307031 },
			textureId = 82677085445930, -- M3-F9-3 import 2026-11-28 (team/verification/m3-f9-pet-import.md)
		},
		pet_brawler = {
			model = "Pet_pet_brawler",
			groups = { Body = 123802319162478, Head = 110336607731639, FistL = 81029143070633, FistR = 107855578339173 },
			textureId = 81191028060902, -- M3-F9-3 import 2026-11-28 (team/verification/m3-f9-pet-import.md)
		},
		pet_guard = {
			model = "Pet_pet_guard",
			groups = { Body = 103025947236096, Head = 87385762018804, Sig = 118536482003718 },
			textureId = 105246990030462, -- M3-F9-3 import 2026-11-28 (team/verification/m3-f9-pet-import.md)
		},
		pet_focus = {
			model = "Pet_pet_focus",
			groups = { Body = 113916653140794, Head = 131446435277638, Sig = 85921863847787 },
			textureId = 107058375766290, -- M3-F9-3 import 2026-11-28 (team/verification/m3-f9-pet-import.md)
		},
		pet_vault = {
			model = "Pet_pet_vault",
			groups = { Body = 84116227671432, Head = 101457264987030, Sig = 81295943938305 },
			textureId = 100991053607070, -- M3-F9-3 import 2026-11-28 (team/verification/m3-f9-pet-import.md)
		},
	},
	-- Avatar punch clips (M1-10): published Animation ids, 0 until published (MS-B1). R15 ids in `clips`, R6 in
	-- `clipsR6` (a clip only plays on its own rig type). Brief: team/verification/m1-10-avatar.md.
	-- M2-23: flinch, carryHold, knockdown, stun (published 2026-11-26 under the group by the main session, Explorer Save to Roblox).
	clips = { jab3 = 107079293119205, bigThird = 85557599926728, flinch = 134871997175385, carryHold = 104908826483350, knockdown = 128104978695493, stun = 105520069391796 },
	clipsR6 = { jab3 = 131510122151794, bigThird = 112874224987934, flinch = 115934676015982, carryHold = 115818486780894, knockdown = 77300258469560, stun = 135578946454442 },
}

-- M3-F1-2 (TEAM CALL M3-R1, option d): the 30 creatures with no model yet. An unmodelled z<a>_t<b> draws its own zone's modelled boss
-- (z<a>_t<a>) at tier b's size, with its own name, numbers, rarity tag and the body type's moves. One row per id, standIn = true, baseId = the
-- boss drawn, scale = heightStuds / the base's heightStuds (applied at spawn: Shared/Skin.creature, studio/SetupBosses.lua). heightStuds is the
-- modelled boss of that tier (z<b>_t<b>), so a stand-in and the real thing of one tier are the same height. When a creature's own model is
-- imported its row is replaced by a full row (standIn = false) and nothing else changes.
do
	local C = M.creatures
	local TIER_H = { C.z1_t1.heightStuds, C.z2_t2.heightStuds, C.z3_t3.heightStuds, C.z4_t4.heightStuds, C.z5_t5.heightStuds, C.z6_t6.heightStuds }
	for zone = 1, 6 do
		local baseId = ("z%d_t%d"):format(zone, zone)
		local base = C[baseId]
		for tier = 1, 6 do
			local id = ("z%d_t%d"):format(zone, tier)
			if tier ~= zone then
				C[id] = {
					model = base.model, bodyType = base.bodyType, heightStuds = TIER_H[tier], groups = base.groups, textureId = base.textureId,
					standIn = true, baseId = baseId, scale = TIER_H[tier] / base.heightStuds,
				}
			end
		end
	end
end
-- M5-B-2 (m5-contract.md section 2; D 3; requirements/m5-bag-boss-look.md): the 37th creature z1_t0, the punching-bag boss "Bag Brute"
-- (swayer, body type 5, a tier 1 boss's height 4.05). A real model, no longer a stand-in: the importer's meshes (team/verification/m5-model-import.md,
-- 2026-11-28, Studio 3D importer; one mesh per moving group, the m5 atlas) built into Boss_z1_t0 by studio/SetupBosses.lua. Sig (the snapped chain
-- and hook) rides Head, Head and the fists ride Upper (Shared/Moves/_geo.lua z1_t0, sig/z1_t0.lua).
do
	local C = M.creatures
	C.z1_t0 = {
		model = "Boss_z1_t0",
		bodyType = 5,
		standIn = false,
		heightStuds = 4.05,
		groups = { Body = 133892211961204, Upper = 84581896071166, Head = 120964791495910, Sig = 86887274327743, FistL = 105311667460403, FistR = 136911108164789 },
		textureId = 113112061048743,
	}
end
-- M5 G1 (M5-Z-3 patch 1): the voxel guide arrow. W1-FIX: wired from the main session's import (verification/m5-model-import.md:
-- arrow_voxel, Body mesh 97226383534612, atlas 110415555418961; the stub skin keeps 0 = the old arrow)
M.arrow = { meshId = 97226383534612, textureId = 110415555418961 }

return M
