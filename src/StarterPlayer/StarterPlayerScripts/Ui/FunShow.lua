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
-- M5 UF-1 / UF-2 (the screens' own moments, through the same code the real events use; ScreenFun and the screens):
--   upgrade    opens Upgrades and answers a Walk buy: coins drain to the button, burst at the block, the pip pops, NOW -> NEXT swaps, "LV" slams
--   equip      opens Pets with two pets owned and answers a follow: the picture slams, a burst, the sticker hops
--   grant      the GOT IT! card of a cash pack (then six coins fly to the cash tile)
--   chip       the boost chips: a blue "13m" under Power and an orange "1m" under cash (cleared after 6 s)
--   ring       the Huss button's breathing ring for 5 s (bag mode), then the button goes back to its mode
--   shop       opens the Shop (featured banner, big icons, amount stickers)
--   revealspin the rarity reveal as a Lucky Spin result shows it (Rare, 2.6 s)
--   reduced    switches Reduced motion on for 6 s (then back): run any other value in that window to see the still versions
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared:WaitForChild("Skin"))
local TestHooks = require(Shared:WaitForChild("TestHooks"))
local Config = require(Shared:WaitForChild("Config"))
local FUN = Config.UiFun
local ScreenFun = require(script.Parent.ScreenFun)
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
					Counters.setCash((parts.cash or 0) + Config.Shop.STARTER_CASH) -- REL75-SP-1: the Starter Pack grant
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
		ScreenFun.rebirthMoment(1, 1, 2)
	elseif what == "reveal" then
		ScreenFun.reveal("z3_t4")
	elseif what == "revealspin" then
		ScreenFun.reveal("z2_t3", { hold = Config.UiScreens.REVEAL.SPIN_HOLD })
	elseif what == "celebrate" or what == "grant" then
		ScreenFun.grantCard({ icon = "cashPackLarge", title = Skin.Names.products.product_cash_large, cash = 50000 })
	elseif what == "chip" then
		local now = workspace:GetServerTimeNow()
		Counters.setBoostState({ timed = { power2x = { endsAt = now + 754, left = 754 }, income2x = { endsAt = now + 50, left = 50 } }, nowUnix = now })
		task.delay(6, function()
			Counters.setBoostState(nil)
		end)
	elseif what == "ring" then
		local hb = Hud.huss
		local parts = hb.parts()
		if parts then
			local prev = parts.mode
			hb.setMode("bag")
			task.delay(5, function()
				if hb.parts() then
					hb.setMode(prev)
				end
			end)
		end
	elseif what == "shop" then
		Hud.open("shop")
	elseif what == "upgrade" then
		local Upgrades = require(script.Parent.Upgrades)
		Hud.open("upgrades")
		task.delay(0.9, function()
			local lv = Upgrades.parts().state.levels
			Upgrades.onResult({ track = "walk", ok = true, level = (lv.walk or 1) + 1 })
		end)
	elseif what == "equip" then
		local Pets = require(script.Parent.Pets)
		Pets._setSendFn(function() end)
		Pets.onState({ owned = { "pet_power", "pet_cash" }, shown = {} })
		Pets.open()
		task.delay(0.9, function()
			Pets.toggle("pet_power")
			Pets.onResult({ ok = true, shown = { "pet_power" } })
		end)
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
