--!nonstrict
-- Controllers/PandaMoves (M75-MOVES, animator-vfx, 2026-12-02; m7.5-contract.md 5): the red panda Rascal Ringtail's client moves. Cosmetic only: the server (Systems/RedPanda, M75-PANDA)
-- owns the collect and never reads anything from here. Every client draws the placed pandas it can see (Controllers/Base clones them with BossVisuals.make into HFB_ClientFx and tags the
-- clone CreatureId = "sp_scrap"; this module finds them there, as the checks do) and plays, from the moves in Shared/Moves/sig/sp_scrap.lua:
--   BIG SCARY    every SCARY_EVERY_S (14 s) on each panda within SCARY_RANGE of the camera, on its own phase: rears, wobbles, tips over, springs up (Moves "bigScary"; Audio hears the move
--                start through BossMoves.onMove, Config.Audio.M75.PANDA.SCARY_MOVES). Never while it is busy (dash, shadow-box) or carried.
--   THE DASH     the owner's Player attribute PandaRun = "<spotIndex>:<server time>" (written by the server the moment it picks a pad; it collects Config.Specials.ROWS.sp_scrap.dashS
--                = 0.6 s later): the panda drops to all fours (Moves "dash" loop) and runs from its spot to the pad's edge (STOP_SHORT studs short of its middle), arriving at
--                the collect; there it SLAPS the pad (Moves "slap", impact 0.18 s) and, BACK_AFTER_SLAP_S after the collect, dashes home (DASH_BACK_S) and goes back to its
--                halfIdle. A pad that is the panda's own: no dash, only the slap.
--   SHADOW-BOX   when the avatar wins a fight (Feel's `bossDefeated`) within BOX_RANGE of the OWN panda: the shadow-box move once (never twice inside BOX_GAP_S).
-- Cost: a 2 Hz scan of the client folder (a few children), one RenderStepped only while a dash runs, nothing while RED_PANDA is off (no panda is ever placed, no attribute written).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local BossVisuals = require(script.Parent.BossVisuals)
local Clock = require(script.Parent.Clock)

local PD = Config.Feel.M75.PANDA
local LocalPlayer = Players.LocalPlayer
local PANDA_ID = "sp_scrap"
local ATTR = "PandaRun"

local PandaMoves = { AUTO_START = true }
local moves = nil -- BossMoves (ctx)
local Base = nil -- Controllers/Base (plots), required lazily
local pandas = {} -- model -> { nextScary, home = { plotId, spot, owner, cf, pad }? }
local conns = {}
local lastBox = -1e9
PandaMoves.stats = { scary = 0, dashes = 0, slaps = 0, boxes = 0 }

local function dashS(): number
	local ok, v = pcall(function()
		return Config.Specials.ROWS.sp_scrap.dashS
	end)
	return if ok and typeof(v) == "number" then v else 0.6
end

local function plotsFolder(): Instance?
	return workspace:FindFirstChild("Plots") -- stream-ok: re-read on every PandaRun / defeat event, never cached
end

local function baseModule()
	if Base == nil then
		local ok, m = pcall(require, script.Parent.Base)
		Base = if ok and type(m) == "table" then m else false
	end
	return Base or nil
end

-- A placed boss stands on `spot` facing its cash pad (Controllers/Base.standOn)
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

-- the plot (id, model, owner's userId) of an owner, and the placed panda's spot index on it (the spot nearest the model, within 6 studs)
local function plotOfOwner(userId: number): (number?, Instance?)
	local folder, B = plotsFolder(), baseModule()
	if not (folder and B and type(B.plot) == "function") then
		return nil, nil
	end
	for _, child in ipairs(folder:GetChildren()) do
		local id = tonumber(string.match(child.Name, "^Plot(%d+)$"))
		local pl = id and B.plot(id)
		if pl and pl.owner == userId then
			return id, child
		end
	end
	return nil, nil
end

local function homeOf(model: Model): (number?, number?, Instance?, number?)
	local folder = plotsFolder()
	local B = baseModule()
	if not (folder and B) then
		return nil
	end
	local at = model:GetPivot().Position
	for _, plot in ipairs(folder:GetChildren()) do
		local id = tonumber(string.match(plot.Name, "^Plot(%d+)$"))
		local pl = id and B.plot(id)
		if pl then
			for _, part in ipairs(plot:GetChildren()) do
				local i = tonumber(string.match(part.Name, "^Spot_(%d+)$"))
				if i and part:IsA("BasePart") then
					local d = Vector3.new(part.Position.X - at.X, 0, part.Position.Z - at.Z).Magnitude
					if d < 6 then
						return id, i, plot, pl.owner
					end
				end
			end
		end
	end
	return nil
end

local function busy(model: Model): boolean
	return model:GetAttribute("PandaBusy") == true or model:GetAttribute("CarriedBy") ~= nil or model:GetAttribute("OtherCarryUid") ~= nil
		or model:GetAttribute("CarryHidden") == true
end

-- ------------------------------------------------------------------------------------------------ the dash
local running = {} -- model -> true

local function runDash(model: Model, plot: Instance, homeSpot: number, targetSpot: number, remaining: number)
	local spot = plot:FindFirstChild("Spot_" .. homeSpot)
	local homePad = plot:FindFirstChild("CashPad_" .. homeSpot)
	local tPad = plot:FindFirstChild("CashPad_" .. targetSpot)
	if not (spot and spot:IsA("BasePart") and tPad and tPad:IsA("BasePart") and moves) then
		return
	end
	local home = standOn(spot, homePad :: BasePart?)
	local homePos = home.Position
	-- the stop: on the pad's top, STOP_SHORT studs short of its middle on the home side (the paws land on the pad, the body stays outside it)
	local top = tPad.Position + Vector3.new(0, tPad.Size.Y / 2, 0)
	local toHome = Vector3.new(homePos.X - top.X, 0, homePos.Z - top.Z)
	local own = targetSpot == homeSpot -- the panda's own pad: no dash, the slap in place
	local stop = if own then homePos else top + (if toHome.Magnitude > 0.1 then toHome.Unit else Vector3.new(0, 0, 1)) * PD.STOP_SHORT
	local faceTarget = Vector3.new(top.X - stop.X, 0, top.Z - stop.Z)
	faceTarget = if faceTarget.Magnitude > 0.1 then faceTarget.Unit else (home.LookVector)
	local goTo = CFrame.lookAt(stop, stop + faceTarget)
	running[model] = true
	model:SetAttribute("PandaBusy", true)
	PandaMoves.stats.dashes += 1
	local conn
	local function finish()
		if conn then
			conn:Disconnect()
		end
		running[model] = nil
		if model.Parent then
			model:SetAttribute("PandaBusy", nil)
			moves.place(model, home)
			moves.loop(model, "halfIdle", { crossfade = true })
		end
	end
	task.spawn(function()
		local function legTo(from: Vector3, toCF: CFrame, seconds: number, loopName: string?)
			if not model.Parent then
				return false
			end
			if loopName then
				moves.loop(model, loopName, { crossfade = true })
			end
			local t0 = os.clock()
			local dir = Vector3.new(toCF.Position.X - from.X, 0, toCF.Position.Z - from.Z)
			local face = if dir.Magnitude > 0.1 then dir.Unit else toCF.LookVector
			while model.Parent do
				local u = math.clamp((os.clock() - t0) / math.max(seconds, 0.05), 0, 1)
				local e = u * u * (3 - 2 * u)
				local p = from:Lerp(toCF.Position, e)
				moves.place(model, CFrame.lookAt(p, p + face))
				if u >= 1 then
					break
				end
				RunService.RenderStepped:Wait()
			end
			return model.Parent ~= nil
		end
		local ok = true
		if own then
			moves.loop(model, "halfIdle", { crossfade = true })
			task.wait(math.max(remaining, 0))
		else
			ok = legTo(homePos, goTo, math.max(remaining, 0.25), "dash")
			if ok then
				moves.place(model, goTo)
				moves.loop(model, "halfIdle", { crossfade = true })
			end
		end
		if ok and model.Parent then
			PandaMoves.stats.slaps += 1
			moves.play(model, "slap")
			task.wait(0.4 + PD.BACK_AFTER_SLAP_S) -- the slap (0.4 s) and the beat after the collect
			if not own and model.Parent then
				legTo(stop, home, PD.DASH_BACK_S, "dash")
			end
		end
		finish()
	end)
end

local function onRun(player: Player)
	local v = player:GetAttribute(ATTR)
	if typeof(v) ~= "string" then
		return
	end
	local spotS, timeS = string.match(v, "^(%d+):([%d%.]+)$")
	local spot, t = tonumber(spotS), tonumber(timeS)
	if not (spot and t) then
		return
	end
	local remaining = dashS() - (Clock.now() - t)
	if remaining < -1 then
		return -- an old value seen at join
	end
	local plotId, plot = plotOfOwner(player.UserId)
	if not (plotId and plot) then
		return
	end
	-- the owner's placed panda: the one standing nearest one of the plot's spots (several plots draw pandas: the plot's own)
	for model in pairs(pandas) do
		if model.Parent and not running[model] and not busy(model) then
			local id, home, pl = homeOf(model)
			if id == plotId and home and pl then
				runDash(model, plot, home, spot, remaining)
				return
			end
		end
	end
end

-- ------------------------------------------------------------------------------------------------ the scan, Big Scary, the shadow-box
local function scan()
	local folder = BossVisuals.fx()
	local seen = {}
	for _, m in ipairs(folder:GetChildren()) do
		if m:IsA("Model") and m:GetAttribute("CreatureId") == PANDA_ID then
			seen[m] = true
			if not pandas[m] then
				pandas[m] = { nextScary = os.clock() + math.random() * PD.SCARY_EVERY_S }
			end
		end
	end
	for m in pairs(pandas) do
		if not seen[m] then
			pandas[m] = nil
			running[m] = nil
		end
	end
end

local function scaryTick()
	local cam = workspace.CurrentCamera
	local now = os.clock()
	for m, e in pairs(pandas) do
		if now >= e.nextScary then
			e.nextScary = now + PD.SCARY_EVERY_S
			if m.Parent and not busy(m) and cam and (m:GetPivot().Position - cam.CFrame.Position).Magnitude <= PD.SCARY_RANGE and moves then
				PandaMoves.stats.scary += 1
				moves.play(m, "bigScary")
			end
		end
	end
end

local function shadowBox()
	local now = os.clock()
	if now - lastBox < PD.BOX_GAP_S then
		return
	end
	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (root and moves) then
		return
	end
	local myPlot = plotOfOwner(LocalPlayer.UserId)
	for m in pairs(pandas) do
		if m.Parent and not busy(m) then
			local id = homeOf(m)
			if id ~= nil and id == myPlot and (m:GetPivot().Position - root.Position).Magnitude <= PD.BOX_RANGE then
				lastBox = now
				PandaMoves.stats.boxes += 1
				moves.play(m, "shadowBox")
				return
			end
		end
	end
end

function PandaMoves.start(ctx)
	moves = ctx and ctx.BossMoves
	local function watch(p: Player)
		if conns[p] then
			return
		end
		conns[p] = p:GetAttributeChangedSignal(ATTR):Connect(function()
			local ok, err = pcall(onRun, p)
			if not ok then
				warn("[HFB] PandaMoves run: " .. tostring(err))
			end
		end)
	end
	for _, p in ipairs(Players:GetPlayers()) do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(p)
		if conns[p] then
			conns[p]:Disconnect()
			conns[p] = nil
		end
	end)
	-- the shadow-box on a win: Feel's own event (Feel.play("bossDefeated") fires it for the avatar's win)
	local okF, Feel = pcall(require, script.Parent.Feel)
	if okF and type(Feel) == "table" and type(Feel.onEvent) == "function" then
		Feel.onEvent(function(name)
			if name == "bossDefeated" then
				pcall(shadowBox)
			end
		end)
	end
	task.spawn(function()
		while true do
			task.wait(0.5)
			local ok, err = pcall(function()
				scan()
				scaryTick()
			end)
			if not ok then
				warn("[HFB] PandaMoves scan: " .. tostring(err))
			end
		end
	end)
end

-- For checks: the pandas seen, and a forced run / scary / box (Studio checks: no server collects there)
function PandaMoves.seen(): number
	local n = 0
	for _ in pairs(pandas) do
		n += 1
	end
	return n
end
function PandaMoves._run(player: Player)
	onRun(player)
end
function PandaMoves._scan()
	scan()
end
function PandaMoves._box()
	shadowBox()
end

return PandaMoves
