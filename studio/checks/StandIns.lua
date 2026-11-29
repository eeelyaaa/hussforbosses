if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-F1-2 (TEAM CALL M3-R1): the 30 unmodelled creatures draw their zone's modelled boss at tier size. Edit mode, holding the studio lock, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("SetupBosses.lua")      -- builds the six and ServerStorage.BossStandIns (30 scaled clones)
--   require(game.ServerStorage.DevSync:Clone()).run("checks/StandIns.lua")
-- A. Data, both skins (fresh clones of Shared + Skins, so edit-mode require caching hides nothing): all 36 ids have a row with model, groups, body type;
--    30 are standIn = true, 6 false; each stand-in points at z<a>_t<a> of its own zone, copies that boss's model / body type / groups, has the tier's
--    height (= the modelled boss of that tier) and scale = height / base height; both skins have the same keys per row (Skin.shapeDiff).
-- B. Skin.creature (the resolver) for all 36 ids, and Skin.standInIds() = the 30.
-- C. Names: every id has a display name in both skins (the stand-in keeps its own name).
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
for _, id in ipairs({ "brickbrawl", "stub" }) do
	local skin = SkinMod.load(id)
	rows[id] = skin.Models.creatures
	local C = skin.Models.creatures
	local N = skin.Names.creatures
	local count, standCount, bad = 0, 0, {}
	for zone = 1, 6 do
		for tier = 1, 6 do
			local cid = ("z%d_t%d"):format(zone, tier)
			local r = C[cid]
			count += 1
			if type(r) ~= "table" or type(r.model) ~= "string" or r.model == "" or type(r.groups) ~= "table" or type(r.bodyType) ~= "number" or type(r.heightStuds) ~= "number" or type(r.standIn) ~= "boolean" then
				table.insert(bad, cid .. " incomplete")
			else
				local isStand = tier ~= zone
				if r.standIn ~= isStand then table.insert(bad, cid .. " standIn flag " .. tostring(r.standIn)) end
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
	result(standCount == 30, id .. ": 30 flagged standIn", tostring(standCount))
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
				if c.standIn ~= (tier ~= zone) then table.insert(bad, cid .. " flag") end
				if c.baseId ~= ("z%d_t%d"):format(zone, zone) then table.insert(bad, cid .. " base " .. tostring(c.baseId)) end
				if not near(c.heightStuds / (SkinMod.creature(c.baseId).heightStuds) , c.scale, 1e-9) then table.insert(bad, cid .. " scale") end
				if tier == zone and c.scale ~= 1 then table.insert(bad, cid .. " modelled scale") end
			end
		end
	end
	result(#bad == 0 and SkinMod.creature("z9_t9") == nil and SkinMod.creature(5) == nil, "Skin.creature resolves all 36 (6 at scale 1, 30 to their zone boss), nil for a bad id", table.concat(bad, "; "))
	-- M5-B-2: z1_t0, the punching-bag boss, is a real model now (standIn = false, its own groups, the swayer body type): 30 stand-ins again, 37 creatures resolve
	local bagRow = SkinMod.creature("z1_t0")
	result(#stand == 30 and table.find(stand, "z1_t0") == nil, "Skin.standInIds() lists the 30 again (z1_t0 is real since M5-B-2)", tostring(#stand))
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
	result(n == 30 and #bad == 0, "BossStandIns: 30 templates, bounding height within 2% of base x scale, H attribute = tier height", table.concat(bad, "; ") .. " n=" .. n)
	result(#badGeo == 0, "BossMoves fractions of H still valid after scale (joint offsets / H equal the base boss's, within 0.02; every body type has a Geo layout)", table.concat(badGeo, "; "))
end

scratch:Destroy()
print(("StandIns: %s, %d passed, %d failed"):format(failed == 0 and "PASS" or "FAIL", passed, failed))
