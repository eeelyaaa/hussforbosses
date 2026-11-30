if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- UI look pass (gui-designer, 2026-11-28): the strict stud audit over the whole HUD and every slot's screen, with measured values.
--   require(game.ServerStorage.DevSync:Clone()).run("checks/UiLook.lua")     (edit mode, studio lock held, after a sync)
-- At five viewports builds the HUD with every slot (shop, upgrades, pets, rebirth, settings, bag), then opens Upgrades, Pets, Settings,
-- Rebirth and the bag panel one at a time, and on the HUD and each screen checks:
--   S1 every visible Frame / TextButton surface with an ink outline (20 px or more) carries the "Studs" tile (Kit.studAudit strict)
--   S2 the tile is SEEN: effective dark-L alpha >= Kit.STUD_MIN_ALPHA (0.30 since M5 P4: one grid) on coloured surfaces, >= STUD_MIN_ALPHA_QUIET (0.30) on a
--      quiet well; tile on screen >= Tokens.ui.studTileMin; the tile covers the whole face (padding included)
--   S3 slot faces: shop gold, upgrades green, the rest white (review F1), full stud tile, no icon stand-in square; each slot has its label
--   S4 no text under 14 px on screen (Kit.audit) and no touch target under 44 px on touch viewports
--   S5 contrast: plain ink text over a quiet-studded white well, worst pixel (fill darkened by the tile's alpha) >= 4.5:1;
--      outlined text keeps its ink outline (UIStroke present, enabled)
--   S6 REL-UI-1 (the manager, 2026-11-30, reversing M5 W5's patch: "let's remove the background color from text boxes. let it be transparent"):
--      every label on a studded surface stands straight on the studs (no TextClear patch, no fill) and reads: ink outline with words 4.5:1
--      against it, or 4.5:1 on the stud-darkened ground (Kit.studUnderText)
-- Prints one INFO line per viewport with the measured minimum alpha, tile px and contrast. Leaves nothing behind.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Toasts = require(Ui.Toasts)
local Upgrades = require(Ui.Upgrades)
local Pets = require(Ui.Pets)
local Settings = require(Ui.Settings)
local Rebirth = require(Ui.Rebirth)
local BagPanel = require(Ui.BagPanel)
local Skin = require(ReplicatedStorage.Shared.Skin)
local U, C, N = Skin.Tokens.ui, Skin.Tokens.colors, Skin.Names

local VPS = {
	{ name = "phone 874x402", vp = Vector2.new(874, 402), mouse = false },
	{ name = "small phone 640x300", vp = Vector2.new(640, 300), mouse = false },
	{ name = "tablet 1024x768", vp = Vector2.new(1024, 768), mouse = false },
	{ name = "desktop 1280x720", vp = Vector2.new(1280, 720), mouse = true },
	{ name = "desktop 1920x1080", vp = Vector2.new(1920, 1080), mouse = true },
}

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then
		passed += 1
	else
		failed += 1
		print(("UiLook: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or ""))
	end
end

local function lum(c: Color3): number
	local function ch(v)
		return if v <= 0.03928 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4
	end
	return 0.2126 * ch(c.R) + 0.7152 * ch(c.G) + 0.0722 * ch(c.B)
end
local function ratio(a: Color3, b: Color3): number
	local la, lb = lum(a), lum(b)
	if la < lb then la, lb = lb, la end
	return (la + 0.05) / (lb + 0.05)
end

local function shown(o: Instance, top: Instance): boolean
	local cur = o
	while cur and cur ~= top do
		if cur:IsA("GuiObject") and not cur.Visible then
			return false
		end
		cur = cur.Parent
	end
	return true
end

-- the surface a label sits on: the nearest ancestor drawn with a fill
local function backing(l: Instance)
	local cur = l.Parent
	while cur and cur:IsA("GuiObject") do
		if cur.BackgroundTransparency < 1 then
			return cur
		end
		cur = cur.Parent
	end
	return nil
end

local PALETTE = {}
for _, k in ipairs({ "shopGold", "cashGreen", "plateBlue", "alarmOrange", "hussRed" }) do
	PALETTE[k] = C[k]
end
for i, c in ipairs(C.tier) do
	PALETTE["tier" .. i] = c
end
local function paletteName(c: Color3): string?
	for k, v in pairs(PALETTE) do
		if (Vector3.new(c.R, c.G, c.B) - Vector3.new(v.R, v.G, v.B)).Magnitude < 0.02 then
			return k
		end
	end
	return nil
end

local stats = {}
local function auditTree(tag: string, tree: Instance, touch: boolean)
	-- S1, S2
	local a = Kit.studAudit(tree, true)
	-- the strict walk counts hidden surfaces too: drop those not drawn
	local flat, weak = {}, {}
	for _, n in ipairs(a.flat) do
		table.insert(flat, n)
	end
	for _, w in ipairs(a.weak) do
		table.insert(weak, w)
	end
	check(a.checked > 0 and #flat == 0, tag .. ": S1 every surface carries the stud tile (" .. a.studded .. " of " .. a.checked .. ")", flat[1])
	check(#weak == 0, tag .. ": S2 every tile is visible (alpha, size, cover)", weak[1] and (weak[1] .. " (" .. #weak .. " weak)"))
	if #weak > 0 then
		for i = 1, math.min(#weak, 6) do
			print("UiLook:   weak " .. weak[i])
		end
	end
	-- S6 (M5 W5, art review M2, the manager's P4): no stud tile under any glyph. Every label drawn on a studded surface has its TextClear patch
	-- over the glyph's rectangle (Kit.studUnderText): the studs stay on the frames, margins and button bodies and the text reads. A label in a
	-- list layout that cannot take a patch counts as bare too.
	local bare = {}
	for _, n in ipairs(a.underText or {}) do
		table.insert(bare, n)
	end
	for _, n in ipairs(a.layoutSkipped or {}) do
		table.insert(bare, n .. " (list layout)")
	end
	check(#bare == 0, tag .. ": S6 REL-UI-1 every glyph stands straight on the studs and reads (" .. (a.underPatched or 0) .. " of " .. (a.underChecked or 0) .. ")", bare[1] and (bare[1] .. " (" .. #bare .. " failing)"))
	for i = 1, math.min(#bare, 6) do
		print("UiLook:   bare " .. bare[i])
	end
	stats.minAlpha = math.min(stats.minAlpha or 1, a.minAlpha or 1)
	stats.minTile = math.min(stats.minTile or math.huge, a.minTilePx or math.huge)
	-- S4
	local au = Kit.audit(tree)
	check(#au.smallText == 0, tag .. ": S4 no text under 14 px (" .. au.texts .. " looked at)", au.smallText[1] and (au.smallText[1].name .. (" %.1f px"):format(au.smallText[1].px)))
	if touch then
		check(#au.smallTarget == 0, tag .. ": S4 every touch target 44 px (" .. au.targets .. ")", au.smallTarget[1] and (au.smallTarget[1].name .. (" %.0fx%.0f"):format(au.smallTarget[1].w, au.smallTarget[1].h)))
	end
	-- S5
	local worst, worstName = math.huge, nil
	local outlinedBad = nil
	for _, d in ipairs(tree:GetDescendants()) do
		if d:IsA("TextLabel") and d.Text ~= "" and shown(d, tree) then
			local stroke = d:FindFirstChild("Outline")
			if stroke and stroke:IsA("UIStroke") then
				if not stroke.Enabled and d.TextColor3 ~= C.ink then
					outlinedBad = outlinedBad or d:GetFullName()
				end
			elseif d.TextColor3 == C.ink then
				local b = backing(d)
				if b then
					local st = b:FindFirstChild("Studs")
					local alpha = st and Kit.studAlpha(st) or 0
					local dark = b.BackgroundColor3:Lerp(Color3.new(0, 0, 0), alpha)
					local r = ratio(C.ink, dark)
					if r < worst then
						worst, worstName = r, d:GetFullName()
					end
				end
			end
		end
	end
	if worst < math.huge then
		check(worst >= 4.5, tag .. ": S5 ink text over the darkest stud pixel >= 4.5:1", ("%.2f at %s"):format(worst, tostring(worstName)))
		stats.minContrast = math.min(stats.minContrast or math.huge, worst)
	end
	check(outlinedBad == nil, tag .. ": S5 light text keeps its ink outline", outlinedBad)
end

local function setup(v)
	Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
	local root = Hud.root()
	Toasts.build(root)
	Hud.tile("shop", N.ui.tiles.shop, 1, function() end)
	Upgrades.build()
	Hud.onOpen("upgrades", Upgrades.open)
	Upgrades._noGamepad = true
	Upgrades._sender = function() end
	Pets.build()
	Settings.build()
	Rebirth.build()
	BagPanel.build()
	task.wait()
	return root
end

for _, g in ipairs(StarterGui:GetChildren()) do
	if g.Name == "HussHud" then g:Destroy() end
end
local ok, err = pcall(function()
	check(Kit.studAlpha ~= nil and Kit.STUD_MIN_ALPHA == 0.30 and U.studTileLayers == 1, "Kit exposes studAlpha and the thresholds (M5 P4: one grid per surface, 0.30)")
	for _, v in ipairs(VPS) do
		stats = {}
		local tag = v.name
		local touch = not v.mouse
		local root = setup(v)
		task.wait(0.15) -- M5 W5: the TextClear patches are placed one deferred step after the text is measured
		-- S3: the slots
		local tiles = root:FindFirstChild("Tiles")
		local names = { "shop", "upgrades", "pets", "rebirth", "settings", "rewards" } -- M5 G2: the BAG tile went (m5-design 10); Rewards took its slot
		for _, n in ipairs(names) do
			-- M6-G1 (changed row): the slots live in two columns since M6 UI-0 (Tiles left, TilesR right): found anywhere under the HUD root
			local t = root:FindFirstChild("Tile_" .. n, true) or (tiles and tiles:FindFirstChild("Tile_" .. n))
			check(t ~= nil, tag .. ": S3 slot " .. n .. " exists")
			if t then
				local face = t:FindFirstChild("Face", true)
				local col = face and face.BackgroundColor3
				-- M3 look review F1: Shop gold, Upgrades green; Pets, Rebirth, Settings and Bag are WHITE stud buttons (never a tier colour or orange)
				local want = ({ shop = C.shopGold, upgrades = C.cashGreen })[n] or C.white
				check(col == want, tag .. ": S3 slot " .. n .. " face is " .. ((want == C.white) and "white" or "its job colour"), col and (paletteName(col) or tostring(col)))
				-- the studs must stay visible on the face (white included): full 2-layer tile, effective alpha at the threshold
				local st = face and face:FindFirstChild("Studs")
				-- M6-G1 (changed row, TEAM CALL UI0-2 / N16 "the button look a bit too much"): the HUD slots carry the QUIET stud tile now; the
				-- studs must still be seen (alpha >= the quiet threshold)
				local minA = Kit.STUD_MIN_ALPHA_QUIET or Kit.STUD_MIN_ALPHA
				check(st ~= nil and st:GetAttribute("Quiet") == true and Kit.studAlpha(st) >= minA, tag .. ": S3 slot " .. n .. " carries the quiet stud tile, seen (alpha >= " .. minA .. ")", st and ("%.2f"):format(Kit.studAlpha(st)) or "no Studs")
				local icon = face and face:FindFirstChild("Icon")
				local iconOk = icon == nil or icon:IsA("ImageLabel")
				check(iconOk, tag .. ": S3 slot " .. n .. " has no stand-in square on its face")
				local label = t:FindFirstChild("Label")
				check(label ~= nil and label.Text ~= "" and label.TextBounds.X <= t.AbsoluteSize.X + 1, tag .. ": S3 slot " .. n .. " label fits its cell", label and ("%.0f vs %.0f"):format(label.TextBounds.X, t.AbsoluteSize.X))
			end
		end
		auditTree(tag .. " HUD", root, touch)
		-- each screen
		local screens = {
			{ "Upgrades", function() Upgrades.onProfile({ cash = 1240 }); Hud.open("upgrades") end, "Modal_Upgrades" },
			{ "Pets", function() Pets.onState({ owned = { "pet_power" }, shown = { "pet_power" } }); Pets.open() end, "Modal_Pets" },
			{ "Settings", function() Settings.open() end, "Modal_Settings" },
			{ "Rebirth", function() Rebirth.open() end, "Modal_Rebirth" },
			{ "Bag", function() BagPanel.open() end, nil },
		}
		for _, s in ipairs(screens) do
			Hud.closeTop()
			local okOpen, e = pcall(s[2])
			task.wait(0.15)
			local f = nil
			if s[3] then
				f = Hud.layer():FindFirstChild(s[3])
			else
				for _, c in ipairs(Hud.layer():GetChildren()) do
					if string.find(c.Name, "^Modal_") then f = c end
				end
			end
			check(okOpen and f ~= nil, tag .. ": " .. s[1] .. " opens", e)
			if f then
				auditTree(tag .. " " .. s[1], f, touch)
				if s[1] == "Settings" then
					local sh = f:FindFirstChild("Toggle_shake", true)
					local rm = f:FindFirstChild("Toggle_reducedMotion", true)
					check(sh ~= nil and rm ~= nil, tag .. ": Settings has the Screen shake and Reduced motion rows")
				end
			end
		end
		Hud.closeTop()
		print(("UiLook: INFO %s scale %.3f: min stud alpha %.2f, min tile %.1f px on screen, min ink-text contrast %.2f:1"):format(tag, Kit.scale(), stats.minAlpha or -1, stats.minTile or -1, stats.minContrast or -1))
		Hud.destroy()
	end
	-- the Settings toggles call Feel and send the booleans (Settings.values after a toggle)
	do
		setup(VPS[1])
		Settings.open()
		task.wait()
		local f = Hud.layer():FindFirstChild("Modal_Settings")
		local v0 = Settings.values()
		check(f ~= nil and type(v0.shake) == "boolean" and type(v0.reducedMotion) == "boolean", "Settings.values() carries shake and reducedMotion", tostring(v0.shake))
		-- a profile with the two keys sets them (the read-back path once Data saves them)
		Settings.onProfile({ settings = { music = 1, effects = 1, shake = false, reducedMotion = true } })
		local v1 = Settings.values()
		check(v1.shake == false and v1.reducedMotion == true, "Profile.Changed settings.shake / reducedMotion are read back", tostring(v1.shake) .. "/" .. tostring(v1.reducedMotion))
		Settings.onProfile({ settings = { music = 1, effects = 1, shake = true, reducedMotion = false } })
		Hud.destroy()
	end
end)
if not ok then
	failed += 1
	print("UiLook: ERROR " .. tostring(err))
end
pcall(function() Hud.destroy() end)
pcall(function() Upgrades._sender = nil end)
for _, g in ipairs(StarterGui:GetChildren()) do
	if g.Name == "HussHud" then g:Destroy() end
end
print(("UiLook: %d passed, %d failed"):format(passed, failed))
print(failed == 0 and "UiLook: PASS" or "UiLook: FAIL")
