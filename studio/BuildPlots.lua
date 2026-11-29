if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-13 the eight plots (builder, 2026-11-28), to team/pack/base-layout/base-layout.md sections 3 and 4 and team/requirements/m3-world-look.md
-- sections 3.1 and 5, with F8 (no base-defence pieces of the retired M2 mechanic). Builds Workspace.Plots and nothing else; the floor under
-- the plots is BuildHub's checker. Run BuildHub.lua first (the hub is 412 x 216, Z 18..234).
--   require(game.ServerStorage.DevSync:Clone()).run("BuildPlots.lua")
-- One template, turned to face the yard, never mirrored. Plot-local frame: x across 0..50 (x = 50 is the right side seen from the yard),
-- y deep 0..92 from the front fence line. World placement (m3-world-look.md 3.1):
--   plots 3, 4, 5, 6   back row, face +Z   X0 = 100, 154, 208, 262, front line Z 114:   world X = X0 + x,  Z = 114 - y
--   plots 2, 1         left wall, face +X   front line X 96, Z top 168 / 222:            world X = 96 - y,   Z = Ztop - x
--   plots 7, 8         right wall, face -X  front line X 316, Z low 118 / 172:           world X = 316 + y,  Z = Zlow + x
-- Names and tags are the M1/M2 ones (m1-contract.md B): Plots.PlotN (Model, attrs PlotId, OwnerUserId 0) with Spot_k / CashPad_k (SpotIndex),
-- BagPad, Bag (BagTier), Crate, Entrance, SpawnPoint, NameBoard, SpotsFullSign; tags HFB_Spot, HFB_CashPad, HFB_BagPad, HFB_Crate,
-- HFB_PlotEntrance, HFB_PlotSpawn, HFB_NameBoard, HFB_SpotsFullSign, HFB_Blocker. The plot's frame is derived by Systems/Carry.plotFrame
-- from Spot_1, Spot_2 and Spot_9, so those three sit exactly at the template's (5, 22), (45, 22), (5, 62).
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local t0 = os.clock()

local skins = RS:FindFirstChild("Skins")
local brick = skins and skins:FindFirstChild("brickbrawl")
if not (brick and brick:FindFirstChild("Tokens")) then
	error("BuildPlots: ReplicatedStorage.Skins.brickbrawl.Tokens missing; run the DevSync sync first", 0)
end
local Tokens = require(brick.Tokens)
local Names = require(brick.Names)
local C = Tokens.colors
local Dfill = brick:FindFirstChild("Dressing") and require(brick.Dressing).fill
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

local lines = {}
local function log(s) print(s); table.insert(lines, s) end
if #P.missing > 0 then
	log("BuildPlots: TOKENS MISSING in the place's synced Skins (old tokens used instead; sync, then run again): " .. table.concat(P.missing, ", "))
end
local fails = 0
local function check(label, ok, detail)
	log(("BuildPlots: %s %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
	if not ok then fails += 1 end
end
local function near(a, b, tol) return math.abs(a - b) <= (tol or 1e-3) end

local PLOTS = {
	{ id = 1, kind = "left", ztop = 222 }, { id = 2, kind = "left", ztop = 168 },
	{ id = 3, kind = "back", x0 = 100 }, { id = 4, kind = "back", x0 = 154 }, { id = 5, kind = "back", x0 = 208 }, { id = 6, kind = "back", x0 = 262 },
	{ id = 7, kind = "right", zlow = 118 }, { id = 8, kind = "right", zlow = 172 },
}

-- NormalId of the part face that looks along the world direction (dx, dz) (parts here are never rotated)
local function faceToward(dx, dz)
	if dz > 0.5 then return Enum.NormalId.Back end
	if dz < -0.5 then return Enum.NormalId.Front end
	if dx > 0.5 then return Enum.NormalId.Right end
	return Enum.NormalId.Left
end

local function textGui(part, face, w, h, pps, name, text, textSize, maxSize)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "SignGui"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud -- a world label sized in studs: it shrinks with distance like the part
	gui.PixelsPerStud = pps
	gui.LightInfluence = 0
	gui.Parent = part
	local font = Font.new("rbxasset://fonts/families/" .. Tokens.font.family .. ".json", Enum.FontWeight[Tokens.font.weight])
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.FontFace = font
	l.Text = text
	l.TextScaled = true
	l.TextColor3 = C.white
	local con = Instance.new("UITextSizeConstraint")
	con.MaxTextSize = maxSize
	con.Parent = l
	local st = Instance.new("UIStroke")
	st.Color = C.ink
	st.Thickness = math.max(2, math.floor(pps / 12))
	st.Parent = l
	l.Parent = gui
	return l
end

local function main()
local old = workspace:FindFirstChild("Plots")
if old then old:Destroy() end
if not workspace:FindFirstChild("Hub") then error("BuildPlots: run BuildHub.lua first (Workspace.Hub is missing)", 0) end
do local op = workspace.Hub:FindFirstChild("Fill") and workspace.Hub.Fill:FindFirstChild("Planters") if op then op:Destroy() end end -- the entrance planters (M5-A-1 5.8) live in the hub folder

local Plots = folder(workspace, "Plots")

-- the posts of one edge: centres along the edge between two centres c0, c1, spaced about 8 apart on whole studs
local function spread(c0, c1)
	local D = c1 - c0
	local n = math.max(1, math.floor(D / 8 + 0.5))
	local out = {}
	for i = 0, n do table.insert(out, c0 + math.floor(D * i / n + 0.5)) end
	return out
end

local frames = {} -- per plot id: origin, ex, ey for the checks
for _, def in ipairs(PLOTS) do
	local Plot = folder(Plots, "Plot" .. def.id, "Model")
	Plot:SetAttribute("PlotId", def.id)
	Plot:SetAttribute("OwnerUserId", 0)
	-- local (x, y) -> world (X, Z), and the world directions of local +x (ex) and +y (ey)
	local to, ex, ey
	if def.kind == "back" then
		to = function(x, y) return def.x0 + x, 114 - y end
		ex, ey = Vector3.new(1, 0, 0), Vector3.new(0, 0, -1)
	elseif def.kind == "left" then
		to = function(x, y) return 96 - y, def.ztop - x end
		ex, ey = Vector3.new(0, 0, -1), Vector3.new(-1, 0, 0)
	else
		to = function(x, y) return 316 + y, def.zlow + x end
		ex, ey = Vector3.new(0, 0, 1), Vector3.new(1, 0, 0)
	end
	frames[def.id] = { to = to, ex = ex, ey = ey }
	-- a local rect (x, y, w, d) -> world corners
	local function L(parent, name, x, y, w, d, y0, h, col, o)
		local ax, az = to(x, y)
		local bx, bz = to(x + w, y + d)
		return mk(parent, name, math.min(ax, bx), math.min(az, bz), math.max(ax, bx), math.max(az, bz), y0, h, col, o)
	end

	-- ---- M5-A-1 5.8: entrance planters (in the hub's Fill folder, outside the fence either side of the 12-wide driveway; inner faces 7 off the entrance centre) ----
	do
		if not (Dfill and Dfill.zones and Dfill.zones[1]) then error("BuildPlots: Dressing.fill missing in the place's synced Skins; run the DevSync sync first", 0) end
		local hubFill = workspace.Hub:FindFirstChild("Fill") or folder(workspace.Hub, "Fill")
		local pf = hubFill:FindFirstChild("Planters") or folder(hubFill, "Planters")
		local z1 = Dfill.zones[1]
		for si, x0 in ipairs({ 16, 32 }) do
			local o = { noshadow = true }
			L(pf, ("P%d_Box%d"):format(def.id, si), x0, -3, 2, 2, 0, 2, P.fenceRail, o)
			L(pf, ("P%d_Leaf%d"):format(def.id, si), x0, -3, 2, 2, 2, 1, z1.leaf, o)
			L(pf, ("P%d_Flower%d"):format(def.id, si), x0, -3, 1, 1, 3, 1, (si == 1) and z1.pop or z1.x2, o)
		end
	end

	-- ---- fence: posts 2 x 2 x 4 on the plot edge lines, two rails 1 x 1 between post faces on the outward half ----
	local Fence = folder(Plot, "Fence")
	local post, rail = P.fencePost, P.fenceRail
	local function fpost(nm, cx, cy, h) return L(Fence, nm, cx - 1, cy - 1, 2, 2, 0, h or 4, post) end
	-- rails along an edge: edge "F" front (y 0, outward -y), "B" back (y 92, outward +y), "L" left (x 0, outward -x), "R" right (x 50)
	local function rails(edge, c0, c1)
		for _, yy in ipairs({ 1, 3 }) do
			if edge == "F" then L(Fence, "Rail", c0 + 1, -1, (c1 - 1) - (c0 + 1), 1, yy, 1, rail)
			elseif edge == "B" then L(Fence, "Rail", c0 + 1, 92, (c1 - 1) - (c0 + 1), 1, yy, 1, rail)
			elseif edge == "L" then L(Fence, "Rail", -1, c0 + 1, 1, (c1 - 1) - (c0 + 1), yy, 1, rail)
			else L(Fence, "Rail", 50, c0 + 1, 1, (c1 - 1) - (c0 + 1), yy, 1, rail) end
		end
	end
	local function edge(edgeName, list, at)
		for i, c in ipairs(list) do
			if i > 1 and i < #list then
				if edgeName == "F" or edgeName == "B" then fpost("Post", c, at) else fpost("Post", at, c) end
			end
			if i < #list then rails(edgeName, c, list[i + 1]) end
		end
	end
	-- corners and the two entrance posts (the entrance posts are the name board's, 12 tall)
	for _, c in ipairs({ { 0, 0 }, { 50, 0 }, { 0, 92 }, { 50, 92 } }) do fpost("Corner", c[1], c[2]) end
	local NameBoardPostA = L(Plot, "NameBoardPostA", 17, -1, 2, 2, 0, 12, post)
	local NameBoardPostB = L(Plot, "NameBoardPostB", 31, -1, 2, 2, 0, 12, post)
	edge("F", spread(0, 18), 0) -- the segments' end posts (corner, entrance post) are placed above; interior posts here
	edge("F", spread(32, 50), 0)
	edge("B", spread(0, 50), 92)
	edge("L", spread(0, 92), 0)
	edge("R", spread(0, 92), 50)
	-- invisible blockers on the fence line (to 10), so the entrance is the only way in or out (5 segments, like the greybox)
	local function blk(nm, x, y, w, d) L(Fence, nm, x, y, w, d, 0, 30, post, { invisible = true, blocker = true }) end -- 30 tall (spec: 10): the bag (13 tall) is a staircase over a 10-tall blocker (jump test 2026-11-28)
	blk("Blocker_FrontLeft", -1, -1, 18, 2)
	blk("Blocker_FrontRight", 33, -1, 18, 2)
	blk("Blocker_Back", -1, 91, 52, 2)
	blk("Blocker_Left", -1, -1, 2, 94)
	blk("Blocker_Right", 49, -1, 2, 94)

	-- ---- entrance, driveway, spawn ----
	L(Plot, "Driveway", 19, -4, 12, 4, 0, 0.2, C.laneGrey)
	L(Plot, "Entrance", 19, 0, 12, 1, 0, 10, C.kerbWhite, { invisible = true, nocollide = true, tag = "HFB_PlotEntrance" })
	local sp = L(Plot, "SpawnPoint", 29, 10, 4, 4, 0, 0.2, C.cashGreen, { tag = "HFB_PlotSpawn" })
	sp.CFrame = CFrame.lookAt(sp.Position, sp.Position + ex) -- facing the bag (local +x)

	-- ---- bag: pad 8 x 8 x 1 (red border, white inside), plinth, frame and body, the bag sign ----
	L(Plot, "BagPad", 35, 3, 8, 8, 0, 1, C.bagRed, { tag = "HFB_BagPad" })
	L(Plot, "BagPadInner", 36, 4, 6, 6, 1, 0.2, C.kerbWhite)
	local Bag = folder(Plot, "Bag", "Model")
	Bag:SetAttribute("BagTier", 1)
	L(Bag, "Plinth", 43, 4, 6, 6, 0, 1, C.padStone)
	-- the gallows (look review F6, 2026-11-28): post and beam, plate blue; the ink chain is in each bag model (BuildBags). Bag axis = plot (46, 7).
	-- Review: post at bag-local x 4..6 (away from the pad); that is plot x 50..52 = on the right fence line, so the post goes 4..6 toward the plot's back (+y) instead.
	local Fr = folder(Bag, "Frame", "Model")
	L(Fr, "Post", 45, 11, 2, 2, 1, 14, C.plateBlue) -- Y 1..15
	L(Fr, "Beam", 45, 6, 2, 7, 15, 2, C.plateBlue) -- y 6..13 (bag axis -1 .. +6), Y 15..17
	-- M5-A-1 5.8: the post had nothing under it. A stone foot, a stepped brace into the beam and a white cap: the same gallows as the Big Bag
	L(Fr, "Foot", 44, 10, 4, 4, 0, 1, C.padStone)
	L(Fr, "Brace", 45, 9, 2, 2, 13, 2, C.plateBlue)
	L(Fr, "PostCap", 45, 11, 2, 2, 17, 1, C.kerbWhite)
	L(Bag, "Body", 44, 5, 4, 4, 4, 8, C.bagRed)
	L(Plot, "BagSignPost", 44, 14, 1, 1, 0, 2, post)
	local bs = L(Plot, "BagSign", 44, 12, 1, 5, 2, 4, C.plateBlue, { stud = { smooth = true } })
	do
		local f = faceToward(-ex.X, -ex.Z) -- faces the aisle and the spawn (local -x)
		textGui(bs, f, 5, 4, 50, "BagText", Names.ui.tiles.bag, 100, 120)
	end

	-- ---- delivery crate, spots-full sign ----
	L(Plot, "Crate", 2, 3, 6, 6, 0, 6, C.shopGold, { tag = "HFB_Crate" })
	L(Plot, "SpotsFullPost", 4, 11, 1, 1, 0, 1, post)
	L(Plot, "SpotsFullSign", 2, 11, 6, 1, 1, 3, C.alarmOrange, { tag = "HFB_SpotsFullSign" })

	-- ---- name board: 16 x 4 x 1 in front of the entrance posts, Y 8..12, smooth blue, the owner's name written at runtime ----
	local nb = L(Plot, "NameBoard", 17, -2, 16, 1, 8, 4, C.plateBlue, { tag = "HFB_NameBoard", stud = { smooth = true } })
	nb:SetAttribute("PlotId", def.id)
	do
		local f = faceToward(-ey.X, -ey.Z) -- faces the yard (local -y)
		textGui(nb, f, 16, 4, 50, "OwnerName", "", 120, 150)
	end

	-- ---- spots 1..17 and cash pads (spots 11..15 are the rebirth ghosts, 16 and 17 the Extra Spots pass: the client draws them by Unlocked) ----
	for k = 1, 17 do
		local x, y, cx, cy, cw, cd
		if k <= 12 then
			local left = (k % 2 == 1)
			y = 18 + 10 * math.floor((k - 1) / 2)
			x = left and 1 or 41
			cx, cy, cw, cd = left and 10 or 37, y, 3, 8
		else
			y = 82
			x = ({ 21, 11, 31, 1, 41 })[k - 12]
			cx, cy, cw, cd = x, 78, 8, 3 -- back row: in front of the spot (the collect band y 77..82)
		end
		L(Plot, "Spot_" .. k, x, y, 8, 8, 0, 1, C.padStone, { tag = "HFB_Spot", attrs = { SpotIndex = k } })
		L(Plot, "CashPad_" .. k, cx, cy, cw, cd, 0, 1, C.cashGreen, { tag = "HFB_CashPad", attrs = { SpotIndex = k } })
	end
end

-- ============ checks ============
local Hub = workspace.Hub
-- the systems' own lookups, replicated line for line (Systems/Plots.all, Base.spotPart, Carry.plotFrame / plotLocal / insidePlot)
local function sysPlots()
	local out = {}
	for _, m in ipairs(workspace.Plots:GetChildren()) do
		if m:IsA("Model") and typeof(m:GetAttribute("PlotId")) == "number" then table.insert(out, m) end
	end
	return out
end
local found = sysPlots()
check("8 plots found by Plots.all(): Model with a numeric PlotId, ids 1..8, OwnerUserId 0", #found == 8, #found .. " found")
do
	local ids, okOwner = {}, true
	for _, m in ipairs(found) do ids[m:GetAttribute("PlotId")] = true; if m:GetAttribute("OwnerUserId") ~= 0 then okOwner = false end end
	local all = true
	for i = 1, 8 do if not ids[i] then all = false end end
	check("plot ids 1..8 all present, none owned", all and okOwner)
end
local function frameOf(plot)
	local s1, s2, s9 = plot:FindFirstChild("Spot_1"), plot:FindFirstChild("Spot_2"), plot:FindFirstChild("Spot_9")
	if not (s1 and s2 and s9) then return nil end
	local function fl(v) return Vector3.new(v.X, 0, v.Z) end
	local exv = fl(s2.Position - s1.Position) / 40
	local eyv = fl(s9.Position - s1.Position) / 40
	return { o = fl(s1.Position) - exv * 5 - eyv * 22, ex = exv.Unit, ey = eyv.Unit }
end
local function localOf(f, pos)
	local d = Vector3.new(pos.X, 0, pos.Z) - f.o
	return d:Dot(f.ex), d:Dot(f.ey)
end
local totalSpots, totalPads, totalBlockers = 0, 0, 0
for _, plot in ipairs(found) do
	local id = plot:GetAttribute("PlotId")
	local f = frameOf(plot)
	local ok = f ~= nil
	local detail = {}
	if ok then
		local bx, by = localOf(f, plot.BagPad.Position)
		local sx, sy = localOf(f, plot.SpawnPoint.Position)
		local ex_, ey_ = localOf(f, plot.Entrance.Position)
		local cx, cy = localOf(f, plot.Crate.Position)
		local ok1 = near(bx, 39, 0.01) and near(by, 7, 0.01) and near(sx, 31, 0.01) and near(sy, 12, 0.01) and near(ex_, 25, 0.01) and near(ey_, 0.5, 0.01) and near(cx, 5, 0.01) and near(cy, 6, 0.01)
		-- the world origin of local (0, 0) matches the placement table
		local fr = frames[id]
		local wx, wz = fr.to(0, 0)
		local ok2 = near(f.o.X, wx, 0.01) and near(f.o.Z, wz, 0.01) and (f.ex - fr.ex).Magnitude < 1e-3 and (f.ey - fr.ey).Magnitude < 1e-3
		-- the spawn faces the bag: its look vector is local +x
		local ok3 = (plot.SpawnPoint.CFrame.LookVector - f.ex).Magnitude < 1e-3
		-- bag pad centre is in the plot; every spot inside 50 x 92
		local ok4 = true
		for k = 1, 17 do
			local s, p = plot:FindFirstChild("Spot_" .. k), plot:FindFirstChild("CashPad_" .. k)
			if not (s and s:IsA("BasePart") and s:GetAttribute("SpotIndex") == k and p and p:GetAttribute("SpotIndex") == k) then ok4 = false else
				local lx, ly = localOf(f, s.Position)
				if not (lx > 0 and lx < 50 and ly > 0 and ly < 92) then ok4 = false end
				totalSpots += 1; totalPads += 1
			end
		end
		ok = ok1 and ok2 and ok3 and ok4
		detail = { ("frame %s bag(%.1f,%.1f) spawn(%.1f,%.1f) entrance(%.1f,%.1f) %s %s %s"):format(tostring(ok1), bx, by, sx, sy, ex_, ey_, tostring(ok2), tostring(ok3), tostring(ok4)) }
	end
	check(("Plot%d: Carry.plotFrame from Spot_1/2/9 matches the template (bag pad, spawn, entrance, crate; spawn faces the bag; 17 spots + 17 cash pads with SpotIndex inside 50 x 92)"):format(id), ok, detail[1])
	local names = { "BagPad", "Bag", "Entrance", "SpawnPoint", "Crate", "SpotsFullSign", "NameBoard", "Fence", "Driveway", "BagSign" }
	local missing = {}
	for _, n in ipairs(names) do if not plot:FindFirstChild(n) then table.insert(missing, n) end end
	check(("Plot%d pieces present, BagTier 1, none of the retired base-defence parts"):format(id),
		#missing == 0 and plot.Bag:GetAttribute("BagTier") == 1 and plot:FindFirstChild("LockPad") == nil and plot:FindFirstChild("LockBoard") == nil and plot:FindFirstChild("Shield") == nil, -- asserts the retired parts are gone
		table.concat(missing, ","))
	for _, d in ipairs(plot:GetDescendants()) do if CollectionService:HasTag(d, "HFB_Blocker") then totalBlockers += 1 end end
end
local function tagged(tag) return #CollectionService:GetTagged(tag) end
check("tags: HFB_Spot x136, HFB_CashPad x136, HFB_BagPad x8, HFB_PlotEntrance x8, HFB_PlotSpawn x8, HFB_Crate x8, HFB_NameBoard x8, HFB_SpotsFullSign x8",
	tagged("HFB_Spot") == 136 and tagged("HFB_CashPad") == 136 and tagged("HFB_BagPad") == 8 and tagged("HFB_PlotEntrance") == 8 and tagged("HFB_PlotSpawn") == 8
	and tagged("HFB_Crate") == 8 and tagged("HFB_NameBoard") == 8 and tagged("HFB_SpotsFullSign") == 8,
	("spots %d pads %d bagpads %d"):format(tagged("HFB_Spot"), tagged("HFB_CashPad"), tagged("HFB_BagPad")))
check("no retired base-defence tags anywhere", tagged("HFB_LockPad") == 0 and tagged("HFB_LockBoard") == 0) -- asserts the retired tags are gone
-- M5 G2: count only the hub's and the plots' blockers (the M5 zone rebuild tags its own under Workspace.Zones)
local function taggedIn(tag, ...)
	local n = 0
	for _, b in ipairs(CollectionService:GetTagged(tag)) do
		for _, root in ipairs({ ... }) do
			if root and b:IsDescendantOf(root) then n += 1 break end
		end
	end
	return n
end
local hubPlotBlockers = taggedIn("HFB_Blocker", workspace:FindFirstChild("Hub"), workspace:FindFirstChild("Plots"))
check("blockers: 40 fence blockers + 16 hub blockers tagged HFB_Blocker (hub and plots)", hubPlotBlockers == 56 and totalBlockers == 40, ("%d tagged in hub + plots (%d in all), %d in plots"):format(hubPlotBlockers, tagged("HFB_Blocker"), totalBlockers))
-- bag pad positions of the spec (plot 1: X 85..93, Z 179..187); each plot's bag pad one template turn from the others
do
	local bp = workspace.Plots.Plot1.BagPad
	check("plot 1 bag pad X 85..93, Z 179..187 (spec 3.1)", near(bp.Position.X, 89) and near(bp.Position.Z, 183) and near(bp.Size.X, 8) and near(bp.Size.Z, 8))
	local e = workspace.Plots.Plot3.Entrance
	check("plot 3 entrance centre X 125, plot 4 X 179, plot 5 X 233, plot 6 X 287 (on Z 114); plots 2 / 1 on X 96 at Z 143 / 197; 7 / 8 on X 316 at Z 143 / 197",
		near(e.Position.X, 125) and near(workspace.Plots.Plot4.Entrance.Position.X, 179) and near(workspace.Plots.Plot5.Entrance.Position.X, 233) and near(workspace.Plots.Plot6.Entrance.Position.X, 287)
		and near(workspace.Plots.Plot2.Entrance.Position.Z, 143) and near(workspace.Plots.Plot1.Entrance.Position.Z, 197)
		and near(workspace.Plots.Plot7.Entrance.Position.Z, 143) and near(workspace.Plots.Plot8.Entrance.Position.Z, 197))
end
-- fence boxes: inside the hub, not overlapping each other, the track, the terraces or the stacks
do
	local boxes, ok = {}, true
	for _, plot in ipairs(found) do
		local x0, z0, x1, z1 = 1e9, 1e9, -1e9, -1e9
		for _, d in ipairs(plot.Fence:GetChildren()) do
			x0 = math.min(x0, d.Position.X - d.Size.X / 2); x1 = math.max(x1, d.Position.X + d.Size.X / 2)
			z0 = math.min(z0, d.Position.Z - d.Size.Z / 2); z1 = math.max(z1, d.Position.Z + d.Size.Z / 2)
		end
		table.insert(boxes, { id = plot:GetAttribute("PlotId"), x0 = x0, x1 = x1, z0 = z0, z1 = z1 })
		if not (x0 >= 3 and x1 <= 409 and z0 >= 21 and z1 <= 223) then ok = false end
	end
	for i = 1, #boxes do
		for j = i + 1, #boxes do
			local a, b = boxes[i], boxes[j]
			if a.x0 < b.x1 and b.x0 < a.x1 and a.z0 < b.z1 and b.z0 < a.z1 then ok = false end
		end
	end
	local hub = workspace.Hub
	for _, bx in ipairs(boxes) do
		local trk = hub.Track
		if bx.x0 < trk.Position.X + trk.Size.X / 2 + 1 and bx.x1 > trk.Position.X - trk.Size.X / 2 - 1 and bx.z1 > 118 then ok = false end
	end
	check("the 8 fence boxes lie inside the hub (X 3..409, Z 21..223), clear of each other and of the track and its kerbs", ok)
end
do
	local a = StudLook.audit(Plots, { smoothNames = { NameBoard = true, BagSign = true } })
	check(("stud look audit on Plots (%d parts, %d studded, %d smooth, %d bad)"):format(a.parts, a.studded, a.smooth, #a.bad), #a.bad == 0)
	for i = 1, math.min(#a.bad, 5) do log("  bad: " .. a.bad[i]:GetFullName()) end
end
local zf, nboxes, nskip = WK.zfight(0.1)
for i, pr in ipairs(zf) do
	if i <= 40 then log(("BuildPlots: ZFIGHT %s  <->  %s  (%s)"):format(pr[1]:GetFullName(), pr[2]:GetFullName(), pr[3])) end
end
check(("ZFIGHT (%d visible boxes in Workspace, %d rotated skipped): %d pairs within 0.1 studs, same plane, same facing"):format(nboxes, nskip, #zf), #zf == 0)
check("no Baseplate", workspace:FindFirstChild("Baseplate") == nil)

local nPlot, nHub = 0, 0
for _, d in ipairs(Plots:GetDescendants()) do if d:IsA("BasePart") then nPlot += 1 end end
for _, d in ipairs(Hub:GetDescendants()) do if d:IsA("BasePart") then nHub += 1 end end
log(("BuildPlots: part counts: plots %d (%d per plot), hub %d, hub + plots %d (spec budgets: hub <= 3000 incl. plots, world <= 6000; m3-performance)"):format(nPlot, nPlot // 8, nHub, nHub + nPlot))
log(("BuildPlots: %s, %d failed, built in %.2f s"):format(fails == 0 and "PASS" or "FAIL", fails, os.clock() - t0))
workspace:SetAttribute("HFB_BuildPlotsLog", table.concat(lines, "\n"))
end

local ok, err = xpcall(main, debug.traceback)
if not ok then
	workspace:SetAttribute("HFB_BuildPlotsLog", "ERROR " .. tostring(err))
	print("BuildPlots: ERROR " .. tostring(err))
	error("BuildPlots failed: " .. tostring(err), 0)
end
