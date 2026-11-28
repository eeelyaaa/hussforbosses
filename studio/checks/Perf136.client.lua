if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-41 (performance-optimizer, 2026-11-28): the client half of the performance measurement. Installed by
-- studio/checks/Perf136.lua into ReplicatedFirst as HFB_PerfProbe (guard line stripped), removed by the same script.
-- It runs one timeline (about 7 minutes) and sends each window's numbers to the server listener (RemoteEvent
-- ReplicatedStorage.PerfProbe), which keeps them in a Studio DataStore key read back from edit mode.
--   hub_idle        standing at spawn
--   plots_phone / plots_desk   136 boss clones on the 8 plots' 17 spots, 8 carried clones, 8 owners x 3 followers
--                   (Pets.seam fake owners) at the phone budget (FxQuality 1, pets phone) then the desktop budget
--   zone_phone / zone_desk     standing in zone 1 with four roamers forced to tier 5 and 6 (auras) by the server
--   ui              every ScreenGui counted; then every ScreenGui enabled for 3 s (worst case 2D draw calls)
--   roam_<n>        walking the strip hub -> zone 6 -> hub for 300 s, a sample every 30 s (memory and instance growth)
-- Nothing here changes saved state. Per-frame cost of every controller comes from the timing wrappers that Perf136.lua
-- patches into the synced copies (a re-sync restores them): _G.HFB_PERF.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")

if not _G.HFB_PERF then
	local P = { acc = {}, n = {}, mx = {} }
	local function rec(label, t0)
		local d = os.clock() - t0
		P.acc[label] = (P.acc[label] or 0) + d
		P.n[label] = (P.n[label] or 0) + 1
		if d > (P.mx[label] or 0) then P.mx[label] = d end
	end
	function P.w(label, sig, fn) return sig:Connect(function(...) local t0 = os.clock() fn(...) rec(label, t0) end) end
	function P.b(label, rs, name, prio, fn) return rs:BindToRenderStep(name, prio, function(...) local t0 = os.clock() fn(...) rec(label, t0) end) end
	function P.reset() P.acc = {} P.n = {} P.mx = {} end
	_G.HFB_PERF = P
end
local PERF = _G.HFB_PERF

local ev = RS:WaitForChild("PerfProbe", 60)
local function send(line) if ev then ev:FireServer(line) end end

local lp = Players.LocalPlayer
local function root()
	local ch = lp.Character or lp.CharacterAdded:Wait()
	return ch:WaitForChild("HumanoidRootPart", 20), ch:FindFirstChildOfClass("Humanoid")
end

-- frame counter
local frames, sumDt, maxDt = 0, 0, 0
RunService.RenderStepped:Connect(function(dt) frames += 1 sumDt += dt if dt > maxDt then maxDt = dt end end)

local STATS = { "SceneDrawcallCount", "SceneTriangleCount", "ShadowsDrawcallCount", "UI2DDrawcallCount", "UI3DDrawcallCount",
	"RenderCPUFrameTime", "RenderGPUFrameTime", "FrameTime", "HeartbeatTimeMs", "PhysicsStepTimeMs", "InstanceCount",
	"PrimitivesCount", "MovingPrimitivesCount", "DataReceiveKbps", "DataSendKbps", "PhysicsReceiveKbps", "ContactsCount" }

local function memLine()
	local parts = { ("total=%.1f"):format(Stats:GetTotalMemoryUsageMb()) }
	for _, tag in ipairs(Enum.DeveloperMemoryTag:GetEnumItems()) do
		local ok, v = pcall(function() return Stats:GetMemoryUsageMbForTag(tag) end)
		if ok and v and v >= 0.5 then table.insert(parts, ("%s=%.1f"):format(tag.Name, v)) end
	end
	return table.concat(parts, ";")
end

local function counts()
	local nParts, nMesh, nInst, nFx, nGui, nImg, nPe = 0, 0, 0, 0, 0, 0, 0
	for _, d in ipairs(workspace:GetDescendants()) do
		nInst += 1
		if d:IsA("BasePart") then nParts += 1 if d:IsA("MeshPart") then nMesh += 1 end
		elseif d:IsA("ParticleEmitter") then if d.Enabled then nPe += 1 end end
	end
	local fx = workspace:FindFirstChild("HFB_ClientFx")
	if fx then nFx = #fx:GetDescendants() end
	local pg = lp:FindFirstChild("PlayerGui")
	if pg then for _, d in ipairs(pg:GetDescendants()) do nGui += 1 if d:IsA("ImageLabel") or d:IsA("ImageButton") then nImg += 1 end end end
	return ("wsInst=%d;wsParts=%d;wsMesh=%d;liveEmitters=%d;clientFx=%d;guiInst=%d;guiImg=%d"):format(nInst, nParts, nMesh, nPe, nFx, nGui, nImg)
end

local function statLine()
	local out = {}
	for _, k in ipairs(STATS) do
		local ok, v = pcall(function() return (Stats :: any)[k] end)
		if ok and type(v) == "number" then table.insert(out, ("%s=%.2f"):format(k, v)) end
	end
	return table.concat(out, ";")
end

local function perfLine(nFrames)
	local list = {}
	local total = 0
	for label, s in pairs(PERF.acc) do
		total += s
		table.insert(list, { label, s })
	end
	table.sort(list, function(a, b) return a[2] > b[2] end)
	local out = { ("ctrlTotalMsPerFrame=%.3f"):format(total * 1000 / math.max(nFrames, 1)) }
	for i, e in ipairs(list) do
		if i > 14 then break end
		table.insert(out, ("%s=%.3f/max%.2f"):format(e[1], e[2] * 1000 / math.max(nFrames, 1), (PERF.mx[e[1]] or 0) * 1000))
	end
	return table.concat(out, ";")
end

local Controllers = lp:WaitForChild("PlayerScripts"):WaitForChild("Controllers", 30)
local function ctl(name)
	local m = Controllers and Controllers:FindFirstChild(name)
	if not m then return nil end
	local ok, r = pcall(require, m)
	return ok and r or nil
end

local function window(name, secs, extra)
	PERF.reset()
	frames, sumDt, maxDt = 0, 0, 0
	task.wait(secs)
	local nF = frames
	local meanDt = sumDt / math.max(nF, 1)
	local bv = ctl("BossVisuals")
	local rs = ""
	if bv and bv.roamStats then
		local ok, s = pcall(bv.roamStats)
		if ok and type(s) == "table" then
			local bits = {}
			for k, v in pairs(s) do if type(v) == "number" or type(v) == "string" or type(v) == "boolean" then table.insert(bits, k .. "=" .. tostring(v)) end end
			table.sort(bits)
			rs = table.concat(bits, ",")
		end
	end
	send(("WIN %s frames=%d meanDtMs=%.2f maxDtMs=%.1f | %s | %s | %s | %s | roam{%s} | fx{%s} | moves{%s}%s"):format(
		name, nF, meanDt * 1000, maxDt * 1000, perfLine(nF), statLine(), memLine(), counts(), rs,
		tostring(workspace:GetAttribute("HFB_FxReport")), tostring(workspace:GetAttribute("HFB_MovesReport")), extra and (" | " .. extra) or ""))
end

local function tp(pos, look)
	local r = root()
	if r then r.CFrame = CFrame.lookAt(pos + Vector3.new(0, 4, 0), Vector3.new(look.X, pos.Y + 4, look.Z)) end
	if workspace.CurrentCamera then
		-- keep the default camera; just let it settle behind the avatar
	end
end

task.wait(10)
send("START " .. HttpService:GenerateGUID(false))
local r0 = root()
local spawnPos = r0 and r0.Position or Vector3.zero
window("hub_idle", 15)

-- ---------------------------------------------------------------- plots: 136 placed, 8 carried, 24 followers
local bv = ctl("BossVisuals")
local pets = ctl("Pets")
local clones = {}
local CREATURES = { "z1_t1", "z2_t2", "z3_t3", "z4_t4", "z5_t5", "z6_t6" }
local plots = workspace:FindFirstChild("Plots")
local centre = Vector3.zero
local nPlots = 0
if plots then
	for _, p in ipairs(plots:GetChildren()) do
		if p:IsA("Model") then centre += p:GetPivot().Position nPlots += 1 end
	end
	centre /= math.max(nPlots, 1)
end
local made, failed = 0, 0
-- M3-50: the placed clones go through the real budget (Controllers/PlacedLod, Config.Perf.PLACED) unless HFB_PerfLod = "off" (the
-- "before" run). The first plot counts as the player's own (always full detail); HFB_PerfOnly = "plots" ends the timeline after plots.
local lod = if workspace:GetAttribute("HFB_PerfLod") == "off" then nil else ctl("PlacedLod")
if bv and bv.make and plots then
	local k, pi = 0, 0
	for _, p in ipairs(plots:GetChildren()) do
		pi += 1
		for s = 1, 17 do
			local spot = p:FindFirstChild("Spot_" .. s, true)
			if spot and spot:IsA("BasePart") then
				k += 1
				local ok, m = pcall(bv.make, CREATURES[(k - 1) % 6 + 1])
				if ok and m then
					m:PivotTo(spot.CFrame * CFrame.new(0, spot.Size.Y / 2 + m:GetExtentsSize().Y / 2, 0))
					-- M4 integration: one placed Titan on the own plot (tint + the modest placed aura), as Controllers/Base draws it
					if k == 1 then
						m:SetAttribute("Variant", "titan")
						local fxm = ctl("BossFx")
						if fxm and fxm.add then pcall(fxm.add, m) end
					end
					table.insert(clones, m) made += 1
					if lod then local own = pi == 1 lod.add(m, function() return own end) end
				else failed += 1 end
			end
		end
	end
end
-- 8 carried: clones held above a ring of points round the hub centre at head height
local fakeRoots = {}
for i = 1, 8 do
	local a = i / 8 * math.pi * 2
	local pos = centre + Vector3.new(math.cos(a) * 30, 3, math.sin(a) * 30)
	-- M3-50: Carry.State is s2c to the OWNER only, so the game draws one carried boss (the local player's); the brief's "8 carried" was a
	-- worst case the code never reaches. HFB_PerfCarried = "8" brings the 8 back (the M3-41 run had them).
	if bv and bv.make and (i == 1 or workspace:GetAttribute("HFB_PerfCarried") == "8") then
		local ok, m = pcall(bv.make, CREATURES[(i - 1) % 6 + 1], 6)
		if ok and m then m:PivotTo(CFrame.new(pos + Vector3.new(0, 7, 0))) table.insert(clones, m) end
	end
	if i > 1 then
		local part = Instance.new("Part") part.Anchored = true part.CanCollide = false part.CanQuery = false part.Transparency = 1
		part.Size = Vector3.new(2, 2, 1) part.CFrame = CFrame.new(pos) part.Name = "HFB_PerfFakeRoot" part.Parent = workspace
		fakeRoots[i] = part
	end
end
local petNote = "pets seam missing"
if pets and pets.seam then
	local all = { "pet_power", "pet_cash", "pet_zoom", "pet_brawler", "pet_guard", "pet_focus", "pet_vault" }
	local rows = { [lp.UserId] = { shown = { "pet_power", "pet_cash", "pet_zoom" }, owned = all } }
	for i = 2, 8 do
		local uid = -1000 - i
		pets.seam.registerRoot(uid, fakeRoots[i])
		rows[uid] = { shown = { all[(i % 7) + 1], all[((i + 1) % 7) + 1], all[((i + 2) % 7) + 1] }, owned = all }
	end
	pets.seam.setRows(rows)
	petNote = "pets rows=8"
end
tp(centre + Vector3.new(0, 0, 0), centre + Vector3.new(0, 0, 40))
task.wait(4)
workspace:SetAttribute("HFB_FxQuality", 1)
if pets and pets.seam then pets.seam.setPhone(true) pets.seam.pick() end
local function lodNote()
	if not lod then return "lod=off" end
	local st = lod.stats()
	local fxm = ctl("BossFx")
	local t = fxm and fxm.stats and fxm.stats() or {}
	local okB, EB = pcall(require, lp.PlayerScripts:WaitForChild("Ui"):WaitForChild("EventBanner"))
	local bs = okB and EB.snapshot and EB.snapshot() or {}
	return ("lod n=%d full=%d body=%d block=%d titans=%s titansFull=%s banner=%s"):format(st.n, st[0], st[1], st[2], tostring(t.titans), tostring(t.titansFull), tostring(bs.banner and bs.banner.visible))
end
local function petCount()
	if not (pets and pets.seam) then return "pets=?" end
	local n = 0 for _ in pairs(pets.seam.records()) do n += 1 end
	return "petsActive=" .. n
end
task.wait(1)
task.wait(1)
window("plots_phone", 12, ("placed=%d failed=%d %s %s %s"):format(made, failed, petNote, petCount(), lodNote()))
workspace:SetAttribute("HFB_FxQuality", 3)
if pets and pets.seam then pets.seam.setPhone(false) pets.seam.pick() end
task.wait(1)
window("plots_desk", 12, petCount() .. " " .. lodNote())
-- M3-50 diagnosis (HFB_PerfOnly = "plots" only): where the shadow draw calls come from. Switch casters off group by group.
if workspace:GetAttribute("HFB_PerfOnly") == "plots" then
	local function setCast(from, to, v) for i = from, to do local m = clones[i] if m then for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.CastShadow = v end end end end end
	setCast(made + 1, #clones, false) -- the 8 carried
	task.wait(1) window("diag_carried_off", 4, "carried casters off")
	setCast(1, made, false) -- the placed
	task.wait(1) window("diag_placed_off", 4, "carried + placed casters off")
	local fx = workspace:FindFirstChild("HFB_ClientFx")
	if fx then for _, d in ipairs(fx:GetDescendants()) do if d:IsA("BasePart") then d.CastShadow = false end end end
	task.wait(1) window("diag_fx_off", 4, "everything in HFB_ClientFx off")
end
if lod then for _, m in ipairs(clones) do lod.remove(m) end end
for _, m in ipairs(clones) do m:Destroy() end
clones = {}
if pets and pets.seam then pets.seam.clear() end
for _, p in pairs(fakeRoots) do p:Destroy() end
if workspace:GetAttribute("HFB_PerfOnly") == "plots" then
	send("DONE")
	return
end

-- ---------------------------------------------------------------- zone 1 with auras
local area
for _, b in ipairs(CollectionService:GetTagged("HFB_RoamArea")) do if b:GetAttribute("Zone") == 1 then area = b end end
send("FORCE z1")
task.wait(3)
if area then tp(area.Position - Vector3.new(0, area.Size.Y / 2, 0), area.Position + area.CFrame.LookVector * 20) end
task.wait(6)
workspace:SetAttribute("HFB_FxQuality", 1)
window("zone_phone", 12, lodNote())
workspace:SetAttribute("HFB_FxQuality", 3)
window("zone_desk", 12)
workspace:SetAttribute("HFB_FxQuality", nil)

-- ---------------------------------------------------------------- UI
tp(spawnPos, spawnPos + Vector3.new(0, 0, 20))
task.wait(3)
do
	local pg = lp:WaitForChild("PlayerGui")
	local per = {}
	for _, g in ipairs(pg:GetChildren()) do
		if g:IsA("LayerCollector") then
			local n, img, vis = 0, 0, 0
			for _, d in ipairs(g:GetDescendants()) do
				n += 1
				if d:IsA("ImageLabel") or d:IsA("ImageButton") then img += 1 end
				if d:IsA("GuiObject") and d.Visible then vis += 1 end
			end
			table.insert(per, ("%s(%s)=%d/img%d/vis%d"):format(g.Name, tostring(g.Enabled), n, img, vis))
		end
	end
	send("UI " .. table.concat(per, ";"))
	window("ui_hud", 5)
	local was = {}
	for _, g in ipairs(pg:GetChildren()) do
		if g:IsA("ScreenGui") then was[g] = g.Enabled g.Enabled = true end
	end
	window("ui_all_enabled", 3)
	for g, v in pairs(was) do g.Enabled = v end
end

-- ---------------------------------------------------------------- roam the strip for 300 s
local route = { spawnPos }
local areas = {}
for _, b in ipairs(CollectionService:GetTagged("HFB_RoamArea")) do areas[b:GetAttribute("Zone")] = b end
for z = 1, 6 do if areas[z] then table.insert(route, areas[z].Position - Vector3.new(0, areas[z].Size.Y / 2 - 3, 0)) end end
for z = 5, 1, -1 do if areas[z] then table.insert(route, areas[z].Position - Vector3.new(0, areas[z].Size.Y / 2 - 3, 0)) end end
local t0 = os.clock()
local nextSample = t0 + 30
local k = 1
send("ROAMSTART mem " .. memLine() .. " | " .. counts())
PERF.reset() frames, sumDt, maxDt = 0, 0, 0
while os.clock() - t0 < 300 do
	k = k % #route + 1
	local r, hum = root()
	if hum and r then
		hum:MoveTo(route[k])
		local legStart = os.clock()
		while os.clock() - legStart < 18 and (r.Position - route[k]).Magnitude > 8 and os.clock() - t0 < 300 do
			task.wait(0.5)
			if os.clock() >= nextSample then
				nextSample += 30
				local nF = frames
				send(("ROAM t=%d frames=%d meanDtMs=%.2f | %s | %s | %s | %s"):format(os.clock() - t0, nF, sumDt / math.max(nF, 1) * 1000, perfLine(nF), statLine(), memLine(), counts()))
				PERF.reset() frames, sumDt, maxDt = 0, 0, 0
			end
			hum:MoveTo(route[k])
		end
		if (r.Position - route[k]).Magnitude > 8 then r.CFrame = CFrame.new(route[k] + Vector3.new(0, 3, 0)) end
	else
		task.wait(1)
	end
end
send("DONE")
