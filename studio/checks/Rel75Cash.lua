if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Rel75Cash (REL75-CASH, scripter, 2026-12-03; requirements/rel75-cash.md sections 2, 6, 7; evidence team/verification/rel75-cash.md).
-- EDIT MODE, after a sync, holding the studio lock:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/Rel75Cash.lua")
-- The manager (2026-12-03): "made cash earning 1.5x harder". One value, Config.Income.EARN_SCALE = 1 / 1.5, applied once in
-- Systems/Income.perSecond; Shop.amountFor divides it back out (REL75-CASH-4). Pure reads, except: Config.Income.EARN_SCALE is set to 1
-- for row E and Shop.incomePerSecond is stubbed for rows D / E (both put back in a pcall'd block); the hook HFB_Flag_ZONE7 is forced
-- "on" for the zone 7 rows and put back exactly as found. Nothing in the place or any save is changed; no system is started.
--   A  Config: EARN_SCALE = 1 / 1.5; the income rows are unchanged (the dial is separate from the tables)
--   B  section 7 items 1 and 2: perSecond z1_t1 0.6667, z1_t0 0.3333, z6_t6 1.2M, z7_t6 8M; upgrade costs 30 and 900,000 unchanged;
--      sale value 20 x perSecond: z1_t2 $26.67, z6_t1 $400,000
--   C  applied exactly once: for every id in Zones.INCOME (specials at B 1..6, stars 0..4), levels 1, 5, 20, variants none and titan,
--      perSecond = baseOf x EARN_SCALE x LEVEL_MULT x variantMult; baseOf / Upgrades.cost read the unscaled row
--   D  section 7 item 3: Shop.amountFor(small) with one z3_t1 L1 (no passes) = $61,200 (today's); every pack = today's dollars; floors kept
--   E  THE SCALE-1 ROW: EARN_SCALE = 1 gives exactly today's numbers (perSecond = the pre-REL75 formula, bit for bit, on every id, level,
--      variant; every pack amount = the pre-REL75 max(min, floor(income x seconds)) on 2,000 incomes built from real rows)
--   F  the four pack strings (Skins/brickbrawl/Names) never promise more than the pack pays: N minutes <= seconds / EARN_SCALE
--   G  source scan: EARN_SCALE is read (code, not comments) once in Systems/Income, once in Systems/Shop, and in no other server module;
--      on the client only Ui/ScreenFun, Ui/StarterOffer, Controllers/Base
-- Summary line: "Rel75Cash summary: <n> PASS, <m> FAIL".
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local SP = game:GetService("StarterPlayer")

local pass, fail = 0, 0
local function check(label, ok, detail)
	if ok then pass += 1 else fail += 1 end
	print(("%s Rel75Cash %s%s"):format(ok and "PASS" or "FAIL", label, (detail ~= nil and not ok) and (" | " .. tostring(detail)) or ""))
end
local function try(label, fn)
	local ok, err = pcall(fn)
	if not ok then check(label .. " (errored)", false, err) end
end
local function near(a, b, eps) return typeof(a) == "number" and typeof(b) == "number" and math.abs(a - b) <= (eps or 1e-9) end

local Config = require(RS.Shared.Config) :: any
local Ids = require(RS.Shared.Ids) :: any
local Income = require(SSS.Systems.Income) :: any
local Upgrades = require(SSS.Systems.Upgrades) :: any
local okShop, Shop = pcall(require, SSS.Systems.Shop)
local I = Config.Income
local Z = Config.Zones
local ES0 = I.EARN_SCALE

local HOOK = "HFB_Flag_ZONE7"
local function withZone7(fn)
	local old = workspace:GetAttribute(HOOK)
	workspace:SetAttribute(HOOK, "on")
	local ok, err = pcall(fn)
	workspace:SetAttribute(HOOK, old)
	if not ok then error(err, 0) end
end

-- the pre-REL75 formulas, written out (Systems/Income.perSecond and Shop.amountFor as of commit before REL75-CASH)
local function oldPerSecond(id, level, variant, bz, stars)
	local base = Income.baseOf(id, bz, stars)
	if base == nil then return 0 end
	return base * I.LEVEL_MULT(level) * Income.variantMult(variant)
end
local function oldAmount(ips, pack) return math.max(pack.min, math.floor(ips * pack.seconds)) end

-- every (id, level, variant, B, stars) the game can ask perSecond for
local function cases()
	local out = {}
	for id in pairs(Z.INCOME) do
		local special = Ids.isSpecial(id)
		for _, level in ipairs({ 1, 5, 20 }) do
			for _, variant in ipairs({ "none", "titan" }) do
				local v = if variant == "none" then nil else variant
				if special then
					for B = 1, 6 do
						for stars = 0, 4 do table.insert(out, { id, level, v, B, stars }) end
					end
				else
					table.insert(out, { id, level, v })
				end
			end
		end
	end
	return out
end

-- A
try("A", function()
	check("A1 Config.Income.EARN_SCALE = 1 / 1.5", ES0 == 1 / 1.5, ES0)
	check("A2 the income rows are unchanged: z1_t0 0.5, z1_t1 1, z1_t2 2, z3_t1 68, z6_t1 30,000, z6_t6 1.8M, z7_t6 12M",
		Z.INCOME.z1_t0 == 0.5 and Z.INCOME.z1_t1 == 1 and Z.INCOME.z1_t2 == 2 and Z.INCOME.z3_t1 == 68 and Z.INCOME.z6_t1 == 30000 and Z.INCOME.z6_t6 == 1.8e6 and Z.INCOME.z7_t6 == 12e6)
end)

-- B
try("B", function()
	local a, b, c = Income.perSecond("z1_t1", 1), Income.perSecond("z1_t0", 1), Income.perSecond("z6_t6", 1)
	print(("NOTE Rel75Cash B perSecond z1_t1 %.6f, z1_t0 %.6f, z6_t6 %.2f"):format(a, b, c))
	check("B1 perSecond L1: z1_t1 $0.6667, z1_t0 $0.3333, z6_t6 $1.2M", near(a, 2 / 3, 1e-9) and near(b, 1 / 3, 1e-9) and near(c, 1.2e6, 1e-6), ("%s %s %s"):format(a, b, c))
	withZone7(function()
		local d = Income.perSecond("z7_t6", 1)
		check("B2 perSecond z7_t6 L1 (ZONE7 on): $8M", near(d, 8e6, 1e-6), d)
	end)
	check("B3 Upgrades.cost unchanged: z1_t1 L1 $30, z6_t1 L1 $900,000", Upgrades.cost("z1_t1", 1) == 30 and Upgrades.cost("z6_t1", 1) == 900000, ("%s %s"):format(tostring(Upgrades.cost("z1_t1", 1)), tostring(Upgrades.cost("z6_t1", 1))))
	local s2, s6 = Config.Base.SELL_MULT * Income.perSecond("z1_t2", 1), Config.Base.SELL_MULT * Income.perSecond("z6_t1", 1)
	check("B4 sale value 20 x perSecond (no passes): z1_t2 $26.67, z6_t1 $400,000", near(s2, 80 / 3, 1e-9) and near(s6, 400000, 1e-6), ("%s %s"):format(s2, s6))
end)

-- C
try("C", function()
	local bad, n = {}, 0
	withZone7(function()
		for _, k in ipairs(cases()) do
			local id, level, v, B, stars = k[1], k[2], k[3], k[4], k[5]
			local base = Income.baseOf(id, B, stars)
			if base ~= nil then
				n += 1
				local got = Income.perSecond(id, level, v, B, stars)
				local want = base * ES0 * I.LEVEL_MULT(level) * Income.variantMult(v)
				if not near(got, want, math.max(1e-9, math.abs(want) * 1e-12)) and #bad < 8 then table.insert(bad, ("%s L%d %s B%s s%s: %s vs %s"):format(id, level, tostring(v), tostring(B), tostring(stars), got, want)) end
				if not Ids.isSpecial(id) and base ~= Z.INCOME[id] and #bad < 8 then table.insert(bad, id .. " baseOf scaled: " .. base) end
			end
		end
	end)
	check(("C1 applied exactly once: perSecond = baseOf x EARN_SCALE x LEVEL_MULT x variantMult on %d cases; baseOf = the unscaled row"):format(n), #bad == 0 and n > 100, table.concat(bad, "; "))
	local upBad = {}
	for id in pairs(Z.INCOME) do
		if not Ids.isSpecial(id) then
			local base = Income.baseOf(id)
			if base and Upgrades.cost(id, 1) ~= Config.Upgrades.COST(Z.INCOME[id], 1) then table.insert(upBad, id) end
		end
	end
	check("C2 every upgrade price reads the unscaled row (Upgrades.cost = Config.Upgrades.COST(INCOME[id], 1))", #upBad == 0, table.concat(upBad, ","))
end)

-- D and E (Shop stubbed)
local function withIncome(ips, fn)
	local orig = Shop.incomePerSecond
	Shop.incomePerSecond = function() return ips end
	local ok, r = pcall(fn)
	Shop.incomePerSecond = orig
	if not ok then error(r, 0) end
	return r
end
if not okShop then
	check("D/E Systems/Shop requires in edit mode", false, Shop)
else
	try("D", function()
		local ips = Income.perSecond("z3_t1", 1) -- one z3_t1 L1 placed, no passes, no rebirth (Income.multNoTimed = 1)
		local got = {}
		for key, pack in pairs(Config.Shop.PACKS) do got[key] = withIncome(ips, function() return Shop.amountFor({}, key) end) end
		print(("NOTE Rel75Cash D one z3_t1 L1: %.4f/s -> small %s, medium %s, large %s, huge %s"):format(ips, tostring(got.product_cash_small), tostring(got.product_cash_medium), tostring(got.product_cash_large), tostring(got.product_cash_huge)))
		check("D1 Shop.amountFor small with one z3_t1 L1 = $61,200 (today's: 68 x 900); medium $244,800, large $979,200, huge $2,937,600",
			got.product_cash_small == 61200 and got.product_cash_medium == 244800 and got.product_cash_large == 979200 and got.product_cash_huge == 2937600)
		local zero = {}
		for key in pairs(Config.Shop.PACKS) do zero[key] = withIncome(0, function() return Shop.amountFor({}, key) end) end
		check("D2 no income: the floors $2,500 / $10,000 / $40,000 / $120,000", zero.product_cash_small == 2500 and zero.product_cash_medium == 10000 and zero.product_cash_large == 40000 and zero.product_cash_huge == 120000)
		-- every pack = today's dollars for the same bosses: amount(scaled income) = oldAmount(unscaled income) on real rows
		local bad, n = {}, 0
		local rnd = Random.new(75)
		local ids = {}
		for id in pairs(Z.INCOME) do if not Ids.isSpecial(id) and Ids.homeZone(id) and Ids.homeZone(id) <= 6 then table.insert(ids, id) end end
		table.sort(ids)
		for _ = 1, 500 do
			local raw = 0
			for _ = 1, rnd:NextInteger(1, 10) do raw += oldPerSecond(ids[rnd:NextInteger(1, #ids)], rnd:NextInteger(1, 20)) end
			raw *= (1 + 0.5 * rnd:NextInteger(0, 8)) * (if rnd:NextNumber() < 0.3 then 2 else 1)
			for key, pack in pairs(Config.Shop.PACKS) do
				n += 1
				local got2 = withIncome(raw * ES0, function() return Shop.amountFor({}, key) end)
				local want = oldAmount(raw, pack)
				if math.abs(got2 - want) > 0 and #bad < 6 then table.insert(bad, ("%s raw %.6f: %s vs %s"):format(key, raw, tostring(got2), tostring(want))) end
			end
		end
		check(("D3 REL75-CASH-4 every pack pays today's dollars for the same bosses (%d cases: amount at the scaled income = the old amount at the unscaled income)"):format(n), #bad == 0, table.concat(bad, "; "))
	end)

	try("E", function()
		local bad, n, packBad, pn = {}, 0, {}, 0
		local ok, err = pcall(function()
			I.EARN_SCALE = 1
			withZone7(function()
				for _, k in ipairs(cases()) do
					local id, level, v, B, stars = k[1], k[2], k[3], k[4], k[5]
					n += 1
					local got, want = Income.perSecond(id, level, v, B, stars), oldPerSecond(id, level, v, B, stars)
					if got ~= want and #bad < 6 then table.insert(bad, ("%s L%d %s: %s vs %s"):format(id, level, tostring(v), got, want)) end
				end
			end)
			local rnd = Random.new(1)
			local ids = {}
			for id in pairs(Z.INCOME) do if not Ids.isSpecial(id) and Ids.homeZone(id) and Ids.homeZone(id) <= 6 then table.insert(ids, id) end end
			table.sort(ids)
			for _ = 1, 500 do
				local ips = 0
				for _ = 1, rnd:NextInteger(1, 10) do ips += Income.perSecond(ids[rnd:NextInteger(1, #ids)], rnd:NextInteger(1, 20)) end
				ips *= (1 + 0.5 * rnd:NextInteger(0, 8)) * (1 + 0.05 * rnd:NextInteger(0, 10)) * (if rnd:NextNumber() < 0.3 then 2 else 1)
				for key, pack in pairs(Config.Shop.PACKS) do
					pn += 1
					local got = withIncome(ips, function() return Shop.amountFor({}, key) end)
					if got ~= oldAmount(ips, pack) and #packBad < 6 then table.insert(packBad, ("%s %.6f/s: %s vs %s"):format(key, ips, tostring(got), tostring(oldAmount(ips, pack)))) end
				end
			end
		end)
		I.EARN_SCALE = ES0
		if not ok then error(err, 0) end
		check(("E1 SCALE 1 = TODAY: with EARN_SCALE = 1, perSecond equals the pre-REL75 formula bit for bit on %d cases and every pack amount equals max(min, floor(income x seconds)) on %d cases"):format(n, pn),
			#bad == 0 and #packBad == 0 and I.EARN_SCALE == ES0, table.concat(bad, "; ") .. " | " .. table.concat(packBad, "; "))
	end)
end

-- F
try("F", function()
	local N = require(RS.Skins.brickbrawl.Names) :: any
	-- the description is the string under the pack's key that reads "<n> <unit> of your boss income." (the key also names the pack elsewhere)
	local function findDesc(t, key, depth)
		if depth > 6 or type(t) ~= "table" then return nil end
		local v0 = t[key]
		if type(v0) == "string" and v0:find("of your boss income", 1, true) then return v0 end
		for _, v in pairs(t) do
			local r = findDesc(v, key, depth + 1)
			if r then return r end
		end
		return nil
	end
	local bad, seen = {}, {}
	for key, pack in pairs(Config.Shop.PACKS) do
		local str = findDesc(N, key, 0)
		local num, unit = (str or ""):match("^(%d+) (%a+) of your boss income%.$")
		local mins = tonumber(num) and (if unit == "minutes" then tonumber(num) elseif unit == "hours" or unit == "hour" then tonumber(num) * 60 else nil)
		local paysMin = pack.seconds / ES0 / 60
		table.insert(seen, key .. "=" .. tostring(str))
		if not mins or mins > paysMin + 1e-6 or mins < math.floor(paysMin + 1e-6) then table.insert(bad, ("%s '%s' vs pays %.1f min"):format(key, tostring(str), paysMin)) end
	end
	check("F1 pack strings: 22 minutes / 90 minutes / 6 hours / 18 hours, each <= what the pack pays (seconds / EARN_SCALE) and its whole minutes", #bad == 0, table.concat(bad, "; ") .. " | " .. table.concat(seen, "; "))
end)

-- G
try("G", function()
	local function codeCount(src: string): number
		src = src:gsub("%-%-%[(=*)%[.-%]%1%]", "")
		src = src:gsub("%-%-[^\n]*", "")
		local n = 0
		for _ in src:gmatch("EARN_SCALE") do n += 1 end
		return n
	end
	local function scan(root: Instance, expect: { [string]: number }, label: string)
		local bad = {}
		local found = {}
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("LuaSourceContainer") then
				local ok, src = pcall(function() return (d :: any).Source end)
				if ok and type(src) == "string" then
					local n = codeCount(src)
					local key = d.Parent and (d.Parent.Name .. "/" .. d.Name) or d.Name
					if n > 0 then found[key] = n end
					local want = expect[key] or 0
					if n ~= want then table.insert(bad, ("%s %d (want %d)"):format(key, n, want)) end
				end
			end
		end
		for key, want in pairs(expect) do if found[key] == nil and want > 0 then table.insert(bad, key .. " missing") end end
		check(label, #bad == 0, table.concat(bad, "; "))
	end
	scan(SSS, { ["Systems/Income"] = 1, ["Systems/Shop"] = 1 }, "G1 server: EARN_SCALE in code once in Systems/Income (perSecond) and once in Systems/Shop (amountFor), nowhere else")
	scan(SP:WaitForChild("StarterPlayerScripts"), { ["Ui/ScreenFun"] = 1, ["Ui/StarterOffer"] = 1, ["Controllers/Base"] = 1 }, "G2 client: EARN_SCALE only in Ui/ScreenFun (reveal), Ui/StarterOffer, Controllers/Base (incomeFactor fallback)")
end)

if I.EARN_SCALE ~= ES0 then I.EARN_SCALE = ES0 end
print(("Rel75Cash summary: %d PASS, %d FAIL"):format(pass, fail))
