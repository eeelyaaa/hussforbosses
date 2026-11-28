if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-41 (performance-optimizer, 2026-11-28): the performance measurement. Edit mode, holding the studio lock, after a
-- sync of src/. Mode in the Workspace attribute HFB_PerfMode (the script clears it):
--   static   counts of the place in edit mode (parts by root, meshes, shadows, streaming settings, unique meshes)
--   install  patches a timing wrapper round every RunService.Heartbeat/RenderStepped:Connect and BindToRenderStep in the
--            synced client and server scripts (in the place only; a sync of src/ restores them, DevSync compares Source),
--            installs the client probe (ReplicatedFirst.HFB_PerfProbe from checks/Perf136.client.lua) and the server
--            listener (ServerScriptService.HFB_PerfSrv from checks/Perf136Srv.lua). Then start play (start_stop_play),
--            wait about 7 min (run_code task.wait polls), read, stop play.
--   read     prints the lines the play session stored (Studio DataStore HFB_Perf_Studio, key m341)
--   remove   deletes the probe, the listener and the key. THEN SYNC src/ to restore the patched scripts.
local HttpService = game:GetService("HttpService")
local SSS = game:GetService("ServerScriptService")
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local RF = game:GetService("ReplicatedFirst")
local mode = workspace:GetAttribute("HFB_PerfMode") or "static"
workspace:SetAttribute("HFB_PerfMode", nil)
local function p(...) local t = table.pack(...) for i = 1, t.n do t[i] = tostring(t[i]) end print(table.concat(t, " ")) end

local function fetch(name)
	local text = HttpService:GetAsync("http://127.0.0.1:34874/studio/checks/" .. name, true)
	local nl = text:find("\n", 1, true)
	return text:sub(nl + 1)
end

local PRE = 'if not _G.HFB_PERF then local P={acc={},n={},mx={}} local function rec(l,t0) local d=os.clock()-t0 P.acc[l]=(P.acc[l] or 0)+d P.n[l]=(P.n[l] or 0)+1 if d>(P.mx[l] or 0) then P.mx[l]=d end end function P.w(l,s,f) return s:Connect(function(...) local t0=os.clock() f(...) rec(l,t0) end) end function P.b(l,rs,nm,pr,f) return rs:BindToRenderStep(nm,pr,function(...) local t0=os.clock() f(...) rec(l,t0) end) end function P.reset() P.acc={} P.n={} P.mx={} end _G.HFB_PERF=P end '

local function replacePlain(s, find, repl)
	local out, i, n = {}, 1, 0
	while true do
		local a, b = s:find(find, i, true)
		if not a then break end
		table.insert(out, s:sub(i, a - 1))
		table.insert(out, repl)
		i = b + 1
		n += 1
	end
	table.insert(out, s:sub(i))
	return table.concat(out), n
end

local function patch(root)
	local total, files = 0, {}
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("LuaSourceContainer") and d:GetAttribute("DevSync") then
			local src = d.Source
			local label = d.Name:gsub("%.%w+$", "")
			local n1, n2, n3
			src, n1 = replacePlain(src, "RunService.Heartbeat:Connect(", ('_G.HFB_PERF.w("%s:HB", RunService.Heartbeat, '):format(label))
			src, n2 = replacePlain(src, "RunService.RenderStepped:Connect(", ('_G.HFB_PERF.w("%s:RS", RunService.RenderStepped, '):format(label))
			src, n3 = replacePlain(src, "RunService:BindToRenderStep(", ('_G.HFB_PERF.b("%s:BRS", RunService, '):format(label))
			local n = n1 + n2 + n3
			if n > 0 then
				if src:sub(1, 3) == "--!" then
					local nl = src:find("\n", 1, true)
					src = src:sub(1, nl) .. PRE .. src:sub(nl + 1)
				else
					src = PRE .. src
				end
				d.Source = src
				total += n
				table.insert(files, label .. "=" .. n)
			end
		end
	end
	return total, files
end

if mode == "static" then
	local function count(root)
		local parts, mesh, shadows, collide, query, anchored, trans = 0, 0, 0, 0, 0, 0, 0
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("BasePart") then
				parts += 1
				if d:IsA("MeshPart") then mesh += 1 end
				if d.CastShadow then shadows += 1 end
				if d.CanCollide then collide += 1 end
				if d.CanQuery then query += 1 end
				if d.Anchored then anchored += 1 end
				if d.Transparency > 0 then trans += 1 end
			end
		end
		return ("parts=%d mesh=%d castShadow=%d canCollide=%d canQuery=%d anchored=%d transparent=%d"):format(parts, mesh, shadows, collide, query, anchored, trans)
	end
	p("Perf136 static: Workspace", count(workspace))
	for _, c in ipairs(workspace:GetChildren()) do
		local n = 0
		for _, d in ipairs(c:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
		if n > 0 then p("  ", c.Name, c.ClassName, count(c)) end
	end
	local minV, maxV = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") and d.Size.Magnitude < 2000 then
			minV = minV:Min(d.Position) maxV = maxV:Max(d.Position)
		end
	end
	p("Perf136 static: world extent min", minV, "max", maxV, "size", maxV - minV)
	p("Perf136 static: streaming", workspace.StreamingEnabled, workspace.StreamingTargetRadius, workspace.StreamingMinRadius, workspace.StreamingIntegrityMode.Name)
	local zoneModes = {}
	for _, z in ipairs(workspace.Zones:GetChildren()) do
		local m = {}
		for _, c in ipairs(z:GetChildren()) do
			local k = c.ClassName .. (c:IsA("Model") and (":" .. c.ModelStreamingMode.Name) or "")
			m[k] = (m[k] or 0) + 1
		end
		local bits = {}
		for k, v in pairs(m) do table.insert(bits, k .. "=" .. v) end
		table.insert(zoneModes, z.Name .. "{" .. table.concat(bits, ",") .. "}")
	end
	p("Perf136 static: zone children", table.concat(zoneModes, " "))
	local tpl = 0
	for _, d in ipairs(game.ReplicatedStorage:GetDescendants()) do if d:IsA("BasePart") then tpl += 1 end end
	p("Perf136 static: ReplicatedStorage parts (templates)", tpl, "descendants", #game.ReplicatedStorage:GetDescendants())
	print("Perf136: PASS static")
elseif mode == "install" then
	for _, x in ipairs({ RF, SSS }) do local c = x:FindFirstChild("HFB_PerfProbe") or x:FindFirstChild("HFB_PerfSrv") if c then c:Destroy() end end
	local nc, fc = patch(SPS)
	local ns, fs = patch(SSS)
	p("Perf136: patched client", nc, table.concat(fc, ","))
	p("Perf136: patched server", ns, table.concat(fs, ","))
	local ls = Instance.new("LocalScript") ls.Name = "HFB_PerfProbe" ls.Source = fetch("Perf136.client.lua") ls.Parent = RF
	local srv = Instance.new("Script") srv.Name = "HFB_PerfSrv" srv.Source = fetch("Perf136Srv.lua") srv.Parent = SSS
	pcall(function() game:GetService("DataStoreService"):GetDataStore("HFB_Perf_Studio"):RemoveAsync("m341") end)
	print("Perf136: PASS installed (start play now; sync src/ after remove)")
elseif mode == "read" then
	local ok, v = pcall(function() return game:GetService("DataStoreService"):GetDataStore("HFB_Perf_Studio"):GetAsync("m341") end)
	if ok and type(v) == "table" then
		for _, l in ipairs(v) do print(l) end
		p("Perf136: PASS read", #v, "lines")
	else
		p("Perf136: FAIL read", ok, v)
	end
elseif mode == "remove" then
	for _, x in ipairs({ RF, SSS }) do local c = x:FindFirstChild("HFB_PerfProbe") or x:FindFirstChild("HFB_PerfSrv") if c then c:Destroy() end end
	pcall(function() game:GetService("DataStoreService"):GetDataStore("HFB_Perf_Studio"):RemoveAsync("m341") end)
	for _, a in ipairs({ "HFB_FxQuality", "HFB_ForceRoam" }) do workspace:SetAttribute(a, nil) end
	print("Perf136: PASS removed (now sync src/ to restore the patched scripts)")
end
