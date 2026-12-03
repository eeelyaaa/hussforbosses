if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- LiveM75 (REL75, scripter-rel75, 2026-12-03): the Live-config proof for the release that switches ZONE7, RED_PANDA and BAG7 on for players
-- (the manager, 2026-12-03: "get rid of things behind a flag since everything we can get ready for a release with event, instead of
-- publishing earlier."). PLAY MODE, server, on the stand-in profile, installed into ServerStorage.TmpChecks next to CheckLib.
-- "Live config" = the project's Live shape (TEAM CALL M75-Z-3 / REL75-LIVE-1): in EDIT mode before play the caller sets EVERY
-- HFB_Flag_<NAME> to its Config.Features Live value (the Live flag set), so the server runs exactly the flags a Live server runs. Config.Env
-- itself stays "Studio" on purpose: Env also names the DataStores, and a Studio session must never open HFB_Live_Players.
--   L1 the run is the Live set (every flag hook = its Live value) and ZONE7 / RED_PANDA / BAG7 read ON on the server and in the clients' copy
--   L2 seven zones: Config.Zones.count() 7, liveZones 1..7, laneEndZ = Z7.LANE_END_Z, the roll list has the 46 ids
--   L3 the world: Workspace.FlagWorld.ZONE7 parented with Hazard_7 (in Workspace, registered by Systems/Hazards), zone 6's end wall held
--      out, the Big Bag shifted; the ZONE7_TEASE overlay NOT shown (contract 4: ZONE7 on removes it), no Workspace.FlagWorld.ZONE7_TEASE
--   L4 the gate: crossing gate 7's line going out answers 7 (Zones.Entered), toward the hub nothing; the zone 7 card payload builds
--      (zone 7, first) with no error; a zone 7 roamer is up
--   L5 the red panda: Rewards.day7Active() = { sp_champ, sp_scrap } and the stand-in's State says nextSpecial sp_scrap; the runner loop runs
--   L6 bag 7: Bag.tierMax() 7; TIER(30) 6, TIER(31..35) 7
--   L7 the save: zone 7 ids on the stand-in (z7_t2b in the crate; zonesBeaten 7 through Session.addZoneBeaten) survive a leave save + rejoin; version 7
--      (Schema.VERSION unchanged), the profile is live, every entry kept; then removed again
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Session, Bag, Ids, Zones = L.Config, L.Session, L.Bag, L.Ids, L.Zones
local F = Config.Features
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local FlagWorld = require(SSS.Systems.FlagWorld)
local Rewards = require(SSS.Systems.Rewards)
local Schema = require(SSS.Data.Schema)
local RedPanda = require(SSS.Systems.RedPanda)
local T = Session._test
local function j(v) local ok, r = pcall(HttpService.JSONEncode, HttpService, v); return ok and r or tostring(v) end

local ctx = L.begin("LiveM75", ARGS)
local p = ctx.p
local onStandIn = Config.Data.STORE_BASE == "GateStandIn"
if not L.check(ctx, "runs on the stand-in profile, never the manager's", onStandIn, "store=" .. tostring(Config.Data.STORE_BASE)) then
	L.finish(ctx)
	return
end

-- L1
local mism = {}
for name, row in pairs(F.FLAGS) do
	local h = workspace:GetAttribute("HFB_Flag_" .. name)
	if h ~= (if row.Live then "on" else "off") then table.insert(mism, name .. "=" .. tostring(h)) end
end
table.sort(mism)
L.check(ctx, "L1a the run is the Live flag set: every HFB_Flag_<NAME> equals its Live value", #mism == 0, table.concat(mism, ","))
local copy = RS:FindFirstChild("FeatureFlags")
local three = true
for _, n in ipairs({ "ZONE7", "RED_PANDA", "BAG7" }) do
	if not (F.FLAGS[n].Live == true and F.on(n) and copy and copy:GetAttribute(n) == true) then three = false end
end
L.check(ctx, "L1b ZONE7, RED_PANDA, BAG7: Live = true in Config.Features, ON on the server and in the clients' copy", three)

-- L2
local CZ = Config.Zones
L.check(ctx, "L2 seven zones: count() 7, liveZones 1..7, isLive(7), laneEndZ = Z7.LANE_END_Z, the roll list 46 ids",
	CZ.count() == 7 and #CZ.liveZones() == 7 and CZ.isLive(7) and not CZ.isLive(8) and CZ.laneEndZ() == CZ.Z7.LANE_END_Z and #Ids.rollable(CZ.count()) == 46,
	("count %s laneEnd %s rollable %d"):format(tostring(CZ.count()), tostring(CZ.laneEndZ()), #Ids.rollable(CZ.count())))

-- L3
local fw = workspace:FindFirstChild("FlagWorld")
local z7 = fw and fw:FindFirstChild("ZONE7")
local hz7 = z7 and z7:FindFirstChild("Hazard_7", true)
L.check(ctx, "L3a Workspace.FlagWorld.ZONE7 is parented (pieces in Workspace) with Hazard_7; FlagWorld.shown('ZONE7')",
	z7 ~= nil and #z7:GetChildren() > 0 and hz7 ~= nil and hz7:IsDescendantOf(workspace) and FlagWorld.shown("ZONE7"), z7 and #z7:GetChildren())
L.check(ctx, "L3b Systems/Hazards has the stomp's track (hazard 7 registered)", L.Hazards.track(7) ~= nil)
local st = FlagWorld.state()
local z7s = st.ZONE7 or {}
L.check(ctx, "L3c the directives applied: zone 6's end wall held out of Workspace, the Big Bag shifted", (z7s.held or 0) > 0 and (z7s.shifted or 0) > 0, j(z7s))
local tease = fw and fw:FindFirstChild("ZONE7_TEASE")
L.check(ctx, "L3d ZONE7_TEASE is on but its overlay is NOT shown (ZONE7 on removes it): shown false, no Workspace.FlagWorld.ZONE7_TEASE",
	F.on("ZONE7_TEASE") and not FlagWorld.shown("ZONE7_TEASE") and tease == nil, j(st.ZONE7_TEASE))

-- L4
local g7 = CZ.gateZ(7)
local LX = CZ.LANE.origin.X
local out = Zones.crossing(Vector3.new(LX, 3, g7 - 2), Vector3.new(LX, 3, g7 + 2))
local home = Zones.crossing(Vector3.new(LX, 3, g7 + 2), Vector3.new(LX, 3, g7 - 2))
L.check(ctx, "L4a gate 7 is open: crossing its line outward answers zone 7, inward nothing", out == 7 and home == nil, ("out %s in %s"):format(tostring(out), tostring(home)))
local okP, pay = pcall(Zones.enteredPayload, 7, true)
L.check(ctx, "L4b the zone 7 card payload builds (zone 7, first) without an error", okP and type(pay) == "table" and pay.zone == 7 and pay.first == true, okP and j(pay) or tostring(pay))
local z7roam = {}
for _, id in ipairs(L.Roam.list()) do
	local z = Ids.parseRoamer(id)
	if z == 7 then table.insert(z7roam, id) end
end
L.check(ctx, "L4c a zone 7 roamer is up (Roam spawns zone 7 at count 7)", #z7roam > 0, table.concat(z7roam, ","))

-- L5
local active = Rewards.day7Active()
local rs = Rewards.state(p)
L.check(ctx, "L5 the red panda: day-7 rotation { sp_champ, sp_scrap }, State nextSpecial sp_scrap; the panda runner loop runs",
	j(active) == j({ "sp_champ", "sp_scrap" }) and rs and rs.nextSpecial == "sp_scrap" and RedPanda.enabled() and RedPanda.running(),
	j({ active, rs and rs.nextSpecial }))

-- L6
local tiers = {}
for _, lv in ipairs({ 30, 31, 33, 35 }) do table.insert(tiers, Config.Bag.TIER(lv)) end
L.check(ctx, "L6 bag 7: tierMax 7; TIER(30) 6, TIER(31 / 33 / 35) 7", Config.Bag.tierMax() == 7 and j(tiers) == j({ 6, 7, 7, 7 }), j(tiers))

-- L7
local prof = Session.get(p)
-- zonesBeaten is a protected field (Session.mutate refuses it): it goes through Session.addZoneBeaten, which accepts 7 while ZONE7 is on
local okZ = table.find(prof.zonesBeaten, 7) ~= nil or Session.addZoneBeaten(p, 7)
local okM = okZ and Session.mutate(p, function(q)
	table.insert(q.crate, { uid = "rel75-z7", creatureId = "z7_t2b", level = 1 })
end)
local okV, whyV = Schema.validate(Session.get(p))
local left = T.leave(p, "rel75")
T.join(p)
local q = Session.get(p)
local found = false
if q then for _, e in ipairs(q.crate) do if e.uid == "rel75-z7" and e.creatureId == "z7_t2b" then found = true end end end
L.check(ctx, "L7 the save with zone 7 ids: valid, leave saved, rejoin live with the same version (7), the crate z7_t2b and zonesBeaten 7 kept",
	okM and okV and left == "saved" and Session.state(p) == "live" and q ~= nil and q.version == Schema.VERSION and Schema.VERSION == 7 and found
		and table.find(q.zonesBeaten, 7) ~= nil,
	("mutate %s valid %s %s leave %s state %s version %s"):format(tostring(okM), tostring(okV), tostring(whyV), tostring(left), tostring(Session.state(p)), tostring(q and q.version)))
-- put the stand-in back (remove what this check added)
Session.mutate(p, function(r)
	for i = #r.crate, 1, -1 do if r.crate[i].uid == "rel75-z7" then table.remove(r.crate, i) end end
end)
local _ = prof

L.finish(ctx)
