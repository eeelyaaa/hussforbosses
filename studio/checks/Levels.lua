if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Levels (LVL-1, scripter-levels, 2026-12-01; team/requirements/more-levels-and-walk-speed.md, team/verification/release-levels-walk-speed.md).
-- PLAY MODE, one call, installed into ServerStorage.TmpChecks next to CheckLib (`return function(...) ... end`):
--   require(game.ServerStorage.TmpChecks.Levels)({ phase = "a" })
-- On the stand-in profile (HFB_SaveOff / the agent guard; the real store is never read or written):
--   every track buys up to its new max and refuses the next ('cap'); a player at an old max sees the next level;
--   WalkSpeed on the Humanoid at Run Speed 1 / 9 (old max) / 13 (new max), with and without Fast Carry (pet_zoom);
--   carrying at the base share; the movement check passes an honest carry at 75 and catches a 30-stud jump;
--   hearts 5 + Heart Hedgehog = 9, vault 7 + Vault Hamster = 12 h; a save holding the new maxes validates, one above does not.
-- Hooks set (PassOwned, Wipe, SetStrength, SetSpeed, SetCash) are cleared by L.finish.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = { phase = ARGS } end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Config, Carry, Session, Bag = L.Config, L.Carry, L.Session, L.Bag
local Ids = L.Ids
local SSS = game:GetService("ServerScriptService")
local Training = require(SSS.Systems.Training)
local Boosts = require(SSS.Systems.Boosts)
local Schema = require(SSS.Data.Schema)
local s = L.s
local T = Config.Training
local NEW = Ids.UPGRADE_TRACKS_NEW

local ctx = L.begin("Levels", ARGS)
local p = ctx.p
L.rootY(ctx)
local CLAIM = Session.claim("Training") -- the upgrades owner (as the Training check)
local function C(label, ok, detail) L.check(ctx, label, ok, detail) end
local function near(a, b, tol) return typeof(a) == "number" and typeof(b) == "number" and math.abs(a - b) <= (tol or 1e-6) end
local function prof() return Session.get(p) end
local function lv(t) return prof().upgrades[t] end
local function setCash(n) Session.set(p, "cash", n) end
local function passes(extra)
	local parts = {}
	for _, k in ipairs(Ids.SHOP_KEYS) do if Ids.isPass(k) then table.insert(parts, k .. "=" .. ((extra and extra[k]) or "off")) end end
	for _, k in ipairs(Ids.PET_PASSES_NEW) do table.insert(parts, k .. "=" .. ((extra and extra[k]) or "off")) end
	L.hook(ctx, "PassOwned", table.concat(parts, ","))
	task.wait(0.1)
	Boosts.refresh(p)
	task.wait(0.1)
end
local function clearCarry() if Carry.get(p) then Carry.lose(p, "check") end; task.wait(0.1) end
local function setLevels(map)
	local ok = Session.mutate(p, function(q) for k, v in pairs(map) do q.upgrades[k] = v end end, CLAIM)
	Boosts.refresh(p)
	task.wait(0.2)
	return ok
end
local function buy(track) return Training.buy(p, { track = track }) end
local function res() return Bag.stats.lastResult[p.UserId] end
local hum = ctx.hum
local ZOOM = Config.Pets.PASS.pet_zoom -- pass_fast_carry (Rocket Duck)

T.BUY_RATE = 1000
clearCarry()
L.hook(ctx, "Wipe", true)
task.wait(0.5)
workspace:SetAttribute("HFB_Wipe", nil)
passes()

-- 1. the numbers
C("Config maxes (LVL-1): Strength 35, Speed 12, walk 13, carry 6, focus 15, hearts 5, mult 21, cash 11, vault 7",
	Config.Bag.STRENGTH_MAX == 35 and Config.Bag.SPEED_MAX == 12 and T.TRACKS.strength.max == 35 and T.TRACKS.speed.max == 12
		and T.TRACKS.walk.max == 13 and T.TRACKS.carry.max == 6 and T.TRACKS.focus.max == 15 and T.TRACKS.hearts.max == 5
		and T.TRACKS.mult.max == 21 and T.TRACKS.cash.max == 11 and T.TRACKS.vault.max == 7
		and #Config.Bag.STRENGTH_COST == 35 and #Config.Bag.SPEED_COST == 12 and #Config.Punch.HOLD_T == 12 and #Config.Punch.RING == 12)
local adds = {}
for L_ = 1, 13 do table.insert(adds, s(Config.Carry.WALK + T.boostAdd("walk", L_))) end
local wantW = { 36, 38.25, 40.5, 42.75, 45, 47.25, 49.5, 51.75, 54, 55.5, 57, 58.5, 60 }
local wOk = true
for i, w in ipairs(wantW) do if not near(Config.Carry.WALK + T.boostAdd("walk", i), w) then wOk = false end end
for i = 1, 9 do if not near(Config.Carry.WALK + T.boostAdd("walk", i), 1.5 * (24 + 1.5 * (i - 1))) then wOk = false end end
C("Run Speed table: 36, 38.25 .. 54 (each exactly 1.5x the old level), then 55.5, 57, 58.5, 60", wOk, table.concat(adds, ","))
C("Boosts caps: walk 80, hearts 9, padCap 43,200; hazard tolerance clamp 80 (6.25 at 75)",
	Config.Boosts.KEYS.walk.max == 80 and Config.Boosts.KEYS.hearts.max == 9 and Config.Boosts.KEYS.padCap.max == 43200 and near(Config.Hazards.toleranceFor(75), 6.25) and near(Config.Hazards.toleranceFor(200), 1.5 * 80 / 18))
C("Punch Speed 11, 12: ring / hold 0.37, 0.34 s", near(Config.Punch.T(11), 0.37) and near(Config.Punch.T(12), 0.34) and near(Config.Punch.RING[12], 0.34))

-- 2. a player at an old max sees the next level and buys it; at the new max 'cap'
local OLD = { walk = 9, focus = 11, hearts = 4, vault = 5 }
local bad = {}
for t, old in pairs(OLD) do
	setLevels({ [t] = old })
	local st = Training.statePayload(p)
	if st.next[t] ~= T.TRACKS[t].COST[old] then table.insert(bad, t .. " next " .. tostring(st.next[t])) end
	setCash(T.TRACKS[t].COST[old] + 7)
	local w = buy(t)
	if w ~= nil or lv(t) ~= old + 1 or not near(prof().cash, 7) then table.insert(bad, ("%s buy %s lv %s"):format(t, tostring(w), tostring(lv(t)))) end
	setLevels({ [t] = T.TRACKS[t].max - 1 })
	setCash(T.TRACKS[t].COST[T.TRACKS[t].max - 1] + 7)
	local w2 = buy(t)
	setCash(1e15)
	local w3 = buy(t)
	if w2 ~= nil or lv(t) ~= T.TRACKS[t].max or w3 ~= "cap" or Training.statePayload(p).next[t] ~= nil then
		table.insert(bad, ("%s to max: %s, lv %s, then %s"):format(t, tostring(w2), tostring(lv(t)), tostring(w3)))
	end
	setLevels({ [t] = 1 })
end
C("walk 9, focus 11, hearts 4, vault 5 (old maxes): State shows the next price, it buys one level; max-1 -> max buys, then 'cap'", #bad == 0, table.concat(bad, "; "))

-- Strength 30 -> 35 and Speed 10 -> 12 through Systems/Bag
L.hook(ctx, "SetStrength", 30)
task.wait(0.2)
C("Strength 30 (old max): next cost $7.8B (Config.Bag.nextStrengthCost)", prof().strengthLevel == 30 and Config.Bag.nextStrengthCost(30) == 7.8e9)
setCash(7.8e9 + 14e9 + 25e9 + 46e9 + 82e9)
local n = 0
for _ = 1, 6 do Bag.buyStrength(p, {}); if res() and res().ok then n += 1 end end
C("Strength 30 -> 35 costs exactly $174.8B (5 levels), then 'cap'", n == 5 and prof().strengthLevel == 35 and math.abs(prof().cash) < 1e-3 and res().reason == "cap", ("%d, lv %s, cash %s, %s"):format(n, s(prof().strengthLevel), s(prof().cash), tostring(res() and res().reason)))
L.hook(ctx, "SetSpeed", 10)
task.wait(0.2)
setCash(26e6 + 100e6)
n = 0
for _ = 1, 3 do Bag.buySpeed(p, {}); if res() and res().ok then n += 1 end end
C("Speed 10 -> 12 costs exactly $126M (2 levels), then 'cap'", n == 2 and prof().speedLevel == 12 and math.abs(prof().cash) < 1e-3 and res().reason == "cap", ("%d, lv %s, cash %s"):format(n, s(prof().speedLevel), s(prof().cash)))
workspace:SetAttribute("HFB_SetStrength", nil)
workspace:SetAttribute("HFB_SetSpeed", nil)

-- 3. WalkSpeed on the Humanoid at Run Speed 1 / 9 / 13, without and with Fast Carry (pet_zoom)
local rows, okWS = {}, true
for _, row in ipairs({ { 1, 36, 45 }, { 9, 54, 67.5 }, { 13, 60, 75 } }) do
	passes()
	setLevels({ walk = row[1] })
	local a = L.waitFor(function() return near(hum.WalkSpeed, row[2]) end, 2)
	local wa = hum.WalkSpeed
	passes({ [ZOOM] = "on" })
	local b = L.waitFor(function() return near(hum.WalkSpeed, row[3]) end, 2)
	table.insert(rows, ("L%d %s/%s"):format(row[1], s(wa), s(hum.WalkSpeed)))
	if not (a and b) then okWS = false end
end
C("Humanoid WalkSpeed: Run 1 = 36 / 45 with Fast Carry, Run 9 = 54 / 67.5, Run 13 = 60 / 75", okWS, table.concat(rows, ", "))

-- 4. carrying: base share, and the top carry
passes()
setLevels({ walk = 1, carry = 1 })
local yard = Vector3.new(206, 0.2 + L.rootY(ctx), 170)
L.tp(ctx, yard)
clearCarry()
Carry.begin(p, "z1_t1")
local c1 = L.waitFor(function() return near(hum.WalkSpeed, 27) end, 2)
C("carrying at Run 1, Carry 1, no pass: WalkSpeed 27 (75% of 36), Carry.speed 27", c1 == true and near(Carry.speed(p), 27), ("%s / %s"):format(s(hum.WalkSpeed), s(Carry.speed(p))))
setLevels({ walk = 13 })
passes({ [ZOOM] = "on" })
local c2 = L.waitFor(function() return near(hum.WalkSpeed, 75) end, 2)
C("carrying at Run 13 with Fast Carry: WalkSpeed 75, Carry.speed 75 (the top)", c2 == true and near(Carry.speed(p), 75), ("%s / %s"):format(s(hum.WalkSpeed), s(Carry.speed(p))))

-- 5. the movement check at 75: an honest run is never pulled back, a jump is
L.tp(ctx, yard)
task.wait(0.5)
local pb0, os0, tp0 = Carry.stats.pulledBack, Carry.stats.overSpeed, Carry.stats.teleports
local start = ctx.hrp.Position
hum:MoveTo(start + Vector3.new(0, 0, 60))
local t0 = os.clock()
local maxV = 0
while os.clock() - t0 < 1.6 do
	game:GetService("RunService").Heartbeat:Wait()
	local v = ctx.hrp.AssemblyLinearVelocity
	maxV = math.max(maxV, Vector3.new(v.X, 0, v.Z).Magnitude)
end
local walked = L.flat(ctx.hrp.Position, start)
C(("an honest carry at 75 (Humanoid:MoveTo 60 studs): not pulled back, no over-speed, no teleport (walked %s, top speed %s)"):format(s(walked), s(maxV)),
	Carry.stats.pulledBack == pb0 and Carry.stats.overSpeed == os0 and Carry.stats.teleports == tp0 and walked > 40, ("pulled %d over %d tp %d"):format(Carry.stats.pulledBack - pb0, Carry.stats.overSpeed - os0, Carry.stats.teleports - tp0))
L.tp(ctx, yard)
task.wait(0.5)
tp0 = Carry.stats.teleports
local pb1 = Carry.stats.pulledBack
start = ctx.hrp.Position
ctx.char:PivotTo(CFrame.new(start + Vector3.new(0, 0, 30)))
task.wait(0.25)
C("a 30-stud jump while carrying at 75: counted as a teleport and pulled back", Carry.stats.teleports > tp0 and Carry.stats.pulledBack > pb1 and L.flat(ctx.hrp.Position, start) < 3, ("%s studs from start"):format(s(L.flat(ctx.hrp.Position, start))))
clearCarry()
local back = L.waitFor(function() return near(hum.WalkSpeed, 75) end, 2)
C("after the carry: WalkSpeed back to 75 (Run 13 + Fast Carry)", back == true, hum.WalkSpeed)

-- 6. hearts and pad cap at the new tops, with the pets
passes({ [Config.Pets.PASS.pet_guard] = "on", [Config.Pets.PASS.pet_vault] = "on" })
setLevels({ hearts = 5, vault = 7 })
C("hearts 5 + Heart Hedgehog = 9 hearts; vault 7 + Vault Hamster = 43,200 s (12 h)", Boosts.get(p, "hearts") == 9 and Boosts.get(p, "padCap") == 43200, ("%s %s"):format(s(Boosts.get(p, "hearts")), s(Boosts.get(p, "padCap"))))
passes()
C("without the pets: 7 hearts, 28,800 s (8 h)", Boosts.get(p, "hearts") == 7 and Boosts.get(p, "padCap") == 28800, ("%s %s"):format(s(Boosts.get(p, "hearts")), s(Boosts.get(p, "padCap"))))

-- 7. the save: the new maxes validate, one above does not (what an OLD server does with a new save: the same 'invalid')
local rec = Schema.copy(prof())
rec.carry, rec.spots = nil, nil
rec.strengthLevel, rec.speedLevel = 35, 12
rec.upgrades.walk, rec.upgrades.focus, rec.upgrades.hearts, rec.upgrades.vault = 13, 15, 5, 7
local ok1, why1 = Schema.validate(rec)
C("a record with Strength 35, Speed 12, walk 13, focus 15, hearts 5, vault 7 validates (schema v" .. tostring(Schema.VERSION) .. ")", ok1 == true and rec.version == Schema.VERSION, why1)
local r2 = Schema.copy(rec); r2.strengthLevel = 36
local r3 = Schema.copy(rec); r3.upgrades.walk = 14
local ok2, why2 = Schema.validate(r2)
local ok3, why3 = Schema.validate(r3)
C("one above a max is refused ('strengthLevel', 'upgrades'): the rule an old server applies to Strength 31+", ok2 == false and ok3 == false, ("%s / %s"):format(tostring(why2), tostring(why3)))
local old = Config.Bag.STRENGTH_MAX
Config.Bag.STRENGTH_MAX = 30 -- stand in for an old server's Config (restored at once)
local ok4, why4 = Schema.validate(rec)
Config.Bag.STRENGTH_MAX = old
C("under the OLD max (30) the same record is 'invalid' (an old server: temp profile, not saved, record kept)", ok4 == false and why4 == "strengthLevel", why4)

passes()
setLevels({ walk = 1, carry = 1, focus = 1, hearts = 1, vault = 1 })
L.hook(ctx, "Wipe", true)
task.wait(0.3)
L.finish(ctx)
