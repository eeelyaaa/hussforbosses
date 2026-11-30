-- PlacedLod (M3-50, perf fix 1a of M3-41): a distance and count budget for the placed bosses drawn on the base plots.
-- Every placed boss is a Clone of the voxel model (about 4.6k triangles); 136 of them (8 plots x 17) were 763k triangles and
-- 196 shadow draw calls. The budget (numbers in Config.Perf.PLACED), re-run 4 times a second from the camera:
--   level 0  full detail: the player's own plot always, then at most FULL_MAX others within FULL_DIST, nearest first
--   level 1  the body groups only (Head, FistL, FistR, Sig made transparent: not drawn), at most BODY_MAX within BODY_DIST
--   level 2  everything else: the model is hidden and one block (the boss's bounding box, its tier colour from the skin) stands in
-- Shadows: only level 0, within SHADOW_DIST, and at most SHADOW_MAX of them (nearest first) cast one, and only through their body groups. Nothing here changes a model's position or its
-- BossMoves state, so the pad idle keeps running under it. Client only; the server never sees any of this.
-- API: PlacedLod.add(model, isMine: () -> boolean), PlacedLod.remove(model), PlacedLod.stats() -> { n, [0], [1], [2], blocks }.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Skin = require(Shared.Skin)
local Ids = require(Shared.Ids)

local B = Config.Perf.PLACED
local C = Skin.Tokens.colors
local DETAIL = { Head = true, FistL = true, FistR = true, Sig = true }
-- M6-CR-S1: a `<Group>_Neon` piece welded to a detail group (the bear's eyes, the stag's flowers) is detail with it (never left floating when its group is hidden)
-- M6-G2: numbered pieces too (`WingL_Neon2`, the owl's bands; `Body_Neon1`, the newt's fuse): `_Neon%d*` (Body is core, so the newt's body row stays core)
local function isDetail(name: string): boolean
	return DETAIL[name] == true or DETAIL[string.match(name, "^(%w+)_Neon%d*$") or ""] == true
end

local PlacedLod = {}
local entries = {} -- model -> { model, mine, core = {BasePart}, detail = {BasePart}, all, level, shadow, block, boff, d }
local conn = nil
local acc = 0

local function tierColour(model: Model): Color3
	local id = model:GetAttribute("CreatureId")
	local tier = if typeof(id) == "string" then tonumber(string.match(id, "_t(%d+)$")) else nil
	if typeof(id) == "string" and Ids.isSpecial(id) then
		return C.rarity.special -- M6-CR-S1: the day-7 special's block is champion teal, not its tier 4's Epic purple
	end
	return (tier == 0 and C.rarity.starter) or (tier and C.tier[tier]) or C.white -- M5-B-2: tier 0 = the Starter
end

local function dropBlock(e)
	if e.block then
		e.block:Destroy()
		e.block = nil
	end
end

local function apply(e, level: number)
	if e.level ~= level then
		for _, p in ipairs(e.core) do
			p.LocalTransparencyModifier = if level == 2 then 1 else 0
		end
		for _, p in ipairs(e.detail) do
			p.LocalTransparencyModifier = if level == 0 then 0 else 1
		end
		if level == 2 then
			if not e.block then
				local cf, size = e.model:GetBoundingBox()
				local b = Instance.new("Part")
				b.Name = "LodBlock"
				b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch, b.CastShadow = true, false, false, false, false
				b.Material = Enum.Material.SmoothPlastic
				b.Color = tierColour(e.model)
				b.Size = size * 0.85
				b.CFrame = cf
				e.boff = e.model:GetPivot():ToObjectSpace(cf)
				b.Parent = e.model.Parent
				e.block = b
			end
		else
			dropBlock(e)
		end
		e.level = level
	end
	if level == 2 and e.block then
		e.block.CFrame = e.model:GetPivot() * e.boff
	end
end

local function setShadow(e, want: boolean)
	if e.shadow ~= want then
		e.shadow = want
		for _, p in ipairs(e.core) do -- the body groups only: Head, FistL, FistR and Sig never cast (one or two draw calls, not five)
			p.CastShadow = want
		end
	end
end

local function step()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local others, all = {}, {}
	for model, e in pairs(entries) do
		if not model.Parent then
			dropBlock(e)
			entries[model] = nil
		else
			e.d = (camPos - model:GetPivot().Position).Magnitude
			table.insert(all, e)
			if e.mine() then
				apply(e, 0)
			else
				table.insert(others, e)
			end
		end
	end
	table.sort(others, function(a, b)
		return a.d - (if a.level == 0 then B.STICKY else 0) < b.d - (if b.level == 0 then B.STICKY else 0)
	end)
	local nFull, nBody = 0, 0
	for _, e in ipairs(others) do
		local level
		if nFull < B.FULL_MAX and e.d <= B.FULL_DIST + (if e.level == 0 then B.STICKY else 0) then
			level = 0
			nFull += 1
		elseif nBody < B.BODY_MAX and e.d <= B.BODY_DIST + (if e.level == 1 then B.STICKY else 0) then
			level = 1
			nBody += 1
		else
			level = 2
		end
		apply(e, level)
	end
	-- shadows: the SHADOW_MAX nearest full-detail bosses within SHADOW_DIST (own plot included: five mesh parts a boss are five
	-- shadow draw calls, which was most of the 196 measured at M3-41)
	table.sort(all, function(a, b)
		return a.d - (if a.shadow then B.STICKY else 0) < b.d - (if b.shadow then B.STICKY else 0)
	end)
	local nShadow = 0
	for _, e in ipairs(all) do
		local want = e.level == 0 and nShadow < B.SHADOW_MAX and e.d <= B.SHADOW_DIST + (if e.shadow then B.STICKY else 0)
		if want then
			nShadow += 1
		end
		setShadow(e, want)
	end
end

function PlacedLod.add(model: Model, isMine: () -> boolean)
	if entries[model] then
		return
	end
	local e = { model = model, mine = isMine, core = {}, detail = {}, all = {}, level = nil, shadow = nil, block = nil, boff = CFrame.identity, d = 0 }
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			table.insert(e.all, d)
			table.insert(if isDetail(d.Name) then e.detail else e.core, d)
			if isDetail(d.Name) then
				d.CastShadow = false
			end
		end
	end
	entries[model] = e
	acc = B.TICK_S -- the next frame runs a pass: a new boss is not drawn in full for a quarter second
	if not conn then
		conn = RunService.Heartbeat:Connect(function(dt: number)
			acc += dt
			if acc >= B.TICK_S then
				acc = 0
				step()
			end
		end)
	end
end

function PlacedLod.remove(model: Model)
	local e = entries[model]
	if e then
		dropBlock(e)
		entries[model] = nil
	end
end

function PlacedLod.stats()
	local s = { n = 0, [0] = 0, [1] = 0, [2] = 0, blocks = 0 }
	for _, e in pairs(entries) do
		s.n += 1
		if e.level then
			s[e.level] += 1
		end
		if e.block then
			s.blocks += 1
		end
	end
	return s
end

return PlacedLod
