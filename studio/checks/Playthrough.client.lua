if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- REL-PLAY (qa-playthrough, 2026-11-30; team/verification/release-playthrough.md): the CLIENT half of the scripted first-session playthrough.
-- Source of the LocalScript StarterPlayer.StarterPlayerScripts.HFB_PtProbe that studio/checks/PlaythroughInstall.lua installs (guard line
-- stripped). Idle until the server sets Workspace.HFB_PtCmd = "<n>|<cmd>|<arg>" (Studio only; the server clears it). Each command answers with
-- Profile.TestReport "pt" { n, ... } (JSON <= 1000 chars). Reads the LIVE client (the same module instances Main.client started).
--   hud            the counters (number and label text against short()), the tutorial plate, the open modal, the viewport
--   errs           the client console history: errors and warnings
--   upg:<track>    opens the Upgrades screen and reads that row: level tag, pips filled, buy-button text, what the client believes the price is
--   screens:<WxH|desk|keep>:<tut 0|1>   opens each screen, sweeps overlaps and the tutorial overlay, closes it; one report per screen (name, ...)
--   vp:<WxH|desk>  only set the viewport override (Hud and Tutorial overlay)
--   zonecard:<zone>  shows the zone strip through the ZoneCardShow hook and reads it
--   drop           fires Carry.Drop { sure = true } (what the DROP confirm sends)
--   tiles          the HUD tiles (name, visible) and what a tile press would do for the ones that open a screen
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local LogService = game:GetService("LogService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer
local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))
local Config = require(ReplicatedStorage.Shared.Config)

local function report(data)
	local ok, json = pcall(HttpService.JSONEncode, HttpService, data)
	if ok then
		if #json > 1000 then json = json:sub(1, 1000) end
		Net.get("Profile", "TestReport"):FireServer({ name = "pt", json = json })
	end
end

local ps = lp:WaitForChild("PlayerScripts")
local U, C = ps:WaitForChild("Ui"), ps:WaitForChild("Controllers")
local function req(folder, name)
	local m = folder:FindFirstChild(name)
	if not m then return nil end
	local ok, v = pcall(require, m)
	return ok and v or nil
end

-- ---------------------------------------------------------------- geometry (copied from ReleasePlaytest: the no-overlap sweep)
local function drawn(o, stop)
	local cur = o
	while cur and cur ~= stop do
		if cur:IsA("GuiObject") and not cur.Visible then return false end
		if cur:IsA("ScreenGui") then return cur.Enabled end
		cur = cur.Parent
	end
	return true
end
local function strokeOf(o)
	for _, c in ipairs(o:GetChildren()) do
		if c:IsA("UIStroke") and c.Enabled and c.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then return c.Thickness end
	end
	return 0
end
local function rect(o, stroke)
	local t = stroke and strokeOf(o) or 0
	local p, s = o.AbsolutePosition, o.AbsoluteSize
	return { x0 = p.X - t, y0 = p.Y - t, x1 = p.X + s.X + t, y1 = p.Y + s.Y + t }
end
local function union(a, b)
	if not a then return b end
	if not b then return a end
	return { x0 = math.min(a.x0, b.x0), y0 = math.min(a.y0, b.y0), x1 = math.max(a.x1, b.x1), y1 = math.max(a.y1, b.y1) }
end
local function inter(a, b)
	return { x0 = math.max(a.x0, b.x0), y0 = math.max(a.y0, b.y0), x1 = math.min(a.x1, b.x1), y1 = math.min(a.y1, b.y1) }
end
local function cross(a, b, tol)
	tol = tol or 0.5
	return math.min(a.x1, b.x1) - math.max(a.x0, b.x0) > tol and math.min(a.y1, b.y1) - math.max(a.y0, b.y0) > tol
end
local function fmt(r) return r and ("%.0f,%.0f..%.0f,%.0f"):format(r.x0, r.y0, r.x1, r.y1) or "nil" end
local function rotated(o, stop)
	local cur = o
	while cur and cur ~= stop and not cur:IsA("ScreenGui") do
		if cur:IsA("GuiObject") and math.abs(cur.Rotation) > 0.01 then return true end
		cur = cur.Parent
	end
	return false
end
local function clipWindow(o, tree)
	local win = nil
	local cur = o.Parent
	while cur and cur ~= tree.Parent and cur:IsA("GuiObject") do
		if cur:IsA("ScrollingFrame") or cur.ClipsDescendants then
			local w = { x0 = cur.AbsolutePosition.X, y0 = cur.AbsolutePosition.Y, x1 = cur.AbsolutePosition.X + (cur:IsA("ScrollingFrame") and cur.AbsoluteWindowSize.X or cur.AbsoluteSize.X), y1 = cur.AbsolutePosition.Y + (cur:IsA("ScrollingFrame") and cur.AbsoluteWindowSize.Y or cur.AbsoluteSize.Y) }
			win = win and inter(win, w) or w
		end
		cur = cur.Parent
	end
	return win
end
local function elements(tree)
	local out = {}
	for _, d in ipairs(tree:GetDescendants()) do
		local el = nil
		if d:IsA("Frame") and d:FindFirstChild("Lip") and d:FindFirstChild("Face") and d.Face:IsA("GuiButton") then
			if drawn(d.Face, tree.Parent) and d.Face.AbsoluteSize.X > 0 then
				el = { root = d, r = union(rect(d.Face, true), rect(d.Lip, true)), name = d.Name }
			end
		elseif d:IsA("GuiButton") and d.Name == "Toggle" and strokeOf(d) > 0 then
			if drawn(d, tree.Parent) then el = { root = d, r = rect(d, true), name = "Toggle" } end
		elseif d:IsA("Frame") and d.Name == "Track" and d.Parent and d.Parent.Name == "Hit" and d.Parent:IsA("GuiObject") and d.Parent.Active then
			if drawn(d, tree.Parent) then
				local k = d:FindFirstChild("Knob")
				el = { root = d.Parent, r = union(rect(d, true), k and rect(k, true) or nil), name = "Slider" }
			end
		end
		if el then
			local win = clipWindow(el.root, tree)
			el.vis = win and inter(el.r, win) or el.r
			if el.vis.x1 - el.vis.x0 > 0.5 and el.vis.y1 - el.vis.y0 > 0.5 then table.insert(out, el) end
		end
	end
	return out
end
local function containerOf(o, tree)
	local cur = o.Parent
	while cur and cur ~= tree.Parent and cur:IsA("GuiObject") do
		if cur:IsA("ScrollingFrame") then return nil end
		if strokeOf(cur) > 0 or string.match(cur.Name, "^Card_") then return cur end
		cur = cur.Parent
	end
	return nil
end
-- returns n elements, overlap count, border count, first problem text
local function sweep(tree)
	local els = elements(tree)
	local bad, out = {}, {}
	for i = 1, #els do
		for j = i + 1, #els do
			local a, b = els[i], els[j]
			if not (a.root:IsAncestorOf(b.root) or b.root:IsAncestorOf(a.root)) and cross(a.vis, b.vis, 0.5) then
				table.insert(bad, ("%s x %s"):format(a.root.Name, b.root.Name))
			end
		end
	end
	for _, e in ipairs(els) do
		local c = containerOf(e.root, tree)
		if c and not rotated(e.root, c) and not rotated(c, tree) then
			local cr = rect(c, false)
			if e.r.x0 < cr.x0 - 0.5 or e.r.y0 < cr.y0 - 0.5 or e.r.x1 > cr.x1 + 0.5 or e.r.y1 > cr.y1 + 0.5 then
				table.insert(out, ("%s crosses %s"):format(e.root.Name, c.Name))
			end
		end
	end
	return #els, #bad, #out, bad[1] or out[1]
end

-- ---------------------------------------------------------------- the screens
local Hud, Counters, TutUi = req(U, "Hud"), req(U, "Counters"), req(U, "Tutorial")
local function modalFrame(name) return Hud and Hud.layer() and Hud.layer():FindFirstChild("Modal_" .. name) end
local function tutPieces()
	local root = TutUi and TutUi.root()
	local out = {}
	if not root then return out end
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("GuiObject") and drawn(d, nil) and d.AbsoluteSize.X > 1 and d.AbsoluteSize.Y > 1 then
			local seen = d.BackgroundTransparency < 0.98 or (d:IsA("ImageLabel") and d.ImageTransparency < 0.98 and d.Image ~= "") or (d:IsA("TextLabel") and d.Text ~= "" and d.TextTransparency < 0.98) or strokeOf(d) > 0
			if seen then table.insert(out, d) end
		end
	end
	return out
end
local SCREENS = {
	{ "Shop", function() local m = req(C, "Shop"); if m then m.open() end end, function() local m = req(C, "Shop"); if m then m.close() end end },
	{ "Upgrades", function() req(U, "Upgrades").open() end, function() req(U, "Upgrades").close() end },
	{ "Rewards", function() req(U, "Rewards").open() end, function() req(U, "Rewards").close() end },
	{ "Pets", function() req(U, "Pets").open() end, function() req(U, "Pets").close() end },
	{ "Settings", function() req(U, "Settings").open() end, function() req(U, "Settings").close() end },
	{ "Rebirth", function() req(U, "Rebirth").open() end, function() req(U, "Rebirth").close() end },
	{ "Bag", function() req(U, "BagPanel").open() end, function() req(U, "BagPanel").close() end },
	{ "Spin", function() local m = req(C, "Spin"); if m then pcall(function() m.selectZone(1) end); m.open() end end, function() local m = req(C, "Spin"); if m then m.close() end end },
	{ "StarterOffer", function() req(U, "StarterOffer").show(true) end, function() req(U, "StarterOffer").close() end },
	{ "DropConfirm", function() req(U, "DropConfirm").open({ creatureId = "z1_t4", level = 3, bought = false, origin = "fight" }) end, function() req(U, "DropConfirm").close() end },
}
local function frames(n) for _ = 1, n do task.wait() end end

local function setVp(arg)
	if not Hud then return end
	if arg == "keep" then return end
	if arg == "desk" then
		Hud.setViewport(nil, nil)
		if TutUi then TutUi.setViewport(nil, nil) end
	else
		local w, h = arg:match("^(%d+)x(%d+)$")
		if w then
			local v = Vector2.new(tonumber(w), tonumber(h))
			local mouse = tonumber(w) >= 1100
			Hud.setViewport(v, mouse)
			if TutUi then TutUi.setViewport(v, mouse) end
		end
	end
	task.wait(0.7)
end

local function doScreens(n, vp, tut)
	setVp(vp)
	local cam = workspace.CurrentCamera
	for _, sc in ipairs(SCREENS) do
		local name = sc[1]
		local r = { n = n, name = name, vp = vp }
		local ok, err = pcall(sc[2])
		task.wait(0.7)
		local f = modalFrame(name)
		r.opened = f ~= nil and f.Visible == true and Hud.modalShowing() == true
		if not ok then r.err = tostring(err):sub(1, 120) end
		if f then
			local els, ov, bd, first = sweep(f)
			r.els, r.ov, r.bd, r.first = els, ov, bd, first
			local panel = f:FindFirstChild("Panel")
			local pr = panel and rect(panel, true)
			if tut and pr then
				local over = {}
				for _, d in ipairs(tutPieces()) do
					if cross(rect(d, true), pr, 0.5) then table.insert(over, d.Name) end
				end
				r.tutOver = #over
				r.tutOverFirst = over[1]
				local snap = TutUi.snapshot()
				r.skipHidden = not snap.skipShown
				r.arrowHidden = not snap.arrowShown
			end
			r.vpSize = ("%dx%d"):format(cam.ViewportSize.X, cam.ViewportSize.Y)
			-- on screen: the panel inside the viewport
			if pr then
				local vw, vh = cam.ViewportSize.X, cam.ViewportSize.Y
				local ow, oh = vp:match("^(%d+)x(%d+)$")
				if ow then vw, vh = tonumber(ow), tonumber(oh) end -- the override size the HUD was laid out for (the play window itself may be smaller)
				r.onScreen = pr.x0 >= -1 and pr.y0 >= -1 and pr.x1 <= vw + 1 and pr.y1 <= vh + 60
				r.panel = fmt(pr)
			end
		end
		pcall(sc[3])
		task.wait(0.45)
		r.closed = modalFrame(name) == nil or not modalFrame(name).Visible or not Hud.modalShowing()
		if tut then
			local snap = TutUi.snapshot()
			r.tutBack = snap.plate ~= nil
		end
		report(r)
		task.wait(0.15) -- the TestReport limiter (10 a second)
	end
	report({ n = n, done = "screens", vp = vp })
end

-- ---------------------------------------------------------------- commands
local function hudInfo(n)
	local S = Counters and Counters.parts()
	local d = { n = n }
	if S then
		d.power, d.cash = S.power, S.cash
		d.powerText, d.cashText = S.powerValue and S.powerValue.Text, S.cashValue and S.cashValue.Text
		d.powerShort = Counters.short(S.power or 0)
		d.cashShort = Counters.short(S.cash or 0)
		d.powerOk = d.powerText == d.powerShort
		d.cashOk = d.cashText ~= nil and (string.find(d.cashText, d.cashShort, 1, true) ~= nil or string.find(d.cashText, Counters.short(math.floor(S.cash or 0)), 1, true) ~= nil)
		d.cashRoundsDown = d.cashText ~= nil and string.find(d.cashText, d.cashShort, 1, true) == nil
	end
	local snap = TutUi and TutUi.snapshot()
	if snap and snap.built then
		d.tutActive, d.tutPlate, d.tutLine, d.tutSkip = snap.active, snap.plate ~= nil, snap.line, snap.skipShown
	end
	d.modal = Hud and Hud.modalShowing() or false
	local cam = workspace.CurrentCamera
	d.vp = ("%dx%d"):format(cam.ViewportSize.X, cam.ViewportSize.Y)
	local tc = req(C, "Tutorial")
	local st = tc and tc.state and tc.state()
	if st then d.tutStep, d.tutDone = st.step, st.done end
	report(d)
end
local function errsInfo(n)
	local errs, warns, first = 0, 0, {}
	for _, e in ipairs(LogService:GetLogHistory()) do
		if e.messageType == Enum.MessageType.MessageError then
			errs += 1
			if #first < 3 then table.insert(first, "E:" .. e.message:sub(1, 130)) end
		elseif e.messageType == Enum.MessageType.MessageWarning then
			warns += 1
			if #first < 3 then table.insert(first, "W:" .. e.message:sub(1, 130)) end
		end
	end
	report({ n = n, errs = errs, warns = warns, first = first })
end
local function upgInfo(n, track)
	local Upg = req(U, "Upgrades")
	Upg.open()
	task.wait(0.8)
	local parts = Upg.parts()
	local r = parts.rows[track]
	local d = { n = n, track = track, have = r ~= nil }
	if r then
		d.tag = r.tag and r.tag.Text
		d.pips = r.pips and r.pips.value
		d.bar = r.bar and r.bar.label and r.bar.label.Text
		local texts = {}
		for _, t in ipairs(r.price.root:GetDescendants()) do
			if t:IsA("TextLabel") and t.Text ~= "" then table.insert(texts, t.Text) end
		end
		d.price = table.concat(texts, "/")
		d.clientCost = parts.state.nextStrengthCost
		d.clientSpeedCost = parts.state.nextSpeedCost
		d.lvl = parts.state.strengthLevel
	end
	pcall(Upg.close)
	report(d)
end
local function tilesInfo(n)
	local out = {}
	local root = Hud and Hud.root()
	if root then
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("GuiObject") and string.match(d.Name, "^Tile_") and not d:FindFirstAncestorWhichIsA("GuiButton") then
				table.insert(out, d.Name .. (drawn(d, nil) and "" or "(hidden)") .. (d.AbsoluteSize.X > 0 and "" or "(0px)"))
			end
		end
	end
	report({ n = n, tiles = out })
end

local function onCmd()
	local m = workspace:GetAttribute("HFB_PtCmd")
	if type(m) ~= "string" then return end
	local n, cmd, arg = m:match("^(%d+)|([%w]+)|?(.*)$")
	if not n then return end
	n = tonumber(n)
	task.spawn(function()
		local ok, err = xpcall(function()
			if cmd == "hud" then hudInfo(n)
			elseif cmd == "errs" then errsInfo(n)
			elseif cmd == "upg" then upgInfo(n, arg)
			elseif cmd == "screens" then
				local vp, tut = arg:match("^([^:]+):(%d)$")
				doScreens(n, vp or "keep", tut == "1")
			elseif cmd == "vp" then setVp(arg); report({ n = n, done = "vp", vp = arg })
			elseif cmd == "zonecard" or cmd == "zoneread" then
				local z = tonumber(arg) or 2
				if cmd == "zonecard" then
					local ZC = req(U, "ZoneCard")
					pcall(function()
						ZC.reset()
						ZC._reduced = true
						ZC.show({ zone = z, first = true, power = Config.Zones.POWER["z" .. z .. "_t1"], odds = table.clone(Config.Zones.ROLL_ODDS[z]), homeShare = Config.Zones.ZONE_MIX[z][z] })
					end)
					task.wait(1.0)
				end
				local root = Hud.root()
				local odds = root and root:FindFirstChild("ZoneOdds", true)
				local layer = Hud.layer()
				local top = odds
				while top and top.Parent and top.Parent ~= root do top = top.Parent end
				report({ n = n, odds = odds ~= nil, shown = odds ~= nil and drawn(odds, nil), under = (top and layer) and top.ZIndex < layer.ZIndex or nil })
				if cmd == "zonecard" then
					local ZC = req(U, "ZoneCard")
					pcall(function() ZC.dismiss(true); ZC.reset() end)
				end
			elseif cmd == "drop" then
				Net.get("Carry", "Drop"):FireServer({ sure = true })
				report({ n = n, done = "drop" })
			elseif cmd == "buystr" then
				Net.get("Bag", "BuyStrength"):FireServer({})
				report({ n = n, done = "buystr" })
			elseif cmd == "tiles" then tilesInfo(n)
			end
		end, debug.traceback)
		if not ok then report({ n = n, err = tostring(err):sub(1, 400) }) end
	end)
end
workspace:GetAttributeChangedSignal("HFB_PtCmd"):Connect(onCmd)
onCmd()
