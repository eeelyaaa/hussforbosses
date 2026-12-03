--!nonstrict
-- Controllers/Base: the base plot as client visuals of the server's Base.State (m1-contract.md C, I;
-- m1-carry-base-income.md). The server decides every result; this module shows and asks.
--   * Glow: an empty spot of the player's plot glows (a client Highlight) while its replicated attribute Glow is true.
--   * Place prompt: while carrying and a glowing spot is in the server's range (14 studs flat, 10 vertical); the prompt
--     or interact (E / X) sends Base.Place { spotIndex } for the nearest such spot.
--   * Placed boss: a clone standing on its spot facing its cash pad, playing "halfIdle"; one that appears after the first
--     Base.State of its plot lands: a short drop, then the thump (BossMoves hitGood, a 0.1 s squash of the Body).
--   * Cash on a pad: min(padCash + income x floor(now - stamp), income x capSeconds) (a picked-up boss's pad stays at padCash),
--     shown as a "$N" label and a pile over the CashPad (the label refreshes 4 times a second; no per-boss loop). M6-CASH: the pile is
--     the skin's cash model, one MeshPart per pad (Models.cashPile S for 1-2 stacks, M for 3-4, B for 5-6); the old green slabs are the
--     fallback while a mesh id is 0 or the mesh is not loaded (the stub skin, a failed load).
--     Base.Collected pops "+$N" into the counter.
-- M2-12: all 17 spots. Base.State { unlocked[1..17], rebirthSpots, extraSpots, spots[i] = false | { uid, creatureId, level, income,
--     stamp, padCash, capSeconds, bought, carried, nextCost } }. A spot that is not unlocked is a ghost (rebirth spots 11 to 15,
--     drawn faint) or not drawn at all (the Extra Spots pass's 16 and 17, SpotKind "extra"); the spot parts' Unlocked, Glow and
--     SpotKind attributes agree. A picked-up boss (carried) leaves its spot empty on screen; its pad keeps its cash.
--   * Interact (E / X / tap; ProximityPrompts on the player's own plot, the touch button is the prompt): a placed boss opens
--     BossPanel.open(info); carrying and a placed boss = Swap (Confirm.swap); the crate (when it holds a boss and you carry nothing)
--     = Base.TakeCrate; the bag pad opens BagPanel.open(). Sell = the SELL tile / Input "sell" / D-pad down, carrying inside the
--     plot (Confirm.sell). Every one only asks; the server decides.
--   * The crate: a count over it. The bag: its look follows the plot attribute BagTier (a taller body per tier; the skin's own
--     per-tier models are M3).
-- API: Base.init(deps{views, BossMoves, Carry}), Base.snapshot().
local RunService = game:GetService("RunService")
local InsertService = game:GetService("InsertService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Ids = require(Shared.Ids) -- M6 N12: Ids.SPECIAL in the precious-sale test
local Net = require(Shared:WaitForChild("Net"))
local Skin = require(Shared.Skin)
local Clock = require(script.Parent.Clock)
local BossVisuals = require(script.Parent.BossVisuals)
local PlacedLod = require(script.Parent.PlacedLod)
local Input = require(script.Parent.Input)
local Kit = require(script.Parent.Parent.Ui.Kit)
local WorldLabel = require(script.Parent.Parent.Ui.WorldLabel)

local C = Skin.Tokens.colors
local N = Skin.Names
local Base = {}
local views, moves, carryCtl = nil, nil, nil
local plots = {} -- plotId -> { owner, spots = { [i] = data or false }, unlocked = { [i] = bool }, extra, rebirthSpots, crateCount, seen }
local crateItems = {} -- Base.Crate (owner): { { uid, creatureId, level, bought } }
local myRebirths = 0
local prompts = {} -- "plotId:spot3" / ":crate" / ":bag" -> { prompt, kind }
local plotBox = {} -- plotId -> { cf, size } (the plot's bounding box, for "inside the plot")
local bagBase = {} -- Body part -> { size, cf }
local crateLabel = nil
local sellTile = nil
local dropTile = nil -- REL-CARRY-2: the DROP tile (Sell row), shown while carrying anywhere
local ui = {} -- lazily required Ui modules: BossPanel, BagPanel, Confirm, Hud
local placed = {} -- "plot:i" -> { model, uid }
local waitingModel = {} -- REL-MODEL-1: "plot:i" -> the uid whose model this spot waits for (BossVisuals.onTemplate)
local pads = {} -- "plot:i" -> { part, gui, label, slabs = {parts}, cash, model = MeshPart?, modelSize = "S"|"M"|"B"? }
local glow = {} -- spot part -> Highlight
local placeShown = false
local pendingUntil = 0
local STACK_MAX = 6
local DROP_FROM = 4 -- studs a placed boss falls from
local DROP_S = 0.12

local function call(target, method, ...)
	if target and type(target[method]) == "function" then
		local ok, err = pcall(target[method], ...)
		if not ok then
			warn(("[HFB] Base: %s failed: %s"):format(method, tostring(err)))
		end
	end
end

local function root(): BasePart?
	local c = Players.LocalPlayer.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local function plotModel(plotId)
	local folder = workspace:FindFirstChild("Plots") -- stream-ok: called on every use (nil when streamed out), never cached
	return folder and folder:FindFirstChild("Plot" .. tostring(plotId))
end

local function partOf(plotId, prefix: string, i: number): BasePart?
	local plot = plotModel(plotId)
	local p = plot and plot:FindFirstChild(prefix .. i)
	return p and p:IsA("BasePart") and p or nil
end

-- ------------------------------------------------------------------ glow
local function trackSpot(spot: Instance)
	if not spot:IsA("BasePart") or glow[spot] ~= nil then
		return
	end
	local h = Instance.new("Highlight")
	h.Name = "GlowFx"
	h.Adornee = spot
	h.FillColor = C.arrowYellow
	h.OutlineColor = C.white
	h.FillTransparency = 0.5
	h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Enabled = spot:GetAttribute("Glow") == true
	h.Parent = spot
	glow[spot] = h
	spot:GetAttributeChangedSignal("Glow"):Connect(function()
		h.Enabled = spot:GetAttribute("Glow") == true
	end)
end

-- ------------------------------------------------------------------ placed boss
local function standOn(spot: BasePart, pad: BasePart?): CFrame
	local feet = spot.Position + Vector3.new(0, spot.Size.Y / 2, 0)
	local dir = Vector3.new(0, 0, -1)
	if pad then
		local d = pad.Position - spot.Position
		d = Vector3.new(d.X, 0, d.Z)
		if d.Magnitude > 0.1 then
			dir = d.Unit
		end
	end
	return CFrame.lookAt(feet, feet + dir)
end

local function removePlaced(key: string)
	local v = placed[key]
	if v then
		if moves and v.model.Parent then
			call(moves, "stop", v.model)
		end
		PlacedLod.remove(v.model)
		v.model:Destroy()
		placed[key] = nil
	end
end

local LEVEL_TAG = { W = 5, H = 1.9, LIFT = 1.2 } -- studs (M6 N5)
function Base._levelTag(model: Model, data): BillboardGui?
	local body = model:FindFirstChild("Body", true)
	if not (body and body:IsA("BasePart")) then
		body = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	end
	if not body then
		return nil
	end
	local cf, size = model:GetBoundingBox()
	local top = cf.Position.Y + size.Y / 2
	local B = Config.Perf.PLACED
	local gui = WorldLabel.new({
		name = "LevelTag",
		adornee = body,
		studsW = LEVEL_TAG.W,
		studsH = LEVEL_TAG.H,
		offset = Vector3.new(0, top - body.Position.Y + LEVEL_TAG.LIFT, 0),
		maxDistance = B.LABEL_DIST or B.FULL_DIST,
		parent = model,
	})
	local function line(name: string, y: number, h: number, text: string, color: Color3)
		local l = Instance.new("TextLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromScale(0, y)
		l.Size = UDim2.fromScale(1, h)
		l.FontFace = Kit.Font()
		l.TextScaled = true
		l.TextColor3 = color
		l.Text = text
		l.Parent = gui
		local st = Instance.new("UIStroke")
		st.Thickness = 2
		st.Color = C.ink
		st.Parent = l
		return l
	end
	line("Level", 0, 0.58, (string.gsub(N.ui.fun.lv, "{n}", tostring(data.level or 1))), C.white)
	-- M6-G1 (UI-1's patch): the special's name in its rarity colour (champion teal); every other boss keeps white
	local nameCol = if Ids.isSpecial(data.creatureId) then (Kit.rarityStyle(data.creatureId)) else C.white
	line("Name", 0.6, 0.4, N.creatures[data.creatureId] or "", nameCol)
	-- M6-G1 (UI-1's patch, "in the kit's look"): the two lines on a clean rounded well, sized in studs with the billboard
	WorldLabel.plate(gui, C.panelGrey, 0.8, C.ink)
	return gui
end

local function showPlaced(plotId, i: number, data, landing: boolean)
	local key = plotId .. ":" .. i
	local spot = partOf(plotId, "Spot_", i)
	if not spot then
		return
	end
	local model = BossVisuals.make(data.creatureId, Config.Carry.MAX_HEIGHT)
	if not model then
		-- REL-MODEL-1: at join Base.State comes before the Persistent boss models; draw this boss when ITS model arrives (never another's)
		if waitingModel[key] ~= data.uid then
			waitingModel[key] = data.uid
			BossVisuals.onTemplate(data.creatureId, function()
				if waitingModel[key] == data.uid then
					waitingModel[key] = nil
				end
				local pl = plots[plotId]
				local cur = pl and pl.spots[i]
				if cur and not cur.carried and cur.uid == data.uid and placed[key] == nil then
					showPlaced(plotId, i, cur, false)
				end
			end)
		end
		return
	end
	-- M4-F10-3 (applied at M4 integration): a placed Titan keeps its tint and the modest placed aura; its size stays the plot's
	if data.variant == "titan" then
		model:SetAttribute("Variant", "titan")
		local okF, Fx = pcall(require, script.Parent.BossFx)
		if okF and type(Fx) == "table" and type(Fx.add) == "function" then
			pcall(Fx.add, model)
		end
	end
	BossVisuals.outline(model, true) -- by distance to the camera, within the outline budget
	local rest = standOn(spot, partOf(plotId, "CashPad_", i))
	placed[key] = { model = model, uid = data.uid, level = data.level }
	-- M6 N5 (the manager: "show the level of each boss when it's in base above it"): a small world label over the boss, LV n and its
	-- name, sized in STUDS through Ui/WorldLabel (shrinks with distance, screen-space cap, shrinks out over the HUD), drawn only within
	-- Config.Perf.PLACED.LABEL_DIST of the camera (the placed-boss draw budget's full-detail ring). Parented to the model: it goes with it.
	model:PivotTo(rest)
	placed[key].tag = Base._levelTag(model, data)
	-- the draw budget (M3-50): the player's own plot in full, the others by distance and count (Config.Perf.PLACED)
	PlacedLod.add(model, function()
		local pl = plots[plotId]
		return pl ~= nil and pl.owner == Players.LocalPlayer.UserId
	end)
	if not landing then
		model:PivotTo(rest)
		-- M6 PERF-F: the first loop waits for the creature's moves to be warmed over frames (a plot of bosses at join built each in one frame)
		BossVisuals.whenWarm(model, function()
			call(moves, "loop", model, "halfIdle")
		end)
		return
	end
	BossVisuals.whenWarm(model, function() end) -- (it was carried, so usually warm already: this only queues it if not)
	-- lands: a short fall, then the thump
	local from = rest + Vector3.new(0, DROP_FROM, 0)
	model:PivotTo(from)
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if not model.Parent then
			conn:Disconnect()
			return
		end
		local a = math.clamp((os.clock() - t0) / DROP_S, 0, 1)
		model:PivotTo(from:Lerp(rest, a * a))
		if a >= 1 then
			conn:Disconnect()
			model:PivotTo(rest)
			call(moves, "play", model, "hitGood", { onDone = function()
				if model.Parent then
					call(moves, "loop", model, "halfIdle")
				end
			end })
		end
	end)
end

-- ------------------------------------------------------------------ cash on pads
local function makePad(part: BasePart)
	local gui = WorldLabel.new({
		name = "CashLabel",
		adornee = part,
		studsW = 4,
		studsH = 1.2,
		offset = Vector3.new(0, 3.5, 0),
		enabled = false,
	})
	local label = Instance.new("TextLabel")
	label.Name = "Cash"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = Kit.Font()
	label.TextScaled = true
	label.TextColor3 = C.white
	label.Text = ""
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = C.ink
	stroke.Parent = label
	return { part = part, gui = gui, label = label, slabs = {}, cash = 0 }
end

local function padFor(plotId, i: number)
	local key = plotId .. ":" .. i
	local d = pads[key]
	if d and d.part.Parent then
		return d
	end
	local part = partOf(plotId, "CashPad_", i)
	if not part then
		return nil
	end
	d = makePad(part)
	pads[key] = d
	return d
end

-- ------------------------------------------------------------------ the cash pile model (M6-CASH)
-- Models.cashPile = { S, M, B, textureId } in the skin (0 = not imported: the slabs stay). One template per size, made once through
-- InsertService (as the guide arrow is: no template in the place), cloned per pad. state: idle (no id yet, looked at again on each
-- refresh), loading, ready, failed (the slabs stay for good).
local PILE = Config.Base.PILE
local pile = { S = { state = "idle" }, M = { state = "idle" }, B = { state = "idle" } }
local pileRowOverride = nil -- a check's own row (Base.testPile), never set in play

local function pileSize(count: number): string?
	if count <= 0 then
		return nil
	end
	return if count <= PILE.S_MAX then "S" elseif count <= PILE.M_MAX then "M" else "B"
end

local function pileTemplate(size: string): BasePart?
	local t = pile[size]
	if t.state == "ready" then
		return t.part
	elseif t.state ~= "idle" then
		return nil
	end
	local okRow, row = pcall(function()
		return pileRowOverride or Skin.Models.cashPile
	end)
	local id = okRow and type(row) == "table" and row[size]
	if type(id) ~= "number" or id <= 0 then
		return nil
	end
	t.state = "loading"
	task.spawn(function()
		local ok, part = pcall(function()
			return InsertService:CreateMeshPartAsync(Skin.assetUrl(id) :: string, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic)
		end)
		if not ok or typeof(part) ~= "Instance" then
			t.state = "failed"
			warn(("[HFB] Base: cash pile %s did not load; the slabs stay"):format(size))
			return
		end
		if type(row.textureId) == "number" and row.textureId > 0 then
			part.TextureID = Skin.assetUrl(row.textureId) :: string
		end
		part.Name = "CashPile"
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Color = C.white -- the atlas carries the colours
		part.Material = Enum.Material.SmoothPlastic
		part.Reflectance = 0
		t.part = part
		t.state = "ready"
	end)
	return nil
end

-- Where a pile of this height stands: bottom on the pad's top, centred, its long axis (Z) along the pad's long side.
local function pileCFrame(pad: BasePart, height: number): CFrame
	local cf = pad.CFrame * CFrame.new(0, pad.Size.Y / 2 + height / 2, 0)
	if pad.Size.X > pad.Size.Z then
		cf *= CFrame.Angles(0, math.rad(90), 0)
	end
	return cf
end

-- A pop: the pile at `from` x its size settles to `to` x (scaled about its bottom edge, so it stays on the pad).
local function pileTween(d, m: BasePart, base: Vector3, from: number, to: number, fade: boolean?)
	m.Size = base * from
	m.CFrame = pileCFrame(d.part, base.Y * from)
	local goal: any = { Size = base * to, CFrame = pileCFrame(d.part, base.Y * to) }
	if fade then
		goal.Transparency = 1
	end
	TweenService:Create(m, TweenInfo.new(PILE.POP_T, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

local function dropModel(d, animate: boolean)
	local m = d.model
	d.model, d.modelSize = nil, nil
	if not m then
		return
	end
	if animate and m.Parent then
		pileTween(d, m, m.Size, 1, PILE.POP_SCALE, true) -- collected: it pops up and fades out
		task.delay(PILE.POP_T + 0.05, function()
			m:Destroy()
		end)
	else
		m:Destroy()
	end
end

local function setSlabs(d, count: number)
	for n = 1, STACK_MAX do
		local s = d.slabs[n]
		if n <= count then
			if not s then
				s = Instance.new("Part")
				s.Name = "Slab" .. n
				s.Anchored, s.CanCollide, s.CanQuery, s.CanTouch, s.CastShadow = true, false, false, false, false
				s.Material = Enum.Material.SmoothPlastic
				s.Color = C.cashGreen
				s.Size = Vector3.new(d.part.Size.X * 0.6, 0.35, d.part.Size.Z * 0.5)
				s.CFrame = d.part.CFrame * CFrame.new(0, d.part.Size.Y / 2 + 0.175 + (n - 1) * 0.37, 0)
				s.Parent = BossVisuals.fx()
				d.slabs[n] = s
			end
		elseif s then
			s:Destroy()
			d.slabs[n] = nil
		end
	end
end

-- count = the pad's stacks 0..STACK_MAX. The model replaces the slabs while its mesh is there; a new size pops in, a collect (0) pops out.
local function setStack(d, count: number)
	local size = pileSize(count)
	local tpl = if size then pileTemplate(size) else nil
	if size and tpl then
		if d.modelSize ~= size or not (d.model and d.model.Parent) then
			dropModel(d, false)
			local m = tpl:Clone()
			d.model, d.modelSize = m, size
			m.Parent = BossVisuals.fx()
			pileTween(d, m, tpl.Size, PILE.POP_SCALE, 1)
		end
		setSlabs(d, 0)
	else
		dropModel(d, size == nil)
		setSlabs(d, count)
	end
end

local function refreshPads()
	local now = Clock.now()
	for plotId, plot in pairs(plots) do
		for i = 1, Config.Base.MAX_SPOTS do
			local data = plot.spots[i]
			local d = if data then padFor(plotId, i) else pads[plotId .. ":" .. i]
			if d then
				local cash = 0
				local frac = 0
				if data then
					local capCash = data.income * data.capSeconds
					local stored = if typeof(data.padCash) == "number" then data.padCash else 0
					local secs = if data.carried then 0 else math.max(math.floor(now - data.stamp), 0) -- a picked-up boss does not fill
					cash = math.max(0, math.min(stored + data.income * secs, capCash))
					frac = cash / math.max(capCash, 1)
				end
				d.cash = cash
				d.gui.Enabled = cash > 0
				d.label.Text = "$" .. Kit.commas(cash)
				setStack(d, if cash > 0 then math.clamp(math.ceil(frac * STACK_MAX), 1, STACK_MAX) else 0)
			end
		end
	end
end

-- ------------------------------------------------------------------ spots: ghosts and hidden
-- LocalTransparencyModifier on the spot and its cash pad: 0 unlocked, 0.65 a ghost (a rebirth spot not yet earned), 1 not drawn
-- (an Extra Spots spot without the pass).
local GHOST = 0.65
local function applySpotLook(plotId, i: number)
	local plot = plots[plotId]
	if not plot then
		return
	end
	local spot, pad = partOf(plotId, "Spot_", i), partOf(plotId, "CashPad_", i)
	local unlocked = plot.unlocked[i]
	if unlocked == nil and spot then
		unlocked = spot:GetAttribute("Unlocked") == true
	end
	local kind = spot and spot:GetAttribute("SpotKind")
	local mode = if unlocked then 0 elseif kind == "extra" then 1 else GHOST
	for _, part in ipairs({ spot, pad }) do
		if part then
			part.LocalTransparencyModifier = mode
		end
	end
	local d = pads[plotId .. ":" .. i]
	if d then
		for _, s_ in pairs(d.slabs) do
			s_.LocalTransparencyModifier = if mode == 0 then 0 else 1
		end
		if d.model then
			d.model.LocalTransparencyModifier = if mode == 0 then 0 else 1
		end
	end
end

-- M7 W2 merge (PET_PROMPTS, m7-spec 7.3): the Extra Spots pass's spots (16, 17) carry a thin gold edge on the owner's own plot (gold
-- means Robux in this UI). A SelectionBox in studs (shrinks with distance like the world), client-only, owner-only; flag off: none.
local EDGE_STUDS = 0.08
local function bonusOn(): boolean
	local ok, BonusChips = pcall(require, script.Parent.Parent.Ui.BonusChips)
	if not (ok and type(BonusChips) == "table" and type(BonusChips.on) == "function") then
		return false
	end
	local okOn, on = pcall(BonusChips.on)
	return okOn and on == true
end
local function applyExtraEdge(plotId, i: number)
	local plot = plots[plotId]
	local spot = partOf(plotId, "Spot_", i)
	if not spot then
		return
	end
	local want = plot ~= nil
		and table.find(Config.Base.EXTRA_SPOTS, i) ~= nil
		and plot.extra == true
		and plot.owner == Players.LocalPlayer.UserId
		and plot.unlocked[i] == true
		and bonusOn()
	local edge = spot:FindFirstChild("BonusEdge")
	if want and not edge then
		edge = Instance.new("SelectionBox")
		edge.Name = "BonusEdge"
		edge.Adornee = spot
		edge.LineThickness = EDGE_STUDS
		edge.Color3 = C.shopGold
		edge.SurfaceTransparency = 1
		edge.Parent = spot
	elseif not want and edge then
		edge:Destroy()
	end
end

local function applyAllSpotLooks(plotId)
	for i = 1, Config.Base.MAX_SPOTS do
		applySpotLook(plotId, i)
	end
	for _, i in ipairs(Config.Base.EXTRA_SPOTS) do
		applyExtraEdge(plotId, i)
	end
end

-- ------------------------------------------------------------------ Base.State
local function onState(p)
	if typeof(p) ~= "table" or typeof(p.plotId) ~= "number" or typeof(p.spots) ~= "table" then
		return
	end
	local plotId = p.plotId
	local plot = plots[plotId]
	local first = plot == nil
	plot = plot or { spots = {}, unlocked = {} }
	plots[plotId] = plot
	plot.owner = p.ownerUserId
	plot.extra = p.extraSpots == true
	plot.rebirthSpots = if typeof(p.rebirthSpots) == "number" then p.rebirthSpots else 0
	plot.crateCount = if typeof(p.crateCount) == "number" then p.crateCount else 0
	plot.carrySell = if typeof(p.carrySell) == "number" then p.carrySell else nil -- M6-SEC M1: the server's carried-sale value
	for i = 1, Config.Base.MAX_SPOTS do
		local data = p.spots[i] or false
		local key = plotId .. ":" .. i
		local have = placed[key]
		plot.spots[i] = data
		plot.unlocked[i] = if typeof(p.unlocked) == "table" then p.unlocked[i] == true else i <= Config.Base.SPOTS_AT_START
		if data and not data.carried then
			if not have or have.uid ~= data.uid then
				removePlaced(key)
				showPlaced(plotId, i, data, not first and have == nil)
			elseif have.level ~= data.level then
				-- M6 N5: an upgrade changes the level over the boss
				have.level = data.level
				local lv = have.tag and have.tag:FindFirstChild("Level")
				if lv then
					lv.Text = (string.gsub(N.ui.fun.lv, "{n}", tostring(data.level or 1)))
				end
			end
		elseif have then
			removePlaced(key) -- empty, or the boss was picked up (it is on the player's head; the pad keeps its cash)
		end
	end
	applyAllSpotLooks(plotId)
	refreshPads()
end

local function onCollected(p)
	if typeof(p) ~= "table" or typeof(p.spotIndex) ~= "number" or typeof(p.amount) ~= "number" then
		return
	end
	local mine = Players.LocalPlayer.UserId
	for plotId, plot in pairs(plots) do
		if plot.owner == mine then
			local d = pads[plotId .. ":" .. p.spotIndex]
			if d then
				local cam = workspace.CurrentCamera
				local v = cam and cam:WorldToViewportPoint(d.part.Position + Vector3.new(0, 3, 0))
				call(views.Counters, "popCash", p.amount, v and Vector2.new(v.X, v.Y), nil, { pet = "pet_cash", key = "pig" }) -- M7: Penny Pig chip
				local data = plot.spots[p.spotIndex]
				if data then
					data.stamp = Clock.now() -- shown empty at once; Base.State follows with the real stamp
					data.padCash = 0
				end
			end
		end
	end
	refreshPads()
end

-- ACP-UI-4: Base.AutoCollected { amount, spots } (Auto Collect, once per server tick): the listed spots' pads draw empty as onCollected does, and
-- Controllers/AutoCollectFeedback shows ONE rate-limited "+$N" at the counter (no coin flight, no sound every tick).
local function onAutoCollected(p)
	if typeof(p) ~= "table" or typeof(p.amount) ~= "number" then
		return
	end
	local mine = Players.LocalPlayer.UserId
	if typeof(p.spots) == "table" then
		for plotId, plot in pairs(plots) do
			if plot.owner == mine then
				for _, idx in ipairs(p.spots) do
					local data = typeof(idx) == "number" and plot.spots[idx] or nil
					if data then
						data.stamp = Clock.now()
						data.padCash = 0
					end
				end
			end
		end
		refreshPads()
	end
	local ok, Feedback = pcall(require, script.Parent.AutoCollectFeedback)
	if ok and type(Feedback) == "table" then
		Feedback.onMessage(p)
	end
end

-- ------------------------------------------------------------------ Place prompt
-- The nearest glowing spot of the player's plot the server would accept, or nil.
local function placeTarget(): number?
	if carryCtl.state() ~= "carrying" then
		return nil
	end
	local r = root()
	if not r then
		return nil
	end
	local best, bestD
	for _, spot in ipairs(CollectionService:GetTagged("HFB_Spot")) do
		local idx = spot:GetAttribute("SpotIndex")
		if spot:GetAttribute("Glow") == true and typeof(idx) == "number" and spot:IsA("BasePart") then
			local plot = spot.Parent
			local owner = plot and plot:GetAttribute("OwnerUserId")
			local d = r.Position - spot.Position
			local flat = Vector2.new(d.X, d.Z).Magnitude
			if (owner == nil or owner == 0 or owner == Players.LocalPlayer.UserId) and flat <= Config.Base.PLACE_RANGE and math.abs(d.Y) <= 10 then
				if not bestD or flat < bestD then
					best, bestD = idx, flat
				end
			end
		end
	end
	return best
end

local function requestPlace()
	local idx = placeTarget()
	if not idx or os.clock() < pendingUntil then
		return
	end
	pendingUntil = os.clock() + 0.3
	Net.get("Base", "Place"):FireServer({ spotIndex = idx })
end

-- ------------------------------------------------------------------ interact: boss panel, swap, crate, bag, sell
local function ownPlotId(): number?
	local me = Players.LocalPlayer.UserId
	for plotId, plot in pairs(plots) do
		if plot.owner == me then
			return plotId
		end
	end
	return nil
end

local function uiModule(name: string)
	if ui[name] == nil then
		local folder = script.Parent.Parent:FindFirstChild("Ui")
		local m = folder and folder:FindFirstChild(name)
		local ok, mod = false, nil
		if m then
			ok, mod = pcall(require, m)
		end
		ui[name] = if ok then mod else false
	end
	return ui[name] or nil
end

local function carryInfo()
	if carryCtl and type(carryCtl.info) == "function" then
		return carryCtl.info()
	end
	return nil
end

-- M6-D7-1: a creature's base income a second as the server's Income.baseOf: the day-7 special earns like the Epic
-- (DAY7.INCOME_TIER) of the plot's best placed zone (the server's plot attribute `BestZone`, 1..6) x DAY7.INCOME_MULT; every
-- other id is its Zones row. Same rule, read from the same Config (checks/Rewards d7 compares the two).
local function bestZoneOf(plotId): number
	local m = plotModel(plotId)
	local z = m and m:GetAttribute("BestZone")
	return if typeof(z) == "number" then math.clamp(math.floor(z), 1, Config.Zones.count()) else 1 -- M7.5: the live zones (client copy)
end
local function baseIncomeAt(creatureId: string, bz: number): number?
	if Ids.isSpecial(creatureId) then
		local D = Config.Rewards.DAY7
		local b = Config.Zones.INCOME[Ids.creature(math.clamp(math.floor(bz), 1, Config.Zones.count()), D.INCOME_TIER)]
		return if typeof(b) == "number" then b * D.INCOME_MULT else nil
	end
	return Config.Zones.INCOME[creatureId]
end
local function baseIncome(creatureId: string, plotId): number?
	return baseIncomeAt(creatureId, bestZoneOf(plotId))
end
Base.baseIncome = baseIncome
Base.baseIncomeAt = baseIncomeAt
Base.bestZoneOf = bestZoneOf
Base.ownPlotId = ownPlotId -- M6-G1: Ui/ScreenFun's reveal and the Boss panel's grows line read the own plot's BestZone

-- income x levels x rebirths x 2x Cash, as the client can know it: the placed bosses give the exact factor, else rebirths only.
local function incomeFactor(): number
	local me = Players.LocalPlayer.UserId
	for plotId, plot in pairs(plots) do
		if plot.owner == me then
			for _, data in pairs(plot.spots) do
				if data and not data.carried and data.income > 0 then
					local base = baseIncome(data.creatureId, plotId)
					if base and base > 0 then
						return data.income / (base * Config.Income.LEVEL_MULT(data.level))
					end
				end
			end
		end
	end
	return Config.Income.REBIRTH_MULT(myRebirths) * Config.Income.EARN_SCALE -- REL75-CASH 2.2 item 7 (baseIncome stays unscaled)
end

local function insideOwnPlot(): boolean
	local plotId, r = ownPlotId(), root()
	if not (plotId and r) then
		return false
	end
	local box = plotBox[plotId]
	if not box then
		local plot = plotModel(plotId)
		if not plot then
			return false
		end
		local cf, size = plot:GetBoundingBox()
		box = { cf = cf, size = size }
		plotBox[plotId] = box
	end
	local l = box.cf:PointToObjectSpace(r.Position)
	return math.abs(l.X) <= box.size.X / 2 and math.abs(l.Z) <= box.size.Z / 2
end

local function sellOpen()
	local info = carryInfo()
	local Confirm = uiModule("Confirm")
	if not (info and info.state == "carrying" and info.creatureId and Confirm and insideOwnPlot()) or Confirm.isOpen() then
		return false
	end
	local base = baseIncome(info.creatureId, ownPlotId()) or 0 -- M6-D7-1: the special at the plot's BestZone
	local level = info.level or 1
	-- M6-SEC M1: the server's value (Base.State carrySell: rebirth and passes, no timed 2x Cash); the estimate only until it arrives
	local own = plots[ownPlotId()]
	local amount = if own and typeof(own.carrySell) == "number" then own.carrySell else Confirm.estimate(base * Config.Income.LEVEL_MULT(level) * incomeFactor())
	Confirm.sell({
		creatureId = info.creatureId,
		level = level,
		amount = amount,
		bought = info.bought or false,
	})
	return true
end
Base.sell = sellOpen

-- REL-CARRY-2 (the manager, 2026-11-30: "need a drop button when holding a boss ... to get rid of it"): the DROP tile, G and gamepad Y
-- open the DROP card (Ui/DropConfirm, REL-CARRY-10: a tap, a hold for a Titan); only its confirm sends Carry.Drop { sure = true }. Carrying anywhere, no fight
-- plate, no other confirm open. The server checks everything again (Base.tryDrop).
local function dropOpen()
	local info = carryInfo()
	local DropConfirm, Confirm, Hud = uiModule("DropConfirm"), uiModule("Confirm"), uiModule("Hud")
	if not (info and info.state == "carrying" and info.creatureId and DropConfirm) then
		return false
	end
	if DropConfirm.isOpen() or (Confirm and Confirm.isOpen()) or (Hud and Hud.fightShowing and Hud.fightShowing()) then
		return false
	end
	DropConfirm.open({
		creatureId = info.creatureId,
		level = info.level or 1,
		bought = info.bought or false,
		titan = info.variant == "titan",
		origin = info.origin, -- REL-CARRY-10: a fight boss lies on the ground; a crate or spot boss goes back
	})
	return true
end
Base.drop = dropOpen

local function spotData(plotId, i: number)
	local plot = plots[plotId]
	return plot and plot.spots[i] or nil
end

local function openBossPanel(plotId, i: number)
	local d, BossPanel = spotData(plotId, i), uiModule("BossPanel")
	if d and BossPanel then
		-- M6 N12: is this sale precious (the strong, hold-to-sell confirm)? The same test as Systems/Base.precious, from Base.State
		local precious = (d.bought ~= nil and d.bought ~= false) or d.variant == "titan" or Ids.isSpecial(d.creatureId) -- M75-MERGE: every special, as Systems/Base.precious
			or (d.level or 1) >= (Config.Base.SELL_PRECIOUS_LEVEL or math.huge)
		if not precious then
			local others, top = 0, true
			for j, o in pairs(plots[plotId].spots) do
				if j ~= i and o and not o.carried then
					others += 1
					if (o.income or 0) > (d.income or 0) then
						top = false
					end
				end
			end
			precious = others == 0 or top
		end
		BossPanel.open({ uid = d.uid, creatureId = d.creatureId, level = d.level, income = d.income, spot = i, nextCost = d.nextCost, sell = d.sell, bought = d.bought, variant = d.variant, precious = precious,
			levelCap = d.levelCap, capped = d.capped, capZone = d.capZone }) -- M6-ORC-ROO: the special's level cap, from Base.State
	end
end

local function openSwap(plotId, i: number)
	local d, Confirm = spotData(plotId, i), uiModule("Confirm")
	if d and Confirm and not Confirm.isOpen() then
		Confirm.swap({ creatureId = d.creatureId, level = d.level, amount = if typeof(d.sell) == "number" then d.sell else Confirm.estimate(d.income), bought = d.bought or false, spotIndex = i }) -- M6-SEC M1
	end
end

local crateAt = 0
local function takeCrate()
	local item = crateItems[1]
	local cs = carryCtl.state()
	if item and os.clock() >= crateAt and cs ~= "carrying" then -- REL-CARRY-11: a dropped boss does not block (the server clears it)
		crateAt = os.clock() + 0.4
		Net.get("Base", "TakeCrate"):FireServer({ uid = item.uid })
	end
end

local function openBag()
	local BagPanel = uiModule("BagPanel")
	if BagPanel then
		BagPanel.open()
	end
end

-- one ProximityPrompt per interactable of the player's own plot, created when first wanted; Enabled follows the state
local function setPrompt(key: string, part: BasePart?, kind: string?, objectText: string?, fn)
	local e = prompts[key]
	if not kind or not part then
		if e and e.prompt.Enabled then
			e.prompt.Enabled = false
		end
		return
	end
	if not (e and e.prompt.Parent) then
		local pr = Instance.new("ProximityPrompt")
		pr.Name = "HFB_Interact"
		pr.MaxActivationDistance = 9
		pr.HoldDuration = 0
		pr.RequiresLineOfSight = false
		pr.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
		pr.KeyboardKeyCode = Enum.KeyCode.E
		pr.GamepadKeyCode = Enum.KeyCode.ButtonX
		pr.Enabled = false
		pr.Parent = part
		e = { prompt = pr }
		pr.Triggered:Connect(function()
			if e.fn then
				e.fn()
			end
		end)
		prompts[key] = e
	end
	e.fn = fn
	e.kind = kind
	local words = N.ui.baseActions
	local text = words[kind]
	if e.prompt.ActionText ~= text then
		e.prompt.ActionText = text
	end
	e.prompt.ObjectText = objectText or ""
	e.prompt.Enabled = true
end

local function bossName(creatureId: string): string
	return Skin.get("Names.creatures." .. creatureId) or ""
end

local function reconcile()
	local me = Players.LocalPlayer.UserId
	local cs = carryCtl.state()
	local carrying = cs == "carrying"
	for plotId, plot in pairs(plots) do
		local mine = plot.owner == me
		for i = 1, Config.Base.MAX_SPOTS do
			local key = plotId .. ":spot" .. i
			local kind, obj = nil, nil
			local data = plot.spots[i]
			if mine and plot.unlocked[i] and data and not data.carried then
				kind = if carrying then "swap" else "boss"
				obj = bossName(data.creatureId)
			end
			if kind or prompts[key] then
				setPrompt(key, partOf(plotId, "Spot_", i), kind, obj, function()
					if kind == "swap" then
						openSwap(plotId, i)
					else
						openBossPanel(plotId, i)
					end
				end)
			end
		end
		local plotM = plotModel(plotId)
		local crate = plotM and plotM:FindFirstChild("Crate")
		local crateKind = if mine and cs ~= "carrying" and #crateItems > 0 then "take" else nil -- REL-CARRY-11
		if crateKind or prompts[plotId .. ":crate"] then
			setPrompt(plotId .. ":crate", crate and crate:IsA("BasePart") and crate or nil, crateKind, N.ui.baseActions.crate, takeCrate)
		end
		local bagKind = if mine and not carrying then "bag" else nil
		if bagKind or prompts[plotId .. ":bag"] then
			local pad = plotM and (plotM:FindFirstChild("BagPad"))
			setPrompt(plotId .. ":bag", pad and pad:IsA("BasePart") and pad or nil, bagKind, nil, openBag)
		end
	end
	-- the crate's count, over the crate of the player's own plot
	local own = ownPlotId()
	local plotM = own and plotModel(own)
	local crate = plotM and plotM:FindFirstChild("Crate")
	if crate and crate:IsA("BasePart") then
		if not (crateLabel and crateLabel.gui.Parent) then
			local gui = WorldLabel.new({ name = "CrateCount", adornee = crate, studsW = 4, studsH = 2, offset = Vector3.new(0, crate.Size.Y / 2 + 1.5, 0), enabled = false })
			local label = Instance.new("TextLabel")
			label.Name = "Count"
			label.BackgroundTransparency = 1
			label.Size = UDim2.fromScale(1, 1)
			label.FontFace = Kit.Font()
			label.TextScaled = true
			label.TextColor3 = C.white
			label.Parent = gui
			local stroke = Instance.new("UIStroke")
			stroke.Thickness = 2
			stroke.Color = C.ink
			stroke.Parent = label
			crateLabel = { gui = gui, label = label }
		end
		crateLabel.label.Text = tostring(#crateItems)
		crateLabel.gui.Enabled = #crateItems > 0
	end
	-- the Sell tile follows "carrying inside the plot"
	if sellTile then
		sellTile.setVisible(carrying and insideOwnPlot())
	end
	-- REL-CARRY-2: DROP shows while carrying, inside the base (beside SELL) and outside it (in SELL's place)
	if dropTile and dropTile.wanted ~= carrying then
		dropTile.setVisible(carrying)
	end
end

-- ------------------------------------------------------------------ the bag's look by tier (plot attribute BagTier)
local TIER_GROW = 0.06 -- body height x (1 + 0.06 x (tier - 1)); the skin's per-tier models are M3
local watchedPlots = {}
local function applyBagTier(plotM: Instance)
	local bag = plotM:FindFirstChild("Bag")
	local body = bag and bag:FindFirstChild("Body")
	if not (body and body:IsA("BasePart")) then
		return
	end
	local tier = plotM:GetAttribute("BagTier")
	if typeof(tier) ~= "number" then
		tier = bag:GetAttribute("BagTier")
	end
	tier = if typeof(tier) == "number" then math.clamp(tier, 1, Config.Bag.tierMax()) else 1 -- M75-BAG7S
	local base = bagBase[body]
	if not base then
		base = { size = body.Size, cf = body.CFrame }
		bagBase[body] = base
	end
	local k = 1 + TIER_GROW * (tier - 1)
	body.Size = Vector3.new(base.size.X, base.size.Y * k, base.size.Z)
	body.CFrame = base.cf * CFrame.new(0, (base.size.Y * k - base.size.Y) / 2, 0)
	body:SetAttribute("ClientTier", tier)
end

local function watchPlots()
	local folder = workspace:FindFirstChild("Plots") -- stream-ok: watchPlots runs again on every refresh
	if not folder then
		return
	end
	for _, plotM in ipairs(folder:GetChildren()) do
		if plotM:IsA("Model") and not watchedPlots[plotM] then
			watchedPlots[plotM] = true
			applyBagTier(plotM)
			plotM:GetAttributeChangedSignal("BagTier"):Connect(function()
				applyBagTier(plotM)
			end)
		end
	end
end

local pulse = 0
local nextRefresh = 0
local nextReconcile = 0
local function update(dt: number)
	local want = placeTarget() ~= nil
	if want and not placeShown then
		placeShown = true
		call(views.Prompts, "show", "place", Input.kind())
	elseif not want and placeShown then
		placeShown = false
		call(views.Prompts, "hide", "place")
	end
	pulse += dt
	local tr = 0.5 + 0.2 * math.sin(pulse * 5)
	for _, h in pairs(glow) do
		if h.Enabled then
			h.FillTransparency = tr
		end
	end
	if os.clock() >= nextRefresh then
		nextRefresh = os.clock() + 0.25
		refreshPads()
	end
	if os.clock() >= nextReconcile then
		nextReconcile = os.clock() + 0.2
		call({ run = reconcile }, "run")
		if os.clock() % 1 < 0.25 then
			watchPlots()
		end
	end
end

-- For studio/checks/CashPile.lua (M6-CASH): the pile logic on any pad part, apart from the plots' own pads (no Base.State needed).
Base.pileSize = pileSize
function Base.pileStates()
	return { S = pile.S.state, M = pile.M.state, B = pile.B.state }
end
-- row = a stand-in Models.cashPile (ids 0 = the stub, a bad id = a failed load), nil = the skin's own; every template starts over.
function Base.testPile(row)
	pileRowOverride = row
	for _, k in ipairs({ "S", "M", "B" }) do
		pile[k] = { state = "idle" }
	end
end
function Base.testPad(part: BasePart)
	return makePad(part)
end
function Base.testStack(d, count: number)
	setStack(d, count)
end
function Base.testFree(d)
	setStack(d, 0)
	dropModel(d, false)
	d.gui:Destroy()
end

function Base.snapshot()
	local out = { place = placeShown, placed = 0, uids = {}, pads = {}, glowOn = 0 }
	for key, v in pairs(placed) do
		out.placed += 1
		local base = moves and select(1, moves.current(v.model))
		out.uids[key] = { v.uid, base }
	end
	for key, d in pairs(pads) do
		if d.cash > 0 then
			out.pads[key] = { d.cash, d.label.Text, #d.slabs, d.modelSize }
		end
	end
	for _, h in pairs(glow) do
		if h.Enabled then
			out.glowOn += 1
		end
	end
	out.prompts = 0
	for _, e in pairs(prompts) do
		if e.prompt.Enabled then
			out.prompts += 1
		end
	end
	out.sell = sellTile ~= nil and sellTile.holder.Visible
	out.drop = dropTile ~= nil and dropTile.holder.Visible -- REL-CARRY-2
	out.crate = #crateItems
	return out
end

-- For the M2-12 check: the look of spot i of a plot ("n" normal, "g" ghost, "h" not drawn), and what the prompts say.
function Base.look(plotId, i: number): string
	local spot = partOf(plotId, "Spot_", i)
	local m = spot and spot.LocalTransparencyModifier or 0
	return if m >= 1 then "h" elseif m > 0 then "g" else "n"
end
function Base.promptOf(plotId, key: string)
	local e = prompts[plotId .. ":" .. key]
	return e and { enabled = e.prompt.Enabled, kind = e.kind, action = e.prompt.ActionText, object = e.prompt.ObjectText, key = e.prompt.KeyboardKeyCode.Name, pad = e.prompt.GamepadKeyCode.Name, dist = e.prompt.MaxActivationDistance } or nil
end
function Base.plot(plotId)
	return plots[plotId]
end

function Base.init(deps)
	views = deps.views or {}
	moves, carryCtl = deps.BossMoves, deps.Carry
	for _, size in ipairs({ "S", "M", "B" }) do
		pileTemplate(size) -- start the three loads now, so the first pile is already the model
	end
	for _, spot in ipairs(CollectionService:GetTagged("HFB_Spot")) do
		trackSpot(spot)
	end
	CollectionService:GetInstanceAddedSignal("HFB_Spot"):Connect(trackSpot)
	Net.get("Base", "State").OnClientEvent:Connect(onState)
	Net.get("Base", "Collected").OnClientEvent:Connect(onCollected)
	task.spawn(function() -- the remote is the server's (Shared/Net): absent until it exists, never an error here
		local ok, r = pcall(Net.get, "Base", "AutoCollected")
		if ok and r then
			r.OnClientEvent:Connect(onAutoCollected)
		end
	end)
	Net.get("Base", "Crate").OnClientEvent:Connect(function(p)
		if typeof(p) == "table" and typeof(p.items) == "table" then
			crateItems = p.items
		end
	end)
	Net.get("Profile", "Changed").OnClientEvent:Connect(function(p)
		if typeof(p) == "table" and typeof(p.rebirths) == "number" then
			myRebirths = p.rebirths
		end
	end)
	-- the SELL tile (Hud tile row) and the "sell" input; until Controllers/Input has the action (M2-07), D-pad down is read here
	task.spawn(function()
		local Hud = uiModule("Hud")
		local t0 = os.clock()
		while Hud and not Hud.root() and os.clock() - t0 < 10 do
			task.wait(0.2)
		end
		if Hud and Hud.tile and Hud.root() then
			sellTile = Hud.tile("sell", N.ui.baseActions.sell, 6, sellOpen)
			if sellTile then
				sellTile.setVisible(false)
			end
			dropTile = Hud.tile("drop", N.ui.baseActions.drop, 7, dropOpen) -- REL-CARRY-2
			if dropTile then
				dropTile.setVisible(false)
			end
		end
	end)
	if type(Input.on) == "function" then
		Input.on("sell", sellOpen)
		Input.on("drop", dropOpen) -- REL-CARRY-2: G / gamepad Y
	else
		UserInputService.InputBegan:Connect(function(input, processed)
			if not processed and input.KeyCode == Enum.KeyCode.DPadDown then
				sellOpen()
			end
		end)
	end
	watchPlots()
	Input.onInteract(function()
		if placeShown then
			requestPlace()
		end
	end)
	call(views.Prompts, "onPress", "place", requestPlace)
	Input.onKindChanged(function(kind)
		if placeShown then
			call(views.Prompts, "show", "place", kind)
		end
	end)
	RunService.RenderStepped:Connect(update)
end

return Base
