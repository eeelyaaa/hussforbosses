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
-- M5-B-2: the 37th creature z1_t0, the punching-bag boss: a real row (standIn = false) with the same keys as brickbrawl's, ids 0.
do
	local C = M.creatures
	C.z1_t0 = {
		model = "Boss_z1_t0_stub", bodyType = 5, standIn = false, heightStuds = 4.05,
		groups = { Body = 0, Upper = 0, Head = 0, Sig = 0, FistL = 0, FistR = 0 }, textureId = 0,
	}
end
-- M6-CR-S1: batch A and the day-7 special as REAL rows with brickbrawl's keys, ids 0 (a stub row is never imported: it is the shape, so a skin swap meets the
-- same keys). bodyType and heightStuds are the structure, as in brickbrawl; `neon` is on the same rows.
do
	local C = M.creatures
	local function real(id, bodyType, height, groupNames, neonNames)
		local groups, neon = {}, nil
		for _, g in ipairs(groupNames) do
			groups[g] = 0
		end
		if neonNames then
			neon = {}
			for _, g in ipairs(neonNames) do
				neon[g] = 0
			end
		end
		C[id] = { model = "Boss_" .. id .. "_stub", bodyType = bodyType, standIn = false, heightStuds = height, groups = groups, textureId = 0, neon = neon }
	end
	real("z1_t2", 1, 5.3, { "Body", "FistL", "FistR", "Head", "LegL", "LegR", "Sig" })
	real("z1_t3", 6, 6.8, { "Body", "FistL", "FistR", "Head", "WingL", "WingR" })
	real("z1_t4", 4, 8.3, { "Body", "FistL", "FistR", "Head", "LegL", "LegR" })
	real("z1_t5", 1, 10.9, { "Body", "FistL", "FistR", "Head", "LegL", "LegR", "Sig" }, { "Head" })
	real("z1_t6", 1, 14, { "Body", "FistL", "FistR", "Head", "LegL", "LegR", "Sig" }, { "Sig" })
	real("z2_t1", 2, 4, { "Body", "FistL", "FistR", "Head", "Sig" })
	real("z2_t3", 3, 6.8, { "Body", "FistL", "FistR", "Head", "TailA", "TailB" })
	real("z2_t4", 1, 8.3, { "Body", "FistL", "FistR", "Head", "LegL", "LegR", "Sig" })
	real("z2_t5", 5, 10.9, { "Body", "FistL", "FistR", "Head", "Sig", "Upper" }, { "Sig" })
	real("z2_t6", 4, 14, { "Body", "FistL", "FistR", "Head", "LegL", "LegR", "Sig" }, { "Sig" })
	real("sp_champ", 1, 9, { "Body", "FistL", "FistR", "Head", "Sig" }, { "Body", "Head" })
end
-- M6-CR-S2: batch B as REAL rows with brickbrawl's keys, ids 0 (bodyType 7 = the floater; the owl's neon keys are its piece names).
do
	local C = M.creatures
	local function real(id, bodyType, height, groupNames, neonNames)
		local groups, neon = {}, nil
		for _, g in ipairs(groupNames) do
			groups[g] = 0
		end
		if neonNames then
			neon = {}
			for _, g in ipairs(neonNames) do
				neon[g] = 0
			end
		end
		C[id] = { model = "Boss_" .. id .. "_stub", bodyType = bodyType, standIn = false, heightStuds = height, groups = groups, textureId = 0, neon = neon }
	end
	real("z3_t1", 2, 4, { "Body", "FistL", "FistR", "Head", "Sig" })
	real("z3_t2", 6, 5.3, { "Body", "FistL", "FistR", "Head", "Sig", "WingL", "WingR" })
	real("z3_t4", 7, 8.3, { "Body", "FistL", "FistR", "Head", "Legs", "Sig" })
	real("z3_t5", 2, 10.9, { "Body", "FistL", "FistR", "Head", "Sig" }, { "Sig" })
	real("z3_t6", 7, 14, { "Body", "FistL", "FistL2", "FistR", "FistR2", "Head", "Legs" }, { "Body", "FistL", "FistR" })
	real("z4_t1", 2, 4, { "Body", "FistL", "FistR", "Head", "Sig" })
	real("z4_t2", 2, 5.3, { "Body", "FistL", "FistR", "Head", "Sig" })
	real("z4_t3", 3, 6.8, { "Body", "FistL", "FistR", "Head", "TailA", "TailB" })
	real("z4_t5", 1, 10.9, { "Body", "FistL", "FistR", "Head", "LegL", "LegR", "Sig" }, { "Sig" })
	real("z4_t6", 6, 14, { "Body", "FistL", "FistR", "Head", "WingL", "WingR" },
		{ "WingL_Neon1", "WingL_Neon2", "WingL_Neon3", "WingR_Neon1", "WingR_Neon2", "WingR_Neon3" })
end
-- M6-CR-S3: batch C as REAL rows with brickbrawl's keys, ids 0 (Orbit Jelly bodyType 7; Cinder Newt's neon keys are its five fuse piece names).
do
	local C = M.creatures
	local function real(id, bodyType, height, groupNames, neonNames)
		local groups, neon = {}, nil
		for _, g in ipairs(groupNames) do
			groups[g] = 0
		end
		if neonNames then
			neon = {}
			for _, g in ipairs(neonNames) do
				neon[g] = 0
			end
		end
		C[id] = { model = "Boss_" .. id .. "_stub", bodyType = bodyType, standIn = false, heightStuds = height, groups = groups, textureId = 0, neon = neon }
	end
	real("z5_t1", 3, 4, { "Body", "FistL", "FistR", "Head", "TailA", "TailB" }, { "Body_Neon1", "Body_Neon2", "Body_Neon3", "TailB_Neon1", "TailB_Neon2" })
	real("z5_t2", 6, 5.3, { "Body", "FistL", "FistR", "Head", "Sig", "WingL", "WingR" }, { "Body" })
	real("z5_t3", 4, 6.8, { "Body", "FistL", "FistR", "Head", "LegL", "LegR", "Sig" }, { "Body" })
	real("z5_t4", 1, 8.3, { "Body", "FistL", "FistR", "Head" }, { "Body", "FistL", "FistR", "Head" })
	real("z5_t6", 5, 14, { "Body", "FistL", "FistR", "Head", "Upper" }, { "Body", "FistL", "FistR", "Head" })
	real("z6_t1", 2, 4, { "Body", "FistL", "FistR", "Head", "Sig" }, { "Sig" })
	real("z6_t2", 7, 5.3, { "Body", "FistL", "FistR", "Head", "Legs", "Sig" }, { "Head" })
	real("z6_t3", 3, 6.8, { "Body", "FistL", "FistR", "Head", "TailA", "TailB" }, { "Body", "TailA", "TailB" })
	real("z6_t4", 5, 8.3, { "Body", "FistL", "FistR", "Head", "Upper" }, { "Upper" })
	real("z6_t5", 1, 10.9, { "Body", "FistL", "FistR", "Head", "LegL", "LegR", "Sig" }, { "Body", "Head" })
end
-- M7 (W1 merge, 2026-12-02): STAND-IN row for the Boss Hour giant sp_giant ("Grumble Hill", PROVISIONAL) until its import lands
-- (verification/m7-model-import.md; the real row replaces this one, standIn = false). Draws z1_t6 (Star Golem) at the giant's 28 studs
-- (Config.Giant.ROOM_HEIGHT; Systems/Roam scales the room copy to that height anyway), as the Titan's look rule.
do
	local C = M.creatures
	C.sp_giant = {
		model = C.z1_t6.model, bodyType = C.z1_t6.bodyType, heightStuds = 28, groups = C.z1_t6.groups, textureId = C.z1_t6.textureId,
		standIn = true, baseId = "z1_t6", scale = 28 / C.z1_t6.heightStuds,
	}
end
-- M5 G1 (M5-Z-3 patch 1): the voxel guide arrow. The stub's stand-in: ids 0 (Controllers/Arrow draws the old arrow), same key as brickbrawl
M.arrow = { meshId = 0, textureId = 0 }

-- M6-CASH: the stub's stand-in, ids 0 (Controllers/Base keeps the green slabs), same key as brickbrawl
M.cashPile = { S = 0, M = 0, B = 0, textureId = 0 }

return M
