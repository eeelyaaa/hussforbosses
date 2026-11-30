if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6-UI-1 (gui-designer, 2026-11-29): the M6 screens in REAL PLAY. A CLIENT probe, installed by the gate driver as
-- StarterPlayer.StarterPlayerScripts.HFB_M6Probe (guard line stripped) and removed after; Studio only, never ships. Stand-in profile only
-- (HFB_SaveOff + HFB_TutorialReset + AgentGuard, as every probe). It changes nothing the server keeps: it only reads the live HUD and, for
-- "sizes", re-applies the HUD scale rule with Hud.setViewport (a device check) and puts it back.
-- Drive it with the workspace attribute M6Probe, wait 1 s, read the TestReport "m6ui" (< 1 KB), clear the attribute:
--   "sizes"     (UI-FIX-1: ring = the Huss holder rect; ovf = slots that moved to the left column) for 874x402 and 640x300 (touch) and 1280x720 (mouse): the left column, right column, Sell column, counters, Huss ring
--               (button x RING.PEAK + white + ink + gap), the jump keep-out and the thumb stick keep-out are read at render. Expect hit = {}
--               (no overlap among them), small = {} (every tile face >= 44 screen px), L.n >= 3, R.n >= 3 (a wrapped column still counts)
--   "day7"      sets HFB_Day7Show = card, opens the Rewards screen, reads: the day-7 tile, its name line, the SPECIAL chip, whether the portrait
--               slot is an image or a Silhouette (never empty), the "in N days" line; closes the screen. Expect tile, name, chip, pic ~= "empty"
--   "tutorial"  Ui/Tutorial.target("tile.<slot>") for shop, upgrades, pets, rewards, rebirth, settings: each resolves, is visible and has a size
--               (the arrow's hole lands on the button because the controller aims at that same instance); lists the rect of each
--   "chip"      Hud._onProfile({ saving = false }) shows the NOT SAVING chip: its rect, whether it clears the counters and the left column
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local Net = require(RS:WaitForChild("Shared"):WaitForChild("Net"))
local Config = require(RS.Shared:WaitForChild("Config"))
local Ids = require(RS.Shared:WaitForChild("Ids"))
local TestHooks = require(RS.Shared:WaitForChild("TestHooks"))
local Ui = script.Parent:WaitForChild("Ui")
local Hud = require(Ui:WaitForChild("Hud"))
local Kit = require(Ui:WaitForChild("Kit"))
local HussButton = require(Ui:WaitForChild("HussButton"))
local Tutorial = require(Ui:WaitForChild("Tutorial"))
local Rewards = require(Ui:WaitForChild("Rewards"))

local function rectOf(root, o)
	if not (typeof(o) == "Instance" and o:IsA("GuiObject")) or o.AbsoluteSize.X <= 0 then return nil end
	local s = Kit.scale()
	local p = o.AbsolutePosition - root.AbsolutePosition
	return { x0 = p.X / s, y0 = p.Y / s, x1 = (p.X + o.AbsoluteSize.X) / s, y1 = (p.Y + o.AbsoluteSize.Y) / s }
end
local function visibleChain(o)
	local c = o
	while c and not c:IsA("LayerCollector") do
		if c:IsA("GuiObject") and not c.Visible then return false end
		c = c.Parent
	end
	return c ~= nil
end
local function hit(a, b) return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5 end
local function fmt(r) return r and ("%d,%d,%d,%d"):format(r.x0, r.y0, r.x1, r.y1) or "-" end
local function send(tbl)
	local js = HttpService:JSONEncode(tbl)
	Net.get("Profile", "TestReport"):FireServer({ name = "m6ui", json = js:sub(1, 1000) })
end
local function col(root, name)
	local f = root:FindFirstChild(name)
	local out, x0, y0, x1, y1 = { n = 0 }, math.huge, math.huge, -math.huge, -math.huge
	if not f then return out, nil end
	for _, h in ipairs(f:GetChildren()) do
		if h:IsA("GuiObject") and h.Visible then
			local r = rectOf(root, h)
			if r then out.n += 1 x0, y0, x1, y1 = math.min(x0, r.x0), math.min(y0, r.y0), math.max(x1, r.x1), math.max(y1, r.y1) end
		end
	end
	if out.n == 0 then return out, nil end
	return out, { x0 = x0, y0 = y0, x1 = x1, y1 = y1 }
end

local function readSize()
	local root = Hud.root()
	local s = Kit.scale()
	local rootW, rootH = root.AbsoluteSize.X / s, root.AbsoluteSize.Y / s
	local L, Lr = col(root, "Tiles")
	local R, Rr = col(root, "TilesR")
	local S, Sr = col(root, "TilesS")
	local named = {}
	if Lr then named.left = Lr end
	if Rr then named.right = Rr end
	if Sr then named.sell = Sr end
	local c = require(Ui.Counters).instance()
	local cr = c and rectOf(root, c)
	if cr then named.counters = cr end
	local hb = HussButton.instance()
	local ring
	if hb then
		-- UI-FIX-1: the HOLDER rect (the ring's start circle, 216 design px across) is what the columns must clear. It is measured whether or not the
		-- button shows right now (the first cut skipped a hidden button and printed "-"); a zero-size read is reported as "0"
		local r = rectOf(root, hb)
		if r then
			ring = r
			local tp = hb:FindFirstChild("Hit") and rectOf(root, hb.Hit)
			if tp then named.tap = tp end -- the TAP area: touches no slot (the ring itself may pass over one, it is drawn above)
		end
	end
	local ko = Kit.keepOut(Vector2.new(rootW, rootH))
	named.jump = ko.jump
	named.stick = { x0 = 0, y0 = ko.thumb.y0, x1 = ko.thumb.x1, y1 = ko.thumb.y1 } -- the left thumb stick's zone; the left column may stop half way into it by design (LEFT_THUMB_KEEP), so the test below uses the held half
	named.stick.y0 += (ko.thumb.y1 - ko.thumb.y0) * (1 - Config.UiScreens.HUD_COLUMNS.LEFT_THUMB_KEEP)
	local keys, hits = {}, {}
	for k in pairs(named) do table.insert(keys, k) end
	table.sort(keys)
	for i = 1, #keys do
		for j = i + 1, #keys do
			local a, b = keys[i], keys[j]
			if not ((a == "tap" and b == "jump") or (a == "jump" and b == "tap")) and hit(named[a], named[b]) then table.insert(hits, a .. "~" .. b) end
		end
	end
	local small, ovf = {}, {}
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("Frame") and d.Name:sub(1, 5) == "Tile_" and d:GetAttribute("Overflow") == true then table.insert(ovf, d.Name:sub(6)) end
		if d:IsA("Frame") and d.Name:sub(1, 5) == "Tile_" and visibleChain(d) then
			local face = d:FindFirstChild("Face", true)
			if face and (face.AbsoluteSize.X < 43.5 or face.AbsoluteSize.Y < 43.5) then table.insert(small, d.Name) end
		end
	end
	return { vp = ("%dx%d"):format(root.AbsoluteSize.X, root.AbsoluteSize.Y), sc = math.floor(s * 100) / 100, L = L.n, R = R.n, S = S.n, Lr = fmt(Lr), Rr = fmt(Rr), ring = fmt(ring), tap = fmt(named.tap), ringShown = hb ~= nil and visibleChain(hb), ovf = ovf, hit = hits, small = small }
end

local function sizes()
	local out = {}
	for _, v in ipairs({ { Vector2.new(874, 402), false }, { Vector2.new(640, 300), false }, { Vector2.new(1280, 720), true } }) do
		Hud.setViewport(v[1], v[2])
		task.wait(0.4)
		local okR, r = pcall(readSize)
		table.insert(out, okR and r or { err = tostring(r):sub(1, 80) })
	end
	Hud.setViewport(nil, nil)
	return out
end

local function day7()
	local root = Hud.root()
	workspace:SetAttribute(TestHooks.PREFIX .. "Day7Show", "card")
	Rewards.open()
	task.wait(0.6)
	local layer = Hud.layer()
	local tile = layer and layer:FindFirstChild("Day7", true)
	local out = { tile = tile ~= nil }
	if tile then
		local names = {}
		for _, d in ipairs(tile:GetDescendants()) do if d:IsA("TextLabel") and d.Text ~= "" then table.insert(names, d.Text) end end
		out.text = table.concat(names, "|"):sub(1, 120)
		out.chip = tile:FindFirstChild("SpecialChip", true) ~= nil
		local pic = tile:FindFirstChild("Icon", true)
		out.pic = if not pic then "empty" elseif pic:GetAttribute("Silhouette") then "silhouette" elseif pic:IsA("ImageLabel") and pic.Image ~= "" then "image" else "empty"
		out.rect = fmt(rectOf(root, tile))
	end
	out.days = layer and layer:FindFirstChild("DaysLeft", true) ~= nil
	Hud.closeTop()
	return out
end

local function tutorial()
	local root = Hud.root()
	local out = {}
	for _, slot in ipairs({ "shop", "upgrades", "pets", "rewards", "rebirth", "settings" }) do
		local t = Tutorial.target("tile." .. slot)
		out[slot] = if typeof(t) == "Instance" and t:IsA("GuiObject") and visibleChain(t) and t.AbsoluteSize.X > 0 then fmt(rectOf(root, t)) else "MISSING"
	end
	return out
end

local function chip()
	local root = Hud.root()
	if Hud._onProfile then Hud._onProfile({ saving = false }) end
	task.wait(0.3)
	local ch = root:FindFirstChild("SaveChip")
	local out = { shown = ch ~= nil and ch.Visible }
	if ch and ch.Visible then
		local r = rectOf(root, ch)
		local _, Lr = col(root, "Tiles")
		out.rect = fmt(r)
		out.leftBelow = Lr == nil or Lr.y0 >= r.y1 - 0.5
	end
	if Hud._onProfile then Hud._onProfile({ saving = true }) end
	return out
end

workspace:GetAttributeChangedSignal("M6Probe"):Connect(function()
	local mode = workspace:GetAttribute("M6Probe")
	if mode == nil or mode == "" then return end
	local fn = ({ sizes = sizes, day7 = day7, tutorial = tutorial, chip = chip })[mode]
	local okR, r = pcall(function() return fn and fn() or { err = "unknown mode" } end)
	send({ mode = mode, ok = okR, r = okR and r or tostring(r):sub(1, 200) })
end)
