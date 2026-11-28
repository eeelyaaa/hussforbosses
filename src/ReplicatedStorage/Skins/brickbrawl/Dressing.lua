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
		-- Sign on zone 1's arch (base-layout.md section 2 and TEAM CALL 5): two lines. {n} zone number, {name} zone name
		-- (Names.zones), {power} the zone's Common Power (Config.Zones.POWER z<n>_t1). A sign, never a lock.
		gate = {
			title = "{n} {name}",
			sub = "BOSSES FROM {power} POWER",
		},
		-- M3 world look (m3-world-look.md 3.1): the hub is 412 x 216 (Z 18..234). Scenery stands on the back-corner terraces (trees and
		-- bushes: `y` is the tier's top, 8 / 20 / 30 for tiers 1 / 2 / 3) and on the floor. Left half only; the builder mirrors about X 206.
		-- cornerTrees: { cx, cz, tier } (centre of the 10 x 10 canopy; the trunk starts at that tier's top)
		cornerTrees = { { 74, 94, 1 }, { 50, 70, 2 }, { 28, 48, 3 } },
		-- cornerBushes: { x, z, tier } min corner of the first 4 x 4 bush; the second stands at +5, +2
		cornerBushes = { { 70, 100, 1 } },
		-- cornerFlowers (floor): 3 cubes each (+0,+0 / +2,+1 / +1,+3)
		cornerFlowers = { { 90, 60 }, { 40, 108 }, { 60, 110 } },
		-- along the front wall, left of the gate; each stays 4 off every fence and kerb
		frontBushes = { { 8, 226 }, { 40, 226 }, { 70, 226 }, { 104, 224 }, { 166, 222 } },
		frontFlowers = { { 28, 226 }, { 56, 228 }, { 88, 228 }, { 118, 222 }, { 172, 214 } },
	},
	-- M3-14 zones (BuildZones.lua): the gate sign text for zones 2..6 (same placeholders as hub.gate), the landmark kind per zone (built in its wall
	-- bay), and the props on the shoulder planter: { side "L"|"R" of the lane, u studs past the zone's gate, kind "bush"|"crate"|"post" }. The builder
	-- shifts a prop along the planter when the spot is a pilaster or the bay mouth. M3-15 / M3-16 replace these with the full 8-prop tables.
	zones = {
		gate = { title = "{n} {name}", sub = "BOSSES FROM {power} POWER" },
		landmark = { "windmill", "pyramid", "ship", "fort", "volcano", "rocket" },
		props = {
			{ { "R", 42, "bush" }, { "L", 50, "crate" }, { "R", 72, "post" }, { "L", 104, "bush" }, { "R", 100, "bush" }, { "L", 40, "post" } },
			{ { "L", 44, "post" }, { "R", 54, "crate" }, { "L", 100, "crate" }, { "R", 76, "post" }, { "R", 108, "bush" }, { "L", 110, "bush" } },
			{ { "R", 44, "crate" }, { "L", 52, "bush" }, { "R", 74, "crate" }, { "L", 102, "post" }, { "R", 104, "post" }, { "L", 40, "crate" } },
			{ { "L", 46, "bush" }, { "R", 56, "post" }, { "L", 98, "crate" }, { "R", 78, "bush" }, { "R", 106, "crate" }, { "L", 112, "post" } },
			{ { "R", 40, "post" }, { "L", 48, "post" }, { "R", 70, "crate" }, { "L", 106, "crate" }, { "R", 102, "bush" }, { "L", 100, "bush" } },
			{ { "L", 42, "crate" }, { "R", 52, "post" }, { "L", 96, "post" }, { "R", 80, "crate" }, { "R", 110, "bush" }, { "L", 112, "bush" } },
		},
	},
	-- M3-17/18/19 (W1-A, builder-closeA): the world rows of the hazards, the six bags, the water and the sky. Colours are skin: hex here only; the build
	-- scripts (studio/BuildHazards, BuildBags, BuildExtras) read them. Alarm orange and ink stripes come from Tokens (alarmOrange, ink); the bag band is Tokens.bagRed.
	hazards = {
		log = { trunk = hex("#7B4B2A"), pale = hex("#E8D3A0") }, -- Rolling Log: trunk brown, pale ring-ends
		cactus = { body = hex("#3FA34D") },
		anchor = { body = hex("#5E5560"), chain = hex("#101820"), gantry = hex("#8A5A3C") }, -- basalt grey head, ink chain, plank gantry
		ice = { body = hex("#9FD8F5"), cap = hex("#F1F6FB"), plate = hex("#5AA9E0") }, -- the body is drawn at Transparency 0.2
		meteor = { body = hex("#B9C0D4"), shadow = hex("#101820") },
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
	},
	-- Stud water: flat parts, never Terrain water, no deep plane (m3-close-plan cut 3). spots: zone, where ("bay" = the zone's landmark bay, the harbour under the ship).
	water = { color = hex("#57BDE6"), transparency = 0.25, foam = hex("#F2F4F7"), spots = { { zone = 3, where = "bay" } } },
	-- The sky: Roblox's Clouds object (style guide "Sky"), no moon, no stars, the sun stays.
	sky = { cover = 0.55, density = 0.35, color = hex("#FFFFFF"), moon = 0, stars = 0 },
}
