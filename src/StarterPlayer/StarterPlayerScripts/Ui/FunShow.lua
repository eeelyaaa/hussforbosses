--!nonstrict
-- Ui/FunShow (M5-U-1): the test hook HFB_FunShow (client; Shared/TestHooks, team/test-hooks.md). Setting the Workspace attribute plays ONE
-- moment of the fun layer on demand and leaves its last frame up for 3 s, so the orchestrator can look at each primitive on the phone emulator
-- without a real buy or claim. Display only: no remote, no save, no authority. Values:
--   open       a Hud.modal "FunShow" pops in with four staggered rows (open / stagger), closes by itself after 3 s (close pop)
--   press      three Kit.Buttons to press and release (squash, release bounce, hover wobble)
--   gain       six coins fly to the cash tile, the cash count rolls up and the tile bumps
--   spend      the cash plate counts down and shakes (a fall)
--   bump       Power and cash tiles bump (flash, pop, icon wobble)
--   bar        a progress bar fills with the shine and pops full
--   numbers    NOW -> NEXT swaps with a slam; a number rolls with ticks
--   max        the MAX tag with the crown icon slams in with a big burst
--   badge      the "!" badges on UPGRADES and REBIRTH appear and hop together on the 3 s beat; they go after 3 s
--   attention  two claims (60 and 20): only the higher pulses; at 3 s it is released and the other takes over
--   burst      small, buy and big bursts
--   rebirth    the celebration card: star, the multiplier counting up, a blue and white burst
--   reveal     the rarity reveal: a grey square shakes, then the boss slams in on its tier colour
--   celebrate  the generic reward card
--   toast      an info toast and a warning toast
--   reduced    switches Reduced motion on for 6 s (then back): run any other value in that window to see the still versions
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared:WaitForChild("Skin"))
local TestHooks = require(Shared:WaitForChild("TestHooks"))
local FUN = require(Shared:WaitForChild("Config")).UiFun
local C, TY = Skin.Tokens.colors, Skin.Tokens.type

local FunShow = {}
local demo = nil
local started = false

local function clearDemo()
	if demo then
		demo:Destroy()
		demo = nil
	end
end

local function holder(Hud)
	clearDemo()
	local root = Hud.root()
	if not root then
		return nil
	end
	demo = Instance.new("Frame")
	demo.Name = "FunShowDemo"
	demo.BackgroundTransparency = 1
	demo.Size = UDim2.fromScale(1, 1)
	demo.ZIndex = 80
	demo.Parent = root
	task.delay(3.5, function()
		if demo and demo.Parent then
			clearDemo()
		end
	end)
	return demo
end

local function centre(root: GuiObject): Vector2
	return Vector2.new(root.AbsoluteSize.X / Kit.scale() / 2, root.AbsoluteSize.Y / Kit.scale() / 2)
end

function FunShow.play(Hud, what: string)
	local root = Hud.root()
	if not root then
		return
	end
	local Counters = Hud.counters
	if what == "reduced" then
		Kit.setReduced(true)
		task.delay(6, function()
			Kit.setReduced(false)
			Kit.setReduced(nil :: any)
		end)
		return
	elseif what == "open" then
		local m = Hud.modal("FunShow", { title = "FUN LAYER", width = 480 })
		m.open(function(body)
			for i = 1, 4 do
				local w = Kit.Well(body, { name = "Well" .. i, size = UDim2.new(1, 0, 0, 44), position = UDim2.fromOffset(0, (i - 1) * 52) })
				Kit.Text(w, { text = "ROW " .. i, size = TY.name, color = C.ink, plain = true })
			end
			return 4 * 52
		end)
		task.delay(3, function()
			m.close()
		end)
	elseif what == "press" then
		local h = holder(Hud)
		for i, label in ipairs({ "PRESS", "ME", "TOO" }) do
			local b = Kit.Button(h, { text = label, fill = if i == 2 then C.cashGreen else C.white, ink = i ~= 2, size = UDim2.fromOffset(140, 52), position = UDim2.new(0.5, (i - 2) * 170, 0.5, 0), anchor = Vector2.new(0.5, 0.5) })
			b.onActivated(function() end)
		end
	elseif what == "gain" then
		local parts = Counters.parts()
		if parts then
			Kit.fly(root, {
				icon = "cash",
				from = centre(root) + Vector2.new(0, 60),
				to = parts.cashPlate,
				count = FUN.COUNTER.FLY_COUNT,
				onLand = function()
					Counters.setCash((parts.cash or 0) + 5000)
				end,
			})
		end
	elseif what == "spend" then
		local parts = Counters.parts()
		if parts then
			Counters.setCash(math.max(0, (parts.cash or 0) - 150))
		end
	elseif what == "bump" then
		local parts = Counters.parts()
		if parts then
			Kit.bump(parts.powerPlate, true)
			Kit.bump(parts.cashPlate)
		end
	elseif what == "bar" then
		local h = holder(Hud)
		local bar = Kit.ProgressBar(h, { size = UDim2.fromOffset(300, 24), position = UDim2.new(0.5, 0, 0.5, 0), value = 0.1, text = "POWER 94 / 100", textSize = 18 })
		bar.frame.AnchorPoint = Vector2.new(0.5, 0.5)
		task.delay(0.4, function()
			bar.set(0.7, nil, true)
		end)
		task.delay(1.4, function()
			bar.set(1, "POWER 100 / 100", true)
		end)
	elseif what == "numbers" then
		local h = holder(Hud)
		local well = Kit.Well(h, { size = UDim2.fromOffset(260, 100), position = UDim2.new(0.5, 0, 0.5, 0), anchor = Vector2.new(0.5, 0.5) })
		local nn = Kit.nowNext(well, { now = "x1.00", next = "x1.35", color = C.hussRed, position = UDim2.fromOffset(16, 8) })
		local big = Kit.Text(well, { text = "0", size = FUN.TYPE.hero, color = C.cashGreen, position = UDim2.fromOffset(0, 48), sizeU = UDim2.new(1, 0, 0, 44) })
		task.delay(0.5, function()
			nn.set("x1.35", "x1.70", true)
			Kit.countTo(big, 0, 123456, { tick = true, dur = 0.8 })
		end)
	elseif what == "max" then
		local h = holder(Hud)
		local plate = Kit.Plate(h, { size = UDim2.fromOffset(180, 70), position = UDim2.new(0.5, 0, 0.5, 0), anchor = Vector2.new(0.5, 0.5), textWell = true, fill = C.white })
		local tag, label = Kit.Tag(plate, { name = "MaxTag", text = "MAX", fill = C.plateBlue, textColor = C.white, size = 18, height = 40, position = UDim2.fromOffset(24, 15) })
		Kit.outlineLabel(label)
		Kit.tilt(tag, -4)
		local crown = Kit.Icon(plate, "crown", { name = "Crown", size = 32, position = UDim2.fromOffset(10, 4) })
		crown.ZIndex = 6
		Kit.tilt(crown, -12)
		Kit.emitSound("stamp", tag)
		Kit.slam(tag)
		Kit.burst(h, Kit.toDesign(h, plate), { count = "big", colors = { C.plateBlue, C.white }, spread = 90 })
	elseif what == "badge" then
		Hud.badge("upgrades", "!", C.hussRed, false)
		Hud.badge("rebirth", "!", C.hussRed, false)
		task.delay(3.2, function()
			Hud.badge("upgrades", nil)
			Hud.badge("rebirth", nil)
		end)
	elseif what == "attention" then
		local h = holder(Hud)
		local a = Kit.Button(h, { text = "HERO", fill = C.cashGreen, size = UDim2.fromOffset(140, 52), position = UDim2.new(0.5, -90, 0.5, 0), anchor = Vector2.new(0.5, 0.5) })
		local b = Kit.Button(h, { text = "RING", fill = C.white, ink = true, size = UDim2.fromOffset(140, 52), position = UDim2.new(0.5, 90, 0.5, 0), anchor = Vector2.new(0.5, 0.5) })
		local ra = Kit.attention(a.root, 60)
		Kit.attention(b.root, 20)
		task.delay(3, ra)
	elseif what == "burst" then
		local h = holder(Hud)
		local c = centre(h)
		Kit.burst(h, c + Vector2.new(-200, 0), { count = "small", colors = { C.cashGreen, C.white } })
		Kit.burst(h, c, { count = "buy", colors = { C.hussRed, C.white } })
		Kit.burst(h, c + Vector2.new(200, 0), { count = "big", colors = { C.plateBlue, C.white }, spread = 90 })
	elseif what == "rebirth" then
		Kit.celebrate({ ribbon = "REBIRTH 1!", title = "YOU GOT", icon = if FUN.REBIRTH.STAR then "rebirthStar" else "rebirth", big = 2, bigFrom = 1, fmt = function(n) return string.format("x%.1f", n) end, bigDur = 0.8, bigColor = C.hussRed, sub = "Power on every huss", hold = 3.0, burst = { colors = { C.plateBlue, C.white } } })
	elseif what == "reveal" then
		Kit.celebrate({ ribbon = "NEW!", title = "EPIC BOSS", portrait = "portraitZ3T3", fill = C.tier[3], big = "EPIC", bigColor = C.tier[3], sub = "$40/s", reveal = true, hold = 2.6, burst = { colors = { C.tier[3], C.white } } })
	elseif what == "celebrate" then
		Kit.celebrate({ ribbon = "GOT IT!", title = "CASH PACK", icon = "cashPackLarge", big = 50000, bigColor = C.cashGreen, sub = "added to your cash", burst = { colors = { C.shopGold, C.white } } })
	elseif what == "toast" then
		local ok, Toasts = pcall(require, script.Parent.Toasts)
		if ok then
			Toasts.show("Nice one!", "info")
			task.delay(0.4, function()
				Toasts.show("Can't do that yet.", "warn")
			end)
		end
	end
end

function FunShow.start(Hud)
	if started then
		return
	end
	started = true
	local function run()
		local v = TestHooks.get("FunShow")
		if type(v) == "string" and v ~= "" then
			FunShow.play(Hud, v)
		end
	end
	workspace:GetAttributeChangedSignal("HFB_FunShow"):Connect(run)
	run()
end

return FunShow
