if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-F6-1+F7-1: the cash upgrade tracks (Systems/Training; requirements/m3-feedback-design.md section 3, contract
-- m3-feedback-contract.md sections 0, 1, 4). Evidence: team/verification/m3-f6-upgrades-server.md.
--
-- Two ways to run it, holding the studio lock (the orchestrator's wave gate; after a sync):
--   EDIT MODE (installs): require(game.ServerStorage.DevSync:Clone()).run("checks/Training.lua")
--     fetches checks/CheckLib.lua and this file from the sync server into ServerStorage.TmpChecksTraining.
--   PLAY MODE, one run_script_in_play_mode (start_play) call per phase, each well under 60 s:
--     require(game.ServerStorage.TmpChecksTraining.Training)({ phase = "a" })   rules: costs, charged once, refusals, cap,
--                                                                              spam, the bought-cash rule, Upgrades.State
--     require(game.ServerStorage.TmpChecksTraining.Training)({ phase = "b" })   effects measured: WalkSpeed, carry speed,
--                                                                              perfect half-width, Power per huss, income,
--                                                                              pad cap (online and offline), hazard slack
--     require(game.ServerStorage.TmpChecksTraining.Training)({ phase = "c" })   hearts in a real fight, 'fight' refusal,
--                                                                              save + leave + rejoin, rebirth resets
--   Clean up in edit mode: game.ServerStorage.TmpChecksTraining:Destroy()
-- Every phase starts and ends with a wiped profile, every pass forced off, every hook it set cleared, and
-- Config.Training.BUY_RATE restored (it is lifted for the runs that buy fast; the limiter has its own section in a).
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

if not RunService:IsRunning() then
	local HttpService = game:GetService("HttpService")
	local BASE = "http://127.0.0.1:34874"
	local old = ServerStorage:FindFirstChild("TmpChecksTraining")
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "TmpChecksTraining"
	for _, name in ipairs({ "CheckLib", "Training" }) do
		local src = HttpService:GetAsync(BASE .. "/studio/checks/" .. name .. ".lua", true)
		local m = Instance.new("ModuleScript")
		m.Name = name
		m.Source = "return function(...)\n" .. src .. "\nend\n"
		m.Parent = folder
	end
	folder.Parent = ServerStorage
	print("Training: installed ServerStorage.TmpChecksTraining (CheckLib, Training); play calls: phase a, b, c")
else
	local ARGS = ...
	if type(ARGS) ~= "table" then ARGS = { phase = ARGS } end
	local L = {}
	require(ServerStorage.TmpChecksTraining.CheckLib)(L)
	local Config, Carry, Base, Income, Session, Zones, Fight, Bag, Punch, SH = L.Config, L.Carry, L.Base, L.Income, L.Session, L.Zones, L.Fight, L.Bag, L.Punch, L.SH
	local SSS = game:GetService("ServerScriptService")
	local Training = require(SSS.Systems.Training)
	local Boosts = require(SSS.Systems.Boosts)
	local Rebirth = require(SSS.Systems.Rebirth)
	local Hazards = require(SSS.Systems.Hazards)
	local Ids = L.Ids
	local TestHooks = L.TestHooks
	local s = L.s
	local T = Config.Training
	local NEW = Ids.UPGRADE_TRACKS_NEW

	local ctx = L.begin("Training", ARGS)
	local p = ctx.p
	L.rootY(ctx)
	local CLAIM = Session.claim("Training")
	local RATE0 = T.BUY_RATE
	local function near(a, b, tol) return typeof(a) == "number" and typeof(b) == "number" and math.abs(a - b) <= (tol or 1e-6) end
	local function prof() return Session.get(p) end
	local function lv(t) return prof().upgrades[t] end
	local function setCash(n) Session.set(p, "cash", n) end -- sync, through addCash / spendCash
	-- every pass off (the M2 ones and the four new pet passes, which are not in Ids.PASSES yet), extra = { key = "on" }
	local function passes(extra)
		local parts = {}
		for _, k in ipairs(Ids.SHOP_KEYS) do if Ids.isPass(k) then table.insert(parts, k .. "=" .. ((extra and extra[k]) or "off")) end end
		for _, k in ipairs(Ids.PET_PASSES_NEW) do table.insert(parts, k .. "=" .. ((extra and extra[k]) or "off")) end
		L.hook(ctx, "PassOwned", table.concat(parts, ","))
		task.wait(0.1)
		Boosts.refresh(p)
	end
	local function clearCarry() if Carry.get(p) then Carry.lose(p, "check") end; task.wait(0.05) end
	local function grant(v) workspace:SetAttribute("HFB_GrantBoss", nil); task.wait(0.05); L.hook(ctx, "GrantBoss", v); task.wait(0.3) end
	local function at(i) return (Base.bossAt(prof(), i)) end
	local offset = 0
	local function addTime(sec) offset += sec; L.hook(ctx, "ClockOffset", offset); task.wait(0.05) end
	local function setLevels(map) -- straight to the save with the claim (no cash): the effect sections' setup
		local ok = Session.mutate(p, function(q) for k, v in pairs(map) do q.upgrades[k] = v end end, CLAIM)
		Boosts.refresh(p)
		task.wait(0.15)
		return ok
	end
	local function fresh()
		clearCarry()
		L.hook(ctx, "Wipe", true)
		task.wait(0.5)
		workspace:SetAttribute("HFB_Wipe", nil)
		offset = 0
		workspace:SetAttribute("HFB_ClockOffset", nil)
		passes()
		task.wait(0.1)
	end
	local function buy(track, expect) return Training.buy(p, { track = track, expect = expect }) end
	local function snapUp() local u = prof().upgrades; local t = {}; for _, k in ipairs(NEW) do table.insert(t, k .. "=" .. tostring(u[k])) end; return s(prof().cash) .. "|" .. table.concat(t, ",") end

	fresh()

	if ctx.phase == "a" then
		-- the numbers on paper: D 3.1 verbatim
		local D = { walk = { 13, 79.9e6, 36 }, carry = { 6, 172500 }, focus = { 15, 2.02e9 }, hearts = { 5, 40.404e9 }, mult = { 21, 750.3e9 }, cash = { 11, 37.3e9 }, vault = { 7, 7.0433e9 } } -- LVL-1: walk, focus, hearts, vault; PACE-3 (decisions.md PACE-3): mult, cash
		local bad = {}
		for _, t in ipairs(NEW) do
			local row = T.TRACKS[t]
			local sum = 0
			for _, c in ipairs(row.COST) do sum += c end
			if row.max ~= D[t][1] or #row.COST ~= row.max - 1 or math.abs(sum - D[t][2]) > D[t][2] * 0.01 then
				table.insert(bad, ("%s max %s n %d total %s"):format(t, s(row.max), #row.COST, s(sum)))
			end
		end
		L.check(ctx, "D 3.1 + LVL-1 + PACE-3: seven tracks, max = purchases + 1, totals 79.9M / 172.5K / 2.02B / 40.4B / 750.3B / 37.3B / 7.04B (1%; PACE-3 mult and cash x1.5)", #bad == 0 and #NEW == 7, table.concat(bad, "; "))
		L.check(ctx, "Upgrades.Buy has a rate (12 a second since NET-RATE-1) in Net", L.Net.rateFor("Upgrades", "Buy") == 12, L.Net.rateFor("Upgrades", "Buy"))
		L.check(ctx, "a fresh profile: every track at level 1", (function() for _, t in ipairs(NEW) do if lv(t) ~= 1 then return false end end return true end)(), snapUp())

		-- the limiter (its own section, first: nothing else bought in the last second)
		task.wait(1.1)
		T.BUY_RATE = RATE0
		setCash(1e6)
		local got, dropped0 = 0, Training.stats.dropped
		for _ = 1, 8 do if buy("walk") == nil then got += 1 end end
		L.check(ctx, ("spam: 8 accepted-worthy buys in one frame, %d accepted (Config.Training.BUY_RATE), the rest dropped silently"):format(RATE0), got == RATE0 and lv("walk") == 1 + RATE0 and Training.stats.dropped - dropped0 == 8 - RATE0, ("accepted %d, level %d"):format(got, lv("walk")))
		T.BUY_RATE = 1000
		fresh()

		-- every track: level 1 -> max, each purchase charged exactly its price once; then 'cap' with nothing changed
		local okAll, detail = true, {}
		for _, t in ipairs(NEW) do
			local row = T.TRACKS[t]
			for i = 1, row.max - 1 do
				setCash(row.COST[i] + 7)
				local c0 = prof().cash
				local w = buy(t, i)
				if w ~= nil or lv(t) ~= i + 1 or not near(c0 - prof().cash, row.COST[i]) or not near(prof().cash, 7) then
					okAll = false
					table.insert(detail, ("%s %d: %s lv %s paid %s"):format(t, i, tostring(w), tostring(lv(t)), s(c0 - prof().cash)))
					break
				end
			end
			setCash(1e15)
			local before = snapUp()
			if buy(t) ~= "cap" or snapUp() ~= before then okAll = false; table.insert(detail, t .. " cap") end
		end
		L.check(ctx, "each track 1 -> max: every purchase spends exactly Config.Training.COST[i], once; at max 'cap', nothing changed", okAll, table.concat(detail, "; "))
		fresh()

		-- refusals, each with nothing changed
		setCash(100)
		local before = snapUp()
		L.check(ctx, "'cash': $100 for the $300 Run Speed level", buy("walk") == "cash" and snapUp() == before)
		local badOk = Training.buy(p, nil) == "bad" and Training.buy(p, "walk") == "bad" and buy(1) == "bad" and buy("strength") == "bad" and buy("speed") == "bad"
			and buy("x") == "bad" and buy(("w"):rep(500)) == "bad" and buy("walk", 0 / 0) == "bad" and buy("walk", 1.5) == "bad" and buy("walk", math.huge) == "bad" and buy("walk", "1") == "bad"
		L.check(ctx, "'bad': nil, a string payload, a number track, strength/speed (Bag's), an unknown or 500-char track, expect NaN / 1.5 / inf / '1'", badOk and snapUp() == before)
		setCash(1000)
		before = snapUp()
		L.check(ctx, "'stale': expect 2 while the level is 1 (a double tap buys once)", buy("walk", 2) == "stale" and snapUp() == before)
		L.check(ctx, "expect 1 at level 1: bought; the same expect again: 'stale'", buy("walk", 1) == nil and lv("walk") == 2 and buy("walk", 1) == "stale" and lv("walk") == 2, snapUp())
		passes({ pass_fast_carry = "on" })
		setCash(1e6)
		before = snapUp()
		local st = Training.statePayload(p)
		L.check(ctx, "pet_zoom (Fast Carry pass) owner: carry 'included', hidden in Upgrades.State, other tracks still sold", buy("carry") == "included" and snapUp() == before and st.hidden.carry == true and buy("focus") == nil, snapUp())
		passes()
		grant("z1_t1") -- on the head, as if beaten
		before = snapUp()
		L.check(ctx, "'carrying': a boss on the head refuses a track outside WHILE_CARRYING_OK (focus; REL-UPG-1: walk and carry are allowed)", Carry.get(p) ~= nil and buy("focus") == "carrying" and snapUp() == before, L.carryState(ctx))
		local wl = lv("walk")
		L.check(ctx, "REL-UPG-1: walk is bought while carrying", Carry.get(p) ~= nil and buy("walk") == nil and lv("walk") == wl + 1, snapUp())
		clearCarry()
		task.wait(0.2)
		L.check(ctx, "after the carry ends: bought", buy("walk") == nil, snapUp())

		-- the bought-cash rule: earned cash is spent first, boughtCash never above cash
		fresh()
		setCash(1000)
		L.hook(ctx, "SetBoughtCash", 600)
		task.wait(0.2)
		buy("walk") -- $300
		L.check(ctx, "spend $300 of $1,000 with $600 bought: cash 700, boughtCash 600 (earned spent first)", near(prof().cash, 700) and near(prof().boughtCash, 600), ("%s / %s"):format(s(prof().cash), s(prof().boughtCash)))
		buy("walk") -- $900 > 700: refused
		setCash(900)
		task.wait(0.1)
		local bc = prof().boughtCash
		buy("walk")
		L.check(ctx, "spend $900 of $900: cash 0, boughtCash 0 (min of the two)", near(prof().cash, 0) and near(prof().boughtCash, 0), ("%s / %s (bought before %s)"):format(s(prof().cash), s(prof().boughtCash), s(bc)))
		workspace:SetAttribute("HFB_SetBoughtCash", nil)

		-- Upgrades.State: levels, next, hidden, affordable (the green dot) follow cash
		fresh()
		setCash(0)
		local s0 = Training.statePayload(p)
		local shapeOk = type(s0.levels) == "table" and type(s0.next) == "table" and type(s0.hidden) == "table" and type(s0.affordable) == "boolean"
		for _, t in ipairs(NEW) do if s0.levels[t] ~= 1 or s0.next[t] ~= T.TRACKS[t].COST[1] then shapeOk = false end end
		L.check(ctx, "State: every track level 1, next = the first price; $0: not affordable", shapeOk and s0.affordable == false)
		setCash(150) -- Punch Strength's first level is $150 (Config.Bag), no new track is
		L.check(ctx, "State: $150 affords Punch Strength only: affordable true (the tile's dot counts Strength and Speed)", Training.statePayload(p).affordable == (Config.Bag.nextStrengthCost(1) <= 150 or Config.Bag.nextSpeedCost(1) <= 150))
		setCash(1e15)
		setLevels({ walk = T.TRACKS.walk.max })
		local s2 = Training.statePayload(p)
		L.check(ctx, "State at Run Speed max: no next price for walk, level 13 (LVL-1)", s2.next.walk == nil and s2.levels.walk == T.TRACKS.walk.max)
		local n0 = Training.stats.states
		Training.sendState(p)
		Training.sendState(p)
		L.check(ctx, "State is sent only when it changed (two sends of the same state: none)", Training.stats.states == n0, Training.stats.states - n0)
		setCash(0)
		task.wait(0.1)
		L.check(ctx, "cash falling below every price re-sends State (affordable true -> false)", Training.stats.states > n0, Training.stats.states - n0)
		L.check(ctx, "refusals were counted by reason", (Training.stats.refused.cash or 0) > 0 and (Training.stats.refused.bad or 0) >= 11 and (Training.stats.refused.stale or 0) >= 2 and (Training.stats.refused.included or 0) >= 1 and (Training.stats.refused.carrying or 0) >= 1 and (Training.stats.refused.cap or 0) >= 7)

	elseif ctx.phase == "b" then
		T.BUY_RATE = 1000
		local hum = ctx.hum
		-- Boosts values at each track's max, alone and with every pet (D 3.1 formulas)
		setLevels({ walk = 13, carry = 6, focus = 15, hearts = 5, mult = 21, cash = 11, vault = 7 }) -- LVL-1 maxes
		local v = Boosts.summary(p)
		L.check(ctx, "every track at max (LVL-1): walk 60, carryShare 1.00, zone 1.42, hearts 7, power 2.00, income 1.50, padCap 28,800",
			near(v.walk, 60) and near(v.carryShare, 1) and near(v.zone, 1.42) and v.hearts == 7 and near(v.power, 2) and near(v.income, 1.5) and v.padCap == 28800,
			game:GetService("HttpService"):JSONEncode(v))
		passes({ pass_2x_power = "on", pass_2x_cash = "on", pass_fast_carry = "on", pass_pet_guard = "on", pass_pet_focus = "on", pass_pet_vault = "on" })
		v = Boosts.summary(p)
		L.check(ctx, "with the pets (LVL-1): walk 75, carry 75, zone 1.775, hearts 9 (cap), power 4, income 3, padCap 43,200 (cap)",
			near(v.walk, 75) and near(Boosts.carrySpeed(p), 75) and near(v.zone, 1.775) and v.hearts == 9 and near(v.power, 4) and near(v.income, 3) and v.padCap == 43200,
			game:GetService("HttpService"):JSONEncode(v))
		passes()
		setLevels({ walk = 1, carry = 1, focus = 1, hearts = 1, mult = 1, cash = 1, vault = 1 })
		v = Boosts.summary(p)
		L.check(ctx, "back at level 1: every key at its base (36, 0.75, 1, 3, 1, 1, 7,200)", near(v.walk, 36) and near(v.carryShare, 0.75) and near(v.zone, 1) and v.hearts == 3 and near(v.power, 1) and near(v.income, 1) and v.padCap == 7200)

		-- Run Speed: the Humanoid's WalkSpeed, bought level by level (Carry applies Boosts on change)
		setCash(1e9)
		local speeds, okW = {}, true
		for i = 1, 8 do
			buy("walk")
			local want = 36 + 2.25 * i -- LVL-1: x1.5 of 24 + 1.5 x i
			local got = L.waitFor(function() return near(hum.WalkSpeed, want) end, 2)
			table.insert(speeds, s(hum.WalkSpeed))
			if not got then okW = false end
		end
		L.check(ctx, "Run Speed bought 8 times: WalkSpeed 38.25, 40.5, ... 54 (LVL-1; measured on the Humanoid each time)", okW, table.concat(speeds, ","))
		-- Carry Speed: walk x share while carrying, measured on the Humanoid
		grant("z1_t1")
		local share1 = if Config.Carry.SLOWDOWN then 0.75 else 1 -- REL-CARRY-13: SLOWDOWN off = the carrier keeps the run speed
		local c1 = L.waitFor(function() return near(hum.WalkSpeed, 54 * share1) end, 2)
		L.check(ctx, ("carrying at Run 54, Carry level 1: WalkSpeed %s (SLOWDOWN=%s)"):format(tostring(54 * share1), tostring(Config.Carry.SLOWDOWN)), c1 == true, hum.WalkSpeed)
		clearCarry()
		task.wait(0.2)
		for _ = 1, 5 do buy("carry") end
		grant("z1_t1")
		local c2 = L.waitFor(function() return near(hum.WalkSpeed, 54) end, 2)
		L.check(ctx, "Carry bought 5 times (level 6): carrying at 54 (100% of run), Carry.speed 54", c2 == true and near(Carry.speed(p), 54), ("%s / %s"):format(s(hum.WalkSpeed), s(Carry.speed(p))))
		-- the hazard slack follows the carry speed (D 3.1: 1.5 x carry / 18)
		L.check(ctx, "hazard tolerance (LVL-1): 2.25 at carry 27, 4.5 at 54, 6.25 at 75, 6.67 at 80+ (clamp); this carrier 4.5", near(Config.Hazards.toleranceFor(27), 2.25) and near(Config.Hazards.toleranceFor(54), 4.5) and near(Config.Hazards.toleranceFor(75), 6.25) and near(Config.Hazards.toleranceFor(100), 1.5 * 80 / 18) and near(Config.Hazards.toleranceFor(Carry.speed(p)), 4.5), Config.Hazards.toleranceFor(Carry.speed(p)))
		-- Shared/Hazards honours the tolerance it is given: a body 2.0 .. 2.9 studs inside the log hits at 1.5 and not at 3.0
		local track = Hazards.track(1)
		local probeOk, probeDetail = false, "no log track in the place"
		if track then
			for k = 0, 40 do
				local tt = Zones.now() + k * 0.25
				local vol = SH.volumes(1, track, tt)[1]
				if vol then
					local cf = SH.toWorld(track, vol)
					for d = 0, 30 do
						for _, dir in ipairs({ cf.RightVector, cf.LookVector, -cf.RightVector, -cf.LookVector }) do
							local pos = cf.Position + dir * (d * 0.25)
							local _, gap = SH.nearest(1, track, pos, tt)
							if gap < -2.0 and gap > -2.9 then
								local h15 = SH.hitsId(1, track, pos, tt, 1.5)
								local h30 = SH.hitsId(1, track, pos, tt, 3.0)
								local hDef = SH.hitsId(1, track, pos, tt)
								probeOk = h15 == true and h30 == false and hDef == true
								probeDetail = ("gap %s: at 1.5 %s, at 3.0 %s, default %s"):format(s(gap), tostring(h15), tostring(h30), tostring(hDef))
								break
							end
						end
						if probeDetail ~= "no log track in the place" then break end
					end
				end
				if probeDetail ~= "no log track in the place" then break end
			end
		end
		L.check(ctx, "Shared/Hazards.hitsId takes the tolerance (a body 2.0..2.9 inside: hit at 1.5, not at 3.0; default 1.5)", probeOk, probeDetail)
		clearCarry()
		task.wait(0.2)
		L.check(ctx, "after the carry: WalkSpeed back to 54", L.waitFor(function() return near(hum.WalkSpeed, 54) end, 2) == true, hum.WalkSpeed)

		-- Steady Hands: the perfect half-width Punch.zoneFor gives (bag; Speed 1, Power 0)
		setLevels({ focus = 1 })
		local w1 = Punch.zoneFor(p, nil).w3
		for _ = 1, 10 do buy("focus") end
		local w11 = Punch.zoneFor(p, nil).w3
		L.check(ctx, "Steady Hands bought 10 times: the bag's perfect half-width x1.30 (Punch.zoneFor)", lv("focus") == 11 and near(w11 / w1, 1.3, 1e-6), ("%s -> %s s (x%s)"):format(s(w1), s(w11), s(w11 / w1)))

		-- Strength Multiplier: Power per huss and the Power a bag huss adds
		L.hook(ctx, "SetPower", 0)
		task.wait(0.2)
		local g1 = Bag.value(p, "three", 1)
		setCash(1e15) -- W3 integration: the 20 Strength Multiplier levels cost about $503B in all (1e9 bought 13)
		for _ = 1, 20 do buy("mult") end
		local g21 = Bag.value(p, "three", 1)
		local p0 = prof().power
		local added = Bag.applyBeat(p, "three", 3)
		L.check(ctx, "Strength Multiplier bought 20 times: Power per huss x2.00; a big huss adds exactly Bag.value (Power rises by it)", lv("mult") == 21 and near(g21 / g1, 2, 1e-9) and near(prof().power - p0, added) and near(added, Bag.value(p, "three", 3)), ("%s -> %s, +%s"):format(s(g1), s(g21), s(added)))
		workspace:SetAttribute("HFB_SetPower", nil)

		-- Cash Boost: income, with the pad settled at the old multiplier first
		grant("z1_t1,to=1")
		local b = at(1)
		local base = Income.perSecond(b.creatureId, b.level) * Config.Rebirth.INCOME_MULT(prof().rebirths)
		L.check(ctx, "a Chomp Frog on spot 1 earning its base rate", b ~= nil and near(Income.rate(prof(), b, Income.mult(p)), base), base)
		addTime(100)
		buy("cash")
		b = at(1)
		L.check(ctx, "Cash Boost level 2: the pad was settled at x1.00 first (100 s x base), stamp moved to now", near(b.padCash, 100 * base, base + 1e-6) and near(Income.mult(p), 1.05 * Config.Rebirth.INCOME_MULT(prof().rebirths)), ("pad %s, mult %s"):format(s(b.padCash), s(Income.mult(p))))
		addTime(100)
		local onPad = Income.onPad(prof(), at(1), Zones.now(), Income.mult(p))
		L.check(ctx, "100 s later: +100 s x base x 1.05 on top", near(onPad, 100 * base + 100 * base * 1.05, 2 * base + 1e-6), onPad)
		setCash(1e15) -- the 10 Cash Boost levels cost about $24.9B in all
		for _ = 1, 9 do buy("cash") end
		L.check(ctx, "Cash Boost level 11: Income.mult x1.50; Base.State income of the spot = base x 1.50", lv("cash") == 11 and near(Income.mult(p), 1.5 * Config.Rebirth.INCOME_MULT(prof().rebirths)) and near(Base.payload(Session.plot(p)).spots[1].income, base * 1.5), Base.payload(Session.plot(p)).spots[1].income)

		-- Pad Vault: the cap online (pads), in Base.State, and offline (LeaveAt)
		fresh()
		T.BUY_RATE = 1000
		grant("z1_t1,to=1")
		local r = Income.rate(prof(), at(1), Income.mult(p))
		addTime(8 * 3600)
		local full1 = Income.onPad(prof(), at(1), Zones.now(), Income.mult(p))
		L.check(ctx, "vault 1, 8 h unsettled: the pad holds 2 h (7,200 s x rate)", near(full1, 7200 * r, r + 1e-6), full1)
		setCash(1e9)
		buy("vault")
		local afterBuy = at(1).padCash
		L.check(ctx, "buying Pad Vault settles at the OLD cap: still 2 h on the pad (no back pay for the 6 h past it)", near(afterBuy, 7200 * r, r + 1e-6) and Income.capSeconds(p) == 3 * 3600, ("%s, cap %s"):format(s(afterBuy), s(Income.capSeconds(p))))
		for _ = 1, 3 do buy("vault") end
		addTime(8 * 3600)
		local full5 = Income.onPad(prof(), at(1), Zones.now(), Income.mult(p))
		L.check(ctx, "vault 5, 8 h later: the pad holds 6 h (21,600 s x rate)", lv("vault") == 5 and near(full5, 21600 * r, r + 1e-6), full5)
		L.check(ctx, "Base.State capSeconds = 21,600 (the client's pad counter caps there)", Base.payload(Session.plot(p)).spots[1].capSeconds == 21600)
		passes({ pass_pet_vault = "on" })
		addTime(12 * 3600)
		local full10 = Income.onPad(prof(), at(1), Zones.now(), Income.mult(p))
		L.check(ctx, "with pet_vault: 10 h (36,000 s x rate)", near(full10, 36000 * r, r + 1e-6) and Income.capSeconds(p) == 36000, full10)
		passes()
		-- offline: leave 8 h ago (LeaveAt), the summary caps each pad at 6 h
		local cash0 = prof().cash
		Session.mutate(p, function(q) for _, bb in ipairs(q.bosses) do bb.padCash = 0; bb.padStamp = Zones.now() end end)
		workspace:SetAttribute("HFB_LeaveAt", nil)
		task.wait(0.05)
		TestHooks.reports.offline = nil
		L.hook(ctx, "LeaveAt", 8 * 3600)
		local off = L.waitFor(function() local x = TestHooks.reports.offline; return x and x.userId == p.UserId and x end, 3)
		local per = off and off.summary and off.summary.perBoss and off.summary.perBoss[at(1).uid]
		L.check(ctx, "offline 8 h at vault 5: the summary pays 6 h of the pad (21,600 s x rate), not 2 h and not 8 h", per ~= nil and near(per, math.floor(21600 * r), r + 1), ("%s (6 h %s)"):format(s(per), s(21600 * r)))
		require(SSS.Systems.Offline).cancel(p)
		workspace:SetAttribute("HFB_LeaveAt", nil)
		L.check(ctx, "no cash was paid by the summary itself", near(prof().cash, cash0), prof().cash)

	elseif ctx.phase == "c" then
		T.BUY_RATE = 1000
		-- Extra Hearts: a real fight starts with 3 + (L-1) hearts and is lost after exactly that many lost hearts
		setCash(1e9)
		for _ = 1, 3 do buy("hearts") end
		L.check(ctx, "Extra Hearts bought 3 times: level 4, Boosts hearts 6", lv("hearts") == 4 and Boosts.get(p, "hearts") == 6, Boosts.get(p, "hearts"))
		L.hook(ctx, "SetPower", 1000)
		task.wait(0.2)
		local Roam = require(SSS.Systems.Roam)
		local f, where = nil, "none"
		local tried = {}
		-- M3-F1-1's roamer start (z1_anchor) when it has landed; else the M2 pad start (z1_fixed)
		if Roam.get("z1_anchor") then
			local bp = Roam.positionAt("z1_anchor", Zones.now())
			if bp then
				L.tp(ctx, Vector3.new(bp.X + 4, bp.Y + 3, bp.Z))
				task.wait(0.2)
				f = Fight.begin(p, "z1_anchor")
				table.insert(tried, "z1_anchor")
				where = "z1_anchor"
			end
		end
		if not f and Zones.pad and Zones.pad("z1_anchor") then
			L.tp(ctx, L.nearBoss(ctx, "z1_anchor"))
			task.wait(0.2)
			f = Fight.begin(p, "z1_anchor")
			table.insert(tried, "z1_anchor")
			where = "z1_anchor"
		end
		L.check(ctx, "a fight starts (" .. table.concat(tried, ", ") .. ") with 6 hearts", f ~= nil and f.hearts == 6, f and f.hearts or where)
		if f then
			local before = snapUp()
			L.check(ctx, "'fight': no purchase during a fight, nothing changed", buy("walk") == "fight" and snapUp() == before)
			local lost = 0
			while Fight.get(p) == f and lost < 10 do
				Fight.miss(p, "stall")
				lost += 1
			end
			L.check(ctx, "the fight is lost after exactly 6 lost hearts", lost == 6 and Fight.get(p) == nil, lost)
		end
		task.wait(0.3)
		workspace:SetAttribute("HFB_SetPower", nil)

		-- saves and reloads: buy, save, leave, rejoin: the levels and their effects come back
		fresh()
		T.BUY_RATE = 1000
		setCash(1e9)
		buy("walk"); buy("walk"); buy("carry"); buy("focus"); buy("hearts"); buy("mult"); buy("mult"); buy("cash"); buy("vault")
		local want = snapUp()
		local okS = Session.save(p, "check")
		L.check(ctx, "bought: walk 3, carry 2, focus 2, hearts 2, mult 3, cash 2, vault 2; saved", okS == true and lv("walk") == 3 and lv("mult") == 3, want)
		local _, rec = Session._test.rawRead(p.UserId)
		L.check(ctx, "the saved record holds upgrades with those levels (schema v3)", type(rec) == "table" and type(rec.upgrades) == "table" and rec.upgrades.walk == 3 and rec.upgrades.vault == 2 and rec.version >= 3, rec and rec.version) -- M5-C-1: v4 since M5
		TestHooks.reports.leave = nil
		L.hook(ctx, "Leave", true)
		local lvR = L.waitFor(function() local x = TestHooks.reports.leave; return x and x.userId == p.UserId and x end, 15)
		L.check(ctx, "Leave: final save written", lvR and lvR.status == "saved", lvR and lvR.status)
		L.hook(ctx, "Rejoin", true)
		L.waitFor(function() return Session.state(p) == "live" and Session.get(p) ~= nil end, 20)
		task.wait(0.5)
		L.check(ctx, "Rejoin: the same levels and cash", Session.get(p) ~= nil and snapUp() == want, Session.get(p) and snapUp())
		local function hws() local h = ctx.p.Character and ctx.p.Character:FindFirstChildOfClass("Humanoid"); return h and h.WalkSpeed or 0 end
		local wsOk = L.waitFor(function() return near(hws(), 40.5) end, 3) == true -- LVL-1: walk 3 = 36 + 4.5 (was 27)
		L.check(ctx, "and their effects: walk 40.5, hearts 4, power 1.10, padCap 10,800 (Boosts), Humanoid WalkSpeed 40.5 (LVL-1)", near(Boosts.get(p, "walk"), 40.5) and Boosts.get(p, "hearts") == 4 and near(Boosts.get(p, "power"), 1.1) and Boosts.get(p, "padCap") == 10800 and wsOk,
			("walk %s hearts %s power %s padCap %s, Humanoid %s"):format(s(Boosts.get(p, "walk")), s(Boosts.get(p, "hearts")), s(Boosts.get(p, "power")), s(Boosts.get(p, "padCap")), s(hws())))
		workspace:SetAttribute("HFB_Leave", nil)
		workspace:SetAttribute("HFB_Rejoin", nil)

		-- rebirth resets every track (with Strength and Speed); the rebirth multiplier stays
		local resets0 = Training.stats.resets
		L.hook(ctx, "SetPower", Config.Rebirth.REQUIRED[1])
		task.wait(0.3)
		local res = Rebirth.request(p, { confirmed = true })
		task.wait(0.3)
		local allOne = true
		for _, t in ipairs(NEW) do if lv(t) ~= 1 then allOne = false end end
		L.check(ctx, "rebirth accepted: every new track back to 1, rebirths 1", res and res.ok == true and allOne and prof().rebirths == 1 and Training.stats.resets == resets0 + 1, snapUp())
		L.check(ctx, "after the rebirth: walk 36, hearts 3, power 1 (Boosts), padCap 7,200; the rebirth multiplier is separate (Bag.mult 1 x rebirth)", near(Boosts.get(p, "walk"), 36) and Boosts.get(p, "hearts") == 3 and near(Boosts.get(p, "power"), 1) and Boosts.get(p, "padCap") == 7200 and near(Bag.mult(p), Config.Rebirth.POWER_MULT(1)), Bag.mult(p))
		local okR = Session.save(p, "check")
		local _, rec2 = Session._test.rawRead(p.UserId)
		L.check(ctx, "the reset is in the saved record", okR == true and type(rec2) == "table" and rec2.upgrades and rec2.upgrades.walk == 1 and rec2.upgrades.mult == 1, rec2 and rec2.upgrades and rec2.upgrades.walk)
		workspace:SetAttribute("HFB_SetPower", nil)
		L.hook(ctx, "SetRebirths", 0)
		task.wait(0.2)
		workspace:SetAttribute("HFB_SetRebirths", nil)
	else
		L.check(ctx, "phase is a, b or c", false, ctx.phase)
	end

	T.BUY_RATE = RATE0
	fresh()
	workspace:SetAttribute("HFB_ClockOffset", nil)
	workspace:SetAttribute("HFB_GrantBoss", nil)
	L.finish(ctx)
end
