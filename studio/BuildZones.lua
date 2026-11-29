if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5-Z-1 (builder-z1, 2026-11-28): zones 200 x 92 from Config.Zones.M5 (read directly, so this builds the M5 world even before M5_LAYOUT flips), gate sign
-- boards and runway arrows gone, bay and mountains re-laid on the longer walls.
-- M3-14 = M3-F5-2 the six zones as tall-walled regions (builder-zones, 2026-11-28), to team/requirements/m3-world-look.md section 6
-- and m3-replan.md (TEAM CALL M3-R3: props stand on the shoulder band; bosses roam the region minus shoulder and hazard track).
-- The manager: "I like the tall walls and style"; "bosses should be able to walk around their region entirely... that square shouldn't
-- be visible". So: walls 32 tall (zone r = 2) by studio/lib/WallKit.lua, two-tone floors, gates with the sign, a landmark >= 48 tall in a
-- wall bay, mountains behind the walls, NO visible pad plates (the pad Models stay as invisible data; the roam client draws the ring).
-- Every region number comes from Config.Zones.REGION / ROAM.FALLBACK_AREA (gate Z of zone n = GATE_FIRST + GATE_STEP (n-1), u = studs past it).
--
-- Run order: BuildSlice (hub, plots, Zones.Z1, Hazard_Log, pads) -> BuildStrip -> BuildHazards -> BuildZones (this; re-runnable, replaces the
-- strip's Ground / Lane / LaneExt / StartLine and its own Region models; leaves Hazard_n and the pad Models alone) -> SetupBosses.
--   require(game.ServerStorage.DevSync:Clone()).run("BuildZones.lua")
-- Per zone: Workspace.Zones.Z<n>.Region (Model, ModelStreamingMode Nonatomic since W5-FIX-A) with Dirt, Floor, Lane, Walls, Gate, Shoulder, Props, Landmark,
-- Mountains, Guards and the invisible HFB_RoamArea box (attribute Zone). Colours: Skins/brickbrawl/Tokens.lua zone block only.
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local t0 = os.clock()

local brick = RS:FindFirstChild("Skins") and RS.Skins:FindFirstChild("brickbrawl")
if not (brick and brick:FindFirstChild("Tokens") and brick:FindFirstChild("Dressing")) then
	error("BuildZones: ReplicatedStorage.Skins.brickbrawl.Tokens / Dressing missing; run the DevSync sync first", 0)
end
local Tokens = require(brick.Tokens)
local Names = require(brick.Names)
local Dr = require(brick.Dressing)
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
local K = WK.kit(StudLook, CollectionService)
local mk, folder = K.mk, K.folder

-- the zone rows of the skin; the place's synced Dressing may still be old: use the same rows from here, loudly
local FALLBACK = { landmark = { "windmill", "pyramid", "ship", "fort", "volcano", "rocket" } }
local DZ = Dr.zones
local lines = {}
local function log(s) print(s); table.insert(lines, s) end
if not (DZ and DZ.layout == "m5") then
	DZ = FALLBACK
	log("BuildZones: DRESSING OLD in the place's synced Skins (no zones.layout = m5; the script's own landmark rows used; sync, then run again to read the skin)")
end
if #P.missing > 0 then
	log("BuildZones: TOKENS MISSING in the place's synced Skins (old tokens used instead; sync, then run again): " .. table.concat(P.missing, ", "))
end
local fails = 0
local function check(label, ok, detail)
	log(("BuildZones: %s %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
	if not ok then fails += 1 end
end
local function near(a, b, tol) return math.abs(a - b) <= (tol or 1e-3) end
local function top(p) return p.Position.Y + p.Size.Y / 2 end
local function xmin(p) return p.Position.X - p.Size.X / 2 end
local function xmax(p) return p.Position.X + p.Size.X / 2 end
local function zmin(p) return p.Position.Z - p.Size.Z / 2 end
local function zmax(p) return p.Position.Z + p.Size.Z / 2 end

local function main()
-- ---------------------------------------------------------------- numbers (all region numbers from Config)
-- M5-Z-1: the layout is Config.Zones.M5 read DIRECTLY (not REGION / ROAM), so the build is the M5 world whether or not M5_LAYOUT has flipped yet;
-- after the flip REGION / FALLBACK_AREA hold the same numbers (the first check below says so)
local REG = ZC.M5.REGION
local FA = ZC.M5.FALLBACK_AREA
local CX = ZC.LANE.origin.X -- 206
local HW = REG.ROOM_WIDTH / 2 -- 38
local XL, XR = CX - HW, CX + HW -- the room's inner faces (168, 244)
local FLIP = 2 * CX -- 412: mirror about the lane
local LANE0, LANE1 = CX - 18, CX + 18 -- 188, 224
local TL, TR = LANE0 - 1, LANE1 + 1 -- 187, 225: the throat walls' inner faces (outside the kerbs)
local THROAT = REG.THROAT_LEN -- 30 (= ROOM_START)
local WALL_R = 2 -- checker rows: H = 8 r + 16 = 32
local H = 8 * WALL_R + 16
local TOWER_H = H + 8 -- 40
local FLOOR_CELL = 16 -- zone floors: 16 (24 only if a zone passes 1,000 parts); the hub's own is 8
local BAY_MID = (REG.ROOM_START + REG.ROOM_END) / 2 -- 115
local BAY_Z0, BAY_Z1 = BAY_MID - 12, BAY_MID + 12 -- u of the bay: 24 wide centred on the room (103..127)
local BAY_X = 16 -- the bay is 16 deep (the wall steps out from v 38 to 54)
local SHOULDER_W = 2 -- the planter strip (props stand on it): X XL+2 .. XL+4
local GUARD_H = 38
local MX1 = XL - BAY_X - 2 - 16 -- the mountains stand 16 behind the bay back wall's outer face (X 126)
local MX0 = MX1 - 40
local function gateZ(n) return FA.GATE_FIRST + FA.GATE_STEP * (n - 1) end
assert(not ZC.M5_LAYOUT or (ZC.REGION.ROOM_END == REG.ROOM_END and ZC.ROAM.FALLBACK_AREA.GATE_STEP == FA.GATE_STEP), "BuildZones: M5_LAYOUT is on but REGION / FALLBACK_AREA differ from Zones.M5")
assert(FA.GATE_STEP == REG.ROOM_END, "BuildZones: GATE_STEP must equal REGION.ROOM_END")
assert(REG.ROOM_START == THROAT, "BuildZones: ROOM_START must equal THROAT_LEN")
assert(near(HW - REG.SHOULDER, REG.ROAM_HALF_WIDTH), "BuildZones: Config REGION shoulder / half width disagree")

local Zones = workspace:FindFirstChild("Zones")
for n = 1, 6 do
	if not (Zones and Zones:FindFirstChild("Z" .. n)) then error("BuildZones: Workspace.Zones.Z" .. n .. " missing; run BuildSlice.lua, BuildStrip.lua and BuildHazards.lua first", 0) end
end
local bp0 = workspace:FindFirstChild("Baseplate")
if bp0 then bp0:Destroy() end
local sight = workspace:FindFirstChild("Sight")
if sight and sight:FindFirstChild("WindmillStandIn") then sight.WindmillStandIn:Destroy() end -- the M1 stand-in; the real windmill is in zone 1's bay

-- the world fill (M5-A-1, requirements/m5-world-fill.md): FillKit holds the recipes; the colours are Dressing.fill
local fill = Dr.fill
if not (fill and fill.zones and fill.zones[6] and fill.orderLeft) then error("BuildZones: Dressing.fill missing in the place's synced Skins; run the DevSync sync first", 0) end
local F = FK.new({ K = K, P = P, C = C, fill = fill, StudLook = StudLook, CollectionService = CollectionService })
local function fcount(root) local c = 0 for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then c += 1 end end return c end

-- ---------------------------------------------------------------- one zone
local info = {}
local function build(n)
	local g = gateZ(n)
	local pal, T = P.zone[n], C["zone" .. n]
	local ZF = Zones["Z" .. n]
	for _, nm in ipairs({ "Ground", "Lane", "LaneExt", "StartLine", "Region" }) do
		local o = ZF:FindFirstChild(nm)
		if o then o:Destroy() end
	end
	-- the pad Models stay as data (the server and the clients look them up); their plates are hidden: the roam client draws a ring
	local pads = ZF:FindFirstChild("Pads")
	if pads then
		for _, d in ipairs(pads:GetDescendants()) do
			if d:IsA("BasePart") and d.Name == "Ring" then
				d.Transparency = 1
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
			end
		end
	end
	local R = Instance.new("Model")
	R.Name = "Region"
	R:SetAttribute("ZoneId", n)
	R.ModelStreamingMode = Enum.ModelStreamingMode.Nonatomic -- W5-FIX-A (PERF-2): parts stream by their own distance (SetStreamingModes)
	R.Parent = ZF
	local Floor, Mound, LaneF, Walls = folder(R, "Floor"), folder(R, "Mountains"), folder(R, "Lane"), folder(R, "Walls")
	local Shoulder, Props, LandF, Guards = folder(R, "Shoulder"), folder(R, "Props"), folder(R, "Landmark"), folder(R, "Guards")
	local info_n = { g = g, walls = {} }

	-- ground outside the walls and under everything (top Y -1)
	mk(R, "Dirt", MX0 - 8, g, FLIP - MX0 + 8, g + REG.ROOM_END, -4, 3, C.dirt)

	-- ---- floor: two-tone checker on an absolute grid, flush Y -1..0 ----
	local nA, nB, nF, nWorn = 0, 0, 0, 0
	-- M5-A-1 3.3: worn patches are a recolour of existing cells (no new parts): (7 i + 13 j) mod 19 == 0 or (7 (i - 1) + 13 j) mod 19 == 0
	-- (i = floor(X / cell), j = floor(Z / cell)); never a cell whose centre is under the lane
	local wornCol = fill.zones[n].floorC
	local function isWorn(i, j, cxc)
		if cxc >= LANE0 and cxc <= LANE1 then return false end
		return (7 * i + 13 * j) % 19 == 0 or (7 * (i - 1) + 13 * j) % 19 == 0
	end
	local function floorRect(x0, z0, x1, z1, canWear)
		local c = FLOOR_CELL
		for cx = math.floor(x0 / c) * c, x1 - 1, c do
			for cz = math.floor(z0 / c) * c, z1 - 1, c do
				local even = (cx / c + cz / c) % 2 == 0
				local worn = canWear and isWorn(cx // c, cz // c, cx + c / 2)
				nF += 1
				if even then nA += 1 else nB += 1 end
				if worn then nWorn += 1 end
				mk(Floor, "Cell_" .. nF, math.max(cx, x0), math.max(cz, z0), math.min(cx + c, x1), math.min(cz + c, z1), -1, 1, worn and wornCol or (even and pal.floorA or pal.floorB))
			end
		end
	end
	local gateFloorZ0 = (n == 1) and g or (g - 2)
	floorRect(LANE0, gateFloorZ0, LANE1, g + 3) -- between the towers
	floorRect(TL, g + 3, TR, g + THROAT) -- the throat
	if n < 6 then -- the room, leaving the next gate's tower footprints (X 180..188, 224..232; Z end - 5 .. end) to the towers
		floorRect(XL, g + THROAT, XR, g + REG.ROOM_END - 5, true)
		floorRect(XL, g + REG.ROOM_END - 5, CX - 26, g + REG.ROOM_END - 2)
		floorRect(LANE0, g + REG.ROOM_END - 5, LANE1, g + REG.ROOM_END - 2)
		floorRect(CX + 26, g + REG.ROOM_END - 5, XR, g + REG.ROOM_END - 2)
	else
		floorRect(XL, g + THROAT, XR, g + REG.ROOM_END - 2, true)
	end
	local bayLeft = (n % 2 == 1)
	if bayLeft then floorRect(XL - BAY_X, g + BAY_Z0, XL, g + BAY_Z1) else floorRect(XR, g + BAY_Z0, XR + BAY_X, g + BAY_Z1) end

	-- ---- the lane: surface, throat hazard frame (orange / ink 2-stud plates), kerbs in the room, centre dashes ----
	local laneEnd = (n < 6) and (g + REG.ROOM_END + 3) or (g + REG.ROOM_END - 5) -- zone 6 stops 3 short of the end wall's pilasters
	if n == 1 then mk(LaneF, "LanePre", LANE0, g, LANE1, g + 3, 0, 0.2, C.laneGrey) end -- between the hub gate's towers and zone 1's
	mk(LaneF, "LaneThroat", LANE0 + 1, g + 3, LANE1 - 1, g + THROAT, 0, 0.2, C.laneGrey) -- 1 narrower each side: the throat walls' base course stands there
	mk(LaneF, "Lane", LANE0, g + THROAT, LANE1, laneEnd, 0, 0.2, C.laneGrey)
	local lavaZ0, lavaZ1 = -1, -1 -- zone 5's lava tiles (the M2 stand-in, 0.3..0.5) lie across the frame: leave them their stretch
	if n == 5 then
		local ta = require(RS.Shared.Config).Hazards.LAVA.tile_along
		lavaZ0, lavaZ1 = g + 15 - ta / 2 - 0.1, g + 15 + ta / 2 + 0.1
	end
	for k = 0, 13 do
		local col = (k % 2 == 0) and C.alarmOrange or C.ink
		if not ((g + 5 + 2 * k > lavaZ0) and (g + 3 + 2 * k < lavaZ1)) then
		mk(LaneF, "TrackL_" .. k, LANE0 + 1, g + 3 + 2 * k, LANE0 + 3, g + 5 + 2 * k, 0.4, 0.2, col, { nocollide = true })
		mk(LaneF, "TrackR_" .. k, LANE1 - 3, g + 3 + 2 * k, LANE1 - 1, g + 5 + 2 * k, 0.4, 0.2, col, { nocollide = true })
		end
	end
	local kerbEnd = g + REG.ROOM_END - 5
	mk(LaneF, "KerbL", LANE0 - 1, g + THROAT, LANE0, kerbEnd, 0, 0.2, C.kerbWhite)
	mk(LaneF, "KerbR", LANE1, g + THROAT, LANE1 + 1, kerbEnd, 0, 0.2, C.kerbWhite)
	-- (M5 G2: the runway arrows are gone; the lane reads by colour, kerbs and the centre dashes)
	do -- centre dashes: 2 wide, 4 long every 8, the zone's floorB; none in the throat
		local d = 0
		for z = g + THROAT + 4, g + REG.ROOM_END - 12, 8 do
			d += 1
			mk(LaneF, "Dash_" .. d, CX - 1, z, CX + 1, z + 4, 0.2, 0.2, pal.floorB, { nocollide = true })
		end
	end

	-- ---- walls ----
	local pilasterSegs = {} -- planter segments per side ("L" / "R"): { z0, z1 }
	local function wallRunIn(parent, name, axis, f, sgn, a0, a1, d0, d1, c0, c1, solids)
		local fo = folder(parent, name)
		local r = WK.wallRun(K, { parent = fo, prefix = "", axis = axis, f = f, sgn = sgn, r = WALL_R, a0 = a0, a1 = a1, decA0 = d0, decA1 = d1,
			capA0 = c0, capA1 = c1, pal = pal, solids = solids or {}, double = false })
		info_n.walls[name] = fo
		return r, fo
	end
	local function guard(name, x0, z0, x1, z1, h)
		if x1 - x0 > 0 and z1 - z0 > 0 then mk(Guards, name, x0, z0, x1, z1, 0, h or GUARD_H, pal.wallA, { invisible = true, blocker = true }) end
	end
	local function planterSegs(a0, a1) -- the planter between the pilasters of a decorated run
		local segs, at = {}, a0
		for m = math.ceil((a0 - 22) / 48), math.floor((a1 - 4 - 22) / 48) do
			local p = 22 + 48 * m
			if p >= a0 and p + 4 <= a1 then
				if p > at then table.insert(segs, { at, p }) end
				at = p + 4
			end
		end
		if a1 > at then table.insert(segs, { at, a1 }) end
		return segs
	end

	-- ---- M5-A-1 world fill helpers (requirements/m5-world-fill.md sections 2 and 4) ----
	local Toppers, Hangers, Niches, Bands, FloorFill, HeroB = folder(R, "Toppers"), folder(R, "Hangers"), folder(R, "Niches"), folder(R, "Bands"), folder(R, "FloorFill"), folder(R, "HeroB")
	local fs = { placed = 0, moved = 0, dropped = 0, props = 0, toppers = 0, hangers = 0, band = 0, niche = 0, drops = {} }
	info_n.fill = fs
	local nicheCols = {} -- 4.2: the 8-wide checker column holding u 56 and u 152 (the next one toward +u when it holds a pilaster), on both room walls
	do
		local pils = FK.pilasters(g + 33, g + 195)
		for _, uT in ipairs({ 56, 152 }) do
			local k = math.floor((g + uT) / 8)
			for _ = 1, 3 do
				local hit = false
				for _, p in ipairs(pils) do if 8 * k < p + 4 and 8 * k + 8 > p then hit = true end end
				if not hit then break end
				k += 1
			end
			table.insert(nicheCols, k)
		end
	end
	-- 4.1 the third-tone band along a wall run: y 9..11, d -0.5..1.5 (half a stud proud of the proud cells), cut at pilasters and niches
	local function band(axis, f, sgn, a0, a1, cutsExtra)
		-- every segment end stops 1 stud short of its cut (no shared planes with the cells' ends)
		local cuts = {}
		for _, p in ipairs(FK.pilasters(a0, a1)) do table.insert(cuts, { p, p + 4, true }) end
		for _, c in ipairs(cutsExtra or {}) do if c[1] >= a0 and c[2] <= a1 then table.insert(cuts, { c[1], c[2], false }) end end
		table.sort(cuts, function(x, y) return x[1] < y[1] end)
		local at, atPil = a0, false
		local function seg(s0, s1, pilStart, pilEnd)
			s0 += 1 -- every end stops 1 stud short (2 when that lands on the 8-stud cell grid): the cells, clipped at pilasters and niches too, and the runs end on shared planes otherwise
			if s0 % 8 == 0 then s0 += 1 end
			s1 -= 1
			if s1 % 8 == 0 then s1 -= 1 end
			if s1 - s0 >= 2 then
				fs.band += 1
				local p0, p1 = f - sgn * 0.5, f + sgn * 1.5
				if p0 > p1 then p0, p1 = p1, p0 end
				if axis == "z" then F.box(Bands, "WBand_" .. fs.band, p0, p1, 9, 11, s0, s1, "wallC", n)
				else F.box(Bands, "WBand_" .. fs.band, s0, s1, 9, 11, p0, p1, "wallC", n) end
			end
		end
		for _, c in ipairs(cuts) do seg(at, c[1], atPil, c[3]); at = math.max(at, c[2]); atPil = c[3] end
		seg(at, a1, atPil, false)
	end
	local function nicheCutsOf(a0, a1)
		local out = {}
		for _, k in ipairs(nicheCols) do if 8 * k >= a0 and 8 * k + 8 <= a1 then table.insert(out, { 8 * k, 8 * k + 8 }) end end
		return out
	end

	for _, s in ipairs({ -1, 1 }) do
		local sfx = (s < 0) and "L" or "R"
		local sg = (s < 0) and 1 or -1 -- which way the open space lies from a side wall's inner face
		local function fx(x) return (s < 0) and x or FLIP - x end
		local function mr(a, b) if s < 0 then return a, b end return FLIP - b, FLIP - a end
		local hasBay = (s < 0) == bayLeft
		-- throat
		local _, tfo = wallRunIn(Walls, "Throat_" .. sfx, "z", fx(TL), sg, g + 3, g + THROAT - 2, g + 3, g + THROAT - 2, g + 3, g + THROAT - 2)
			-- a throat pilaster (WallKit puts them every 48 from an absolute phase, so which zones get one depends on the gate Z) is 3 proud and would
			-- overlap the lane's throat strip (X 189..223) in the same plane: make it 2 proud, flush with the strip's edge
			for _, pil in ipairs(tfo:GetChildren()) do
				if pil.Name:find("^Pilaster") and pil.Size.X > 2.5 then
					local x0, x1 = xmin(pil), xmax(pil)
					if sg > 0 then x1 = x0 + 2 else x0 = x1 - 2 end
					pil.Size = Vector3.new(2, pil.Size.Y, pil.Size.Z)
					pil.Position = Vector3.new((x0 + x1) / 2, pil.Position.Y, pil.Position.Z)
				end
			end
		band("z", fx(TL), sg, g + 3, g + THROAT - 2)
		local gx0, gx1 = mr(TL, TL + 2)
		guard("Throat_" .. sfx, gx0, g + 3, gx1, g + THROAT)
		-- return wall at u = 30 (inner face faces +Z)
		do
			local a0, a1 = mr(XL - 2, TL)
			local d0, d1 = mr(XL, TL)
			wallRunIn(Walls, "Return_" .. sfx, "x", g + THROAT, 1, a0, a1, d0, d1, a0, a1)
			guard("Return_" .. sfx, d0, g + THROAT, d1, g + THROAT + 2)
		end
		-- room wall, split at the bay
		local runs
		if hasBay then
			runs = { { "A", g + THROAT, g + BAY_Z0, g + THROAT + 3, g + BAY_Z0, g + THROAT + 3, g + BAY_Z0 },
				{ "B", g + BAY_Z1, g + REG.ROOM_END - 2, g + BAY_Z1, g + REG.ROOM_END - 5, g + BAY_Z1, g + REG.ROOM_END - 5 } }
		else
			runs = { { "", g + THROAT, g + REG.ROOM_END - 2, g + THROAT + 3, g + REG.ROOM_END - 5, g + THROAT + 3, g + REG.ROOM_END - 5 } }
		end
		local roomF = fx(XL)
		pilasterSegs[sfx] = {}
		for _, r in ipairs(runs) do
			local nsol = {}
			for _, c in ipairs(nicheCutsOf(r[4], r[5])) do
				local x0, x1 = roomF, roomF + sg
				if x0 > x1 then x0, x1 = x1, x0 end
				table.insert(nsol, { x0 = x0, x1 = x1, z0 = c[1], z1 = c[2], y0 = 2, y1 = 18 }) -- the proud cells of the niche column are not built
			end
			wallRunIn(Walls, "Room_" .. sfx .. r[1], "z", roomF, sg, r[2], r[3], r[4], r[5], r[6], r[7], nsol)
			band("z", roomF, sg, r[4], r[5], nicheCutsOf(r[4], r[5]))
			local px0, px1 = mr(XL, XL + 2)
			guard("Room_" .. sfx .. r[1], px0, math.max(r[2], g + THROAT + 2), px1, math.min(r[3], g + REG.ROOM_END - 4))
			for _, seg in ipairs(planterSegs(r[4], r[5])) do table.insert(pilasterSegs[sfx], seg) end
		end
		-- end wall (inner face at the gate line - 2 faces -Z); zone 6 is closed, built once
		if n < 6 then
			local a0, a1 = mr(XL - 2, CX - 26)
			local d0, d1 = mr(XL, CX - 26)
			wallRunIn(Walls, "End_" .. sfx, "x", g + REG.ROOM_END - 2, -1, a0, a1, d0, d1, a0, a1)
			guard("End_" .. sfx, d0, g + REG.ROOM_END - 4, d1, g + REG.ROOM_END - 2)
		elseif s < 0 then
			wallRunIn(Walls, "End", "x", g + REG.ROOM_END - 2, -1, XL - 2, XR + 2, XL, XR, XL - 2, XR + 2)
			guard("End", XL, g + REG.ROOM_END - 4, XR, g + REG.ROOM_END - 2)
		end
		-- the landmark bay
		if hasBay then
			local bx = XL - BAY_X
			wallRunIn(Walls, "BayBack_" .. sfx, "z", fx(bx), sg, g + BAY_Z0 - 2, g + BAY_Z1 + 2, g + BAY_Z0 + 3, g + BAY_Z1 - 3, g + BAY_Z0 - 2, g + BAY_Z1 + 2)
			band("z", fx(bx), sg, g + BAY_Z0 + 3, g + BAY_Z1 - 3)
			local a0, a1 = mr(bx, XL - 2)
			local d0, d1 = mr(bx + 3, XL - 2)
			wallRunIn(Walls, "BaySideA_" .. sfx, "x", g + BAY_Z0, 1, a0, a1, d0, d1, d0, d1)
			wallRunIn(Walls, "BaySideB_" .. sfx, "x", g + BAY_Z1, -1, a0, a1, d0, d1, d0, d1)
			-- nobody walks in: a blocker across the mouth, taller than the wall
			local m0, m1 = mr(XL - 2, XL)
			mk(Guards, "BayMouth_" .. sfx, m0, g + BAY_Z0, m1, g + BAY_Z1, 0, 40, pal.wallA, { invisible = true, blocker = true })
			-- the hero landmark A (2.6): in the bay, frame p along u from the bay centre, q depth into the bay from the room wall's line
			local rec = FK.HEROA[n]
			local zc = g + BAY_MID
			F.place(LandF, "Hero", rec.text, n, function(r)
				local X0, X1
				local q1 = (r.y0 == 0 and r.d1 > 13) and 13 or r.d1 -- a ground tier stops 3 studs short of the back wall (its pilasters and base course share the bottom plane) (same bottom plane)
				if s < 0 then X0, X1 = XL - q1, XL - r.d0 else X0, X1 = XR + r.d0, XR + q1 end
				return X0, X1, r.y0, r.y1, zc + r.a0, zc + r.a1
			end, { shadow = true, collide = true })
			local height = -1e9
			for _, d in ipairs(LandF:GetChildren()) do if d:IsA("BasePart") then height = math.max(height, top(d)) end end
			LandF:SetAttribute("Kind", rec.kind)
			LandF:SetAttribute("Height", height)
			info_n.landmark = { kind = rec.kind, height = height }
		end
		if not hasBay then -- the hero landmark B (2.6) behind the far wall: p along u from u 160, q away from the lane from abs(v) 60
			local rec = FK.HEROB[n]
			local zc = g + 160
			F.place(HeroB, "HeroB", rec.text, n, function(r)
				local X0, X1
				if s < 0 then X0, X1 = CX - 60 - r.d1, CX - 60 - r.d0 else X0, X1 = CX + 60 + r.d0, CX + 60 + r.d1 end
				return X0, X1, r.y0, r.y1, zc + r.a0, zc + r.a1
			end, { shadow = true, collide = true })
			local height = -1e9
			for _, d in ipairs(HeroB:GetChildren()) do if d:IsA("BasePart") then height = math.max(height, top(d)) end end
			HeroB:SetAttribute("Kind", rec.kind)
			HeroB:SetAttribute("Height", height)
			info_n.heroB = { kind = rec.kind, height = height }
		end
		-- shoulder props (2.2 to 2.4): slots along this wall; odd zones mirror the whole room (the left list on the right wall)
		do
			local useLeft = (s < 0) ~= (n % 2 == 1)
			local centres, order = {}, (useLeft and fill.orderLeft or fill.orderRight)
			for i = 0, #order - 1 do centres[i + 1] = (useLeft and 38 or 44) + 12 * i end
			local Lof, texts = {}, {}
			for _, id in ipairs(order) do
				local rec = (id:sub(1, 1) == "S") and FK.S[id] or FK.T[n][id]
				Lof[id] = rec.L
				texts[id] = rec.text
			end
			local avoid = {}
			for _, k in ipairs(nicheCols) do table.insert(avoid, { 8 * k - g, 8 * k + 8 - g }) end
			local placed, st = FK.plan(g, centres, order, Lof, hasBay, avoid)
			for _, pl in ipairs(placed) do
				fs.props += F.place(Props, ("%s_%s_%d"):format(pl.id, sfx, pl.slot), texts[pl.id], n, FK.wallMap("z", roomF, sg, g + pl.u0, 0), { collide = true })
			end
			fs.placed += st.placed; fs.moved += st.moved; fs.dropped += st.dropped
			table.insert(fs.drops, ("%s: %d slots, %d placed, %d moved, %d dropped (bay %d, pilaster %d, end %d, gap %d, niche %d)"):format(sfx, st.slots, st.placed, st.moved, st.dropped, st.dropBay, st.dropPil, st.dropEnd, st.dropGap, st.dropNiche))
		end
		-- toppers on the cap, in the gaps between merlons (2.5): left wall gaps 8k = 0 mod 32, right 16 mod 32, TA / TB alternating (left starts TA, right TB)
		do
			local ph, idx = (s < 0) and 0 or 16, (s < 0) and 0 or 1
			for k = math.ceil((g + 33) / 8), math.floor((g + 190) / 8) do
				local z = 8 * k
				if z % 32 == ph then
					local u = z - g
					if not (hasBay and u + 4 > 93 and u < 137) then
						local kind = (idx % 2 == 0) and "TA" or "TB"
						idx += 1
						fs.toppers += F.place(Toppers, ("%s_%s_%d"):format(kind, sfx, k), FK.TOP[n][kind], n, FK.wallMap("z", roomF, sg, z, 0), {})
					end
				end
			end
		end
		-- hangers in the empty drip slots (4.3): world Z [8k + 2, 8k + 6], k = 3 mod 4; not in a niche column or over the bay mouth; at most 11 a zone
		do
			local c = 0
			for k = math.ceil((g + 31) / 8), math.floor((g + 189) / 8) do
				if k % 4 == 3 and c < 11 then
					local a0, a1 = 8 * k + 2, 8 * k + 6
					local u0 = a0 - g
					local skip = hasBay and u0 + 4 > 101 and u0 < 129
					for _, nk in ipairs(nicheCols) do if a0 < 8 * nk + 8 and a1 > 8 * nk then skip = true end end
					if not skip then
						c += 1
						fs.hangers += F.place(Hangers, ("H_%s_%d"):format(sfx, k), FK.HANGER[n], n, FK.wallMap("z", roomF, sg, a0, 0), {})
					end
				end
			end
		end
		-- niches (4.2): shell and item, 6 parts each
		for i, k in ipairs(nicheCols) do
			local mp = FK.wallMap("z", roomF, sg, 8 * k, 0)
			fs.niche += F.place(Niches, ("N%d_%s"):format(i, sfx), FK.NICHE_SHELL, n, mp, {})
			fs.niche += F.place(Niches, ("NI%d_%s"):format(i, sfx), FK.NICHE_ITEM[n], n, mp, {})
		end
		-- shoulder: a low planter strip between the pilasters, on the inner edge of the 4-stud band, and the props on it
		local px0, px1 = mr(XL + 2, XL + 2 + SHOULDER_W)
		for i, seg in ipairs(pilasterSegs[sfx]) do
			mk(Shoulder, ("Planter_%s%d"):format(sfx, i), px0, seg[1], px1, seg[2], 0, 1, pal.wallB)
		end
	end
	info_n.planters = pilasterSegs

	-- ---- floor fill: lane edge strips, gate thresholds, scatter plates (3.2, 3.4); flat, 0.1 above the lane, no collision, no shadow ----
	do
		local uEnd = REG.ROOM_END - 4 -- 196: the next gate's threshold starts at 197
		F.box(FloorFill, "EdgeL", LANE0, LANE0 + 2, 0.2, 0.32, g + THROAT, g + uEnd, "shared.laneEdge", n)
		F.box(FloorFill, "EdgeR", LANE1 - 2, LANE1, 0.2, 0.32, g + THROAT, g + uEnd, "shared.laneEdge", n)
		if n >= 2 then -- you step over the entered zone's colours as you enter it (the hub builds zone 1's)
			-- (a hazard's path marker lying on the lane there, like zone 6's Orbit_7, is left its own square: the band is cut around it)
			local holes = {}
			local tr = ZF:FindFirstChild("Track_" .. n)
			for _, d in ipairs(tr and tr:GetDescendants() or {}) do
				if d:IsA("BasePart") and d.Position.Y - d.Size.Y / 2 < 0.4 and d.Position.Y + d.Size.Y / 2 > 0.15 and d.Size.Y < 1 and zmax(d) > g - 3 and zmin(d) < g + 3 and xmax(d) > LANE0 and xmin(d) < LANE1 then
					table.insert(holes, { xmin(d), xmax(d), zmin(d), zmax(d) })
				end
			end
			for i, ca in ipairs({ "z.floorA", "z.floorB", "z.floorA" }) do
				local za, zb = g - 3 + 2 * (i - 1), g - 1 + 2 * (i - 1)
				local xs = { { LANE0, LANE1 } }
				for _, h in ipairs(holes) do
					if h[4] > za and h[3] < zb then
						local nx = {}
						for _, r in ipairs(xs) do
							if h[2] <= r[1] or h[1] >= r[2] then table.insert(nx, r)
							else
								if h[1] > r[1] then table.insert(nx, { r[1], h[1] }) end
								if h[2] < r[2] then table.insert(nx, { h[2], r[2] }) end
							end
						end
						xs = nx
					end
				end
				for k, r in ipairs(xs) do F.box(FloorFill, ("Threshold_%d_%d"):format(i, k), r[1], r[2], 0.2, 0.32, za, zb, ca, n) end
			end
		end
		local sc = FK.SCATTER[n]
		for i = 1, 10 do
			local z = g + 40 + 15 * i
			local ax = CX + ((i % 2 == 1) and -1 or 1) * (22 + (7 * i) % 18) -- min corner; abs(v) 22..39, never on the lane or the shoulder
			local aw, ad = 2, 2
			if n == 5 then aw, ad = 1, 4 elseif n == 6 then aw, ad = 4, 4 end
			F.box(FloorFill, "ScatA_" .. i, ax, ax + aw, 0, 0.2, z, z + ad, sc[1], n, { notrans = sc.notrans })
			local by0 = (n == 6) and 0.2 or 0 -- zone 6: the star bit sits on the crater
			F.box(FloorFill, "ScatB_" .. i, ax + 1, ax + 2, by0, by0 + 0.2, z + 2, z + 3, sc[2], n, { notrans = sc.notrans, N = sc.bN })
		end
	end

	-- ---- mountains behind the walls: stepped, bodies wallTrim, tops capA / capB, 16+ behind the outer faces, never in line with a bay ----
	do
		local MT = { { 6, 40, 56 }, { 54, 30, 64 }, { 100, 36, 60 }, { 150, 40, 64 } } -- u0, length along Z, top Y (four along the 200-stud zone)
		for mi, m in ipairs(MT) do
			for _, s in ipairs({ -1, 1 }) do
				local sfx = (s < 0) and "L" or "R"
				local hasBay = (s < 0) == bayLeft
				if not (hasBay and m[1] < BAY_Z1 and m[1] + m[2] > BAY_Z0) and not (not hasBay and m[1] < 178 and m[1] + m[2] > 142) then -- (M5-A-1 2.6: none where hero B stands)
					local bx0, bx1 = MX0, MX1
					if s > 0 then bx0, bx1 = FLIP - MX1, FLIP - MX0 end
					local tops = { 24, 44, m[3] }
					for ti = 1, 3 do
						local ins = (ti - 1) * 6
						local x0, x1 = bx0 + ((s < 0) and ins or ins), bx1 - ((s < 0) and ins or ins)
						local z0, z1 = g + m[1] + ins, g + m[1] + m[2] - ins
						if z1 - z0 >= 4 and x1 - x0 >= 4 then
							local prev = (ti == 1) and -1 or tops[ti - 1]
							mk(Mound, ("M%d%s_T%d_Body"):format(mi, sfx, ti), x0, z0, x1, z1, prev, tops[ti] - 1 - prev, pal.wallTrim)
							mk(Mound, ("M%d%s_T%d_Top"):format(mi, sfx, ti), x0, z0, x1, z1, tops[ti] - 1, 1, (ti % 2 == 1) and pal.capA or pal.capB)
						end
					end
				end
			end
		end
	end

	-- ---- the roam area: one invisible box per zone, sized from Config only ----
	do
		local hx = REG.ROAM_HALF_WIDTH
		local zl = REG.ROAM_ALONG_MAX - REG.ROAM_ALONG_MIN
		local box = Instance.new("Part")
		box.Name = "RoamArea"
		box.Anchored = true
		box.Size = Vector3.new(2 * hx, 2, zl)
		box.Position = Vector3.new(CX, 1, g + (REG.ROAM_ALONG_MIN + REG.ROAM_ALONG_MAX) / 2) -- its bottom face on the floor (Y 0)
		box.Transparency = 1
		box.CanCollide = false
		box.CanQuery = false
		box.CanTouch = false
		box.CastShadow = false
		box:SetAttribute("Zone", n)
		box.Parent = R
		CollectionService:AddTag(box, ZC.ROAM_AREA_TAG)
	end
	info[n] = info_n
	return R
end

-- ---------------------------------------------------------------- gates: zone n (2..6) is entered through the previous zone's end wall
local function gate(n)
	local R = Zones["Z" .. n].Region
	local g = gateZ(n)
	local pal = P.zone[n]
	local Gt = folder(R, "Gate", "Model")
	Gt:SetAttribute("ZoneId", n)
	Gt:SetAttribute("OpeningCenterX", CX)
	for ti, t in ipairs({ { 180, 188 }, { 224, 232 } }) do
		local side = (ti == 1) and "Left" or "Right"
		mk(Gt, ("Tower%s_0"):format(side), t[1], g - 5, t[2], g + 3, -1, 5, pal.floorA)
		for i = 1, 9 do -- 4-stud bands alternating the entered zone's floorA / floorB from floorA at the bottom
			mk(Gt, ("Tower%s_%d"):format(side, i), t[1], g - 5, t[2], g + 3, 4 * i, 4, (i % 2 == 0) and pal.floorA or pal.floorB)
		end
		for cxi, cx in ipairs({ t[1], t[2] - 2 }) do
			for czi, cz in ipairs({ g - 5, g + 1 }) do
				mk(Gt, ("Tower%s_Merlon%d%d"):format(side, cxi, czi), cx, cz, cx + 2, cz + 2, TOWER_H, 2, pal.capB)
			end
		end
	end
	for i = 0, 8 do -- lintel Y 12..16, no header: the notch is open to the sky
		mk(Gt, "Lintel_" .. i, LANE0 + 4 * i, g - 2, LANE0 + 4 * i + 4, g, 12, 4, (i % 2 == 0) and pal.floorB or pal.floorA)
	end
	-- (M5 G5: no sign plate and no SignGui on the lintel; the zone pop-up says which zone this is)
	-- M5-A-1 4.4: what says "gate to zone n" is on the gate itself, in the entered zone's theme, no words: five lintel teeth (the middle one the
	-- keystone) and a crown on each tower
	for i, v in ipairs({ { 188, 192 }, { 196, 200 }, { 204, 208 }, { 212, 216 }, { 220, 224 } }) do
		F.box(Gt, "Tooth_" .. i, v[1], v[2], 16, (i == 3) and 20 or 18, g - 2, g, (i == 3) and "pop" or "wallC", n)
	end
	for ti, t in ipairs({ { 180, 188 }, { 224, 232 } }) do
		F.place(Gt, "Crown" .. ti, FK.CROWN[n], n, function(r) return t[1] + r.a0, t[1] + r.a1, TOWER_H + r.y0, TOWER_H + r.y1, g - 5 + r.d0, g - 5 + r.d1 end, {})
	end
	return Gt
end

-- ---------------------------------------------------------------- build
for n = 1, 6 do build(n) end
for n = 2, 6 do gate(n) end
-- M5 G3 (TEAM CALL M5-G3-a, orchestrator): spec 2.1 caps Neon at FK.NEON_CAP (40) a zone; zones 5 and 6's own recipes made 68 / 53.
-- Keep the landmarks' (Landmark, HeroB) first, then the parts nearest the lane centre; the rest get the plain stud recipe (same colour).
for n = 1, 6 do
	local R = Zones["Z" .. n].Region
	local keep, rest = {}, {}
	for _, fname in ipairs({ "Props", "Toppers", "Hangers", "Niches", "Bands", "FloorFill", "Landmark", "HeroB" }) do -- the fill folders (checks/World counts these)
		local fo = R:FindFirstChild(fname)
		for _, d in ipairs(fo and fo:GetDescendants() or {}) do
			if d:IsA("BasePart") and d.Material == Enum.Material.Neon then
				table.insert((fname == "Landmark" or fname == "HeroB") and keep or rest, d)
			end
		end
	end
	table.sort(rest, function(a, b) return math.abs(a.Position.X - CX) < math.abs(b.Position.X - CX) end)
	local room, trimmed = math.max(0, FK.NEON_CAP - #keep), 0
	for i, d in ipairs(rest) do
		if i > room then StudLook.apply(d); trimmed += 1 end
	end
	if trimmed > 0 then log(("BuildZones: zone %d Neon %d -> %d (cap %d; %d on landmarks kept, %d farthest from the lane made plain)"):format(n, #keep + #rest, #keep + #rest - trimmed, FK.NEON_CAP, #keep, trimmed)) end
end
log(("BuildZones: built 6 regions in %.2f s"):format(os.clock() - t0))

-- ---------------------------------------------------------------- checks
local function partsOf(root)
	local c = 0
	for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then c += 1 end end
	return c
end
local total, perZone = 0, {}
for n = 1, 6 do perZone[n] = partsOf(Zones["Z" .. n].Region); total += perZone[n] end

for n = 1, 6 do
	local g = gateZ(n)
	local R = Zones["Z" .. n].Region
	local W = info[n].walls
	-- region bounds equal Config: inner faces, room start, end wall, roam box, shoulder
	local lroom = W.Room_LA or W.Room_L
	local rroom = W.Room_RA or W.Room_R
	local ret = W.Return_L.Body_1
	local ew = (W.End_L or W.End).Body_1
	local box = R.RoamArea
	local ok = near(xmax(lroom.Body_1), CX - REG.ROOM_WIDTH / 2) and near(xmin(rroom.Body_1), CX + REG.ROOM_WIDTH / 2)
		and near(zmax(ret) - g, REG.ROOM_START) and near(zmin(ew) - g, REG.ROOM_END - 2)
		and near(box.Size.X, 2 * REG.ROAM_HALF_WIDTH) and near(box.Size.Z, REG.ROAM_ALONG_MAX - REG.ROAM_ALONG_MIN)
		and near(box.Position.Z - box.Size.Z / 2 - g, REG.ROAM_ALONG_MIN) and near(box.Position.Z + box.Size.Z / 2 - g, REG.ROAM_ALONG_MAX)
		and near(box.Position.Y - box.Size.Y / 2, 0) and near(box.Position.X, CX) and box:GetAttribute("Zone") == n
		and CollectionService:HasTag(box, ZC.ROAM_AREA_TAG)
	check(("zone %d region bounds = Config (room X %g..%g, along %d..%d, roam box %g x %g, shoulder %g)"):format(n, xmax(lroom.Body_1), xmin(rroom.Body_1), REG.ROOM_START, REG.ROOM_END - 2, box.Size.X, box.Size.Z, REG.SHOULDER), ok)
	-- wall heights
	local function maxTop(model, prefix)
		local m = -1e9
		for _, p in ipairs(model:GetChildren()) do
			if p:IsA("BasePart") and p.Name:find(prefix, 1, true) then m = math.max(m, top(p)) end
		end
		return m
	end
	local hOk = true
	for _, nm in ipairs({ "Throat_L", "Return_L", "Room_LA", "Room_L", "Room_RA", "Room_R", "End_L", "End" }) do
		if W[nm] and not near(maxTop(W[nm], "Merlon"), H) then hOk = false end
	end
	check(("zone %d walls 32 tall (merlon tops)"):format(n), hOk)
	-- closed except the gates: 360 horizontal rays from the room centre; only the two gate cones may reach 120 studs
	local origin = Vector3.new(CX, 10, g + BAY_MID)
	local misses, bad = 0, {}
	for deg = 0, 359, 1 do
		local a = math.rad(deg)
		local dir = Vector3.new(math.sin(a), 0, math.cos(a)) * 120
		local hit = workspace:Raycast(origin, dir)
		if not hit then
			misses += 1
			local fromAxis = math.min(deg, 360 - deg)
			local fromBack = math.abs(deg - 180)
			if not (fromAxis <= 26 or fromBack <= 26) then table.insert(bad, deg) end
		end
	end
	check(("zone %d walls closed except the two gate cones (%d rays reach 120 studs, %d outside the cones)"):format(n, misses, #bad), #bad == 0, table.concat(bad, ","))
	-- landmark
	local lm = info[n].landmark
	check(("zone %d landmark %s %d tall (>= 48), in the %s bay"):format(n, lm.kind, lm.height, (n % 2 == 1) and "left" or "right"),
		lm.height >= 48 and near(maxTop(R.Landmark, ""), lm.height, 0.01))
	-- mountains
	local mt, mmin = 0, 1e9
	for _, p in ipairs(R.Mountains:GetChildren()) do mt = math.max(mt, top(p)); mmin = math.min(mmin, p.Position.X - p.Size.X / 2, 1e9) end
	check(("zone %d mountains present (%d parts, highest top %g, in 48..72)"):format(n, #R.Mountains:GetChildren(), mt), #R.Mountains:GetChildren() > 0 and mt >= 48 and mt <= 72)
	-- planter and props
	local fs = info[n].fill
	check(("zone %d shoulder: %d planter segments, %d prop parts (%d slots placed, %d moved, %d dropped)"):format(n, #R.Shoulder:GetChildren(), #R.Props:GetChildren(), fs.placed, fs.moved, fs.dropped), #R.Shoulder:GetChildren() > 0 and #R.Props:GetChildren() > 0)
	for _, l in ipairs(fs.drops) do log(("BuildZones: zone %d slots %s"):format(n, l)) end
	log(("BuildZones: zone %d fill: props %d, toppers %d, hangers %d, band %d, niche %d, hero A %d (%s, %g tall), hero B %d (%s, %g tall), floor %d, gate %d"):format(n, fs.props, fs.toppers, fs.hangers, fs.band, fs.niche,
		#R.Landmark:GetChildren(), info[n].landmark.kind, info[n].landmark.height, #R.HeroB:GetChildren(), info[n].heroB.kind, info[n].heroB.height, #R.FloorFill:GetChildren(), (n >= 2) and #R.Gate:GetChildren() or 0))
	check(("zone %d hero B %s %g tall: at least 16 over the 32 wall"):format(n, info[n].heroB.kind, info[n].heroB.height), info[n].heroB.height >= 48)
end
do -- gates 2..6
	local ok, noSign = true, true
	for n = 2, 6 do
		local Gt = Zones["Z" .. n].Region.Gate
		local g = gateZ(n)
		local pal = P.zone[n]
		if not (near(xmax(Gt.TowerLeft_0), 188) and near(xmin(Gt.TowerRight_0), 224) and near(top(Gt.TowerLeft_9), TOWER_H) and near(top(Gt.TowerRight_9), TOWER_H)
			and near(Gt.TowerLeft_0.Size.Z, 8) and near(zmin(Gt.TowerLeft_0), g - 5) and near(zmax(Gt.TowerLeft_0), g + 3) and Gt.TowerLeft_0.Color == pal.floorA
			and Gt.TowerLeft_1.Color == pal.floorB and Gt:FindFirstChild("Header_0") == nil and near(Gt.Lintel_0.Position.Y - Gt.Lintel_0.Size.Y / 2, 12)) then ok = false end
		if Gt:FindFirstChild("Sign") or Gt:FindFirstChild("SignGui", true) then noSign = false end
	end
	check("gates 2..6: opening X 188..224 between 8 x 8 x 40 banded towers, open notch above the lintel", ok)
	check("gates 2..6: NO sign board and no SignGui (G5; openings and walls stay)", noSign)
end
-- hazards are found by the system lookup (tag HFB_Hazard, HazardId 1..6, TrackHome in the zone's throat on the lane axis)
do
	local byId = {}
	for _, m in ipairs(CollectionService:GetTagged("HFB_Hazard")) do byId[m:GetAttribute("HazardId")] = (byId[m:GetAttribute("HazardId")] or 0) + 1 end
	local ok = true
	for id = 1, 6 do
		local g = gateZ(id)
		local found
		for _, m in ipairs(CollectionService:GetTagged("HFB_Hazard")) do if m:GetAttribute("HazardId") == id then found = m end end
		local home = found and found:GetAttribute("TrackHome")
		local z = home and home.Position.Z or (found and found:GetPivot().Position.Z)
		if not (byId[id] == 1 and z and z >= g and z <= g + THROAT) then ok = false end
	end
	check("6 hazards found by tag HFB_Hazard, one per id, inside their zone's throat (nothing under Workspace.Zones.Z<n> but the Region and the pads changed)", ok)
end
do -- no pad plates visible
	local function inBoss(d)
		local a = d.Parent
		while a and a ~= workspace do
			if a:GetAttribute("CreatureId") ~= nil or CollectionService:HasTag(a, "HFB_Boss") then return true end
			a = a.Parent
		end
		return false
	end
	local vis = {}
	for n = 1, 6 do
		local pads = Zones["Z" .. n]:FindFirstChild("Pads")
		if pads then
			for _, d in ipairs(pads:GetDescendants()) do
				if d:IsA("BasePart") and d.Transparency < 1 and not inBoss(d) then table.insert(vis, d:GetFullName()) end
			end
		end
	end
	check("no visible pad plate or anchor left (every pad part under Zones.Z<n>.Pads outside the boss models is transparent)", #vis == 0, table.concat(vis, ",", 1, math.min(#vis, 4)))
end
do
	local nBlock, bad = 0, {}
	for n = 1, 6 do
		for _, b in ipairs(Zones["Z" .. n].Region.Guards:GetChildren()) do
			nBlock += 1
			if not (b.CanCollide and not b.CanQuery and b.Transparency == 1 and CollectionService:HasTag(b, "HFB_Blocker") and top(b) >= 36) then table.insert(bad, b:GetFullName()) end
		end
	end
	check(("%d keep-off guards (2 deep on every wall's inner face, bay mouths 40 tall) tagged HFB_Blocker, CanCollide on, CanQuery off"):format(nBlock), #bad == 0 and nBlock >= 54, table.concat(bad, ","))
end
do
	local aOk, nStud, nBad = true, 0, 0
	for n = 1, 6 do
		local a = StudLook.audit(Zones["Z" .. n].Region, { smoothNames = { LavaCore = true }, skip = function(d) return d.Material == Enum.Material.Neon end }) -- (the fill's lamps and embers are Neon by design)
		nStud += a.studded
		nBad += #a.bad
		for i = 1, math.min(#a.bad, 3) do log("  bad: " .. a.bad[i]:GetFullName()) end
	end
	check(("stud look audit over the six regions (%d studded, %d bad)"):format(nStud, nBad), nBad == 0)
end
local zf, nboxes, nskip = WK.zfight(0.1)
for i, pr in ipairs(zf) do
	if i <= 40 then log(("BuildZones: ZFIGHT %s  <->  %s  (%s)"):format(pr[1]:GetFullName(), pr[2]:GetFullName(), pr[3])) end
end
check(("ZFIGHT (%d visible boxes scanned, %d rotated skipped): %d pairs within 0.1 studs, same plane, same facing"):format(nboxes, nskip, #zf), #zf == 0)
check("no Baseplate", workspace:FindFirstChild("Baseplate") == nil)
do
	local hubN, plotN = 0, 0
	local hub, plots = workspace:FindFirstChild("Hub"), workspace:FindFirstChild("Plots")
	if hub then hubN = partsOf(hub) end
	if plots then plotN = partsOf(plots) end
	log(("BuildZones: part counts: zones %s (total %d), hub %d, plots %d; world %d (budget 6000; hub with plots 3000, m3-performance)"):format(table.concat(perZone, " / "), total, hubN, plotN, total + hubN + plotN))
	-- M5-PL-4: the 6,000 is the number a client loads at one place, no longer the world total (zones are 2.3x the floor): hub + plots + the two largest zones at once
	local two = 0
	for n = 1, 5 do two = math.max(two, perZone[n] + perZone[n + 1]) end
	check(("loaded at one place (hub + plots + two neighbouring zones) = %d <= 6000 (world total %d is reported only)"):format(hubN + plotN + two, total + hubN + plotN), hubN + plotN + two <= 6000)
	do -- M5: per-zone budget (1,000 a zone at this stage leaves room for the wave-3 fill) and no runway arrows
		local worst, arrows = 0, 0
		for n = 1, 6 do worst = math.max(worst, perZone[n]) end
		for _, d in ipairs(Zones:GetDescendants()) do
			if d:IsA("BasePart") and (d.Name:find("^Arrow%d") or d.Name:find("^Chevron") and not d:FindFirstAncestorWhichIsA("Model").Name:find("^Track_")) then arrows += 1 end
		end
		log(("BuildZones: per-zone Region parts %s (budget 1000, worst %d, headroom %d)"):format(table.concat(perZone, " / "), worst, 1000 - worst))
		check("every zone Region within 1,000 parts (FLOOR_CELL 24 only if one passes)", worst <= 1000, worst)
		check("no runway arrow or floor chevron under Workspace.Zones (the hazard path plates in Track_<n> are not arrows)", arrows == 0, arrows)
	end
end
log(("BuildZones: %s, %d failed, built in %.2f s"):format(fails == 0 and "PASS" or "FAIL", fails, os.clock() - t0))
workspace:SetAttribute("HFB_BuildZonesLog", table.concat(lines, "\n"))
end

local ok, err = xpcall(main, debug.traceback)
if not ok then
	workspace:SetAttribute("HFB_BuildZonesLog", "ERROR " .. tostring(err))
	print("BuildZones: ERROR " .. tostring(err))
	error("BuildZones failed: " .. tostring(err), 0)
end
