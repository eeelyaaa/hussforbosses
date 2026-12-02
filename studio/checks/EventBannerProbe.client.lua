if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M4 integration (scripter-integ2, 2026-11-28): the event banner against the REAL Events server. A CLIENT probe, installed by the
-- check driver as StarterPlayer.StarterPlayerScripts.HFB_EBProbe (guard line stripped) and removed after; Studio only, never ships.
-- Every 0.2 s, when anything changed, it sends Profile.TestReport "ebp" (< 1 KB): what Ui/EventBanner shows (stage kind/key/phase, the
-- small banner's visibility, text and timer, queue, card), and the gamepad link (the first slot row's NextSelectionUp is the banner
-- button, and its NextSelectionDown is the first slot). Workspace attribute EBProbe (a plain Studio-script switch, cleared by the driver):
--   "late"  destroys the banner and builds it fresh (what a new client has), so the next Events.State is a late joiner's.
--   "card"  opens the banner's card, reports, closes it.
--   "perf"  a 6 s performance window on this client (see the handler), reported as "ebperf".
--   "screens"  opens and closes every screen once (shop, spin, pets, upgrades, rebirth, settings, bag panel, the banner card), counts
--           client errors in that window, and reports "ebscr" { opened, closed, errs, bad }.
-- Each "ebp" line also carries the Titan look on this client: vt = models with Variant "titan" and no RoamerId (carried or placed),
-- vr = roaming ones, ti = BossFx-tracked Titans.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local Net = require(RS:WaitForChild("Shared"):WaitForChild("Net"))
local Ui = script.Parent:WaitForChild("Ui")
local EventBanner = require(Ui:WaitForChild("EventBanner"))
local Hud = require(Ui:WaitForChild("Hud"))
local lp = Players.LocalPlayer
local LogService = game:GetService("LogService")
local Controllers = script.Parent:WaitForChild("Controllers")
local okFx, BossFx = pcall(require, Controllers:WaitForChild("BossFx"))

local function titans()
	local vt, vr = 0, 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Model") and d:GetAttribute("Variant") == "titan" then
			if d:GetAttribute("RoamerId") then vr += 1 else vt += 1 end
		end
	end
	local ti = 0
	if okFx and type(BossFx) == "table" and type(BossFx.stats) == "function" then
		local ok, st = pcall(BossFx.stats)
		if ok and type(st) == "table" then ti = st.titans or 0 end
	end
	return vt, vr, ti
end

local function padInfo(face)
	if not face then return "nobanner" end
	local root = Hud.root and Hud.root()
	local up, down = 0, face.NextSelectionDown ~= nil
	local slots = 0
	if root then
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("GuiObject") and d.NextSelectionUp == face then up += 1 end
		end
	end
	for _, d in ipairs(root and root:GetDescendants() or {}) do
		if d:IsA("GuiObject") and d.Name == "Face" and d.Parent and d.Parent.Name == "Button" then slots += 1 end
	end
	return ("up%d down%s sel%s"):format(up, tostring(down), tostring(face.Selectable))
end

local last = ""
local n = 0
local function report()
	local ok, s = pcall(EventBanner.snapshot)
	if not ok or type(s) ~= "table" then return end
	local st = s.stage
	local b = s.banner
	local line = {
		st = st and (tostring(st.kind) .. ":" .. tostring(st.key) .. ":" .. tostring(st.phase)) or "",
		bv = b and b.visible or false,
		bt = b and b.text or "",
		tm = b and b.timer or "",
		q = s.queue,
		cd = s.cardOpen and true or false,
		pad = padInfo(b and b.visible and b.face or nil),
		act = s.active and #s.active or 0,
	}
	line.vt, line.vr, line.ti = titans()
	-- M7 W2 merge (E11): with CALENDAR on, Ui/EventChip owns the slot and draws the Titan / Rush timer instead of the small banner
	-- (EventBanner chipOwns). co = the chip owns the slot, cv = it shows, ck = its kind, cr = running, ct = its timer text.
	local okC, EC = pcall(require, Ui:FindFirstChild("EventChip"))
	if okC and type(EC) == "table" and type(EC.snapshot) == "function" then
		local okS, cs = pcall(EC.snapshot)
		if okS and type(cs) == "table" then
			line.co = type(EC.owns) == "function" and EC.owns() == true or false
			line.cv = cs.visible == true
			line.ck = cs.view and cs.view.kind or ""
			line.cr = cs.view and cs.view.running == true or false
			line.ct = cs.view and cs.view.timeText or ""
		end
	end
	local js = HttpService:JSONEncode(line)
	local key = js:gsub('"tm":"[^"]*"', ""):gsub('"ct":"[^"]*"', "")
	if key ~= last then
		last = key
		n += 1
		Net.get("Profile", "TestReport"):FireServer({ name = "ebp", json = js:sub(1, 900) })
	end
end

workspace:GetAttributeChangedSignal("EBProbe"):Connect(function()
	local v = workspace:GetAttribute("EBProbe")
	if v == "late" then
		pcall(EventBanner.destroy)
		pcall(EventBanner.build)
		last = ""
	elseif v == "screens" then
		local errs, bad, opened, closed = 0, {}, 0, 0
		local c = LogService.MessageOut:Connect(function(m, k) if k == Enum.MessageType.MessageError then errs += 1; table.insert(bad, m:sub(1, 80)) end end)
		local list = {
			{ "shop", Controllers:WaitForChild("Shop") }, { "spin", Ui:WaitForChild("Spin") }, { "pets", Ui:WaitForChild("Pets") },
			{ "upgrades", Ui:WaitForChild("Upgrades") }, { "rebirth", Ui:WaitForChild("Rebirth") }, { "settings", Ui:WaitForChild("Settings") },
			{ "bag", Ui:WaitForChild("BagPanel") },
		}
		for _, e in ipairs(list) do
			local ok, M = pcall(require, e[2])
			if not ok then table.insert(bad, e[1] .. " require") else
				local okO = pcall(M.open)
				task.wait(0.4)
				local isOpen = type(M.isOpen) == "function" and M.isOpen()
				if okO and isOpen then opened += 1 else table.insert(bad, e[1] .. " open " .. tostring(okO) .. "/" .. tostring(isOpen)) end
				pcall(M.close)
				task.wait(0.3)
				if not (type(M.isOpen) == "function" and M.isOpen()) then closed += 1 else table.insert(bad, e[1] .. " still open") end
			end
		end
		pcall(EventBanner.openCard); task.wait(0.3); local cOpen = EventBanner.snapshot().cardOpen; pcall(EventBanner.closeCard); task.wait(0.3)
		if cOpen and not EventBanner.snapshot().cardOpen then opened += 1; closed += 1 else table.insert(bad, "banner card " .. tostring(cOpen)) end
		c:Disconnect()
		Net.get("Profile", "TestReport"):FireServer({ name = "ebscr", json = HttpService:JSONEncode({ opened = opened, closed = closed, errs = errs, bad = table.concat(bad, "; "):sub(1, 600) }) })
	elseif v == "perf" then
		-- 6 s on this client: frames, mean dt, controller ms per frame (_G.HFB_PERF, when checks/Perf136.lua's wrappers are patched in),
		-- scene / shadow draw calls and triangles (Stats), BossFx's auras and Titans, the banner
		local St = game:GetService("Stats")
		local P = _G.HFB_PERF
		if P and P.reset then P.reset() end
		local frames, sum = 0, 0
		local hc = RunService.Heartbeat:Connect(function(dt) frames += 1; sum += dt end)
		local tri, sh, sc = 0, 0, 0
		for _ = 1, 12 do
			task.wait(0.5)
			tri = math.max(tri, St.SceneTriangleCount); sh = math.max(sh, St.ShadowsDrawcallCount); sc = math.max(sc, St.SceneDrawcallCount)
		end
		hc:Disconnect()
		local ms = 0
		if P and P.acc then for _, t in pairs(P.acc) do ms += t end end
		local fx = okFx and BossFx.stats and BossFx.stats() or {}
		local b = EventBanner.snapshot().banner
		Net.get("Profile", "TestReport"):FireServer({ name = "ebperf", json = HttpService:JSONEncode({
			frames = frames, dtMs = sum / math.max(frames, 1) * 1000, ctrlMs = ms * 1000 / math.max(frames, 1), wrapped = P ~= nil,
			tri = tri, shadows = sh, scene = sc, titans = fx.titans, titansFull = fx.titansFull, full = fx.full, particles = fx.particles,
			emitters = fx.emitters, level = fx.level, banner = b and b.visible or false,
		}) })
	elseif v == "card" then
		pcall(EventBanner.openCard)
		task.wait(0.3)
		last = ""
		report()
		pcall(EventBanner.closeCard)
	end
end)

while true do
	task.wait(0.2)
	report()
end
