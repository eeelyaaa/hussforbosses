if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- RelModel (REL-MODEL-1, scripter-rejoin, 2026-12-01; team/verification/rejoin-model-bug.md). The manager: "her cinder newt became a
-- dragon". PLAY MODE on the stand-in profile (HFB_SaveOff = true + HFB_AgentGuard in edit mode first; StandIn first; CheckLib.begin
-- refuses the REAL profile). Installed by Gate.lua as ServerStorage.TmpChecks.RelModel; the client probe by checks/RelModelEdit.lua
-- (Workspace.RelModelProbe = "install"), before Play.
--   require(game.ServerStorage.TmpChecks.RelModel)({ phase = "a" })
-- The creature id end to end, on a rolling zone 1 roamer forced to a known creature, across its respawn as ANOTHER creature:
--   S1 the fight's creature = the roamer's (server)          S2 the carry's = the fought one       S3 after the respawn (a different
--   creature under the same roamer id) the carry is still the fought one     S4 placed: the saved boss and Base.State's spot = the fought one
--   S5 leave + rejoin (stand-in store): the saved boss and Base.State = the fought one, same uid
--   C1..C5 the client probe at each step: every boss model drawn is its CreatureId's own model and BodyType
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Fight, Carry, Session, Zones, Roam, Base = L.Config, L.Fight, L.Carry, L.Session, L.Zones, L.Roam, L.Base
local RS = game:GetService("ReplicatedStorage")
local ctx = L.begin("RelModel", ARGS)
local p = ctx.p
L.rootY(ctx)
local function C(label, ok, detail) return L.check(ctx, label, ok, detail) end
local function setv(name, v) L.hook(ctx, name, v); task.wait(0.15) end
local function prof() return Session.get(p) end

local cli = {}
local ev = RS:FindFirstChild("RelModelProbe")
if ev then
	table.insert(ctx.conns, ev.OnServerEvent:Connect(function(pl, line) if pl == p then print(tostring(line)); table.insert(cli, tostring(line)) end end))
end
local function scan(tag)
	if not ev then C("C " .. tag .. " the client probe is installed (RelModelEdit, RelModelProbe = install)", false); return end
	local n0 = #cli
	workspace:SetAttribute("RelModelScan", tag)
	local line = L.waitFor(function() return cli[n0 + 1] end, 3)
	C("C " .. tag .. " the client draws every boss as its own model", line ~= nil and line:find(" PASS ", 1, true) ~= nil, line)
end
local function standNear(id)
	local pos = Roam.positionAt(id, Zones.now())
	local r = Roam.raw(id)
	local dir = L.RoamMath.heading(r.leg) or Vector3.new(0, 0, 1)
	dir = Vector3.new(dir.X, 0, dir.Z)
	dir = if dir.Magnitude > 1e-3 then dir.Unit else Vector3.new(0, 0, 1)
	L.tp(ctx, pos + dir * (Roam.extent(id).half + 1) + Vector3.new(0, L.rootY(ctx), 0))
	task.wait(0.05)
end
local function winNow(f)
	for _ = 1, 20 do
		if not Fight.get(p) then break end
		Fight.applyBeat(p, f.fightId, 1, "three", 3)
		task.wait()
	end
	return L.waitFor(function() return Fight.get(p) == nil end, 2)
end
local function freeRoller()
	for _, id in ipairs(Roam.list()) do
		local g = Roam.get(id)
		if g and g.zone == 1 and g.kind == "roam" and not g.held and not g.captured and g.variant == nil and not Roam.isBeaten(p, id) and Zones.isOpen(p, id) then
			return id
		end
	end
	return nil
end
local function spotData(uid)
	local plot = Session.plot(p)
	local pay = plot and Base.payload(plot)
	for i, d in pairs(pay and pay.spots or {}) do
		if type(d) == "table" and d.uid == uid then return d, i end
	end
	return nil
end
local function saved(uid)
	for _, b in ipairs(prof() and prof().bosses or {}) do if b.uid == uid then return b end end
	return nil
end

if ARGS.phase == "a" then
	setv("Wipe", true)
	task.wait(0.3)
	setv("SetPower", 1e6)
	local id = L.waitFor(freeRoller, 8, 0.1)
	if C("setup: a free rolling zone 1 roamer", id ~= nil) then
		local FOUGHT, NEXT = "z1_t3", "z1_t5"
		setv("ForceRoam", id .. "=" .. FOUGHT)
		task.wait(1.2) -- (the client hears the new roll and draws it)
		local roll = Roam.raw(id).rollId
		standNear(id)
		local f = Fight.begin(p, id)
		C("S1 the fight's creature is the roamer's (" .. FOUGHT .. ")", f ~= nil and f.creatureId == FOUGHT and Roam.get(id).creatureId == FOUGHT, f and f.creatureId)
		task.wait(0.8)
		scan("fight")
		if f then winNow(f) end
		local c = L.waitFor(function() return Carry.get(p) end, 3)
		C("S2 the carry's creature is the fought one", c ~= nil and c.creatureId == FOUGHT, c and c.creatureId)
		task.wait(1)
		scan("carry")
		local back = L.waitFor(function() local r = Roam.raw(id); return r and not r.gone and r.rollId > roll and r end, Config.Zones.M5.RESPAWN_S + 3)
		setv("ForceRoam", id .. "=" .. NEXT) -- the same roamer id, now a different creature
		task.wait(1.2)
		local c2 = Carry.get(p)
		C("S3 after the respawn as " .. NEXT .. " under the same id, the carry is still " .. FOUGHT, back ~= nil and Roam.get(id).creatureId == NEXT and c2 ~= nil and c2.creatureId == FOUGHT, c2 and c2.creatureId)
		scan("respawn")
		local uid = c2 and c2.uid
		local plot = Session.plot(p)
		local i = plot and Base.freeSpot(p, prof())
		local why = "noSpot"
		if plot and i then
			L.tp(ctx, L.onPart(ctx, plot:FindFirstChild("Spot_" .. i)))
			task.wait(0.3)
			why = Base.tryPlace(p, i)
		end
		task.wait(1)
		local b, d = saved(uid), spotData(uid)
		C("S4 placed: the saved boss and Base.State's spot hold the fought creature", why == nil and b ~= nil and b.creatureId == FOUGHT and d ~= nil and d.creatureId == FOUGHT, ("%s %s %s"):format(tostring(why), tostring(b and b.creatureId), tostring(d and d.creatureId)))
		scan("placed")
		setv("Leave", true)
		L.waitFor(function() return Session.get(p) == nil end, 6)
		setv("Rejoin", true)
		L.waitFor(function() return Session.state(p) == "live" end, 8)
		task.wait(2)
		local b2, d2 = saved(uid), spotData(uid)
		C("S5 after leave + rejoin: the saved boss and Base.State's spot are the fought creature, same uid", b2 ~= nil and b2.creatureId == FOUGHT and d2 ~= nil and d2.creatureId == FOUGHT, ("%s %s"):format(tostring(b2 and b2.creatureId), tostring(d2 and d2.creatureId)))
		scan("rejoin")
	end
	setv("Wipe", true)
end
workspace:SetAttribute("RelModelScan", nil)
L.finish(ctx)
