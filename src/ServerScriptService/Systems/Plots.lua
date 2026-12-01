--!strict
-- Systems/Plots: the base plots for 8 players and the stand-in second player (brief system 7; m2-contract.md
-- M2-02 S8, S9; vault pattern stand-ins-through-module-seams.md).
--
-- Fill order (base-layout.md, TEAM CALL): 1, 8, 4, 5, 2, 7, 3, 6 (Config.Base.PLOT_FILL_ORDER). `Plots.pick(list)` is
-- the rule. Data/Session (M2-09's file) still assigns real players by itself, lowest PlotId first; it calls
-- `Plots.pick` once its one-line seam lands. With only Plot1 in the
-- place until M3 builds the hub, both give the same plot.
--
-- Who owns a plot, for every wave B system: `Plots.of(player)` (the player's plot, nil when it has none: S8, the
-- caller refuses 'state'), `Plots.ownerOf(plot)` (the real player or stand-in with a profile, or nil),
-- `Plots.byId(plotId)`, `Plots.byUserId(userId)`, `Plots.players()` (real players and stand-ins with a profile).
--
-- The stand-in seam (Studio only; S9: user ids <= 0, memory store only through Session.standIn):
--   Plots.seam.addPlayer(userId, opts?) -> fake   a profile, the next free plot in fill order, a character (an anchored
--                                                 HumanoidRootPart + Humanoid at the plot's spawn)
--   Plots.seam.removePlayer(fake) -> status       the leave path (Session.removeStandIn), the plot freed
--   Plots.seam.moveTo(who, pos)                   puts a stand-in (or a real player's character) at pos, movement
--                                                 checks restarted (a check's teleport, not the player's)
--   Plots.seam.walkTo(who, pos, speed?) -> bool   walks there in Heartbeat steps at `speed` (default the carry speed
--                                                 when carrying, else Config.Carry.WALK): what the movement checks see. Yields.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local TestHooks = require(Shared.TestHooks)
local Session = require(script.Parent.Parent.Data.Session)

local Plots = {}

Plots.FILL_ORDER = Config.Base.PLOT_FILL_ORDER

-- stand-in -> its plot; userId -> stand-in
local standPlots: { [any]: Model } = {}
local standIns: { [number]: any } = {}

function Plots.all(): { Model }
	local out = {}
	local root = workspace:FindFirstChild("Plots")
	if root then
		for _, m in ipairs(root:GetChildren()) do
			if m:IsA("Model") and typeof(m:GetAttribute("PlotId")) == "number" then
				table.insert(out, m)
			end
		end
	end
	return out
end

function Plots.byId(plotId: any): Model?
	if typeof(plotId) ~= "number" then
		return nil
	end
	for _, m in ipairs(Plots.all()) do
		if m:GetAttribute("PlotId") == plotId then
			return m
		end
	end
	return nil
end

-- Pure: the first free plot (OwnerUserId 0) in fill order; plots whose id is not in the order come after, lowest
-- id first. `list` holds plot models or tables { PlotId, OwnerUserId } (the check's fakes).
local function attr(m: any, k: string): any
	if typeof(m) == "Instance" then
		return m:GetAttribute(k)
	end
	return m[k]
end
function Plots.rank(plotId: number): number
	local i = table.find(Plots.FILL_ORDER, plotId)
	return if i then i else #Plots.FILL_ORDER + plotId
end
function Plots.pick(list: { any }): any?
	local best, bestRank = nil, math.huge
	for _, m in ipairs(list) do
		local id = attr(m, "PlotId")
		if typeof(id) == "number" and (attr(m, "OwnerUserId") or 0) == 0 then
			local r = Plots.rank(id)
			if r < bestRank then
				best, bestRank = m, r
			end
		end
	end
	return best
end

function Plots.isStandIn(p: any): boolean
	return type(p) == "table" and standPlots[p] ~= nil
end

-- The plot this player owns now (nil when none: S8).
function Plots.of(player: any): Model?
	local plot = standPlots[player] or (typeof(player) == "Instance" and Session.plot(player)) or nil
	if plot and plot.Parent and plot:GetAttribute("OwnerUserId") == player.UserId then
		return plot
	end
	return nil
end

function Plots.byUserId(userId: any): any?
	if typeof(userId) ~= "number" then
		return nil
	end
	if userId <= 0 then
		return standIns[userId]
	end
	return Players:GetPlayerByUserId(userId)
end

-- The plot's owner if it is in the server with a profile.
function Plots.ownerOf(plot: Model?): any?
	if not plot then
		return nil
	end
	local who = Plots.byUserId(plot:GetAttribute("OwnerUserId"))
	if who and Session.get(who) and Plots.of(who) == plot then
		return who
	end
	return nil
end

-- Real players and stand-ins that have a profile.
function Plots.players(): { any }
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if Session.get(p) then
			table.insert(out, p)
		end
	end
	for _, f in pairs(standIns) do
		if Session.get(f) then
			table.insert(out, f)
		end
	end
	return out
end

function Plots.root(who: any): BasePart?
	local c = who and who.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return nil
	end
	local r = c:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

-- ------------------------------------------------------------------------------------------------ the seam (Studio)
local joinFns: { (any, { [string]: any }) -> () } = {}
local leaveFns: { (any) -> () } = {}
-- Called when a stand-in gets / loses its plot (real players come through Session).
function Plots.onStandIn(joined: (any, { [string]: any }) -> (), left: (any) -> ())
	table.insert(joinFns, joined)
	table.insert(leaveFns, left)
end

Plots.seam = nil :: any
if RunService:IsStudio() then
	local seam = {}

	local function makeCharacter(fake: any, at: CFrame)
		local m = Instance.new("Model")
		m.Name = fake.Name
		local r = Instance.new("Part")
		r.Name = "HumanoidRootPart"
		r.Size = Vector3.new(2, 2, 1)
		r.Anchored = true
		r.CanCollide = false
		r.CanQuery = false
		r.Transparency = 0.5
		r.CFrame = at
		r.Parent = m
		local h = Instance.new("Humanoid")
		h.Parent = m
		m.PrimaryPart = r
		m:SetAttribute("HFB_StandIn", fake.UserId)
		m.Parent = workspace
		return m
	end

	function seam.addPlayer(userId: number, opts: { [string]: any }?): any
		assert(RunService:IsStudio(), "Plots.seam is Studio only")
		assert(typeof(userId) == "number" and userId <= 0 and userId % 1 == 0, "Plots.seam.addPlayer: user id must be an int <= 0 (S9)")
		assert(standIns[userId] == nil, "Plots.seam.addPlayer: stand-in exists")
		local plot = Plots.pick(Plots.all())
		assert(plot, "Plots.seam.addPlayer: no free plot")
		local fake = Session.standIn(userId)
		standIns[userId] = fake
		plot:SetAttribute("OwnerUserId", userId)
		standPlots[fake] = plot
		local sp = plot:FindFirstChild("SpawnPoint")
		local at = if sp and sp:IsA("BasePart") then sp.CFrame + Vector3.new(0, sp.Size.Y / 2 + 3, 0) else plot:GetPivot()
		fake.Character = makeCharacter(fake, at)
		for _, fn in ipairs(joinFns) do
			local ok, err = pcall(fn, fake, opts or {})
			if not ok then
				warn("[HFB] Plots stand-in join fn: " .. tostring(err))
			end
		end
		return fake
	end

	function seam.removePlayer(fake: any): string
		assert(RunService:IsStudio(), "Plots.seam is Studio only")
		if not standPlots[fake] then
			return "none"
		end
		-- M6-SAVE-FIX (A1): the plot is freed after the onLeaving fns and BEFORE the final write, as for a real player
		-- (Session.removeStandIn runs `release` once at that point). The stand-in leave fns run just before it.
		local function release()
			for _, fn in ipairs(leaveFns) do
				pcall(fn, fake)
			end
			local plot = standPlots[fake]
			if plot and plot:GetAttribute("OwnerUserId") == fake.UserId then
				plot:SetAttribute("OwnerUserId", 0)
			end
		end
		local status = Session.removeStandIn(fake, release)
		standPlots[fake] = nil
		standIns[fake.UserId] = nil
		if fake.Character then
			fake.Character:Destroy()
			fake.Character = nil
		end
		return status
	end

	function seam.moveTo(who: any, pos: Vector3)
		local c = who.Character
		if not c then
			return
		end
		local r = c:FindFirstChild("HumanoidRootPart") :: BasePart?
		c:PivotTo(CFrame.new(pos) * (if r then r.CFrame.Rotation else CFrame.identity))
		if r then
			r.AssemblyLinearVelocity = Vector3.zero
		end
		local Carry = require(script.Parent.Carry) :: any
		Carry.resetAnchor(who)
	end

	-- Walks (flat) to pos at `speed` studs/s in Heartbeat steps; false when the character went away.
	-- A real player's root is anchored for the walk, so the client's own physics (it owns its character) cannot
	-- pull it back between the server's steps.
	function seam.walkTo(who: any, pos: Vector3, speed: number?): boolean
		local Carry = require(script.Parent.Carry) :: any
		local root0 = who.Character and who.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local wasAnchored = root0 and root0.Anchored
		if root0 then
			root0.Anchored = true
		end
		local ok = seam._walk(who, pos, speed, Carry)
		if root0 and root0.Parent and not wasAnchored then
			root0.Anchored = false
		end
		return ok
	end
	function seam._walk(who: any, pos: Vector3, speed: number?, Carry: any): boolean
		while true do
			local c = who.Character
			local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not c or not r then
				return false
			end
			local sp = speed or (if Carry.isCarrying(who) then Carry.speed(who) else Config.Carry.WALK)
			local dt = RunService.Heartbeat:Wait()
			local here = r.Position
			local d = Vector3.new(pos.X - here.X, 0, pos.Z - here.Z)
			local stepLen = sp * dt * 0.95
			if d.Magnitude <= stepLen then
				c:PivotTo(CFrame.new(Vector3.new(pos.X, here.Y, pos.Z)) * r.CFrame.Rotation)
				r.AssemblyLinearVelocity = Vector3.zero
				return true
			end
			c:PivotTo(CFrame.new(here + d.Unit * stepLen) * r.CFrame.Rotation)
			r.AssemblyLinearVelocity = Vector3.zero
		end
	end

	-- A point inside the plot (plot-local x across 0..50, y deep 0..92 from the front fence) in world space.
	function seam.plotPoint(plot: Model, x: number, y: number, height: number?): Vector3?
		local Carry = require(script.Parent.Carry) :: any
		local f = Carry.plotFrame(plot)
		if not f then
			return nil
		end
		local p = f.o + f.ex * x + f.ey * y
		return Vector3.new(p.X, height or 3, p.Z)
	end

	seam.standIns = standIns
	Plots.seam = seam
end

-- ------------------------------------------------------------------------------------------------ the name board
-- release-name-board (the manager, 2026-12-01: "should we put the users name on this board?"): the plot's NameBoard part carries the
-- replicated attribute OwnerName = the owner's Roblox DisplayName (already filtered by Roblox), "" while the plot is free. The server is the
-- only writer; Controllers/NameBoards draws it on both faces. No remote. Kept in step with the plot's OwnerUserId (set at join by
-- Data/Session, cleared at release, set and cleared by the stand-in seam), so no caller needs to know about it.
Plots.NAME_ATTR = "OwnerName"
local NAME_MAX = 24 -- a Roblox display name is at most 20; this only bounds a stand-in or a surprise

local function ownerNameOf(plot: Model): string
	local uid = plot:GetAttribute("OwnerUserId")
	if typeof(uid) ~= "number" or uid == 0 then
		return ""
	end
	local who = Plots.byUserId(uid) :: any
	if not who then
		return ""
	end
	local n = if typeof(who) == "Instance" then who.DisplayName else who.DisplayName or who.Name
	if typeof(n) ~= "string" or n == "" then
		n = who.Name
	end
	if typeof(n) ~= "string" then
		return ""
	end
	n = string.gsub(n, "%c", "")
	return string.sub(n, 1, NAME_MAX)
end

local function syncBoard(plot: Model)
	local board = plot:FindFirstChild("NameBoard")
	if board then
		local name = ownerNameOf(plot)
		if board:GetAttribute(Plots.NAME_ATTR) ~= name then
			board:SetAttribute(Plots.NAME_ATTR, name)
		end
	end
end
Plots.syncBoard = syncBoard

local started = false
function Plots.start()
	if started then
		return
	end
	started = true
	local function watch(plot: Instance)
		if not plot:IsA("Model") or typeof(plot:GetAttribute("PlotId")) ~= "number" then
			return
		end
		syncBoard(plot)
		plot:GetAttributeChangedSignal("OwnerUserId"):Connect(function()
			syncBoard(plot)
		end)
		plot.ChildAdded:Connect(function(c)
			if c.Name == "NameBoard" then
				syncBoard(plot)
			end
		end)
	end
	local root = workspace:FindFirstChild("Plots")
	if root then
		for _, plot in ipairs(root:GetChildren()) do
			watch(plot)
		end
		root.ChildAdded:Connect(watch)
	end
end

return Plots
