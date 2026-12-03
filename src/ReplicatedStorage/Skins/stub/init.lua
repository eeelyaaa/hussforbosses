--!strict
-- Skin "stub": the skin-check fixture (m1-contract.md section F; m1-core-loop-gate.md, "The skin check").
-- Same keys as brickbrawl, nothing of its look: names are the ids, colours are greys, every asset id is 0,
-- models are 5-group grey boxes built by studio/CheckSkin.lua at run time ("Boss_z1_t1_stub"), no sounds.
-- If the game runs its loop under this skin, the rules do not depend on the skin.
-- Grey literals are allowed here (Skins/ is outside the skin rule's scan). Keep its key shape equal to
-- brickbrawl's: studio/CheckSkin.lua fails on any key one has and the other lacks.
local function hex(h: string): Color3
	return Color3.fromHex(h)
end

return {
	Names = require(script.Names),
	Tokens = require(script.Tokens),
	Models = require(script.Models),
	Icons = require(script.Icons),
	Sounds = require(script.Sounds),
	Lighting = require(script.Lighting),
	Effects = require(script.Effects), -- M3-F4-1: same keys as brickbrawl
	Dressing = { hub = { -- stub values, same keys AND same shape as brickbrawl (M3-12; M5: the gate sign rows are gone from both)
		cornerTrees = { { 74, 94, 1 }, { 50, 70, 2 }, { 28, 48, 3 } }, cornerBushes = { { 70, 100, 1 } }, cornerFlowers = { { 90, 60 }, { 40, 108 }, { 60, 110 } },
		frontBushes = { { 8, 226 }, { 40, 226 }, { 70, 226 } },
		frontFlowers = { { 28, 226 }, { 56, 228 }, { 88, 228 }, { 172, 214 } } },
		-- M3-14 zones rows, same keys and shape as brickbrawl (only the gate text differs)
		zones = { layout = "m5", landmark = { "windmill", "pyramid", "ship", "fort", "volcano", "rocket" },
		} ,
		-- M5-A-1 world fill (requirements/m5-world-fill.md 2.1). Roles per zone; the build scripts pick by role name.
		-- `orderLeft` / `orderRight` (2.4) are the shoulder prop slot orders (recipe ids), replacing the old zones.props rows.
		fill = {
			shared = { lampGlow = hex("#E8E8E8"), laneEdge = hex("#868686"), ink = hex("#181818") },
			orderLeft = { "S1", "T1", "S8", "S6", "S2", "T2", "S5", "S7", "S4", "T3", "S8", "S6", "S3", "T4" },
			orderRight = { "T2", "S5", "S7", "S4", "T3", "S8", "S6", "S3", "T4", "S1", "T1", "S8", "S6" },
			zones = {
				{ mass = hex("#646464"), trim = hex("#AFAFAF"), leaf = hex("#6B6B6B"), leaf2 = hex("#ACACAC"), pop = hex("#ABABAB"), cloth = hex("#ABABAB"), lamp = hex("#E8E8E8"), x1 = hex("#C3C3C3"), x2 = hex("#E8E8E8"), wallC = hex("#CDCDCD"), floorC = hex("#6E6E6E") },
				{ mass = hex("#B6B6B6"), trim = hex("#7D7D7D"), leaf = hex("#838383"), leaf2 = hex("#A8A8A8"), pop = hex("#959595"), cloth = hex("#959595"), lamp = hex("#E8E8E8"), x1 = hex("#E3E3E3"), x2 = hex("#5F5F5F"), wallC = hex("#959595"), floorC = hex("#9A9A9A") },
				{ mass = hex("#656565"), trim = hex("#4D4D4D"), leaf = hex("#757575"), leaf2 = hex("#9D9D9D"), pop = hex("#6A6A6A"), cloth = hex("#6A6A6A"), lamp = hex("#E8E8E8"), x1 = hex("#E8E8E8"), x2 = hex("#A8A8A8"), wallC = hex("#E5E5E5"), floorC = hex("#B1B1B1") },
				{ mass = hex("#7E7E7E"), trim = hex("#646464"), leaf = hex("#656565"), leaf2 = hex("#E8E8E8"), pop = hex("#A4A4A4"), cloth = hex("#A4A4A4"), lamp = hex("#DEDEDE"), x1 = hex("#CACACA"), x2 = hex("#979797"), wallC = hex("#A4A4A4"), floorC = hex("#C3C3C3"), t = { x1 = 0.2, x2 = 0.2 } },
				{ mass = hex("#585858"), trim = hex("#282828"), leaf = hex("#737373"), leaf2 = hex("#808080"), pop = hex("#A1A1A1"), cloth = hex("#5B5B5B"), lamp = hex("#C9C9C9"), x1 = hex("#C9C9C9"), x2 = hex("#D0D0D0"), wallC = hex("#5B5B5B"), floorC = hex("#616161"), neon = { pop = true, x1 = true } },
				{ mass = hex("#C0C0C0"), trim = hex("#535353"), leaf = hex("#767676"), leaf2 = hex("#989898"), pop = hex("#DEDEDE"), cloth = hex("#B6B6B6"), lamp = hex("#B6B6B6"), x1 = hex("#E8E8E8"), x2 = hex("#B6B6B6"), wallC = hex("#767676"), floorC = hex("#4F4F4F"), neon = { pop = true, x2 = true } },
				{ mass = hex("#C8C8C8"), trim = hex("#484848"), leaf = hex("#707070"), leaf2 = hex("#929292"), pop = hex("#B4B4B4"), cloth = hex("#A0A0A0"), lamp = hex("#B4B4B4"), x1 = hex("#B0B0B0"), x2 = hex("#606060"), wallC = hex("#B0B0B0"), floorC = hex("#8C8C8C"), neon = { pop = true, lamp = true } }, -- 7 (M75-WORLD, same keys as brickbrawl)
			},
			-- `lamp` is Neon in every zone. The hub uses zones[1].
		},
		-- M75-WORLD: same keys as brickbrawl zone7 (stub picks other roles so the skin check sees a different value)
		zone7 = {
			fern = "leaf2", fern2 = "leaf", stem = "mass", pool = "mass", amber = "x1", bone = "x2", bone2 = "mass", rock = "mass", hillA = "z.floorA", hillB = "leaf2", skull = "x2", socket = "mass",
			eye = "x1", rib = "x2", rib2 = "mass", gateTop = "mass", path = "leaf", leg = "leaf2", legTrim = "mass", foot = "mass", toe = "x2", pad = "shared.laneEdge", padStripe = "laneGrey", shadow = "shared.laneEdge",
			wallEnd = "z.wallB", bandEnd = "z.wallA",
		},
		-- M6-B-Z1: same keys as brickbrawl zone1 (colour roles; stub picks other roles so the skin check sees a different value)
		zone1 = {
			swag = { "x1", "mass" }, pane = "x2", flowers = { "x1", "pop", "x2" }, butterflies = { "x2", "pop" },
			bale = "x2", cart = "trim", wheel = "mass", trunk = "trim", fence = "trim", rail = "mass", rock = "mass", moss = "leaf",
			bird = "kit.shared.birdDark", reed = "leaf2", fish = "x2", petals = "x1", ledge = "x2", lily = "kit.shared.dirtPath",
		},
		-- M6-B-Z2: same keys as brickbrawl zone2 (colour roles; stub picks other roles so the skin check sees a different value)
		zone2 = {
			swag = { "x1", "mass" }, pane = "x2", flowers = { "x1", "pop", "x2" }, butterflies = { "x2", "pop" }, banners = { "x2", "mass" },
			palm = "trim", frond = "leaf2", cactus = "leaf2", rock = "trim", reed = "leaf2", bird = "kit.shared.birdDark", ledge = "x2",
			post = "trim", crateA = "trim", crateB = "mass", barrel = "x1", lampPost = "mass", fence = "trim", rail = "mass", rope = "mass",
			awning = { "x1", "mass" }, potA = "mass", potB = "x1", potC = "x2", rug = "x2", dune = "z.floorB", mound = "z.capB", arch = "trim",
			dust = "x1", gateRock = "trim", gateArm = "mass",
		},
		-- M6-B-Z3 / Z4: same keys as brickbrawl zone3 / zone4 (stub picks other roles so the skin check sees a different value)
		zone3 = {
			swag = { "x1", "mass" }, pane = "x2", shell = "x2", coral = "x1", palm = "trim", frond = "leaf2", frond2 = "leaf", bush = "leaf2", rock = "mass", banner = "mass",
			bird = "kit.shared.birdDark", crab = "x1", ledge = "x2", pole = "trim", mound = "z.capB", spray = "x2",
			deck = "trim", post = "mass", rope = "mass", foam = "x1", boat = "mass", ring = "x1", barrel = "trim", chest = "trim", lid = "mass", glint = "x2", coil = "mass",
			crateA = "trim", crateB = "mass", lampPost = "mass", fence = "trim", rail = "mass", skull = "x2", sailA = "x2", sailB = "x1", sailC = "x2", flag = "mass", gateArm = "mass",
		},
		zone4 = {
			swag = { "x1", "mass" }, pane = "x2", crystal = "x2", crystal2 = "x1", crystal3 = "x2", pine = "leaf2", pine2 = "leaf", bush = "leaf", rock = "trim", trunk = "mass",
			icicle = "x2", bird = "kit.shared.birdDark", fish = "x2", ledge = "x2", mound = "z.capB", snow = "x1", tuft = "leaf2",
			igloo = "leaf", door = "mass", sledA = "mass", sledB = "x1", sledC = "x1", drift = "leaf", pond = "x2", hole = "x1", arch = "x1",
			crateA = "trim", crateB = "mass", barrel = "x1", lampPost = "mass", fence = "trim", rail = "mass", gateArm = "mass", gateTop = "leaf",
			path = "trim",
		},
		-- M6-B-Z5 (3.4 and 3.8, zone 5 Lava Bricks): colour ROLES of zone 5's redecoration (role names of fill.zones[5], kit.shared keys, "z.<name>" zone tokens). Daytime: nothing here is the near-black `trim`
		-- except small accents (basalt column B, the brazier stem); trees and rocks use the lighter basalt tones, glow is Neon (`pop`, `x1`, `lamp`).
		zone5 = {
			swag = { "cloth", "x2" }, pane = "pop", flame = "pop", flame2 = "x2", deadL = "trim", deadS = "leaf2", rock = "trim", rockHi = "leaf", tuft = "leaf2", tuft2 = "x2",
			vineA = "pop", vineB = "trim", topTree = "trim", topRock = "leaf2", bird = "kit.shared.birdDark", firefly = "x1", ledge = "wallC", mound = "z.capA",
			rib = "x2", skull = "x2", fall = "pop", channel = "pop", colA = "trim", colB = "mass", seam = "pop", crateA = "trim", crateB = "cloth", barrel = "mass",
			foot = "trim", stem = "mass", bowl = "trim", brazierFlame = "x1", fence = "trim", rail = "cloth", gateArm = "trim", gateTop = "trim", path = "x2",
			plume = "leaf2", smoke = "leaf2", ember = "pop",
		},
		-- M6-B-Z6 (3.4 and 3.6, zone 6 Space Baseplate): colour ROLES of zone 6's redecoration. Neon: `pop` (yellow), `lamp` / `x2` (cyan).
		zone6 = {
			swag = { "cloth", "x1" }, pane = "x2", crystalL = "leaf", crystalS = "leaf2", tip = "pop", rock = "trim", flower = "pop", flower2 = "leaf2", tuft = "leaf2",
			vineA = "x2", vineB = "mass", topTree = "leaf", topRock = "trim", ledge = "wallC", mound = "z.capA", crater = "trim", craterFloor = "mass", floatRock = "trim",
			dome = "x1", door = "x2", post = "trim", dish = "x1", dishBall = "x2", star = "pop", moonlet = "trim", crateA = "trim", crateB = "mass", barrel = "x1",
			lampPost = "mass", fence = "trim", rail = "mass", gateArm = "trim", gateTop = "trim", path = "x2", spark = "pop",
		},

		-- M6-A-3 the decoration kit (requirements/m6-map-build-spec.md 2.4). meshes: asset id per piece (group-owned, imported 2026-11-29 into ServerStorage.KitScratch;
		-- 0 = not imported: the build FAILs with KIT MISSING). The build scripts clone the template and never set a MeshId. tex.ripple 0 = no Flow texture is built.
		kit = {
			meshes = { Blob_A = 0, Blob_B = 0, Cone_Tier = 0, Frond_Fan = 0, Trunk_Curve = 0, Tuft = 0, Flower_Heads = 0, Cactus = 0, Dead_Tree = 0, Vine_Hang = 0, Rock_A = 0, Rock_B = 0, Crystal = 0, Hill_Mound = 0, Mountain_Flat = 0, Arch = 0, Bunting_Run = 0, Rope_Swag = 0, Cloth_Banner = 0, Awning_Round = 0, Tyre = 0, Boat = 0, Skull_Panel = 0, Critter_Bird = 0, Critter_Butterfly = 0, Critter_Crab = 0, Critter_Fish = 0 },
			tex = { ripple = 0 },
			shared = { dirtPath = hex("#9A9A9A"), lily = hex("#8C8C8C"), rope = hex("#B0B0B0"), tyre = hex("#2A2A2A"), bird = hex("#EEEEEE"), birdDark = hex("#444444"), band2 = hex("#B8B8B8"), band3 = hex("#D0D0D0"), band3b = hex("#C4C4C4"), cloud = hex("#FFFFFF") },
		},
		-- M3-17/18/19 (W1-A, builder-closeA): the world rows of the hazards, the six bags, the water and the sky. Colours are skin: hex here only; the build
		-- scripts (studio/BuildHazards, BuildBags, BuildExtras) read them. Alarm orange and ink stripes come from Tokens (alarmOrange, ink); the bag band is Tokens.bagRed.
		hazards = {
			log = { trunk = hex("#7B4B2A"), pale = hex("#E8D3A0") }, -- Rolling Log: trunk brown, pale ring-ends
			cactus = { body = hex("#3FA34D"), core = hex("#5CC46A"), spine = hex("#F2E9C9"), bloom = hex("#F06FA8"), pollen = hex("#FFE36E") }, -- M5 G2: HZ-1's keys (same shape as brickbrawl)
			anchor = { body = hex("#5E5560"), chain = hex("#101820"), gantry = hex("#8A5A3C"), fluke = hex("#B9C0D4"), rust = hex("#8A5A3C") }, -- basalt grey head, ink chain, plank gantry
			ice = { body = hex("#9FD8F5"), cap = hex("#F1F6FB"), plate = hex("#5AA9E0"), mid = hex("#C6E8FA") }, -- the body is drawn at Transparency 0.2
			meteor = { body = hex("#B9C0D4"), shadow = hex("#101820"), core = hex("#8E96AE"), chip = hex("#E4E8F2"), ember = hex("#FF8A1F") },
			lava = { rock = hex("#3E3842"), rockHi = hex("#5E5560"), ember = hex("#FF8A1F") },
		},
		-- One row per bag tier (style-guide "The six bag tiers"). height in studs; bodyT = body Transparency; d1 / d2 = the tier's detail colours
		-- (T2 patch, T3 hoops, T4 crystals, T5 cracks, T6 star cubes and the star ring). The red band is Tokens.bagRed on every tier.
		bags = {
			{ height = 8, bodyT = 0, body = hex("#E02A2A"), cap = hex("#F2F4F7"), base = hex("#E02A2A"), d1 = hex("#F2F4F7"), d2 = hex("#F2F4F7") },
			{ height = 8, bodyT = 0, body = hex("#F0DFA0"), cap = hex("#D9B36A"), base = hex("#D9B36A"), d1 = hex("#C8643C"), d2 = hex("#C8643C") },
			{ height = 9, bodyT = 0, body = hex("#8A5A3C"), cap = hex("#A87452"), base = hex("#A87452"), d1 = hex("#5E5560"), d2 = hex("#5E5560") },
			{ height = 9, bodyT = 0.2, body = hex("#9FD8F5"), cap = hex("#F1F6FB"), base = hex("#F1F6FB"), d1 = hex("#5AA9E0"), d2 = hex("#5AA9E0") },
			{ height = 10, bodyT = 0, body = hex("#3E3842"), cap = hex("#8C7B80"), base = hex("#8C7B80"), d1 = hex("#FF8A1F"), d2 = hex("#FF8A1F") },
			{ height = 10, bodyT = 0, body = hex("#7A63D6"), cap = hex("#B9C0D4"), base = hex("#B9C0D4"), d1 = hex("#FFE36E"), d2 = hex("#FFE36E") },
			-- 7 Fossil Bag (M75-BAG7B, Dino Studs 7A, PROVISIONAL): bone body, tar base and cap, d1 amber Neon (cubes, crown tips), d2 bone (crown plates). 11 studs.
			{ height = 11, bodyT = 0, body = hex("#EFE6CF"), cap = hex("#4A3A3E"), base = hex("#4A3A3E"), d1 = hex("#F2A93A"), d2 = hex("#EFE6CF") },
		},
		-- Stud water: flat parts, never Terrain water, no deep plane (m3-close-plan cut 3). spots: zone, where ("bay" = the zone's landmark bay, the harbour under the ship).
		water = { color = hex("#57BDE6"), transparency = 0.25, foam = hex("#F2F4F7"), spots = { { zone = 3, where = "bay" } } },
		-- The sky: Roblox's Clouds object (style guide "Sky"), no moon, no stars, the sun stays.
		sky = { cover = 0.55, density = 0.35, color = hex("#FFFFFF"), moon = 0, stars = 0 },
	},
}
