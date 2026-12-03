--!strict
-- brickbrawl / Dressing: props and landmarks per zone. Source: style-guide.md, base-layout/
-- M3-12 (builder): the hub rows; rewritten 2026-11-28 to the world look spec (m3-world-look.md 3.1). Zone rows (props, landmarks) are filled by M3-15 / M3-16.
-- Everything here is skin: display strings and where the Brick Meadow props stand. Colours stay in Tokens (the build
-- script picks them by role). Positions are hub frame (world X, Z; 1 stud = 1 unit), min corner of the footprint, in whole
-- studs. The right-hand back corner and the right half of the front strip are the left ones mirrored about X 206 by the
-- builder (scenery only: plots are never mirrored).
local function hex(h: string): Color3
	return Color3.fromHex(h)
end

return {
	hub = {
		-- (The gate sign rows were removed in M5 (G5, 2026-11-28): the zone pop-up replaces the sign boards.)
		-- M3 world look (m3-world-look.md 3.1): the hub is 412 x 216 (Z 18..234). Scenery stands on the back-corner terraces (trees and
		-- bushes: `y` is the tier's top, 8 / 20 / 30 for tiers 1 / 2 / 3) and on the floor. Left half only; the builder mirrors about X 206.
		-- cornerTrees: { cx, cz, tier } (centre of the 10 x 10 canopy; the trunk starts at that tier's top)
		cornerTrees = { { 74, 94, 1 }, { 50, 70, 2 }, { 28, 48, 3 } },
		-- cornerBushes: { x, z, tier } min corner of the first 4 x 4 bush; the second stands at +5, +2
		cornerBushes = { { 70, 100, 1 } },
		-- cornerFlowers (floor): 3 cubes each (+0,+0 / +2,+1 / +1,+3)
		cornerFlowers = { { 90, 60 }, { 40, 108 }, { 60, 110 } },
		-- along the front wall, left of the gate; each stays 4 off every fence and kerb
		frontBushes = { { 8, 226 }, { 40, 226 }, { 70, 226 } }, -- M5 world fill: rows 4 and 5 deleted (the stalls stand there)
		frontFlowers = { { 28, 226 }, { 56, 228 }, { 88, 228 }, { 172, 214 } }, -- row 4 deleted (stall)
	},
	-- M3-14 zones (BuildZones.lua): the landmark kind per zone (built in its wall bay), and the props on the shoulder planter (M5 world fill: the stand-in props are gone, see `fill`)
	zones = {
		layout = "m5",
		landmark = { "windmill", "pyramid", "ship", "fort", "volcano", "rocket" },
	},
	-- M5-A-1 world fill (requirements/m5-world-fill.md 2.1). Roles per zone; the build scripts pick by role name.
	-- `orderLeft` / `orderRight` (2.4) are the shoulder prop slot orders (recipe ids), replacing the old zones.props rows.
	fill = {
		shared = { lampGlow = hex("#FFE9A8"), laneEdge = hex("#7E8898"), ink = hex("#101820") },
		orderLeft = { "S1", "T1", "S8", "S6", "S2", "T2", "S5", "S7", "S4", "T3", "S8", "S6", "S3", "T4" },
		orderRight = { "T2", "S5", "S7", "S4", "T3", "S8", "S6", "S3", "T4", "S1", "T1", "S8", "S6" },
		zones = {
			{ mass = hex("#8B5A36"), trim = hex("#DDA75E"), leaf = hex("#3FA23F"), leaf2 = hex("#8FD13B"), pop = hex("#FF7FB6"), cloth = hex("#FF7FB6"), lamp = hex("#FFC23D"), x1 = hex("#E3C567"), x2 = hex("#F2F4F7"), wallC = hex("#F0C987"), floorC = hex("#3E9426") },
			{ mass = hex("#D9B36A"), trim = hex("#C8643C"), leaf = hex("#4FA36A"), leaf2 = hex("#7CC48E"), pop = hex("#2FC4B8"), cloth = hex("#2FC4B8"), lamp = hex("#FFB63D"), x1 = hex("#EDE3CF"), x2 = hex("#9C4A2B"), wallC = hex("#2FC4B8"), floorC = hex("#C29550") },
			{ mass = hex("#8A5A3C"), trim = hex("#6B4430"), leaf = hex("#3E9A4A"), leaf2 = hex("#6CC06A"), pop = hex("#C8443A"), cloth = hex("#C8443A"), lamp = hex("#FFB63D"), x1 = hex("#F3EFE2"), x2 = hex("#C9A36A"), wallC = hex("#F3E7B6"), floorC = hex("#CDB06C") },
			{ mass = hex("#6F7FA3"), trim = hex("#56658A"), leaf = hex("#2F7F6E"), leaf2 = hex("#F1F6FB"), pop = hex("#B58CFF"), cloth = hex("#B58CFF"), lamp = hex("#FFB63D"), x1 = hex("#9FD8F5"), x2 = hex("#5AA9E0"), wallC = hex("#B58CFF"), floorC = hex("#A9CBE6"), t = { x1 = 0.2, x2 = 0.2 } },
			{ mass = hex("#5E5560"), trim = hex("#2B262F"), leaf = hex("#7F6E72"), leaf2 = hex("#8C7B80"), pop = hex("#FF8A1F"), cloth = hex("#A2402E"), lamp = hex("#FFC83D"), x1 = hex("#FFC83D"), x2 = hex("#D9CFC2"), wallC = hex("#A2402E"), floorC = hex("#6B5C61"), neon = { pop = true, x1 = true } },
			{ mass = hex("#B9C0D4"), trim = hex("#3F509A"), leaf = hex("#7A63D6"), leaf2 = hex("#9B88E8"), pop = hex("#FFE36E"), cloth = hex("#4FE3E0"), lamp = hex("#4FE3E0"), x1 = hex("#F3F5FA"), x2 = hex("#4FE3E0"), wallC = hex("#7A63D6"), floorC = hex("#3A4AA6"), neon = { pop = true, x2 = true } },
			-- 7 Dino Studs (M75-WORLD, theme A, PROVISIONAL): bone `mass` / `x1`, tar `trim`, fern `leaf` / `leaf2`, Neon amber `pop` / `lamp`, earth `x2`, bone-band `wallC`, fern-ground patches `floorC`.
			{ mass = hex("#EFE6CF"), trim = hex("#4A3A3E"), leaf = hex("#3E7D3A"), leaf2 = hex("#5FA14A"), pop = hex("#F2A93A"), cloth = hex("#C9B87A"), lamp = hex("#F2A93A"), x1 = hex("#D8CEB4"), x2 = hex("#7A5E48"), wallC = hex("#D8CEB4"), floorC = hex("#93AE5A"), neon = { pop = true, lamp = true } },
		},
		-- `lamp` is Neon in every zone. The hub uses zones[1].
	},
	-- M6-A-3 the decoration kit (requirements/m6-map-build-spec.md 2.4). meshes: asset id per piece (group-owned, imported 2026-11-29 into ServerStorage.KitScratch;
	-- 0 = not imported: the build FAILs with KIT MISSING). The build scripts clone the template and never set a MeshId. tex.ripple 0 = no Flow texture is built.
	kit = {
		meshes = { Blob_A = 72552491405627, Blob_B = 124564380826308, Cone_Tier = 121330721447236, Frond_Fan = 122261159315288, Trunk_Curve = 102827533940657, Tuft = 100258203602094, Flower_Heads = 108045512172656, Cactus = 112207959939258, Dead_Tree = 81127119331992, Vine_Hang = 98807698224892, Rock_A = 74191692920530, Rock_B = 95217221642215, Crystal = 132591961414711, Hill_Mound = 126657890740470, Mountain_Flat = 70528671683494, Arch = 126617313518570, Bunting_Run = 105787922613595, Rope_Swag = 137985852487362, Cloth_Banner = 93681793406101, Awning_Round = 97224601004782, Tyre = 84168193748882, Boat = 125849990105466, Skull_Panel = 80501467348894, Critter_Bird = 122188920747478, Critter_Butterfly = 80424221253316, Critter_Crab = 78260600462091, Critter_Fish = 136777533804568 },
		tex = { ripple = 0 },
		shared = { dirtPath = hex("#B98A5A"), lily = hex("#58B947"), rope = hex("#C9A36A"), tyre = hex("#2B262F"), bird = hex("#F2F4F7"), birdDark = hex("#3E3842"), band2 = hex("#9CCB9A"), band3 = hex("#BFD6EE"), band3b = hex("#AEC6E4"), cloud = hex("#FFFFFF") },
	},
	-- M6-B-Z1 (requirements/m6-map-build-spec.md 3.5): the colour ROLES zone 1's redecoration picks (role names of fill.zones[1] or kit.shared keys; the build never holds a colour).
	-- `lamp` of zone 1 was #FFE9A8: a Neon part of that pale yellow renders white, so the lantern heads read flat white; #FFC23D stays yellow under Neon (hub lamps and zone 1 lanterns).
	zone1 = {
		swag = { "cloth", "x2" }, -- N-6 pennant swags: rope and flags colours
		pane = "lamp", -- N-8 window panes
		flowers = { "pop", "x2", "x1" }, -- flower drifts and clusters cycle these
		butterflies = { "pop", "x2" },
		bale = "x1", cart = "mass", wheel = "trim", trunk = "mass", fence = "mass", rail = "trim", rock = "padStone", moss = "leaf2",
		bird = "kit.shared.bird", reed = "leaf", fish = "x1", petals = "pop", ledge = "wallC", lily = "kit.shared.lily",
	},
	-- M6-B-Z2 (requirements/m6-map-build-spec.md 3.4 and 3.6, zone 2 Sand Blocks): the colour ROLES zone 2's redecoration picks (role names of fill.zones[2], kit.shared keys, "z.<name>" zone
	-- tokens or Tokens colours; the build never holds a colour). `lamp` of zone 2 is now #FFB63D (it was the pale #FFE9A8, which renders white as Neon), like zone 1's.
	zone2 = {
		swag = { "cloth", "x2" }, pane = "lamp", flowers = { "pop", "x1", "trim" }, butterflies = { "pop", "trim" }, banners = { "pop", "x1" },
		palm = "x2", frond = "leaf", cactus = "leaf", rock = "mass", reed = "leaf", bird = "kit.shared.bird", ledge = "wallC",
		post = "mass", crateA = "mass", crateB = "trim", barrel = "x2", lampPost = "trim", fence = "mass", rail = "trim", rope = "trim",
		awning = { "cloth", "kerbWhite" }, potA = "trim", potB = "x2", potC = "pop", rug = "pop", dune = "z.floorA", mound = "z.capA", arch = "mass",
		dust = "floorC", gateRock = "mass", gateArm = "trim",
	},
	-- M6-B-Z3 (requirements/m6-map-build-spec.md 3.4 and 3.7, zone 3 Pirate Plates): colour ROLES of zone 3's redecoration (role names of fill.zones[3], kit.shared keys, "z.<name>" zone tokens
	-- or Tokens colours). `lamp` of zone 3 is now #FFB63D (it was the pale #FFE9A8, which renders white as Neon), like zones 1 and 2.
	zone3 = {
		swag = { "cloth", "x2" }, pane = "lamp", shell = "x1", coral = "pop", palm = "mass", frond = "leaf", frond2 = "leaf2", bush = "leaf", rock = "padStone", banner = "cloth",
		bird = "kit.shared.bird", crab = "pop", ledge = "wallC", pole = "mass", mound = "z.capA", spray = "x1",
		deck = "mass", post = "trim", rope = "x2", foam = "kerbWhite", boat = "trim", ring = "pop", barrel = "mass", chest = "mass", lid = "trim", glint = "lamp", coil = "x2",
		crateA = "mass", crateB = "trim", lampPost = "trim", fence = "mass", rail = "trim", skull = "x1", sailA = "x1", sailB = "pop", sailC = "x1", flag = "cloth", gateArm = "trim",
	},
	-- M6-B-Z4 (3.4 and 3.6, zone 4 Ice Blocks). `lamp` of zone 4 is now the warm #FFB63D (it was pale blue, which renders white as Neon): the lantern heads and window panes glow amber against the ice.
	zone4 = {
		swag = { "cloth", "x2" }, pane = "lamp", crystal = "x1", crystal2 = "x2", crystal3 = "pop", pine = "leaf", pine2 = "leaf2", bush = "leaf2", rock = "mass", trunk = "trim",
		icicle = "x1", bird = "kit.shared.bird", fish = "x1", ledge = "wallC", mound = "z.capA", snow = "x2", tuft = "leaf",
		igloo = "leaf2", door = "trim", sledA = "trim", sledB = "pop", sledC = "x2", drift = "leaf2", pond = "x1", hole = "x2", arch = "x2",
		crateA = "mass", crateB = "trim", barrel = "x2", lampPost = "trim", fence = "mass", rail = "trim", gateArm = "trim", gateTop = "leaf2",
		path = "mass", -- the worn trail: icy slate (#6F7FA3) on the pale snow floor (it was the shared sand-brown dirtPath)
	},
	-- M6-B-Z5 (3.4 and 3.8, zone 5 Lava Bricks): colour ROLES of zone 5's redecoration (role names of fill.zones[5], kit.shared keys, "z.<name>" zone tokens). Daytime: nothing here is the near-black `trim`
	-- except small accents (basalt column B, the brazier stem); trees and rocks use the lighter basalt tones, glow is Neon (`pop`, `x1`, `lamp`).
	zone5 = {
		swag = { "cloth", "x2" }, pane = "pop", flame = "pop", flame2 = "x2", deadL = "mass", deadS = "leaf2", rock = "mass", rockHi = "leaf", tuft = "leaf2", tuft2 = "x2",
		vineA = "pop", vineB = "mass", topTree = "mass", topRock = "leaf2", bird = "kit.shared.birdDark", firefly = "x1", ledge = "wallC", mound = "z.capA",
		rib = "x2", skull = "x2", fall = "pop", channel = "pop", colA = "mass", colB = "trim", seam = "pop", crateA = "mass", crateB = "cloth", barrel = "trim",
		foot = "mass", stem = "trim", bowl = "mass", brazierFlame = "x1", fence = "mass", rail = "cloth", gateArm = "mass", gateTop = "mass", path = "leaf2",
		plume = "leaf2", smoke = "leaf2", ember = "pop",
	},
	-- M6-B-Z6 (3.4 and 3.6, zone 6 Space Baseplate): colour ROLES of zone 6's redecoration. Neon: `pop` (yellow), `lamp` / `x2` (cyan).
	zone6 = {
		swag = { "cloth", "x1" }, pane = "x2", crystalL = "leaf", crystalS = "leaf2", tip = "pop", rock = "mass", flower = "pop", flower2 = "leaf2", tuft = "leaf2",
		vineA = "x2", vineB = "trim", topTree = "leaf", topRock = "mass", ledge = "wallC", mound = "z.capA", crater = "mass", craterFloor = "trim", floatRock = "mass",
		dome = "x1", door = "x2", post = "mass", dish = "x1", dishBall = "x2", star = "pop", moonlet = "mass", crateA = "mass", crateB = "trim", barrel = "x1",
		lampPost = "trim", fence = "mass", rail = "trim", gateArm = "mass", gateTop = "mass", path = "leaf2", spark = "pop",
	},
	-- M75-WORLD (2026-12-02): zone 7 Dino Studs dressing roles (role names of fill.zones[7], "z.<name>" zone tokens or Tokens colours; the build never holds a colour). PROVISIONAL with the theme.
	zone7 = {
		fern = "leaf", fern2 = "leaf2", stem = "x2", pool = "trim", amber = "pop", bone = "mass", bone2 = "x1", rock = "x2", hillA = "z.floorB", hillB = "leaf", skull = "mass", socket = "trim",
		eye = "pop", rib = "mass", rib2 = "x1", gateTop = "x1", path = "floorC", leg = "leaf", legTrim = "x2", foot = "trim", toe = "mass", pad = "shared.ink", padStripe = "alarmOrange", shadow = "shared.ink",
		wallEnd = "z.wallA", bandEnd = "z.wallTrim",
	},
	-- M3-17/18/19 (W1-A, builder-closeA): the world rows of the hazards, the six bags, the water and the sky. Colours are skin: hex here only; the build
	-- scripts (studio/BuildHazards, BuildBags, BuildExtras) read them. Alarm orange and ink stripes come from Tokens (alarmOrange, ink); the bag band is Tokens.bagRed.
	hazards = {
		log = { trunk = hex("#7B4B2A"), pale = hex("#E8D3A0") }, -- Rolling Log: trunk brown, pale ring-ends
		-- M5-HZ-1: the detail colours of hazards 2..6 (voxel models; Body stays the hit-sized proxy). body colours as before.
		cactus = { body = hex("#3FA34D"), core = hex("#5CC46A"), spine = hex("#F2E9C9"), bloom = hex("#F06FA8"), pollen = hex("#FFE36E") },
		anchor = { body = hex("#5E5560"), chain = hex("#101820"), gantry = hex("#8A5A3C"), fluke = hex("#B9C0D4"), rust = hex("#8A5A3C") }, -- basalt grey, ink chain, plank gantry, pale fluke tips
		ice = { body = hex("#9FD8F5"), cap = hex("#F1F6FB"), plate = hex("#5AA9E0"), mid = hex("#C6E8FA") }, -- the block is drawn at Transparency 0.2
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
}
