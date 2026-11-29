if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-12d the hub, rebuilt to team/requirements/m3-world-look.md (art-director, 2026-11-28; the manager: "I like the tall walls and
-- style", "we need to use the stud texture that roblox games all use"). Builds Workspace.Hub and nothing else:
--   * the inside is 412 x 216 (X 0..412, Z 18..234); dirt layer Y -4..-1 under everything; ragged dirt skirt
--   * walls 40 tall (hub: r = 3 checker rows) built by studio/lib/WallKit.lua: body, shade band, 8 x 8 two-tone block checker (every
--     other block 1 stud proud), 3-stud grass overhang with stepped merlons and drips, pilasters every 48; the front wall is decorated
--     on both faces
--   * floor: 8 x 8 two-tone checker cells (zone1.floorA / floorB), flush at Y -1..0, clipped around terraces and step stacks
--   * four-tier back-corner terraces (one each side), two three-tier step stacks on the front wall, gate towers 8 x 8 x 48 in 4-stud
--     bands with the notch open above the lintel, the lintel (no sign: M5)
--   * track X 188..224 Z 118..236, kerbs, start line, six 6-wide grey footpaths, 2 invisible blockers,
--     scenery from Skins/brickbrawl/Dressing.lua `hub`, the fallback SpawnLocation
-- The plots are BuildPlots.lua's. Run order: BuildHub.lua, then BuildPlots.lua (BuildSlice runs both).
--   require(game.ServerStorage.DevSync:Clone()).run("BuildHub.lua")
-- Every colour is a token (Skins/brickbrawl/Tokens.lua); a key the place's synced Tokens lack falls back to an old token and is printed
-- as "TOKENS MISSING" (sync the skin, then run again). Every part goes through StudLook. Z-fighting rule: the scan at the end must print
-- "ZFIGHT (...): 0 pairs".
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local t0 = os.clock()

local skins = RS:FindFirstChild("Skins")
local brick = skins and skins:FindFirstChild("brickbrawl")
if not (brick and brick:FindFirstChild("Tokens") and brick:FindFirstChild("Dressing")) then
	error("BuildHub: ReplicatedStorage.Skins.brickbrawl.Tokens / Dressing missing; run the DevSync sync first", 0)
end
local Tokens = require(brick.Tokens)
local Names = require(brick.Names)
local D = require(brick.Dressing).hub
local ZC = require(RS.Shared.Config.Zones)
local C = Tokens.colors
local function loadLib(name)
	local m = Instance.new("ModuleScript")
	m.Name = name
	m.Source = HttpService:GetAsync("http://127.0.0.1:34874/studio/lib/" .. name .. ".lua", true)
	return require(m)
end
local StudLook = loadLib("StudLook")
local WK = loadLib("WallKit")
local FK = loadLib("FillKit")
local P = WK.palette(Tokens)
local Z1 = P.zone[1]
if not (D.cornerTrees[1] and D.cornerTrees[1][3]) then -- the place still has the old Dressing rows: use the spec's (3.1), loudly
	D = { cornerTrees = { { 74, 94, 1 }, { 50, 70, 2 }, { 28, 48, 3 } }, cornerBushes = { { 70, 100, 1 } },
		cornerFlowers = { { 90, 60 }, { 40, 108 }, { 60, 110 } }, frontBushes = { { 8, 226 }, { 40, 226 }, { 70, 226 } },
		frontFlowers = { { 28, 226 }, { 56, 228 }, { 88, 228 }, { 172, 214 } } }
	print("BuildHub: DRESSING OLD in the place's synced Skins (spec rows used instead; sync, then run again)")
end
local K = WK.kit(StudLook, CollectionService)
local mk, folder = K.mk, K.folder
local Dfill = require(brick.Dressing).fill
if not (Dfill and Dfill.zones and Dfill.zones[1]) then error("BuildHub: Dressing.fill missing in the place's synced Skins; run the DevSync sync first", 0) end
local F = FK.new({ K = K, P = P, C = C, fill = Dfill, StudLook = StudLook, CollectionService = CollectionService })

local lines = {}
local function log(s) print(s); table.insert(lines, s) end
if #P.missing > 0 then
	log("BuildHub: TOKENS MISSING in the place's synced Skins (old tokens used instead; sync, then run again): " .. table.concat(P.missing, ", "))
end

local fails = 0
local function check(label, ok, detail)
	log(("BuildHub: %s %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
	if not ok then fails += 1 end
end
local function near(a, b, tol) return math.abs(a - b) <= (tol or 1e-3) end
local function top(p) return p.Position.Y + p.Size.Y / 2 end
local function bottom(p) return p.Position.Y - p.Size.Y / 2 end
local function xmin(p) return p.Position.X - p.Size.X / 2 end
local function xmax(p) return p.Position.X + p.Size.X / 2 end
local function zmin(p) return p.Position.Z - p.Size.Z / 2 end
local function zmax(p) return p.Position.Z + p.Size.Z / 2 end

local function main()
-- ---- start clean: the hub, the default baseplate (its top is Y 0 like the floor's: z-fighting) ----
local old = workspace:FindFirstChild("Hub")
if old then old:Destroy() end
local bp0 = workspace:FindFirstChild("Baseplate")
if bp0 then bp0:Destroy() end

-- ---- the numbers of the spec (one place each; the revert column of m3-world-look.md section 9) ----
local X0, X1, Z0, Z1_ = 0, 412, 18, 234 -- inside the walls: HUB_Z0 = 18 (was 0)
local WALL_R = 3 -- checker rows: H = 8r + 16 = 40
local FLOOR_CELL = 8 -- 16 if the part count must drop (spec section 4.1)
local GATE_X0, GATE_X1 = 188, 224
local TOWER_H = 8 * WALL_R + 16 + 8 -- 48
local H = 8 * WALL_R + 16

local Hub = folder(workspace, "Hub")

-- ============ solids that hide wall pieces and floor cells ============
local solids = {} -- {x0,x1,y0,y1,z0,z1}
local floorSolids = {} -- same footprints, Y reaching below the floor
local function addSolid(x0, z0, x1, z1, y1)
	table.insert(solids, { x0 = x0, x1 = x1, z0 = z0, z1 = z1, y0 = 0, y1 = y1 })
end

-- terraces (left, then mirrored about X 206): { x1, z1, top } from X 0 / Z 18
local TERRACE = { { 86, 106, 8 }, { 62, 82, 20 }, { 38, 58, 30 }, { 18, 38, 38 } }
-- front-wall step stacks (left): { x0, x1, z0, top } to Z 234
local STACK = { { 130, 162, 226, 8 }, { 134, 158, 228, 16 }, { 138, 154, 230, 24 } }
local function mx(x0, x1) return X1 - x1, X1 - x0 end -- mirror about X 206
for _, t in ipairs(TERRACE) do
	addSolid(0, Z0, t[1], t[2], t[3])
	local a, b = mx(0, t[1])
	addSolid(a, Z0, b, t[2], t[3])
end
for _, s in ipairs(STACK) do
	addSolid(s[1], s[3], s[2], Z1_, s[4])
	local a, b = mx(s[1], s[2])
	addSolid(a, s[3], b, Z1_, s[4])
end
-- gate towers (8 x 8 x 48, 3 proud on each face of the front wall) with their 2 x 2 x 2 corner merlons
local TOWERS = { { 180, 188 }, { 224, 232 } }
for _, t in ipairs(TOWERS) do addSolid(t[1], 231, t[2], 239, TOWER_H + 2) end
-- floor footprints: Y from -1 up; only the terraces and stacks (not the towers: they stand on the floor)
for _, s in ipairs(solids) do
	if s.z1 <= Z1_ and not (s.x0 >= 180 and s.x1 <= 232 and s.z0 >= 231) then
		table.insert(floorSolids, { x0 = s.x0, x1 = s.x1, z0 = s.z0, z1 = s.z1, y0 = -2, y1 = 100 })
	end
end

-- ============ Dirt layer and ragged skirt ============
mk(Hub, "Dirt", -2, 16, 414, 236, -4, 3, C.dirt)
local Skirt = folder(Hub, "DirtSkirt")
do
	local lens, depths, li, di = { 16, 20, 12, 24 }, { 2, 3, 1, 3, 2, 1, 3 }, 0, 0
	local function run(name, a0, a1, fn)
		local pos, n = a0, 0
		while pos < a1 do
			li += 1; di += 1
			local len = lens[(li - 1) % #lens + 1]
			if a1 - pos - len < 8 then len = a1 - pos end
			local dep = depths[(di - 1) % #depths + 1]
			fn(pos, pos + len, dep, name .. "_" .. n)
			pos += len; n += 1
		end
	end
	run("Back", -2, 414, function(a, b, dep, nm) mk(Skirt, nm, a, 16, b, 20, -4 - dep, dep, C.dirt) end)
	run("Left", 20, 236, function(a, b, dep, nm) mk(Skirt, nm, -2, a, 2, b, -4 - dep, dep, C.dirt) end)
	run("Right", 20, 236, function(a, b, dep, nm) mk(Skirt, nm, 410, a, 414, b, -4 - dep, dep, C.dirt) end)
end

-- ============ Floor: 8 x 8 two-tone checker, flush (Y -1..0), absolute grid ============
local Floor = folder(Hub, "Floor")
local nFloor, nA, nB = 0, 0, 0
-- M5-A-1 3.3: worn patches, a recolour of existing cells: (7 i + 13 j) mod 23 == 0 or (7 (i - 1) + 13 j) mod 23 == 0 (cell 8), never a cell that touches the
-- track, a footpath, a plot (its fence and driveway) or the start line: plots keep the clean checker so the pads read
local NOWEAR = { { 186, 118, 226, 240 }, { 119, 117, 188, 125 }, { 224, 117, 294, 125 }, { 99, 139, 188, 147 }, { 99, 193, 188, 201 }, { 224, 139, 313, 147 }, { 224, 193, 313, 201 },
	{ 99, 17, 313, 119 }, { -1, 117, 102, 227 }, { 313, 117, 413, 227 } }
local function wearOk(cx, cz)
	for _, r in ipairs(NOWEAR) do
		if cx < r[3] and cx + FLOOR_CELL > r[1] and cz < r[4] and cz + FLOOR_CELL > r[2] then return false end
	end
	return true
end
local nWorn = 0
local function floorRect(x0, z0, x1, z1, canWear)
	local c = FLOOR_CELL
	for cx = math.floor(x0 / c) * c, x1 - 1, c do
		for cz = math.floor(z0 / c) * c, z1 - 1, c do
			local even = (cx / c + cz / c) % 2 == 0
			local i, j = cx // c, cz // c
			local worn = canWear and ((7 * i + 13 * j) % 23 == 0 or (7 * (i - 1) + 13 * j) % 23 == 0) and wearOk(cx, cz)
			local box = { x0 = math.max(cx, x0), x1 = math.min(cx + c, x1), z0 = math.max(cz, z0), z1 = math.min(cz + c, z1), y0 = -1, y1 = 0 }
			for _, b in ipairs(WK.clip(box, floorSolids, 0.99)) do
				nFloor += 1
				if even then nA += 1 else nB += 1 end
				if worn then nWorn += 1 end
				mk(Floor, ("Cell_%d"):format(nFloor), b.x0, b.z0, b.x1, b.z1, -1, 1, worn and Dfill.zones[1].floorC or (even and Z1.floorA or Z1.floorB))
			end
		end
	end
end
floorRect(X0, Z0, X1, Z1_, true) -- the yard
floorRect(GATE_X0, Z1_, GATE_X1, 236) -- ground under the gate opening (the wall's thickness)

-- ============ Walls (WallKit.wallRun) ============
local function run(parent, prefix, axis, f, sgn, a0, a1, decA0, decA1, capA0, capA1, double)
	return WK.wallRun(K, { parent = parent, prefix = prefix, axis = axis, f = f, sgn = sgn, r = WALL_R, a0 = a0, a1 = a1, decA0 = decA0, decA1 = decA1,
		capA0 = capA0, capA1 = capA1, pal = Z1, solids = solids, double = double })
end
local Back = folder(Hub, "BackWall", "Model")
local Left = folder(Hub, "LeftWall", "Model")
local Right = folder(Hub, "RightWall", "Model")
local FW = folder(Hub, "FrontWall", "Model")
local wallInfo = {}
-- back wall: inner face Z 18, open space +Z; body X -2..414 (covers the corners), decoration X 0..412
wallInfo.back = run(Back, "", "x", Z0, 1, -2, 414, X0, X1, -2, 414, false)
-- side walls: inner faces X 0 / X 412, Z 18..236 (the back wall covers Z 16..18); caps start at Z 21 (the back cap covers 16..21)
-- decoration stops at Z 231 (3 short of the front wall's inner face) so the corner's cells, drips and base never overlap the front wall's
wallInfo.left = run(Left, "", "z", X0, 1, Z0, 236, Z0, 231, 21, 236, false)
wallInfo.right = run(Right, "", "z", X1, -1, Z0, 236, Z0, 231, 21, 236, false)
-- front wall: two runs ending at the gate towers' side faces; both faces decorated; caps start 3 in from the side walls' caps
wallInfo.fl = run(FW, "FL_", "x", Z1_, -1, 0, 180, 3, 180, 3, 180, true)
wallInfo.fr = run(FW, "FR_", "x", Z1_, -1, 232, 412, 232, 409, 232, 409, true)
-- invisible blockers on the front wall line (belt and braces), up to the towers' inner faces
mk(FW, "BlockerLeft", 0, 232, 188, 236, 0, 14, Z1.wallA, { invisible = true, blocker = true })
mk(FW, "BlockerRight", 224, 232, 412, 236, 0, 14, Z1.wallA, { invisible = true, blocker = true })

-- ============ Terraces and step stacks ============
local Terr = folder(Hub, "Terraces")
local Stacks = folder(Hub, "StepStacks")
local function tier(parent, name, x0, z0, x1, z1, prevTop, topY, idx)
	mk(parent, name .. "_Body", x0, z0, x1, z1, prevTop, topY - 1 - prevTop, (idx % 2 == 1) and Z1.wallA or Z1.wallB)
	mk(parent, name .. "_Slab", x0, z0, x1, z1, topY - 1, 1, (idx % 2 == 1) and Z1.capA or Z1.capB)
end
for side = 1, 2 do
	local prev = 0
	for i, t in ipairs(TERRACE) do
		local a, b = 0, t[1]
		if side == 2 then a, b = mx(a, b) end
		tier(Terr, ("%s_T%d"):format(side == 1 and "L" or "R", i), a, Z0, b, t[2], prev, t[3], i)
		prev = t[3]
	end
	prev = 0
	for i, s in ipairs(STACK) do
		local a, b = s[1], s[2]
		if side == 2 then a, b = mx(a, b) end
		tier(Stacks, ("%s_S%d"):format(side == 1 and "L" or "R", i), a, s[3], b, Z1_, prev, s[4], i)
		prev = s[4]
	end
end

-- invisible keep-off shells (HFB_Blocker, 1 stud proud of the lowest tier's exposed sides, 16 tall): an 8-stud ledge IS climbable by a
-- walking jump (measured: jump rise 7.3 studs, the terraces and stacks were climbed in the first jump test), and the top of the stairs
-- reaches the wall. The shell keeps the player a stud away from the first ledge; the look is unchanged.
local Keep = folder(Hub, "KeepOff")
for side = 1, 2 do
	local function m(x0, x1) if side == 2 then return X1 - x1, X1 - x0 end return x0, x1 end
	local a, b = m(86, 87); mk(Keep, "T1_Side" .. side, a, Z0, b, 107, 0, 16, Z1.wallA, { invisible = true, blocker = true })
	a, b = m(0, 86); mk(Keep, "T1_Front" .. side, a, 106, b, 107, 0, 16, Z1.wallA, { invisible = true, blocker = true })
	a, b = m(129, 130); mk(Keep, "S1_In" .. side, a, 225, b, Z1_, 0, 16, Z1.wallA, { invisible = true, blocker = true })
	a, b = m(162, 163); mk(Keep, "S1_Out" .. side, a, 225, b, Z1_, 0, 16, Z1.wallA, { invisible = true, blocker = true })
	a, b = m(130, 162); mk(Keep, "S1_Front" .. side, a, 225, b, 226, 0, 16, Z1.wallA, { invisible = true, blocker = true })
end

-- the proud block cells are a ladder (1-stud ledges): a player jump-climbed the left wall to Y 16 in the first jump test. A 2-deep invisible
-- guard on the back and side walls' inner faces (the front wall's blockers are already 4 thick) keeps the avatar 2 studs off the cells.
mk(Keep, "WallGuardBack", X0, Z0, X1, Z0 + 2, 0, 46, Z1.wallA, { invisible = true, blocker = true })
mk(Keep, "WallGuardLeft", X0, Z0 + 2, X0 + 2, 232, 0, 46, Z1.wallA, { invisible = true, blocker = true })
mk(Keep, "WallGuardRight", X1 - 2, Z0 + 2, X1, 232, 0, 46, Z1.wallA, { invisible = true, blocker = true })

-- ============ Track, kerbs, start line, chevrons, footpaths ============
local Track = mk(Hub, "Track", GATE_X0, 118, GATE_X1, 236, 0, 0.2, C.laneGrey)
local Kerbs = folder(Hub, "Kerbs")
mk(Kerbs, "KerbLeft", 187, 118, 188, 231, 0, 0.2, C.kerbWhite) -- ends where the gate towers begin (Z 231)
mk(Kerbs, "KerbRight", 224, 118, 225, 231, 0, 0.2, C.kerbWhite)
local StartLine = mk(Hub, "StartLine", 188, 226, 224, 228, 0.2, 0.2, C.kerbWhite)
-- (M5 G2: the three block arrows on the track are gone; the track reads by its grey, kerbs and start line)
local Paths = folder(Hub, "Paths")
for _, p in ipairs({
	{ "PathBackL", 119, 118, 187, 124 }, { "PathBackR", 225, 118, 293, 124 },
	{ "PathSideL1", 100, 140, 187, 146 }, { "PathSideL2", 100, 194, 187, 200 },
	{ "PathSideR1", 225, 140, 312, 146 }, { "PathSideR2", 225, 194, 312, 200 },
}) do
	mk(Paths, p[1], p[2], p[3], p[4], p[5], 0, 0.2, C.laneGrey)
end

-- ============ Gate towers, lintel, sign ============
local Gate = folder(Hub, "Gate", "Model")
Gate:SetAttribute("OpeningCenterX", 206)
Gate:SetAttribute("ZoneId", 1)
for ti, t in ipairs(TOWERS) do
	local side = (ti == 1) and "Left" or "Right"
	for i = 0, TOWER_H / 4 - 1 do -- 4-stud bands alternating the entered zone's floorA / floorB, floorA at the bottom
		mk(Gate, ("Tower%s_%d"):format(side, i), t[1], 231, t[2], 239, 4 * i, 4, (i % 2 == 0) and Z1.floorA or Z1.floorB)
	end
	for cxi, cx in ipairs({ t[1], t[2] - 2 }) do
		for czi, cz in ipairs({ 231, 237 }) do
			mk(Gate, ("Tower%s_Merlon%d%d"):format(side, cxi, czi), cx, cz, cx + 2, cz + 2, TOWER_H, 2, Z1.capB)
		end
	end
end
for i = 0, 8 do -- lintel Y 12..16 across the 36-wide opening in 4-wide segments, NO header above it (the notch is open to the sky)
	mk(Gate, "Lintel_" .. i, GATE_X0 + 4 * i, 234, GATE_X0 + 4 * i + 4, 236, 12, 4, (i % 2 == 0) and Z1.floorB or Z1.floorA)
end
-- M5 G2 (scripter-g2): the scenery, the fallback spawn and the wall/terrace checks restored from 612b32e (the W1 sign-board
-- removal had deleted them with it; BuildHub errored at the spawn check)
-- ============ Scenery: terrace trees and bushes, floor flowers and bushes, mirrored about X 206 ============
local Scenery = folder(Hub, "Scenery")
local cornerL = folder(Scenery, "BackCornerLeft")
local cornerR = folder(Scenery, "BackCornerRight")
local frontL = folder(Scenery, "FrontLeft")
local frontR = folder(Scenery, "FrontRight")
local function box(parent, mirror, name, x, z, w, d, y0, h, col)
	if mirror then x = X1 - x - w end
	return mk(parent, name, x, z, x + w, z + d, y0, h, col)
end
local TIER_TOP = { 8, 20, 30 }
local TRUNK = { { 4, 0, 0 }, { 4, 0, 0 }, { 3, 1, 0 }, { 3, 1, 0 }, { 2, 2, 1 }, { 2, 2, 1 } }
local function tree(parent, mirror, id, cx, cz, yb)
	local tx, tz = cx - 2, cz - 2
	for i, t in ipairs(TRUNK) do
		box(parent, mirror, ("Tree%d_Trunk%d"):format(id, i), tx + t[2], tz + t[3], t[1], t[1], yb + i - 1, 1, C.dirt)
	end
	box(parent, mirror, ("Tree%d_Canopy1"):format(id), cx - 4, cz - 5, 10, 10, yb + 6, 1, C.zone1.foliage)
	box(parent, mirror, ("Tree%d_Canopy2"):format(id), cx - 2, cz - 4, 8, 8, yb + 7, 1, C.zone1.ground2)
	box(parent, mirror, ("Tree%d_Canopy3"):format(id), cx - 1, cz - 2, 6, 6, yb + 8, 1, C.zone1.foliage)
end
local function bush(parent, mirror, id, x, z, yb)
	box(parent, mirror, ("Bush%d_Low"):format(id), x, z, 4, 4, yb, 1, C.zone1.foliage)
	box(parent, mirror, ("Bush%d_High"):format(id), x, z + 1, 4, 2, yb + 1, 1, C.zone1.ground2)
end
local function bushPair(parent, mirror, id, x, z, yb)
	bush(parent, mirror, id * 2 - 1, x, z, yb)
	bush(parent, mirror, id * 2, x + 5, z + 2, yb)
end
local function flowers(parent, mirror, id, x, z)
	for i, o in ipairs({ { 0, 0 }, { 2, 1 }, { 1, 3 } }) do
		box(parent, mirror, ("Flower%d_%d"):format(id, i), x + o[1], z + o[2], 1, 1, 0, 1, (i == 2) and C.kerbWhite or C.zone1.accent)
	end
end
for _, mirror in ipairs({ false, true }) do
	local cp, fp = mirror and cornerR or cornerL, mirror and frontR or frontL
	for i, t in ipairs(D.cornerTrees) do tree(cp, mirror, i, t[1], t[2], TIER_TOP[t[3]]) end
	for i, t in ipairs(D.cornerBushes) do bushPair(cp, mirror, i, t[1], t[2], TIER_TOP[t[3]]) end
	for i, t in ipairs(D.cornerFlowers) do flowers(cp, mirror, i, t[1], t[2]) end
	for i, t in ipairs(D.frontBushes) do bushPair(fp, mirror, i, t[1], t[2], 0) end
	for i, t in ipairs(D.frontFlowers) do flowers(fp, mirror, i, t[1], t[2]) end
end

-- ============ M5-A-1 world fill: the hub (requirements/m5-world-fill.md section 5). Scenery, no function ============
local FillF = folder(Hub, "Fill")
local fillCount0 = K.count
local function sub(name) return folder(FillF, name) end
local function B(parent, name, X0, X1, Y0, Y1, Z0, Z1, col, fl) return F.box(parent, name, X0, X1, Y0, Y1, Z0, Z1, col, 1, fl) end
local SOLID = { shadow = true, collide = true } -- casts a shadow and collides (ring, statue, gantry, stall posts)
local PROP = { collide = true } -- collides, no shadow

-- 5.1 the ring (left lawn) and the glove statue (right lawn)
do
	local Ring = sub("Ring")
	B(Ring, "Apron", 128, 148, 0, 2, 160, 180, "plateBlue", SOLID)
	B(Ring, "Canvas", 130, 146, 2, 3, 162, 178, "kerbWhite", SOLID)
	for i, p in ipairs({ { 128, 160, "plateBlue" }, { 146, 178, "plateBlue" }, { 146, 160, "kerbWhite" }, { 128, 178, "kerbWhite" } }) do
		B(Ring, "Corner" .. i, p[1], p[1] + 2, 2, 11, p[2], p[2] + 2, p[3], SOLID)
	end
	for i, r in ipairs({ { 4, 5, "kerbWhite" }, { 7, 8, "plateBlue" }, { 9, 10, "kerbWhite" } }) do
		B(Ring, "RopeS" .. i, 130, 146, r[1], r[2], 160, 161, r[3], PROP)
		B(Ring, "RopeN" .. i, 130, 146, r[1], r[2], 179, 180, r[3], PROP)
		B(Ring, "RopeW" .. i, 128, 129, r[1], r[2], 162, 178, r[3], PROP)
		B(Ring, "RopeE" .. i, 147, 148, r[1], r[2], 162, 178, r[3], PROP)
	end
	B(Ring, "Step", 136, 140, 0, 1, 158, 160, "padStone", PROP)
	mk(Ring, "RingBlocker", 128, 160, 148, 180, 2, 14, Z1.wallA, { invisible = true, blocker = true }) -- nobody stands in the ring
	local Gl = sub("Glove")
	B(Gl, "Plinth", 266, 282, 0, 3, 162, 178, "padStone", SOLID)
	B(Gl, "Step", 268, 280, 3, 4, 164, 176, "kerbWhite", SOLID)
	B(Gl, "Cuff", 270, 278, 4, 8, 166, 174, "kerbWhite", SOLID)
	B(Gl, "Fist", 268, 280, 8, 16, 164, 176, "plateBlue", SOLID)
	B(Gl, "FistTop", 269, 279, 16, 20, 165, 175, "plateBlue", SOLID)
	B(Gl, "Thumb", 264, 268, 9, 15, 167, 173, "plateBlue", SOLID)
	B(Gl, "Knuckles", 270, 278, 12, 15, 163, 164, "plateBlue", SOLID)
	B(Gl, "Shine", 276, 278, 17, 19, 164, 165, "kerbWhite", SOLID)
end

-- 5.2 the gantry over the track: two posts, a beam, nine swaying pennants, two lantern cubes
do
	local G = sub("Gantry")
	B(G, "PostL", 184, 186, 0, 16, 169, 171, "fencePost", SOLID)
	B(G, "PostR", 226, 228, 0, 16, 169, 171, "fencePost", SOLID)
	B(G, "Beam", 184, 228, 16, 18, 169, 171, "plateBlue", SOLID)
	for i = 0, 8 do
		B(G, "Pennant" .. i, 188 + 4 * i, 190 + 4 * i, 14, 16, 170, 171, ({ "pop", "kerbWhite", "plateBlue" })[i % 3 + 1], { sway = true })
	end
	B(G, "LampL", 184, 186, 18, 20, 169, 171, "lamp", { N = true, shadow = true, collide = true })
	B(G, "LampR", 226, 228, 18, 20, 169, 171, "lamp", { N = true, shadow = true, collide = true })
end

-- 5.3 four stalls (decor): 12 x 8, backs toward the front wall; the two sides differ (A = awning and front colour)
do
	local St = sub("Stalls")
	local function stall(i, x, z, A)
		local function sb(name, sx0, sx1, y0, y1, sz0, sz1, col, fl) B(St, ("S%d_%s"):format(i, name), x + sx0, x + sx1, y0, y1, z + sz0, z + sz1, col, fl) end
		sb("PostA", 0, 1, 0, 8, 0, 1, "fencePost", SOLID); sb("PostB", 11, 12, 0, 8, 0, 1, "fencePost", SOLID)
		sb("PostC", 0, 1, 0, 8, 7, 8, "fencePost", SOLID); sb("PostD", 11, 12, 0, 8, 7, 8, "fencePost", SOLID)
		sb("Counter", 1, 11, 3, 4, 0, 2, "fenceRail", PROP)
		sb("Front", 1, 11, 0, 3, 0, 1, A, PROP)
		sb("Back", 1, 11, 0, 6, 7, 8, "fencePost", PROP)
		for k = 0, 5 do sb("Awn" .. k, 2 * k, 2 * k + 2, 8, 9, -1, 8, (k % 2 == 0) and A or "kerbWhite", PROP) end
		sb("GoodsA", 2, 4, 4, 5, 0, 2, "fencePost", PROP)
		sb("GoodsB", 6, 7, 4, 6, 0, 1, "leaf2", PROP)
		sb("GoodsC", 9, 10, 4, 6, 0, 1, "lamp", { N = true, collide = true })
	end
	stall(1, 104, 218, "plateBlue"); stall(2, 164, 218, "pop"); stall(3, 296, 218, "pop"); stall(4, 236, 218, "plateBlue")
end

-- 5.4 benches (8) and 5.5 lamp posts along the track (8)
do
	local Bn = sub("Benches")
	local function bench(i, x, z, restPlus)
		B(Bn, "Seat" .. i, x, x + 6, 1, 2, z, z + 2, "fenceRail", PROP)
		local bz = restPlus and (z + 1) or z -- the back stands on the rear stud (facing -Z the rear is +Z)
		B(Bn, "Back" .. i, x, x + 6, 2, 4, bz, bz + 1, "fenceRail", PROP)
		B(Bn, "LegA" .. i, x, x + 1, 0, 1, z, z + 2, "fencePost", PROP)
		B(Bn, "LegB" .. i, x + 5, x + 6, 0, 1, z, z + 2, "fencePost", PROP)
	end
	for i, b in ipairs({ { 158, 147, true }, { 118, 147, true }, { 158, 191, false }, { 118, 201, true }, { 248, 147, true }, { 288, 147, true }, { 248, 191, false }, { 288, 201, true } }) do bench(i, b[1], b[2], b[3]) end
	local Lp = sub("Lamps")
	for si, side in ipairs({ -1, 1 }) do
		for zi, z in ipairs({ 126, 148, 192, 214 }) do
			F.place(Lp, ("Lamp%d_%d"):format(si, zi), FK.S.S6.text, 1, function(r)
				local X0, X1
				if side < 0 then X0, X1 = 180 + r.d0, 180 + r.d1 else X0, X1 = 232 - r.d1, 232 - r.d0 end
				return X0, X1, r.y0 - 1, r.y1 - 1, z + r.a0, z + r.a1
			end, PROP)
		end
	end
end

-- 5.6 trees, rocks, bushes, the gym corner; 5.7 flowers and petal scatters
do
	local Lw = sub("Lawns")
	for i, t in ipairs({ { 112, 132 }, { 166, 184 }, { 140, 210 }, { 300, 132 }, { 246, 156 }, { 272, 210 } }) do tree(Lw, false, 100 + i, t[1], t[2], 0) end
	for i, r in ipairs({ { 104, 176 }, { 176, 132 }, { 122, 206 }, { 304, 150 }, { 232, 204 }, { 290, 180 } }) do
		F.place(Lw, "Rock" .. i, FK.S.S2.text, 1, function(q) return r[1] + q.a0, r[1] + q.a1, q.y0 - 1, q.y1 - 1, r[2] + q.d0 - 2, r[2] + q.d1 - 2 end, PROP)
	end
	for i, b in ipairs({ { 150, 128 }, { 104, 152 }, { 252, 128 }, { 300, 200 } }) do bushPair(Lw, false, 100 + i, b[1], b[2], 0) end
	local Gy = sub("GymCorner")
	B(Gy, "TyreA", 152, 156, 0, 1, 162, 166, "shared.ink", PROP)
	B(Gy, "TyreB", 152, 156, 1, 2, 162, 166, "padStone", PROP)
	B(Gy, "TyreC", 152, 156, 2, 3, 162, 166, "shared.ink", PROP)
	B(Gy, "StandA", 152, 153, 0, 3, 172, 173, "fencePost", PROP)
	B(Gy, "StandB", 152, 153, 0, 3, 177, 178, "fencePost", PROP)
	B(Gy, "Bar", 152, 153, 3, 4, 171, 179, "padStone", PROP) -- between the plates (the spec's 170..180 would share the plates' end planes)
	B(Gy, "PlateA", 151, 154, 2, 5, 170, 171, "shared.ink", PROP)
	B(Gy, "PlateB", 151, 154, 2, 5, 179, 180, "shared.ink", PROP)
	local Fl = sub("Flowers")
	for i, f in ipairs({ { 108, 128 }, { 182, 150 }, { 124, 160 }, { 170, 204 }, { 108, 214 }, { 302, 128 }, { 228, 160 }, { 296, 166 }, { 238, 190 }, { 300, 214 } }) do flowers(Fl, false, 100 + i, f[1], f[2]) end
	local pet = Dfill.zones[1]
	for i, p in ipairs({ { 120, 136 }, { 160, 154 }, { 110, 170 }, { 178, 176 }, { 124, 188 }, { 156, 204 }, { 122, 222 }, { 168, 212 } }) do
		for side = 1, 2 do
			local x, z = p[1], p[2]
			if side == 2 then x, z = 410 - x, z - 2 end
			B(Fl, ("PetalA%d_%d"):format(i, side), x, x + 2, 0, 0.2, z, z + 2, "pop")
			B(Fl, ("PetalB%d_%d"):format(i, side), x + 1, x + 2, 0, 0.2, z + 2, z + 3, "x2")
		end
	end
end

-- 3.2 / 3.5 the track's edge strips (the start line interrupts them at Z 226: they stop there) and the white edges of the six footpaths
do
	local Ed = sub("Edges")
	B(Ed, "TrackEdgeL", 188, 190, 0.2, 0.32, 118, 226, "shared.laneEdge")
	B(Ed, "TrackEdgeR", 222, 224, 0.2, 0.32, 118, 226, "shared.laneEdge")
	for _, p in ipairs({ { "BackL", 119, 118, 187, 124 }, { "BackR", 225, 118, 293, 124 }, { "SideL1", 100, 140, 187, 146 }, { "SideL2", 100, 194, 187, 200 },
		{ "SideR1", 225, 140, 312, 146 }, { "SideR2", 225, 194, 312, 200 } }) do
		B(Ed, "PathEdgeA_" .. p[1], p[2], p[4], 0.2, 0.32, p[3], p[3] + 1, "kerbWhite")
		B(Ed, "PathEdgeB_" .. p[1], p[2], p[4], 0.2, 0.32, p[5] - 1, p[5], "kerbWhite")
	end
	-- the gate threshold: three bands 2 deep across the lane, zone 1's floorA / floorB / floorA (Z 233..239)
	for i, ca in ipairs({ "z.floorA", "z.floorB", "z.floorA" }) do B(Ed, "Threshold_" .. i, 188, 224, 0.2, 0.32, 233 + 2 * (i - 1), 235 + 2 * (i - 1), ca) end
	-- 4.4 the hub gate without a sign: five lintel teeth (the middle one the keystone) and a crown on each tower
	local Gt = Gate
	for i, v in ipairs({ { 188, 192 }, { 196, 200 }, { 204, 208 }, { 212, 216 }, { 220, 224 } }) do
		B(Gt, "Tooth_" .. i, v[1], v[2], 16, (i == 3) and 20 or 18, 234, 236, (i == 3) and "pop" or "wallC")
	end
	for ti, t in ipairs(TOWERS) do
		F.place(Gt, "Crown" .. ti, FK.CROWN[1], 1, function(r) return t[1] + r.a0, t[1] + r.a1, TOWER_H + r.y0, TOWER_H + r.y1, 231 + r.d0, 231 + r.d1 end, {})
	end
end

-- 4.1 / 4.3 / 2.5 hub walls: the third-tone belt (y 9..11), vines in every third empty drip slot, zone 1's trees on the cap (y + 8)
do
	local Bd, Vn, Tp = sub("Band"), sub("Vines"), sub("Toppers")
	local nBand, nVine, nTop = 0, 0, 0
	local function pilsOf(axis, f, sgn, a0, a1, double)
		local out = {}
		for _, p in ipairs(FK.pilasters(a0, a1)) do
			local ok = true
			for _, face in ipairs(double and { 1, -1 } or { 1 }) do
				local q0, q1 = f, f + sgn * face * 3
				if q0 > q1 then q0, q1 = q1, q0 end
				local b = (axis == "x") and { x0 = p, x1 = p + 4, z0 = q0, z1 = q1, y0 = 0, y1 = 33 } or { x0 = q0, x1 = q1, z0 = p, z1 = p + 4, y0 = 0, y1 = 33 }
				for _, sl in ipairs(solids) do if WK.overlaps(b, sl) then ok = false end end
			end
			if ok then table.insert(out, p) end
		end
		return out
	end
	-- walls: axis, inner face f, open side sgn, decoration run a0..a1, cap run c0..c1, double
	local WALLS = {
		{ "x", Z0, 1, X0, X1, -2, 414, false }, { "z", X0, 1, Z0, 231, 21, 236, false }, { "z", X1, -1, Z0, 231, 21, 236, false },
		{ "x", Z1_, -1, 3, 180, 3, 180, true }, { "x", Z1_, -1, 232, 409, 232, 409, true },
	}
	for wi, w in ipairs(WALLS) do
		local axis, f, sgn, a0, a1, c0, c1, double = w[1], w[2], w[3], w[4], w[5], w[6], w[7], w[8]
		local pils = pilsOf(axis, f, sgn, a0, a1, double)
		-- the belt: segments between pilasters, clipped against the terraces, stacks and towers
		local at, atPil = a0, false
		local function seg(s0, s1, pilStart, pilEnd)
			s0 += 1 -- every end stops 1 stud short (2 off the 8-stud cell grid): no shared planes with the cells, which are clipped at the pilasters too
			if s0 % 8 == 0 then s0 += 1 end
			s1 -= 1
			if s1 % 8 == 0 then s1 -= 1 end
			local p0, p1 = f - sgn * 0.5, f + sgn * 1.5
			if p0 > p1 then p0, p1 = p1, p0 end
			local box = (axis == "x") and { x0 = s0, x1 = s1, z0 = p0, z1 = p1, y0 = 9, y1 = 11 } or { x0 = p0, x1 = p1, z0 = s0, z1 = s1, y0 = 9, y1 = 11 }
			for _, b in ipairs(WK.clip(box, solids, 0.99)) do
				-- a piece cut by a terrace / stack / tower stops 1 stud short of the cut (the cells are cut there too)
				local lo, hi = (axis == "x") and b.x0 or b.z0, (axis == "x") and b.x1 or b.z1
				if lo > s0 then lo += 1 end
				if hi < s1 then hi -= 1 end
				if axis == "x" then b.x0, b.x1 = lo, hi else b.z0, b.z1 = lo, hi end
				local along = hi - lo
				local cross = (axis == "x") and (b.z1 - b.z0) or (b.x1 - b.x0)
				if along >= 2 and math.abs(cross - 2) < 1e-6 then -- (a piece the cut left only part-deep is dropped)
					nBand += 1
					B(Bd, "WBand_" .. nBand, b.x0, b.x1, 9, 11, b.z0, b.z1, "wallC")
				end
			end
		end
		for _, p in ipairs(pils) do if p > at then seg(at, p, atPil, true) end at = p + 4; atPil = true end
		if a1 > at then seg(at, a1, atPil, false) end
		-- vines: the drip slots [8k + 2, 8k + 6] with k = 3 mod 12 (wall coordinate 26 mod 96), y + 8, skipped where a solid covers them
		for a = 26, 440, 96 do
			if a >= a0 and a + 4 <= a1 then
				local p0, p1 = f + sgn * 1, f + sgn * 2
				if p0 > p1 then p0, p1 = p1, p0 end
				local vb = (axis == "x") and { x0 = a, x1 = a + 4, z0 = p0, z1 = p1, y0 = 21, y1 = 34 } or { x0 = p0, x1 = p1, z0 = a, z1 = a + 4, y0 = 21, y1 = 34 }
				local hit = false
				for _, sl in ipairs(solids) do if WK.overlaps(vb, sl) then hit = true end end
				if not hit then
					nVine += 1
					F.place(Vn, "Vine" .. nVine, FK.HANGER[1], 1, FK.wallMap(axis, f, sgn, a, 8), {})
				end
			end
		end
		-- toppers: zone 1's tree (TA) in the cap gaps [8k, 8k + 4] with 8k = 64 mod 96, y + 8, not over a tower
		for a = 64, 440, 96 do
			if a >= c0 + 1 and a + 4 <= c1 - 1 then
				local over = false
				for _, t in ipairs(TOWERS) do if axis == "x" and f == Z1_ and a < t[2] + 4 and a + 4 > t[1] - 4 then over = true end end
				if not over then
					nTop += 1
					F.place(Tp, "Tree" .. nTop, FK.TOP[1].TA, 1, FK.wallMap(axis, f, sgn, a, 8), {})
				end
			end
		end
	end
	log(("BuildHub: fill walls: band %d segments, vines %d (x4 parts), cap trees %d (x3 parts)"):format(nBand, nVine, nTop))
end
log(("BuildHub: world fill parts in Hub.Fill: %d"):format(K.count - fillCount0))

-- ============ Fallback spawn: the yard centre (206, 160), used only before a plot is given ============
local sl = workspace:FindFirstChildOfClass("SpawnLocation")
if not sl then
	sl = Instance.new("SpawnLocation")
	sl.Name = "SpawnLocation"
	sl.Anchored = true
	sl.Parent = workspace
end
sl.Size = Vector3.new(6, 1, 6)
sl.Position = Vector3.new(206, 0.7, 160)
sl.Neutral = true
sl.Duration = 0
sl.Transparency = 1
sl.CanCollide = false
sl.CanQuery = false
sl.CanTouch = true
for _, c in ipairs(sl:GetChildren()) do if c:IsA("Decal") then c:Destroy() end end
sl:SetAttribute("Fallback", true)

-- ============ checks ============
-- the highest and lowest points of a wall's merlons / body
local function maxTop(model, prefix)
	local m = -1e9
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") and p.Name:find(prefix, 1, true) then m = math.max(m, top(p)) end
	end
	return m
end
check("inside the walls 412 x 216 (X 0..412, Z 18..234)",
	near(xmax(Left.Body_1), 0) and near(xmin(Right.Body_1), 412) and near(zmax(Back.Body_1), 18) and near(zmin(FW.FL_Body_1), 234),
	("X %g..%g, Z %g..%g"):format(xmax(Left.Body_1), xmin(Right.Body_1), zmax(Back.Body_1), zmin(FW.FL_Body_1)))
check("walls 2 thick, bodies Y -1..26, shade band 26..34, cap 34..37, merlons 37..40",
	near(Back.Body_1.Size.Z, 2) and near(Left.Body_1.Size.X, 2) and near(FW.FL_Body_1.Size.Z, 2) and near(top(Back.Body_1), 26)
	and near(bottom(Back.Body_1), -1) and near(bottom(Back.Band_2), 26) and near(top(Back.Band_2), 34) and near(top(Back.Cap_3), 37)
	and near(maxTop(Back, "Merlon"), H) and near(maxTop(Left, "Merlon"), H) and near(maxTop(Right, "Merlon"), H) and near(maxTop(FW, "Merlon"), H),
	("merlon tops back %g left %g right %g front %g"):format(maxTop(Back, "Merlon"), maxTop(Left, "Merlon"), maxTop(Right, "Merlon"), maxTop(FW, "Merlon")))
do
	local cells, proud, pilasters, drips, bodyColA, cellColB = 0, 0, 0, 0, 0, 0
	local badCell = {}
	for _, w in ipairs({ Back, Left, Right, FW }) do
		for _, p in ipairs(w:GetChildren()) do
			if p.Name:find("Cell_", 1, true) then
				cells += 1
				cellColB += ((p.Color.R - Z1.wallB.R) ^ 2 + (p.Color.G - Z1.wallB.G) ^ 2 + (p.Color.B - Z1.wallB.B) ^ 2 < 1e-4) and 1 or 0 -- a Part stores 8-bit colour
				-- grid: the along-edges sit on multiples of 8 (or the run's ends); the along size is at most 8
				local along = (w == Back or w == FW) and p.Size.X or p.Size.Z
				if along > 8 + 1e-3 then table.insert(badCell, p.Name) end
			elseif p.Name:find("Pilaster_", 1, true) then pilasters += 1
			elseif p.Name:find("Drip_", 1, true) then drips += 1 end
		end
	end
	check(("wall pattern: %d block cells (all wallB, none over 8 wide), %d drips, %d pilasters"):format(cells, drips, pilasters),
		cells > 100 and #badCell == 0 and cellColB == cells and drips > 100 and pilasters >= 8, table.concat(badCell, ","))
end
do
	local nT, ok = 0, true
	local want = { 8, 20, 30, 38 }
	for _, side in ipairs({ "L", "R" }) do
		for i = 1, 4 do
			local s = Terr:FindFirstChild(("%s_T%d_Slab"):format(side, i))
			nT += 1
			if not (s and near(top(s), want[i])) then ok = false end
		end
	end
	check("8 terrace tiers (tops 8 / 20 / 30 / 38, both corners)", ok and nT == 8)
	local okS = true
	for _, side in ipairs({ "L", "R" }) do
		for i, h in ipairs({ 8, 16, 24 }) do
			local s = Stacks:FindFirstChild(("%s_S%d_Slab"):format(side, i))
			if not (s and near(top(s), h)) then okS = false end
		end
	end
	check("6 front-wall step-stack tiers (tops 8 / 16 / 24, both sides)", okS)
end
-- (M5 G5: no sign plate and no SignGui on the lintel; the zone pop-up replaces the board)
check("gate opening 36 wide at X 188..224 between 8 x 8 towers 48 tall (+2 merlons), notch open (no Header)",
	near(xmax(Gate.TowerLeft_0), 188) and near(xmin(Gate.TowerRight_0), 224) and near(Gate.TowerLeft_0.Size.X, 8) and near(Gate.TowerLeft_0.Size.Z, 8)
	and near(top(Gate.TowerLeft_11), TOWER_H) and near(top(Gate.TowerRight_11), TOWER_H) and near(top(Gate.TowerLeft_Merlon11), TOWER_H + 2)
	and Gate:FindFirstChild("Header_0") == nil and near(zmin(Gate.TowerLeft_0), 231) and near(zmax(Gate.TowerLeft_0), 239))
check("tower bands alternate floorA / floorB from floorA at Y 0",
	Gate.TowerLeft_0.Color == Z1.floorA and Gate.TowerLeft_1.Color == Z1.floorB and Gate.TowerLeft_2.Color == Z1.floorA)
check("lintel 36 across at Y 12..16, 9 segments", near(bottom(Gate.Lintel_0), 12) and near(top(Gate.Lintel_8), 16) and near(xmax(Gate.Lintel_8) - xmin(Gate.Lintel_0), 36)
	and near(xmin(Gate.Lintel_0), 188) and near(xmax(Gate.Lintel_8), 224))
check("no sign board and no SignGui on the hub gate (G5)", Gate:FindFirstChild("Sign") == nil and Gate:FindFirstChild("SignGui", true) == nil)
check("track X 188..224 (36), Z 118..236, lane grey", near(xmin(Track), 188) and near(xmax(Track), 224) and near(zmin(Track), 118) and near(zmax(Track), 236) and Track.Color == C.laneGrey)
check("kerbs 1 wide outside the track, Z 118..231", near(xmax(Kerbs.KerbLeft), 188) and near(xmin(Kerbs.KerbRight), 224) and near(zmin(Kerbs.KerbLeft), 118) and Kerbs.KerbLeft.Color == C.kerbWhite)
check("start line 36 x 2 at Z 226..228 (6 inside the gate)", near(StartLine.Size.X, 36) and near(StartLine.Size.Z, 2) and near(zmin(StartLine), 226) and near(zmax(StartLine), 228) and near(234 - zmax(StartLine), 6))
check("no runway arrows on the track (G2): no Hub.Arrows, no part named Arrow*", Hub:FindFirstChild("Arrows") == nil and (function() for _, d in ipairs(Hub:GetDescendants()) do if d.Name:find("^Arrow%d") then return false end end return true end)())
check("6 footpaths 6 wide, laneGrey, join the driveways to the kerbs", #Paths:GetChildren() == 6 and near(Paths.PathBackL.Size.Z, 6) and near(xmax(Paths.PathBackL), 187) and near(xmin(Paths.PathBackR), 225)
	and near(xmax(Paths.PathSideR2), 312) and near(xmin(Paths.PathSideL1), 100))
do
	local n, bad = 0, {}
	for _, b in ipairs(CollectionService:GetTagged("HFB_Blocker")) do
		if b:IsDescendantOf(Hub) then
			n += 1
			if not (b.CanCollide and not b.CanQuery and b.Transparency == 1 and top(b) >= 10) then table.insert(bad, b.Name) end
		end
	end
	check("16 hub blockers (2 front-wall + 10 keep-off shells + 3 wall guards + the ring's) tagged HFB_Blocker: CanCollide on, CanQuery off, transparent", n == 16 and #bad == 0, ("%d tagged, bad: %s"):format(n, table.concat(bad, ",")))
end
check("fallback spawn at (206, 160)", near(sl.Position.X, 206) and near(sl.Position.Z, 160))
check("no Baseplate", workspace:FindFirstChild("Baseplate") == nil)
do
	local hA, sA, vA = Z1.floorA:ToHSV()
	local hB, sB, vB = Z1.floorB:ToHSV()
	local hue = hA * 360
	check(("floor checker: %d cells (%d floorA, %d floorB), both tones present, cell %d"):format(nFloor, nA, nB, FLOOR_CELL), nA > 100 and nB > 100 and Z1.floorA ~= Z1.floorB)
	check(("floorA token is vivid, not pale yellow (hue %.0f, S %.2f, V %.2f; spec: hue 85..130, S >= 0.45)"):format(hue, sA, vA),
		(hue >= 85 and hue <= 130 and sA >= 0.45) or #P.missing > 0, #P.missing > 0 and "tokens missing: fallback colours, re-check after the sync" or nil)
end
do
	local a = StudLook.audit(Hub, { smoothNames = {}, skip = function(d) return d.Material == Enum.Material.Neon end }) -- (the fill's lantern cubes are Neon by design)
	check(("stud look audit: every visible hub part (%d parts, %d studded, %d smooth, %d bad)"):format(a.parts, a.studded, a.smooth, #a.bad), #a.bad == 0)
	for i = 1, math.min(#a.bad, 5) do log("  bad: " .. a.bad[i]:GetFullName()) end
	log(("BuildHub: fractional-size block parts (audit): %d"):format(#a.fractional))
	local by = {}
	for _, c in ipairs(Hub:GetChildren()) do
		local n = 0
		if c:IsA("BasePart") then n = 1 else for _, d in ipairs(c:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end end
		table.insert(by, c.Name .. "=" .. n)
	end
	log("BuildHub: parts by child: " .. table.concat(by, ", "))
end
-- ZFIGHT is scanned by BuildPlots / BuildSlice at the end too (the whole Workspace); the hub alone is scanned here
local zf, nboxes, nskip = WK.zfight(0.1)
for i, pr in ipairs(zf) do
	if i <= 40 then log(("BuildHub: ZFIGHT %s  <->  %s  (%s)"):format(pr[1]:GetFullName(), pr[2]:GetFullName(), pr[3])) end
end
check(("ZFIGHT (%d visible boxes scanned, %d rotated skipped): %d pairs within 0.1 studs, same plane, same facing"):format(nboxes, nskip, #zf), #zf == 0)

local nparts = 0
for _, d in ipairs(Hub:GetDescendants()) do if d:IsA("BasePart") then nparts += 1 end end
check(("hub %d parts <= 2700 (M5 budget; the entrance planters of BuildPlots add 48 more)"):format(nparts), nparts + 48 <= 2700)
	log(("BuildHub: worn floor cells %d; %s, %d failed, %d parts in Workspace.Hub (budget: hub <= 2700 incl. the planters), built in %.2f s"):format(nWorn, fails == 0 and "PASS" or "FAIL", fails, nparts, os.clock() - t0))
workspace:SetAttribute("HFB_BuildHubLog", table.concat(lines, "\n"))
end

local ok, err = xpcall(main, debug.traceback)
if not ok then
	workspace:SetAttribute("HFB_BuildHubLog", "ERROR " .. tostring(err))
	print("BuildHub: ERROR " .. tostring(err))
	error("BuildHub failed: " .. tostring(err), 0)
end
