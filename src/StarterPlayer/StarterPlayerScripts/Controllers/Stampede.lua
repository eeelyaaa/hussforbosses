--!nonstrict
-- Controllers/Stampede (M75-MOVES, animator-vfx, 2026-12-02; m7.5-contract.md 3.2, spec 3.8): the CLIENT half of the Stampede. The server (Systems/Carry, M75-HZ) writes two Player
-- attributes and nothing else: `Stampede` (true while a zone 7 carry has the pack) and `StampedeLostAt` (the server time of the hit that scattered it). Every client reads them for every
-- player and draws:
--   the pack      small brick Nip Raptors (z7_t1, the real model; the stand-in until M75-SETUP) running behind the carrier in a V (Config.Feel.M75.STAMPEDE.SLOTS), eased towards their slots
--                 (they lag a turn), each running the model's own `walk` at the carrier's speed (BossMoves.walk), standing when the carrier stops. COUNT (3) for the own pack, COUNT_FAR
--                 (2) for another player's; only the own pack and the MAX_PACKS - 1 nearest others within CULL_STUDS of the camera are drawn; models are cloned by BossVisuals.make.
--   speed lines   (own screen only) LINES thin bars sweeping outward from the middle of the screen while the own pack runs; none under Feel's reduced-motion option.
--   the scatter   on `StampedeLostAt` (or the attribute going away right after a recent one): the pack is FLUNG out: each raptor tumbles (the `hitBig` move) along an arc (hop, dist,
--                 a spin) for SCATTER.s seconds and fades. The yelp is Audio's (it reads StampedeLostAt itself).
--   PACK LOST     the words `Names.ui.stampede.packLost` in a world label over the carrier (Ui/WorldLabel: sized in STUDS, so it shrinks with distance and never holds a screen size, on a
--                 clean plate), rising LABEL.rise studs over LABEL.s seconds. Shown to every client that can see it (within LABEL's maxDistance of the camera).
--   when the carry simply ends (placed, DROP, left): the pack stops and fades where it stands (0.4 s); no scatter, no label.
-- Cost: one 4 Hz pick of the packs, one RenderStepped only while a pack exists (<= 7 raptors + the lines), nothing while ZONE7 is off (no attribute is ever written). The models are cheap
-- on triangles only by count: 3,648 each (Nip Raptor), so the own pack is 10.9 k and the worst scene (own + two far packs of 2) 25.5 k; not measured on a phone (UNVERIFIED, M75-PERF).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Skin = require(Shared:WaitForChild("Skin"))
local BossVisuals = require(script.Parent.BossVisuals)
local Clock = require(script.Parent.Clock)

local P = Config.Feel.M75.STAMPEDE
local LocalPlayer = Players.LocalPlayer
local PACK_ID = "z7_t1"

local Stampede = { AUTO_START = true }
local moves = nil -- BossMoves (ctx)
local packs = {} -- player -> { raptors = { { model, pos, yaw, ready } }, state = "run" | "gone", char }
local conns = {} -- player -> { RBXScriptConnection }
local stepConn: RBXScriptConnection? = nil
local lines = nil -- { gui, frames = {} } (the own screen's speed lines)
local labels = {} -- live PACK LOST labels { anchor, t0, gui, text, base }
local stats = { made = 0, scattered = 0, labels = 0, lineFrames = 0 }
Stampede.stats = stats

local function fxFolder(): Instance
	return BossVisuals.fx()
end

local function rootOf(player: Player): (BasePart?, Humanoid?)
	local c = player.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	local h = c and c:FindFirstChildOfClass("Humanoid")
	return (if r and r:IsA("BasePart") then r else nil), h
end

local function floorY(root: BasePart, hum: Humanoid?): number
	return root.Position.Y - (if hum then hum.HipHeight else 2) - root.Size.Y / 2
end

local function reduced(): boolean
	local ok, Feel = pcall(require, script.Parent.Feel)
	if ok and type(Feel) == "table" and type(Feel.options) == "function" then
		local o = Feel.options()
		return o ~= nil and o.reducedMotion == true
	end
	return false
end

-- ------------------------------------------------------------------------------------------------ the pack
local function makeRaptor(): any?
	local m = BossVisuals.make(PACK_ID, P.HEIGHT)
	if not m then
		return nil
	end
	stats.made += 1
	m:SetAttribute("StampedePack", true)
	local r = { model = m, ready = false, pos = nil, yaw = 0 }
	BossVisuals.whenWarm(m, function()
		r.ready = true
	end)
	return r
end

local function destroyRaptor(r)
	if r.model then
		if moves and r.model.Parent then
			pcall(moves.stop, r.model)
		end
		r.model:Destroy()
		r.model = nil
	end
end

local function destroyPack(player: Player)
	local pk = packs[player]
	if pk then
		for _, r in ipairs(pk.raptors) do
			destroyRaptor(r)
		end
		packs[player] = nil
	end
end

local function wantedCount(player: Player): number
	return if player == LocalPlayer then P.COUNT else P.COUNT_FAR
end

-- the carrier's frame: the root flattened to its yaw, on the floor
local function frameOf(root: BasePart, hum: Humanoid?): (CFrame, Vector3)
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	look = if look.Magnitude > 1e-3 then look.Unit else Vector3.new(0, 0, -1)
	local pos = Vector3.new(root.Position.X, floorY(root, hum), root.Position.Z)
	return CFrame.lookAt(pos, pos + look), look
end

local function updatePack(player: Player, pk, dt: number)
	local root, hum = rootOf(player)
	if not root then
		return
	end
	local cf, look = frameOf(root, hum)
	local vel = root.AssemblyLinearVelocity
	local flat = Vector3.new(vel.X, 0, vel.Z)
	local speed = flat.Magnitude
	local heading = if speed > 1 then flat.Unit else look
	local k = 1 - math.exp(-P.FOLLOW_K * dt)
	for i, r in ipairs(pk.raptors) do
		local slot = P.SLOTS[i] or P.SLOTS[#P.SLOTS]
		local target = (cf * CFrame.new(slot[1], 0, slot[2])).Position
		if r.pos == nil then
			r.pos = target
		end
		r.pos = r.pos:Lerp(target, k)
		-- faces its running direction, turning at the carrier's pace (the model's own walk adds the lag)
		local face = if speed > 1 then heading else look
		local at = CFrame.lookAt(r.pos, r.pos + face)
		local m = r.model
		if m and m.Parent then
			if r.ready and moves then
				moves.place(m, at)
				moves.walk(m, if speed >= P.MIN_SPEED then speed else 0, face)
			else
				m:PivotTo(at)
			end
		end
	end
end

-- ------------------------------------------------------------------------------------------------ the scatter and the label
local function packLostText(): string
	local ok, t = pcall(function()
		return Skin.Names.ui.stampede.packLost
	end)
	return if ok and type(t) == "string" then t else ""
end

local function showLabel(at: Vector3)
	local ok, WorldLabel = pcall(require, script.Parent.Parent.Ui.WorldLabel)
	local ok2, Kit = pcall(require, script.Parent.Parent.Ui.Kit)
	if not (ok and ok2) then
		return
	end
	local L = P.LABEL
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - at).Magnitude > 120 then
		return
	end
	local anchor = Instance.new("Part")
	anchor.Name = "PackLostAnchor"
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch, anchor.CastShadow = true, false, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	local base = at + Vector3.new(0, L.lift, 0)
	anchor.CFrame = CFrame.new(base)
	anchor.Parent = fxFolder()
	local gui = WorldLabel.new({ name = "PackLost", adornee = anchor, studsW = L.w, studsH = L.h, maxDistance = 120, parent = anchor })
	local C = Skin.Tokens.colors
	WorldLabel.plate(gui, C.panelGrey, 0.85, C.ink)
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.FontFace = Kit.Font()
	t.TextScaled = true
	t.TextColor3 = C.hussRed
	t.Text = packLostText()
	t.ZIndex = 2
	local st = Instance.new("UIStroke")
	st.Thickness = 2
	st.Color = C.ink
	st.Parent = t
	t.Parent = gui
	stats.labels += 1
	table.insert(labels, { anchor = anchor, t0 = os.clock(), text = t, stroke = st, base = base })
end

local scatters = {} -- { raptors = { { model, from, dir, yaw0 } }, t0 }
local function scatter(player: Player)
	local pk = packs[player]
	local root = rootOf(player)
	local at = root and root.Position or nil
	if pk and pk.state ~= "gone" then
		pk.state = "gone"
		stats.scattered += 1
		local fl = {}
		for i, r in ipairs(pk.raptors) do
			local m = r.model
			if m and m.Parent then
				local from = r.pos or m:GetPivot().Position
				local ang = (i / math.max(#pk.raptors, 1)) * 2 * math.pi + math.random() * 0.6
				table.insert(fl, { model = m, from = from, dir = Vector3.new(math.cos(ang), 0, math.sin(ang)), yaw0 = r.yaw })
				if moves then
					pcall(moves.stop, m)
					pcall(moves.play, m, "hitBig") -- the tumble pose, off its feet
				end
			end
		end
		packs[player] = nil
		table.insert(scatters, { raptors = fl, t0 = os.clock() })
	end
	if at then
		showLabel(at)
	end
end

local function fadeOut(player: Player) -- the carry ended with no hit: the pack stops and fades where it stands
	local pk = packs[player]
	if pk and pk.state ~= "gone" then
		pk.state = "gone"
		packs[player] = nil
		local fl = {}
		for _, r in ipairs(pk.raptors) do
			if r.model and r.model.Parent then
				if moves then
					pcall(moves.walk, r.model, 0, nil)
				end
				table.insert(fl, { model = r.model, from = r.pos or r.model:GetPivot().Position, dir = Vector3.zero, yaw0 = 0, still = true })
			end
		end
		table.insert(scatters, { raptors = fl, t0 = os.clock(), fadeOnly = true })
	end
end

local function setFade(m: Model, a: number)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = a
		end
	end
end

-- ------------------------------------------------------------------------------------------------ the speed lines (own screen)
local function ensureLines()
	if lines then
		return
	end
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return
	end
	local L = P.LINES
	local gui = Instance.new("ScreenGui")
	gui.Name = "HFB_StampedeLines"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 1
	gui.Enabled = false
	local white = Skin.Effects.feel and Skin.Effects.feel.white or Skin.Tokens.colors.white
	local frames = {}
	for i = 1, L.count do
		local f = Instance.new("Frame")
		f.Name = "Line" .. i
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.BackgroundColor3 = white
		f.BorderSizePixel = 0
		f.Size = UDim2.fromScale(L.w, L.h)
		f.Visible = false
		f.Parent = gui
		frames[i] = f
	end
	gui.Parent = pg
	lines = { gui = gui, frames = frames }
	stats.lineFrames = L.count
end

local function stepLines(now: number, on: boolean)
	if not on then
		if lines and lines.gui.Enabled then
			lines.gui.Enabled = false
		end
		return
	end
	ensureLines()
	if not lines then
		return
	end
	local L = P.LINES
	lines.gui.Enabled = true
	for i, f in ipairs(lines.frames) do
		local ph = ((now / L.s) + i / L.count) % 1
		local ang = (i / L.count) * 2 * math.pi + math.floor(now / L.s + i / L.count) * 0.7 -- each sweep a new angle
		local r = 0.32 + 0.3 * ph -- screen fractions from the middle outward
		f.Position = UDim2.fromScale(0.5 + math.cos(ang) * r * 0.9, 0.5 + math.sin(ang) * r)
		f.Rotation = math.deg(ang) + 90
		f.BackgroundTransparency = 1 - L.alpha * math.sin(math.pi * ph)
		f.Visible = true
	end
end

-- ------------------------------------------------------------------------------------------------ the frame
local function step(dt: number)
	local now = os.clock()
	local ownRunning = false
	for player, pk in pairs(packs) do
		if pk.state == "run" then
			updatePack(player, pk, dt)
			if player == LocalPlayer then
				ownRunning = true
			end
		end
	end
	stepLines(now, ownRunning and not reduced())
	local S = P.SCATTER
	for i = #scatters, 1, -1 do
		local sc = scatters[i]
		local u = (now - sc.t0) / (if sc.fadeOnly then 0.4 else S.s)
		if u >= 1 then
			for _, r in ipairs(sc.raptors) do
				if r.model then
					if moves then
						pcall(moves.stop, r.model)
					end
					r.model:Destroy()
				end
			end
			table.remove(scatters, i)
		else
			for _, r in ipairs(sc.raptors) do
				local m = r.model
				if m and m.Parent then
					if sc.fadeOnly then
						setFade(m, math.clamp(u, 0, 1))
					else
						local k = 1 - (1 - u) * (1 - u)
						local hop = math.sin(math.pi * math.min(u * 1.25, 1)) * S.hop
						local pos = r.from + r.dir * (S.dist * k) + Vector3.new(0, hop, 0)
						local yaw = r.yaw0 + math.rad(S.spin) * u
						local at = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
						if moves then
							moves.place(m, at)
						else
							m:PivotTo(at)
						end
						if u > 0.6 then
							setFade(m, (u - 0.6) / 0.4)
						end
					end
				end
			end
		end
	end
	for i = #labels, 1, -1 do
		local lb = labels[i]
		local L = P.LABEL
		local u = (now - lb.t0) / L.s
		if u >= 1 or not lb.anchor.Parent then
			lb.anchor:Destroy()
			table.remove(labels, i)
		else
			lb.anchor.CFrame = CFrame.new(lb.base + Vector3.new(0, L.rise * (1 - (1 - u) * (1 - u)), 0))
			local a = if u > 0.75 then (u - 0.75) / 0.25 else 0
			lb.text.TextTransparency = a
			lb.stroke.Transparency = a
		end
	end
	if next(packs) == nil and #scatters == 0 and #labels == 0 and not (lines and lines.gui.Enabled) and stepConn then
		stepConn:Disconnect()
		stepConn = nil
	end
end

local function ensureStep()
	if not stepConn then
		stepConn = RunService.RenderStepped:Connect(step)
	end
end

-- ------------------------------------------------------------------------------------------------ which packs exist
local function wants(player: Player): boolean
	return player:GetAttribute("Stampede") == true
end

local function pick()
	local cam = workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position or Vector3.zero
	local cands = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if wants(p) and not (packs[p] and packs[p].state == "gone") then
			local root = rootOf(p)
			if root then
				local d = (root.Position - camPos).Magnitude
				if p == LocalPlayer or d <= P.CULL_STUDS then
					table.insert(cands, { p = p, d = if p == LocalPlayer then -1 else d })
				end
			end
		end
	end
	table.sort(cands, function(a, b)
		return a.d < b.d
	end)
	local keep = {}
	for i = 1, math.min(#cands, P.MAX_PACKS) do
		keep[cands[i].p] = true
	end
	for p, pk in pairs(packs) do
		-- a pack whose carrier no longer has the attribute is onStampede's (scatter or fade); only a wanted pack that lost its place (culled, over the limit) goes here
		if not keep[p] and pk.state == "run" and wants(p) then
			destroyPack(p)
		end
	end
	for p in pairs(keep) do
		local pk = packs[p]
		if not pk then
			pk = { raptors = {}, state = "run" }
			packs[p] = pk
		end
		while #pk.raptors < wantedCount(p) do
			local r = makeRaptor()
			if not r then
				break -- no template yet (it arrives later): the next pick tries again
			end
			table.insert(pk.raptors, r)
		end
	end
	if next(packs) ~= nil then
		ensureStep()
	end
end

local function onLost(player: Player)
	local v = player:GetAttribute("StampedeLostAt")
	if typeof(v) ~= "number" then
		return
	end
	if Clock.now() - v > 5 then
		return -- an old value seen at join, not a scatter now
	end
	scatter(player)
	ensureStep()
end

local function onStampede(player: Player)
	if wants(player) then
		pcall(pick) -- build the pack at once
		return
	end
	-- the pack is over: a hit's scatter (StampedeLostAt just set, in either order) or a quiet end
	task.delay(0.15, function()
		local pk = packs[player]
		if not pk or pk.state == "gone" then
			return
		end
		local lost = player:GetAttribute("StampedeLostAt")
		if typeof(lost) == "number" and Clock.now() - lost < 3 then
			scatter(player)
		else
			fadeOut(player)
		end
		ensureStep()
	end)
end

local function watch(player: Player)
	if conns[player] then
		return
	end
	conns[player] = {
		player:GetAttributeChangedSignal("Stampede"):Connect(function()
			onStampede(player)
		end),
		player:GetAttributeChangedSignal("StampedeLostAt"):Connect(function()
			onLost(player)
		end),
	}
	if wants(player) then
		pcall(pick)
	end
end

local function unwatch(player: Player)
	for _, c in ipairs(conns[player] or {}) do
		c:Disconnect()
	end
	conns[player] = nil
	destroyPack(player)
end

-- For checks: the packs drawn { [userId] = { state, raptors, models } }
function Stampede.snapshot()
	local out = {}
	for p, pk in pairs(packs) do
		local ms = {}
		for _, r in ipairs(pk.raptors) do
			if r.model then
				table.insert(ms, r.model)
			end
		end
		out[p.UserId] = { state = pk.state, raptors = #pk.raptors, models = ms }
	end
	return out, #scatters, #labels
end

function Stampede.start(ctx)
	moves = ctx and ctx.BossMoves
	for _, p in ipairs(Players:GetPlayers()) do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(unwatch)
	-- the 4 Hz pick (it only does work while some player has the attribute: a table walk of the players otherwise)
	task.spawn(function()
		while true do
			task.wait(0.25)
			local ok, err = pcall(pick)
			if not ok then
				warn("[HFB] Stampede pick: " .. tostring(err))
			end
		end
	end)
end

return Stampede
