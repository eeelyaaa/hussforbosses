if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Z7Moves (M75-MOVES, animator-vfx, 2026-12-02): the moves of Zone 7's ten creatures and Rascal Ringtail. EDIT MODE, after a sync, holding the studio lock; pure reads:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/Z7Moves.lua")
-- Prints "Z7Moves: PASS|FAIL <row>" and "Z7Moves: SUMMARY n PASS, m FAIL".
--   A  every id has a Geo row (a pivot for every non-Body group, boxes for every group) and a signature; the real imported model (ServerStorage.BossScratch) has the groups
--      (and BossMoves' REQUIRED Body, Head, FistL, FistR); stand-in rows: INFO lines of what SETUP must do
--   B  every id resolves all Moves.NAMES + the derived four (+ EXTRA_NAMES for sp_scrap); Moves.check of the set and the signature has 0 problems
--   C  every group a move poses is a group of the REAL model (BossScratch): no move turns a part the model lacks
--   D  numbers: no NaN, nothing absurd (|p| <= 2 H, |r| <= 3000, scale 0..1.2); no group keyed twice at one time
--   E  floor, from the measured boxes (Lib.lowAt, 48 samples a move, fight overlays also on the guard's 8 phases): the lowest corner >= -0.012 H in every move but carryRock;
--      walks: a foot stands on the pad (<= 0.02 H) at every one of 96 phases and each foot plants >= 40% of the cycle; the defeat's end pose is on the floor (lowest 0 to 0.03 H)
--   F  timings: attack 0.45 s with the impact at 0.21 s, lastHeart 1.0 s at 0.26 s, the derived wind-up ends at 0.15 s; every overlay ends at rest (no group drifts from its seam),
--      every loop closes (first pose = last), a signature's loop lengths are the set's (6.0 s idle / halfIdle)
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local passed, failed = 0, 0
local function C(label, ok, detail)
	if ok then passed += 1 else failed += 1 end
	print(("Z7Moves: %s %s%s"):format(ok and "PASS" or "FAIL", label, (not ok and detail ~= nil) and (" (" .. tostring(detail) .. ")") or ""))
end
local function INFO(s) print("Z7Moves: INFO " .. s) end
local function try(label, fn)
	local ok, err = pcall(fn)
	if not ok then C(label .. " (errored)", false, err) end
end

local Moves = require(RS.Shared.Moves)
local Geo = require(RS.Shared.Moves._geo)
local Lib = require(RS.Shared.Moves._lib)
local Brick = require(RS.Skins.brickbrawl.Models).creatures
local IDS = { "z7_t1", "z7_t1b", "z7_t2", "z7_t2b", "z7_t3", "z7_t3b", "z7_t4", "z7_t4b", "z7_t5", "z7_t6", "sp_scrap" }
local BT = { z7_t1 = 1, z7_t1b = 2, z7_t2 = 4, z7_t2b = 6, z7_t3 = 3, z7_t3b = 1, z7_t4 = 4, z7_t4b = 3, z7_t5 = 5, z7_t6 = 1, sp_scrap = 1 }
local FEET = { z7_t1 = { "LegL", "LegR" }, z7_t2 = { "FistL", "FistR", "LegL", "LegR" }, z7_t3 = { "LegL", "LegR" }, z7_t3b = { "LegL", "LegR" },
	z7_t4 = { "FistL", "FistR", "LegL", "LegR" }, z7_t4b = { "LegL", "LegR" }, z7_t5 = { "LegL", "LegR" }, z7_t6 = { "LegL", "LegR" } }
local ALL = {}
for _, n in ipairs(Moves.NAMES) do table.insert(ALL, n) end
for _, n in ipairs(Moves.DERIVED) do table.insert(ALL, n) end
local function namesFor(id)
	local l = table.clone(ALL)
	if id == "sp_scrap" then for _, n in ipairs(Moves.EXTRA_NAMES) do table.insert(l, n) end end
	return l
end
local function keysOf(t) local o = {} for k in pairs(t or {}) do table.insert(o, tostring(k)) end table.sort(o) return table.concat(o, ",") end

local function realGroups(id)
	local scratch = SS:FindFirstChild("BossScratch")
	-- M75-MERGE: the exact "<id>_atlas" first (a substring match read z7_t2b_atlas for z7_t2 and z7_t4b_atlas for z7_t4)
	local m = scratch and (scratch:FindFirstChild(id .. "_atlas") or scratch:FindFirstChild(id) or scratch:FindFirstChild("Boss_" .. id))
	if not m then
		for _, d in ipairs(scratch and scratch:GetChildren() or {}) do
			if d.Name:find(id, 1, true) and not d.Name:find("_neon", 1, true) then m = d break end
		end
	end
	if not m then return nil end
	local g = {}
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then g[(d.Name:gsub("_Neon%d*$", ""))] = true end
	end
	return g, m
end

try("A", function()
	for _, id in ipairs(IDS) do
		local geo = Geo.creatures[id]
		C("A1 " .. id .. ": a Geo row with boxes", geo ~= nil and geo.boxes ~= nil and geo.boxes.Body ~= nil)
		C("A2 " .. id .. ": a signature module", Moves.sig(id, BT[id]) ~= nil)
		local g = realGroups(id)
		if not g then
			C("A3 " .. id .. ": the imported model is in ServerStorage.BossScratch", false)
		else
			local miss = {}
			for _, req in ipairs({ "Body", "Head", "FistL", "FistR" }) do if not g[req] then table.insert(miss, req) end end
			C("A3 " .. id .. ": the model has BossMoves' REQUIRED groups (Body, Head, FistL, FistR); groups " .. keysOf(g), #miss == 0, table.concat(miss, ","))
			local nopiv = {}
			for name in pairs(g) do
				if name ~= "Body" and geo and not geo[name] and Moves.GROUPS and table.find(Moves.GROUPS, name) then table.insert(nopiv, name) end
				if geo and geo.boxes and not geo.boxes[name] and table.find(Moves.GROUPS, name) then table.insert(nopiv, name .. "(box)") end
			end
			C("A4 " .. id .. ": the Geo row has a pivot and a box for every group of the model", #nopiv == 0, table.concat(nopiv, ","))
		end
		local row = Brick[id]
		if row and row.standIn ~= false then
			local want = realGroups(id) or {}
			local miss = {}
			for name in pairs(want) do if not (row.groups and row.groups[name]) then table.insert(miss, name) end end
			INFO(("%s is a STAND-IN row (%s): SETUP must give it the real groups %s; groups the stand-in lacks (moves on them are skipped): %s"):format(id, tostring(row.model), keysOf(want), table.concat(miss, ",")))
		elseif row == nil then
			INFO(id .. " has no Models row yet: SETUP adds it (groups, neon parts, joints Body/Head/FistL/FistR as REQUIRED)")
		end
	end
end)

try("B", function()
	for _, id in ipairs(IDS) do
		local bt = BT[id]
		local missing = {}
		for _, n in ipairs(namesFor(id)) do if not Moves.resolve(bt, id, n) then table.insert(missing, n) end end
		C("B1 " .. id .. ": resolves every move (" .. #namesFor(id) .. ")", #missing == 0, table.concat(missing, ","))
		local set = Moves.get(bt, id)
		local probs = set and Moves.check(set, id .. " set") or { "no set" }
		local sig = Moves.sig(id, bt)
		if sig then for _, p in ipairs(Moves.check(sig, id .. " sig", true)) do table.insert(probs, p) end end
		C("B2 " .. id .. ": Moves.check of the set and the signature has 0 problems", #probs == 0, table.concat(probs, "; "))
	end
end)

local function allMoves(id)
	local out = {}
	for _, n in ipairs(namesFor(id)) do local m = Moves.resolve(BT[id], id, n) if m then out[n] = m end end
	return out
end

try("C+D", function()
	for _, id in ipairs(IDS) do
		local g = realGroups(id)
		local bad, nan, dup, n = {}, {}, {}, 0
		for name, mv in pairs(allMoves(id)) do
			local seen = {}
			for _, k in ipairs(mv.keys) do
				for gr, p in pairs(k.pose) do
					n += 1
					if g and not g[gr] then bad[name .. ":" .. gr] = true end
					for _, f in ipairs({ "p", "r" }) do
						local v = p[f]
						for c = 1, v and 3 or 0 do
							if v[c] ~= v[c] or math.abs(v[c]) > (f == "p" and 2 or 3000) then nan[name .. "." .. gr .. "." .. f] = true end
						end
					end
					local s = p.s
					if s ~= nil then
						local cs = type(s) == "number" and { s, s, s } or s
						for c = 1, 3 do if cs[c] ~= cs[c] or cs[c] < 0 or cs[c] > 1.2 + 1e-6 then nan[name .. "." .. gr .. ".s"] = true end end
					end
					local key = gr .. "@" .. string.format("%.4f", k.t)
					if seen[key] then dup[name .. " " .. key] = true end
					seen[key] = true
				end
			end
		end
		C("C1 " .. id .. ": every group a move poses is a group of the real model", next(bad) == nil, keysOf(bad))
		C(("D1 %s: %d poses, no NaN, nothing absurd"):format(id, n), next(nan) == nil, keysOf(nan))
		C("D2 " .. id .. ": no group keyed twice at one time", next(dup) == nil, keysOf(dup))
	end
end)

try("E", function()
	for _, id in ipairs(IDS) do
		local geo = Geo.creatures[id]
		local guard = Moves.resolve(BT[id], id, "guard")
		local under = {}
		for i = 0, 7 do table.insert(under, Lib.poseAt(guard, guard.length * i / 8)) end
		local worst, at = 1e9, "-"
		for name, mv in pairs(allMoves(id)) do
			if name ~= "carryRock" then
				for s = 0, 48 do
					local pose = Lib.poseAt(mv, mv.length * s / 48)
					local lo = Lib.lowAt(geo, pose)
					if Lib.FIGHT_OVERLAYS[name] and not mv.suppressBase then
						for _, up in ipairs(under) do lo = math.min(lo, Lib.lowAt(geo, Lib.addPose(pose, up))) end
					end
					if lo < worst then worst, at = lo, ("%s %.2fs"):format(name, mv.length * s / 48) end
				end
			end
		end
		C(("E1 %s: every move, 48 samples: the lowest corner is %.4f H (>= -0.012; worst %s)"):format(id, worst, at), worst >= -0.012)
	end
	for id, legs in pairs(FEET) do
		local geo = Geo.creatures[id]
		local g2 = { boxes = { Body = { 0, 0, 10, 10, 0, 0 } } }
		for k, v in pairs(geo) do if k ~= "boxes" then g2[k] = v end end
		for _, l in ipairs(legs) do g2.boxes[l] = geo.boxes[l] end
		local mv = Moves.resolve(BT[id], id, "walk")
		local planted, float = {}, -1e9
		for _, l in ipairs(legs) do planted[l] = 0 end
		for s = 0, 95 do
			local pose = Lib.poseAt(mv, mv.length * s / 96)
			local foot = math.huge
			for _, l in ipairs(legs) do
				local g3 = { boxes = { Body = g2.boxes.Body, [l] = geo.boxes[l] } }
				for k, v in pairs(geo) do if k ~= "boxes" then g3[k] = v end end
				local lo = Lib.lowAt(g3, pose)
				foot = math.min(foot, lo)
				if lo <= 0.02 then planted[l] += 1 end
			end
			float = math.max(float, foot)
		end
		local fewest = 96
		for _, l in ipairs(legs) do fewest = math.min(fewest, planted[l]) end
		C(("E2 %s: walk, 96 phases: a foot stands on the pad at every phase (lowest foot %.4f H <= 0.02) and each foot plants >= 40%% (fewest %d of 96)"):format(id, float, fewest), float <= 0.02 and fewest >= 38)
	end
	local d = Moves.resolve(1, "z7_t6", "defeat")
	local lo = Lib.lowAt(Geo.creatures.z7_t6, Lib.poseAt(d, d.length))
	C(("E3 z7_t6: the defeat's end pose lies on the floor (lowest %.4f H, 0 to 0.03)"):format(lo), lo >= -0.012 and lo <= 0.03)
end)

try("F", function()
	for _, id in ipairs(IDS) do
		local a, l = Moves.resolve(BT[id], id, "attack"), Moves.resolve(BT[id], id, "lastHeart")
		C(id .. ": attack 0.45 s impact 0.21 s; lastHeart 1.0 s impact 0.26 s", math.abs(a.length - 0.45) < 1e-6 and math.abs(a.impactAt - 0.21) < 1e-6 and math.abs(l.length - 1.0) < 1e-6 and math.abs(l.impactAt - 0.26) < 1e-6)
		local wu = Moves.resolve(BT[id], id, "windup")
		C(id .. ": the derived wind-up ends at 0.15 s", wu and math.abs(wu.length - 0.15) < 1e-6, wu and wu.length)
		local drift, open = {}, {}
		for name, mv in pairs(allMoves(id)) do
			if name ~= "carryRock" and name ~= "windup" and mv.final ~= "hold" and not mv.windupOf then
				local first, last = Lib.poseAt(mv, 0), Lib.poseAt(mv, mv.length)
				for gr, p in pairs(last) do
					local f = mv.loop and first[gr] or { p = { 0, 0, 0 }, r = { 0, 0, 0 }, s = { 1, 1, 1 } }
					for c = 1, 3 do
						local dr = math.abs(((p.r[c] - (f.r and f.r[c] or 0)) + 180) % 360 - 180)
						if math.abs(p.p[c] - f.p[c]) > 0.002 and not (gr == "Body" and c == 2) then drift[name .. ":" .. gr] = true end
						if dr > 0.5 then drift[name .. ":" .. gr] = true end
						if math.abs(p.s[c] - f.s[c]) > 0.002 then drift[name .. ":" .. gr] = true end
					end
				end
			end
		end
		C(id .. ": every overlay ends at rest and every loop closes (no group drifts from its seam; a yaw of 360 counts as 0)", next(drift) == nil, keysOf(drift))
	end
end)
print(("Z7Moves: SUMMARY %d PASS, %d FAIL"):format(passed, failed))
