if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6-BX BASE EXAMPLES (builder, 2026-11-30). The manager, about "a second base floor or extra spots": "I think I would like to see this built out before
-- implemented. so maybe you can build an example of what one would look like two stories tall, and another example with extra spots. and put some bosses on
-- them so it looks full. build it off to the side so I can see what it looks like and give feedback".
-- LOOK-ONLY and STUDIO-ONLY. Nothing here is a game system: no tag, no attribute any system or controller reads, no script but the guard. Builds
-- Workspace.BaseExamples (one Persistent Model) off the hub's front-left corner, beside zone 1 and away from the lane and the hills:
--   ExampleA "Two floors": a copy of the real plot (Plots.Plot3, cloned and stripped) with an upper deck over its back half (y 45..93) on brick pillars, deck top
--                Y 11, a 6-wide stair of 1-stud steps up the middle of the aisle, a fence-style railing round the deck, 11 more spots on the deck (28 in all)
--   ExampleB "More spots": a copy of the real plot made 34 studs deeper; behind today's back row two terraced rows of 5 spots step up (levels Y 3 and Y 6,
--                every riser 1 stud, the whole width), 10 more spots (27 in all)
-- Both filled with clones of the real creature models (scaled as Controllers/Base does: never over Config.Carry.MAX_HEIGHT), cash pile meshes on several pads,
-- an R15 dummy at each entrance, a studded sign in front of each. A hold-prompt GoPad in the hub's front-left corner and a ReturnPad beside the examples
-- (Script HFB_BaseExamplesGuard from studio/review/ExamplesGuard.lua: deletes BaseExamples and itself on a live server).
--   require(game.ServerStorage.DevSync:Clone()).run("BuildBaseExamples.lua")
-- Re-runnable (removes and rebuilds). Remove before publishing: RemoveBaseExamples.lua.
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local t0 = os.clock()

local brick = RS:FindFirstChild("Skins") and RS.Skins:FindFirstChild("brickbrawl")
if not (brick and brick:FindFirstChild("Tokens")) then error("BuildBaseExamples: Skins.brickbrawl missing; run the DevSync sync first", 0) end
local Tokens = require(brick.Tokens)
local C = Tokens.colors
local CashRow = require(brick.Models).cashPile
local MAX_H = require(RS.Shared.Config).Carry.MAX_HEIGHT -- placed bosses are drawn no taller than this (Controllers/Base -> BossVisuals.make)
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
local mk = K.mk
local Z1 = P.zone[1]

local fails = 0
local lines = {}
local function log(s) print(s); table.insert(lines, s) end
local function check(label, ok, detail)
	log(("BuildBaseExamples: %s %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
	if not ok then fails += 1 end
end

-- ------------------------------------------------------------------ where (world)
-- Front-left of the hub, outside its walls: the hub is X -6..418, Z 12..240 (ragged edge included); the lane and zones are X 78..334 from Z 236; the left
-- band 2 hills end at about Z 225 (X -165..-75). The examples' floor: X -170..-20, Z 254..430 (zone 1's lighting band, Z 236..436: the meadow look).
local FLOOR = { x0 = -170, x1 = -20, z0 = 254, z1 = 430 }
local OZ = 390 -- both entrances (local y 0) on Z 390, facing +Z
local AX, BX = -150, -90 -- local x 0 of each example
local ARRIVE = Vector3.new(-95, 0, 418)

local TAGS_BEFORE = {}
for _, t in ipairs({ "HFB_Spot", "HFB_CashPad", "HFB_BagPad", "HFB_Crate", "HFB_PlotEntrance", "HFB_PlotSpawn", "HFB_NameBoard", "HFB_SpotsFullSign", "HFB_Boss", "HFB_AmbSway", "HFB_AmbPath", "HFB_AmbLight" }) do
	TAGS_BEFORE[t] = #CollectionService:GetTagged(t)
end

local old = workspace:FindFirstChild("BaseExamples")
if old then old:Destroy() end
local oldG = SSS:FindFirstChild("HFB_BaseExamplesGuard")
if oldG then oldG:Destroy() end

local root = Instance.new("Model")
root.Name = "BaseExamples"
root.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- the whole showpiece reaches the client at join (TEAM CALL M2-34-1's rule for the review line)
local bossF = Instance.new("Folder") bossF.Name = "Bosses" bossF.Parent = root
local cashF = Instance.new("Folder") cashF.Name = "CashPiles" cashF.Parent = root

-- strips every tag, every attribute and every script from a tree (so no system or controller picks anything up)
local function strip(inst)
	local list = inst:GetDescendants()
	table.insert(list, inst)
	for _, d in ipairs(list) do
		if d:IsA("LuaSourceContainer") then d:Destroy() else
			for _, t in ipairs(CollectionService:GetTags(d)) do CollectionService:RemoveTag(d, t) end
			for k in pairs(d:GetAttributes()) do d:SetAttribute(k, nil) end
		end
	end
end

local function textGui(part, face, pps, text, maxSize, bg)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "SignGui"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud -- sized in studs: shrinks with distance like the part
	gui.PixelsPerStud = pps
	gui.LightInfluence = 0
	gui.Parent = part
	local l = Instance.new("TextLabel")
	l.Name = "Text"
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(0.94, 0.86)
	l.Position = UDim2.fromScale(0.03, 0.07)
	l.FontFace = Font.new("rbxasset://fonts/families/" .. Tokens.font.family .. ".json", Enum.FontWeight[Tokens.font.weight])
	l.Text = text
	l.TextScaled = true
	l.TextColor3 = C.white
	local con = Instance.new("UITextSizeConstraint") con.MaxTextSize = maxSize con.Parent = l
	local st = Instance.new("UIStroke") st.Color = C.ink st.Thickness = math.max(2, math.floor(pps / 12)) st.Parent = l
	l.Parent = gui
	return l
end

-- a local rect of one example (x across 0..50, y deep from the entrance) -> world box; the example faces +Z like the back-row plots
local function maker(OX)
	return function(parent, name, x, y, w, d, y0, h, col, o)
		return mk(parent, name, OX + x, OZ - y - d, OX + x + w, OZ - y, y0, h, col, o)
	end
end

-- the real plot, cloned: Plot3 is a back-row plot (X0 100, front line Z 114, facing +Z). Its planters live in the hub's fill; they come too.
local function clonePlot(name, OX)
	local src = workspace.Plots:FindFirstChild("Plot3")
	if not src then error("BuildBaseExamples: Workspace.Plots.Plot3 missing (run BuildPlots first)", 0) end
	local m = src:Clone()
	m.Name = name
	m.ModelStreamingMode = Enum.ModelStreamingMode.Default
	local off = Vector3.new(OX - 100, 0, OZ - 114)
	m:PivotTo(m:GetPivot() + off)
	local pf = workspace.Hub:FindFirstChild("Fill") and workspace.Hub.Fill:FindFirstChild("Planters")
	if pf then
		for _, c in ipairs(pf:GetChildren()) do
			if c.Name:match("^P3_") and c:IsA("BasePart") then
				local p = c:Clone()
				p.Name = c.Name:gsub("^P3_", "Planter")
				p.CFrame = p.CFrame + off
				p.Parent = m
			end
		end
	end
	strip(m)
	m.Parent = root
	return m
end
local function localY(pos) return OZ - pos.Z end

-- a fence run in the plot's own recipe: posts 2 x 2 x 4 centred on the line, two 1 x 1 rails through them (no shared face planes)
local function postAt(L, parent, x, y, base) return L(parent, "Post", x - 1, y - 1, 2, 2, base, 4, P.fencePost) end

local spots = {} -- per example: { spot, pad, rank, level, under }

-- ================================================================== EXAMPLE A: two floors
local A = clonePlot("ExampleA", AX)
local LA = maker(AX)
local DECK = { y0 = 45, y1 = 93, bottom = 10, top = 11 }
do
	local Up = Instance.new("Folder") Up.Name = "UpperFloor" Up.Parent = A
	-- deck slab: overhangs the fence line by 1 each side (x -1..51) so the deck railing stands on the plot's own fence line
	LA(Up, "Deck", -1, DECK.y0, 52, DECK.y1 - DECK.y0, DECK.bottom, 1, Z1.floorA)
	-- the front beam (inset 1 under the deck lip) and the brick pillars, in the gaps between spot rows and clear of every spot, pad and the aisle's walk lines
	LA(Up, "Beam", -1, 46, 52, 2, 8, 2, Z1.wallTrim)
	for _, px in ipairs({ 1, 47 }) do LA(Up, "Pillar", px, 46, 2, 2, 0, 8, Z1.wallA) end
	for _, py in ipairs({ 66, 76 }) do for _, px in ipairs({ 1, 47 }) do LA(Up, "Pillar", px, py, 2, 2, 0, 10, Z1.wallA) end end
	LA(Up, "Pillar", 24, 66, 2, 2, 0, 10, Z1.wallA)
	-- the stair: up the middle of the aisle toward the back, 11 steps of 1 stud, treads 2, 6 wide (x 22..28), arriving at the deck's front edge (y 45);
	-- a stepped brick cheek each side, 2 above each tread (low enough to see over)
	local St = Instance.new("Folder") St.Name = "Stair" St.Parent = Up
	for i = 1, 11 do
		local y = 23 + 2 * (i - 1)
		LA(St, ("Step_%02d"):format(i), 22, y, 6, 2, 0, i, C.padStone)
		LA(St, ("CheekL_%02d"):format(i), 21, y, 1, 2, 0, i + 2, Z1.wallTrim)
		LA(St, ("CheekR_%02d"):format(i), 28, y, 1, 2, 0, i + 2, Z1.wallTrim)
	end
	-- the deck railing: the plot fence's own recipe (2 x 2 x 4 posts, 1 x 1 rails at +1 and +2.5) on the deck top, open over the stair (x 21..29)
	local R = Instance.new("Folder") R.Name = "Railing" R.Parent = Up
	local base = DECK.top
	for _, x in ipairs({ 0, 10, 20, 30, 40, 50 }) do postAt(LA, R, x, 46, base) end
	for _, y in ipairs({ 54, 61, 69, 77, 84, 92 }) do postAt(LA, R, 0, y, base); postAt(LA, R, 50, y, base) end
	for _, x in ipairs({ 8, 17, 25, 33, 42 }) do postAt(LA, R, x, 92, base) end
	for _, yy in ipairs({ base + 1, base + 2.5 }) do
		LA(R, "Rail", 1, 45.5, 18, 1, yy, 1, P.fenceRail)
		LA(R, "Rail", 31, 45.5, 18, 1, yy, 1, P.fenceRail)
		LA(R, "Rail", -0.5, 47, 1, 44, yy, 1, P.fenceRail)
		LA(R, "Rail", 49.5, 47, 1, 44, yy, 1, P.fenceRail)
		LA(R, "Rail", 1, 91.5, 48, 1, yy, 1, P.fenceRail)
	end
	-- 11 spots on the deck, the plot's own pattern: two columns of 3 (y 48, 58, 68) with the cash pad on the aisle side, a back row of 5 (y 82) with the pad in front
	local n = 0
	local function deckSpot(x, y, cx, cy, cw, cd)
		n += 1
		local s = LA(Up, "DeckSpot_" .. n, x, y, 8, 8, base, 1, C.padStone)
		local p = LA(Up, "DeckCashPad_" .. n, cx, cy, cw, cd, base, 1, C.cashGreen)
		table.insert(spots, { ex = "A", spot = s, pad = p, rank = 1000 + y, level = "deck" })
	end
	for _, y in ipairs({ 48, 58, 68 }) do
		deckSpot(1, y, 10, y, 3, 8)
		deckSpot(41, y, 37, y, 3, 8)
	end
	for _, x in ipairs({ 21, 11, 31, 1, 41 }) do deckSpot(x, 82, x, 78, 8, 3) end
end
for k = 1, 17 do
	local s, p = A:FindFirstChild("Spot_" .. k), A:FindFirstChild("CashPad_" .. k)
	table.insert(spots, { ex = "A", spot = s, pad = p, rank = localY(s.Position), level = "ground", under = localY(s.Position) > DECK.y0 })
end
A.NameBoard.SignGui.OwnerName.Text = "TWO FLOORS"

-- ================================================================== EXAMPLE B: more spots (terraced rows at the back)
local B = clonePlot("ExampleB", BX)
local LB = maker(BX)
-- (local y, height) of every terrace block, the whole width x -1..51; risers of 1 stud, treads of 2 between the levels
local TER = {
	{ "Step_1", 90, 92, 1, C.padStone }, { "Step_2", 92, 94, 2, C.padStone }, { "Level_3", 94, 108, 3, Z1.floorA },
	{ "Step_4", 108, 110, 4, C.padStone }, { "Step_5", 110, 112, 5, C.padStone }, { "Level_6", 112, 127, 6, Z1.floorA },
}
do
	-- the cloned fence: keep the front line (posts, corners, the two front rails); the sides and the back are rebuilt for the deeper plot
	for _, d in ipairs(B.Fence:GetChildren()) do
		if math.abs(localY(d.Position)) > 0.6 then d:Destroy() end
	end
	local F = B.Fence
	for _, y in ipairs({ 8, 16, 24, 32, 40, 48, 56, 64, 72, 80, 88 }) do postAt(LB, F, 0, y, 0); postAt(LB, F, 50, y, 0) end
	for _, yy in ipairs({ 1, 2.5 }) do
		LB(F, "Rail", -0.5, 1, 1, 86, yy, 1, P.fenceRail)
		LB(F, "Rail", 49.5, 1, 1, 86, yy, 1, P.fenceRail)
	end
	local T = Instance.new("Folder") T.Name = "Terraces" T.Parent = B
	for _, t in ipairs(TER) do LB(T, t[1], -1, t[2], 52, t[3] - t[2], 0, t[4], t[5]) end
	-- fences on the two levels (the plot's recipe on the level's top)
	for _, x in ipairs({ 0, 50 }) do
		postAt(LB, T, x, 95, 3); postAt(LB, T, x, 101, 3); postAt(LB, T, x, 107, 3)
		postAt(LB, T, x, 113, 6); postAt(LB, T, x, 120, 6); postAt(LB, T, x, 126, 6)
		for _, yy in ipairs({ 1, 2.5 }) do
			LB(T, "Rail", x - 0.5, 96, 1, 10, 3 + yy, 1, P.fenceRail)
			LB(T, "Rail", x - 0.5, 114, 1, 11, 6 + yy, 1, P.fenceRail)
		end
	end
	for _, x in ipairs({ 8, 17, 25, 33, 42 }) do postAt(LB, T, x, 126, 6) end
	for _, yy in ipairs({ 1, 2.5 }) do LB(T, "Rail", 1, 125.5, 48, 1, 6 + yy, 1, P.fenceRail) end
	-- the two new rows: 5 spots each, the back row's pattern (cash pad in front, 1 stud gap)
	local n = 0
	for _, row in ipairs({ { cash = 95, spot = 99, lvl = 3 }, { cash = 113, spot = 117, lvl = 6 } }) do
		for _, x in ipairs({ 21, 11, 31, 1, 41 }) do
			n += 1
			local s = LB(T, "RowSpot_" .. n, x, row.spot, 8, 8, row.lvl, 1, C.padStone)
			local p = LB(T, "RowCashPad_" .. n, x, row.cash, 8, 3, row.lvl, 1, C.cashGreen)
			table.insert(spots, { ex = "B", spot = s, pad = p, rank = 1000 * row.lvl + row.spot, level = "terrace" .. row.lvl })
		end
	end
end
for k = 1, 17 do
	local s, p = B:FindFirstChild("Spot_" .. k), B:FindFirstChild("CashPad_" .. k)
	table.insert(spots, { ex = "B", spot = s, pad = p, rank = localY(s.Position), level = "ground" })
end
B.NameBoard.SignGui.OwnerName.Text = "MORE SPOTS"

-- ================================================================== floor, signs, dummies
mk(root, "Floor", FLOOR.x0, FLOOR.z0, FLOOR.x1, FLOOR.z1, -1, 1, Z1.floorA)
local counts = { A = 0, B = 0 }
for _, s in ipairs(spots) do counts[s.ex] += 1 end
for _, e in ipairs({ { A, LA, "A  TWO FLOORS", counts.A }, { B, LB, "B  MORE SPOTS", counts.B } }) do
	local m, L, title, n = e[1], e[2], e[3], e[4]
	L(m, "ExampleSignPost", 3, -10, 1, 1, 0, 2, P.fencePost)
	L(m, "ExampleSignPost", 12, -10, 1, 1, 0, 2, P.fencePost)
	local board = L(m, "ExampleSign", 1, -10, 14, 1, 2, 4, C.plateBlue)
	textGui(board, Enum.NormalId.Back, 40, ("%s\n%d SPOTS (TODAY 17)"):format(title, n), 90)
	-- an R15 dummy in front of the driveway, facing out, for scale
	local rig = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	rig.Name = "Dummy_R15"
	strip(rig)
	local hum = rig:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	for _, d in ipairs(rig:GetDescendants()) do if d:IsA("BasePart") then d.Anchored = true end end
	local wx = (m == A and AX or BX) + 25
	local at = Vector3.new(wx, 0, OZ + 7)
	rig:PivotTo(CFrame.lookAt(at + Vector3.new(0, 3, 0), at + Vector3.new(0, 3, 1)))
	local cf, sz = rig:GetBoundingBox()
	rig:PivotTo(rig:GetPivot() + Vector3.new(0, 0 - (cf.Y - sz.Y / 2), 0))
	rig.Parent = m
end

-- ================================================================== bosses
local sources = {}
for _, d in ipairs(workspace:GetDescendants()) do
	if d:IsA("Model") and d.Name:match("^Boss_") and d:GetAttribute("CreatureId") and not d:IsDescendantOf(root) and not d:IsDescendantOf(workspace:FindFirstChild("ReviewLine") or root) then
		table.insert(sources, { m = d, id = d:GetAttribute("CreatureId"), H = d:GetAttribute("H") or select(2, d:GetBoundingBox()).Y })
	end
end
table.sort(sources, function(a, b) if a.H ~= b.H then return a.H < b.H end return a.id < b.id end)
check(("creature models found to copy (Boss_<id> with CreatureId outside BaseExamples): %d"):format(#sources), #sources >= 30)

local function standOn(spot, pad) -- Controllers/Base standOn: feet on the spot's top centre, facing the cash pad
	local feet = spot.Position + Vector3.new(0, spot.Size.Y / 2, 0)
	local d = pad.Position - spot.Position
	d = Vector3.new(d.X, 0, d.Z)
	return CFrame.lookAt(feet, feet + (d.Magnitude > 0.1 and d.Unit or Vector3.new(0, 0, -1)))
end
-- a model's world-axis box: centre and full size (GetBoundingBox is in the model's own turned frame)
local function worldBox(m)
	local cf, sz = m:GetBoundingBox()
	local function ext(axis) return math.abs(cf.RightVector[axis]) * sz.X + math.abs(cf.UpVector[axis]) * sz.Y + math.abs(cf.LookVector[axis]) * sz.Z end
	return cf.Position, Vector3.new(ext("X"), ext("Y"), ext("Z"))
end
local placed, shrunk = {}, {}
local cashTpl = {}
do
	local ks = ServerStorage:FindFirstChild("KitScratch")
	for _, sz in ipairs({ "S", "M", "B" }) do
		local t = ks and ks:FindFirstChild("CashPile_" .. sz, true)
		if t and t:IsA("Model") then t = t:FindFirstChildWhichIsA("MeshPart", true) end
		if t and t:IsA("MeshPart") then cashTpl[sz] = t end
	end
end
check("cash pile templates S / M / B in ServerStorage.KitScratch (the kit_e import)", cashTpl.S and cashTpl.M and cashTpl.B ~= nil)
local nPiles = 0
for _, ex in ipairs({ "A", "B" }) do
	local list = {}
	for _, s in ipairs(spots) do if s.ex == ex then table.insert(list, s) end end
	table.sort(list, function(a, b) return a.rank < b.rank end)
	-- leave about one spot in six empty (it should look full, not packed); the rest get bosses, small at the front, big at the back and up top
	local fill = {}
	for i, s in ipairs(list) do if i % 6 ~= 3 then table.insert(fill, s) end end
	for i, s in ipairs(fill) do
		local src = sources[math.clamp(math.floor((i - 0.5) * #sources / #fill) + 1, 1, #sources)]
		local m = src.m:Clone()
		strip(m)
		m.Name = "Show_" .. src.id
		m.ModelStreamingMode = Enum.ModelStreamingMode.Default
		if src.H > MAX_H then m:ScaleTo(m:GetScale() * MAX_H / src.H) end
		m:PivotTo(standOn(s.spot, s.pad))
		local _, sz = m:GetBoundingBox()
		local foot = math.max(sz.X, sz.Z)
		if foot > 8.5 then -- wider than its spot after the game's own scale: shrink to fit (listed)
			m:ScaleTo(m:GetScale() * 8.5 / foot)
			table.insert(shrunk, ("%s on %s %.1f->8.5"):format(src.id, s.spot.Name, foot))
		end
		local cf, sz2 = worldBox(m)
		local top = s.spot.Position.Y + s.spot.Size.Y / 2
		m:PivotTo(m:GetPivot() + Vector3.new(0, top - (cf.Y - sz2.Y / 2), 0)) -- the lowest point on the spot's top
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then d.Anchored = true; d.CanCollide = false; d.CanQuery = false; d.CanTouch = false end
		end
		m.Parent = bossF
		table.insert(placed, { m = m, s = s, id = src.id })
		-- a cash pile on about half the pads (S, M, B in turn), as Controllers/Base draws it
		if i % 2 == 1 and cashTpl.S then
			local size = ({ "S", "M", "B" })[(i // 2) % 3 + 1]
			local pile = cashTpl[size]:Clone()
			strip(pile)
			pile.Name = "CashPile_" .. size .. "_" .. s.pad.Name
			pile.Color = C.white
			pile.TextureID = "rbxassetid://" .. tostring(CashRow.textureId)
			pile.Material = Enum.Material.SmoothPlastic
			pile.MaterialVariant = ""
			pile.Anchored, pile.CanCollide, pile.CanQuery, pile.CanTouch, pile.CastShadow = true, false, false, false, false
			local turn = (s.pad.Size.X > s.pad.Size.Z) and CFrame.Angles(0, math.pi / 2, 0) or CFrame.new()
			pile.CFrame = CFrame.new(s.pad.Position + Vector3.new(0, s.pad.Size.Y / 2 + pile.Size.Y / 2, 0)) * turn
			pile.Parent = cashF
			nPiles += 1
		end
	end
end

-- ================================================================== pads (hub <-> examples), guard
local function pad(name, pos, title, actionText, signFace)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false
	p.Size = Vector3.new(6, 0.4, 6) p.Position = pos + Vector3.new(0, 0.2, 0) p.Color = C.arrowYellow
	StudLook.apply(p) p.CastShadow = false p.Parent = root
	local pr = Instance.new("ProximityPrompt") pr.Name = "Prompt" pr.ObjectText = title pr.ActionText = actionText
	pr.HoldDuration = 1.2 pr.MaxActivationDistance = 8 pr.RequiresLineOfSight = false pr.KeyboardKeyCode = Enum.KeyCode.E pr.Parent = p
	-- a studded sign on a post at the pad's far side, facing the way the player comes from
	local dir = ({ [Enum.NormalId.Right] = Vector3.new(1, 0, 0), [Enum.NormalId.Left] = Vector3.new(-1, 0, 0), [Enum.NormalId.Back] = Vector3.new(0, 0, 1), [Enum.NormalId.Front] = Vector3.new(0, 0, -1) })[signFace]
	local c = pos - dir * 4
	local alongX = math.abs(dir.Z) > 0.5
	local hw, hd = alongX and 3 or 0.5, alongX and 0.5 or 3
	mk(root, name .. "SignPost", c.X - 0.5, c.Z - 0.5, c.X + 0.5, c.Z + 0.5, 0, 3, P.fencePost)
	local b = mk(root, name .. "Sign", c.X - hw, c.Z - hd, c.X + hw, c.Z + hd, 3, 2, C.plateBlue)
	textGui(b, signFace, 50, "HOLD E\n" .. title, 60)
	return p
end
-- the go pad: the first clear 6 x 6 on the hub floor strip behind plot 1's fence (Z 224..230), clear of paths; (21, 227) is the review line's, tried last
local GO
local function clear(x, z)
	for _, q in ipairs(workspace:GetPartBoundsInBox(CFrame.new(x - 2, 3, z), Vector3.new(12, 5.8, 6.8))) do
		if q ~= workspace.Terrain and not q:IsDescendantOf(root) then return false end
	end
	for _, q in ipairs(workspace:GetPartBoundsInBox(CFrame.new(x, 3, z), Vector3.new(14, 6, 14))) do
		if q.Name:match("^Path") or q.Name == "Track" or q.Name == "Driveway" then return false end
	end
	return true
end
for _, c in ipairs({ { 44, 227 }, { 52, 227 }, { 60, 227 }, { 68, 227 }, { 36, 227 }, { 21, 227 } }) do
	if clear(c[1], c[2]) then GO = Vector3.new(c[1], 0, c[2]) break end
end
check("a clear spot for the go pad in the hub (sign and pad box free, no path within 7)", GO ~= nil, GO and tostring(GO) or "none")
GO = GO or Vector3.new(44, 0, 227)
pad("GoPad", GO, "BASE EXAMPLES", "Visit", Enum.NormalId.Right)
pad("ReturnPad", ARRIVE + Vector3.new(16, 0, 0), "BACK TO THE HUB", "Return", Enum.NormalId.Left)
local function anchorPart(name, cf)
	local p = Instance.new("Part") p.Name = name p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false
	p.Transparency = 1 p.Size = Vector3.new(1, 1, 1) p.CFrame = cf p.Parent = root
	return p
end
anchorPart("ArriveSpawn", CFrame.lookAt(ARRIVE + Vector3.new(0, 0.5, 0), ARRIVE + Vector3.new(0, 0.5, -1)))
local sp = workspace:FindFirstChild("SpawnLocation")
anchorPart("HomeSpawn", CFrame.new(sp and sp.Position + Vector3.new(0, 1, 0) or Vector3.new(206, 1, 160)))

local gs = Instance.new("Script")
gs.Name = "HFB_BaseExamplesGuard"
do
	local text = HttpService:GetAsync("http://127.0.0.1:34874/studio/review/ExamplesGuard.lua", true)
	local nl = text:find("\n", 1, true)
	assert(nl and text:sub(1, nl - 1):gsub("\r$", "") == 'if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end',
		"BuildBaseExamples: ExamplesGuard.lua does not start with the place-guard line; refusing to install it")
	gs.Source = text:sub(nl + 1)
end
root.Parent = workspace
gs.Parent = SSS

-- ================================================================== checks
check("BaseExamples is one Persistent Model", root.ModelStreamingMode == Enum.ModelStreamingMode.Persistent)
-- 1. no overlap with existing geometry: the whole floor box (Y -6..60) and the go pad's box hold nothing that is not ours
do
	local others, names = 0, {}
	local box = CFrame.new((FLOOR.x0 + FLOOR.x1) / 2, 27, (FLOOR.z0 + FLOOR.z1) / 2)
	for _, q in ipairs(workspace:GetPartBoundsInBox(box, Vector3.new(FLOOR.x1 - FLOOR.x0 + 20, 66, FLOOR.z1 - FLOOR.z0 + 20))) do
		if q ~= workspace.Terrain and not q:IsDescendantOf(root) then others += 1; if #names < 5 then table.insert(names, q:GetFullName()) end end
	end
	check("no existing part within 10 studs of the examples' floor (X -180..-10, Y -6..60, Z 244..440)", others == 0, others .. " " .. table.concat(names, ", "))
	local reg = Region3.new(Vector3.new(FLOOR.x0 - 8, -8, FLOOR.z0 - 8), Vector3.new(FLOOR.x1 + 8, 64, FLOOR.z1 + 8)):ExpandToGrid(4)
	local mats = workspace.Terrain:ReadVoxels(reg, 4)
	local filled = 0
	for x = 1, mats.Size.X do for y = 1, mats.Size.Y do for z = 1, mats.Size.Z do if mats[x][y][z] ~= Enum.Material.Air then filled += 1 end end end end
	check("no terrain in the examples' box", filled == 0, filled .. " voxels")
	local ov = 0
	for _, q in ipairs(workspace:GetPartBoundsInBox(CFrame.new(GO.X - 2, 3, GO.Z), Vector3.new(12, 5.8, 6.8))) do if not q:IsDescendantOf(root) and q ~= workspace.Terrain then ov += 1 end end
	check("go pad and its sign overlap nothing in the hub", ov == 0, ov .. " parts")
	check("the examples stand in zone 1's lighting band along the lane (Z 236..436): the meadow look, never zone 2's", FLOOR.z0 > 236 and FLOOR.z1 < 436)
end
-- 2. no leftover tags / attributes / scripts; the real plots' tag counts unchanged
do
	local tags, attrs, scripts = 0, 0, 0
	local list = root:GetDescendants()
	table.insert(list, root)
	for _, d in ipairs(list) do
		tags += #CollectionService:GetTags(d)
		for _ in pairs(d:GetAttributes()) do attrs += 1 end
		if d:IsA("LuaSourceContainer") then scripts += 1 end
	end
	check("no tags, no attributes, no scripts anywhere under BaseExamples", tags == 0 and attrs == 0 and scripts == 0, ("tags %d attrs %d scripts %d"):format(tags, attrs, scripts))
	local same, diff = true, {}
	for t, n in pairs(TAGS_BEFORE) do
		local now = #CollectionService:GetTagged(t)
		if now ~= n then same = false; table.insert(diff, t .. " " .. n .. "->" .. now) end
	end
	check("game tag counts unchanged (HFB_Spot, CashPad, BagPad, Crate, Entrance, PlotSpawn, NameBoard, SpotsFullSign, Boss, Amb*)", same, table.concat(diff, ", "))
	check("no Model named Plot* or Boss_* under BaseExamples (systems look these up by name)", (function()
		for _, d in ipairs(root:GetDescendants()) do if d:IsA("Model") and (d.Name:match("^Plot%d") or d.Name:match("^Boss_")) then return false end end
		return true end)())
end
-- 3. every clone anchored, non-colliding; on its spot; not overlapping a neighbour; under the deck: top below the deck
do
	local okFlags, okFoot, okDeck, okPair = true, true, true, true
	local bad = {}
	local boxes = {}
	for _, r in ipairs(placed) do
		for _, d in ipairs(r.m:GetDescendants()) do
			if d:IsA("BasePart") and not (d.Anchored and not d.CanCollide and not d.CanQuery and not d.CanTouch) then okFlags = false end
		end
		local cf, sz = worldBox(r.m)
		local s = r.s.spot
		local dx, dz = math.abs(cf.X - s.Position.X), math.abs(cf.Z - s.Position.Z)
		if dx + sz.X / 2 > 5.5 or dz + sz.Z / 2 > 5.5 then okFoot = false; table.insert(bad, r.id .. " foot") end
		if r.s.under and cf.Y + sz.Y / 2 > DECK.bottom - 0.5 then okDeck = false; table.insert(bad, r.id .. " deck") end
		table.insert(boxes, { id = r.id, x0 = cf.X - sz.X / 2, x1 = cf.X + sz.X / 2, y0 = cf.Y - sz.Y / 2, y1 = cf.Y + sz.Y / 2, z0 = cf.Z - sz.Z / 2, z1 = cf.Z + sz.Z / 2 })
	end
	for i = 1, #boxes do for j = i + 1, #boxes do
		local a, b = boxes[i], boxes[j]
		if a.x0 < b.x1 and b.x0 < a.x1 and a.z0 < b.z1 and b.z0 < a.z1 and a.y0 < b.y1 and b.y0 < a.y1 then okPair = false; table.insert(bad, a.id .. "x" .. b.id) end
	end end
	check(("every boss clone anchored, CanCollide / CanQuery / CanTouch off (%d clones)"):format(#placed), okFlags)
	check("every clone's box within 1.5 studs of its 8 x 8 spot (on it, not on the next one)", okFoot, table.concat(bad, ","))
	check("no two clones' boxes overlap", okPair, table.concat(bad, ","))
	check(("under the deck: every clone's top below the deck's underside (Y %d) minus 0.5"):format(DECK.bottom), okDeck, table.concat(bad, ","))
	local maxTop = 0
	for _, r in ipairs(placed) do
		if r.s.under then local cf, sz = worldBox(r.m) maxTop = math.max(maxTop, cf.Y + sz.Y / 2) end
	end
	log(("BuildBaseExamples: under the deck the tallest clone's top is Y %.2f; headroom to the underside %.2f"):format(maxTop, DECK.bottom - maxTop))
	log("BuildBaseExamples: clones shrunk to fit a spot (beyond the game's MAX_HEIGHT scale): " .. (#shrunk > 0 and table.concat(shrunk, "; ") or "none"))
end
-- 4. stairs walkable: every rise <= 1 stud, every tread >= 2, width >= 4
do
	local St = A.UpperFloor.Stair
	local ok, rises = true, {}
	local prevTop = 0
	for i = 1, 11 do
		local s = St:FindFirstChild(("Step_%02d"):format(i))
		local top = s.Position.Y + s.Size.Y / 2
		local rise = top - prevTop
		table.insert(rises, ("%.1f"):format(rise))
		if rise > 1.001 or s.Size.Z < 2 - 1e-3 or s.Size.X < 4 then ok = false end
		prevTop = top
	end
	ok = ok and math.abs(prevTop - DECK.top) < 1e-3
	check(("A stair: 11 rises of %s studs, treads 2, 6 wide, last step level with the deck top Y %d"):format(table.concat(rises, "/"), DECK.top), ok)
	local okB, prev, r = true, 0, {}
	for _, t in ipairs(TER) do
		local p = B.Terraces[t[1]]
		local top = p.Position.Y + p.Size.Y / 2
		table.insert(r, ("%.0f"):format(top - prev))
		if top - prev > 1.001 or p.Size.Z < 2 - 1e-3 then okB = false end
		prev = top
	end
	check("B terraces: rises " .. table.concat(r, "/") .. " studs, treads >= 2, the whole width (52)", okB)
end
-- 5. the guard on a live server purges first, with no place marker (the M6-SEC L1 sandbox of BuildReviewLine)
do
	local fn, cerr = loadstring(gs.Source)
	local destroyed = {}
	local function obj(n) return { Name = n, Destroy = function() table.insert(destroyed, n) end } end
	local ok, err = false, cerr
	if fn then
		local ws = { GetAttribute = function() return nil end, FindFirstChild = function(_, n) return if n == "BaseExamples" then obj(n) else nil end, WaitForChild = function() return nil end }
		local fakeGame = { GetService = function(_, n) return if n == "RunService" then { IsStudio = function() return false end } else {} end }
		setfenv(fn, setmetatable({ workspace = ws, game = fakeGame, script = obj("script") }, { __index = getfenv(1) }))
		ok, err = pcall(fn)
	end
	local want = { BaseExamples = true, script = true }
	local n = 0
	for _, g in ipairs(destroyed) do if want[g] then n += 1 end end
	check("the installed guard on a live server with NO place marker: deletes BaseExamples and itself, no error", ok and n == 2, ("ok=%s destroyed=%s err=%s"):format(tostring(ok), table.concat(destroyed, ","), tostring(err)))
	check("the installed guard never reads the place marker", not gs.Source:find("HussForBosses", 1, true))
end
-- 6. z-fighting: WallKit's scan of every visible axis-aligned Block part; pairs touching BaseExamples
do
	local zf, nboxes = WK.zfight(0.1)
	local mine = {}
	for _, pr in ipairs(zf) do
		if pr[1]:IsDescendantOf(root) or pr[2]:IsDescendantOf(root) then table.insert(mine, pr) end
	end
	for i, pr in ipairs(mine) do if i <= 30 then log(("BuildBaseExamples: ZFIGHT %s <-> %s (%s)"):format(pr[1]:GetFullName(), pr[2]:GetFullName(), pr[3])) end end
	check(("ZFIGHT: %d pairs within 0.1 studs, same plane, same facing, touching BaseExamples (%d boxes scanned; %d pairs in the whole place)"):format(#mine, nboxes, #zf), #mine == 0)
end
-- 7. stud look on what this script built (the clones keep the plot's own look)
do
	local a = StudLook.audit(root, { smoothNames = { NameBoard = true, BagSign = true, Rope = true }, skip = function(d)
		return d:IsDescendantOf(bossF) or d:IsDescendantOf(cashF) or d.Material == Enum.Material.Neon or d:IsA("MeshPart") or d:FindFirstAncestorOfClass("Model") and d:FindFirstAncestorOfClass("Model").Name == "Dummy_R15"
			or (d:IsA("Part") and d.Shape ~= Enum.PartType.Block) or d.Name:match("^Planter") ~= nil or (d:FindFirstAncestor("Look") ~= nil)
	end })
	check(("stud look audit (%d parts, %d studded, %d smooth, %d bad)"):format(a.parts, a.studded, a.smooth, #a.bad), #a.bad == 0)
	for i = 1, math.min(#a.bad, 5) do log("  bad: " .. a.bad[i]:GetFullName()) end
end
local nParts, nA, nB = 0, 0, 0
for _, d in ipairs(root:GetDescendants()) do
	if d:IsA("BasePart") then
		nParts += 1
		if d:IsDescendantOf(A) then nA += 1 elseif d:IsDescendantOf(B) then nB += 1 end
	end
end
local nBossParts = 0
for _, d in ipairs(bossF:GetDescendants()) do if d:IsA("BasePart") then nBossParts += 1 end end
log(("BuildBaseExamples: spots A %d, B %d (today 17); bosses placed %d; cash piles %d"):format(counts.A, counts.B, #placed, nPiles))
log(("BuildBaseExamples: parts %d in all: ExampleA %d, ExampleB %d, boss clones %d, cash piles %d, floor / pads / signs %d"):format(nParts, nA, nB, nBossParts, nPiles, nParts - nA - nB - nBossParts - nPiles))
log(("BuildBaseExamples: go pad at (%d, 0, %d) in the hub; arrive at (%d, 0, %d); command bar: game.Players.LocalPlayer.Character:PivotTo(workspace.BaseExamples.ArriveSpawn.CFrame + Vector3.new(0, 4, 0))"):format(GO.X, GO.Z, ARRIVE.X, ARRIVE.Z))
log(("BuildBaseExamples: %s, %d failed, built in %.2f s"):format(fails == 0 and "PASS" or "FAIL", fails, os.clock() - t0))
