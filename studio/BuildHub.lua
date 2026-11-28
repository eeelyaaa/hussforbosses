if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-12d the hub, rebuilt to team/requirements/m3-world-look.md (art-director, 2026-11-28; the manager: "I like the tall walls and
-- style", "we need to use the stud texture that roblox games all use"). Builds Workspace.Hub and nothing else:
--   * the inside is 412 x 216 (X 0..412, Z 18..234); dirt layer Y -4..-1 under everything; ragged dirt skirt
--   * walls 40 tall (hub: r = 3 checker rows) built by studio/lib/WallKit.lua: body, shade band, 8 x 8 two-tone block checker (every
--     other block 1 stud proud), 3-stud grass overhang with stepped merlons and drips, pilasters every 48; the front wall is decorated
--     on both faces
--   * floor: 8 x 8 two-tone checker cells (zone1.floorA / floorB), flush at Y -1..0, clipped around terraces and step stacks
--   * four-tier back-corner terraces (one each side), two three-tier step stacks on the front wall, gate towers 8 x 8 x 48 in 4-stud
--     bands with the notch open above the lintel, the lintel and the two-line sign
--   * track X 188..224 Z 118..236, kerbs, start line, three 4-part block arrows, six 6-wide grey footpaths, 2 invisible blockers,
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
local P = WK.palette(Tokens)
local Z1 = P.zone[1]
if not (D.cornerTrees[1] and D.cornerTrees[1][3]) then -- the place still has the old Dressing rows: use the spec's (3.1), loudly
	D = { gate = D.gate, cornerTrees = { { 74, 94, 1 }, { 50, 70, 2 }, { 28, 48, 3 } }, cornerBushes = { { 70, 100, 1 } },
		cornerFlowers = { { 90, 60 }, { 40, 108 }, { 60, 110 } }, frontBushes = { { 8, 226 }, { 40, 226 }, { 70, 226 }, { 104, 224 }, { 166, 222 } },
		frontFlowers = { { 28, 226 }, { 56, 228 }, { 88, 228 }, { 118, 222 }, { 172, 214 } } }
	print("BuildHub: DRESSING OLD in the place's synced Skins (spec rows used instead; sync, then run again)")
end
local K = WK.kit(StudLook, CollectionService)
local mk, folder = K.mk, K.folder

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
local function floorRect(x0, z0, x1, z1)
	local c = FLOOR_CELL
	for cx = math.floor(x0 / c) * c, x1 - 1, c do
		for cz = math.floor(z0 / c) * c, z1 - 1, c do
			local even = (cx / c + cz / c) % 2 == 0
			local box = { x0 = math.max(cx, x0), x1 = math.min(cx + c, x1), z0 = math.max(cz, z0), z1 = math.min(cz + c, z1), y0 = -1, y1 = 0 }
			for _, b in ipairs(WK.clip(box, floorSolids, 0.99)) do
				nFloor += 1
				if even then nA += 1 else nB += 1 end
				mk(Floor, ("Cell_%d"):format(nFloor), b.x0, b.z0, b.x1, b.z1, -1, 1, even and Z1.floorA or Z1.floorB)
			end
		end
	end
end
floorRect(X0, Z0, X1, Z1_) -- the yard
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
local Arrows = folder(Hub, "Arrows")
for i, zc in ipairs({ 130, 170, 210 }) do -- arrow centre Z; the block arrow points to +Z (zone 1): shaft 8 wide + a 3-plate head, 4 parts (look review F5, 2026-11-28)
	local o = { nocollide = true }
	mk(Arrows, ("Arrow%d_Shaft"):format(i), 202, zc - 8, 210, zc + 2, 0.2, 0.2, C.arrowYellow, o)
	mk(Arrows, ("Arrow%d_Head1"):format(i), 194, zc + 2, 218, zc + 5, 0.2, 0.2, C.arrowYellow, o)
	mk(Arrows, ("Arrow%d_Head2"):format(i), 198, zc + 5, 214, zc + 8, 0.2, 0.2, C.arrowYellow, o)
	mk(Arrows, ("Arrow%d_Head3"):format(i), 202, zc + 8, 210, zc + 11, 0.2, 0.2, C.arrowYellow, o)
end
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
local nzone = 1
local title = (D.gate.title:gsub("{n}", tostring(nzone)):gsub("{name}", function() return Names.zones[nzone]:upper() end))
local sub = (D.gate.sub:gsub("{power}", function() return tostring(ZC.POWER["z" .. nzone .. "_t1"]) end))
local plate = mk(Gate, "Sign", 190, 233, 222, 234, 12, 4, C.plateBlue, { stud = { smooth = true } })
plate:SetAttribute("Line1", title)
plate:SetAttribute("Line2", sub)
do
	local gui = Instance.new("SurfaceGui")
	gui.Name = "SignGui"
	gui.Face = Enum.NormalId.Front -- -Z: toward the yard
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50 -- the plate is 32 x 4 studs: 1600 x 200 px, so text sizes below are studs x 50 (a world label sized in studs)
	gui.LightInfluence = 0
	gui.Parent = plate
	local font = Font.new("rbxasset://fonts/families/" .. Tokens.font.family .. ".json", Enum.FontWeight[Tokens.font.weight])
	local function line(nm, text, y, h, size)
		local l = Instance.new("TextLabel")
		l.Name = nm
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromOffset(0, y)
		l.Size = UDim2.fromOffset(1600, h)
		l.FontFace = font
		l.Text = text
		l.TextSize = size
		l.TextScaled = false
		l.TextColor3 = C.white
		local st = Instance.new("UIStroke")
		st.Color = C.ink
		st.Thickness = 4
		st.Parent = l
		l.Parent = gui
	end
	line("Line1", title, 4, 118, 108) -- cap height about 1.5 studs: reads from about 30
	line("Line2", sub, 124, 72, 62) -- cap height about 0.9 stud: reads from about 18
end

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
check("gate opening 36 wide at X 188..224 between 8 x 8 towers 48 tall (+2 merlons), notch open (no Header)",
	near(xmax(Gate.TowerLeft_0), 188) and near(xmin(Gate.TowerRight_0), 224) and near(Gate.TowerLeft_0.Size.X, 8) and near(Gate.TowerLeft_0.Size.Z, 8)
	and near(top(Gate.TowerLeft_11), TOWER_H) and near(top(Gate.TowerRight_11), TOWER_H) and near(top(Gate.TowerLeft_Merlon11), TOWER_H + 2)
	and Gate:FindFirstChild("Header_0") == nil and near(zmin(Gate.TowerLeft_0), 231) and near(zmax(Gate.TowerLeft_0), 239))
check("tower bands alternate floorA / floorB from floorA at Y 0",
	Gate.TowerLeft_0.Color == Z1.floorA and Gate.TowerLeft_1.Color == Z1.floorB and Gate.TowerLeft_2.Color == Z1.floorA)
check("lintel 36 across at Y 12..16, 9 segments", near(bottom(Gate.Lintel_0), 12) and near(top(Gate.Lintel_8), 16) and near(xmax(Gate.Lintel_8) - xmin(Gate.Lintel_0), 36)
	and near(xmin(Gate.Lintel_0), 188) and near(xmax(Gate.Lintel_8), 224))
check("sign two lines", Gate.Sign:GetAttribute("Line1") == "1 BRICK MEADOW" and Gate.Sign:GetAttribute("Line2") == "BOSSES FROM 25 POWER",
	tostring(Gate.Sign:GetAttribute("Line1")) .. " / " .. tostring(Gate.Sign:GetAttribute("Line2")))
check("track X 188..224 (36), Z 118..236, lane grey", near(xmin(Track), 188) and near(xmax(Track), 224) and near(zmin(Track), 118) and near(zmax(Track), 236) and Track.Color == C.laneGrey)
check("kerbs 1 wide outside the track, Z 118..231", near(xmax(Kerbs.KerbLeft), 188) and near(xmin(Kerbs.KerbRight), 224) and near(zmin(Kerbs.KerbLeft), 118) and Kerbs.KerbLeft.Color == C.kerbWhite)
check("start line 36 x 2 at Z 226..228 (6 inside the gate)", near(StartLine.Size.X, 36) and near(StartLine.Size.Z, 2) and near(zmin(StartLine), 226) and near(zmax(StartLine), 228) and near(234 - zmax(StartLine), 6))
check("3 block arrows of 4 parts (shaft X 202..210 Z z-8..z+2, head X 194..218 / 198..214 / 202..210), centres Z 130 / 170 / 210", #Arrows:GetChildren() == 12 and near(xmin(Arrows.Arrow1_Head1), 194) and near(xmax(Arrows.Arrow1_Head1), 218)
	and near(zmin(Arrows.Arrow1_Shaft), 122) and near(zmax(Arrows.Arrow3_Head3), 221) and near(xmin(Arrows.Arrow2_Shaft), 202) and Arrows.Arrow1_Shaft.Color == C.arrowYellow)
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
	check("15 hub blockers (2 front-wall + 10 keep-off shells + 3 wall guards) tagged HFB_Blocker: CanCollide on, CanQuery off, transparent", n == 15 and #bad == 0, ("%d tagged, bad: %s"):format(n, table.concat(bad, ",")))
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
	local a = StudLook.audit(Hub, { smoothNames = { Sign = true } })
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
log(("BuildHub: %s, %d failed, %d parts in Workspace.Hub (budget: hub <= 3000 with plots, m3-performance), built in %.2f s"):format(fails == 0 and "PASS" or "FAIL", fails, nparts, os.clock() - t0))
workspace:SetAttribute("HFB_BuildHubLog", table.concat(lines, "\n"))
end

local ok, err = xpcall(main, debug.traceback)
if not ok then
	workspace:SetAttribute("HFB_BuildHubLog", "ERROR " .. tostring(err))
	print("BuildHub: ERROR " .. tostring(err))
	error("BuildHub failed: " .. tostring(err), 0)
end
