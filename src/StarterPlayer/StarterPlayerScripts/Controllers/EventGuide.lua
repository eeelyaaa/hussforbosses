--!nonstrict
-- Controllers/EventGuide: the event arrow (M5-EV-1; M4 gap, the manager's "the arrow leads to the event"). While a Titan or a Rare Rush runs
-- (Events.State, the same s2c the banner reads) it aims the world arrow (Controllers/Arrow, owner "event", rank 50: the tutorial's aim, rank
-- 100, always wins) at the Titan (the roamer this client draws: BossVisuals.roamState(roamerId).wanted) or, when the Titan is not drawn here yet
-- or for a Rush, at the gate of the event's zone. It aims only while the player is NOT in a fight and NOT in the tutorial, and clears when the
-- event ends, the Titan is beaten by this player, or the player has found it (within ARRIVE_STUDS of the aim point). Tapping the small event
-- banner (Ui/EventBanner, its button's Activated) aims again, as does a new event. Display only: nothing is sent, nothing is believed.
-- API: EventGuide.start(ctx) (AUTO_START), onState(p), reaim(), snapshot() -> { aiming, kind, zone, resting, why }, step() (one poll; checks),
--   _now (override the clock: function() -> server time), _fightActive / _tutorialActive (override the two guards: function() -> boolean).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net"))
local Config = require(Shared:WaitForChild("Config"))

local EventGuide = { AUTO_START = true }
EventGuide._now = nil
EventGuide._fightActive = nil
EventGuide._tutorialActive = nil

local E = Config.Funnel.EVENT_ARROW
local state = { titan = nil, rush = nil } -- Events.State, clamped
local clock = nil
local aimedKey = nil -- "<kind>:<endsAt>" of the event the arrow now aims at (nil = no aim of ours)
local aimedWhat = nil -- "boss" | "gate": what the aim points at (a change re-sends the aim)
local resting = nil -- the event key the player found (rests until a tap or a new event)
local why = "none"
local lastKind, lastZone = nil, nil
local tapFace, tapConn = nil, nil
local acc = 0
local conns = {}

local function now(): number
	if EventGuide._now then
		return EventGuide._now()
	end
	if clock and type(clock.now) == "function" then
		local ok, v = pcall(clock.now)
		if ok and type(v) == "number" then
			return v
		end
	end
	return workspace:GetServerTimeNow()
end

local function lazy(folder: string, name: string)
	local root = script.Parent.Parent:FindFirstChild(folder)
	local m = root and root:FindFirstChild(name)
	if not m then
		return nil
	end
	local ok, mod = pcall(require, m)
	return if ok and type(mod) == "table" then mod else nil
end

local function arrow()
	return lazy("Controllers", "Arrow")
end

local function fightActive(): boolean
	if EventGuide._fightActive then
		return EventGuide._fightActive()
	end
	local F = lazy("Controllers", "Fight")
	return F ~= nil and type(F.active) == "function" and F.active() ~= nil
end

local function tutorialActive(): boolean
	if EventGuide._tutorialActive then
		return EventGuide._tutorialActive()
	end
	local T = lazy("Controllers", "Tutorial")
	return T ~= nil and type(T.active) == "function" and T.active() == true
end

local function clampEvent(e: any, kind: string): any
	if typeof(e) ~= "table" or typeof(e.zone) ~= "number" or e.zone < 1 or e.zone > 6 or typeof(e.endsAt) ~= "number" then
		return nil
	end
	return { zone = math.floor(e.zone), endsAt = e.endsAt, roamerId = if kind == "titan" and typeof(e.roamerId) == "string" and #e.roamerId <= 10 then e.roamerId else nil }
end

-- The gate of a zone on the lane (structure: Config.Zones.LANE and gateZ), flat on the ground.
local function gatePoint(zone: number): Vector3
	local lane = Config.Zones.LANE
	local axis = Vector3.new(lane.axis.X, 0, lane.axis.Z)
	axis = if axis.Magnitude > 1e-6 then axis.Unit else Vector3.new(0, 0, 1)
	local o = Vector3.new(lane.origin.X, 0, lane.origin.Z)
	local F = Config.Zones.ROAM and Config.Zones.ROAM.FALLBACK_AREA
	local y = if F and typeof(F.GROUND_Y) == "number" then F.GROUND_Y else E.GROUND_Y
	local p = o + axis * Config.Zones.gateZ(zone)
	return Vector3.new(p.X, y, p.Z)
end

-- The event to guide to: the Titan first, then the Rush; nil when none runs (or its end has passed).
local function current(): (string?, any)
	local t = now()
	if state.titan and state.titan.endsAt > t then
		return "titan", state.titan
	end
	if E.RUSH and state.rush and state.rush.endsAt > t then
		return "rush", state.rush
	end
	return nil, nil
end

local function roamerState(id: string?): any
	if not id then
		return nil
	end
	local BV = lazy("Controllers", "BossVisuals")
	if BV and type(BV.roamState) == "function" then
		local ok, st = pcall(BV.roamState, id)
		if ok then
			return st
		end
	end
	return nil
end

-- Where the arrow points now for this event: the Titan's wanted point when drawn here, else its zone's gate.
local function aimPoint(kind: string, ev: any): (Vector3, string, any)
	if kind == "titan" then
		local st = roamerState(ev.roamerId)
		if st and st.wanted then
			return st.wanted, "boss", st
		end
	end
	return gatePoint(ev.zone), "gate", nil
end

local function stopAim(reason: string)
	why = reason
	if aimedKey ~= nil then
		aimedKey, aimedWhat = nil, nil
		local A = arrow()
		if A and type(A.clear) == "function" then
			A.clear(E.OWNER)
		end
	end
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- One poll: decide aim or clear. Cheap (a few table reads); called every POLL_S from the heartbeat accumulator and by checks.
function EventGuide.step()
	local kind, ev = current()
	if not kind then
		resting, lastKind, lastZone = nil, nil, nil
		return stopAim("noEvent")
	end
	local key = ("%s:%d"):format(kind, math.floor(ev.endsAt))
	lastKind, lastZone = kind, ev.zone
	if resting ~= nil and resting ~= key then
		resting = nil -- a new event: lead again
	end
	if tutorialActive() then
		return stopAim("tutorial")
	end
	if fightActive() then
		return stopAim("fight")
	end
	local pos, what, st = aimPoint(kind, ev)
	if st and st.beaten then
		return stopAim("beaten") -- this player already beat the Titan (once per player)
	end
	if resting == key then
		return stopAim("found")
	end
	local char = Players.LocalPlayer and Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and flatDistance(root.Position, pos) <= E.ARRIVE_STUDS then
		resting = key
		return stopAim("found")
	end
	local A = arrow()
	if not A or type(A.aim) ~= "function" then
		return stopAim("noArrow")
	end
	why = what
	if aimedKey == key and aimedWhat == what then
		return -- already aimed (the pos function follows the Titan)
	end
	aimedKey, aimedWhat = key, what
	A.aim({
		owner = E.OWNER,
		name = "event_" .. kind,
		pos = function()
			-- re-read every poll of the arrow: the Titan walks (the gate aim is a fixed point)
			local k2, e2 = current()
			if k2 ~= kind or not e2 then
				return nil
			end
			local p2 = aimPoint(k2, e2)
			return p2
		end,
		lift = if what == "boss" then "boss" else E.GATE_LIFT,
		column = true,
	})
end

-- The banner was tapped (or a patch calls it): lead again even if the player had found it.
function EventGuide.reaim()
	resting = nil
	EventGuide.step()
end

function EventGuide.onState(p)
	if typeof(p) ~= "table" then
		return
	end
	state.titan = clampEvent(p.titan, "titan")
	state.rush = clampEvent(p.rush, "rush")
	EventGuide.step()
end

-- The small banner's button: Ui/EventBanner builds and rebuilds it; found through its snapshot, connected once per button.
local function watchBanner()
	local EB = lazy("Ui", "EventBanner")
	if not EB or type(EB.snapshot) ~= "function" then
		return
	end
	local ok, snap = pcall(EB.snapshot)
	local face = ok and snap and snap.banner and snap.banner.face or nil
	if face == tapFace then
		return
	end
	if tapConn then
		tapConn:Disconnect()
		tapConn = nil
	end
	tapFace = face
	if face and typeof(face) == "Instance" and face:IsA("GuiButton") then
		tapConn = face.Activated:Connect(function()
			EventGuide.reaim()
		end)
	end
end

function EventGuide.snapshot()
	return { aiming = aimedKey ~= nil, key = aimedKey, kind = lastKind, zone = lastZone, resting = resting ~= nil, why = why, bannerWatched = tapFace ~= nil }
end

function EventGuide.start(ctx)
	clock = ctx and ctx.Clock
	task.spawn(function()
		local okN, r = pcall(Net.get, "Events", "State")
		if okN and r then
			table.insert(conns, r.OnClientEvent:Connect(EventGuide.onState))
		end
	end)
	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= E.POLL_S then
			acc = 0
			watchBanner()
			if state.titan or state.rush or aimedKey ~= nil then
				EventGuide.step()
			end
		end
	end))
end

return EventGuide
