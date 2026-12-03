--!strict
-- Systems/Hazards: the server's hit test for the six zone hazards (brief system 6; m1-contract.md B, E, L;
-- m2-contract.md C, C2). Nothing moves on the server: each hazard's shape is Shared/Hazards' pure function of
-- Zones.now() (server time + the ClockOffset hook); clients animate the models from the same functions and the
-- Zones.Clock they receive. No per-frame position crosses the network.
--
-- Each Heartbeat step the server tests every character against every hazard whose band it stands in:
--   * a carrier a hazard hits (Shared/Hazards.hitsId, tolerance in the player's favour): Carry.drop (a fight carry's
--     boss lies where the carrier stood; any other carry ends the way Systems/Carry says, [M2-02 M8]) and the carrier
--     is pushed back DROP_PUSH studs along the lane, away from the volume that hit (TEAM CALL M1-11d), no stun;
--   * anyone else a hazard hits: a small push (brief "a small push only"), at most once per PUSH_COOLDOWN_S.
-- REL-HAZ-1: after any hit (drop or push, the LogForce hook's included) the player is not hit again for
-- Config.Hazards.HIT_COOLDOWN_S: one pass of a hazard = one hit, and a forced hit cannot repeat every step.
-- The 0.6 s warning (Config.Hazards.WARN_S) is the client's look, not a server rule.
-- Hook LogForce (config, Studio only; M2-11 widens it from the log to all six hazards): "hit" = every character
-- inside a hazard's band is hit now; "clear" = no hazard reaches anyone.
-- M7 CARRY_STACK (scripter E, W2): a hit on a carrier of 2 or 3 is still ONE Carry.drop call, which drops the whole stack (the manager:
-- "hazards drop whole stack"); one push, one HazardHit (carryingTier = the top boss), one cooldown. The tolerance reads Carry.speed,
-- which the count does not change.
-- M7.5 (M75-HZ): hazard 7, Big Stomp, joins the same step and the same rules (drop, DROP_PUSH, GRAB_S, cooldown, one HazardHit with
-- zone = 7) only while registered (see watchStomp). Hook StompForce: "hit" / "clear" for hazard 7 alone. A hit on a Stampede carrier
-- ends the pack (Carry.drop why "hazard" -> lost), in Systems/Carry.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Analytics = require(script.Parent.Analytics) -- AN-1 (G14)
local Ids = require(Shared.Ids)
local TestHooks = require(Shared.TestHooks)
local SharedHazards = require(Shared.Hazards)
local Zones = require(script.Parent.Zones)
local Bag = require(script.Parent.Bag)
local Carry = require(script.Parent.Carry)

local Hazards = {}

local tracks: { [number]: SharedHazards.Track } = {}
local lastPush: { [Player]: number } = {}

Hazards.stats = { hits = {} :: { any }, pushes = 0 }

function Hazards.track(hazardId: number): SharedHazards.Track?
	return tracks[hazardId]
end

-- M7.5 Big Stomp (M75-HZ; m7.5-contract.md 3.1; TEAM CALL M75-CT-8). Hazard 7 is registered ONLY while its model is a descendant of
-- Workspace AND Config.Zones.isLive(7) (ZONE7 on): GetTagged also returns the parked copy in ServerStorage.FlagWorld.ZONE7, and FlagWorld
-- moves that same instance in and out (no tag Added fires), so every watched model re-checks on AncestryChanged and on a ZONE7 flip.
-- With ZONE7 off nothing is registered, no attribute is written and the step below is the six hazards' exactly.
local STOMP_ID = SharedHazards.STOMP_ID
local stompModels: { [Instance]: RBXScriptConnection } = {}

local function stompLive(model: Instance): boolean
	return model:IsDescendantOf(workspace) and model:GetAttribute("HazardId") == STOMP_ID and Config.Zones.isLive(STOMP_ID)
end

local function refreshStomp()
	local pick: Instance? = nil
	for m in pairs(stompModels) do
		if stompLive(m) then
			pick = m
			break
		end
	end
	if not pick then
		tracks[STOMP_ID] = nil
		return
	end
	local model = pick :: Instance
	if typeof(model:GetAttribute("TrackHome")) ~= "CFrame" then
		if not model:IsA("Model") then
			tracks[STOMP_ID] = nil
			return
		end
		model:SetAttribute("TrackHome", (model :: Model):GetPivot()) -- the builder sets it; a stand-in may not
	end
	tracks[STOMP_ID] = SharedHazards.trackOf(model)
end

local function watchStomp(model: Instance)
	if stompModels[model] == nil then
		stompModels[model] = model.AncestryChanged:Connect(refreshStomp)
	end
	refreshStomp()
end

local function unwatchStomp(model: Instance)
	local conn = stompModels[model]
	if conn then
		conn:Disconnect()
		stompModels[model] = nil
	end
	refreshStomp()
end

-- HFB_StompForce (Studio): "hit" | "clear" | nil, hazard 7 only. pcall: the HOOKS row is scripter A's line (unknown = unset).
local function stompForce(): any
	local ok, v = pcall(TestHooks.get, "StompForce")
	return if ok then v else nil
end

local function register(model: Instance)
	local id = model:GetAttribute("HazardId")
	if id == STOMP_ID then
		watchStomp(model)
		return
	end
	if typeof(id) ~= "number" or not table.find(SharedHazards.IDS, id) then
		return
	end
	if typeof(model:GetAttribute("TrackHome")) ~= "CFrame" then
		if not model:IsA("Model") then
			return
		end
		-- the rest pose as built, stamped once so clients never read their own animated pivot
		model:SetAttribute("TrackHome", (model :: Model):GetPivot())
	end
	tracks[id] = SharedHazards.trackOf(model) :: SharedHazards.Track
end

-- Moves the character `dist` studs along the lane, away from `fromL` (the hitting volume's along offset), flat,
-- keeping rotation and height and staying inside the lane's walls.
local function push(player: Player, track: SharedHazards.Track, fromL: number, dist: number)
	local r = Bag.root(player)
	local ch = player.Character
	if not r or not ch then
		return
	end
	local side = (r.Position - track.home.Position):Dot(track.along) - fromL
	local dir = if side >= 0 then track.along else -track.along
	local target = r.Position + dir * dist
	local across = (target - track.home.Position):Dot(track.across)
	local lim = track.laneWidth / 2 - SharedHazards.BODY_RADIUS
	if math.abs(across) > lim then
		target -= track.across * (across - math.clamp(across, -lim, lim))
	end
	ch:PivotTo(CFrame.new(target) * r.CFrame.Rotation)
	r.AssemblyLinearVelocity = Vector3.zero
	Carry.resetAnchor(player)
end

local function record(e: any)
	table.insert(Hazards.stats.hits, e)
	if #Hazards.stats.hits > 100 then
		table.remove(Hazards.stats.hits, 1)
	end
end

local function step()
	if next(tracks) == nil then
		return
	end
	local force = TestHooks.get("LogForce")
	if force == "clear" then
		return
	end
	local t = Zones.now()
	local clock = os.clock()
	local hitCd = Config.Hazards.HIT_COOLDOWN_S or 0
	local sForce = if tracks[STOMP_ID] then stompForce() else nil -- M7.5: read only while the stomp is registered
	local logForce = force
	for _, player in ipairs(Players:GetPlayers()) do
		local r = Bag.root(player)
		if r and clock - (lastPush[player] or -math.huge) >= hitCd then -- REL-HAZ-1: one pass = one hit
			local pos = r.Position
			for id, track in pairs(tracks) do
				-- M7.5: StompForce overrides hazard 7 only ("clear" skips it, "hit" forces it); LogForce still covers all
				force = if id == STOMP_ID and sForce == "hit" then "hit" else logForce
				if id == STOMP_ID and sForce == "clear" then
					continue
				end
				if SharedHazards.inStripId(id, track, pos) then
					local hit, vol
					if force == "hit" then
						hit, vol = true, nil
					else
						-- M3-F6-1 (D 3.1): the slack scales with this player's carry speed
						-- REL75-HAZ-1 (the manager, 2026-12-03: "all hazards should work as before and break apart a stampede"): a pack carrier's
						-- slack is the one of their carry speed WITHOUT the pack (Carry.plainSpeed), so every hazard hits them as before;
						-- Config.Hazards.PACK_TOL_FROM_PLAIN = false gives the old rule (the slack grows with the Stampede's speed)
						local sp = if (Config.Hazards :: any).PACK_TOL_FROM_PLAIN == true and Carry.stampede(player) then Carry.plainSpeed(player) else Carry.speed(player)
						local tol = Config.Hazards.toleranceFor(sp)
						if id == STOMP_ID then
							-- M75-SEC L2 (TEAM CALL M75-HZ-5): the pack cannot make its own carrier unstompable
							tol = math.min(tol, (Config.Hazards.STOMP :: any).tol_max or math.huge)
						end
						hit, vol = SharedHazards.hitsId(id, track, pos, t, tol)
					end
					if hit then
						local fromL = if vol then vol.l else 0
						if Carry.isCarrying(player) then
							local ground = Vector3.new(pos.X, pos.Y - SharedHazards.ROOT_TO_FEET, pos.Z)
							local carried = Carry.get(player)
							local count = Carry.count(player) -- M7 CARRY_STACK: ONE drop for the whole stack (Carry.drop drops all); HazardHit once
							if Carry.drop(player, ground, "hazard") then
								local _, ht = Ids.parseCreature(carried and carried.creatureId) -- AN-1: HazardHit (zone = the hazard's id, carrying tier)
								Analytics.custom(player, "HazardHit", 1, { zone = id, carryingTier = ht })
								record({ userId = player.UserId, hazardId = id, at = t, pos = pos, forced = force == "hit", carrying = true, count = count })
								push(player, track, fromL, Config.Carry.DROP_PUSH)
								lastPush[player] = clock
							end
						elseif clock - (lastPush[player] or -math.huge) >= Config.Hazards.PUSH_COOLDOWN_S and force ~= "hit" then
							Hazards.stats.pushes += 1
							record({ userId = player.UserId, hazardId = id, at = t, pos = pos, forced = false, carrying = false })
							push(player, track, fromL, Config.Hazards.SMALL_PUSH)
							lastPush[player] = clock
						end
						break -- one hazard per player per step
					end
				end
			end
		end
	end
end

function Hazards.start()
	for _, m in ipairs(CollectionService:GetTagged("HFB_Hazard")) do
		register(m)
	end
	CollectionService:GetInstanceAddedSignal("HFB_Hazard"):Connect(register)
	CollectionService:GetInstanceRemovedSignal("HFB_Hazard"):Connect(function(m)
		local id = m:GetAttribute("HazardId")
		if stompModels[m] ~= nil then
			unwatchStomp(m) -- M7.5: another watched stomp model may still be live
			return
		end
		if typeof(id) == "number" and tracks[id] then
			-- another model with the same id may still be in the world
			tracks[id] = nil
			for _, o in ipairs(CollectionService:GetTagged("HFB_Hazard")) do
				if o ~= m and o:GetAttribute("HazardId") == id then
					register(o)
				end
			end
		end
	end)
	local missing = {}
	for _, id in ipairs(SharedHazards.IDS) do
		if not tracks[id] then
			table.insert(missing, tostring(id))
		end
	end
	if #missing > 0 then
		-- not a warning: the place may be a slice without every zone (studio/BuildHazards.lua adds 2..6)
		print("[HFB] Hazards: no hazard model for id " .. table.concat(missing, ", ") .. " (tag HFB_Hazard)")
	end
	-- M7.5: a ZONE7 flip (Studio hook only; Live never flips) re-checks hazard 7 (FlagWorld moves the model in its own listener too)
	Config.Features.onChanged(function(name: string)
		if name == Config.Zones.ZONE7_FLAG then
			refreshStomp()
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		lastPush[p] = nil
	end)
	RunService.Heartbeat:Connect(step)
end

return Hazards
