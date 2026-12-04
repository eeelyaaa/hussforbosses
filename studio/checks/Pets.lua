if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-F9-4: the pets server (F9; requirements/m3-feedback-design.md section 5, m3-feedback-contract.md sections 1, 4).
-- PLAY MODE, installed into ServerStorage.TmpChecks next to CheckLib (CheckAll "install", then this file from the sync
-- server), like Robux.lua. Each phase is one play call under 60 s. No real purchase: Shop.setPromptFn is stubbed by
-- CheckLib, grants go through Passes.hint (what PromptGamePassPurchaseFinished(true) calls) and the FakeReceipt hook,
-- and ownership is forced per pet with PassOwned on EVERY pass key, the four new pet passes included (the Studio
-- account owns 2x Power, 2x Cash and Fast Carry for real, so nothing is left to Roblox's answer unless a row says so).
--   { phase = "a" }  each pet forced on alone, then off: its benefit measured where the game uses it (Bag.value and
--                    Bag.mult, Income.mult and a placed boss's income, WalkSpeed and Carry.speed, a fight's hearts and a
--                    beat's damage, Punch.zoneFor's perfect width, Boosts padCap); SF2: pet_vault / pet_cash bought settle
--                    the pads at the old cap and rate first (a capped 2 h summary pays 2 h); all seven at once (each counted once:
--                    2x Power is x2, not x4); all off again = the base values; Player attributes Boost_<key>.
--   { phase = "b" }  Pets.Show: the default (three owned in Config.Pets.ORDER), every refusal (bad, tooMany, notOwned)
--                    with nothing changed and a Pets.Result, a valid list saved and sent (State to the owner, Followers
--                    to all), the rate in Net, a saved pet whose pass reads not-owned is hidden but kept in the save, a
--                    FAILED pass check (Passes.setAskFn) is unknown, not "not owned for the session": the retry answer
--                    brings the pet and its benefit back.
--   { phase = "c" }  id 0 never prompts (the four new pet passes) while an M2 pet pass still prompts (stubbed); a
--                    confirmed purchase puts the pet first in petsShown once (hook path, FakeReceipt path, and the
--                    Roblox-confirmed path through Passes.setAskFn); a join's answer reorders nothing; benefits stay on
--                    for pets not shown; rebirth keeps petsShown and every benefit; petsShown survives Leave + Rejoin.
-- Leaves the profile wiped, the ask seam and the retry gap restored and every hook cleared.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local Ids = require(RS.Shared.Ids)
local Config, Net, Session, Carry, Bag, Income, Fight = L.Config, L.Net, L.Session, L.Carry, L.Bag, L.Income, L.Fight
local Shop = L.Shop
local Passes = require(SSS.Systems.Passes)
local Boosts = require(SSS.Systems.Boosts)
local Pets = require(SSS.Systems.Pets)
local Punch = require(SSS.Systems.Punch)
local Rebirth = require(SSS.Systems.Rebirth)
local s = L.s

local ctx = L.begin("Pets", ARGS)
local p = ctx.p
L.rootY(ctx)
local function C(label, ok, detail) return L.check(ctx, label, ok, detail) end
local function prof() return Session.get(p) end
local function near(a, b, tol) return typeof(a) == "number" and typeof(b) == "number" and math.abs(a - b) <= (tol or 1e-6) end
local function list(t) return "{" .. table.concat(t or {}, ",") .. "}" end
local function same(a, b)
	if #a ~= #b then return false end
	for i = 1, #a do if a[i] ~= b[i] then return false end end
	return true
end
local function base(key) return Config.Boosts.KEYS[key].base(Config) end

-- every Pets s2c message, in order
local sent = {}
local origFire, origFireAll = Net.fire, Net.fireAll
Net.fire = function(family, name, player, payload)
	if family == "Pets" and player == p then table.insert(sent, { name = name, payload = payload, at = os.clock() }) end
	return origFire(family, name, player, payload)
end
Net.fireAll = function(family, name, payload)
	if family == "Pets" then table.insert(sent, { name = name, payload = payload, all = true, at = os.clock() }) end
	return origFireAll(family, name, payload)
end
local function lastSent(name, since)
	for i = #sent, (since or 0) + 1, -1 do
		if sent[i].name == name then return sent[i].payload, sent[i] end
	end
	return nil
end
local function rowFor(payload)
	for _, r in ipairs(payload and payload.players or {}) do
		if r.userId == p.UserId then return r end
	end
	return nil
end

-- ownership: every pass key named, pets in `on` owned, everything else off; `omit` = a pass left to Roblox's answer
local PET_OF = {}
for _, petId in ipairs(Config.Pets.ORDER) do PET_OF[Config.Pets.PASS[petId]] = petId end
local function own(on, omit)
	on = on or {}
	local parts = {}
	for _, k in ipairs(Passes.KEYS) do
		if k ~= omit then
			local pet = PET_OF[k]
			table.insert(parts, k .. "=" .. ((pet and on[pet]) and "on" or "off"))
		end
	end
	L.hook(ctx, "PassOwned", table.concat(parts, ","))
	task.wait(0.2)
	Boosts.refresh(p)
	task.wait(0.1)
end
local function one(petId) own({ [petId] = true }) end

local origGap = Config.Shop.PASS_RETRY_GAP_S
local ok, err = pcall(function()
	-- auto-collect-pass (2026-12-01; changed row): + pass_auto_collect
	C("Passes.KEYS = Ids.PASSES (the 7 M2 passes + the 4 pet passes, W3, + Auto Collect); each pet's pass is one of them", #Passes.KEYS == #Ids.PASSES and #Ids.PASSES == 7 + #Ids.PET_PASSES_NEW + 1
		and (function() for _, id in ipairs(Ids.PETS) do if not Passes.isKey(Config.Pets.PASS[id]) then return false end end return true end)(), #Passes.KEYS)
	L.hook(ctx, "Wipe", true)
	task.wait(0.5)

	if ctx.phase == "a" then
		own({})
		local b0 = { mult = Bag.mult(p), value = Bag.value(p, "three", 3), income = Income.mult(p, prof()) }
		C("a0 all off: every Boosts key at its base (power 1, damage 1, zone 1, hearts 3, income 1, walk 36, carryShare 0.75, padCap 7200)",
			(function() for _, k in ipairs(Ids.BOOST_KEYS) do if not near(Boosts.get(p, k), base(k)) then return false end end return true end)(), Boosts.summary(p) and ("walk " .. s(Boosts.get(p, "walk"))))

		-- pet_power: 2x Power from every bag huss
		one("pet_power")
		C("a1 pet_power: Bag.mult x2 and a Big huss's Power x2 (counted once)", near(Bag.mult(p), 2 * b0.mult) and near(Bag.value(p, "three", 3), 2 * b0.value), ("%s -> %s"):format(s(b0.value), s(Bag.value(p, "three", 3))))
		C("a1 pet_power: only power moves", near(Boosts.get(p, "income"), 1) and near(Boosts.get(p, "walk"), base("walk")) and near(Boosts.get(p, "hearts"), 3))

		-- pet_cash: 2x income from every boss (a placed Chomp Frog's income per second)
		own({})
		L.hook(ctx, "GrantBoss", "z1_t1,to=1")
		task.wait(0.4)
		local i0 = Shop.incomePerSecond(p)
		one("pet_cash")
		local i1 = Shop.incomePerSecond(p)
		C("a2 pet_cash: Income.mult x2 and a placed boss earns x2 a second", near(Income.mult(p, prof()), 2 * b0.income) and i0 > 0 and near(i1, 2 * i0), ("%s -> %s /s"):format(s(i0), s(i1)))

		-- pet_zoom: run and carry 1.25x, carry at full run speed
		own({})
		task.wait(0.2)
		local w0, c0 = ctx.hum.WalkSpeed, Carry.speed(p)
		one("pet_zoom")
		local zw = Config.Carry.WALK * Config.Pets.BENEFITS.pet_zoom.walk.mult
		L.waitFor(function() return near(ctx.hum.WalkSpeed, zw) end, 2)
		-- REL-CARRY-13: without the slowdown the carry speed before the pet is WALK, not CARRY
		C(("a3 pet_zoom: WalkSpeed %s -> %s and carry %s -> %s (= run speed)"):format(s(w0), s(zw), s(c0), s(zw)),
			near(w0, Config.Carry.WALK) and near(c0, if Config.Carry.SLOWDOWN then Config.Carry.CARRY else Config.Carry.WALK) and near(ctx.hum.WalkSpeed, zw) and near(Carry.speed(p), zw), ("%s %s"):format(s(ctx.hum.WalkSpeed), s(Carry.speed(p))))
		C("a3 pet_zoom: the summary attribute Boost_walk replicates the value", p:GetAttribute(Config.Boosts.ATTR_PREFIX .. "walk") == zw, p:GetAttribute(Config.Boosts.ATTR_PREFIX .. "walk"))
		own({})
		L.waitFor(function() return near(ctx.hum.WalkSpeed, Config.Carry.WALK) end, 2)
		C("a3 pet_zoom off: WalkSpeed back to 36 (LVL-1)", near(ctx.hum.WalkSpeed, Config.Carry.WALK), ctx.hum.WalkSpeed)

		-- pet_focus: perfect zone 1.25x wider (bag)
		local z0 = Punch.zoneFor(p, nil)
		one("pet_focus")
		local z1 = Punch.zoneFor(p, nil)
		C("a4 pet_focus: the perfect half-width x1.25 at the bag (Punch.zoneFor)", near(z1.w3, z0.w3 * 1.25, 1e-9), ("%s -> %s s"):format(s(z0.w3), s(z1.w3)))

		-- pet_vault: +4 h pad cap
		one("pet_vault")
		C("a5 pet_vault: Boosts padCap 7200 -> 21600", near(Boosts.get(p, "padCap"), base("padCap") + 14400), Boosts.get(p, "padCap"))
		-- (M6-PET: the old note "padCap reader not wired" is out of date: Income.capSeconds reads Boosts padCap; phase e row e2 measures it)

		-- SF2 (M3-06, TEAM CALL M3-06-SF2): a pass that changes income or padCap settles every pad at the OLD values first
		do
			local Offline = require(SSS.Systems.Offline)
			local Zones = require(SSS.Systems.Zones)
			local function padNow()
				local q = prof()
				local b = q and q.bosses[1]
				return b and Income.onPad(q, b, Zones.now(), Income.mult(p, q), Income.capSeconds(p)) or 0
			end
			own({})
			local rate = Shop.incomePerSecond(p)
			-- (1) pet_vault bought at a capped offline summary: 10 h away shows 2 h, Collect pays 2 h, the pad keeps no past hours
			ctx.expect = "check"
			Session.mutate(p, function(q) for _, b in ipairs(q.bosses) do b.padCash = 0; b.padStamp = Zones.now() end end)
			ctx.expect = nil
			L.hook(ctx, "LeaveAt", 36000)
			local pend = L.waitFor(function() return Offline.pending(p) end, 3)
			local shown = pend and pend.total or 0
			local st0 = Boosts.stats.settles
			own({ pet_vault = true })
			local paid = Offline.collect(p) or -1
			local left = padNow()
			C("SF2a pet_vault bought with a capped 2 h summary: Collect pays the 2 h shown, the pad keeps no past hours (settled once at the old cap)",
				rate > 0 and near(shown, math.floor(rate * base("padCap")), rate + 1) and paid == shown and left <= rate * 5 and Boosts.stats.settles == st0 + 1,
				("rate %s shown %s paid %s left %s settles +%d"):format(s(rate), s(shown), s(paid), s(left), Boosts.stats.settles - st0))
			workspace:SetAttribute("HFB_LeaveAt", nil)
			-- (2) pet_cash never multiplies cash already on the pad
			own({})
			ctx.expect = "check"
			Session.mutate(p, function(q) local b = q.bosses[1]; if b then b.padCash = 0; b.padStamp = Zones.now() - 1000 end end)
			ctx.expect = nil
			local before = padNow()
			one("pet_cash")
			local after = padNow()
			C("SF2b pet_cash bought with 1000 s unsettled: the pad's cash is the old rate's (x1), the 2x applies from now", before > 0 and near(after, before, rate * 2 * 3 + 1) and Boosts.get(p, "income") == 2,
				("%s -> %s"):format(s(before), s(after)))
			-- (3) a pass that changes neither income nor padCap settles nothing
			local st1 = Boosts.stats.settles
			own({ pet_cash = true, pet_guard = true })
			C("SF2c a pass that changes neither income nor padCap (pet_guard) settles nothing", Boosts.stats.settles == st1, Boosts.stats.settles - st1)
			own({})
		end

		-- pet_guard and pet_brawler: one real fight on the zone 1 fixed boss (hearts at start; a beat's damage before and after brawler)
		own({ pet_guard = true })
		if Carry.get(p) then Carry.lose(p, "check") end
		L.hook(ctx, "SetPower", 1)
		L.hook(ctx, "PadFastBack", 0)
		task.wait(0.3)
		local okPad = L.Zones.pad and L.Zones.pad("z1_anchor") ~= nil
		local f = nil
		if okPad then
			L.tp(ctx, L.nearBoss(ctx, "z1_anchor"))
			task.wait(0.05)
			f = Fight.begin(p, "z1_anchor")
		end
		if C("a6 a fight starts on the zone 1 anchor roamer (z1_anchor; the pads are retired)", f ~= nil, okPad and tostring(Fight.canStart(p, "z1_anchor")) or "no roamer z1_anchor") then
			C("a6 pet_guard: the fight has 3 + 2 = 5 hearts", f.hearts == 5, f.hearts)
			local h0 = f.health
			Fight.applyBeat(p, f.fightId, 990001, "one", 1)
			local d1 = h0 - f.health
			own({ pet_guard = true, pet_brawler = true })
			local h1 = f.health
			Fight.applyBeat(p, f.fightId, 990002, "one", 1)
			local d2 = h1 - f.health
			C("a6 pet_brawler: a beat does x1.5 damage (Power and band unchanged)", d1 > 0 and near(d2, 1.5 * d1, 1e-9) and f.playerPower == 1, ("%s -> %s"):format(s(d1), s(d2)))
			if Fight.get(p) == f then Fight.finish(p, f, "run") end
		end
		own({})
		C("a6 off: hearts 3, damage 1", Boosts.get(p, "hearts") == 3 and near(Boosts.get(p, "damage"), 1))

		-- all seven at once: each benefit once, multiplied
		local all = {}
		for _, id in ipairs(Ids.PETS) do all[id] = true end
		own(all)
		local want = { power = 2, damage = 1.5, zone = 1.25, hearts = 5, income = 2, walk = Config.Carry.WALK * 1.25, carryShare = 1, padCap = base("padCap") + 14400 }
		local bad = {}
		for k, v in pairs(want) do if not near(Boosts.get(p, k), v) then table.insert(bad, k .. "=" .. s(Boosts.get(p, k))) end end
		C("a7 all seven pets: power 2, damage 1.5, zone 1.25, hearts 5, income 2, walk 45, carry 45 (LVL-1), padCap 21600", #bad == 0 and near(Boosts.carrySpeed(p), 45), table.concat(bad, " "))
		C("a7 2x Power counted once with all on (Bag.mult = 2 x the base, not 4)", near(Bag.mult(p), 2 * b0.mult), Bag.mult(p))
		local attrOk = true
		for k, v in pairs(want) do if p:GetAttribute(Config.Boosts.ATTR_PREFIX .. k) ~= Boosts.get(p, k) then attrOk = false end end
		C("a7 Boost_<key> attributes match the server values", attrOk)
		C("a7 Pets.owned = all seven in ORDER", same(Pets.owned(p), Config.Pets.ORDER), list(Pets.owned(p)))
		own({})
		local back = true
		for _, k in ipairs(Ids.BOOST_KEYS) do if not near(Boosts.get(p, k), base(k)) then back = false end end
		C("a8 all off again: every key back at its base, Pets.owned empty", back and #Pets.owned(p) == 0)
	end

	if ctx.phase == "b" then
		local i0 = #sent -- W3 integration: taken before own() (own waits, and the State it causes is sent inside that wait)
		own({ pet_power = true, pet_cash = true, pet_zoom = true, pet_guard = true })
		task.wait(0.2)
		C("b1 nothing saved: shown = the default, the first 3 owned in ORDER", same(Pets.shown(p), { "pet_power", "pet_cash", "pet_zoom" }) and #prof().petsShown == 0, list(Pets.shown(p)))
		local st = lastSent("State", i0)
		C("b1 a pass change sent Pets.State (owned 4, shown 3)", st ~= nil and #st.owned == 4 and #st.shown == 3, st and (list(st.owned) .. " " .. list(st.shown)))
		C("b1 Pets.Show's rate is Config.Pets.SHOW_RATE (Net.onServerEvent limits it)", Net.rateFor("Pets", "Show") == Config.Pets.SHOW_RATE, Net.rateFor("Pets", "Show"))

		local cases = {
			{ "nil payload", nil, "bad" },
			{ "shown a string", { shown = "pet_power" }, "bad" },
			{ "shown numbers", { shown = { 1, 2 } }, "bad" },
			{ "a repeat", { shown = { "pet_power", "pet_power" } }, "bad" },
			{ "an unknown id", { shown = { "pet_x" } }, "bad" },
			{ "a hole", { shown = { [1] = "pet_power", [3] = "pet_cash" } }, "bad" },
			{ "a string key", { shown = { a = "pet_power" } }, "bad" },
			{ "a pass key, not a pet id", { shown = { "pass_2x_power" } }, "bad" },
			{ "20 entries", { shown = table.create(20, "pet_power") }, "bad" },
			{ "4 owned pets", { shown = { "pet_power", "pet_cash", "pet_zoom", "pet_guard" } }, "tooMany" },
			{ "a pet not owned", { shown = { "pet_power", "pet_brawler" } }, "notOwned" },
		}
		for _, c in ipairs(cases) do
			local before = table.clone(prof().petsShown)
			local j = #sent
			local r = Pets.show(p, c[2])
			local res = lastSent("Result", j)
			C(("b2 refused (%s): %s, nothing saved, Pets.Result says so"):format(c[1], c[3]), r == c[3] and same(prof().petsShown, before) and res ~= nil and res.ok == false and res.reason == c[3], tostring(r))
		end

		local j = #sent
		local r = Pets.show(p, { shown = { "pet_guard", "pet_power" } })
		task.wait(0.2)
		local res = lastSent("Result", j)
		local fol = lastSent("Followers", j)
		local st2 = lastSent("State", j)
		C("b3 valid { pet_guard, pet_power }: saved in that order and shown", r == nil and same(prof().petsShown, { "pet_guard", "pet_power" }) and same(Pets.shown(p), { "pet_guard", "pet_power" }), list(prof().petsShown))
		C("b3 Pets.Result ok with the list; Pets.State to the owner", res and res.ok == true and same(res.shown, { "pet_guard", "pet_power" }) and st2 and same(st2.shown, { "pet_guard", "pet_power" }))
		local row = rowFor(fol)
		C("b3 Pets.Followers to everyone: this player's row with shown and owned", fol ~= nil and row ~= nil and same(row.shown, { "pet_guard", "pet_power" }) and #row.owned == 4)
		local nState = 0
		for k = j + 1, #sent do if sent[k].name == "State" then nState += 1 end end
		C("b3 one Show sends State once (changes in one frame are merged)", nState == 1, nState)
		local ok1, why = Session.save(p, "check")
		C("b3 the save writes", ok1 == true, why)

		-- a saved pet whose pass reads not owned: hidden, never removed from the save
		Pets.show(p, { shown = { "pet_guard" } })
		own({ pet_power = true, pet_cash = true, pet_zoom = true })
		C("b4 pet_guard saved but not owned now: shown = none (chosen, never the default; M5 P1), the save still holds it", #Pets.shown(p) == 0 and same(prof().petsShown, { "pet_guard" }), list(Pets.shown(p)) .. " / " .. list(prof().petsShown))
		own({ pet_power = true, pet_cash = true, pet_zoom = true, pet_guard = true })
		C("b4 owned again: shown { pet_guard }", same(Pets.shown(p), { "pet_guard" }), list(Pets.shown(p)))
		local e = #sent
		Pets.show(p, { shown = {} })
		-- M5 P1 (the manager's playtest: "why does removing all pets equip all three"): this row used to assert the bug as the rule.
		C("b5 an empty list is accepted and means NONE follow (petsChosen true)", same(prof().petsShown, {}) and prof().petsChosen == true and #Pets.shown(p) == 0 and lastSent("Result", e) and lastSent("Result", e).ok == true and #lastSent("Result", e).shown == 0)
		C("b5 never chose (petsChosen false, nothing saved): the default, the first 3 owned", same(Pets.resolve({ "pet_power", "pet_cash", "pet_zoom", "pet_guard" }, {}, false), { "pet_power", "pet_cash", "pet_zoom" }))

		-- a FAILED pass check is unknown, retried; the answer brings the pet back (pass_2x_power left to the ask seam)
		Config.Shop.PASS_RETRY_GAP_S = 1
		own({ pet_guard = true }, "pass_2x_power")
		local POW = Passes.id("pass_2x_power")
		local answer = "fail"
		Passes.setAskFn(function(_pl, id)
			if id == POW then
				if answer == "fail" then return false, "check: failed call" end
				return true, true
			end
			return true, false
		end)
		Passes.refetch(p)
		task.wait(0.4)
		C("b6 a failed check: pass_2x_power unknown, pet_power not owned, power 1", Passes.unknown(p, "pass_2x_power") and not table.find(Pets.owned(p), "pet_power") and near(Boosts.get(p, "power"), 1))
		answer = "owned"
		local e2 = #sent
		local back = L.waitFor(function() return table.find(Pets.owned(p), "pet_power") ~= nil end, 4)
		task.wait(0.2)
		local st3 = lastSent("State", e2)
		C("b6 the retry's answer: owned again, power 2, Pets.State lists pet_power", back and near(Boosts.get(p, "power"), 2) and st3 ~= nil and table.find(st3.owned, "pet_power") ~= nil and not Passes.unknown(p, "pass_2x_power"))
		Passes.setAskFn(nil)
		Config.Shop.PASS_RETRY_GAP_S = origGap
		own({})
	end

	if ctx.phase == "c" then
		own({ pet_power = true, pet_cash = true })
		Pets.show(p, { shown = { "pet_power", "pet_cash" } })
		-- id 0 never prompts
		local n0 = #ctx.prompts
		local reasons = {}
		local okZero = true
		for _, k in ipairs(Ids.PET_PASSES_NEW) do
			-- M6-G1 (K22): the four new pet passes have real ids now; buying one would open a (stubbed) prompt and hold the prompt slot
			-- for the rows below, so a pass with an id is only noted, never bought here
			local r = if Passes.id(k) ~= 0 then "has id" else Shop.buy(p, { key = k })
			table.insert(reasons, k .. ":" .. tostring(r))
			if Passes.id(k) ~= 0 then
				L.note(ctx, k .. " has a real id now (" .. Passes.id(k) .. "): the id-0 row does not apply to it")
			elseif not (r == "bad" or r == "unknown") or Shop.prompt(p, k) ~= false then
				okZero = false
			end
		end
		C("c1 the four new pet passes (id 0): Shop.Buy refused, Shop.prompt false, no prompt opened", okZero and #ctx.prompts == n0, table.concat(reasons, " "))
		C("c1 an owned pet pass (pet_power): Shop.Buy refused 'owned', no prompt", Shop.buy(p, { key = "pass_2x_power" }) == "owned" and #ctx.prompts == n0)
		own({ pet_cash = true })
		local r = Shop.buy(p, { key = Config.Pets.PASS.pet_power })
		local pr = ctx.prompts[#ctx.prompts]
		C("c1 a pet with a real id, not owned: Shop.Buy opens the (stubbed) pass prompt with its id", r == nil and pr ~= nil and pr.kind == "pass" and pr.id == Passes.id("pass_2x_power"), tostring(r))
		if Shop.promptOpen(p) then local o = Shop.promptOpen(p); Shop.promptClosed(p, o.id, false) end

		-- a join's answer (the hook) reorders nothing; a confirmed purchase does, once
		own({ pet_power = true, pet_cash = true, pet_guard = true })
		C("c2 pet_guard owned by an answer, not a purchase: petsShown unchanged", same(prof().petsShown, { "pet_power", "pet_cash" }), list(prof().petsShown))
		local b0 = #Pets.stats.bought
		Passes.hint(p, "pass_pet_guard")
		L.waitFor(function() return #Pets.stats.bought > b0 end, 2)
		task.wait(0.2)
		C("c3 purchase confirmed (hint, hook path): pet_guard first, saved; hearts 5 at once", same(prof().petsShown, { "pet_guard", "pet_power", "pet_cash" }) and #Pets.stats.bought == b0 + 1 and Boosts.get(p, "hearts") == 5, list(prof().petsShown))
		L.TestHooks.reports.receipt = nil
		L.hook(ctx, "FakeReceipt", "pass_pet_guard")
		L.waitFor(function() return L.TestHooks.reports.receipt end, 2)
		Passes.hint(p, "pass_pet_guard")
		task.wait(0.4)
		C("c3 the same purchase again (FakeReceipt and a second hint): granted once, nothing rewritten", #Pets.stats.bought == b0 + 1 and same(prof().petsShown, { "pet_guard", "pet_power", "pet_cash" }) and L.TestHooks.reports.receipt and L.TestHooks.reports.receipt.decision == "hint")
		own({ pet_power = true, pet_cash = true, pet_guard = true, pet_focus = true })
		Passes.hint(p, "pass_pet_focus")
		L.waitFor(function() return #Pets.stats.bought > b0 + 1 end, 2)
		task.wait(0.2)
		-- M5 design section 11 (P1 fix): the player has chosen (the Show above), so a bought pet joins only below FOLLOW_MAX and
		-- never pushes a chosen one out (this row used to expect the oldest to drop off).
		C("c4 a fourth pet bought with three chosen: it does not push one out", same(prof().petsShown, { "pet_guard", "pet_power", "pet_cash" }) and not table.find(Pets.shown(p), "pet_focus"), list(prof().petsShown))
		C("c4 pet_focus not shown: every owned benefit still on (income 2 from pet_cash)", near(Boosts.get(p, "income"), 2))

		-- the Roblox-confirmed path: pass_2x_power left to the ask seam, not owned, then bought
		local answer = false
		Passes.setAskFn(function(_pl, id)
			if id == Passes.id("pass_2x_power") then return true, answer end
			return true, false
		end)
		own({ pet_cash = true, pet_guard = true, pet_focus = true }, "pass_2x_power")
		Passes.refetch(p)
		L.waitFor(function() return Passes.source(p, "pass_2x_power") == "roblox" and not Passes.owns(p, "pass_2x_power") end, 2)
		C("c5 Roblox says pet_power not owned: power 1, hidden from shown, kept in the save", near(Boosts.get(p, "power"), 1) and not table.find(Pets.shown(p), "pet_power") and table.find(prof().petsShown, "pet_power") ~= nil)
		answer = true
		local b1 = #Pets.stats.bought
		Passes.hint(p, "pass_2x_power") -- what PromptGamePassPurchaseFinished(true) calls; re-verified with UserOwnsGamePassAsync
		L.waitFor(function() return #Pets.stats.bought > b1 end, 3)
		task.wait(0.2)
		C("c5 purchase re-verified by Roblox: owned, power 2 at once, pet_power first (two followed, so it joins)", Passes.owns(p, "pass_2x_power") and near(Boosts.get(p, "power"), 2) and same(prof().petsShown, { "pet_power", "pet_guard", "pet_cash" }), list(prof().petsShown))
		Passes.hint(p, "pass_2x_power")
		task.wait(0.4)
		C("c5 a second Finished for the same pass: nothing rewritten", #Pets.stats.bought == b1 + 1 and same(prof().petsShown, { "pet_power", "pet_guard", "pet_cash" }))
		Passes.setAskFn(nil)
		own({ pet_power = true, pet_cash = true, pet_guard = true, pet_focus = true })

		-- rebirth keeps petsShown and every benefit
		local shown0 = table.clone(prof().petsShown)
		local rb0 = prof().rebirths
		L.hook(ctx, "SetPower", Config.Rebirth.REQUIRED[1] + 1)
		task.wait(0.3)
		local rr = Rebirth.request(p, { confirmed = true })
		task.wait(0.3)
		C("c6 rebirth: petsShown kept, hearts 5, income x2 (pet) on the new rebirth mult, zone 1.25", rr and rr.ok and prof().rebirths == rb0 + 1 and same(prof().petsShown, shown0)
			and Boosts.get(p, "hearts") == 5 and near(Boosts.get(p, "income"), 2) and near(Boosts.get(p, "zone"), 1.25), rr and tostring(rr.reason))

		-- the save: Leave and Rejoin
		L.hook(ctx, "Leave", true)
		L.waitFor(function() return Session.get(p) == nil end, 10)
		local e = #sent
		L.hook(ctx, "Rejoin", true)
		L.waitFor(function() return Session.get(p) ~= nil and Session.state(p) == "live" end, 15)
		task.wait(0.6)
		local st = lastSent("State", e)
		C("c7 after Leave + Rejoin: petsShown loaded as saved, Pets.State sent again", Session.get(p) and same(prof().petsShown, shown0) and st ~= nil and same(st.shown, shown0), list(prof() and prof().petsShown))
		local full = nil
		for k = e + 1, #sent do if sent[k].name == "Followers" and sent[k].payload.full then full = sent[k].payload end end
		C("c7 the joining player got the full Followers list", full ~= nil and rowFor(full) ~= nil)
	end

	if ctx.phase == "d" then
		-- M4-GATE-1: a FRESH profile and Roblox's REAL pass answers (no PassOwned hook): the Studio account owns the three
		-- M2 pet passes for real, so a new player must see them follow within a few seconds of joining.
		L.hook(ctx, "PassOwned", nil)
		L.hook(ctx, "Leave", true)
		L.waitFor(function() return Session.get(p) == nil end, 10)
		L.hook(ctx, "Wipe", true)
		task.wait(0.5)
		local e = #sent
		L.hook(ctx, "Rejoin", true)
		local t0 = os.clock()
		L.waitFor(function() return Session.get(p) ~= nil and Session.state(p) == "live" end, 15)
		local live = os.clock() - t0
		L.waitFor(function() return Session.get(p) ~= nil and Session.state(p) == "live" end, 15)
		task.wait(0.5)
		Passes.refetch(p) -- the stand-in for the join's pass asks: the cache is empty, the Studio account's real answers come back
		e = #sent -- only a State sent AFTER the empty cache counts
		t0 = os.clock()
		local got, at = nil, nil
		L.waitFor(function()
			local st = lastSent("State", e)
			if st and #st.shown == 3 and Passes.source(p, "pass_2x_power") == "roblox" then got, at = st, os.clock() - t0 return true end
			return false
		end, 12)
		C("d1 fresh profile (petsShown empty), Roblox's real answers: shown = the first 3 owned, in ORDER", #prof().petsShown == 0 and same(Pets.shown(p), { "pet_power", "pet_cash", "pet_zoom" }), list(Pets.shown(p)))
		C("d1 the pass answers are Roblox's own (source roblox), not the hook", Passes.source(p, "pass_2x_power") == "roblox", Passes.source(p, "pass_2x_power"))
		C("d1 Pets.State to the owner carries owned >= 3 (M6-G1: the Studio account's real answers; 4 new pet passes exist since M6), shown 3, within 6 s of the join", got ~= nil and #got.owned >= 3 and at <= 6, got and string.format("%s %s, %.1f s (live at %.1f)", list(got.owned), list(got.shown), at, live) or "never")
		-- the resend: the join's State goes out again (a handler connected late still gets it)
		local n0 = 0
		for k = e + 1, #sent do if sent[k].name == "State" then n0 += 1 end end
		task.wait(Config.Pets.RESEND_S[#Config.Pets.RESEND_S] + 1) -- from the profile going live, which was a few seconds ago
		local n1 = 0
		for k = e + 1, #sent do if sent[k].name == "State" then n1 += 1 end end
		C("d2 Config.Pets.RESEND_S: the State is sent again after the join (" .. #Config.Pets.RESEND_S .. " resends)", n1 > n0 and n1 >= 1 + #Config.Pets.RESEND_S - 1, n0 .. " -> " .. n1)
		local lastSt = lastSent("State", e)
		C("d2 the last State still shows the same 3 and owns as many (a resend changes nothing)", lastSt ~= nil and same(lastSt.shown, { "pet_power", "pet_cash", "pet_zoom" }) and got ~= nil and #lastSt.owned == #got.owned, lastSt and list(lastSt.owned))
		-- M6-PET (the manager, 2026-11-30): the Studio account owns the four new pet passes for real, so the manager's own play
		-- has Heart Hedgehog, Zen Panda and Vault Hamster on the server: read with Roblox's answers, none followed
		local real = Passes.owns(p, "pass_pet_guard") and Passes.owns(p, "pass_pet_focus") and Passes.owns(p, "pass_pet_vault")
		C("d3 Roblox's real answers: Heart Hedgehog, Zen Panda, Vault Hamster owned and on (hearts 5, zone 1.25, padCap 21600) though not following",
			real and Boosts.get(p, "hearts") == 5 and near(Boosts.get(p, "zone"), 1.25) and Boosts.get(p, "padCap") == base("padCap") + 14400
				and not table.find(Pets.shown(p), "pet_guard") and not table.find(Pets.shown(p), "pet_focus") and not table.find(Pets.shown(p), "pet_vault"),
			("owned %s; hearts %s zone %s padCap %s"):format(tostring(real), s(Boosts.get(p, "hearts")), s(Boosts.get(p, "zone")), s(Boosts.get(p, "padCap"))))
	end

	if ctx.phase == "e" then
		-- M6-PET (the manager, 2026-11-30: "I don't think heart hedgehog works, and zen panda doesn't look to work either ...
		-- check the vault hamster"): the three pets' effects at the server's readers, off / on / the number, not stacked by
		-- following or unfollowing, never for a non-owner, and after a Leave + Rejoin.
		local THREE = { pet_guard = true, pet_focus = true, pet_vault = true }
		local function readers()
			return { hearts = Boosts.get(p, "hearts"), w3 = Punch.zoneFor(p, nil).w3, cap = Income.capSeconds(p), zone = Boosts.get(p, "zone") }
		end
		own({})
		local r0 = readers()
		C("e1 none owned: hearts 3, zone 1, pad cap 7200 s (Income.capSeconds)", r0.hearts == 3 and near(r0.zone, 1) and r0.cap == base("padCap"), ("%s %s %s"):format(s(r0.hearts), s(r0.zone), s(r0.cap)))
		local why = Pets.show(p, { shown = { "pet_guard", "pet_focus", "pet_vault" } })
		local r0b = readers()
		C("e1 following them without owning: notOwned, nothing granted", why == "notOwned" and r0b.hearts == 3 and near(r0b.w3, r0.w3) and r0b.cap == r0.cap, tostring(why))
		own(THREE)
		local r1 = readers()
		C("e2 Heart Hedgehog: hearts 3 + 2 = 5 (Boosts, read by Fight.begin)", r1.hearts == 5, r1.hearts)
		C("e2 Zen Panda: the bag's perfect half-width x1.25 (Punch.zoneFor)", near(r1.w3, r0.w3 * 1.25, 1e-9), ("%s -> %s"):format(s(r0.w3), s(r1.w3)))
		C("e2 Vault Hamster: pad cap 7200 + 14400 = 21600 s (Income.capSeconds, read by the pads and Offline)", r1.cap == base("padCap") + 14400, r1.cap)
		local ok3 = true
		for i = 1, 20 do
			local want = if i % 2 == 1 then { "pet_guard", "pet_focus", "pet_vault" } else {}
			if Pets.show(p, { shown = want }) ~= nil then ok3 = false end
			local ri = readers()
			if ri.hearts ~= 5 or not near(ri.w3, r1.w3) or ri.cap ~= r1.cap then ok3 = false end
		end
		local br = Boosts.breakdown(p, "hearts")
		C("e3 20 follow / unfollow changes: every value stays 5 / x1.25 / 21600 (benefits are owned, not followed: nothing stacks or drops)",
			ok3 and br.pets ~= nil and near(br.pets.add or 0, 2), br.pets and ("pets add %s"):format(s(br.pets.add)))
		own({ pet_guard = true })
		local r2 = readers()
		C("e4 only Heart Hedgehog: hearts 5, zone and cap back to base (each pet only its own key)", r2.hearts == 5 and near(r2.w3, r0.w3) and r2.cap == r0.cap)
		own(THREE)
		L.hook(ctx, "Leave", true)
		L.waitFor(function() return Session.get(p) == nil end, 10)
		L.hook(ctx, "Rejoin", true)
		L.waitFor(function() return Session.get(p) ~= nil and Session.state(p) == "live" end, 15)
		task.wait(0.4)
		local r3 = readers()
		C("e5 after Leave + Rejoin: hearts 5, x1.25, 21600 again", r3.hearts == 5 and near(r3.w3, r1.w3) and r3.cap == r1.cap, ("%s %s %s"):format(s(r3.hearts), s(r3.w3), s(r3.cap)))
		C("e5 Boost_ attributes the client draws from (FightOverlay hearts come from Fight.State): hearts 5, zone 1.25, padCap 21600",
			p:GetAttribute("Boost_hearts") == 5 and near(p:GetAttribute("Boost_zone") or 0, 1.25) and p:GetAttribute("Boost_padCap") == base("padCap") + 14400) -- REL75-OFF-1: base 1800 + 14400 = 16200
		own({})
		local r4 = readers()
		C("e6 all three off again: back to 3 / base / 7200", r4.hearts == 3 and near(r4.w3, r0.w3) and r4.cap == r0.cap)
	end
end)
if not ok then C("the check ran to the end", false, tostring(err)) end
pcall(function()
	Passes.setAskFn(nil)
	Config.Shop.PASS_RETRY_GAP_S = origGap
	local f = Fight.get(p)
	if f then Fight.finish(p, f, "run") end
	if Carry.get(p) then Carry.lose(p, "check") end
	if Shop.promptOpen(p) then local o = Shop.promptOpen(p); Shop.promptClosed(p, o.id, false) end
	workspace:SetAttribute("HFB_Wipe", true)
	task.wait(0.4)
end)
Net.fire, Net.fireAll = origFire, origFireAll
L.finish(ctx)
