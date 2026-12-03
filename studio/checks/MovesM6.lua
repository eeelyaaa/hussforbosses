if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- MovesM6 (M6-MO-1 and the code half of M6-CR-S1): the moves of creature batch A and the day-7 special, and their Models rows. EDIT MODE, after a sync (a synced
-- module is a fresh instance), holding the studio lock; pure reads (nothing in the place is changed):
--   require(game.ServerStorage.DevSync:Clone()).run("checks/MovesM6.lua")
-- Prints "MovesM6: PASS|FAIL <row>" and "MovesM6: SUMMARY n PASS, m FAIL" (expected: 0 FAIL; the count is printed, see verification/m6-mo1-moves.md).
--   A  Models rows: each of the 11 is REAL (standIn = false), its ids are non-zero in brickbrawl, the stub has the same keys at 0, bodyType and height as the sheet
--   B  every creature resolves all of Moves.NAMES plus windup / strike / strikeLast / unwind; Moves.check of its set and its signature has 0 problems
--   C  groups: every group a move poses is a group of the creature's Models row (so no move turns a part the model lacks), and a Geo row (where there is one) has
--      a pivot for every non-Body group; with the sync server up, _geo.lua equals studio/data/<id>.groups.lua within 0.03 H
--   D  no NaN, no infinity, nothing absurd (|p| <= 2 H, |r| <= 3000, scale 0..1.2) in any key of any move of the 11
--   E  feet (M6-MO-FIX-1: the real template posed as BossMoves poses it, every part's box CORNERS, not the foot centre): in every legged walk nothing goes
--      under the pad (lowest corner >= -0.01 H over 96 phases), a foot stands on the pad at every phase (<= 0.02 H) and each foot plants for >= 40% of the
--      cycle; the flyer's hover stays 0.08 to 0.135 H in
--      every base loop; the snake and the many-legged keep the body at or above the pad
--   F  the special: idle = Config.Rewards.DAY7.JAB_EVERY_S long, one jab of JAB_COUNT jabs of JAB_S each, a cheer of 1.5 studs in about 0.35 s
--   G  the review line reads the skin: every non-stand-in row has a stand-in-free model name
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local passed, failed = 0, 0
local function C(label, ok, detail)
	if ok then passed += 1 else failed += 1 end
	print(("MovesM6: %s %s%s"):format(ok and "PASS" or "FAIL", label, (not ok and detail ~= nil) and (" (" .. tostring(detail) .. ")") or ""))
end
local function try(label, fn)
	local ok, err = pcall(fn)
	if not ok then C(label .. " (errored)", false, err) end
end

local Moves = require(RS.Shared.Moves)
local Geo = require(RS.Shared.Moves._geo)
local Config = require(RS.Shared.Config)
local Brick = require(RS.Skins.brickbrawl.Models).creatures
local Stub = require(RS.Skins.stub.Models).creatures

local BATCH = { "z1_t2", "z1_t3", "z1_t4", "z1_t5", "z1_t6", "z2_t1", "z2_t3", "z2_t4", "z2_t5", "z2_t6", "sp_champ",
	-- M6-CR-S2: batch B (zones 3 and 4)
	"z3_t1", "z3_t2", "z3_t4", "z3_t5", "z3_t6", "z4_t1", "z4_t2", "z4_t3", "z4_t5", "z4_t6",
	-- M6-CR-S3: batch C (zones 5 and 6)
	"z5_t1", "z5_t2", "z5_t3", "z5_t4", "z5_t6", "z6_t1", "z6_t2", "z6_t3", "z6_t4", "z6_t5" }
local BATCH_B = { "z3_t1", "z3_t2", "z3_t4", "z3_t5", "z3_t6", "z4_t1", "z4_t2", "z4_t3", "z4_t5", "z4_t6",
	-- M6-CR-S3: batch C gets the same corner rule rows (E6, E7)
	"z5_t1", "z5_t2", "z5_t3", "z5_t4", "z5_t6", "z6_t1", "z6_t2", "z6_t3", "z6_t4", "z6_t5" }
local SHEET = { -- body type, height (studs), groups, neon groups (the sheet / the import)
	z1_t2 = { 1, 5.3, "Body,FistL,FistR,Head,LegL,LegR,Sig" },
	z1_t3 = { 6, 6.8, "Body,FistL,FistR,Head,WingL,WingR" },
	z1_t4 = { 4, 8.3, "Body,FistL,FistR,Head,LegL,LegR" },
	z1_t5 = { 1, 10.9, "Body,FistL,FistR,Head,LegL,LegR,Sig", "Head" },
	z1_t6 = { 1, 14, "Body,FistL,FistR,Head,LegL,LegR,Sig", "Sig" },
	z2_t1 = { 2, 4, "Body,FistL,FistR,Head,Sig" },
	z2_t3 = { 3, 6.8, "Body,FistL,FistR,Head,TailA,TailB" },
	z2_t4 = { 1, 8.3, "Body,FistL,FistR,Head,LegL,LegR,Sig" },
	z2_t5 = { 5, 10.9, "Body,FistL,FistR,Head,Sig,Upper", "Sig" },
	z2_t6 = { 4, 14, "Body,FistL,FistR,Head,LegL,LegR,Sig", "Sig" },
	sp_champ = { 1, 9, "Body,FistL,FistR,Head,Sig", "Body,Head" },
	-- M6-CR-S2: batch B (m6-creatures-b.md, verification/m6-model-import.md "Batch B")
	z3_t1 = { 2, 4, "Body,FistL,FistR,Head,Sig" },
	z3_t2 = { 6, 5.3, "Body,FistL,FistR,Head,Sig,WingL,WingR" },
	z3_t4 = { 7, 8.3, "Body,FistL,FistR,Head,Legs,Sig" },
	z3_t5 = { 2, 10.9, "Body,FistL,FistR,Head,Sig", "Sig" },
	z3_t6 = { 7, 14, "Body,FistL,FistL2,FistR,FistR2,Head,Legs", "Body,FistL,FistR" },
	z4_t1 = { 2, 4, "Body,FistL,FistR,Head,Sig" },
	z4_t2 = { 2, 5.3, "Body,FistL,FistR,Head,Sig" },
	z4_t3 = { 3, 6.8, "Body,FistL,FistR,Head,TailA,TailB" },
	z4_t5 = { 1, 10.9, "Body,FistL,FistR,Head,LegL,LegR,Sig", "Sig" },
	z4_t6 = { 6, 14, "Body,FistL,FistR,Head,WingL,WingR", "WingL_Neon1,WingL_Neon2,WingL_Neon3,WingR_Neon1,WingR_Neon2,WingR_Neon3" },
	-- M6-CR-S3: batch C (m6-creatures-c.md, verification/m6-model-import.md "Batch C")
	z5_t1 = { 3, 4, "Body,FistL,FistR,Head,TailA,TailB", "Body_Neon1,Body_Neon2,Body_Neon3,TailB_Neon1,TailB_Neon2" },
	z5_t2 = { 6, 5.3, "Body,FistL,FistR,Head,Sig,WingL,WingR", "Body" },
	z5_t3 = { 4, 6.8, "Body,FistL,FistR,Head,LegL,LegR,Sig", "Body" },
	z5_t4 = { 1, 8.3, "Body,FistL,FistR,Head", "Body,FistL,FistR,Head" },
	z5_t6 = { 5, 14, "Body,FistL,FistR,Head,Upper", "Body,FistL,FistR,Head" },
	z6_t1 = { 2, 4, "Body,FistL,FistR,Head,Sig", "Sig" },
	z6_t2 = { 7, 5.3, "Body,FistL,FistR,Head,Legs,Sig", "Head" },
	z6_t3 = { 3, 6.8, "Body,FistL,FistR,Head,TailA,TailB", "Body,TailA,TailB" },
	z6_t4 = { 5, 8.3, "Body,FistL,FistR,Head,Upper", "Upper" },
	z6_t5 = { 1, 10.9, "Body,FistL,FistR,Head,LegL,LegR,Sig", "Body,Head" },
}
local function keysOf(t)
	local o = {}
	for k in pairs(t or {}) do table.insert(o, tostring(k)) end
	table.sort(o)
	return table.concat(o, ",")
end
local function sortedList(csv)
	local o = {}
	for w in csv:gmatch("[^,]+") do table.insert(o, w) end
	table.sort(o)
	return table.concat(o, ",")
end

-- A. rows ---------------------------------------------------------------------------------------------------------------------------------
try("A", function()
	for _, id in ipairs(BATCH) do
		local r, s, want = Brick[id], Stub[id], SHEET[id]
		local ok = r ~= nil and r.standIn == false and r.bodyType == want[1] and r.heightStuds == want[2] and keysOf(r.groups) == sortedList(want[3])
		C("A1 " .. id .. ": a real row (standIn false), body type " .. want[1] .. ", height " .. want[2] .. ", groups " .. want[3], ok, r and (tostring(r.standIn) .. " " .. keysOf(r.groups)) or "no row")
		local zero = r ~= nil and r.textureId ~= 0
		for _, v in pairs(r and r.groups or {}) do if v == 0 or type(v) ~= "number" then zero = false end end
		for _, v in pairs(r and r.neon or {}) do if v == 0 or type(v) ~= "number" then zero = false end end
		C("A2 " .. id .. ": every mesh id, neon id and the texture are non-zero in brickbrawl", zero)
		local same = s ~= nil and s.standIn == false and s.bodyType == r.bodyType and s.heightStuds == r.heightStuds and keysOf(s.groups) == keysOf(r.groups)
			and keysOf(s.neon) == keysOf(r.neon) and s.textureId == 0
		for _, v in pairs(s and s.groups or {}) do if v ~= 0 then same = false end end
		C("A3 " .. id .. ": the stub row has the same keys (groups, neon) with ids 0", same)
		local wantNeon = want[4] and sortedList(want[4]) or ""
		C("A4 " .. id .. ": neon pieces on " .. (want[4] or "none"), keysOf(r.neon) == wantNeon, keysOf(r.neon))
	end
end)

-- B. every move ---------------------------------------------------------------------------------------------------------------------------
local ALL = {}
for _, n in ipairs(Moves.NAMES) do table.insert(ALL, n) end
for _, n in ipairs(Moves.DERIVED) do table.insert(ALL, n) end
try("B", function()
	for _, id in ipairs(BATCH) do
		local bt = Brick[id].bodyType
		local missing = {}
		for _, n in ipairs(ALL) do
			if not Moves.resolve(bt, id, n) then table.insert(missing, n) end
		end
		C("B1 " .. id .. ": resolves all " .. #ALL .. " moves (the 19 names and windup, strike, strikeLast, unwind)", #missing == 0, table.concat(missing, ","))
		local set = Moves.get(bt, id)
		local probs = set and Moves.check(set, id .. " set") or { "no set" }
		local sig = Moves.sig(id)
		if sig then
			for _, p in ipairs(Moves.check(sig, id .. " signature", true)) do table.insert(probs, p) end
		end
		C("B2 " .. id .. ": Moves.check of the set" .. (sig and " and the signature" or "") .. " has 0 problems", #probs == 0, table.concat(probs, "; "))
		-- every attack has a windup, a strike and a stagger (the fight-back and counter moves)
		local atk = Moves.resolve(bt, id, "attack")
		local wu, st, sg = Moves.resolve(bt, id, "windup"), Moves.resolve(bt, id, "strike"), Moves.resolve(bt, id, "staggered")
		C("B3 " .. id .. ": windup, strike and stagger exist and the attack's impact is at 0.21 s", wu ~= nil and st ~= nil and sg ~= nil and atk ~= nil and (id == "sp_champ" or math.abs((atk.impactAt or 0) - 0.21) < 1e-6), atk and atk.impactAt)
	end
	-- the two new body types and the legged biped are reachable
	C("B4 Moves.get(4, ...) is the charger, Moves.get(6, ...) the flyer, a biped with legs the legged set", Moves.get(4, "z1_t4") ~= nil and Moves.get(6, "z1_t3") ~= nil
		and Moves.get(1, "z1_t2").walk.keys[2].pose.LegL ~= nil and Moves.get(1, "z4_t4").walk.keys[2].pose.LegL == nil)
	local has = {}
	for _, g in ipairs(Moves.GROUPS) do has[g] = true end
	C("B5 Moves.GROUPS carries LegL, LegR, WingL and WingR", has.LegL and has.LegR and has.WingL and has.WingR)
	-- M6-CR-S2: the floater (body type 7) and its groups
	C("B6 Moves.get(7, ...) is the floater (a guard that hovers, Legs keyed), Moves.GROUPS carries Legs, FistL2 and FistR2", has.Legs and has.FistL2 and has.FistR2
		and Moves.get(7, "z3_t4") ~= nil and Moves.get(7, "z3_t4").guard.keys[2].pose.Legs ~= nil and Moves.get(7, "z3_t6").walk.keys[2].pose.FistL2 ~= nil)
end)

-- C. groups -------------------------------------------------------------------------------------------------------------------------------
local function allMoves(id)
	local bt = Brick[id].bodyType
	local out = {}
	for _, n in ipairs(ALL) do
		local m = Moves.resolve(bt, id, n)
		if m then out[n] = m end
	end
	return out
end
try("C", function()
	for _, id in ipairs(BATCH) do
		local groups = Brick[id].groups
		local bad = {}
		for name, mv in pairs(allMoves(id)) do
			for _, k in ipairs(mv.keys) do
				for g in pairs(k.pose) do
					if not groups[g] then bad[name .. ":" .. g] = true end
				end
			end
		end
		C("C1 " .. id .. ": every group a move poses is a group of its Models row", next(bad) == nil, keysOf(bad))
		local row = Geo.creatures[id]
		if row then
			local miss = {}
			for g in pairs(groups) do
				if g ~= "Body" and not row[g] then table.insert(miss, g) end
			end
			C("C2 " .. id .. ": its _geo.lua row has a pivot for every non-Body group", #miss == 0, table.concat(miss, ","))
		end
	end
	-- with the sync server: _geo.lua = the groups data
	local okH = pcall(function() return HttpService:GetAsync("http://127.0.0.1:34874/studio/data/z1_t2.groups.lua", true) end)
	if not okH then
		print("MovesM6: INFO sync server not reachable: C3 (the _geo.lua pivots against studio/data/<id>.groups.lua) skipped")
		return
	end
	for _, id in ipairs(BATCH) do
		local row = Geo.creatures[id]
		if row then
			local data = HttpService:JSONDecode(HttpService:GetAsync("http://127.0.0.1:34874/studio/data/" .. id .. ".groups.lua", true):match("%-%-%[==%[(.*)%]==%]"))
			local worst = 0
			for g, v in pairs(row) do
				local d = type(v) == "table" and #v == 3 and data.groups[g]
				if d then
					local f = d.pivot_fraction_of_tier_height_roblox
					for i = 1, 3 do worst = math.max(worst, math.abs(v[i] - f[i])) end
				end
			end
			C(("C3 %s: _geo.lua pivots equal the groups data within 0.03 H (worst %.4f)"):format(id, worst), worst <= 0.03)
		end
	end
end)

-- D. numbers ------------------------------------------------------------------------------------------------------------------------------
local function fin(v)
	return type(v) == "number" and v == v and math.abs(v) < 1e9
end
try("D", function()
	for _, id in ipairs(BATCH) do
		local bad, n = {}, 0
		for name, mv in pairs(allMoves(id)) do
			if not fin(mv.length) or mv.length <= 0 then bad[name .. ".length"] = true end
			for i, k in ipairs(mv.keys) do
				if not fin(k.t) then bad[name .. "#" .. i .. ".t"] = true end
				for g, p in pairs(k.pose) do
					n += 1
					for _, f in ipairs({ "p", "r" }) do
						local v = p[f]
						if v ~= nil then
							local lim = (f == "p") and 2 or 3000
							for c = 1, 3 do
								if not fin(v[c]) or math.abs(v[c]) > lim then bad[("%s#%d.%s.%s[%d]"):format(name, i, g, f, c)] = true end
							end
						end
					end
					local s = p.s
					if s ~= nil then
						local comps = (type(s) == "number") and { s, s, s } or s
						for c = 1, 3 do
							if not fin(comps[c]) or comps[c] < 0 or comps[c] > 1.2 + 1e-6 then bad[("%s#%d.%s.s[%d]"):format(name, i, g, c)] = true end
						end
					end
				end
			end
		end
		C(("D1 %s: %d poses, no NaN, no infinity, nothing absurd"):format(id, n), next(bad) == nil, keysOf(bad))
		-- a group is keyed once at a time in a move (two keys at one time would make the track's order depend on a sort)
		local dup = {}
		for name, mv in pairs(allMoves(id)) do
			local seen = {}
			for _, k in ipairs(mv.keys) do
				for g in pairs(k.pose) do
					local key = g .. "@" .. string.format("%.4f", k.t)
					if seen[key] then dup[name .. " " .. key] = true end
					seen[key] = true
				end
			end
		end
		C("D2 " .. id .. ": no group is keyed twice at one time in any move", next(dup) == nil, keysOf(dup))
	end
end)

-- E. feet ---------------------------------------------------------------------------------------------------------------------------------
-- the value of a group's track at phase ph (0..1) of a loop: straight lines between the keys that pose the group (walk keys are Linear), 0 before the first key
local function track(mv, g)
	local ks = {}
	for _, k in ipairs(mv.keys) do
		if k.pose[g] then table.insert(ks, k) end
	end
	return ks
end
local function at(ks, g, t, field, i, default)
	local n = #ks
	if n == 0 then return default end
	local function val(k)
		local p = k.pose[g][field]
		return p and p[i] or default
	end
	if t <= ks[1].t then return val(ks[1]) end
	for j = 1, n - 1 do
		if t < ks[j + 1].t then
			local a = (t - ks[j].t) / (ks[j + 1].t - ks[j].t)
			return val(ks[j]) + (val(ks[j + 1]) - val(ks[j])) * a
		end
	end
	return val(ks[n])
end
local FOOT_LEGS = {
	-- the groups whose foot touches the pad in the walk, by body type's creature
	z1_t2 = { "LegL", "LegR" }, z1_t5 = { "LegL", "LegR" }, z1_t6 = { "LegL", "LegR" }, z2_t4 = { "LegL", "LegR" },
	z1_t4 = { "FistL", "FistR", "LegL", "LegR" }, z2_t6 = { "FistL", "FistR", "LegL", "LegR" },
	z4_t5 = { "LegL", "LegR" }, -- M6-CR-S2: Glacier Mammoth
	z5_t3 = { "FistL", "FistR", "LegL", "LegR" }, z6_t5 = { "LegL", "LegR" }, -- M6-CR-S3: Coal Boar (the ram's rig), Void Mantis
}
-- M6-MO-FIX-1 (G1 FAIL 3: E1/E2 measured the foot CENTRE and passed while every legged walker put a toe or heel 0.3 to 0.8 studs into the pad in play).
-- Now E poses the REAL imported template (Boss_<id>, the first in Workspace.Zones) the way BossMoves does (Body = pivot x T(p) x R(r); each group =
-- Body x C0 x Transform(p, r) x C1^-1) at 96 phases, Linear between keys as BossMoves plays a walk, and measures the 8 corners of every group's part box.
local function templateOf(id)
	local zones = workspace:FindFirstChild("Zones")
	for _, d in ipairs((zones or workspace):GetDescendants()) do
		if d:IsA("Model") and d.Name == "Boss_" .. id and d:FindFirstChild("Body") then return d end
	end
	return nil
end
local function rig(m)
	local body = m.Body
	local pv = body:GetPivot()
	local H = m:GetAttribute("H") or 6
	local r = { H = H, body = body, bodyRel = pv:Inverse() * body.CFrame, parts = {} }
	for _, g in ipairs(Moves.GROUPS) do
		local part = m:FindFirstChild(g, true)
		if part and part:IsA("BasePart") and part ~= body then
			for _, j in ipairs(m:GetDescendants()) do
				if j:IsA("Motor6D") and j.Part1 == part and j.Part0 == body then
					r.parts[g] = { part = part, C0 = j.C0, C1i = j.C1:Inverse() }
				end
			end
		end
	end
	return r
end
local function boxLow(cf, size)
	local h, lo = size / 2, math.huge
	for sx = -1, 1, 2 do for sy = -1, 1, 2 do for sz = -1, 1, 2 do
		lo = math.min(lo, cf:PointToWorldSpace(Vector3.new(sx * h.X, sy * h.Y, sz * h.Z)).Y)
	end end end
	return lo
end
-- the lowest corner (fractions of H, from the pad) of each group and of the whole model at walk time t
local function posedLows(rg, mv, t)
	local H = rg.H
	local function pr(g)
		local ks = track(mv, g)
		return Vector3.new(at(ks, g, t, "p", 1, 0), at(ks, g, t, "p", 2, 0), at(ks, g, t, "p", 3, 0)) * H,
			CFrame.Angles(math.rad(at(ks, g, t, "r", 1, 0)), math.rad(at(ks, g, t, "r", 2, 0)), math.rad(at(ks, g, t, "r", 3, 0)))
	end
	local bp, br = pr("Body")
	local bodyCF = CFrame.new(bp) * br * rg.bodyRel
	local lows = { Body = boxLow(bodyCF, rg.body.Size) / H }
	local all = lows.Body
	for g, j in pairs(rg.parts) do
		local p, r = pr(g)
		local cf = bodyCF * j.C0 * (CFrame.new(p) * r) * j.C1i
		lows[g] = boxLow(cf, j.part.Size) / H
		all = math.min(all, lows[g])
	end
	return lows, all
end
try("E", function()
	for id, legs in pairs(FOOT_LEGS) do
		local mv = Moves.resolve(Brick[id].bodyType, id, "walk")
		local m = templateOf(id)
		if not m then
			C("E1 " .. id .. ": the imported template Boss_" .. id .. " is in Workspace.Zones (SetupBosses)", false)
			continue
		end
		local rg = rig(m)
		local lowest, worstFloat, planted = 1e9, -1e9, {}
		for _, g in ipairs(legs) do planted[g] = 0 end
		for s = 0, 95 do
			local lows, all = posedLows(rg, mv, s / 96)
			lowest = math.min(lowest, all)
			local footMin = math.huge
			for _, g in ipairs(legs) do
				footMin = math.min(footMin, lows[g])
				if lows[g] <= 0.02 then planted[g] += 1 end
			end
			worstFloat = math.max(worstFloat, footMin)
		end
		local fewest = 96
		for _, g in ipairs(legs) do fewest = math.min(fewest, planted[g]) end
		C(("E1 %s: walk, 96 phases on the real template: the lowest CORNER of any part is %.4f H (>= -0.01 H: nothing sinks into the pad)"):format(id, lowest), lowest >= -0.01)
		C(("E2 %s: walk: at every phase a foot stands on the pad (the lowest foot corner is at most %.4f H up, <= 0.02 H: no floating)"):format(id, worstFloat), worstFloat <= 0.02)
		C(("E2b %s: walk: every foot plants (within 0.02 H of the pad) for at least 40%% of the cycle (fewest %d of 96 phases)"):format(id, fewest), fewest >= 38)
	end
	-- the flyer: hover
	do
		local id = "z1_t3"
		local lo, hi = 1e9, -1e9
		for _, n in ipairs({ "guard", "idle", "halfIdle", "walk" }) do
			local mv = Moves.resolve(6, id, n)
			for _, k in ipairs(mv.keys) do
				local b = k.pose.Body
				if b and b.p then
					lo, hi = math.min(lo, b.p[2]), math.max(hi, b.p[2])
				end
			end
		end
		C(("E3 %s: the hover in every base loop is %.3f to %.3f H (0.08 to 0.135 H above the pad)"):format(id, lo, hi), lo >= 0.08 - 1e-9 and hi <= 0.135 + 1e-9)
		local d = Moves.resolve(6, id, "attack")
		local worst = 1e9
		for _, k in ipairs(d.keys) do
			local b = k.pose.Body
			if b and b.p then worst = math.min(worst, 0.1 + b.p[2]) end
		end
		C(("E4 %s: the strike's dive keeps the hover base + the dive's Body y >= 0.02 H (lowest %.3f H)"):format(id, worst), worst >= 0.02 - 1e-9)
	end
	-- M6-CR-S2 (the corner rule on EVERY move of batch B): the real template posed as BossMoves poses it (straight lines between keys, rest before a group's
	-- first key, each part's box scaled by its own pose's s), 48 samples per move, every move but carryRock (played on the player's head)
	local MovesLib = require(RS.Shared.Moves._lib)
	local function lowAll(rg, mv, t)
		local function pr(g)
			local q = MovesLib.sampleAt(mv, g, t)
			if not q then return Vector3.zero, CFrame.identity, Vector3.one end
			local p, r, sc = q.p, q.r, q.s
			return Vector3.new(p[1], p[2], p[3]) * rg.H, CFrame.Angles(math.rad(r[1]), math.rad(r[2]), math.rad(r[3])), Vector3.new(sc[1], sc[2], sc[3])
		end
		-- a Body scale is about the FEET (BossMoves): the Body part's centre and every group's pivot move with it
		local bp, br, bs = pr("Body")
		local feet = CFrame.new(bp) * br
		local rel = rg.bodyRel
		local lo = boxLow(feet * CFrame.new(rel.Position * bs) * rel.Rotation, rg.body.Size * bs)
		local loG = "Body"
		for g, j in pairs(rg.parts) do
			local p, r, sc = pr(g)
			local piv = rel * j.C0
			-- a group's scale is about its PIVOT (BossMoves: the size scaled, the position corrected)
			local c1 = CFrame.new(j.C1i.Position * sc) * j.C1i.Rotation
			local l = boxLow(feet * CFrame.new(piv.Position * bs) * piv.Rotation * (CFrame.new(p) * r) * c1, j.part.Size * sc)
			if l < lo then lo, loG = l, g end
		end
		return lo / rg.H, loG
	end
	local FLOAT = { z3_t4 = true, z3_t6 = true, z6_t2 = true }
	local FLY = { z3_t2 = true, z4_t6 = true, z5_t2 = true }
	for _, id in ipairs(BATCH_B) do
		local m = templateOf(id)
		if not m then
			C("E6 " .. id .. ": the imported template Boss_" .. id .. " is in Workspace.Zones (SetupBosses)", false)
			continue
		end
		local rg = rig(m)
		local bt = Brick[id].bodyType
		local worst, worstAt = 1e9, "-"
		for _, n in ipairs(ALL) do
			local mv = n ~= "carryRock" and Moves.resolve(bt, id, n)
			if mv then
				for s2 = 0, 48 do
					local t = mv.length * s2 / 48
					local lo, g = lowAll(rg, mv, t)
					if lo < worst then worst, worstAt = lo, ("%s at %.2f s (%s)"):format(n, t, g) end
				end
			end
		end
		C(("E6 %s: every move (%d names), 48 samples each, on the real template: the lowest CORNER of any part is %.4f H (>= -0.01 H; worst %s)"):format(id, #ALL - 1, worst, worstAt), worst >= -0.01)
		if FLOAT[id] or FLY[id] then
			local lo, hi = 1e9, -1e9
			for _, n in ipairs({ "guard", "idle", "halfIdle", "walk" }) do
				local mv = Moves.resolve(bt, id, n)
				for s2 = 0, 96 do
					local l = lowAll(rg, mv, mv.length * s2 / 96)
					lo, hi = math.min(lo, l), math.max(hi, l)
				end
			end
			if FLOAT[id] then
				C(("E7 %s: the floater's lowest point stays %.3f to %.3f H above the pad in every base loop (0.06 to 0.10 H, s0.10)"):format(id, lo, hi), lo >= 0.06 - 0.005 and hi <= 0.10 + 0.005)
			else
				C(("E7 %s: the flyer's lowest point stays %.3f to %.3f H above the pad in every base loop (0.07 to 0.14 H)"):format(id, lo, hi), lo >= 0.07 and hi <= 0.14)
			end
		end
	end
	-- the snake, the gecko and the beetle: the body never goes below the pad in the walk
	for _, id in ipairs({ "z2_t5", "z2_t3", "z2_t1", "z5_t6", "z6_t4" }) do
		local mv = Moves.resolve(Brick[id].bodyType, id, "walk")
		local lo = 1e9
		for _, k in ipairs(mv.keys) do
			if k.pose.Body and k.pose.Body.p then lo = math.min(lo, k.pose.Body.p[2]) end
		end
		C(("E5 %s: walk keeps the body at or above the pad (lowest Body y %.4f H)"):format(id, lo), lo >= -0.003)
	end
end)

-- F. the special -------------------------------------------------------------------------------------------------------------------------
try("F", function()
	local D = Config.Rewards.DAY7
	local sig = Moves.sig("sp_champ")
	local idle, half, cheer = sig.idle, sig.halfIdle, sig.cheer
	C("F1 idle and halfIdle are loops of JAB_EVERY_S (" .. D.JAB_EVERY_S .. ") seconds", idle.loop and half.loop and idle.length == D.JAB_EVERY_S and half.length == D.JAB_EVERY_S)
	-- jabs: count the out-keys of Sig (z < 0 forward with a yaw)
	local outs = 0
	for _, k in ipairs(idle.keys) do
		local s = k.pose.Sig
		if s and s.p and s.p[3] < 0 then outs += 1 end
	end
	C("F2 one jab per loop: " .. D.JAB_COUNT .. " jabs (Sig forward keys " .. outs .. ")", outs == D.JAB_COUNT)
	local pop
	for _, k in ipairs(idle.keys) do
		local s = k.pose.Sig
		if s and s.p and math.abs(s.p[2] - 0.06) < 1e-9 then pop = pop or k.t end
	end
	C("F3 Lil Jab pops up 0.06 H out of the pouch", pop ~= nil, pop)
	local ts = {}
	for _, k in ipairs(idle.keys) do
		local s = k.pose.Sig
		if s and s.p and s.p[3] < 0 then table.insert(ts, k.t) end
	end
	C("F4 the jabs are " .. D.JAB_S .. " s apart", #ts == 3 and math.abs((ts[2] - ts[1]) - D.JAB_S) < 1e-6 and math.abs((ts[3] - ts[2]) - D.JAB_S) < 1e-6, #ts == 3 and (ts[2] - ts[1]) or #ts)
	-- the bounce is 2 Hz: Body keys every 0.25 s
	local bodyT = {}
	for _, k in ipairs(idle.keys) do if k.pose.Body then table.insert(bodyT, k.t) end end
	C("F5 the bounce is 2 Hz: Body is keyed every 0.25 s over the 12 s loop (49 keys)", #bodyT == 49 and math.abs(bodyT[3] - bodyT[2] - 0.25) < 1e-6, #bodyT)
	-- the cheer: the jump
	local peak = 0
	for _, k in ipairs(cheer.keys) do
		if k.pose.Body and k.pose.Body.p then peak = math.max(peak, k.pose.Body.p[2]) end
	end
	local jump = peak * D.HEIGHT
	C(("F6 the cheer jumps %.2f studs (Config CHEER_JUMP %.2f) with the gloves up"):format(jump, D.CHEER_JUMP), math.abs(jump - D.CHEER_JUMP) < 0.05 and cheer.length >= D.CHEER_S)
	C("F7 the special's height is Config DAY7.HEIGHT and its body type 1", Brick.sp_champ.heightStuds == D.HEIGHT and Brick.sp_champ.bodyType == 1)
end)

-- G. the review line reads the skin ---------------------------------------------------------------------------------------------------------
try("G", function()
	local real = 0
	for id, row in pairs(Brick) do
		if row.standIn == false then real += 1 end
	end
	C("G1 the skin has " .. real .. " real creature rows (the six, the Bag Brute, batch A 10, the special 1, batch B 10, batch C 10 = 38; + the giant (M7) + zone 7's ten + the panda (M75-SETUP) = 50): the review line builds one slot per row", real == 50, real) -- M75-MERGE rebase
	local stand = 0
	for id, row in pairs(Brick) do
		if id:match("^z%d+_t[1-6]$") and row.standIn ~= false then stand += 1 end
	end
	C("G2 after batch C no zone row needs a stand-in (" .. stand .. " remain)", stand == 0, stand)
end)

print(("MovesM6: SUMMARY %d PASS, %d FAIL"):format(passed, failed))
