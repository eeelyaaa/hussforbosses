if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- REL-HUD-5 (the manager, 2026-12-01: on desktop the left and right button columns stay on their edges but are centred on the screen's height,
-- so the players list and Roblox's chat never cover them). Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/HudDesktopCenter.lua")
-- Builds the HUD at the desktop sizes (mouse) 1280x720, 1366x768, 1920x1080, 2560x1440 with every slot stand-in (shop, upgrades, pets |
-- rewards, rebirth, settings | sell, drop | the SPEED chip) and measures: each column's block is centred on the screen's height (within one
-- slot step; never above its phone place), its edge margin is the phone value, the SPEED chip is level with SHOP (SPEED-ROW), every badge, the
-- GIFT chip and the tile holders sit on their tiles, nothing overlaps the counters, the Huss button and band, the hold bar, the event slot,
-- the bottom-centre prompts or the fight plate's place. A slot leaving re-centres the block. At phone and tablet sizes (touch) the left
-- column still starts right under the counters (unchanged). Edit mode, stand-in payloads only; builds and removes its own HUD.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Counters = require(Ui.Counters)
local Prompts = require(Ui.Prompts)
local Skin = require(ReplicatedStorage.Shared.Skin)

local VPS = {
	{ name = "desktop 1280x720", vp = Vector2.new(1280, 720), mouse = true },
	{ name = "desktop 1366x768", vp = Vector2.new(1366, 768), mouse = true },
	{ name = "desktop 1920x1080", vp = Vector2.new(1920, 1080), mouse = true },
	{ name = "desktop 2560x1440", vp = Vector2.new(2560, 1440), mouse = true },
	{ name = "phone 640x300", vp = Vector2.new(640, 300), mouse = false },
	{ name = "phone 874x402 notch", vp = Vector2.new(874, 402), mouse = false, insets = { left = 62, right = 62, top = 0, bottom = 21 } },
	{ name = "tablet 1024x768", vp = Vector2.new(1024, 768), mouse = false },
}
local passed, failed = 0, 0
local lines = {}
local function check(ok, what, detail)
	if ok then
		passed += 1
	else
		failed += 1
		local l = ("FAIL %s%s"):format(what, detail and (" [" .. detail .. "]") or "")
		print("HudDesktopCenter: " .. l)
		table.insert(lines, l)
	end
end
local function info(s)
	print("HudDesktopCenter: INFO " .. s)
	table.insert(lines, "INFO " .. s)
end
local function rect(root, obj)
	local p = obj.AbsolutePosition - root.AbsolutePosition
	return { x0 = p.X, y0 = p.Y, x1 = p.X + obj.AbsoluteSize.X, y1 = p.Y + obj.AbsoluteSize.Y }
end
local function overlap(a, b)
	return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5
end
local function fmt(r)
	return ("x %.0f..%.0f y %.0f..%.0f"):format(r.x0, r.x1, r.y0, r.y1)
end
local function noop() end

local function union(root, holders)
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	local n = 0
	for _, h in ipairs(holders) do
		if h.Visible and h.AbsoluteSize.X > 0 then
			local r = rect(root, h)
			x0, y0, x1, y1 = math.min(x0, r.x0), math.min(y0, r.y0), math.max(x1, r.x1), math.max(y1, r.y1)
			n += 1
		end
	end
	if n == 0 then
		return nil
	end
	return { x0 = x0, y0 = y0, x1 = x1, y1 = y1, n = n }
end
local function holdersOf(root, colName)
	local out = {}
	local f = root:FindFirstChild(colName)
	if f then
		for _, h in ipairs(f:GetChildren()) do
			if h:IsA("GuiObject") then
				table.insert(out, h)
			end
		end
	end
	return out
end

local function setup(v)
	Kit.testInsets = v.insets
	Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
	local root = Hud.root()
	Hud.tile("shop", Skin.Names.ui.tiles.shop, 1, noop)
	Hud.tile("rebirth", Skin.Names.ui.tiles.rebirth, 2, noop)
	Hud.tile("settings", Skin.Names.ui.tiles.settings, 3, noop)
	Hud.tile("sell", "SELL", 6, noop)
	Hud.tile("drop", "DROP", 7, noop)
	Hud.slotVisible("speed", true)
	return root
end

local function walkOnce(v)
	local tag = v.name
	local root = setup(v)
	local s = Kit.scale()
	task.wait(2.4) -- the stagger window
	Hud.badge("shop", "!")
	Hud.badge("rewards", "!")
	Hud.badge("speed", "!")
	task.wait(0.4)
	local W, H = v.vp.X, v.vp.Y
	local ins = v.insets or { left = 0, right = 0, top = 0, bottom = 0 }
	local L = union(root, holdersOf(root, "Tiles"))
	local R = union(root, holdersOf(root, "TilesR"))
	local Sx = union(root, holdersOf(root, "TilesS"))
	check(L ~= nil and R ~= nil, tag .. ": both columns show")
	if not (L and R) then
		Hud.destroy()
		return
	end
	local counters = Counters.instance()
	local cr = rect(root, counters)
	local step = (root:FindFirstChild("Tile_shop", true).AbsoluteSize.Y) + 2 * s
	local cL, cR = (L.y0 + L.y1) / 2, (R.y0 + R.y1) / 2
	info(("%s: scale %.2f, left y %.0f..%.0f (centre %.0f), right y %.0f..%.0f (centre %.0f), screen centre %.0f, counters bottom %.0f"):format(tag, s, L.y0, L.y1, cL, R.y0, R.y1, cR, H / 2, cr.y1))
	if v.mouse then
		check(math.abs(cL - H / 2) <= step * 0.6, tag .. ": the left column is centred on the screen's height", ("centre %.0f vs %.0f"):format(cL, H / 2))
		check(math.abs(cR - H / 2) <= step * 0.6, tag .. ": the right column is centred on the screen's height", ("centre %.0f vs %.0f"):format(cR, H / 2))
		check(L.y0 >= cr.y1 + 4, tag .. ": the left column is under the counters", ("%.0f vs %.0f"):format(L.y0, cr.y1))
		check(L.y0 > H * 0.2 and R.y0 > H * 0.2, tag .. ": neither column hugs the top (the players list and the chat live there)", ("left %.0f right %.0f"):format(L.y0, R.y0))
		-- edge margins unchanged
		check(math.abs(L.x0 - 8 * s) < 12 * s, tag .. ": the left column keeps its edge margin", ("%.0f"):format(L.x0))
		check(math.abs((W - R.x1) - 16 * s) < 4 * s, tag .. ": the right column keeps its edge margin", ("%.0f"):format(W - R.x1))
	else
		check(L.y0 <= cr.y1 + 12 * s + 40 * s, tag .. ": touch layout unchanged: the left column starts under the counters", ("%.0f vs %.0f"):format(L.y0, cr.y1))
	end
	-- HUD-SWAP (the manager, 2026-12-02): the SPEED chip is level with UPGRADES, to its right. Desktop and tablet (one column): UPGRADES, SHOP, PETS
	-- top to bottom. Phones (two columns): SHOP, UPGRADES | PETS, SPEED (SPEED below PETS). Badges and the holders sit on their tiles.
	local up, chip = root:FindFirstChild("Tile_upgrades", true), root:FindFirstChild("Tile_speed", true)
	local shopT, petsT = root:FindFirstChild("Tile_shop", true), root:FindFirstChild("Tile_pets", true)
	if up and chip and shopT and petsT and chip.Visible then
		local ur, kr, sr, pr2 = rect(root, up), rect(root, chip), rect(root, shopT), rect(root, petsT)
		check(math.abs(ur.y0 - kr.y0) < 1 and kr.x0 >= ur.x1 - 0.5, tag .. ": the SPEED chip is level with UPGRADES, to its right", fmt(ur) .. " " .. fmt(kr))
		if not v.mouse and H / s < 500 then
			check(sr.y1 <= ur.y0 + 0.5 and math.abs(sr.x0 - ur.x0) < 1 and math.abs(pr2.y0 - sr.y0) < 1 and pr2.x0 >= sr.x1 - 0.5 and kr.y0 >= pr2.y1 - 0.5 and math.abs((kr.x0 + kr.x1) / 2 - (pr2.x0 + pr2.x1) / 2) < 6 * s, tag .. ": phone: SHOP, PETS on row 1, UPGRADES, SPEED (below PETS) on row 2", fmt(sr) .. " " .. fmt(pr2) .. " " .. fmt(ur) .. " " .. fmt(kr))
		else
			check(ur.y1 <= sr.y0 + 0.5 and sr.y1 <= pr2.y0 + 0.5 and math.abs(ur.x0 - sr.x0) < 1 and math.abs(sr.x0 - pr2.x0) < 1, tag .. ": UPGRADES, SHOP, PETS top to bottom in one column", fmt(ur) .. " " .. fmt(sr) .. " " .. fmt(pr2))
		end
	else
		check(false, tag .. ": UPGRADES, SHOP, PETS and the SPEED chip exist")
	end
	-- the right column: SETTINGS above REWARDS (above REBIRTH where three fit; REBIRTH left of SETTINGS where the column wraps)
	do
		local st, rw2, rb = root:FindFirstChild("Tile_settings", true), root:FindFirstChild("Tile_rewards", true), root:FindFirstChild("Tile_rebirth", true)
		if st and rw2 and rb then
			local sr, rr, br = rect(root, st), rect(root, rw2), rect(root, rb)
			check(sr.y1 <= rr.y0 + 0.5 and math.abs(sr.x0 - rr.x0) < 1, tag .. ": SETTINGS is directly above REWARDS", fmt(sr) .. " " .. fmt(rr))
			if br.x0 < rr.x0 - 1 then
				-- wrapped (640 x 300: two cells of room): REBIRTH is the next cell toward the centre, left of SETTINGS (left of REWARDS is under the Huss tap area)
				check(math.abs(br.y0 - sr.y0) < 1 and br.x1 <= sr.x0 + 0.5, tag .. ": wrapped: REBIRTH is left of SETTINGS", fmt(br) .. " " .. fmt(sr))
				info(tag .. ": right column wrapped, REBIRTH left of SETTINGS")
			else
				check(rr.y1 <= br.y0 + 0.5 and math.abs(rr.x0 - br.x0) < 1, tag .. ": REBIRTH is below REWARDS", fmt(rr) .. " " .. fmt(br))
			end
		else
			check(false, tag .. ": SETTINGS, REWARDS and REBIRTH exist")
		end
	end
	for _, nm in ipairs({ "shop", "rewards", "speed" }) do
		local tile = root:FindFirstChild("Tile_" .. nm, true)
		local face = tile and tile:FindFirstChild("Face", true)
		local badge = nil
		if tile then
			for _, d in ipairs(tile:GetDescendants()) do
				if d.Name == "Badge" and d:IsA("GuiObject") then
					badge = d
				end
			end
		end
		if badge and face then
			local br, fr = rect(root, badge), rect(root, tile)
			check(br.x1 >= fr.x0 and br.x0 <= fr.x1 + 8 * s and br.y1 >= fr.y0 - 8 * s and br.y0 <= fr.y1, tag .. ": the ! badge on " .. nm .. " is on its tile", fmt(br) .. " vs " .. fmt(fr))
		else
			check(false, tag .. ": the ! badge on " .. nm .. " exists", tostring(badge))
		end
	end
	if Hud._chip and Hud._chip.anchor then
		local rw = root:FindFirstChild("Tile_rewards", true)
		local ap = Hud._chip.anchor
		if rw then
			local rr = rect(root, rw)
			local ay = ap.AbsolutePosition.Y - root.AbsolutePosition.Y
			check(ay >= rr.y0 - 2 and ay <= rr.y1 + 2, tag .. ": the GIFT chip anchor follows the REWARDS tile", ("%.0f in %.0f..%.0f"):format(ay, rr.y0, rr.y1))
		end
	end
	-- overlaps among everything the columns must not cover
	local others = { counters = cr }
	local hp = Hud.huss.parts()
	if v.mouse and hp and hp.hit then
		local hr = rect(root, hp.hit)
		local b = Skin.Tokens.ui.bandThickPx * s
		others.hussBand = { x0 = hr.x0 - b, y0 = hr.y0 - b, x1 = hr.x1 + b, y1 = hr.y1 + b }
	end
	local ev = Hud.eventSlot()
	if ev then
		others.eventSlot = rect(root, ev)
	end
	local pr = Prompts.instance()
	if v.mouse and pr and pr.AbsoluteSize.X > 0 then
		others.prompts = rect(root, pr)
	end
	if v.mouse then others.promptsZone = { x0 = W / 2 - 220 * s, x1 = W / 2 + 220 * s, y0 = H - 72 * s - 60 * s, y1 = H } end -- the bottom-centre prompt strip
	local ko = Kit.keepOut(Vector2.new(W / s, H / s))
	if not v.mouse then
		others.jump = { x0 = ko.jump.x0 * s, y0 = ko.jump.y0 * s, x1 = ko.jump.x1 * s, y1 = ko.jump.y1 * s }
	end
	for cname, col in pairs({ left = L, right = R, sell = Sx }) do
		if col then
			for name, r in pairs(others) do
				check(not overlap(col, r), tag .. ": the " .. cname .. " column overlaps nothing: " .. name, fmt(col) .. " vs " .. fmt(r))
			end
			check(col.x0 >= ins.left - 0.5 and col.x1 <= W - ins.right + 0.5 and col.y0 >= 0 and col.y1 <= H - ins.bottom + 0.5, tag .. ": the " .. cname .. " column is on screen", fmt(col))
		end
	end
	-- the left block and the chip against each other and the right block
	check(not overlap(L, R), tag .. ": the columns do not overlap each other")
	if v.mouse then
		-- a slot leaving re-centres the block (not stuck where it was)
		local before = L.y0
		Hud.slotVisible("pets", false)
		task.wait(0.3)
		local L2 = union(root, holdersOf(root, "Tiles"))
		check(L2 ~= nil and L2.n == L.n - 1, tag .. ": a slot leaving shrinks the block", L2 and tostring(L2.n) or "nil")
		if L2 then
			local c2 = (L2.y0 + L2.y1) / 2
			check(math.abs(c2 - H / 2) <= step * 0.6, tag .. ": the shrunk left block is still centred", ("centre %.0f vs %.0f"):format(c2, H / 2))
		end
		Hud.slotVisible("pets", true)
	end
	Hud.destroy()
	Kit.testInsets = nil
end

local ok, err = pcall(function()
	for _, g in ipairs(StarterGui:GetChildren()) do
		if g.Name == "HussHud" then
			g:Destroy()
		end
	end
	for _, v in ipairs(VPS) do
		walkOnce(v)
	end
end)
Kit.testInsets = nil
pcall(function()
	Hud.destroy()
end)
if not ok then
	check(false, "script error", tostring(err))
end
table.insert(lines, ("%d passed, %d failed"):format(passed, failed))
local old = game:GetService("ServerStorage"):FindFirstChild("HudDesktopCenterResult")
if old then old:Destroy() end
local sv = Instance.new("StringValue")
sv.Name = "HudDesktopCenterResult"
sv.Value = table.concat(lines, " | ")
sv.Parent = game:GetService("ServerStorage")
print(("HudDesktopCenter: %d passed, %d failed"):format(passed, failed))
print(failed == 0 and "PASS HudDesktopCenter" or "FAIL HudDesktopCenter")
