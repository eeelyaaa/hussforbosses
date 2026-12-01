if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Client probe for the boss outline (source of LocalScript HFB_OutlineProbe; the installer strips this first line). Lines go to the server
-- (RemoteEvent OutlineProbe) and print as "BOSSOUTLINE ...". Rows: 1 outlines exist on drawn bosses, never over the budget, none in
-- PlayerGui (portraits)  2 the budget caps 30 candidates at exactly OUTLINE_BUDGET  3 the fought boss keeps one while 30 nearer bosses
-- crowd the budget  4 the carried boss (HFB_GrantBoss) always has one  5 a hidden boss loses it, shown gets it back  6 the hook off = zero
-- outlines, on again = back  7 frame cost, 0 vs budgeted outlines (hub and zone 1)  8 the world label: icon + number fit for 2..7 digits.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ev = RS:WaitForChild("OutlineProbe", 20)
local lp = Players.LocalPlayer
local fails = 0
local function say(line) print("BOSSOUTLINE " .. line) if ev then ev:FireServer(line) end end
local function check(label, ok, extra)
	if not ok then fails += 1 end
	say((ok and "PASS " or "FAIL ") .. label .. (extra ~= nil and (" (" .. tostring(extra) .. ")") or ""))
end
local function info(l) say("INFO " .. l) end

local function highlights()
	local n = 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Highlight") and d.Name == "HFB_BossOutline" then n += 1 end
	end
	return n
end

local function main()
	local C = script.Parent:WaitForChild("Controllers")
	local V = require(C:WaitForChild("BossVisuals"))
	local Clock = require(C:WaitForChild("Clock"))
	local Roam = require(RS.Shared.Roam)
	local Config = require(RS.Shared.Config)
	local Skin = require(RS.Shared.Skin)
	local PERF = Config.Perf
	local BUDGET = PERF.OUTLINE_BUDGET
	local ch = lp.Character or lp.CharacterAdded:Wait()
	local root = ch:WaitForChild("HumanoidRootPart", 15)
	task.wait(2)
	local home = root.CFrame
	local part = workspace:GetAttribute("HFB_OutlineSet") or "all" -- "a": rows 0..6b; "b": frame cost, carried boss, label (each under the MCP's 60 s)
	local function settle(s) task.wait(s or 0.6) end

	-- 0: the switch and the hook
	check("Config.Perf.BOSS_OUTLINE is on by default", PERF.BOSS_OUTLINE == true)
	check("the budget is under the old 31 and the 255 limit", BUDGET >= 1 and BUDGET <= 30, BUDGET)

	-- go to zone 1's anchor so roamers are drawn
	local function standNear(id)
		local s = V.roamState(id)
		if s then local p = Roam.at(s.leg, Clock.now()) root.CFrame = CFrame.new(p.X, p.Y + 4, p.Z + 14) end
	end
	local t0 = os.clock()
	while #V.roamIds() < 3 and os.clock() - t0 < 20 do task.wait(0.25) end
	standNear("z1_anchor")
	task.wait(2.5)
	V._outlineTick()
	local st = V.outlineState()
	local drawn = V.roamStats().drawn
	local nh = highlights()
	-- 1
	check("outlines exist on drawn bosses (zone 1)", st.count >= 1 and st.count == nh, ("held %d highlights %d drawn %d candidates %d"):format(st.count, nh, drawn, st.candidates))
	check("never more than the budget", st.count <= BUDGET, st.count)
	local inGui = 0
	for _, d in ipairs(lp.PlayerGui:GetDescendants()) do if d:IsA("Highlight") then inGui += 1 end end
	check("no Highlight under PlayerGui (portraits live in ViewportFrames)", inGui == 0, inGui)
	local pf = Config.Perf
	local o = nil
	for _, m in ipairs(st.held) do o = m:FindFirstChild("HFB_BossOutline") break end
	check("the outline is black, fill clear, outline opaque, occluded by walls", o ~= nil and o.OutlineColor == Skin.Effects.bossOutline.color and o.FillTransparency == 1 and o.OutlineTransparency == 0 and o.DepthMode == Enum.HighlightDepthMode.Occluded and o.Adornee == o.Parent)

	local clones = {}
	local fx = V.fx()
	local base = root.Position
	local cid = nil
	for _, id in ipairs(V.roamIds()) do local s = V.roamState(id) if s and s.drawn then cid = s.creatureId break end end
	cid = cid or "z1_t1"
	local function mkClones()
		for i = 1, 30 do
			local m = V.make(cid, 6)
			if m then
				local a = i / 30 * math.pi * 2
				m:PivotTo(CFrame.new(base + Vector3.new(math.cos(a) * 12, 4, math.sin(a) * 12)))
				for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.Anchored = true end end
				V.outline(m, true)
				table.insert(clones, m)
			end
		end
	end
	if part == "b" then mkClones() end
	if part ~= "b" then
	-- 2: 30 clones around the camera
	mkClones()
	local _unused = {}
	settle(0.1)
	V._outlineTick()
	st = V.outlineState()
	check("30 candidates + the roamers: exactly the budget is outlined", #clones == 30 and st.count == BUDGET and highlights() == BUDGET, ("clones %d held %d highlights %d"):format(#clones, st.count, highlights()))

	-- 3: the fought boss keeps its outline though 30 clones are nearer
	local fid, far
	for _, id in ipairs(V.roamIds()) do
		local s = V.roamState(id)
		if s and s.drawn and not s.dying and s.creatureId then fid = id break end
	end
	if fid then
		V._onFightState({ state = "started", padId = fid })
		-- push it out of the budget by distance first: it is the farthest drawn one or not; the rule is "forced"
		V._outlineTick()
		local boss = V.roamBoss(fid)
		local st2 = V.outlineState()
		check("the fought boss holds an outline while 30 nearer bosses crowd the budget", boss ~= nil and boss:FindFirstChild("HFB_BossOutline") ~= nil and st2.count <= BUDGET, st2.count)
		V._onFightState({ state = "loss", padId = fid })
	else
		check("a drawn roamer to fight", false, "none drawn")
	end

	-- 5: hide / show
	local victim = clones[1]
	V._outlineTick()
	local had = victim:FindFirstChild("HFB_BossOutline") ~= nil
	V.hide(victim)
	V._outlineTick()
	local lost = victim:FindFirstChild("HFB_BossOutline") == nil
	V.show(victim)
	V._outlineTick()
	check("a hidden boss loses its outline (a slot goes to another), shown it may get one again; budget holds", lost and V.outlineState().count <= BUDGET, ("had %s lost %s count %d"):format(tostring(had), tostring(lost), V.outlineState().count))

	-- 6: the hook
	workspace:SetAttribute("HFB_BossOutline", false)
	V._outlineTick()
	check("hook false = zero outlines", V.outlineState().count == 0 and highlights() == 0, highlights())
	workspace:SetAttribute("HFB_BossOutline", true)
	V._outlineTick()
	check("hook true = outlines are back (budget)", V.outlineState().count == BUDGET and highlights() == BUDGET, highlights())

	-- 6b: pets (the manager, 2026-12-01: outlines on bosses and pets only)
	do
		local Ids = require(RS.Shared.Ids)
		local list = {}
		for i = 1, math.min(3, #Ids.PETS) do table.insert(list, Ids.PETS[i]) end
		workspace:SetAttribute("HFB_PetForce", table.concat(list, ","))
		local pets
		local tp = os.clock()
		repeat
			task.wait(0.5)
			pets = {}
			local pf = workspace:FindFirstChild("HFB_ClientPets")
			for _, m in ipairs(pf and pf:GetChildren() or {}) do if m:IsA("Model") and m:GetAttribute("PetKey") then table.insert(pets, m) end end
		until #pets >= #list or os.clock() - tp > 10
		task.wait(0.8)
		V._outlineTick()
		local with = 0
		for _, m in ipairs(pets) do if m:FindFirstChild("HFB_BossOutline") then with += 1 end end
		check("the local player's pets have the outline among 30 nearer-or-equal bosses (own pets rank after fought/carried)", #pets >= 1 and with == #pets and V.outlineState().count <= BUDGET, ("pets %d outlined %d count %d"):format(#pets, with, V.outlineState().count))
		-- nothing outside bosses and pets carries one
		local stray, total = 0, 0
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("Highlight") and d.Name == "HFB_BossOutline" then
				total += 1
				local p = d.Parent
				if not (p and (p:GetAttribute("CreatureId") ~= nil or p:GetAttribute("PetKey") ~= nil)) then stray += 1 end
			end
		end
		check("every outline sits on a boss or a pet model (none on avatars, gloves, bags, crates, props)", total > 0 and stray == 0, ("total %d stray %d"):format(total, stray))
		workspace:SetAttribute("HFB_BossOutline", false)
		V._outlineTick()
		local pw = 0
		for _, m in ipairs(pets) do if m:FindFirstChild("HFB_BossOutline") then pw += 1 end end
		check("hook false: pets lose theirs too", pw == 0 and highlights() == 0, pw)
		workspace:SetAttribute("HFB_BossOutline", true)
		V._outlineTick()
		workspace:SetAttribute("HFB_PetForce", nil)
	end

	end -- part a
	if part == "b" or part == "all" then
	-- 7: frame cost. Average RenderStepped dt over 4 s each, off then on, same scene
	local Stats = game:GetService("Stats")
	local function measure(label)
		local n, sum, worst = 0, 0, 0
		local c = RunService.RenderStepped:Connect(function(dt) n += 1 sum += dt if dt > worst then worst = dt end end)
		local cpu0, gpu0, cn = 0, 0, 0
		local t1 = os.clock()
		while os.clock() - t1 < 4 do
			task.wait(0.5)
			local okc, vc = pcall(function() return Stats.RenderCPUFrameTime end)
			local okg, vg = pcall(function() return Stats.RenderGPUFrameTime end)
			cn += 1
			if okc and type(vc) == "number" then cpu0 += vc end
			if okg and type(vg) == "number" then gpu0 += vg end
		end
		c:Disconnect()
		info(("%s: frames %d, avg dt %.3f ms, worst dt %.1f ms, avg render CPU %.2f ms, avg render GPU %.2f ms, highlights %d, fps %.1f"):format(label, n, sum / math.max(n, 1) * 1000, worst * 1000, cpu0 / math.max(cn, 1), gpu0 / math.max(cn, 1), highlights(), n / 4))
		return sum / math.max(n, 1) * 1000
	end
	workspace:SetAttribute("HFB_BossOutline", false)
	V._outlineTick()
	local offZ = measure("zone 1 + 30 clones, outlines OFF")
	workspace:SetAttribute("HFB_BossOutline", true)
	task.wait(0.6)
	local onZ = measure("zone 1 + 30 clones, outlines ON (budget)")
	check("frame time with the budget on is within 3 ms of off (Studio desktop, vsync-bound)", onZ - offZ < 3, ("%.3f vs %.3f ms"):format(onZ, offZ))
	for _, m in ipairs(clones) do V.outline(m, false) m:Destroy() end
	V._outlineTick()

	-- 4: the carried boss (server grants it)
	root.CFrame = home
	task.wait(1.5)
	if ev then ev:FireServer("GRANT") end -- the server sets the state hook (a client attribute never replicates)
	local carried
	local t2 = os.clock()
	while not carried and os.clock() - t2 < 8 do
		for _, m in ipairs(fx:GetChildren()) do
			if m:IsA("Model") and m:GetAttribute("CarryUid") ~= nil then carried = m end
		end
		task.wait(0.2)
	end
	task.wait(0.5)
	V._outlineTick()
	check("the carried boss has an outline", carried ~= nil and carried:FindFirstChild("HFB_BossOutline") ~= nil)
	-- crowd it with 30 nearer clones: always wins
	local cl2 = {}
	for i = 1, 30 do
		local m = V.make("z1_t1", 6)
		if m then m:PivotTo(root.CFrame * CFrame.new(math.cos(i) * 6, 0, math.sin(i) * 6 - 8)) for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.Anchored = true end end V.outline(m, true) table.insert(cl2, m) end
	end
	V._outlineTick()
	check("the carried boss keeps it among 30 other candidates; budget holds", carried ~= nil and carried:FindFirstChild("HFB_BossOutline") ~= nil and V.outlineState().count <= BUDGET, V.outlineState().count)
	-- hub measurement with the carried boss in the hub
	workspace:SetAttribute("HFB_BossOutline", false)
	V._outlineTick()
	local offH = measure("hub + 30 clones + carried, outlines OFF")
	workspace:SetAttribute("HFB_BossOutline", true)
	task.wait(0.6)
	local onH = measure("hub + 30 clones + carried, outlines ON (budget)")
	check("hub frame time with the budget on is within 3 ms of off", onH - offH < 3, ("%.3f vs %.3f ms"):format(onH, offH))
	for _, m in ipairs(cl2) do V.outline(m, false) m:Destroy() end
	workspace:SetAttribute("HFB_BossOutline", nil)

	end -- part b
	if part ~= "a" then
	-- 7b: what one pick costs on this machine (CPU, 20 candidates and 30 clones' worth of work in the scene)
	if part == "c" then
		for i = 1, 30 do
			local m = V.make(cid, 6)
			if m then m:PivotTo(CFrame.new(base + Vector3.new(math.cos(i) * 12, 4, math.sin(i) * 12))) V.outline(m, true) table.insert(clones, m) end
		end
		V._outlineTick()
		local N = 200
		local t3 = os.clock()
		for _ = 1, N do V._outlineTick() end
		local per = (os.clock() - t3) / N * 1000
		info(("one outline pick (steady state, %d candidates, %d outlined): %.4f ms CPU, run %d a second = %.3f ms per second of play (%.2f%% of a 60 fps frame budget per pick)"):format(V.outlineState().candidates, V.outlineState().count, per, 1 / PERF.OUTLINE_TICK_S, per / PERF.OUTLINE_TICK_S, per / 16.67 * 100))
		workspace:SetAttribute("HFB_BossOutline", false)
		local t4 = os.clock()
		for _ = 1, N do V._outlineTick() end
		info(("one pick with the switch off: %.4f ms CPU"):format((os.clock() - t4) / N * 1000))
		workspace:SetAttribute("HFB_BossOutline", nil)
		for _, m in ipairs(clones) do V.outline(m, false) m:Destroy() end
	end
	-- 8: the world label
	root.CFrame = home
	standNear("z1_anchor")
	task.wait(2.5)
	local rec, gui
	for _, id in ipairs(V.roamIds()) do
		local s = V.roamState(id)
		if s and s.drawn and s.boss then
			for _, root2 in ipairs({ workspace, lp.PlayerGui }) do
				for _, g in ipairs(root2:GetDescendants()) do
					if g:IsA("BillboardGui") and g.Name == "RoamTag" and g.Adornee and g.Adornee:IsDescendantOf(s.boss) then gui = g break end
				end
				if gui then break end
			end
			if gui then break end
		end
	end
	check("a roamer's tag exists", gui ~= nil)
	if gui then
		local icon, pw = gui:FindFirstChild("PowerIcon"), gui:FindFirstChild("Power")
		check("the tag has the Power fist icon next to the number", icon ~= nil and icon:IsA("ImageLabel") and icon.Image == Skin.assetUrl(Skin.Icons.power) and pw ~= nil, icon and icon.Image)
		-- fake rec for the layout
		local fake = { power = pw, powerIcon = icon }
		for _, txt in ipairs({ "25", "250", "2,500", "25,000", "100,000", "1,500,000", "9,999,999" }) do
			pw.Text = txt
			V._layoutPower(fake)
			local ix, iw = icon.Position.X.Scale, icon.Size.X.Scale
			local px, pwid = pw.Position.X.Scale, pw.Size.X.Scale
			local ok = ix >= 0 and ix + iw <= px + 1e-6 and px + pwid <= 1 and pwid > 0
			-- same height as the digits: the icon's height share equals 0.85 of the row's stud height
			local aspect = icon.Size.X.Scale / icon.Size.Y.Scale -- a square in studs = tag height / tag width (4.4 / 10)
			check(("label fits for %s (icon %.2f..%.2f, number %.2f..%.2f, icon aspect %.3f)"):format(txt, ix, ix + iw, px, px + pwid, aspect), ok)
			check(("icon is square in studs for %s"):format(txt), math.abs(aspect - 0.44) < 1e-3)
		end
	end
	end
	root.CFrame = home
end

local ok, err = pcall(main)
if not ok then check("probe ran to the end", false, err) end
say(("DONE fails=%d"):format(fails))
print(("BOSSOUTLINE-DONE fails=%d"):format(fails))
