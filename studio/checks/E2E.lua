if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3 W3 integration (scripter-integ, 2026-11-28): the core loop end to end with the W2/W3 features, by the REAL client
-- (TestClient hooks: AutoRelease, AutoInteract; the HFB_CheckProbe client probe sends the one Upgrades.Buy). PLAY MODE, one
-- call, installed into ServerStorage.TmpChecks next to CheckLib (Gate "install"):
--   require(game.ServerStorage.TmpChecks.E2E)({ phase = "all" })
-- Steps (each one PASS/FAIL row, "E<n>"): join (wiped, saved for real) -> bag huss tap / near / perfect -> an upgrade bought
-- through the Upgrades.Buy remote -> to zone 1 -> a fight on the ROAMING zone 1 anchor started by the client's press -> won
-- by the client's releases -> carried home past the zone 1 hazard (stepped at carry speed, LogForce clear) -> placed on spot 1
-- by the client's E -> income accrues on the pad -> a pet forced owned (PassOwned) and its boost applied -> Leave + Rejoin:
-- everything saved (power, cash, the boss on spot 1, the upgrade level and its WalkSpeed, zonesBeaten, the pet's boost).
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Punch, Fight, Carry, Session, Zones, Base, Income, Net, Roam = L.Config, L.Punch, L.Fight, L.Carry, L.Session, L.Zones, L.Base, L.Income, L.Net, L.Roam
local SSS = game:GetService("ServerScriptService")
local Boosts = require(SSS.Systems.Boosts)
local Bag = L.Bag
local s = L.s

local ctx = L.begin("E2E", ARGS)
local p = ctx.p
local hrp = ctx.hrp
L.rootY(ctx)
local plot = workspace.Plots.Plot1
local function prof() return Session.get(p) end
local function hum() return p.Character and p.Character:FindFirstChildOfClass("Humanoid") end
local function near(a, b, tol) return typeof(a) == "number" and typeof(b) == "number" and math.abs(a - b) <= (tol or 1e-6) end

-- the Upgrades.Buy remote, counted where the server receives it
local buys = 0
table.insert(ctx.conns, Net.get("Upgrades", "Buy").OnServerEvent:Connect(function(pl) if pl == p then buys += 1 end end))
local huss = 0
table.insert(ctx.conns, Net.get("Punch", "Huss").OnServerEvent:Connect(function(pl) if pl == p then huss += 1 end end))

-- step the character toward `to` at `speed` studs/s in small server-side moves (a carrier is held to its carry speed)
local function stepTo(to, speed, maxS, stopFn)
	local t0, last = os.clock(), os.clock()
	while os.clock() - t0 < maxS do
		if stopFn and stopFn() then return true end
		local dt = os.clock() - last
		last = os.clock()
		local go = Vector3.new(to.X - hrp.Position.X, 0, to.Z - hrp.Position.Z)
		if go.Magnitude < 0.5 then return true end
		local len = math.min(go.Magnitude, speed * dt)
		ctx.char:PivotTo(CFrame.new(Vector3.new(hrp.Position.X, to.Y, hrp.Position.Z) + go.Unit * len))
		task.wait()
	end
	return false
end

local function release(mode)
	local log0 = #Punch.stats.log
	L.hook(ctx, "AutoRelease", mode)
	local b = L.waitFor(function()
		for _, x in ipairs(L.burstsSince(ctx, log0, "bag")) do return x end
	end, 6)
	workspace:SetAttribute("HFB_AutoRelease", nil)
	task.wait(1.2) -- the burst lands and the busy time passes
	return b
end

local function run()
	-- E1 join, fresh and saved for real (not SaveOff)
	ctx.expect = "hook"
	L.hook(ctx, "Wipe", true)
	L.waitFor(function() return L.power(ctx) == 0 and workspace:GetAttribute("HFB_Wipe") == nil end, 3)
	L.hook(ctx, "PassOwned", "pass_auto_punch=off,pass_perfect_auto_punch=off,pass_2x_power=off,pass_2x_cash=off,pass_fast_carry=off,pass_extra_spots=off,pass_starter_pack=off,pass_pet_brawler=off,pass_pet_guard=off,pass_pet_focus=off,pass_pet_vault=off")
	task.wait(0.3)
	Boosts.refresh(p)
	ctx.expect = nil
	L.check(ctx, "E1 join: a fresh live profile on Plot1, saving, walk Config.Carry.WALK (36, LVL-1)", Session.state(p) == "live" and plot:GetAttribute("OwnerUserId") == p.UserId and L.power(ctx) == 0 and hum() and hum().WalkSpeed == Config.Carry.WALK, ("%s %s"):format(tostring(Session.state(p)), hum() and s(hum().WalkSpeed) or "-"))

	-- E2 bag huss: tap, near, perfect by the real client
	L.tp(ctx, L.onPart(ctx, plot.BagPad))
	task.wait(0.6)
	local h0 = huss
	local bt = release("tap")
	local bn = release("near")
	local bp = release("perfect")
	local g = function(b) return b and b.beats[1].grade or "-" end
	L.check(ctx, "E2 bag huss by the real client: tap = one, near = two, perfect = three (Punch.Huss remote)", g(bt) == "one" and g(bn) == "two" and g(bp) == "three" and huss > h0, ("%s/%s/%s, %d Punch.Huss"):format(g(bt), g(bn), g(bp), huss - h0))
	L.check(ctx, "E2 Power rose by 1 + 4 + 8 = 13 (Strength 1, no pass)", L.power(ctx) == 13, L.power(ctx))

	-- E3 an upgrade bought through the Upgrades.Buy remote (the client's probe sends what the screen's button sends)
	ctx.expect = "hook"
	L.hook(ctx, "SetCash", 1000)
	task.wait(0.3)
	ctx.expect = nil
	local b0, c0 = buys, prof().cash
	workspace:SetAttribute("HFB_CheckProbe", nil)
	task.wait(0.05)
	L.hook(ctx, "CheckProbe", "buy:walk:1")
	local okBuy = L.waitFor(function() return prof().upgrades.walk == 2 end, 4)
	workspace:SetAttribute("HFB_CheckProbe", nil)
	L.check(ctx, "E3 Run Speed bought through Upgrades.Buy from the client: level 2, $300 spent, WalkSpeed WALK + ADD[2] (38.25 since LVL-1)", okBuy and buys > b0 and prof().cash == c0 - 300 and L.waitFor(function() return hum() and near(hum().WalkSpeed, Config.Carry.WALK + Config.Training.TRACKS.walk.ADD[2]) end, 2), ("level %s, cash %s, remote %d, walk %s"):format(s(prof().upgrades.walk), s(prof().cash), buys - b0, hum() and s(hum().WalkSpeed) or "-"))

	-- E4 to zone 1; a fight on the ROAMING anchor started by the real client's press
	ctx.expect = "hook"
	L.hook(ctx, "SetPower", 25)
	L.waitFor(function() return L.power(ctx) == 25 end, 2)
	ctx.expect = nil
	local g1 = Roam.get(L.BOSS)
	local flog0 = #Fight.stats.log
	local fs0 = ctx.remotes["Fight.Start"]
	L.hook(ctx, "AutoRelease", "perfect")
	local started
	local tS = os.clock()
	while not started and os.clock() - tS < 8 do
		L.tp(ctx, L.nearBoss(ctx, L.BOSS))
		started = L.waitFor(function()
			for i = flog0 + 1, #Fight.stats.log do if Fight.stats.log[i].kind == "started" then return Fight.stats.log[i] end end
		end, 0.7)
	end
	local f = Fight.get(p)
	L.check(ctx, "E4 in zone 1, a fight on the ROAMING zone 1 anchor (z1_t1) started by the client's press (Fight.Start { roamerId })", started ~= nil and f ~= nil and f.padId == L.BOSS and f.creatureId == "z1_t1" and ctx.remotes["Fight.Start"] > fs0 and g1 ~= nil and g1.zone == 1, f and (f.padId .. " " .. f.creatureId) or "no fight")
	-- the roamer was walking before the press and is held now (it roams)
	local legNow = Roam.legPayload(L.BOSS)
	L.check(ctx, "E4 the fought anchor is held for everyone (Zones.Roam leg f = true) and Fight.State carries roamerId", legNow and legNow.f == true and f and (f :: any).roamerId == L.BOSS)

	-- E5 won by the client's perfect releases
	local won = L.waitFor(function()
		for i = flog0 + 1, #Fight.stats.log do local e = Fight.stats.log[i]; if f and e.fightId == f.fightId and (e.kind == "win" or e.kind == "loss" or e.kind == "run") then return e end end
	end, 12)
	workspace:SetAttribute("HFB_AutoRelease", nil)
	L.check(ctx, "E5 the fight is won by the client's releases", won ~= nil and won.kind == "win", won and won.kind)
	local c = L.waitFor(function() local x = Carry.get(p); return x and x.state == "carrying" and x end, 3)
	L.check(ctx, "E5 carrying z1_t1 after the win; zonesBeaten has 1", c ~= nil and c.creatureId == "z1_t1" and table.find(prof().zonesBeaten, 1) ~= nil, c and c.creatureId)

	-- E6 home past the zone 1 hazard: walked at carry speed through the hazard's band, the hazard kept off the carrier
	if c then
		local track = L.Hazards.track(1)
		local hits0 = #L.Hazards.stats.hits
		local pb0 = Carry.stats.pulledBack
		L.hook(ctx, "LogForce", "clear")
		local speed = Carry.speed(p) * 0.92
		local y = hrp.Position.Y
		local crossed = false
		if track then
			-- the hazard's home part sits on the lane; walk along the lane's line across it, from the zone side to the hub side
			local home = track.home.Position
			local along = track.along -- toward the bases
			local from = Vector3.new(home.X, y, home.Z) - along * 20
			local to = Vector3.new(home.X, y, home.Z) + along * 20
			stepTo(from, speed, 12)
			crossed = stepTo(to, speed, 6)
		end
		-- then on home to spot 1
		local spot = plot.Spot_1
		local home = spot.Position + Vector3.new(0, spot.Size.Y / 2 + L.rootY(ctx), 0)
		local arrived = stepTo(home, speed, 25)
		workspace:SetAttribute("HFB_LogForce", nil)
		L.check(ctx, "E6 carried home past the zone 1 hazard at carry speed: crossed its band, never hit, never pulled back, still carrying at spot 1", crossed and arrived and #L.Hazards.stats.hits == hits0 and Carry.stats.pulledBack == pb0 and L.carryState(ctx) == "carrying",
			("crossed %s arrived %s hits %d pulled %d state %s"):format(tostring(crossed), tostring(arrived), #L.Hazards.stats.hits - hits0, Carry.stats.pulledBack - pb0, L.carryState(ctx)))
	end

	-- E7 placed on the plot's spot 1 by the client's E (Base.Place)
	local placed
	if L.carryState(ctx) == "carrying" then
		local pl0 = ctx.remotes["Base.Place"]
		L.tp(ctx, L.onPart(ctx, plot.Spot_1))
		task.wait(0.3)
		L.hook(ctx, "AutoInteract", true)
		placed = L.waitFor(function() return prof().spots[1] ~= nil end, 4)
		workspace:SetAttribute("HFB_AutoInteract", nil)
		L.check(ctx, "E7 placed on spot 1 by the client (Base.Place): z1_t1 at level 1", placed ~= nil and prof().spots[1].creatureId == "z1_t1" and ctx.remotes["Base.Place"] > pl0, ("Place sent %d"):format(ctx.remotes["Base.Place"] - pl0))
	else
		L.check(ctx, "E7 placed on spot 1 by the client (Base.Place)", false, "not carrying")
	end

	-- E8 income accrues on the pad
	if placed then
		L.tp(ctx, plot.Spot_1.Position + Vector3.new(0, 3, 12))
		L.hook(ctx, "ClockOffset", 40)
		local onPad = L.waitFor(function() local v = Income.onPad(prof().spots[1]); return v >= 39 and v end, 2)
		L.check(ctx, "E8 income accrues: 40 s later the pad holds about $40 (z1_t1 $1/s)", onPad ~= nil and onPad <= 41, onPad)
		local cash0 = prof().cash
		L.tp(ctx, L.onPart(ctx, plot.CashPad_1))
		local got = L.waitFor(function() return prof().cash > cash0 end, 3)
		L.check(ctx, "E8 stepping on the cash pad collects it into cash", got == true, ("%s -> %s"):format(s(cash0), s(prof().cash)))
		L.tp(ctx, plot.Spot_1.Position + Vector3.new(0, 3, 12))
		workspace:SetAttribute("HFB_ClockOffset", nil)
	end

	-- E9 a pet forced owned (PassOwned) and its boost applied: pet_power = 2x Power from every bag huss
	local v1 = Bag.value(p, "three", 1)
	L.hook(ctx, "PassOwned", "pass_auto_punch=off,pass_perfect_auto_punch=off,pass_2x_power=on,pass_2x_cash=off,pass_fast_carry=off,pass_extra_spots=off,pass_starter_pack=off,pass_pet_brawler=off,pass_pet_guard=off,pass_pet_focus=off,pass_pet_vault=off")
	task.wait(0.3)
	Boosts.refresh(p)
	task.wait(0.2)
	local v2 = Bag.value(p, "three", 1)
	L.check(ctx, "E9 pet_power forced owned: Boosts power 2 and a bag huss's Power x2 (Bag.value)", near(Boosts.get(p, "power"), 2) and near(v2, 2 * v1), ("%s -> %s"):format(s(v1), s(v2)))
	local pw0 = L.power(ctx)
	L.tp(ctx, L.onPart(ctx, plot.BagPad))
	task.wait(0.5)
	local bp2 = release("perfect")
	L.check(ctx, "E9 a real perfect release with the pet: +16 Power (2/2/4 x 2)", g(bp2) == "three" and L.power(ctx) - pw0 == 16, L.power(ctx) - pw0)

	-- E10 leave -> rejoin: everything saved
	local want = { power = L.power(ctx), cash = prof().cash, walk = prof().upgrades.walk, spot1 = prof().spots[1] and prof().spots[1].uid, zb = table.concat(prof().zonesBeaten, ",") }
	L.TestHooks.reports.leave = nil
	L.hook(ctx, "Leave", true)
	local lv = L.waitFor(function() local x = L.TestHooks.reports.leave; return x and x.userId == p.UserId and x end, 15)
	L.check(ctx, "E10 Leave: the final save is written", lv ~= nil and lv.status == "saved", lv and lv.status)
	L.hook(ctx, "Rejoin", true)
	L.waitFor(function() return Session.state(p) == "live" and Session.get(p) ~= nil end, 20)
	task.wait(0.6)
	local q = prof()
	local got = q and { power = q.power, cash = q.cash, walk = q.upgrades.walk, spot1 = q.spots[1] and q.spots[1].uid, zb = table.concat(q.zonesBeaten, ",") }
	L.check(ctx, "E10 Rejoin: power, cash, the Run Speed level, the boss on spot 1 and zonesBeaten all came back", got ~= nil and got.power == want.power and got.cash == want.cash and got.walk == want.walk and got.spot1 == want.spot1 and got.zb == want.zb,
		got and ("power %s/%s cash %s/%s walk %s/%s spot1 %s/%s zb %s/%s"):format(s(got.power), s(want.power), s(got.cash), s(want.cash), s(got.walk), s(want.walk), tostring(got.spot1), tostring(want.spot1), got.zb, want.zb) or "no profile")
	L.check(ctx, "E10 after the rejoin: WalkSpeed WALK + ADD[2] (38.25 since LVL-1) on the Humanoid (Run Speed 2) and the pet's power 2 (the pass is still owned)", L.waitFor(function() return hum() and near(hum().WalkSpeed, Config.Carry.WALK + Config.Training.TRACKS.walk.ADD[2]) end, 3) == true and near(Boosts.get(p, "power"), 2), ("walk %s power %s"):format(hum() and s(hum().WalkSpeed) or "-", s(Boosts.get(p, "power"))))
	L.check(ctx, "E10 Base.State after the rejoin shows the placed boss on spot 1 earning", (function() local pl = Base.payload(plot); return pl.spots[1] and pl.spots[1].uid == want.spot1 and (pl.spots[1].income or 0) > 0 end)())
end

-- ================================================================================================ M4 (scripter-integ2, 2026-11-28)
-- Two more calls, each in its OWN play session, run after { phase = "all" } (they build on its saved record: z1_t1 on spot 1, zones
-- beaten {1}). The client side is read from the HFB_EBProbe client probe (studio/checks/EventBannerProbe.client.lua: "ebp" lines,
-- "ebscr"), which the driver installs with the gate's HFB_EventsProbe ("evp").
--   { phase = "m4a" }  E11 a Titan forced (EventStart) -> the client gets titanSoon + titanHere and shows the banner; E12 a fight on it
--                      started and won by the client's releases; E13 carrying it (variant titan, server and the client's model);
--                      E14 carried home at carry speed and placed by the client's E: saved variant titan, the pad pays x5, the client's
--                      placed model is a Titan; E15 a second fight on the same Titan refused 'beaten'.
--   { phase = "m4b" }  E16 a Rare Rush forced: the client gets rushStart and the banner; E17 two upgrades bought through Upgrades.Buy
--                      from the client (Run Speed and Hearts); E18 every screen opened and closed once by the client, 0 errors;
--                      E19 Leave + Rejoin: the Titan on its spot with variant titan, both upgrade levels, all saved.
local Events = require(SSS.Systems.Events)
local probe = { ebp = {}, evp = {}, scr = nil }
local HttpService = game:GetService("HttpService")
table.insert(ctx.conns, Net.get("Profile", "TestReport").OnServerEvent:Connect(function(pl, pay)
	if pl ~= p or type(pay) ~= "table" or type(pay.json) ~= "string" then return end
	local okJ, d = pcall(HttpService.JSONDecode, HttpService, pay.json)
	if not okJ then return end
	if pay.name == "ebp" then table.insert(probe.ebp, d) elseif pay.name == "evp" then table.insert(probe.evp, d) elseif pay.name == "ebscr" then probe.scr = d end
end))
local function lastEbp() return probe.ebp[#probe.ebp] end
local function evpHas(key, n) local x = probe.evp[#probe.evp]; return x and type(x.k) == "table" and (x.k[key] or 0) >= (n or 1) end
local function titanSpot(q, rid) for _, b in ipairs(q.bosses or {}) do if b.variant == "titan" and b.spot then return b end end end

local function runM4a()
	L.check(ctx, "E11 setup: the saved record of phase all (zone 1 beaten, z1_t1 on spot 1)", table.find(prof().zonesBeaten, 1) ~= nil and prof().spots[1] ~= nil)
	ctx.expect = "hook"
	L.hook(ctx, "EventTimes", "titanSoon=1,titanLife=120,titanLeaving=5")
	L.hook(ctx, "EventStart", "titan,zone=1")
	local t = L.waitFor(function() return Events.titan() end, 4)
	ctx.expect = nil
	L.check(ctx, "E11 a Titan is up in zone 1 (EventStart)", t ~= nil and t.zone == 1, t and t.creatureId)
	-- W2 merge: with CALENDAR on (Studio default) the event chip owns the slot (Ui/EventBanner chipOwns) and shows the running Titan with its
	-- timer; the small banner is the CALENDAR-off path. Either one passes; the line says which.
	local function shows(e)
		if not e then return false end
		if e.bv == true then return true end
		return e.co == true and e.cv == true and e.ck == "titan" and e.cr == true
	end
	local seen = L.waitFor(function() local e = lastEbp(); return evpHas("titanSoon") and evpHas("titanHere") and shows(e) and e end, 9)
	L.check(ctx, "E11 the client got titanSoon and titanHere, and its banner (CALENDAR off) or event chip (CALENDAR on) shows the Titan with a timer", seen ~= nil,
		seen and (if seen.bv then ("banner " .. seen.bt .. " " .. tostring(seen.tm)) else ("chip " .. tostring(seen.ck) .. " running")) or ("no banner; last " .. tostring(lastEbp() and lastEbp().st)))
	if not t then return end
	local rid = t.roamerId
	-- E12 fight and win by the client's presses and releases (Power high: the brief's numbers are not the point here)
	ctx.expect = "hook"
	L.hook(ctx, "SetPower", 1e9)
	L.waitFor(function() return L.power(ctx) == 1e9 end, 2)
	ctx.expect = nil
	local flog0 = #Fight.stats.log
	L.hook(ctx, "AutoRelease", "perfect")
	local started
	local tS = os.clock()
	while not started and os.clock() - tS < 8 do
		L.tp(ctx, L.nearBoss(ctx, rid))
		started = L.waitFor(function()
			for i = flog0 + 1, #Fight.stats.log do if Fight.stats.log[i].kind == "started" then return Fight.stats.log[i] end end
		end, 0.7)
	end
	local f = Fight.get(p)
	L.check(ctx, "E12 a fight on the Titan started by the client's press", f ~= nil and f.padId == rid and (f :: any).variant == "titan", f and (f.padId .. " " .. tostring((f :: any).variant)) or tostring(Fight.canStart(p, rid)))
	local won = f and L.waitFor(function()
		for i = flog0 + 1, #Fight.stats.log do local e = Fight.stats.log[i]; if e.fightId == f.fightId and (e.kind == "win" or e.kind == "loss" or e.kind == "run") then return e end end
	end, 10)
	workspace:SetAttribute("HFB_AutoRelease", nil)
	L.check(ctx, "E12 won by the client's releases", won ~= nil and won.kind == "win", won and won.kind)
	-- E13 carrying it
	local c = L.waitFor(function() local x = Carry.get(p); return x and x.state == "carrying" and x end, 3)
	L.check(ctx, "E13 carrying the Titan: variant titan on the server", c ~= nil and c.variant == "titan", c and tostring(c.variant))
	local cv = L.waitFor(function() local e = lastEbp(); return e and (e.vt or 0) >= 1 and e end, 3)
	L.check(ctx, "E13 the client's carried model is a Titan (Variant titan, tracked by BossFx)", cv ~= nil and (cv.ti or 0) >= 1, cv and ("vt %s ti %s"):format(tostring(cv.vt), tostring(cv.ti)) or "none")
	if not c then return end
	-- E14 home at carry speed and placed by the client
	local si = Base.freeSpot(p, prof()) or 2
	local spot = Base.spotPart(plot, si)
	L.hook(ctx, "LogForce", "clear")
	local home = spot.Position + Vector3.new(0, spot.Size.Y / 2 + L.rootY(ctx), 0)
	local arrived = stepTo(home, Carry.speed(p) * 0.92, 30)
	workspace:SetAttribute("HFB_LogForce", nil)
	L.check(ctx, "E14 carried home at carry speed, still carrying", arrived and L.carryState(ctx) == "carrying", ("arrived %s state %s"):format(tostring(arrived), L.carryState(ctx)))
	L.tp(ctx, L.onPart(ctx, spot))
	task.wait(0.3)
	L.hook(ctx, "AutoInteract", true)
	local b = L.waitFor(function() return titanSpot(prof()) end, 4)
	workspace:SetAttribute("HFB_AutoInteract", nil)
	L.check(ctx, "E14 placed by the client's E: the saved boss has variant titan", b ~= nil and b.creatureId == t.creatureId, b and (b.creatureId .. " spot " .. tostring(b.spot)))
	if b then
		local pay = Base.payload(plot).spots[b.spot]
		local plain = Income.perSecond(b.creatureId, b.level or 1)
		L.check(ctx, "E14 its pad pays x5 (Base.State income = 5 x the creature's)", pay and near(pay.income, 5 * plain, 1e-6), pay and ("%s vs 5 x %s"):format(s(pay.income), s(plain)))
		local pv = L.waitFor(function() local e = lastEbp(); return e and (e.vt or 0) >= 1 and e end, 3)
		L.check(ctx, "E14 the client's placed model is a Titan (Variant titan, BossFx tracks it)", pv ~= nil and (pv.ti or 0) >= 1, pv and ("vt %s ti %s"):format(tostring(pv.vt), tostring(pv.ti)) or "none")
	end
	-- E15 a second fight on the same Titan
	L.tp(ctx, L.nearBoss(ctx, rid))
	task.wait(0.3)
	local why = Fight.canStart(p, rid)
	L.check(ctx, "E15 a second fight on the same Titan is refused 'beaten'", why == "beaten", tostring(why))
	ctx.expect = "hook"
	L.hook(ctx, "EventStop", "titan")
	task.wait(0.5)
	ctx.expect = nil
end

local function runM4b()
	local q0 = prof()
	local tb = titanSpot(q0)
	L.check(ctx, "E16 setup: the Titan of phase m4a is saved on its spot (a fresh session)", tb ~= nil, tb and tb.creatureId)
	ctx.expect = "hook"
	L.hook(ctx, "EventStart", "rush,zone=1")
	task.wait(0.3)
	ctx.expect = nil
	local r = L.waitFor(function() return Events.rush() end, 3)
	local seen = L.waitFor(function() local e = lastEbp(); return evpHas("rushStart") and e and (e.bv == true or (e.st or ""):find("rushStart", 1, true)) and e end, 8)
	L.check(ctx, "E16 a Rare Rush in zone 1: the client got rushStart and shows it", r ~= nil and r.zone == 1 and seen ~= nil, seen and (tostring(seen.st) .. " " .. tostring(seen.bt)) or "no")
	-- E17 two upgrades through Upgrades.Buy from the client: Run Speed and Hearts
	ctx.expect = "hook"
	L.hook(ctx, "SetCash", 1e7)
	task.wait(0.3)
	ctx.expect = nil
	local u0 = table.clone(prof().upgrades)
	local b0 = buys
	local hearts0 = Boosts.get(p, "hearts")
	for _, tr in ipairs({ "walk", "hearts" }) do
		workspace:SetAttribute("HFB_CheckProbe", nil)
		task.wait(0.1)
		L.hook(ctx, "CheckProbe", ("buy:%s:%d"):format(tr, u0[tr]))
		L.waitFor(function() return prof().upgrades[tr] == u0[tr] + 1 end, 4)
		workspace:SetAttribute("HFB_CheckProbe", nil)
		task.wait(0.6) -- the client's pacing gap
	end
	local u1 = prof().upgrades
	L.check(ctx, "E17 two upgrades bought from the client: Run Speed +1 and Hearts +1, through Upgrades.Buy", u1.walk == u0.walk + 1 and u1.hearts == u0.hearts + 1 and buys >= b0 + 2, ("walk %s->%s hearts %s->%s, %d remotes"):format(s(u0.walk), s(u1.walk), s(u0.hearts), s(u1.hearts), buys - b0))
	L.check(ctx, "E17 Hearts upgrade: Boosts hearts rose", Boosts.get(p, "hearts") > hearts0, ("%s -> %s"):format(s(hearts0), s(Boosts.get(p, "hearts"))))
	-- E18 every screen once
	probe.scr = nil
	workspace:SetAttribute("EBProbe", "screens")
	local scr = L.waitFor(function() return probe.scr end, 12)
	workspace:SetAttribute("EBProbe", nil)
	L.check(ctx, "E18 every screen opened and closed once by the client (shop, spin, pets, upgrades, rebirth, settings, bag, banner card), 0 client errors", scr ~= nil and scr.opened == 8 and scr.closed == 8 and scr.errs == 0, scr and ("opened %s closed %s errs %s %s"):format(tostring(scr.opened), tostring(scr.closed), tostring(scr.errs), tostring(scr.bad)) or "no report")
	ctx.expect = "hook"
	L.hook(ctx, "EventStop", "all")
	task.wait(0.3)
	ctx.expect = nil
	-- E19 leave -> rejoin
	local want = { walk = u1.walk, hearts = u1.hearts, tUid = tb and tb.uid, tSpot = tb and tb.spot, cash = prof().cash }
	L.TestHooks.reports.leave = nil
	L.hook(ctx, "Leave", true)
	local lv = L.waitFor(function() local x = L.TestHooks.reports.leave; return x and x.userId == p.UserId and x end, 15)
	L.hook(ctx, "Rejoin", true)
	L.waitFor(function() return Session.state(p) == "live" and Session.get(p) ~= nil end, 20)
	task.wait(0.6)
	local q = prof()
	local tb2 = q and titanSpot(q)
	L.check(ctx, "E19 Leave + Rejoin: saved; the Titan on its spot with variant titan, Run Speed and Hearts levels, cash", lv ~= nil and lv.status == "saved" and q ~= nil and q.upgrades.walk == want.walk and q.upgrades.hearts == want.hearts and tb2 ~= nil and tb2.uid == want.tUid and tb2.spot == want.tSpot and q.cash == want.cash,
		q and ("walk %s hearts %s titan %s spot %s cash %s/%s"):format(s(q.upgrades.walk), s(q.upgrades.hearts), tostring(tb2 and tb2.uid), tostring(tb2 and tb2.spot), s(q.cash), s(want.cash)) or "no profile")
	local pv = L.waitFor(function() local e = lastEbp(); return e and (e.vt or 0) >= 1 and e end, 4)
	L.check(ctx, "E19 after the rejoin the client draws the placed Titan (Variant titan)", pv ~= nil, pv and ("vt %s ti %s"):format(tostring(pv.vt), tostring(pv.ti)) or "none")
end

local ok, err = pcall(function()
	if ARGS.phase == "m4a" then runM4a() elseif ARGS.phase == "m4b" then runM4b() else run() end
end)
if not ok then L.check(ctx, "the check ran without a script error", false, tostring(err)) end
for _, n in ipairs({ "AutoRelease", "AutoInteract", "LogForce", "ClockOffset", "CheckProbe", "PassOwned", "Leave", "Rejoin", "EventStart", "EventStop", "EventTimes", "SetPower", "SetCash" }) do workspace:SetAttribute("HFB_" .. n, nil) end
workspace:SetAttribute("EBProbe", nil)
L.finish(ctx)
