if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M75-PERF (performance-optimizer `perf-m75`, 2026-12-03): the EDIT-MODE half of the M7.5 performance pass. Read-only: it counts and times,
-- it changes nothing in the place (the FlagWorld timing runs PreSaveFlagWorld's own proof, which leaves the place as it found it).
-- Mode in Workspace.HFB_PerfM75 (cleared here):
--   static   zone 7's held world (ServerStorage.FlagWorld.ZONE7) by child: descendants, parts, MeshParts, distinct mesh and texture ids,
--            CastShadow, CanCollide, Neon, lights, emitters, streaming mode; the ten Z7Templates and the panda's template one by one;
--            bag models by tier and the 8-plot worst case; the move tables (tracks = groups a move animates; keys) per creature,
--            zone 7 against zones 1..6 and the specials; the place totals and streaming settings.
--   install  puts the client probe (checks/PerfM75.client.lua, token __LABEL__ = Workspace.HFB_PerfM75Label) over Perf136's
--            ReplicatedFirst.HFB_PerfProbe and the server helper (checks/PerfM75Srv.lua) in ServerScriptService as HFB_PerfM75Srv.
--            Run Perf136 "install" FIRST (it makes the wrappers, the listener and the stock probe this replaces).
--   read     prints the helper's lines (Studio DataStore HFB_Perf_Studio, key m75srv)
--   remove   deletes the helper, the probe and the key (then Perf136 "remove" and a sync)
-- Studio only; never ships.
local HttpService = game:GetService("HttpService")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local RF = game:GetService("ReplicatedFirst")
local mode = workspace:GetAttribute("HFB_PerfM75") or "static"
workspace:SetAttribute("HFB_PerfM75", nil)
local function p(...) local t = table.pack(...) for i = 1, t.n do t[i] = tostring(t[i]) end print(table.concat(t, " ")) end
local function fetch(name)
	local text = HttpService:GetAsync("http://127.0.0.1:34874/studio/checks/" .. name, true)
	local nl = text:find("\n", 1, true)
	return text:sub(nl + 1)
end

local function cnt(root: Instance?)
	if not root then return "absent" end
	local desc, parts, mesh, shadow, collide, neon, lights, emit, sounds, decals = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
	local meshIds, texIds = {}, {}
	local nMeshIds, nTexIds = 0, 0
	for _, d in ipairs(root:GetDescendants()) do
		desc += 1
		if d:IsA("BasePart") then
			parts += 1
			if d.CastShadow then shadow += 1 end
			if d.CanCollide then collide += 1 end
			if d.Material == Enum.Material.Neon then neon += 1 end
			if d:IsA("MeshPart") then
				mesh += 1
				if not meshIds[d.MeshId] then meshIds[d.MeshId] = true nMeshIds += 1 end
				if d.TextureID ~= "" and not texIds[d.TextureID] then texIds[d.TextureID] = true nTexIds += 1 end
			end
		elseif d:IsA("Light") then lights += 1
		elseif d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then emit += 1
		elseif d:IsA("Sound") then sounds += 1
		elseif d:IsA("Decal") or d:IsA("Texture") or d:IsA("SurfaceAppearance") then
			decals += 1
			local id = d:IsA("SurfaceAppearance") and d.ColorMap or (d :: any).Texture
			if id ~= "" and not texIds[id] then texIds[id] = true nTexIds += 1 end
		end
	end
	return ("desc=%d parts=%d mesh=%d meshIds=%d texIds=%d castShadow=%d canCollide=%d neon=%d lights=%d emitters=%d sounds=%d decals=%d"):format(
		desc, parts, mesh, nMeshIds, nTexIds, shadow, collide, neon, lights, emit, sounds, decals)
end
local function modeOf(i: Instance) return i:IsA("Model") and i.ModelStreamingMode.Name or i.ClassName end

if mode == "static" then
	local FW = SS:FindFirstChild("FlagWorld")
	p("PerfM75 static: Workspace.FlagWorld present =", workspace:FindFirstChild("FlagWorld") ~= nil, "| ServerStorage.FlagWorld children:", FW and #FW:GetChildren() or -1)
	if FW then
		for _, f in ipairs(FW:GetChildren()) do p("PerfM75 FW", f.Name, cnt(f)) end
	end
	local z7 = FW and FW:FindFirstChild("ZONE7")
	p("PerfM75 Z7 total", cnt(z7))
	if z7 then
		for _, c in ipairs(z7:GetChildren()) do
			if c.Name ~= "Z7Templates" then p("PerfM75 Z7 child", c.Name, c.ClassName, modeOf(c), cnt(c)) end
		end
		local tpl = z7:FindFirstChild("Z7Templates", true)
		if tpl then
			p("PerfM75 Z7Templates", modeOf(tpl), cnt(tpl))
			for _, m in ipairs(tpl:GetChildren()) do p("PerfM75 tpl", m.Name, modeOf(m), "CreatureId=" .. tostring(m:GetAttribute("CreatureId")), cnt(m)) end
		end
	end
	local held = SS:FindFirstChild("HFB_FlagTemplates")
	if held then for _, m in ipairs(held:GetChildren()) do p("PerfM75 heldTpl", m.Name, modeOf(m), cnt(m)) end end
	-- the six zones' templates for comparison (Persistent Boss_* in Workspace)
	local sum, n = 0, 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Model") and d.Name:match("^Boss_") and not d:FindFirstAncestor("ReviewLine") then
			n += 1
			for _, x in ipairs(d:GetDescendants()) do if x:IsA("MeshPart") then sum += 1 end end
		end
	end
	p("PerfM75 Workspace Boss_* templates", n, "meshParts", sum)
	-- bags
	local bm = SSS:FindFirstChild("BagModels")
	if bm then
		for _, m in ipairs(bm:GetChildren()) do
			local np = 0
			for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then np += 1 end end
			p("PerfM75 bag", m.Name, "tier=" .. tostring(m:GetAttribute("Tier")), "parts=" .. np, cnt(m))
		end
	else
		p("PerfM75 bag: ServerScriptService.BagModels absent")
	end
	local plots = workspace:FindFirstChild("Plots")
	if plots then
		local looks = {}
		for _, d in ipairs(plots:GetDescendants()) do
			if d.Name == "Look" and d:GetAttribute("Tier") then
				local np = 0
				for _, x in ipairs(d:GetDescendants()) do if x:IsA("BasePart") then np += 1 end end
				table.insert(looks, ("t%s:%d"):format(tostring(d:GetAttribute("Tier")), np))
			end
		end
		p("PerfM75 plot bag looks now", #looks, table.concat(looks, " "))
	end
	-- move tables: tracks and keys per creature
	local okM, Moves = pcall(require, RS.Shared.Moves)
	local okS, Skin = pcall(require, RS.Shared.Skin)
	if okM and okS then
		local rows = {}
		local function measure(id)
			local cr = Skin.creature(id)
			local bt = cr and cr.bodyType
			if not bt then return end
			local maxTracks, maxKeys, sumKeys, moves, worstMove = 0, 0, 0, 0, ""
			local names = table.clone(Moves.NAMES)
			for _, x in ipairs(Moves.EXTRA_NAMES or {}) do table.insert(names, x) end
			for _, name in ipairs(names) do
				local ok, mv = pcall(Moves.resolve, bt, id, name)
				if ok and type(mv) == "table" and type(mv.keys) == "table" then
					moves += 1
					local groups, segs = {}, 0
					for _, k in ipairs(mv.keys) do
						for g in pairs(k.pose or {}) do groups[g] = true segs += 1 end
					end
					local ng = 0
					for _ in pairs(groups) do ng += 1 end
					sumKeys += segs
					if ng > maxTracks then maxTracks = ng worstMove = name end
					if segs > maxKeys then maxKeys = segs end
				end
			end
			table.insert(rows, { id = id, bt = bt, tracks = maxTracks, keys = maxKeys, sum = sumKeys, moves = moves, worst = worstMove })
		end
		for _, f in ipairs(RS.Shared.Moves.sig:GetChildren()) do measure(f.Name) end
		local w6 = { tracks = 0, keys = 0 }
		local w7 = { tracks = 0, keys = 0 }
		for _, r in ipairs(rows) do
			local w = r.id:match("^z7_") and w7 or (r.id:match("^z[1-6]_") and w6 or nil)
			if w then
				if r.tracks > w.tracks then w.tracks = r.tracks w.tid = r.id end
				if r.keys > w.keys then w.keys = r.keys w.kid = r.id end
			end
			if r.id:match("^z7_") or r.id:match("^sp_") then
				p(("PerfM75 moves %s bt=%d moves=%d maxTracks=%d (%s) maxKeySegs=%d sumKeySegs=%d"):format(r.id, r.bt, r.moves, r.tracks, r.worst, r.keys, r.sum))
			end
		end
		p(("PerfM75 moves WORST zones1-6: tracks %d (%s) keySegs %d (%s) | zone7: tracks %d (%s) keySegs %d (%s)"):format(
			w6.tracks, tostring(w6.tid), w6.keys, tostring(w6.kid), w7.tracks, tostring(w7.tid), w7.keys, tostring(w7.kid)))
	else
		p("PerfM75 moves: require failed", tostring(Moves), tostring(Skin))
	end
	-- place totals
	local function parts(root) local n = 0 for _, d in ipairs(root:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end return n end
	local wsParts = parts(workspace)
	local z7Parts = z7 and parts(z7) or 0
	p(("PerfM75 place: Workspace parts %d; + zone 7 when shown %d = %d (budget 11,000); ServerStorage parts %d"):format(wsParts, z7Parts, wsParts + z7Parts, parts(SS)))
	p("PerfM75 streaming", workspace.StreamingEnabled, workspace.StreamingTargetRadius, workspace.StreamingMinRadius, workspace.StreamingIntegrityMode.Name, workspace.StreamOutBehavior.Name)
	local h7 = z7 and z7:FindFirstChild("Hazard_7", true)
	p("PerfM75 Hazard_7", h7 and modeOf(h7) or "absent", cnt(h7))
	-- sounds: what the skin wires for M7.5
	local okA, CA = pcall(function() return require(RS.Shared.Config).Audio end)
	if okA and CA then
		local nk = 0
		for _ in pairs(CA.KEYS_M75 or {}) do nk += 1 end
		p("PerfM75 audio KEYS_M75", nk, "tierA_M75", CA.TIER_A_M75 and #CA.TIER_A_M75 or -1)
	end
	print("PerfM75: PASS static")
elseif mode == "install" then
	local label = workspace:GetAttribute("HFB_PerfM75Label") or "on"
	workspace:SetAttribute("HFB_PerfM75Label", nil)
	local old = RF:FindFirstChild("HFB_PerfProbe")
	if not old then error("PerfM75: run Perf136 install first", 0) end
	old.Source = (fetch("PerfM75.client.lua"):gsub("__LABEL__", label))
	local s = SSS:FindFirstChild("HFB_PerfM75Srv")
	if s then s:Destroy() end
	s = Instance.new("Script")
	s.Name = "HFB_PerfM75Srv"
	s.Source = fetch("PerfM75Srv.lua")
	s.Parent = SSS
	pcall(function() game:GetService("DataStoreService"):GetDataStore("HFB_Perf_Studio"):RemoveAsync("m75srv") end)
	print("PerfM75: PASS installed probe (" .. label .. ") + helper")
elseif mode == "read" then
	local ok, v = pcall(function() return game:GetService("DataStoreService"):GetDataStore("HFB_Perf_Studio"):GetAsync("m75srv") end)
	if ok and type(v) == "table" then
		for _, l in ipairs(v) do print(l) end
		p("PerfM75: PASS read", #v, "lines")
	else
		p("PerfM75: FAIL read", ok, v)
	end
elseif mode == "remove" then
	local s = SSS:FindFirstChild("HFB_PerfM75Srv")
	if s then s:Destroy() end
	pcall(function() game:GetService("DataStoreService"):GetDataStore("HFB_Perf_Studio"):RemoveAsync("m75srv") end)
	print("PerfM75: PASS removed helper (now Perf136 remove + sync)")
end
