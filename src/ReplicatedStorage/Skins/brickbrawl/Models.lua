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
			groups = { Body = 139462328244535, Head = 106148839740963, FistL = 107125250497941, FistR = 127157850901948, TailA = 121340283922113, TailB = 111706084534539 },
			textureId = 87329495141565, -- M6 re-import under the GROUP 2026-11-29 (verification/m6-model-import.md)
		},
		z3_t3 = {
			model = "Boss_z3_t3",
			bodyType = 5,
			standIn = false,
			heightStuds = 6.8,
			-- M2 import 2026-11-26 (main session, Studio 3D importer, creator the group); shared atlas HFB Boss Atlas M2b (fix-pass re-import 2026-11-26)
			groups = { Body = 81601070748932, Upper = 76333994880893, Head = 139630255700387, FistL = 85775880347079, FistR = 95636257907718 },
			textureId = 117996341077751, -- M6 re-import under the GROUP
		},
		z4_t4 = {
			model = "Boss_z4_t4",
			bodyType = 1,
			standIn = false,
			heightStuds = 8.3,
			-- M2 import 2026-11-26 (main session, Studio 3D importer, creator the group); shared atlas HFB Boss Atlas M2b (fix-pass re-import 2026-11-26)
			groups = { Body = 124957167224235, Head = 136939538977008, FistL = 79266231652762, FistR = 89492829619253 },
			textureId = 74068602503142, -- M6 re-import under the GROUP
		},
		z5_t5 = {
			model = "Boss_z5_t5",
			bodyType = 3,
			standIn = false,
			heightStuds = 10.9,
			-- M2 import 2026-11-26 (main session, Studio 3D importer, creator the group); shared atlas HFB Boss Atlas M2b (fix-pass re-import 2026-11-26)
			groups = { Body = 103282921017611, Head = 136161042446211, FistL = 126755404454839, FistR = 98347028593174, TailA = 125370730709848, TailB = 85125809869888 },
			textureId = 82275866413034, -- M6 re-import under the GROUP
		},
		z6_t6 = {
			model = "Boss_z6_t6",
			bodyType = 1,
			standIn = false,
			heightStuds = 14,
			-- M2 import 2026-11-26 (main session, Studio 3D importer, creator the group); shared atlas HFB Boss Atlas M2b (fix-pass re-import 2026-11-26)
			groups = { Body = 114398831775686, Head = 134528919090279, FistL = 83497953623611, FistR = 73227556953251, Sig = 138718432503553 },
			textureId = 118160884059699, -- M6 re-import under the GROUP
		},
	},
	-- M3-18/19 (W1-A): the model names the world builds. bags[tier] = a model in ServerStorage.BagModels (studio/BuildBags.lua), cloned as `Look` under
	-- each plot's Bag by the tier swap (plot attribute BagTier); hazards[id] = the tagged model (HFB_Hazard, HazardId) under Workspace.Zones.Z<id>.
	bags = { "Bag_Starter", "Bag_Sand", "Bag_Plank", "Bag_Ice", "Bag_Lava", "Bag_Star", "Bag_Fossil" }, -- M75-MERGE: bags[7] = the Fossil Bag template (M75-BAG7B, ServerStorage.BagModels), drawn only while BAG7 is on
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
			groups = { Body = 122415170450804, Head = 132497335633110, FistL = 125936436606170, FistR = 70722866820215 },
			textureId = 120943394916077, -- M6 re-import under the GROUP 2026-11-29 (verification/m6-model-import.md; the M3-F9-3 user-owned copy is gone)
		},
		pet_cash = {
			model = "Pet_pet_cash",
			groups = { Body = 92571737693699, Head = 108345314963899, WingL = 101784295387716, WingR = 105129943036275 },
			textureId = 87270915018092, -- M6 re-import under the GROUP 2026-11-29 (verification/m6-model-import.md; the M3-F9-3 user-owned copy is gone)
		},
		pet_zoom = {
			model = "Pet_pet_zoom",
			groups = { Body = 125370083693252, Head = 123780440118840, Sig = 105926974146419, SigFlame = 128841078467695 },
			textureId = 130118476150359, -- M6 re-import under the GROUP 2026-11-29 (verification/m6-model-import.md; the M3-F9-3 user-owned copy is gone)
		},
		pet_brawler = {
			model = "Pet_pet_brawler",
			groups = { Body = 116202191237696, Head = 105372465878995, FistL = 117401308635711, FistR = 134315174224866 },
			textureId = 73137128168240, -- M6 re-import under the GROUP 2026-11-29 (verification/m6-model-import.md; the M3-F9-3 user-owned copy is gone)
		},
		pet_guard = {
			model = "Pet_pet_guard",
			groups = { Body = 92224488101946, Head = 71279079027045, Sig = 89356882170292 },
			textureId = 134477908898214, -- M6 re-import under the GROUP 2026-11-29 (verification/m6-model-import.md; the M3-F9-3 user-owned copy is gone)
		},
		pet_focus = {
			model = "Pet_pet_focus",
			groups = { Body = 115209948582706, Head = 102715902692307, Sig = 73979486925335 },
			textureId = 103226395799509, -- M6 re-import under the GROUP 2026-11-29 (verification/m6-model-import.md; the M3-F9-3 user-owned copy is gone)
		},
		pet_vault = {
			model = "Pet_pet_vault",
			groups = { Body = 96933996456730, Head = 95269204708514, Sig = 129470700198120 },
			textureId = 72727880585185, -- M6 re-import under the GROUP 2026-11-29 (verification/m6-model-import.md; the M3-F9-3 user-owned copy is gone)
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
		groups = { Body = 97904801549414, Upper = 102672089166566, Head = 95712722131788, Sig = 119065237486887, FistL = 129858358563130, FistR = 95487667412256 },
		textureId = 112007040486909, -- M6 re-import under the GROUP (the Z1 bag boss's own atlas)
	}
end
-- M6-CR-S1 (m6-contract.md section 6; verification/m6-model-import.md, the group's imports 2026-11-29): creature batch A (10 creatures) and the day-7 special
-- sp_champ (Champ Roo) as REAL rows (standIn = false), replacing the stand-in rows the loop above made for the nine of them and the special's M6-CT-1 stand-in.
-- groups = mesh id per moving group, textureId = batch A's one shared atlas (m6a-atlas.png); `neon` = the mesh id of each `<Group>_Neon` piece (a separate part
-- welded to its group by studio/SetupBosses.lua, Material Neon). bodyType: 1 biped (the four with LegL / LegR use Shared/Moves/legged), 2 squat, 3 tailed,
-- 4 charger, 5 swayer, 6 flyer. heightStuds = the tier's height (the special 9, Config.Rewards.DAY7.HEIGHT). Structure (pivots, trailing parts) is Moves/_geo.lua.
do
	local C = M.creatures
	local ATLAS = 89695215380874
	local function real(id, bodyType, height, groups, neon)
		C[id] = {
			model = "Boss_" .. id, bodyType = bodyType, standIn = false, heightStuds = height, groups = groups, textureId = ATLAS, neon = neon,
		}
	end
	real("z1_t2", 1, 5.3, { Body = 70783401987692, FistL = 83425138802284, FistR = 108683312744613, Head = 137681048374496, LegL = 132022784414858, LegR = 134731979611588, Sig = 90828133540284 })
	real("z1_t3", 6, 6.8, { Body = 123510628382511, FistL = 76308989703696, FistR = 88614117289611, Head = 120681702255370, WingL = 88899194956735, WingR = 128982894722394 })
	real("z1_t4", 4, 8.3, { Body = 100301985124001, FistL = 108713544074392, FistR = 111165017193122, Head = 131305498518755, LegL = 82228735951446, LegR = 138318623002722 })
	real("z1_t5", 1, 10.9, { Body = 122711432777853, FistL = 98981819097552, FistR = 71866576471446, Head = 80295565518689, LegL = 80909909222452, LegR = 112573892273444, Sig = 76667730403162 },
		{ Head = 94236666141616 })
	real("z1_t6", 1, 14, { Body = 78100433826877, FistL = 106488930320715, FistR = 78903564558818, Head = 94627125393776, LegL = 108590336982234, LegR = 109682030919524, Sig = 134186003100962 },
		{ Sig = 79432294543744 })
	real("z2_t1", 2, 4, { Body = 103909620757475, FistL = 82494778269164, FistR = 112587483107523, Head = 109570772430694, Sig = 107184116197960 })
	real("z2_t3", 3, 6.8, { Body = 82243240822557, FistL = 104035439941186, FistR = 129429862505202, Head = 138255757154462, TailA = 72703104236225, TailB = 76898928628226 })
	real("z2_t4", 1, 8.3, { Body = 115956123523043, FistL = 86948725632910, FistR = 83470046721886, Head = 94864222987143, LegL = 105255181525441, LegR = 119108083005712, Sig = 73669913578057 })
	real("z2_t5", 5, 10.9, { Body = 91917123432334, FistL = 109627867014603, FistR = 87347519775837, Head = 134419968985545, Sig = 99070278641423, Upper = 140580954059014 },
		{ Sig = 106015748167214 })
	real("z2_t6", 4, 14, { Body = 95870419283584, FistL = 82530669362605, FistR = 85419048531935, Head = 117018426914268, LegL = 87104893221446, LegR = 135195228018245, Sig = 112503119738723 },
		{ Sig = 121379481629585 })
	-- the day-7 special: bodyType 1 (the carry rock, the Geo fallback); no legs, no walk; its idle, joey jab and cheer are Moves/sig/sp_champ
	real("sp_champ", 1, 9, { Body = 120062524797531, FistL = 90815114948831, FistR = 88982555692955, Head = 109868725859340, Sig = 94126982473942 },
		{ Body = 91358533230576, Head = 71212062907219 })
end
-- M6-CR-S2 (verification/m6-model-import.md "Batch B", the group's imports 2026-11-30 02:26; requirements/m6-creatures-b.md): creature batch B, zones 3 and 4, as
-- REAL rows (standIn = false), replacing their stand-in rows. ONE texture for the batch (m6b-atlas.png, the importer uploaded it more than once: this id).
-- bodyType 7 = the tentacled floater (Shared/Moves/floater). `neon` = the mesh id of each Neon piece by its piece name: `<Group>_Neon` (welded to that group,
-- Material Neon, atlas), and Aurora Owl's `Wing<L|R>_Neon<1..3>` (welded to WingL / WingR, UNTEXTURED: BossFx steps their colour, Effects.creatureFx.z4_t6.aurora).
do
	local C = M.creatures
	local ATLAS = 107484821578647
	local function real(id, bodyType, height, groups, neon)
		C[id] = {
			model = "Boss_" .. id, bodyType = bodyType, standIn = false, heightStuds = height, groups = groups, textureId = ATLAS, neon = neon,
		}
	end
	real("z3_t1", 2, 4, { Body = 123665137938582, FistL = 103889966323524, FistR = 91466835000050, Head = 139877283553474, Sig = 96055983283943 })
	real("z3_t2", 6, 5.3, { Body = 115729901776308, FistL = 84929418314711, FistR = 132297359477982, Head = 105381328115837, Sig = 117233383311725, WingL = 84973556402931, WingR = 128384562733195 })
	real("z3_t4", 7, 8.3, { Body = 130577693148627, FistL = 71664763270263, FistR = 113140536506273, Head = 106948273064461, Legs = 82330695723981, Sig = 130714799705641 })
	real("z3_t5", 2, 10.9, { Body = 128090164859446, FistL = 84648779432190, FistR = 136955468155103, Head = 117176954099836, Sig = 109421268995397 },
		{ Sig = 74081474024215 })
	real("z3_t6", 7, 14, { Body = 130581833289169, FistL2 = 130211040712834, FistL = 122435881361975, FistR2 = 71758257403365, FistR = 126421415799983, Head = 123648589246596, Legs = 138516075491594 },
		{ Body = 71750683390703, FistL = 108007682180282, FistR = 73926798342141 })
	real("z4_t1", 2, 4, { Body = 105895134630013, FistL = 122698266848599, FistR = 91935959047172, Head = 70620393026288, Sig = 86450110136555 })
	real("z4_t2", 2, 5.3, { Body = 86303718792734, FistL = 94884229598571, FistR = 128095310032235, Head = 108528906986703, Sig = 107643683013750 })
	real("z4_t3", 3, 6.8, { Body = 85925832594434, FistL = 94171004644193, FistR = 122295454668610, Head = 84939849567647, TailA = 103075295311037, TailB = 97863835572537 })
	real("z4_t5", 1, 10.9, { Body = 104769431816493, FistL = 85900952652837, FistR = 86642852713273, Head = 92697065070219, LegL = 71014622335608, LegR = 79503258263978, Sig = 90235479727593 },
		{ Sig = 87471263015955 })
	real("z4_t6", 6, 14, { Body = 97996582203983, FistL = 81344549069936, FistR = 113693992494319, Head = 115771331239816, WingL = 118401832144654, WingR = 124422084768142 },
		{ WingL_Neon1 = 135395884970596, WingL_Neon2 = 124609247615574, WingL_Neon3 = 100084934277980, WingR_Neon1 = 72345042490262, WingR_Neon2 = 127899827871034, WingR_Neon3 = 135791011948300 })
end
-- M6-CR-S3 (verification/m6-model-import.md "Batch C", the group's imports 2026-11-30 03:14; requirements/m6-creatures-c.md): creature batch C, zones 5 and 6, as
-- REAL rows (standIn = false), replacing their stand-in rows: after it no zone row is a stand-in. ONE texture for the batch (m6c-atlas.png, uploaded more than once by
-- the importer: this id). bodyType 7 = Orbit Jelly on the floater. `neon` as batch B's: `<Group>_Neon` (welded to that group, Material Neon, atlas) and Cinder Newt's
-- fuse pieces `Body_Neon1..3`, `TailB_Neon1..2` (welded to Body / TailB, UNTEXTURED: BossFx steps their colour, Effects.creatureFx.z5_t1.fuse).
do
	local C = M.creatures
	local ATLAS = 110086974207422
	local function real(id, bodyType, height, groups, neon)
		C[id] = {
			model = "Boss_" .. id, bodyType = bodyType, standIn = false, heightStuds = height, groups = groups, textureId = ATLAS, neon = neon,
		}
	end
	real("z5_t1", 3, 4, { Body = 117388154499656, FistL = 113606926093832, FistR = 121509382670288, Head = 124837622509050, TailA = 99257662861388, TailB = 120590617371061 },
		{ Body_Neon1 = 101298125679004, Body_Neon2 = 75589839903496, Body_Neon3 = 121947179715163, TailB_Neon1 = 101461495085380, TailB_Neon2 = 136909673913827 })
	real("z5_t2", 6, 5.3, { Body = 103013811772664, FistL = 96412378678465, FistR = 93961849130942, Head = 134990177056952, Sig = 96816815843012, WingL = 77272984550021, WingR = 122559300124489 },
		{ Body = 135025143449038 })
	real("z5_t3", 4, 6.8, { Body = 127222537779196, FistL = 134428304852493, FistR = 95815281565542, Head = 109897862437458, LegL = 120619710280786, LegR = 125182107683587, Sig = 136881213848335 },
		{ Body = 101421071121126 })
	real("z5_t4", 1, 8.3, { Body = 82224648991507, FistL = 79047595408948, FistR = 140696146029439, Head = 104852687209412 },
		{ Body = 101770561497567, FistL = 120223265098594, FistR = 100225212027024, Head = 140589876693928 })
	real("z5_t6", 5, 14, { Body = 90620133072130, FistL = 125424423020844, FistR = 133317350606388, Head = 130724967217680, Upper = 129411637529889 },
		{ Body = 116104010695621, FistL = 111874399602083, FistR = 115402149026799, Head = 110754017785272 })
	real("z6_t1", 2, 4, { Body = 129922502463919, FistL = 100457287172034, FistR = 78794742746613, Head = 93383202811213, Sig = 110961610532663 },
		{ Sig = 133811880057720 })
	real("z6_t2", 7, 5.3, { Body = 84472635337750, FistL = 99021873753822, FistR = 83769455481487, Head = 93375835068907, Legs = 112495950639712, Sig = 114086203161059 },
		{ Head = 77954139406700 })
	real("z6_t3", 3, 6.8, { Body = 90373738305154, FistL = 82848635730400, FistR = 79473566143390, Head = 122411776177789, TailA = 84369527089149, TailB = 123278424470198 },
		{ Body = 118995305252377, TailA = 130522502068881, TailB = 75563066164577 })
	real("z6_t4", 5, 8.3, { Body = 107295347089218, FistL = 77531104099266, FistR = 79389359748527, Head = 71351416741660, Upper = 102671441682063 },
		{ Upper = 96956470572582 })
	real("z6_t5", 1, 10.9, { Body = 103136247501881, FistL = 106233632191834, FistR = 78037307601170, Head = 114179974934949, LegL = 106695423247951, LegR = 84507923080879, Sig = 91151113761354 },
		{ Body = 111975625689850, Head = 117984139129743 })
end
-- M7 (W3, scripter-giantwire, 2026-12-02): the Boss Hour giant sp_giant ("Grumble Hill", look A, PROVISIONAL) as a REAL row (standIn = false), replacing the W1
-- merge's stand-in (Star Golem at 28 studs). The group's import of 2026-12-02 (verification/m7-model-import.md): Body FistL FistR Sig + Body_Neon (the eyes),
-- ONE atlas (m7-atlas.png). bodyType 1 (biped moves, Moves/sig/sp_giant); NO Head group (BossMoves' REQUIRED list skips it for this id). heightStuds = 28 =
-- Config.Giant.ROOM_HEIGHT (the model is 28.7 tall with the tree; the moves are fractions of 28; a spot copy is clamped to Config.Giant.SPOT_HEIGHT 9 by H).
-- The eyes are UNTEXTURED in the skin's Effects.creatureFx.sp_giant.eye (studio/SetupBosses), so Controllers/Giant can take them dark and light them.
do
	local C = M.creatures
	C.sp_giant = {
		model = "Boss_sp_giant", bodyType = 1, standIn = false, heightStuds = 28, textureId = 78242115033255,
		groups = { Body = 75560447697384, FistL = 135119128654217, FistR = 117492775478339, Sig = 115298731416138 },
		neon = { Body = 140095054117459 },
	}
end
-- M7.5 (M75-SETUP, W2; verification/m75-model-import.md, the group's imports 2026-12-02 ~20:00; m75-creature-models.md): zone 7's ten creatures and the day-7 special
-- sp_scrap (Rascal Ringtail, the red panda) as REAL rows (standIn = false), replacing the W1 stand-in rows (M75-ZONES) and giving the panda its first. ONE texture for the
-- eleven (m75-atlas.png, 108460924455373). groups = the mesh id per moving group (78 meshes, all group-owned, read back with GetProductInfo); `neon` = the mesh id of each
-- `<Group>_Neon` piece (welded to its group by studio/SetupBosses.lua, Material Neon, the atlas: the cells are amber). Inert data while ZONE7 / RED_PANDA are off: nothing
-- can create these ids then (their templates are held out of the world, SetupBosses). heightStuds = the tier's height H (the moves are fractions of it; the built models
-- stand within +-12% of it, Rex's spikes 8.6% over). sp_scrap: H 6.8 is the Rare row the moves were measured on (built 5.98; the spot height is Config.Specials.ROWS.sp_scrap.height 6).
-- bodyType from the groups.json: 1 biped (Legs LegL / LegR use Shared/Moves/legged), 2 squat, 3 tailed, 4 charger, 5 swayer, 6 flyer. The same block in both skins (the shape check).
do
	local C = M.creatures
	local ATLAS = 108460924455373
	local function real(id, bodyType, height, groups, neon)
		C[id] = {
			model = "Boss_" .. id, bodyType = bodyType, standIn = false, heightStuds = height, groups = groups, textureId = ATLAS, neon = neon,
		}
	end
	real("z7_t1", 1, 4, { Body = 82610208642512, FistL = 83526061299983, FistR = 84926620832265, Head = 109242714275948, LegL = 133936255881444, LegR = 70751729878856 })
	real("z7_t1b", 2, 4, { Body = 88486827855624, FistL = 135685954008016, FistR = 94778850980940, Head = 89040708245479, Sig = 120446646234576 })
	real("z7_t2", 4, 5.3, { Body = 72514205778184, FistL = 114272254898159, FistR = 139901254987028, Head = 94518009778853, LegL = 126021663652537, LegR = 108693866455825 })
	real("z7_t2b", 6, 5.3, { Body = 135815307283019, FistL = 78047124284213, FistR = 140701953778810, Head = 99476341032814, WingL = 130445897852021, WingR = 139965012715747 })
	real("z7_t3", 3, 6.8, { Body = 102118951079644, FistL = 115355412026104, FistR = 133579084088513, Head = 81101572092140, LegL = 93225637018405, LegR = 103105854802989, TailA = 140022086840101, TailB = 134719695084138 })
	real("z7_t3b", 1, 6.8, { Body = 119866322906360, FistL = 83006498663748, FistR = 97505392571439, Head = 108540250588846, LegL = 104225757830836, LegR = 105757759245731, Sig = 119105469049837 },
		{ Sig = 88152687771390 })
	real("z7_t4", 4, 8.3, { Body = 140429079404034, FistL = 137229846801936, FistR = 129681914467838, Head = 127527087324714, LegL = 74631345278553, LegR = 133442404646601 })
	real("z7_t4b", 3, 8.3, { Body = 78042545694285, FistL = 98853666014260, FistR = 111089831214456, Head = 86575952116421, LegL = 123591567201016, LegR = 110303642828023, TailA = 101964943355255, TailB = 78492966130747 },
		{ Body = 75600081687275, TailB = 138867899286246 })
	real("z7_t5", 5, 10.9, { Body = 77396035921198, FistL = 73837769530383, FistR = 116781360292177, Head = 109897239668359, LegL = 85029579296219, LegR = 80132256123661, Upper = 92753888143809 },
		{ Body = 87372894350028, Upper = 104455834894457 })
	real("z7_t6", 1, 14, { Body = 102742182628052, FistL = 135676252781521, FistR = 107144293184775, Head = 140393216078436, LegL = 118044502101753, LegR = 119789666184835 },
		{ Body = 109337401041759, Head = 83018787705145 })
	-- the day-7 special Rascal Ringtail (RED_PANDA): a biped by the moves (no leg groups; the round body stands on its own feet), a ringed tail TailA / TailB
	real("sp_scrap", 1, 6.8, { Body = 81584169026738, FistL = 115454640925138, FistR = 122007255951617, Head = 81119037222773, TailA = 105107590874982, TailB = 112813500220533 })
end
-- M5 G1 (M5-Z-3 patch 1): the voxel guide arrow. W1-FIX: wired from the main session's import (verification/m5-model-import.md:
-- arrow_voxel; M6: re-imported under the group, the ids below)
M.arrow = { meshId = 98812445471240, textureId = 122945619682059 } -- M6 re-import under the GROUP (verification/m6-model-import.md arrow_voxel)

-- M6-CASH (the manager 2026-11-30, "a little cash model ... for the pile of cash"): the three cash pile meshes (kit_e, imported under the GROUP,
-- verification/m6-kit-e.md; team/assets.md) and the atlas they wear (the existing m6b atlas). Controllers/Base shows S for 1-2 stacks, M for 3-4, B for 5-6.
M.cashPile = { S = 108300744517076, M = 95367516286614, B = 121316088414700, textureId = 107484821578647 }

return M
