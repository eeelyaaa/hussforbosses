if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-F1-2 (TEAM CALL M3-R1): the 30 unmodelled creatures draw their zone's modelled boss at tier size. Edit mode, holding the studio lock, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("SetupBosses.lua")      -- builds the six and ServerStorage.BossStandIns (30 scaled clones)
--   require(game.ServerStorage.DevSync:Clone()).run("checks/StandIns.lua")
-- A. Data, both skins (fresh clones of Shared + Skins, so edit-mode require caching hides nothing): all 36 ids have a row with model, groups, body type;
--    30 are standIn = true, 6 false; each stand-in points at z<a>_t<a> of its own zone, copies that boss's model / body type / groups, has the tier's
--    height (= the modelled boss of that tier) and scale = height / base height; both skins have the same keys per row (Skin.shapeDiff).
-- B. Skin.creature (the resolver) for all 36 ids, and Skin.standInIds() = the 30.
-- C. Names: every id has a display name in both skins (the stand-in keeps its own name).
-- E. (M75-SETUP, W2) zone 7 and the panda are REAL: no stand-in is left in either skin, Skin.standInIds() is empty (the zone stand-in count dropped by ten: 10 stand-ins
--    in W1 -> 0), and ServerStorage.BossStandIns holds no template at all (SetupBosses built none: the 36 zone rows are real, and zone 7's ten + sp_scrap too)
-- D. If ServerStorage.BossStandIns exists: 30 templates, bounding height within 2% of the tier's height, H attribute = the tier's height, and the pivot
--    fractions of H that Shared/Moves/_geo.lua holds still match the scaled model (Head / FistL / FistR / Sig / Upper / TailA / TailB offsets / H within 2%
--    of the base boss's fractions, so BossMoves, which uses H, stays valid). The style guide's tier table (4 / 5 / 6.5 / 8 / 11 / 14) is printed as INFO:
--    the six built bosses (4 / 5.3 / 6.8 / 8.3 / 10.9 / 14) are the canonical heights, so a stand-in matches those.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local passed, failed = 0, 0
local function result(ok, what, detail)
	if ok then passed += 1 else failed += 1 end
	print(("StandIns: %s %s%s"):format(ok and "PASS" or "FAIL", what, detail and (" (" .. detail .. ")") or ""))
end
local function near(a, b, tol) return math.abs(a - b) <= tol end

local function freshRoot()
	local root = Instance.new("Folder"); root.Name = "Root"
	ReplicatedStorage.Shared:Clone().Parent = root
	ReplicatedStorage.Skins:Clone().Parent = root
	return root
end
local scratch = Instance.new("Folder"); scratch.Name = "HFB_StandInsCheck_tmp"; scratch.Parent = ServerStorage
local root = freshRoot(); root.Parent = scratch
local SkinMod = require(root.Shared.Skin)
local Ids = require(root.Shared.Ids)
local STYLE_H = { 4, 5, 6.5, 8, 11, 14 }

local rows = {}
local realZone = {} -- M6-G1: per skin, real zone rows beyond the six (batch A)
for _, id in ipairs({ "brickbrawl", "stub" }) do
	local skin = SkinMod.load(id)
	rows[id] = skin.Models.creatures
	local C = skin.Models.creatures
	local N = skin.Names.creatures
	local count, standCount, bad, realCount = 0, 0, {}, 0
	for zone = 1, 6 do
		for tier = 1, 6 do
			local cid = ("z%d_t%d"):format(zone, tier)
			local r = C[cid]
			count += 1
			if type(r) ~= "table" or type(r.model) ~= "string" or r.model == "" or type(r.groups) ~= "table" or type(r.bodyType) ~= "number" or type(r.heightStuds) ~= "number" or type(r.standIn) ~= "boolean" then
				table.insert(bad, cid .. " incomplete")
			else
				-- M6-G1: a zone boss (tier == zone) is always real; since M6 batch A other rows may be real too (standIn = false, own model)
				if tier == zone and r.standIn ~= false then table.insert(bad, cid .. " zone boss flagged standIn") end
				if r.standIn == false and tier ~= zone then realCount += 1 end
				if r.standIn then
					standCount += 1
					local base = C[("z%d_t%d"):format(zone, zone)]
					if r.baseId ~= ("z%d_t%d"):format(zone, zone) then table.insert(bad, cid .. " baseId " .. tostring(r.baseId)) end
					if r.model ~= base.model or r.bodyType ~= base.bodyType or r.groups ~= base.groups then table.insert(bad, cid .. " does not copy its base") end
					local tierH = C[("z%d_t%d"):format(tier, tier)].heightStuds
					if not near(r.heightStuds, tierH, 1e-9) then table.insert(bad, cid .. " height " .. r.heightStuds .. " vs tier " .. tierH) end
					if type(r.scale) ~= "number" or not near(r.scale, tierH / base.heightStuds, 1e-9) then table.insert(bad, cid .. " scale " .. tostring(r.scale)) end
					local n = 0
					for _ in pairs(r.groups) do n += 1 end
					local nb = 0
					for _ in pairs(base.groups) do nb += 1 end
					if n ~= nb then table.insert(bad, cid .. " group count") end
				end
				if type(N[cid]) ~= "string" or N[cid] == "" then table.insert(bad, cid .. " has no name") end
			end
		end
	end
	result(#bad == 0 and count == 36, id .. ": all 36 ids resolve to a model, groups and body type; names present", table.concat(bad, "; "))
	-- M6-G1 (MO-1's patch): the zone stand-in count is 36 minus the real zone rows (the six + batch A's ten + batch B's ten + batch C's ten = 36 real: 0 stand-ins; M6-CR-S3)
	result(standCount == 30 - realCount and standCount + realCount == 30, id .. (": %d flagged standIn = 36 - %d real zone rows"):format(30 - realCount, 6 + realCount), tostring(standCount))
	realZone[id] = realCount
end
do
	local diff = SkinMod.shapeDiff({ creatures = rows.brickbrawl }, { creatures = rows.stub }, "brickbrawl", "stub")
	result(#diff == 0, "Models.creatures has the same shape in brickbrawl and stub (all 36 rows)", table.concat(diff, "; "))
end
do -- real heights for the INFO line
	local C = rows.brickbrawl
	local parts = {}
	for t = 1, 6 do
		local h = C[("z%d_t%d"):format(t, t)].heightStuds
		table.insert(parts, ("t%d %s (style %s, %+.1f%%)"):format(t, h, STYLE_H[t], (h / STYLE_H[t] - 1) * 100))
	end
	print("StandIns: INFO tier heights used = the six built bosses: " .. table.concat(parts, ", "))
end

-- B. the resolver, under the active skin (Skin.Id)
do
	local bad = {}
	local stand = SkinMod.standInIds()
	for zone = 1, 6 do
		for tier = 1, 6 do
			local cid = ("z%d_t%d"):format(zone, tier)
			local c = SkinMod.creature(cid)
			if not c then table.insert(bad, cid .. " nil")
			else
				-- M6-G1: real rows (the six + batch A) resolve to themselves at scale 1; stand-ins to their zone boss
				local wantBase = if c.standIn then ("z%d_t%d"):format(zone, zone) else cid
				if tier == zone and c.standIn then table.insert(bad, cid .. " flag") end
				if c.baseId ~= wantBase then table.insert(bad, cid .. " base " .. tostring(c.baseId)) end
				if not near(c.heightStuds / (SkinMod.creature(c.baseId).heightStuds) , c.scale, 1e-9) then table.insert(bad, cid .. " scale") end
				if not c.standIn and c.scale ~= 1 then table.insert(bad, cid .. " modelled scale") end
			end
		end
	end
	result(#bad == 0 and SkinMod.creature("z9_t9") == nil and SkinMod.creature(5) == nil, "Skin.creature resolves all 36 (6 at scale 1, 30 to their zone boss), nil for a bad id", table.concat(bad, "; "))
	-- M5-B-2: z1_t0, the punching-bag boss, is a real model now (standIn = false, its own groups, the swayer body type): 30 stand-ins again, 37 creatures resolve
	local bagRow = SkinMod.creature("z1_t0")
	-- M6-CT-1: the day-7 special sp_champ is a stand-in (of z4_t4 at 9 studs) until M6-CR-S1 imports Champ Roo: the zone stand-ins are
	-- counted without the specials, and each special must resolve to a modelled boss (its own, or a stand-in's base) at its own height
	local zoneStand, specialStand = 0, 0
	for _, sid in ipairs(stand) do if Ids.isSpecial(sid) then specialStand += 1 else zoneStand += 1 end end
	local wantZone = 30 - (realZone.brickbrawl or 0)
	result(zoneStand == wantZone and table.find(stand, "z1_t0") == nil, ("Skin.standInIds() lists the %d zone stand-ins (36 minus the real zone rows; z1_t0 real since M5-B-2; specials counted apart)"):format(wantZone), tostring(zoneStand) .. " + " .. tostring(specialStand) .. " special")
	local sp = SkinMod.creature(Ids.SPECIAL)
	local spBase = sp and SkinMod.creature(sp.baseId)
	result(sp ~= nil and sp.heightStuds == 9 and (sp.standIn == false or (spBase ~= nil and spBase.standIn == false)),
		"M6: the day-7 special resolves (its own model, or a stand-in of a modelled boss) at 9 studs", sp and (tostring(sp.baseId) .. " h " .. tostring(sp.heightStuds)))
	result(bagRow ~= nil and bagRow.standIn == false and bagRow.baseId == "z1_t0" and bagRow.bodyType == 5 and bagRow.heightStuds == 4.05 and bagRow.scale == 1
		and bagRow.groups.Upper ~= nil and bagRow.groups.Sig ~= nil and bagRow.groups.Body ~= 0 and bagRow.textureId ~= 0, "z1_t0 resolves to its own model: not a stand-in, swayer, H 4.05, six groups with real mesh ids and the atlas", bagRow and tostring(bagRow.baseId))
	do
		local n37, bad37 = 0, {}
		for _, cid in ipairs(Ids.CREATURES) do
			local r = SkinMod.creature(cid)
			if r then n37 += 1 else table.insert(bad37, cid) end
		end
		result(n37 == 37, "Skin.creature resolves all 37 Ids.CREATURES", table.concat(bad37, ","))
	end
	result(#Ids.CREATURES == 37 and #Ids.ROLLABLE == 36 and Ids.CREATURES[37] == "z1_t0", "Ids.CREATURES has 37 ids (36 ROLLABLE + z1_t0 last)", tostring(#Ids.CREATURES))
end

-- E. M75-SETUP: no zone 7 id and not sp_scrap is on a stand-in (the W1 rows drew a modelled boss of the same body type; the real meshes replaced them)
do
	local Z7 = { "z7_t1", "z7_t1b", "z7_t2", "z7_t2b", "z7_t3", "z7_t3b", "z7_t4", "z7_t4b", "z7_t5", "z7_t6", "sp_scrap" }
	for _, sid in ipairs({ "brickbrawl", "stub" }) do
		local bad = {}
		for _, id in ipairs(Z7) do
			local r = rows[sid][id]
			if type(r) ~= "table" then table.insert(bad, id .. " no row") elseif r.standIn ~= false or r.baseId ~= nil or r.scale ~= nil then table.insert(bad, id .. " is a stand-in") end
		end
		local n = 0
		for _, r in pairs(rows[sid]) do if r.standIn == true then n += 1 end end
		result(#bad == 0 and n == 0, sid .. ": none of zone 7's ten or sp_scrap is a stand-in; no stand-in row in the skin at all", table.concat(bad, "; ") .. " standIns=" .. n)
	end
	local stand = SkinMod.standInIds()
	local hit = {}
	for _, id in ipairs(Z7) do if table.find(stand, id) then table.insert(hit, id) end end
	result(#hit == 0 and #stand == 0, "Skin.standInIds() is empty (the zone stand-in count is 0: it was 10 with W1's zone 7 stand-ins)", table.concat(hit, ",") .. " n=" .. #stand)
	for _, id in ipairs(Z7) do
		local c = SkinMod.creature(id)
		if not (c and c.standIn == false and c.scale == 1 and c.baseId == id) then table.insert(hit, id .. " resolves wrong") end
	end
	result(#hit == 0, "Skin.creature resolves the eleven to themselves at scale 1", table.concat(hit, ", "))
end

-- D. the built templates
local tpl = ServerStorage:FindFirstChild("BossStandIns")
if not tpl then
	print("StandIns: INFO ServerStorage.BossStandIns not found: run studio/SetupBosses.lua first for the model checks (D skipped)")
else
	local Geo = require(root.Shared.Moves._geo)
	local C = rows.brickbrawl
	local n, bad, badGeo = 0, {}, {}
	local KEYS = { "Head", "FistL", "FistR", "Sig", "Upper", "TailA", "TailB" }
	for _, m in ipairs(tpl:GetChildren()) do
		n += 1
		local id = m:GetAttribute("CreatureId")
		local r = id and C[id]
		if not r or not r.standIn then table.insert(bad, m.Name .. " no stand-in row") else
			local _, size = m:GetBoundingBox()
			local H = m:GetAttribute("H")
			if H ~= r.heightStuds then table.insert(bad, id .. " H attr " .. tostring(H)) end
			-- the model's bounding height is the base boss's (<= its H, antlers/halo aside) times scale: compare to the base template
			local baseSrc
			local zoneN = tonumber(r.baseId:match("^z(%d+)_"))
			local fx = workspace.Zones:FindFirstChild("Z" .. zoneN) and workspace.Zones["Z" .. zoneN].Pads.Fixed
			baseSrc = fx and fx:FindFirstChild("Boss_" .. r.baseId)
			if baseSrc then
				local _, bsz = baseSrc:GetBoundingBox()
				if not near(size.Y, bsz.Y * r.scale, 0.02 * bsz.Y * r.scale) then table.insert(bad, id .. (" height %.2f vs %.2f"):format(size.Y, bsz.Y * r.scale)) end
				-- pivot fractions of H against the base's (_geo is fractions of H, so moves stay valid iff offsets / H are unchanged)
				local body = m:FindFirstChild("Body")
				local bbody = baseSrc:FindFirstChild("Body")
				if body and bbody then
					for _, k in ipairs(KEYS) do
						local j, bj = body:FindFirstChild(k), bbody:FindFirstChild(k)
						if j and bj and j:IsA("Motor6D") then
							local fr = j.C0.Position / H
							local bfr = bj.C0.Position / baseSrc:GetAttribute("H")
							if (fr - bfr).Magnitude > 0.02 then table.insert(badGeo, id .. " " .. k .. " fraction moved") end
						elseif (j == nil) ~= (bj == nil) then
							table.insert(badGeo, id .. " " .. k .. " group mismatch")
						end
					end
				end
			end
			if Geo.of(id, r.bodyType) == nil and r.bodyType ~= 2 then table.insert(badGeo, id .. " no Geo layout for body type " .. r.bodyType) end
		end
	end
	-- M6-CT-1: + one template per day-7 special still drawn as a stand-in
	local wantN = 30 - (realZone.brickbrawl or 0)
	for _, sid in ipairs(Ids.SPECIALS) do if C[sid] and C[sid].standIn == true then wantN += 1 end end
	result(n == wantN and #bad == 0, "BossStandIns: " .. wantN .. " templates (36 minus the real zone rows, + each special still a stand-in, M6-CT-1), bounding height within 2% of base x scale, H attribute = tier height", table.concat(bad, "; ") .. " n=" .. n)
	result(#badGeo == 0, "BossMoves fractions of H still valid after scale (joint offsets / H equal the base boss's, within 0.02; every body type has a Geo layout)", table.concat(badGeo, "; "))
end

scratch:Destroy()
print(("StandIns: %s, %d passed, %d failed"):format(failed == 0 and "PASS" or "FAIL", passed, failed))
