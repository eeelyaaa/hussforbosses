if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- StompPlay (M75-HZ, scripter B, 2026-12-02; m7.5-contract.md 3.1; evidence team/verification/m75-hazard-stampede.md). PLAY MODE on the
-- stand-in profile, installed by checks/StompInstall.lua as ServerStorage.TmpChecks.StompPlay; one fresh play session:
--   require(game.ServerStorage.TmpChecks.StandIn)(); require(game.ServerStorage.TmpChecks.StompPlay)({ phase = "a" })
--   a  REGISTER: hazard 7 registered only while its model is in Workspace AND ZONE7 is on (flag off with the model in Workspace: none;
--      model in ServerStorage with the flag on: none; flip and move back: registered again); flag off = no hit in a down print
--   b  HITS: a carrier on print 2 is hit only while the foot is down (server's Zones.now() phase), dropped as every hazard (dropped, same
--      uid, GRAB_S 8 s, pushed DROP_PUSH 6 along the lane, one HazardHit record with hazardId 7, one cooldown); the clear stretches beside
--      the prints are never hit over a whole cycle; StompForce clear (never) / hit (at once in the band); the client probe's reports
--      (HFB_StompProbe: Clock.now() and Controllers/Hazards.stompSnapshot()) agree with the server's clock and the phase function
-- Uses the builder's Hazard_7 when it exists (moved by FlagWorld on a flip), else a stand-in model `_HZ7Stand` (+ a floor `_HZ7Floor`
-- when zone 7 has no floor) that this check creates and destroys.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Carry, Hazards, Zones = L.Config, L.Carry, L.Hazards, L.Zones
local SH = L.SH
local CS = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local s = L.s

local ctx = L.begin("StompPlay", ARGS)
local p = ctx.p
L.rootY(ctx)
local S = Config.Hazards.STOMP
local ID = SH.STOMP_ID
local CZ = Config.Zones
local Z7 = #CZ.Z7.ZONE_MIX

-- ---------------------------------------------------------------- the model (real or stand-in) and a floor
local laneTop = (Hazards.track(6) and Hazards.track(6).home.Position.Y) or 0.2
local HOME = Vector3.new(CZ.LANE.origin.X, laneTop, CZ.gateZ(Z7) + SH.THROAT_LEN / 2)
local real, stand, floor
for _, m in ipairs(CS:GetTagged("HFB_Hazard")) do
	if m:GetAttribute("HazardId") == ID and m.Name ~= "_HZ7Stand" then real = m end
end
local function part(parent, name, size, pos, attrs)
	local q = Instance.new("Part")
	q.Name, q.Size, q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch = name, size, true, false, false, false
	q.CFrame = CFrame.new(pos)
	for k, v in pairs(attrs or {}) do q:SetAttribute(k, v) end
	q.Parent = parent
	return q
end
local model = real
if not real then
	stand = Instance.new("Model")
	stand.Name = "_HZ7Stand"
	stand:SetAttribute("HazardId", ID)
	stand:SetAttribute("TrackHome", CFrame.new(HOME))
	stand:SetAttribute("LaneWidth", SH.LANE_WIDTH)
	local tr = SH.makeTrack(CFrame.new(HOME))
	for k = 1, S.prints do
		local c = HOME + tr.across * S.ACROSS[k] + tr.along * S.ALONG[k]
		part(stand, "Print_" .. k, Vector3.new(S.print_across, 0.3, S.print_along), c + Vector3.new(0, 0.17, 0), { Print = k, Across = S.ACROSS[k], Along = S.ALONG[k] })
		part(stand, "Shadow_" .. k, Vector3.new(S.print_across, 0.1, S.print_along), c + Vector3.new(0, 0.37, 0))
		part(stand, "Foot_" .. k, Vector3.new(S.print_across - 1, S.foot_h, S.print_along - 1), c + Vector3.new(0, 0.32 + S.up_y + S.foot_h / 2, 0))
	end
	part(stand, "Leg", Vector3.new(6, 20, 6), HOME + Vector3.new(0, 60, 0))
	CS:AddTag(stand, "HFB_Hazard")
	stand.Parent = ServerStorage
	model = stand
end
do
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { ctx.char, model }
	local hit = workspace:Raycast(HOME + Vector3.new(0, 20, -4), Vector3.new(0, -40, 0), rp)
	if not hit or math.abs(hit.Position.Y - laneTop) > 1 then
		floor = Instance.new("Part")
		floor.Name, floor.Anchored, floor.Size = "_HZ7Floor", true, Vector3.new(130, 2, 216)
		floor.CFrame = CFrame.new(HOME.X, laneTop - 1, CZ.gateZ(Z7) + 105)
		floor.Parent = workspace
	end
end
L.note(ctx, ("model %s, floor %s, lane top %s"):format(real and real:GetFullName() or "stand-in _HZ7Stand", floor and "stand-in" or "the world's", s(laneTop)))

local function flag(v) L.hook(ctx, "Flag_ZONE7", v) end
local function inWorld(on)
	if stand then stand.Parent = if on then workspace else ServerStorage end
end
local function clearCarry() if Carry.get(p) then Carry.lose(p, "check") end; task.wait(0.05) end
local function rootAt(a, l) local tr = SH.makeTrack(CFrame.new(HOME)); return HOME + tr.across * a + tr.along * l + Vector3.yAxis * L.rootY(ctx) end
local YARD = Vector3.new(206, 0.2 + L.rootY(ctx), 180)
local function hits7() local n = 0; for _, h in ipairs(Hazards.stats.hits) do if h.hazardId == ID then n += 1 end end; return n end
-- stand at (a, l) of the throat (re-placed each Heartbeat) for up to `secs`, until `until_` says yes
local function hold(a, l, secs, until_)
	local t0 = os.clock()
	while os.clock() - t0 < secs do
		L.tp(ctx, rootAt(a, l))
		RunService.Heartbeat:Wait()
		if until_ and until_() then return true end
	end
	return false
end

if ctx.phase == "a" then
	-- 1 flag on, model parked (stand-in in ServerStorage; the real one per FlagWorld)
	flag("on")
	task.wait(0.3)
	if stand then
		L.check(ctx, "a1 ZONE7 on, model in ServerStorage (the parked copy GetTagged still returns): hazard 7 NOT registered", Hazards.track(ID) == nil)
		inWorld(true)
		task.wait(0.1)
	end
	local tr = L.waitFor(function() return Hazards.track(ID) end, 2)
	L.check(ctx, "a2 ZONE7 on, model in Workspace: hazard 7 registered, track home (206, lane top, 1451)", tr ~= nil and L.flat(tr.home.Position, HOME) < 0.05 and math.abs(tr.home.Position.Y - laneTop) < 0.6, tr and tostring(tr.home.Position) or "none")
	-- 2 flag off with the model in Workspace (stand-in) / moved out (real): not registered
	flag("off")
	local gone = L.waitFor(function() return Hazards.track(ID) == nil end, 2)
	L.check(ctx, "a3 ZONE7 off (hook), model " .. (stand and "still in Workspace" or "moved out by FlagWorld") .. ": hazard 7 unregistered", gone ~= nil and (stand == nil or stand:IsDescendantOf(workspace)))
	-- flag off: standing on print 2 for a whole cycle, carrying, is never a stomp hit; no Stampede attribute is ever written
	clearCarry()
	L.tp(ctx, YARD)
	Carry.begin(p, "z1_t1")
	local h0 = hits7()
	local hitOff = hold(0, 0, SH.stompCycle() + 0.2, function() return hits7() > h0 end)
	L.check(ctx, "a4 ZONE7 off: a carrier on print 2 for a whole 3.6 s cycle is never stomped (still carrying)", not hitOff and Carry.isCarrying(p))
	L.check(ctx, "a5 ZONE7 off: no Stampede / StampedeLostAt attribute on the player, Carry.stampede false", p:GetAttribute("Stampede") == nil and p:GetAttribute("StampedeLostAt") == nil and Carry.stampede(p) == false)
	L.tp(ctx, YARD)
	clearCarry()
	-- 3 flag on again: registered again (a flip re-checks)
	flag("on")
	local back = L.waitFor(function() return Hazards.track(ID) end, 2)
	L.check(ctx, "a6 ZONE7 on again: registered again (Features.onChanged re-check)", back ~= nil)
	if stand then
		inWorld(false)
		local out = L.waitFor(function() return Hazards.track(ID) == nil end, 1)
		L.check(ctx, "a7 model moved to ServerStorage while on: unregistered (AncestryChanged)", out ~= nil)
		inWorld(true)
		local inn = L.waitFor(function() return Hazards.track(ID) end, 1)
		L.check(ctx, "a8 model moved back into Workspace: registered again", inn ~= nil)
	end
	-- the six are untouched by any of it
	local six = true
	for id = 1, 6 do if not Hazards.track(id) then six = false end end
	L.check(ctx, "a9 hazards 1-6 stay registered through every flip and move", six)

elseif ctx.phase == "b" then
	flag("on")
	inWorld(true)
	local tr = L.waitFor(function() return Hazards.track(ID) end, 2)
	L.check(ctx, "b0 hazard 7 registered (ZONE7 on, model in Workspace)", tr ~= nil)
	-- the client probe's reports
	local reports = {}
	local echoes = {} -- clock error by round trip: client Clock.now() - (server send time + rtt / 2)
	local ev = RS:FindFirstChild("StompProbe")
	local conn
	if ev then
		conn = ev.OnServerEvent:Connect(function(pl, data)
			if pl ~= p or type(data) ~= "table" then return end
			if type(data.echo) == "number" and type(data.now) == "number" then
				local rtt = Zones.now() - data.echo
				table.insert(echoes, { err = data.now - (data.echo + rtt / 2), rtt = rtt, raw = (tonumber(data.raw) or 0) - (data.echo + rtt / 2), offset = data.offset })
			else
				table.insert(reports, { at = Zones.now(), data = data })
			end
		end)
		task.spawn(function()
			for _ = 1, 40 do
				if not conn.Connected then break end
				ev:FireClient(p, Zones.now())
				task.wait(0.5)
			end
		end)
	end
	-- 1 a timed hit on print 2
	clearCarry()
	L.tp(ctx, YARD)
	local c = Carry.begin(p, "z1_t1")
	task.wait(0.1)
	local h0 = hits7()
	local ok = hold(0, 0, SH.stompCycle() + 0.5, function() return hits7() > h0 end)
	local hit = Hazards.stats.hits[#Hazards.stats.hits]
	local d = Carry.get(p)
	local st, ph = SH.stompState(2, hit and hit.at or 0)
	L.check(ctx, "b1 a carrier on print 2 is stomped on the server: dropped, same uid", ok and hit and hit.hazardId == ID and hit.carrying and d and d.state == "dropped" and c and d.uid == c.uid, ("%s %s"):format(tostring(hit and hit.hazardId), d and d.state or "none"))
	L.check(ctx, "b2 the hit came while print 2's foot was down (server clock phase in [0.9, 1.4))", ok and st == "down", ("%s phase %s"):format(tostring(st), s(ph)))
	if ok and d and hit then
		task.wait(0.05)
		local moved = ctx.hrp.Position - hit.pos
		local along = math.abs(moved:Dot(tr.along))
		L.check(ctx, "b3 pushed DROP_PUSH (6) along the lane; grace GRAB_S (8) from the hit", math.abs(along - Config.Carry.DROP_PUSH) <= 0.6 and math.abs(d.graceEnds - hit.at - Config.Carry.GRAB_S) < 0.1, ("along %s, grace %s"):format(s(along), s(d.graceEnds - hit.at)))
		-- one hit per pass: held on print 2 for the 2 s cooldown, no second record
		local n1 = #Hazards.stats.hits
		hold(0, 0, Config.Hazards.HIT_COOLDOWN_S - 0.2)
		L.check(ctx, "b4 one cooldown: no second hit inside HIT_COOLDOWN_S (2 s)", #Hazards.stats.hits == n1)
	end
	L.tp(ctx, YARD)
	clearCarry()
	-- 2 the clear stretches beside the prints, a whole cycle each, carrying
	task.wait(Config.Hazards.HIT_COOLDOWN_S)
	for _, spot in ipairs({ { 15, 0 }, { -10, 10 }, { 10, -10 } }) do
		Carry.begin(p, "z1_t1")
		local h1 = hits7()
		local got = hold(spot[1], spot[2], SH.stompCycle() + 0.1, function() return hits7() > h1 end)
		L.check(ctx, ("b5 the clear stretch at across %d, along %d: never stomped over a whole cycle"):format(spot[1], spot[2]), not got and Carry.isCarrying(p))
		L.tp(ctx, YARD)
		clearCarry()
	end
	-- 3 StompForce clear / hit
	Carry.begin(p, "z1_t1")
	L.hook(ctx, "StompForce", "clear")
	local h2 = hits7()
	local hitClear = hold(0, 0, SH.stompCycle() + 0.2, function() return hits7() > h2 end)
	L.check(ctx, "b6 StompForce clear: a whole cycle on print 2, never stomped", not hitClear and Carry.isCarrying(p))
	L.hook(ctx, "StompForce", "hit")
	local forced = hold(15, 0, 1, function() local x = Carry.get(p); return x and x.state == "dropped" end)
	local last = Hazards.stats.hits[#Hazards.stats.hits]
	L.check(ctx, "b7 StompForce hit: dropped at once in the band (on a clear stretch), forced, hazard 7", forced and last and last.hazardId == ID and last.forced == true)
	workspace:SetAttribute("HFB_StompForce", nil)
	L.tp(ctx, YARD)
	clearCarry()
	-- 4 the client probe
	if conn then conn:Disconnect() end
	local n, bad, lagMax, footBad, shadowBad = 0, 0, 0, 0, 0
	local lags = {}
	for _, r in ipairs(reports) do
		local t = r.data.t
		local snap = r.data.snap
		if type(t) == "number" and type(snap) == "table" then
			n += 1
			local lag = math.abs(r.at - (if type(r.data.now) == "number" then r.data.now else t))
			lagMax = math.max(lagMax, lag)
			table.insert(lags, lag)
			for k = 1, S.prints do
				local e = snap[k]
				local want, wph = SH.stompState(k, t)
				if not e or e.state ~= want then bad += 1 end
				if e and e.state == "down" and (type(e.footY) ~= "number" or type(e.restY) ~= "number" or math.abs(e.footY - e.restY) > 0.05) then footBad += 1 end
				if e and e.state == "warn" and math.abs((e.shadowScale or -1) - math.max(0.05, wph / S.warn_s)) > 0.02 then shadowBad += 1 end
				if e and e.state == "up" and e.shadowScale ~= 0 then shadowBad += 1 end
			end
		end
	end
	L.check(ctx, "b8 client probe: reports arrived (HFB_StompProbe; Controllers/Hazards.stompSnapshot)", n >= 10, n)
	L.check(ctx, "b9 the client's pose state per print = stompState(k, its Clock.now()) in every report", n >= 10 and bad == 0, ("%d mismatches"):format(bad))
	-- the clock by round trip (the one-way arrival delay of a report is not the clock's error): client Clock.now() at the echo minus
	-- (server send + rtt / 2); the arrival delay of the reports is printed as INFO
	local errs, rtts = {}, {}
	for _, e in ipairs(echoes) do table.insert(errs, math.abs(e.err)); table.insert(rtts, e.rtt) end
	table.sort(errs); table.sort(rtts); table.sort(lags)
	local function med(t) return #t > 0 and t[math.ceil(#t / 2)] or math.huge end
	L.note(ctx, ("report arrival delay median %s max %s; round trip median %s"):format(s(med(lags)), s(lagMax), s(med(rtts))))
	if #echoes > 0 then
		local e = echoes[math.ceil(#echoes / 2)]
		L.note(ctx, ("signed: client Clock.now() - server %s; client GetServerTimeNow() - server %s; Clock.offset() %s"):format(s(e.err), s(e.raw), tostring(e.offset)))
	end
	L.check(ctx, "b10 the client's Clock agrees with the server's Zones.now(): median |client - (send + rtt/2)| <= 0.1 s over the round trips", #errs >= 5 and med(errs) <= 0.1, ("%d echoes, median %s, max %s"):format(#errs, s(med(errs)), s(errs[#errs] or 0)))
	L.check(ctx, "b11 the drawn foot rests on its print while down; the shadow grows 0 -> 1 over the warning and is hidden when lifted", n >= 10 and footBad == 0 and shadowBad == 0, ("foot %d, shadow %d"):format(footBad, shadowBad))
end

-- cleanup: the stand-in and the floor
flag("on")
workspace:SetAttribute("HFB_Flag_ZONE7", nil)
workspace:SetAttribute("HFB_StompForce", nil)
if stand then stand:Destroy() end
if floor then floor:Destroy() end
L.tp(ctx, YARD)
clearCarry()
task.wait(0.2)
L.check(ctx, "no stand-in left (_HZ7Stand, _HZ7Floor)", workspace:FindFirstChild("_HZ7Stand") == nil and ServerStorage:FindFirstChild("_HZ7Stand") == nil and workspace:FindFirstChild("_HZ7Floor") == nil)
L.finish(ctx)
