if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
workspace:SetAttribute("LiveWorldMode", "hide"); require(game.ServerStorage.DevSync:Clone()).run("LiveWorld.lua") -- REL75-WORLD-1: start from the built state (every flag world back in ServerStorage)
-- Z7Setup (M75-SETUP, animator-vfx, 2026-12-03): the eleven M7.5 creatures (Zone 7's ten and Rascal Ringtail) are real in the game. EDIT MODE, after a sync and after
-- studio/SetupBosses.lua, holding the studio lock:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/Z7Setup.lua")
-- Prints "Z7Setup: PASS|FAIL <row>" and "Z7Setup: <n> passed, <m> failed". Puts every flag hook back (it leaves none) and ends with the flags in their edit-mode state.
--   A  the skin rows (both skins, fresh clones): the eleven are real (standIn false), model Boss_<id>, a mesh id for every group (brickbrawl: a non-zero number; the stub: 0), the one
--      atlas, the neon pieces the modeler's files carry; the same shape in both skins; no zone 7 id is a stand-in (Skin.standInIds)
--   B  every creature has a template (the ten under ServerStorage.FlagWorld.ZONE7.Z7Templates, sp_scrap on Z1's Fixed pad or held out), and each template: every mesh id equals its skin
--      row, TextureID = the atlas, Color white, SmoothPlastic, neon pieces Neon material and the row's neon id, the required joints (Body, Head, FistL, FistR and a Motor6D per group
--      under Body), attributes (CreatureId, BodyType, H = the row, tag HFB_Boss, Persistent), height within 15% of H, the lowest point on the floor (0.05), no coplanar group faces
--   C  all 78 meshes and the texture are group-owned (MarketplaceService:GetProductInfo -> Creator Group 432262304)
--   D  Live-safety, with the hook off then on: ZONE7 off = no Boss_z7_* anywhere in Workspace (and none in ReplicatedStorage / StarterGui / Lighting); ZONE7 on = the ten are in
--      Workspace.FlagWorld.ZONE7.Z7Templates under an HFB_BossPad folder (never drawn); RED_PANDA off = Systems/FlagWorld holds Boss_sp_scrap out of Workspace, on = it is back
local CollectionService = game:GetService("CollectionService")
local Marketplace = game:GetService("MarketplaceService")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local passed, failed = 0, 0
local LOG = {} -- also left in ServerStorage attribute Z7SetupLog (the console buffer can lag a long run); read it, then clear it
local function C(label, ok, detail)
	if ok then passed += 1 else failed += 1 end
	local l = ("Z7Setup: %s %s%s"):format(ok and "PASS" or "FAIL", label, (detail ~= nil and detail ~= "") and (" (" .. tostring(detail) .. ")") or "")
	print(l)
	table.insert(LOG, l)
end
local function try(label, fn)
	local ok, err = pcall(fn)
	if not ok then C(label .. " (errored)", false, err) end
end

local IDS = { "z7_t1", "z7_t1b", "z7_t2", "z7_t2b", "z7_t3", "z7_t3b", "z7_t4", "z7_t4b", "z7_t5", "z7_t6", "sp_scrap" }
local BT = { z7_t1 = 1, z7_t1b = 2, z7_t2 = 4, z7_t2b = 6, z7_t3 = 3, z7_t3b = 1, z7_t4 = 4, z7_t4b = 3, z7_t5 = 5, z7_t6 = 1, sp_scrap = 1 }
local H = { z7_t1 = 4, z7_t1b = 4, z7_t2 = 5.3, z7_t2b = 5.3, z7_t3 = 6.8, z7_t3b = 6.8, z7_t4 = 8.3, z7_t4b = 8.3, z7_t5 = 10.9, z7_t6 = 14, sp_scrap = 6.8 }
local GROUPS = { -- the modeler's groups.json (assets-src/models/m7/<id>.groups.json)
	z7_t1 = { "Body", "FistL", "FistR", "Head", "LegL", "LegR" }, z7_t1b = { "Body", "FistL", "FistR", "Head", "Sig" },
	z7_t2 = { "Body", "FistL", "FistR", "Head", "LegL", "LegR" }, z7_t2b = { "Body", "FistL", "FistR", "Head", "WingL", "WingR" },
	z7_t3 = { "Body", "FistL", "FistR", "Head", "LegL", "LegR", "TailA", "TailB" }, z7_t3b = { "Body", "FistL", "FistR", "Head", "LegL", "LegR", "Sig" },
	z7_t4 = { "Body", "FistL", "FistR", "Head", "LegL", "LegR" }, z7_t4b = { "Body", "FistL", "FistR", "Head", "LegL", "LegR", "TailA", "TailB" },
	z7_t5 = { "Body", "FistL", "FistR", "Head", "LegL", "LegR", "Upper" }, z7_t6 = { "Body", "FistL", "FistR", "Head", "LegL", "LegR" },
	sp_scrap = { "Body", "FistL", "FistR", "Head", "TailA", "TailB" },
}
local NEON = { z7_t3b = { "Sig" }, z7_t4b = { "Body", "TailB" }, z7_t5 = { "Body", "Upper" }, z7_t6 = { "Body", "Head" } }
local ATLAS, GROUP_ID = 108460924455373, 432262304
local TOL_H, TOL_FLOOR = 0.15, 0.05
local function setOf(l) local s = {} for _, v in ipairs(l) do s[v] = true end return s end
local function count(t) local n = 0 for _ in pairs(t) do n += 1 end return n end

-- fresh clones, so edit-mode require caching hides nothing
local scratch = Instance.new("Folder"); scratch.Name = "HFB_Z7SetupCheck_tmp"; scratch.Parent = SS
local root = Instance.new("Folder"); root.Name = "Root"; root.Parent = scratch
RS.Shared:Clone().Parent = root
RS.Skins:Clone().Parent = root
local SkinMod = require(root.Shared.Skin)
local rows = {}
local ok0, err0 = pcall(function()
	for _, sid in ipairs({ "brickbrawl", "stub" }) do rows[sid] = SkinMod.load(sid).Models.creatures end
end)
if not ok0 then C("both skins load", false, err0) end

-- A. the skin rows
for _, sid in ipairs({ "brickbrawl", "stub" }) do
	local Cr = rows[sid]
	if Cr then
		local bad = {}
		for _, id in ipairs(IDS) do
			local r = Cr[id]
			if type(r) ~= "table" then table.insert(bad, id .. " no row")
			else
				if r.standIn ~= false then table.insert(bad, id .. " is a stand-in") end
				if r.baseId ~= nil or r.scale ~= nil then table.insert(bad, id .. " carries baseId/scale") end
				if r.bodyType ~= BT[id] then table.insert(bad, id .. " bodyType " .. tostring(r.bodyType)) end
				if r.heightStuds ~= H[id] then table.insert(bad, id .. " height " .. tostring(r.heightStuds)) end
				if r.model ~= ("Boss_" .. id) .. (sid == "stub" and "_stub" or "") then table.insert(bad, id .. " model " .. tostring(r.model)) end
				local want = setOf(GROUPS[id])
				if type(r.groups) ~= "table" or count(r.groups) ~= #GROUPS[id] then table.insert(bad, id .. " group count") else
					for g, mid in pairs(r.groups) do
						if not want[g] then table.insert(bad, id .. " stray group " .. g) end
						if sid == "brickbrawl" and not (type(mid) == "number" and mid > 0) then table.insert(bad, id .. "." .. g .. " no mesh id") end
						if sid == "stub" and mid ~= 0 then table.insert(bad, id .. "." .. g .. " stub id not 0") end
					end
				end
				if sid == "brickbrawl" and r.textureId ~= ATLAS then table.insert(bad, id .. " textureId " .. tostring(r.textureId)) end
				local wantN = NEON[id]
				if wantN then
					if type(r.neon) ~= "table" or count(r.neon) ~= #wantN then table.insert(bad, id .. " neon count") else
						for _, g in ipairs(wantN) do
							local v = r.neon[g]
							if v == nil or (sid == "brickbrawl" and not (type(v) == "number" and v > 0)) then table.insert(bad, id .. " neon " .. g) end
						end
					end
				elseif r.neon ~= nil then
					table.insert(bad, id .. " has neon but the modeler made none")
				end
			end
		end
		C(sid .. ": the eleven rows are real (standIn false, own model name, groups = the modeler's, the one atlas, the neon pieces)", #bad == 0, table.concat(bad, "; "))
	end
end
if rows.brickbrawl and rows.stub then
	local diff = SkinMod.shapeDiff({ creatures = rows.brickbrawl }, { creatures = rows.stub }, "brickbrawl", "stub")
	C("Models.creatures has the same shape in brickbrawl and stub (every row, the eleven included)", #diff == 0, table.concat(diff, "; "))
	local n = 0
	for id, r in pairs(rows.brickbrawl) do if r.standIn == true then n += 1 end end
	C("no creature row of brickbrawl is a stand-in any more (zone 7 and the panda real; the zone stand-in count is 0)", n == 0, n .. " stand-in rows")
end
try("Skin.standInIds lists none of the eleven", function()
	local stand = SkinMod.standInIds()
	local hit = {}
	for _, id in ipairs(IDS) do if table.find(stand, id) then table.insert(hit, id) end end
	C("Skin.standInIds() lists none of the eleven", #hit == 0 and #stand == 0, table.concat(hit, ",") .. " n=" .. #stand)
end)

-- B. the templates. ZONE7's home and sp_scrap's (Z1 Fixed, or held out in ServerStorage.HFB_FlagTemplates)
local function findTemplate(id)
	local name = "Boss_" .. id
	if id == "sp_scrap" then
		local f = workspace:FindFirstChild("Zones") and workspace.Zones:FindFirstChild("Z1") and workspace.Zones.Z1:FindFirstChild("Pads") and workspace.Zones.Z1.Pads:FindFirstChild("Fixed")
		local m = f and f:FindFirstChild(name)
		if m then return m, f end
		local held = SS:FindFirstChild("HFB_FlagTemplates")
		return held and held:FindFirstChild(name), f
	end
	local fw = SS:FindFirstChild("FlagWorld") and SS.FlagWorld:FindFirstChild("ZONE7")
	local home = fw and fw:FindFirstChild("Z7Templates")
	if not home then
		local W = workspace:FindFirstChild("FlagWorld") and workspace.FlagWorld:FindFirstChild("ZONE7")
		home = W and W:FindFirstChild("Z7Templates")
	end
	return home and home:FindFirstChild(name), home
end
local function lowestY(m)
	local low = math.huge
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			local cf, sz = p.CFrame, p.Size
			for sx = -1, 1, 2 do for sy = -1, 1, 2 do for sz2 = -1, 1, 2 do
				low = math.min(low, cf:PointToWorldSpace(Vector3.new(sx * sz.X / 2, sy * sz.Y / 2, sz2 * sz.Z / 2)).Y)
			end end end
		end
	end
	return low
end
local ZC = require(RS.Shared.Config.Zones)
for _, id in ipairs(IDS) do
	try("template " .. id, function()
		local row = rows.brickbrawl and rows.brickbrawl[id]
		local m, holder = findTemplate(id)
		C(id .. ": a template Boss_" .. id .. " exists", m ~= nil and row ~= nil, holder and holder:GetFullName() or "no holder")
		if not (m and row) then return end
		local body = m:FindFirstChild("Body")
		local bad, joints = {}, 0
		for _, g in ipairs(GROUPS[id]) do
			local p = m:FindFirstChild(g)
			if not (p and p:IsA("MeshPart")) then table.insert(bad, g .. " missing") else
				if not p.MeshId:find(tostring(row.groups[g]), 1, true) then table.insert(bad, g .. " mesh id is not the skin row's") end
				if not p.TextureID:find(tostring(row.textureId), 1, true) then table.insert(bad, g .. " texture") end
				if p.Color ~= Color3.new(1, 1, 1) then table.insert(bad, g .. " not white") end
				if p.Material ~= Enum.Material.SmoothPlastic then table.insert(bad, g .. " material") end
				if p.Reflectance ~= 0 then table.insert(bad, g .. " reflectance") end
			end
			if g ~= "Body" and body then
				local j = body:FindFirstChild(g)
				if j and j:IsA("Motor6D") and j.Part0 == body and j.Part1 == p then joints += 1 else table.insert(bad, g .. " joint") end
			end
		end
		C(id .. ": every group's MeshId equals its skin row, TextureID = the atlas, Color white, SmoothPlastic, Reflectance 0", #bad == 0, table.concat(bad, "; "))
		for _, g in ipairs({ "Body", "Head", "FistL", "FistR" }) do
			if not m:FindFirstChild(g) then table.insert(bad, "required " .. g) end
		end
		C(id .. ": Body, Head, FistL, FistR present (BossMoves REQUIRED) and a flat Motor6D per non-root group under Body (" .. joints .. ")",
			m:FindFirstChild("Head") ~= nil and m:FindFirstChild("FistL") ~= nil and m:FindFirstChild("FistR") ~= nil and joints == #GROUPS[id] - 1 and body ~= nil and body.Anchored and m.PrimaryPart == body)
		-- neon pieces
		local wantN = NEON[id] or {}
		local nbad = {}
		for _, g in ipairs(wantN) do
			local np = m:FindFirstChild(g .. "_Neon")
			if not (np and np:IsA("MeshPart")) then table.insert(nbad, g .. "_Neon missing") else
				if np.Material ~= Enum.Material.Neon then table.insert(nbad, g .. " material") end
				if not np.MeshId:find(tostring(row.neon[g]), 1, true) then table.insert(nbad, g .. " neon mesh id") end
				if np.Color ~= Color3.new(1, 1, 1) then table.insert(nbad, g .. " neon colour") end
				local w = np:FindFirstChildOfClass("WeldConstraint")
				if not (w and w.Part0 == m:FindFirstChild(g) and w.Part1 == np) then table.insert(nbad, g .. " weld") end
			end
		end
		local nNeon = 0
		for _, c in ipairs(m:GetChildren()) do if c:IsA("BasePart") and c.Name:find("_Neon", 1, true) then nNeon += 1 end end
		C(id .. ": " .. #wantN .. " neon piece(s) (Material Neon, the row's neon mesh id, welded to their group), no others", #nbad == 0 and nNeon == #wantN, table.concat(nbad, "; ") .. " n=" .. nNeon)
		C(id .. ": attributes CreatureId, BodyType, H = the row; tag HFB_Boss; Persistent",
			m:GetAttribute("CreatureId") == id and m:GetAttribute("BodyType") == BT[id] and m:GetAttribute("H") == H[id] and CollectionService:HasTag(m, "HFB_Boss") and m.ModelStreamingMode == Enum.ModelStreamingMode.Persistent)
		local _, size = m:GetBoundingBox()
		C(id .. (": built height %.2f within %d%% of H %s"):format(size.Y, TOL_H * 100, tostring(H[id])), math.abs(size.Y - H[id]) <= TOL_H * H[id])
		-- the floor: z7 on the floor top (Y of M5 GROUND_Y), the panda on its pad's BossAnchor
		local ground
		if id == "sp_scrap" then
			local a = holder and holder:FindFirstChild("BossAnchor")
			ground = a and a.Position.Y
		else
			ground = ZC.M5.FALLBACK_AREA.GROUND_Y
		end
		local low = lowestY(m)
		C(id .. (": the lowest point at rest is on the floor (%.3f vs %s, within %.2f)"):format(low, tostring(ground), TOL_FLOOR), ground ~= nil and math.abs(low - ground) <= TOL_FLOOR)
		if id ~= "sp_scrap" then
			local pad = m.Parent
			C(id .. ": its holder is a folder tagged HFB_BossPad (never drawn, no aura)", pad ~= nil and CollectionService:HasTag(pad, "HFB_BossPad") and pad:IsA("Folder"))
		end
	end)
end
-- no two of the ten overlap each other (a 5 x 2 grid, 14 apart)
try("templates apart", function()
	local boxes, bad = {}, {}
	for _, id in ipairs(IDS) do
		if id ~= "sp_scrap" then
			local m = findTemplate(id)
			if m then
				local cf, size = m:GetBoundingBox()
				table.insert(boxes, { id = id, c = cf.Position, hx = size.X / 2, hz = size.Z / 2 })
			end
		end
	end
	for i = 1, #boxes do for j = i + 1, #boxes do
		local a, b = boxes[i], boxes[j]
		if math.abs(a.c.X - b.c.X) < a.hx + b.hx and math.abs(a.c.Z - b.c.Z) < a.hz + b.hz then table.insert(bad, a.id .. "/" .. b.id) end
	end end
	C("the ten zone 7 templates stand apart (no overlapping footprints)", #boxes == 10 and #bad == 0, table.concat(bad, ", ") .. " n=" .. #boxes)
end)

-- C. group ownership (78 meshes + the texture)
try("ownership", function()
	local ids = { ATLAS }
	local owner = {}
	for _, id in ipairs(IDS) do
		local r = rows.brickbrawl[id]
		for g, mid in pairs(r.groups) do table.insert(ids, mid); owner[mid] = id .. "." .. g end
		for g, mid in pairs(r.neon or {}) do table.insert(ids, mid); owner[mid] = id .. "." .. g .. "_Neon" end
	end
	owner[ATLAS] = "texture m75-atlas"
	local bad, n = {}, 0
	for _, aid in ipairs(ids) do
		local info
		for try_ = 1, 4 do
			local ok, res = pcall(function() return Marketplace:GetProductInfo(aid) end)
			if ok and type(res) == "table" then info = res break end
			task.wait(1.5 * try_)
		end
		if not info then table.insert(bad, owner[aid] .. " " .. aid .. " unreadable") else
			local cr = info.Creator
			if cr and cr.CreatorType == "Group" and cr.CreatorTargetId == GROUP_ID then n += 1 else
				table.insert(bad, ("%s %d owner %s:%s"):format(owner[aid], aid, tostring(cr and cr.CreatorType), tostring(cr and cr.CreatorTargetId)))
			end
		end
		task.wait(0.12)
	end
	C(("all %d ids (78 meshes + the atlas) are Group:%d (GetProductInfo)"):format(#ids, GROUP_ID), #bad == 0 and n == 79 and #ids == 79, table.concat(bad, "; ") .. " ok=" .. n)
end)

-- D. Live-safety, through Systems/FlagWorld with the flag hooks
local function withHook(name, value, fn)
	local key = "HFB_" .. name
	local old = workspace:GetAttribute(key)
	workspace:SetAttribute(key, value)
	local ok, err = pcall(fn)
	workspace:SetAttribute(key, old)
	if not ok then error(err, 0) end
end
local function whereIs(prefix)
	local hits = {}
	for _, svc in ipairs({ workspace, RS, game:GetService("StarterGui"), game:GetService("Lighting"), game:GetService("StarterPack"), game:GetService("ReplicatedFirst"), game:GetService("StarterPlayer") }) do
		for _, d in ipairs(svc:GetDescendants()) do
			if d:IsA("Model") and d.Name:sub(1, #prefix) == prefix then table.insert(hits, d:GetFullName()) end
		end
	end
	return hits
end
local FWmod = SSS:FindFirstChild("Systems") and SSS.Systems:FindFirstChild("FlagWorld")
local FW = FWmod and require(FWmod) :: any
C("Systems/FlagWorld present (synced)", FW ~= nil)
if FW then
	local ok, err = pcall(function()
		withHook("Flag_ZONE7", "off", function()
			FW.apply("ZONE7")
			local hits = whereIs("Boss_z7_")
			C("ZONE7 off: no Boss_z7_* model in Workspace, ReplicatedStorage, StarterGui, Lighting, StarterPack, ReplicatedFirst or StarterPlayer (nothing a client can reach)", #hits == 0, table.concat(hits, ", "))
			local home = SS:FindFirstChild("FlagWorld") and SS.FlagWorld:FindFirstChild("ZONE7") and SS.FlagWorld.ZONE7:FindFirstChild("Z7Templates")
			C("ZONE7 off: the ten templates wait in ServerStorage.FlagWorld.ZONE7.Z7Templates", home ~= nil and #home:GetChildren() == 10, home and tostring(#home:GetChildren()))
			local tagged = 0
			for _, m in ipairs(CollectionService:GetTagged("HFB_Boss")) do
				if (m:GetAttribute("CreatureId") or ""):sub(1, 3) == "z7_" and m:IsDescendantOf(workspace) then tagged += 1 end
			end
			C("ZONE7 off: no HFB_Boss-tagged zone 7 model in Workspace", tagged == 0, tostring(tagged))
		end)
		withHook("Flag_ZONE7", "on", function()
			FW.apply("ZONE7")
			local W = workspace:FindFirstChild("FlagWorld") and workspace.FlagWorld:FindFirstChild("ZONE7")
			local home = W and W:FindFirstChild("Z7Templates")
			C("ZONE7 on: the ten templates are in Workspace.FlagWorld.ZONE7.Z7Templates under an HFB_BossPad folder", home ~= nil and #home:GetChildren() == 10 and CollectionService:HasTag(home, "HFB_BossPad"), home and tostring(#home:GetChildren()))
			local tagged = 0
			for _, m in ipairs(CollectionService:GetTagged("HFB_Boss")) do
				if (m:GetAttribute("CreatureId") or ""):sub(1, 3) == "z7_" and m:IsDescendantOf(workspace) and m.ModelStreamingMode == Enum.ModelStreamingMode.Persistent then tagged += 1 end
			end
			C("ZONE7 on: the ten are tagged HFB_Boss and Persistent (the client takes their templates; the server reads their boxes)", tagged == 10, tostring(tagged))
		end)
		withHook("Flag_ZONE7", "off", function() FW.apply("ZONE7") end)
		-- the panda's template: Config.Specials.ROWS.sp_scrap.flag = RED_PANDA
		withHook("Flag_RED_PANDA", "off", function()
			FW.applyTemplates("RED_PANDA")
			local inWs = {}
			for _, d in ipairs(workspace:GetDescendants()) do if d:IsA("Model") and d.Name == "Boss_sp_scrap" then table.insert(inWs, d:GetFullName()) end end
			local held = FW.heldTemplates().RED_PANDA
			C("RED_PANDA off: Boss_sp_scrap is held out of Workspace (ServerStorage.HFB_FlagTemplates), as the giant's is", #inWs == 0 and held ~= nil and table.find(held, "sp_scrap") ~= nil
				and SS:FindFirstChild("HFB_FlagTemplates") ~= nil and SS.HFB_FlagTemplates:FindFirstChild("Boss_sp_scrap") ~= nil, table.concat(inWs, ", "))
		end)
		withHook("Flag_RED_PANDA", "on", function()
			FW.applyTemplates("RED_PANDA")
			local back = workspace:FindFirstChild("Zones") and workspace.Zones.Z1.Pads.Fixed:FindFirstChild("Boss_sp_scrap")
			C("RED_PANDA on: Boss_sp_scrap is back on Z1's Fixed pad and nothing stays held", back ~= nil and SS:FindFirstChild("HFB_FlagTemplates") == nil)
		end)
	end)
	if not ok then C("Live-safety section ran without an error", false, err) end
end
local left = {}
for k in pairs(workspace:GetAttributes()) do if k:find("^HFB_Flag_") then table.insert(left, k) end end
C("the check left no HFB_Flag_ hook behind", #left == 0, table.concat(left, ","))
scratch:Destroy()
table.insert(LOG, ("Z7Setup: %s, %d passed, %d failed"):format(failed == 0 and "PASS" or "FAIL", passed, failed))
print(LOG[#LOG])
SS:SetAttribute("Z7SetupLog", table.concat(LOG, string.char(10)))

-- REL75-WORLD-1: leave the place in its saved state (every Live = true flag's world shown, as a player's server makes it)
require(game.ServerStorage.DevSync:Clone()).run("LiveWorld.lua")
