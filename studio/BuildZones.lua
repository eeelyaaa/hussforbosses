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
-- Per zone: Workspace.Zones.Z<n>.Region (Model, ModelStreamingMode Atomic) with Dirt, Floor, Lane, Walls, Gate, Shoulder, Props, Landmark,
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
local P = WK.palette(Tokens)
local K = WK.kit(StudLook, CollectionService)
local mk, folder = K.mk, K.folder

-- the zone rows of the skin; the place's synced Dressing may still be old: use the same rows from here, loudly
local FALLBACK = {
	landmark = { "windmill", "pyramid", "ship", "fort", "volcano", "rocket" },
	props = {
			{ { "R", 52, "bush" }, { "L", 68, "crate" }, { "R", 110, "post" }, { "L", 170, "bush" }, { "R", 162, "bush" }, { "L", 48, "post" } },
			{ { "L", 56, "post" }, { "R", 76, "crate" }, { "L", 162, "crate" }, { "R", 116, "post" }, { "R", 178, "bush" }, { "L", 182, "bush" } },
			{ { "R", 56, "crate" }, { "L", 72, "bush" }, { "R", 114, "crate" }, { "L", 166, "post" }, { "R", 170, "post" }, { "L", 48, "crate" } },
			{ { "L", 60, "bush" }, { "R", 80, "post" }, { "L", 158, "crate" }, { "R", 120, "bush" }, { "R", 174, "crate" }, { "L", 184, "post" } },
			{ { "R", 48, "post" }, { "L", 64, "post" }, { "R", 106, "crate" }, { "L", 174, "crate" }, { "R", 166, "bush" }, { "L", 162, "bush" } },
			{ { "L", 52, "crate" }, { "R", 72, "post" }, { "L", 154, "post" }, { "R", 124, "crate" }, { "R", 182, "bush" }, { "L", 184, "bush" } },
	},
}
local DZ = Dr.zones
local lines = {}
local function log(s) print(s); table.insert(lines, s) end
if not (DZ and DZ.layout == "m5") then
	DZ = FALLBACK
	log("BuildZones: DRESSING OLD in the place's synced Skins (no zones.layout = m5; the script's own M5 rows used; sync, then run again to read the skin)")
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

-- ---------------------------------------------------------------- landmarks (blocky, cheap; centred on (cx, cz) in the bay)
local function cb(parent, name, cx, cz, wx, wz, y0, h, col, o) return mk(parent, name, cx - wx / 2, cz - wz / 2, cx + wx / 2, cz + wz / 2, y0, h, col, o) end
local LM = {}
function LM.windmill(F, cx, cz, pal, T)
	cb(F, "Tier1", cx, cz, 12, 12, 0, 10, pal.wallA)
	cb(F, "Tier2", cx, cz, 10, 10, 10, 10, pal.wallB)
	cb(F, "Tier3", cx, cz, 8, 8, 20, 10, pal.wallA)
	cb(F, "Cap", cx, cz, 6, 6, 30, 4, pal.wallTrim)
	-- the sails face +X for a left bay and -X for a right one: two bars (a plus), one plane behind the other
	local sx = (cx < CX) and 1 or -1
	local function bar(name, d0, d1, wz, y0, h, col)
		local a, b = cx + sx * d0, cx + sx * d1
		mk(F, name, math.min(a, b), cz - wz / 2, math.max(a, b), cz + wz / 2, y0, h, col)
	end
	bar("SailV", 4, 6, 2, 19, 30, C.kerbWhite)
	bar("SailH", 6, 7, 20, 33, 2, C.kerbWhite)
	return 49
end
function LM.pyramid(F, cx, cz, pal, T)
	for i = 0, 5 do
		cb(F, "Tier" .. (i + 1), cx, cz, 12 - 2 * i, 20 - 2 * i, 8 * i, 8, (i % 2 == 0) and pal.floorA or pal.floorB)
	end
	cb(F, "Apex", cx, cz, 2, 4, 48, 3, pal.wallA)
	return 51
end
function LM.ship(F, cx, cz, pal, T)
	cb(F, "Keel", cx, cz, 8, 16, 0, 2, pal.wallTrim)
	cb(F, "Hull", cx, cz, 12, 20, 2, 6, pal.wallA)
	cb(F, "Rail", cx, cz, 12, 20, 8, 2, pal.wallB)
	cb(F, "Mast", cx, cz, 2, 2, 10, 44, pal.wallTrim)
	local sx = (cx < CX) and 1 or -1
	local function sail(name, y0, h, col)
		local a, b = cx + sx * 1, cx + sx * 2
		mk(F, name, math.min(a, b), cz - 7, math.max(a, b), cz + 7, y0, h, col)
	end
	sail("SailLow", 12, 14, pal.capA)
	sail("SailHigh", 28, 14, pal.capB)
	cb(F, "Flag", cx, cz, 1, 4, 54, 3, T.accent)
	return 57
end
function LM.fort(F, cx, cz, pal, T)
	cb(F, "Tier1", cx, cz, 12, 12, 0, 16, pal.wallA)
	cb(F, "Tier2", cx, cz, 10, 10, 16, 16, pal.wallB)
	cb(F, "Tier3", cx, cz, 8, 8, 32, 14, pal.wallA)
	for i, o in ipairs({ { -4, -4 }, { 2, -4 }, { -4, 2 }, { 2, 2 } }) do
		mk(F, "Merlon" .. i, cx + o[1], cz + o[2], cx + o[1] + 2, cz + o[2] + 2, 46, 4, pal.capB)
	end
	cb(F, "Pole", cx, cz, 2, 2, 46, 6, pal.wallTrim)
	cb(F, "Flag", cx, cz, 1, 4, 52, 3, T.accent)
	return 55
end
function LM.volcano(F, cx, cz, pal, T)
	local w = { { 12, 20 }, { 10, 16 }, { 8, 12 }, { 6, 10 }, { 4, 8 } }
	for i, s in ipairs(w) do
		cb(F, "Tier" .. i, cx, cz, s[1], s[2], 9 * (i - 1), 9, (i % 2 == 1) and pal.wallA or pal.wallB)
	end
	cb(F, "Rim", cx, cz, 4, 8, 45, 2, pal.wallTrim)
	local core = cb(F, "LavaCore", cx, cz, 4, 4, 47, 4, T.accent, { stud = { neon = true } })
	return 51, core
end
function LM.rocket(F, cx, cz, pal, T)
	cb(F, "Pad", cx, cz, 12, 12, 0, 2, C.padStone)
	cb(F, "Body1", cx, cz, 8, 8, 2, 16, pal.capA)
	cb(F, "Band", cx, cz, 8, 8, 18, 2, T.accent)
	cb(F, "Body2", cx, cz, 8, 8, 20, 14, pal.capA)
	cb(F, "Nose1", cx, cz, 6, 6, 34, 6, pal.capB)
	cb(F, "Nose2", cx, cz, 4, 4, 40, 6, pal.wallA)
	cb(F, "Nose3", cx, cz, 2, 2, 46, 6, T.accent)
	cb(F, "FinN", cx, cz + 5.5, 4, 3, 2, 8, pal.wallA)
	cb(F, "FinS", cx, cz - 5.5, 4, 3, 2, 8, pal.wallA)
	return 52
end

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
	R.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	R.Parent = ZF
	local Floor, Mound, LaneF, Walls = folder(R, "Floor"), folder(R, "Mountains"), folder(R, "Lane"), folder(R, "Walls")
	local Shoulder, Props, LandF, Guards = folder(R, "Shoulder"), folder(R, "Props"), folder(R, "Landmark"), folder(R, "Guards")
	local info_n = { g = g, walls = {} }

	-- ground outside the walls and under everything (top Y -1)
	mk(R, "Dirt", MX0 - 8, g, FLIP - MX0 + 8, g + REG.ROOM_END, -4, 3, C.dirt)

	-- ---- floor: two-tone checker on an absolute grid, flush Y -1..0 ----
	local nA, nB, nF = 0, 0, 0
	local function floorRect(x0, z0, x1, z1)
		local c = FLOOR_CELL
		for cx = math.floor(x0 / c) * c, x1 - 1, c do
			for cz = math.floor(z0 / c) * c, z1 - 1, c do
				local even = (cx / c + cz / c) % 2 == 0
				nF += 1
				if even then nA += 1 else nB += 1 end
				mk(Floor, "Cell_" .. nF, math.max(cx, x0), math.max(cz, z0), math.min(cx + c, x1), math.min(cz + c, z1), -1, 1, even and pal.floorA or pal.floorB)
			end
		end
	end
	local gateFloorZ0 = (n == 1) and g or (g - 2)
	floorRect(LANE0, gateFloorZ0, LANE1, g + 3) -- between the towers
	floorRect(TL, g + 3, TR, g + THROAT) -- the throat
	if n < 6 then -- the room, leaving the next gate's tower footprints (X 180..188, 224..232; Z end - 5 .. end) to the towers
		floorRect(XL, g + THROAT, XR, g + REG.ROOM_END - 5)
		floorRect(XL, g + REG.ROOM_END - 5, CX - 26, g + REG.ROOM_END - 2)
		floorRect(LANE0, g + REG.ROOM_END - 5, LANE1, g + REG.ROOM_END - 2)
		floorRect(CX + 26, g + REG.ROOM_END - 5, XR, g + REG.ROOM_END - 2)
	else
		floorRect(XL, g + THROAT, XR, g + REG.ROOM_END - 2)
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
	local function wallRunIn(parent, name, axis, f, sgn, a0, a1, d0, d1, c0, c1)
		local fo = folder(parent, name)
		local r = WK.wallRun(K, { parent = fo, prefix = "", axis = axis, f = f, sgn = sgn, r = WALL_R, a0 = a0, a1 = a1, decA0 = d0, decA1 = d1,
			capA0 = c0, capA1 = c1, pal = pal, solids = {}, double = false })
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
			wallRunIn(Walls, "Room_" .. sfx .. r[1], "z", roomF, sg, r[2], r[3], r[4], r[5], r[6], r[7])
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
			local a0, a1 = mr(bx, XL - 2)
			local d0, d1 = mr(bx + 3, XL - 2)
			wallRunIn(Walls, "BaySideA_" .. sfx, "x", g + BAY_Z0, 1, a0, a1, d0, d1, d0, d1)
			wallRunIn(Walls, "BaySideB_" .. sfx, "x", g + BAY_Z1, -1, a0, a1, d0, d1, d0, d1)
			-- nobody walks in: a blocker across the mouth, taller than the wall
			local m0, m1 = mr(XL - 2, XL)
			mk(Guards, "BayMouth_" .. sfx, m0, g + BAY_Z0, m1, g + BAY_Z1, 0, 40, pal.wallA, { invisible = true, blocker = true })
			-- the landmark
			local cx = (s < 0) and (bx + 3 + 6) or (FLIP - (bx + 3 + 6)) -- clear of the back wall's pilasters (3 proud): X 155..167 left, 245..257 right
			local cz = g + (BAY_Z0 + BAY_Z1) / 2
			local kind = DZ.landmark[n]
			local height, core = LM[kind](LandF, cx, cz, pal, T)
			LandF:SetAttribute("Kind", kind)
			LandF:SetAttribute("Height", height)
			info_n.landmark = { kind = kind, height = height }
		end
		-- shoulder: a low planter strip between the pilasters, on the inner edge of the 4-stud band, and the props on it
		local px0, px1 = mr(XL + 2, XL + 2 + SHOULDER_W)
		for i, seg in ipairs(pilasterSegs[sfx]) do
			mk(Shoulder, ("Planter_%s%d"):format(sfx, i), px0, seg[1], px1, seg[2], 0, 1, pal.wallB)
		end
	end
	info_n.planters = pilasterSegs

	-- props: on the planter (2 x 2 footprints), shifted along it when the wanted spot is a pilaster or the bay mouth
	local shifts = 0
	for _, pr in ipairs(DZ.props[n]) do
		local sfx, u, kind = pr[1], pr[2], pr[3]
		local z = g + u
		local segs = pilasterSegs[sfx]
		local best
		for d = 0, 60 do
			for _, sgn in ipairs({ 1, -1 }) do
				local zz = z + sgn * d
				for _, seg in ipairs(segs) do
					if zz >= seg[1] + 1 and zz + 2 <= seg[2] - 1 and not best then best = zz end
				end
			end
			if best then break end
		end
		if best then
			if best ~= z then shifts += 1 end
			local x0 = (sfx == "L") and (XL + 2) or (XR - 2 - SHOULDER_W)
			x0 = x0
			local nm = ("%s_%s_%d"):format(kind, sfx, u)
			if kind == "bush" then
				mk(Props, nm .. "_Low", x0, best, x0 + 2, best + 2, 1, 2, T.foliage)
				mk(Props, nm .. "_High", x0, best, x0 + 2, best + 2, 3, 1, T.ground2)
			elseif kind == "crate" then
				mk(Props, nm .. "_Low", x0, best, x0 + 2, best + 2, 1, 2, pal.wallA)
				mk(Props, nm .. "_High", x0, best, x0 + 2, best + 2, 3, 1, pal.capB)
			else
				mk(Props, nm .. "_Low", x0, best, x0 + 2, best + 2, 1, 4, pal.wallTrim)
				mk(Props, nm .. "_High", x0, best, x0 + 2, best + 2, 5, 1, pal.capB)
			end
		else
			log(("BuildZones: zone %d prop %s %d %s has no planter spot; skipped"):format(n, sfx, u, kind))
		end
	end
	info_n.propShifts = shifts

	-- ---- mountains behind the walls: stepped, bodies wallTrim, tops capA / capB, 16+ behind the outer faces, never in line with a bay ----
	do
		local MT = { { 6, 40, 56 }, { 54, 30, 64 }, { 100, 36, 60 }, { 150, 40, 64 } } -- u0, length along Z, top Y (four along the 200-stud zone)
		for mi, m in ipairs(MT) do
			for _, s in ipairs({ -1, 1 }) do
				local sfx = (s < 0) and "L" or "R"
				local hasBay = (s < 0) == bayLeft
				if not (hasBay and m[1] < BAY_Z1 and m[1] + m[2] > BAY_Z0) then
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
	return Gt
end

-- ---------------------------------------------------------------- build
for n = 1, 6 do build(n) end
for n = 2, 6 do gate(n) end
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
	check(("zone %d shoulder: %d planter segments, %d props, %d shifted"):format(n, #R.Shoulder:GetChildren(), #R.Props:GetChildren() // 2, info[n].propShifts), #R.Shoulder:GetChildren() > 0 and #R.Props:GetChildren() > 0)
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
		local a = StudLook.audit(Zones["Z" .. n].Region, { smoothNames = { LavaCore = true } })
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
