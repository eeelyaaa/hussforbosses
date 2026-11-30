if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6 UI-0 (gui-designer, 2026-11-29): the two-column HUD in REAL PLAY. A CLIENT probe, installed by the check driver as
-- StarterPlayer.StarterPlayerScripts.HFB_HudColProbe (guard line stripped) and removed after; Studio only, never ships.
-- Reads the live HUD (Ui/Hud.root()) at render and sends Profile.TestReport "hudcol" (< 1 KB) when the layout changed, and on request:
--   workspace attribute HudColProbe = "read"  forces one report now (set it, wait 0.5 s, read the report line, clear it).
-- Report fields (all design px in the HUD root, screen size in `vp`):
--   L / R / S   the left column, right column and Sell column: { n = visible tiles, x0, y0, x1, y1 } (0s when empty)
--   tiles       name -> "x0,y0,x1,y1" of every visible Tile_* (tutorial arrow targets: rebirth, shop, upgrades, pets, rewards, settings)
--   hit         the list of overlapping pairs among: counters, tiles columns, huss button, hold bar, event slot, jump (keep-out), thumb (keep-out)
--               (empty = no overlap; the thumb keep-out is only half-held by the left column, see Hud LEFT_THUMB_KEEP: reported as "L~thumb")
--   small       tiles whose face is under 44 screen px (empty = pass)
--   card        the zone card frame ("ZoneCard") rect when one is up, and whether it overlaps a column
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local Net = require(RS:WaitForChild("Shared"):WaitForChild("Net"))
local Ui = script.Parent:WaitForChild("Ui")
local Hud = require(Ui:WaitForChild("Hud"))
local Kit = require(Ui:WaitForChild("Kit"))
local HussButton = require(Ui:WaitForChild("HussButton"))
local HussBar = require(Ui:WaitForChild("HussBar"))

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
local function hit(a, b)
	return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5
end
local function col(root, name)
	local f = root:FindFirstChild(name)
	local out = { n = 0, x0 = 0, y0 = 0, x1 = 0, y1 = 0 }
	if not f then return out, nil end
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	local s = Kit.scale()
	for _, h in ipairs(f:GetChildren()) do
		if h:IsA("GuiObject") and h.Visible then
			local r = rectOf(root, h)
			if r then
				out.n += 1
				x0, y0, x1, y1 = math.min(x0, r.x0), math.min(y0, r.y0), math.max(x1, r.x1), math.max(y1, r.y1)
			end
		end
	end
	if out.n > 0 then out.x0, out.y0, out.x1, out.y1 = math.floor(x0), math.floor(y0), math.ceil(x1), math.ceil(y1) end
	return out, out.n > 0 and { x0 = x0, y0 = y0, x1 = x1, y1 = y1 } or nil
end

local last = ""
local function report(force)
	local root = Hud.root and Hud.root()
	if not root or root.AbsoluteSize.X <= 0 then return end
	local s = Kit.scale()
	local L, Lr = col(root, "Tiles")
	local R, Rr = col(root, "TilesR")
	local S, Sr = col(root, "TilesS")
	local tiles, small = {}, {}
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("Frame") and d.Name:sub(1, 5) == "Tile_" and visibleChain(d) then
			local r = rectOf(root, d)
			if r then tiles[d.Name:sub(6)] = ("%d,%d,%d,%d"):format(r.x0, r.y0, r.x1, r.y1) end
			local face = d:FindFirstChild("Face", true)
			if face and (face.AbsoluteSize.X < 43.5 or face.AbsoluteSize.Y < 43.5) then table.insert(small, d.Name) end
		end
	end
	local named = {}
	if Lr then named.tilesL = Lr end
	if Rr then named.tilesR = Rr end
	if Sr then named.tilesS = Sr end
	local okC, Counters = pcall(function() return require(Ui.Counters) end)
	local c = okC and Counters.instance and rectOf(root, Counters.instance())
	if c then named.counters = c end
	local hb = HussButton.instance and HussButton.instance()
	if hb and visibleChain(hb) then local r = rectOf(root, hb) if r then named.huss = r end end
	local okB, parts = pcall(HussBar.parts)
	if okB and parts and parts.root and visibleChain(parts.root) then local r = rectOf(root, parts.root) if r then named.holdBar = r end end
	local es = Hud.eventSlot and Hud.eventSlot()
	if es and visibleChain(es) then local r = rectOf(root, es) if r then named.eventSlot = r end end
	local ko = Kit.keepOut(Vector2.new(root.AbsoluteSize.X / s, root.AbsoluteSize.Y / s))
	named.jump = ko.jump
	local pairsHit = {}
	local keys = {}
	for k in pairs(named) do table.insert(keys, k) end
	table.sort(keys)
	for i = 1, #keys do
		for j = i + 1, #keys do
			local a, b = keys[i], keys[j]
			if not ((a == "huss" and b == "jump") or (a == "jump" and b == "huss")) and hit(named[a], named[b]) then
				table.insert(pairsHit, a .. "~" .. b)
			end
		end
	end
	local line = { vp = ("%dx%d"):format(root.AbsoluteSize.X, root.AbsoluteSize.Y), sc = math.floor(s * 100) / 100, L = L, R = R, S = S, tiles = tiles, hit = pairsHit, small = small }
	-- M6-ZS: the zone card is now the top strip (ZoneStrip) and the first-visit odds panel (ZoneOdds); the old "ZoneCard" frame is gone
	for key, nm in pairs({ card = "ZoneStrip", odds = "ZoneOdds" }) do
		local zc = root:FindFirstChild(nm, true)
		if zc and zc:IsA("GuiObject") and visibleChain(zc) then
			local r = rectOf(root, zc)
			if r then
				line[key] = ("%d,%d,%d,%d"):format(r.x0, r.y0, r.x1, r.y1)
				line[key .. "Hit"] = (Lr and hit(r, Lr)) or (Rr and hit(r, Rr)) or false
			end
		end
	end
	local js = HttpService:JSONEncode(line)
	if force or js ~= last then
		last = js
		Net.get("Profile", "TestReport"):FireServer({ name = "hudcol", json = js:sub(1, 900) })
	end
end

workspace:GetAttributeChangedSignal("HudColProbe"):Connect(function()
	if workspace:GetAttribute("HudColProbe") == "read" then report(true) end
end)
task.spawn(function()
	while true do
		task.wait(0.5)
		pcall(report, false)
	end
end)
