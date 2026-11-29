--!strict
-- stub / Models: grey 5-group boxes. "Boss_z1_t1_stub" is built by studio/CheckSkin.lua at run time
-- (ServerStorage.HFB_SkinCheck), never placed in the real world. Ids 0: nothing uploaded.
local M: any = {
	creatures = {
		z1_t1 = { model = "Boss_z1_t1_stub", bodyType = 2, standIn = false, heightStuds = 4, groups = { Body = 0, Head = 0, Sig = 0, FistL = 0, FistR = 0 }, textureId = 0 },
		z2_t2 = { model = "Boss_z2_t2_stub", bodyType = 2, standIn = false, heightStuds = 4, groups = { Body = 0, Head = 0, FistL = 0, FistR = 0, TailA = 0, TailB = 0 }, textureId = 0 },
		z3_t3 = { model = "Boss_z3_t3_stub", bodyType = 2, standIn = false, heightStuds = 4, groups = { Body = 0, Upper = 0, Head = 0, FistL = 0, FistR = 0 }, textureId = 0 },
		z4_t4 = { model = "Boss_z4_t4_stub", bodyType = 2, standIn = false, heightStuds = 4, groups = { Body = 0, Head = 0, FistL = 0, FistR = 0 }, textureId = 0 },
		z5_t5 = { model = "Boss_z5_t5_stub", bodyType = 2, standIn = false, heightStuds = 4, groups = { Body = 0, Head = 0, FistL = 0, FistR = 0, TailA = 0, TailB = 0 }, textureId = 0 },
		z6_t6 = { model = "Boss_z6_t6_stub", bodyType = 2, standIn = false, heightStuds = 4, groups = { Body = 0, Head = 0, FistL = 0, FistR = 0, Sig = 0 }, textureId = 0 },
	},
	bags = { "Bag_t1_stub", "Bag_t2_stub", "Bag_t3_stub", "Bag_t4_stub", "Bag_t5_stub", "Bag_t6_stub" },
	hazards = { "Hazard_Log_stub", "Hazard_2_stub", "Hazard_3_stub", "Hazard_4_stub", "Hazard_5_stub", "Hazard_6_stub" },
	gloves = { model = "Gloves_stub", groups = { GloveL = 0, GloveR = 0 }, textureId = 0 }, -- M1-17: mirrors brickbrawl (textureId = the shared atlas)
	-- M3-F9-5 (pets, F9): one row per pet id (Ids.PETS). model = the template name under ReplicatedStorage.PetTemplates (built by studio/SetupPets.lua);
	-- groups = mesh id per moving group (one mesh per group, Body is the root); textureId = that pet's atlas copy (each pet's importer upload).
	-- Structure (follow pose, idle tells, pivots) stays outside the skin: Config/PetsLook and studio/data/<id>.groups.lua.
	pets = {
		pet_power = { model = "Pet_pet_power_stub", groups = { Body = 0, Head = 0, FistL = 0, FistR = 0 }, textureId = 0 },
		pet_cash = { model = "Pet_pet_cash_stub", groups = { Body = 0, Head = 0, WingL = 0, WingR = 0 }, textureId = 0 },
		pet_zoom = { model = "Pet_pet_zoom_stub", groups = { Body = 0, Head = 0, Sig = 0, SigFlame = 0 }, textureId = 0 },
		pet_brawler = { model = "Pet_pet_brawler_stub", groups = { Body = 0, Head = 0, FistL = 0, FistR = 0 }, textureId = 0 },
		pet_guard = { model = "Pet_pet_guard_stub", groups = { Body = 0, Head = 0, Sig = 0 }, textureId = 0 },
		pet_focus = { model = "Pet_pet_focus_stub", groups = { Body = 0, Head = 0, Sig = 0 }, textureId = 0 },
		pet_vault = { model = "Pet_pet_vault_stub", groups = { Body = 0, Head = 0, Sig = 0 }, textureId = 0 },
	},
	clips = { jab3 = 0, bigThird = 0, flinch = 0, carryHold = 0, knockdown = 0, stun = 0 },
	clipsR6 = { jab3 = 0, bigThird = 0, flinch = 0, carryHold = 0, knockdown = 0, stun = 0 },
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
-- M5-C-1 (m5-contract.md section 2; D 3): the 37th creature z1_t0, the punching-bag boss (swayer, body type 5, a tier 1 boss's
-- height). STAND-IN until M5-B-2 imports its voxel model (B-1 builds it): it draws the modelled swayer z3_t3 at tier 1's height,
-- like the 30. B-2 replaces this row with a full row (model, groups Body/Head/FistL/FistR/Sig = chain and hook, standIn false).
do
	local C = M.creatures
	local base = C.z3_t3
	C.z1_t0 = {
		model = base.model, bodyType = base.bodyType, heightStuds = C.z1_t1.heightStuds, groups = base.groups, textureId = base.textureId,
		standIn = true, baseId = "z3_t3", scale = C.z1_t1.heightStuds / base.heightStuds,
	}
end
-- M5 G1 (M5-Z-3 patch 1): the voxel guide arrow; ids 0 until the main session imports assets-src/models/arrow_voxel.fbx (Controllers/Arrow draws the old arrow meanwhile)
M.arrow = { meshId = 0, textureId = 0 }

return M
