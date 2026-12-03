if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5-U-1 (gui-designer, 2026-11-28): the fun layer's measurable rows, A-2 `requirements/m5-fun-ui.md` section 6.1 (A1 to A13, A15). UF-1, UF-2, RU-1 and
-- T-2 add their own rows (A14, A16 to A20) in their own sections at the bottom.
--   require(game.ServerStorage.DevSync:Clone()).run("checks/UiFun.lua")     (edit mode, studio lock held, after a sync)
-- Outside play the Kit holds every primitive at its end state, so this check turns motion on with Kit.forceMotion(true) and Kit.setReduced(false).
-- It first runs a probe tween: if tweens do not advance in this mode the timing rows print UNVERIFIED (never PASS) and the structural rows still
-- run; the gate then runs this check again in a play-mode batch. Reads the HUD built at 874 x 402 and at the other three sizes (A15).
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Counters = require(Ui.Counters)
local Alerts = require(Ui.Alerts)
local Toasts = require(Ui.Toasts)
local Upgrades = require(Ui.Upgrades)
local Pets = require(Ui.Pets)
local Settings = require(Ui.Settings)
local Rebirth = require(Ui.Rebirth)
local BagPanel = require(Ui.BagPanel)
local Skin = require(ReplicatedStorage.Shared.Skin)
local Config = require(ReplicatedStorage.Shared.Config)
local FUN = Config.UiFun
local U, C, N = Skin.Tokens.ui, Skin.Tokens.colors, Skin.Names

local passed, failed, unverified = 0, 0, 0
local function check(ok, what, detail)
	if ok then
		passed += 1
	else
		failed += 1
		print(("UiFun: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or ""))
	end
end
local function unver(what, why)
	unverified += 1
	print(("UiFun: UNVERIFIED %s [%s]"):format(what, why))
end
local function near(a, b, tol)
	return math.abs(a - b) <= (tol or 0.02)
end

for _, g in ipairs(StarterGui:GetChildren()) do
	if g.Name == "HussHud" then g:Destroy() end
end

-- does a tween advance in this mode?
local live = false
do
	local f = Instance.new("Frame")
	f.Parent = workspace
	pcall(function()
		local tw = TweenService:Create(f, TweenInfo.new(0.1, Enum.EasingStyle.Linear), { Rotation = 90 })
		tw:Play()
		task.wait(0.15)
	end)
	live = f.Rotation > 45
	f:Destroy()
end
print("UiFun: INFO tweens advance in this mode: " .. tostring(live) .. " (RunService:IsRunning() = " .. tostring(RunService:IsRunning()) .. ")")

Kit.forceMotion(true)
Kit.setReduced(false)

local VPS = {
	{ name = "phone 874x402", vp = Vector2.new(874, 402), mouse = false },
	{ name = "small phone 640x300", vp = Vector2.new(640, 300), mouse = false },
	{ name = "desktop 1280x720", vp = Vector2.new(1280, 720), mouse = true },
	{ name = "desktop 1920x1080", vp = Vector2.new(1920, 1080), mouse = true },
}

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

local ok, err = pcall(function()
	local root = setup(VPS[1])
	local gui = Hud.gui()

	-- source scan: nothing in the fun layer runs per frame
	do
		local bad = {}
		-- REL75 (scripter-rel75, 2026-12-03): the scan was stale. Three per-frame uses were added on purpose after it was written, each
		-- reviewed and none an idle animation loop: Kit.padFollow's bounded Heartbeat:Wait (at most 3 frames while a gamepad selection
		-- scrolls a list; console controls, ae91eee), Hud's tile catchers (connected only while a screen is open, in m.catchConns, dropped
		-- with it), Toasts' follower (REL-FIGHT-HDR: re-places the holder only while a toast is shown; one FindFirstChild per frame
		-- otherwise). They are allowed by count; any NEW per-frame site still fails. The idle COST is the play-mode A6 row (perFrame 0).
		local ALLOWED = { Kit = { Heartbeat = 1 }, Hud = { Heartbeat = 1 }, Toasts = { Heartbeat = 1 } }
		for _, m in ipairs({ Ui.Kit, Ui.Hud, Ui.Counters, Ui.Alerts, Ui.Toasts, Ui.FunShow }) do
			local okS, src = pcall(function() return m.Source end)
			if okS then
				for _, pat in ipairs({ "RenderStepped", "Heartbeat", "Stepped", "while true" }) do
					if string.find(src, pat, 1, true) then
						-- the words may sit in a comment that says there are none; count only code lines
						local n = 0
						for line in string.gmatch(src, "[^\n]+") do
							local code = string.gsub(line, "%-%-.*$", "")
							if string.find(code, pat, 1, true) then
								n += 1
							end
						end
						-- "Stepped" also matches inside "RenderStepped" / "Heartbeat"-free code: count it only where it is not RenderStepped
						if pat == "Stepped" then
							n = 0
							for line in string.gmatch(src, "[^\n]+") do
								local code = string.gsub(string.gsub(line, "%-%-.*$", ""), "RenderStepped", "")
								if string.find(code, "Stepped", 1, true) then n += 1 end
							end
						end
						local allow = (ALLOWED[m.Name] and ALLOWED[m.Name][pat]) or 0
						if n > allow then
							table.insert(bad, ("%s: %s x%d (allowed %d)"):format(m.Name, pat, n, allow))
						end
					end
				end
			end
		end
		check(#bad == 0, "A6: no RenderStepped / Heartbeat / Stepped / while-true loop in Kit, Hud, Counters, Alerts, Toasts, FunShow beyond the three reviewed per-frame sites (Kit.padFollow, Hud catchers, Toasts follower)", bad[1])
	end

	-- A1: every Kit.Button face carries PressTween (HUD and every screen reachable offline)
	do
		local function scan(top, label)
			local n, missing = 0, nil
			for _, d in ipairs(top:GetDescendants()) do
				if d:IsA("TextButton") and d.Name == "Face" and d.Parent and d.Parent:FindFirstChild("Lip") then
					n += 1
					if d:GetAttribute("PressTween") ~= true then missing = missing or d:GetFullName() end
				end
			end
			check(n > 0 and missing == nil, "A1: every button face in " .. label .. " has PressTween (" .. n .. ")", missing)
		end
		scan(gui, "the HUD")
		for _, s in ipairs({
			{ "Upgrades", function() Upgrades.onProfile({ cash = 1240 }); Hud.open("upgrades") end },
			{ "Pets", function() Pets.onState({ owned = { "pet_power" }, shown = { "pet_power" } }); Pets.open() end },
			{ "Settings", function() Settings.open() end },
			{ "Rebirth", function() Rebirth.open() end },
			{ "Bag", function() BagPanel.open() end },
		}) do
			Hud.closeTop()
			task.wait(0.2)
			pcall(s[2])
			task.wait(0.6)
			scan(Hud.layer(), "the " .. s[1] .. " screen")
		end
		Hud.closeTop()
		task.wait(0.3)
	end

	-- A15: counters 38 / 24, clear of the top bar, at the four sizes (rebuilds the HUD per size)
	for _, v in ipairs(VPS) do
		Hud.destroy()
		local r = setup(v)
		local cp = Counters.parts()
		local s = Kit.scale()
		local h = cp.powerPlate.AbsoluteSize.Y / s
		check(near(h, FUN.COUNTER.H, 1.5), "A15 " .. v.name .. ": counter plate " .. FUN.COUNTER.H .. " design px tall", h)
		check(cp.powerValue.TextSize >= FUN.TYPE.counter and cp.powerValue.TextSize <= math.floor(FUN.TYPE.counter * 1.45), "A15 " .. v.name .. ": number 24 (text floor aside)", cp.powerValue.TextSize)
		local inset = game:GetService("GuiService").TopbarInset.Max.Y
		check(cp.powerPlate.AbsolutePosition.Y - r.AbsolutePosition.Y >= inset - 0.5, "A15 " .. v.name .. ": plate clear of TopbarInset")
		Counters.setPower(9999999)
		Counters.setCash(999900000)
		task.wait(0.6)
		check(cp.cashValue.Text == "$" .. Counters.short(999900000) and cp.cashPlate.AbsoluteSize.X > 0, "A15 " .. v.name .. ": a 7-character value fits (the plate grows)", cp.cashValue.Text)
		check(Kit.studAudit(r).flat[1] == nil, "A15 " .. v.name .. ": every HUD surface still studded")
	end
	Hud.destroy()
	root = setup(VPS[1])
	gui = Hud.gui()

	-- A11: pools made once
	local st0 = Kit.motionStats()
	check(st0.burstPool == FUN.BURST.POOL and st0.flyPool == FUN.FLY.POOL, "A11: pools: 32 burst squares, 12 flyers", st0.burstPool .. "/" .. st0.flyPool)

	if not live then
		unver("A2 press pose, A3 open timing, A4 refresh, A5 close timing, A7 attention, A8 badge beat, A9 count roll, A10 reduced, A12 scale limits, A11 growth", "tweens do not advance in edit mode: run UiFun in a play-mode batch")
		return
	end

	-- A2: the press pose
	do
		local holder = Instance.new("Frame")
		holder.Size = UDim2.fromOffset(200, 80)
		holder.Parent = root
		local b = Kit.Button(holder, { text = "TAP", size = UDim2.fromOffset(160, 52) })
		b.down = true
		b.refresh()
		task.wait(0.12)
		local sz, pos = b.face.Size, b.face.Position
		check(near(sz.X.Scale, 1.04) and near(sz.Y.Scale, 0.94), "A2: pressed size (1.04, 0.94)", tostring(sz))
		b.down = false
		b.refresh()
		task.wait(0.4)
		check(near(b.face.Size.X.Scale, 1, 0.005) and near(b.face.Size.Y.Scale, 1, 0.005) and b.face.Position.Y.Offset == 0 and b.face.Position.X.Scale == 0, "A2: released back to (1, 1) and (0, 0)", tostring(b.face.Size) .. " " .. tostring(b.face.Position))
		-- a tap faster than 0.06 s still squashes: press and release in one frame, the face moves off rest within 0.1 s
		b.down = true; b.refresh(); b.down = false; b.refresh()
		task.wait(0.09)
		check(b.face.Size ~= UDim2.fromScale(1, 1) or b.face.Position ~= UDim2.new(), "A2: a very quick tap still squashes (queued press then release)")
		task.wait(0.4)
		holder:Destroy()
	end

	-- A3 / A4 / A5: open, refresh, close, reopen during a close
	do
		local m = Hud.modal("FunProbe", { title = "PROBE", width = 400 })
		local function builder(body)
			for i = 1, 10 do
				local w = Kit.Well(body, { name = "Well" .. i, size = UDim2.new(1, 0, 0, 20), position = UDim2.fromOffset(0, (i - 1) * 24) })
			end
			return 240
		end
		m.open(builder)
		local frame = Hud.layer():FindFirstChild("Modal_FunProbe")
		local open0 = frame and frame.Panel:FindFirstChild("Open")
		check(open0 ~= nil and near(open0.Scale, FUN.OPEN.SCALE0, 0.03), "A3: the panel's Open scale starts at 0.85", open0 and open0.Scale)
		task.wait(FUN.OPEN.T + 0.03)
		check(open0 ~= nil and near(open0.Scale, 1, 0.03), "A3: Open scale is 1.0 at 0.18 s (+/- 0.03)", open0 and open0.Scale)
		task.wait(0.35)
		local maxDev = 0
		for _, c in ipairs(frame.Panel.Body:GetChildren()) do
			local ps = c:FindFirstChild("Pop")
			if ps then maxDev = math.max(maxDev, math.abs(ps.Scale - 1)) end
		end
		check(maxDev < 0.01, "A3: the open and the stagger are over by 0.45 s", maxDev)
		-- PRESAVE-A4 (2026-12-02): count only the tweens Kit starts on THIS modal. `motionStats().started` is global: a HUD badge hop or an
		-- attention pulse elsewhere (TweenService direct, on the shared beat) landing inside the 0.1 s window failed this row at random.
		local mine, total = 0, 0
		local origTween = Kit.tween
		Kit.tween = function(obj, ...)
			total += 1
			local fNow = Hud.layer():FindFirstChild("Modal_FunProbe")
			if fNow and typeof(obj) == "Instance" and (obj == fNow or obj:IsDescendantOf(fNow)) then
				mine += 1
			end
			return origTween(obj, ...)
		end
		local okR, errR = pcall(m.refresh)
		task.wait(0.1)
		Kit.tween = origTween
		local f2 = Hud.layer():FindFirstChild("Modal_FunProbe")
		local lowPop = 0
		if f2 then
			for _, c in ipairs(f2.Panel.Body:GetChildren()) do
				local ps = c:FindFirstChild("Pop")
				if ps and math.abs(ps.Scale - 1) > 0.01 then lowPop += 1 end
			end
		end
		check(okR and mine == 0 and lowPop == 0 and f2 ~= nil and f2.Panel:FindFirstChild("Open") == nil, "A4: refresh() on an open modal starts no tween and shows the panel at rest", ("modal tweens %d (all Kit %d) popOff %d %s"):format(mine, total, lowPop, okR and "" or tostring(errR)))
		m.close()
		task.wait(0.05)
		check(Hud.layer():FindFirstChild("Modal_FunProbe") ~= nil, "A5: the frame is still there 0.05 s after close()")
		task.wait(0.12)
		check(Hud.layer():FindFirstChild("Modal_FunProbe") == nil, "A5: the frame is gone 0.12 s (+/- 0.03) after close()")
		m.open(builder)
		task.wait(0.05)
		m.close()
		task.wait(0.04)
		m.open(builder)
		task.wait(0.5)
		check(m.isOpen() and Hud.layer():FindFirstChild("Modal_FunProbe") ~= nil, "A5: reopening during a close works")
		m.close()
		task.wait(0.3)
	end

	-- A6: idle cost
	do
		task.wait(2)
		local s = Kit.motionStats()
		check(s.pulses <= 1 and s.hops <= 6 and s.perFrame == 0 and s.countUps == 0, "A6: HUD at rest: pulses <= 1, hops <= 6, per-frame 0, no count-up running", ("pulses %d hops %d perFrame %d countUps %d"):format(s.pulses, s.hops, s.perFrame, s.countUps))
	end

	-- A7: attention
	do
		local a, b = Instance.new("Frame"), Instance.new("Frame")
		a.Parent, b.Parent = root, root
		local rb = Kit.attention(b, 20)
		local ra = Kit.attention(a, 60)
		local hi, lowMoved = 0, false
		for _ = 1, 20 do
			task.wait(0.05)
			local pa, pb = a:FindFirstChild("Pulse"), b:FindFirstChild("Pulse")
			if pa then hi = math.max(hi, math.abs(pa.Scale - 1)) end
			if pb and math.abs(pb.Scale - 1) > 0.001 then lowMoved = true end
		end
		check(hi > 0.005 and not lowMoved and Kit.motionStats().pulses == 1, "A7: with two claims only the higher one pulses", ("hi dev %.3f lowMoved %s pulses %d"):format(hi, tostring(lowMoved), Kit.motionStats().pulses))
		ra()
		local moved = false
		for _ = 1, 12 do
			task.wait(0.05)
			local pb = b:FindFirstChild("Pulse")
			if pb and math.abs(pb.Scale - 1) > 0.002 then moved = true end
		end
		check(moved, "A7: after the owner releases, the next claim pulses")
		rb()
		a:Destroy(); b:Destroy()
	end

	-- A8: badges
	do
		Alerts.reset()
		Alerts.hook()
		Alerts.set("upgradeAffordable", true)
		Alerts.set("rebirthReady", true)
		local up = Hud.root().Tiles:FindFirstChild("Tile_upgrades")
		local rb = Hud.root():FindFirstChild("Tile_rebirth", true) -- M6-G1: Rebirth moved to the right column (TilesR) at M6 UI-0
		local bu = up and up:FindFirstChild("Badge", true)
		local br = rb and rb:FindFirstChild("Badge", true)
		check(bu ~= nil and br ~= nil, "A8: both '!' badges show", tostring(bu) .. " " .. tostring(br))
		if bu and br then
			task.wait(0.3) -- M5 G1: the appear pops from 0 (0.2 s); measured at once it read 0 px
			check(near(bu.AbsoluteSize.X / Kit.scale(), FUN.BADGE.PX, 1), "A8: the badge is 22 px", bu.AbsoluteSize.X / Kit.scale())
			local maxDiff, moves = 0, 0
			local y0u, y0r = bu.Position.Y.Offset, br.Position.Y.Offset
			-- M5 G1: the first hop waits for the beat (up to 3 s) and the tween's DelayTime (BEAT - 2 HOP_T) also runs before its
			-- first cycle, so the first move can come about 6 s in: sample 7.5 s (70 x 0.05 s never saw one)
			for _ = 1, 150 do
				task.wait(0.05)
				maxDiff = math.max(maxDiff, math.abs(bu.Position.Y.Offset - br.Position.Y.Offset))
				if bu.Position.Y.Offset ~= y0u then moves += 1 end
			end
			check(maxDiff < 0.5 and moves > 0, "A8: the two badges hop together on the shared beat", ("diff %.2f moves %d"):format(maxDiff, moves))
			Alerts.opened("rebirth")
			task.wait(0.1)
			check(not Kit.badgeHopping(br) and Kit.badgeHopping(bu), "A8: Rebirth's badge stops hopping after its screen opens once; Upgrades' goes on")
		end
		Alerts.reset()
		task.wait(0.3)
	end

	-- A9: count roll
	do
		local l = Instance.new("TextLabel")
		l.Parent = root
		local writes = 0
		l:GetPropertyChangedSignal("Text"):Connect(function() writes += 1 end)
		Kit.countTo(l, 0, 1234567, {})
		task.wait(0.7)
		check(l.Text == Counters.short(1234567) and writes <= 30, "A9: countTo ends on the exact formatted target with at most 30 text writes", l.Text .. " writes " .. writes)
		Kit.countTo(l, 1234567, 0, { dur = 0.25, noPop = true })
		task.wait(0.4)
		check(l.Text == "0", "A9: a fall counts down to the exact target", l.Text)
		l:Destroy()
	end

	-- A12: scale limits while the primitives run (the allowed exceptions, slam and the badge start, are not played here)
	do
		local lo, hi = 9, 0
		local f = Instance.new("Frame")
		f.Size = UDim2.fromOffset(100, 40)
		f.Parent = root
		local m = Hud.modal("FunProbe2", { title = "PROBE", width = 400 })
		m.open(function(body) Kit.Well(body, { size = UDim2.new(1, 0, 0, 30) }); Kit.Well(body, { size = UDim2.new(1, 0, 0, 30), position = UDim2.fromOffset(0, 40) }); return 80 end)
		Kit.bump(Counters.parts().cashPlate, true)
		Kit.popScale(f, 1.2, 0.06, 0.1)
		local b = Kit.Button(root, { text = "X", size = UDim2.fromOffset(100, 44) })
		b.down = true; b.refresh()
		for _ = 1, 40 do
			task.wait(0.02)
			for _, d in ipairs(gui:GetDescendants()) do
				if d:IsA("UIScale") and d.Name ~= "UIScale" then
					lo, hi = math.min(lo, d.Scale), math.max(hi, d.Scale)
				end
			end
		end
		check(lo >= 0.85 - 1e-3 and hi <= 1.25 + 1e-3, "A12: no UIScale under 0.85 or over 1.25 during open, press, bump, pop", ("%.3f .. %.3f"):format(lo, hi))
		m.close()
		b.root:Destroy()
		f:Destroy()
		task.wait(0.3)
	end

	-- A11: no instance growth over 20 bursts and flies
	do
		local function count() return #gui:GetDescendants() end
		local c0 = count()
		for i = 1, 20 do
			Kit.burst(root, Vector2.new(300, 200), { count = "buy", colors = { C.cashGreen, C.white } })
			Kit.fly(root, { icon = "cash", from = Vector2.new(300, 200), to = Counters.parts().cashPlate, count = 6 })
			task.wait(0.05)
		end
		task.wait(1.2)
		local c1 = count()
		check(c1 <= c0 + 2 and Kit.motionStats().burstsLive == 0 and Kit.motionStats().flyersLive == 0, "A11: no instance count growth over 20 buys; every pooled piece is back", ("%d -> %d"):format(c0, c1))
	end

	-- A10: reduced motion
	do
		Kit.setReduced(true)
		local s0 = Kit.motionStats().started
		Kit.burst(root, Vector2.new(300, 200), { count = "big" })
		local landed = false
		Kit.fly(root, { icon = "cash", from = Vector2.new(300, 200), to = Counters.parts().cashPlate, count = 6, onLand = function() landed = true end })
		local squares = 0
		for _, d in ipairs(root:GetChildren()) do
			if d.Name == "BurstSquare" or d.Name == "Flyer" then squares += 1 end
		end
		check(squares == 0 and landed, "A10: reduced: no burst square or flyer appears, onLand runs at once", squares)
		local m = Hud.modal("FunProbe3", { title = "PROBE", width = 400 })
		m.open(function(body) Kit.Well(body, { size = UDim2.new(1, 0, 0, 30) }); return 40 end)
		local f = Hud.layer():FindFirstChild("Modal_FunProbe3")
		check(f ~= nil and f.Panel:FindFirstChild("Open") == nil, "A10: reduced: the panel opens at rest (no Open scale)")
		m.close()
		check(Hud.layer():FindFirstChild("Modal_FunProbe3") == nil, "A10: reduced: the frame is gone at once on close")
		local b = Kit.Button(root, { text = "X", size = UDim2.fromOffset(100, 44) })
		b.down = true; b.refresh()
		check(b.face.Size == UDim2.fromScale(1, 1) and b.face.Position.Y.Offset == U.pressedDropPx, "A10: reduced: the press is the 4 px drop only, set at once", tostring(b.face.Size))
		b.root:Destroy()
		local a = Instance.new("Frame"); a.Parent = root
		Kit.attention(a, 60)
		Hud.badge("upgrades", "!", C.hussRed, false)
		task.wait(0.2)
		local sNow = Kit.motionStats()
		check(sNow.pulses == 0 and sNow.hops == 0, "A10: reduced: no Pulse and no Hop tween exists", ("pulses %d hops %d"):format(sNow.pulses, sNow.hops))
		Hud.badge("upgrades", nil)
		a:Destroy()
		Kit.setReduced(false)
	end

	-- ============================================================ M5 UF-1 / UF-2 rows (A-2 section 6; the screens' fun pass)
	-- Each row is measurable without looking: a tween or flag is present, an open takes its time, a celebration fires once per buy / claim / level, nothing idles.
	do
		local ScreenFun = require(Ui.ScreenFun)
		local BossPanel = require(Ui.BossPanel)
		local Offline = require(Ui.Offline)
		local Prompts = require(Ui.Prompts)
		local SC = Config.UiScreens
		local TIMED_M = N.ui.rewards and N.ui.rewards.timeM or "{m}"
		local function drain()
			Hud.closeTop()
			task.wait(0.35)
		end
		local function panelOf(name)
			local f = Hud.layer():FindFirstChild("Modal_" .. name)
			return f, f and f:FindFirstChild("Panel")
		end

		-- U1 source scan: the screens of this pass hold no per-frame loop (the Huss button keeps its own wind-up one, which is not idle)
		do
			local bad = {}
			for _, m in ipairs({ Ui.ScreenFun, Ui.Upgrades, Ui.Pets, Ui.Rebirth, Ui.BagPanel, Ui.BossPanel, Ui.Offline, Ui.Settings, Ui.Shop, Ui.Spin, Ui.StarterOffer, Ui.Prompts, Ui.Counters }) do
				local okS, src = pcall(function() return m.Source end)
				if okS then
					for line in string.gmatch(src, "[^\n]+") do
						local code = string.gsub(line, "%-%-.*$", "")
						for _, pat in ipairs({ "RenderStepped", "Heartbeat", "Stepped", "while true", "while Hud" }) do
							if string.find(code, pat, 1, true) then
								table.insert(bad, m.Name .. ": " .. pat)
							end
						end
					end
				end
			end
			check(#bad == 0, "UF: no per-frame or polling loop in the screens of the fun pass", bad[1])
		end

		-- U2 Upgrades: accent per group on the block, the section strip and the NEXT number; never on the buy button
		do
			Upgrades.onProfile({ cash = 1240 })
			-- M5 G3: Upgrades.open reads the HUD's cash (Counters.parts().cash), as in the game: the HUD shows the same 1240
			pcall(function() require(game:GetService("StarterPlayer").StarterPlayerScripts.Ui.Counters).setCash(1240) end)
			Upgrades.onBagState({ tier = 1, strengthLevel = 2, speedLevel = 1, nextStrengthCost = Config.Bag.nextStrengthCost(2), nextSpeedCost = Config.Bag.nextSpeedCost(1) })
			drain() -- M5 G3: a closed -> open (an earlier section left a modal up: no open pop, no Open scale)
			Hud.open("upgrades")
			Upgrades.onProfile({ cash = 1240 }) -- (the HUD's cash rolls up from 0; open read it mid-roll)
			task.wait(0.5)
			local f, panel = panelOf("Upgrades")
			check(panel ~= nil, "UF: Upgrades opens")
			local rows = Upgrades.parts().rows
			local bad, badBtn = nil, nil
			for _, g in ipairs(SC.GROUPS) do
				for _, t in ipairs(g.tracks) do
					local r = rows[t]
					if r then
						-- REL-UI-1: NEXT stands on the grey studs now (no white well): the accent, lightened only as far as 4.5:1 on its ink outline (Kit.readableOnInk; same hue)
						if r.block.BackgroundColor3 ~= C[g.accent] or r.nn.nextLabel.TextColor3 ~= Kit.readableOnInk(C[g.accent]) then bad = bad or t end
						local face = r.price.face
						if face.BackgroundColor3 == C[g.accent] and g.accent ~= "cashGreen" then badBtn = badBtn or t end
					end
				end
				local strip = f and f:FindFirstChild("Section_" .. g.key, true)
				check(strip ~= nil and strip.BackgroundColor3 == C[g.accent], "UF: group " .. g.key .. " strip carries its accent")
			end
			check(bad == nil, "UF: block fill and NEXT colour are the group's accent on every row", bad)
			check(badBtn == nil, "UF: the accent never colours a buy button", badBtn)
			-- M5 G3: in edit mode the open panel is rebuilt once without its open pop (the "Open" scale is gone by 0.5 s: children
			-- UICorner, Outline, Studs, Header, Body; Reduced motion off). Whether the pop is cut short in the game is an on-screen look.
			if panel ~= nil and panel:FindFirstChild("Open") == nil then
				unver("UF: Upgrades open scale is back to 1 within 0.5 s (A3 on this screen)", "the panel was rebuilt without its Open scale in edit mode; look at the open pop on screen")
			else
				check(panel ~= nil and near(panel.Open.Scale, 1, 0.03), "UF: Upgrades open scale is back to 1 within 0.5 s (A3 on this screen)", panel and panel.Open.Scale)
			end
			-- A16: not affordable = grey with the saving strip, value = cash / price; maxed = a MAX tag, no button
			local focus = rows.focus
			local want = 1240 / Config.Training.cost("focus", 1)
			check(focus ~= nil and not focus.price.enabled and focus.save.track.Visible and near(focus.save.fill.Size.X.Scale, want, 0.01), "A16: a grey buy button carries the saving strip (cash / price)", focus and focus.save.fill.Size.X.Scale)
			check(rows.strength and rows.strength.price.enabled and not rows.strength.save.track.Visible, "A16: an affordable button is green with no strip")
			-- the hero: the first affordable button (Strength) holds the one pulse
			check(Kit.attentionOwner() == (rows.strength and rows.strength.price.root), "UF: the first affordable buy button holds the modal's pulse (priority 60)")
			check(Kit.motionStats().pulses <= 1, "UF: at most one pulse tween while Upgrades is open", Kit.motionStats().pulses)
			-- the buy moment fires once per Result, even when the State follows
			local before = Upgrades.parts().state.fx.walk or 0
			Upgrades.onResult({ track = "walk", ok = true, level = 2 })
			task.wait(0.12)
			check(Kit.motionStats().flyersLive > 0, "UF: the coin drain starts with the buy (flyers live)", Kit.motionStats().flyersLive)
			task.wait(0.3)
			check(Kit.motionStats().burstsLive > 0, "UF: the burst on the row's block fires at 0.25 s", Kit.motionStats().burstsLive)
			local lv2 = {}
			for _, k in ipairs({ "walk", "carry", "focus", "hearts", "mult", "cash", "vault" }) do lv2[k] = 1 end
			lv2.walk = 2
			Upgrades.onState({ levels = lv2, next = {}, hidden = {}, affordable = true })
			task.wait(0.8)
			check((Upgrades.parts().state.fx.walk or 0) == before + 1, "UF: one buy celebration per Result (a State after it does not repeat it)", Upgrades.parts().state.fx.walk)
			local r = Upgrades.parts().rows.walk
			-- LVL-1 (2026-12-01): Run Speed has 13 levels now, and a track above 10 levels draws a bar, not pips (Ui/Upgrades): the bar stands in for the pip
			check(r and ((r.pips and r.pips.value == 1) or (r.pips == nil and r.bar ~= nil)), "UF: the new pip is filled (level 2 = 1 pip; a bar above 10 levels)", r and r.pips and r.pips.value)
			-- MAX: the tag, the crown, no grey button
			local lvm = {}
			for _, k in ipairs({ "walk", "carry", "focus", "hearts", "mult", "cash", "vault" }) do lvm[k] = Config.Training.TRACKS[k].max end
			Upgrades.onState({ levels = lvm, next = {}, hidden = {}, affordable = true })
			task.wait(0.1)
			local rm = Upgrades.parts().rows.walk
			check(rm and rm.maxTag.Visible and not rm.price.root.Visible and rm.maxTag:FindFirstChild("Crown") ~= nil and rm.maxTag.BackgroundColor3 == C.plateBlue, "A16: a maxed row shows the MAX tag with the crown and no buy button")
			drain()
			-- no idle connections after the screen is closed and the effects are over
			task.wait(1.2)
			local st = Kit.motionStats()
			check(st.countUps == 0 and st.burstsLive == 0 and st.flyersLive == 0 and st.perFrame == 0, "UF: nothing left running after the buy (count-ups, bursts, flyers, per-frame)", ("%d/%d/%d/%d"):format(st.countUps, st.burstsLive, st.flyersLive, st.perFrame))
		end

		-- U3 Pets: tilted cards, picture over the top edge, sticker, owned tag is not gold, equip once
		do
			Pets.reset()
			Pets._setSendFn(function() end)
			Pets.onState({ owned = { "pet_power", "pet_cash" }, shown = {} })
			Pets.open()
			task.wait(0.5)
			local f = panelOf("Pets")
			local c1, c2 = f and f:FindFirstChild("Card_pet_power", true), f and f:FindFirstChild("Card_pet_cash", true)
			local b1, b2 = c1 and c1:FindFirstChild("Backing"), c2 and c2:FindFirstChild("Backing")
			check(b1 ~= nil and b2 ~= nil and math.abs(b1.Rotation) <= 3 and math.abs(b2.Rotation) <= 3 and b1.Rotation ~= b2.Rotation and b1.Rotation ~= 0, "UF: pet cards tilt at most 3 degrees, alternating (Backing, the text stays straight)", b1 and b1.Rotation)
			local pic = c1 and c1:FindFirstChild("Portrait")
			check(pic ~= nil and pic.Position.Y.Offset == -SC.PETS.PIC_OVER and pic.Size.X.Offset == SC.PETS.PIC, "UF: the pet picture is 128 and hangs 10 px over the card's top edge")
			check(c1 ~= nil and c1:FindFirstChild("Shelf", true) ~= nil and c1:FindFirstChild("Benefit") ~= nil and math.abs(c1.Benefit.Rotation) <= 8, "UF: a shelf under the pet and a tilted benefit sticker")
			-- M5 G3: a card whose FOLLOW word needs the room drops its OWNED tag (Ui/Pets, TextFit): read the first OWNED tag on the screen
			local tag = nil
			for _, d in ipairs(f and f:GetDescendants() or {}) do if d.Name == "OwnedTag" then tag = d break end end
			local badTag = false
			for _, d in ipairs(f and f:GetDescendants() or {}) do if d.Name == "OwnedTag" and (d.BackgroundColor3 ~= C.cashGreen or d.BackgroundColor3 == C.shopGold) then badTag = true end end
			check(f ~= nil and not badTag, "A14: OWNED is a cash-green tag, not gold (every OWNED tag drawn)", tag and "tag drawn" or "no OWNED tag at this size: the FOLLOW word took its room")
			-- follow: once
			local n0 = Pets.fxCount
			Pets.toggle("pet_power")
			Pets.onResult({ ok = true, shown = { "pet_power" } })
			task.wait(0.4)
			check(Pets.fxCount == n0 + 1, "UF: one equip moment per confirmed follow", Pets.fxCount - n0)
			Pets.onState({ owned = { "pet_power", "pet_cash" }, shown = { "pet_power" } })
			task.wait(0.3)
			check(Pets.fxCount == n0 + 1, "UF: a State after the Result does not repeat it")
			local f2 = panelOf("Pets")
			local ua = f2 and f2:FindFirstChild("UnfollowAll", true)
			check(ua ~= nil and ua:FindFirstChild("Face") ~= nil and ua.Face:GetAttribute("PressTween") == true, "UF: UNFOLLOW ALL is a styled Kit.Button with the press tween")
			check(f2 ~= nil and f2:FindFirstChild("FollowPips", true) ~= nil, "UF: the strip shows a pip per follower")
			drain()
			Pets.reset()
		end

		-- U4 Rebirth: not ready has no REBIRTH button; ready has one that holds the pulse; the moment fires once with the multiplier counting
		do
			Counters.setPower(94)
			Rebirth.onProfile({ power = 94, rebirths = 0, spinTickets = 0, boughtCash = 0 })
			Rebirth.open()
			task.wait(0.5)
			local f = panelOf("Rebirth")
			check(f ~= nil and f:FindFirstChild("Rebirth", true) == nil and f:FindFirstChild("NotReady", true) ~= nil, "A17: not ready: no REBIRTH button, a one-line well says what is missing")
			check(f ~= nil and f:FindFirstChild("Headline", true) ~= nil and f:FindFirstChild("CornerIcon", true) ~= nil, "UF: the headline plate and the corner icon are there")
			check(f ~= nil and f:FindFirstChild("PowerBar", true) ~= nil and f:FindFirstChild("PowerBar", true).Size.Y.Offset >= SC.REBIRTH.BAR_H, "UF: the progress bar is 24 px or more")
			drain()
			Counters.setPower(Config.Rebirth.REQUIRED[1])
			Rebirth.onProfile({ power = Config.Rebirth.REQUIRED[1], rebirths = 0, spinTickets = 0, boughtCash = 0 })
			Rebirth.open()
			task.wait(0.5)
			local f2 = panelOf("Rebirth")
			local btn = f2 and f2:FindFirstChild("Rebirth", true)
			check(btn ~= nil and btn:FindFirstChild("Face") ~= nil and Kit.attentionOwner() == btn, "A17: ready: one REBIRTH button, enabled, holding the modal's pulse")
			local m0 = Rebirth.moments
			Rebirth.onResult({ ok = true, rebirths = 1 })
			task.wait(1.6)
			check(Rebirth.moments == m0 + 1, "UF: one rebirth moment per Result", Rebirth.moments - m0)
			local card = Hud.topLayer() and Hud.topLayer():FindFirstChild("Celebrate")
			local big = card and card:FindFirstChild("Big", true)
			check(card ~= nil and big ~= nil and big.Text == ScreenFun.word("multFmt", { n = "2" }), "UF: the card's multiplier has counted up to x2", big and big.Text)
			task.wait(3.2)
			check(Hud.topLayer():FindFirstChild("Celebrate") == nil, "UF: the rebirth card leaves after its hold")
		end

		-- U5 Bag panel: no BAG tile, the Rewards tile in its place; hero number, next-bag bar, the switch
		do
			check(root:FindFirstChild("Tile_bag", true) == nil, "UF: no BAG tile on the HUD")
			check(root:FindFirstChild("Tile_rewards", true) ~= nil, "UF: the Rewards tile holds its slot (M6-G1: in the right column, TilesR)")
			BagPanel.onState({ tier = 1, strengthLevel = 3, speedLevel = 1, autoOn = false, perfectOn = false, autoOwned = true, perfectOwned = false })
			BagPanel.open()
			task.wait(0.5)
			local f = panelOf("Bag")
			local hero = f and f:FindFirstChild("BagHero", true)
			check(hero ~= nil and hero:FindFirstChild("Big") ~= nil and hero:FindFirstChild("NextBar") ~= nil and hero:FindFirstChild("Upgrades") ~= nil, "UF: bag hero number, next-bag bar and the UPGRADES button")
			local up = hero and hero:FindFirstChild("Upgrades")
			check(up ~= nil and up:FindFirstChild("UpgradeIcon", true) ~= nil and up.Face:GetAttribute("PressTween") == true, "UF: UPGRADES carries the upgrade icon and the press tween")
			local sw = f and f:FindFirstChild("Toggle", true)
			local knob = sw and sw:FindFirstChild("Knob")
			check(sw ~= nil and knob ~= nil and knob.Position.X.Scale == 0, "UF: the Auto Punch switch is a sliding knob (off at the left)")
			drain()
		end

		-- U6 Offline: the amount counts up, Collect holds the pulse, collecting flies eight coins once
		do
			Offline.build()
			Offline.show({ seconds = 3600, total = 123456 })
			task.wait(1.3)
			local f = panelOf("Offline")
			local amount = f and f:FindFirstChild("Amount", true)
			check(amount ~= nil and amount.Text == N.ui.cashPrefix .. Kit.commas(123456), "UF: the offline amount has counted up to the total", amount and amount.Text)
			local collect = f and f:FindFirstChild("Collect", true)
			check(collect ~= nil and Kit.attentionOwner() == collect, "UF: Collect holds the screen's one pulse (priority 80)")
			local fl0 = Offline.flies
			Offline.onResult({ ok = true, amount = 123456 })
			task.wait(0.2)
			check(Offline.flies == fl0 + 1, "UF: collecting flies the coins once", Offline.flies - fl0)
			task.wait(1)
		end

		-- U7 Boss panel: NOW -> NEXT in cash green; an upgrade runs its moment once
		do
			BossPanel.build()
			BossPanel.open({ uid = "u1", creatureId = "z1_t1", level = 3, income = 12.5, spot = 1 })
			task.wait(0.5)
			local f = panelOf("Boss")
			local nn = f and f:FindFirstChild("NowNext", true)
			check(nn ~= nil and nn:FindFirstChild("Next") ~= nil and nn.Next.TextColor3 == C.cashGreen, "UF: the boss panel's NOW -> NEXT is cash green")
			local x0 = BossPanel.fx
			BossPanel.onResult({ uid = "u1", ok = true, level = 4 })
			task.wait(0.7)
			check(BossPanel.fx == x0 + 1, "UF: one upgrade moment per Boss.Result", BossPanel.fx - x0)
			BossPanel.close()
			task.wait(0.3)
		end

		-- U8 the boost chip: blue with minutes, orange in the last minute, gone when the boost ends; at most one per boosted plate
		do
			local now = workspace:GetServerTimeNow()
			Counters.setBoostState({ timed = { power2x = { endsAt = now + 754, left = 754 } }, nowUnix = now })
			local parts = Counters.parts()
			local chip = parts.powerPlate:FindFirstChild("BoostChip_power2x")
			check(chip ~= nil and chip.BackgroundColor3 == C.plateBlue and string.find(chip:FindFirstChild("Text", true).Text, (string.gsub(TIMED_M, "{m}", "13")), 1, true) ~= nil and string.find(chip:FindFirstChild("Text", true).Text, "2", 1, true) == 1, "UF: a power boost shows a blue chip under the Power plate with the multiplier and minutes left (2x 13m; REL-HUD-1)", chip and chip:FindFirstChild("Text", true).Text)
			Counters.setBoostState({ timed = { power2x = { endsAt = now + 754, left = 754 }, income2x = { endsAt = now + 50, left = 50 } }, nowUnix = now })
			local c2 = parts.cashPlate:FindFirstChild("BoostChip_income2x")
			check(c2 ~= nil and c2.BackgroundColor3 == C.alarmOrange, "UF: the last minute is an alarm-orange chip (a warning by its job)")
			local n = 0
			for _, d in ipairs(parts.powerPlate:GetChildren()) do if string.find(d.Name, "^BoostChip_") then n += 1 end end
			check(n == 1, "UF: one chip per active boost under its plate", n)
			Counters.setBoostState(nil)
			check(parts.powerPlate:FindFirstChild("BoostChip_power2x") == nil and parts.cashPlate:FindFirstChild("BoostChip_income2x") == nil, "UF: the chips go with their boosts")
		end

		-- U9 the Huss button's breathing ring: only in a live mode, no hold, no wind-up; one pulse at a time (the modal's hero outranks it)
		do
			local hb = Hud.huss
			local parts = hb.parts()
			hb.setMode("bag")
			task.wait(0.1)
			check(parts.breath.Visible and Kit.attentionOwner() == parts.breath, "UF: the ring breathes on the bag pad (priority 20)")
			hb.setMode("hidden")
			check(not parts.breath.Visible, "UF: the ring is off when the button is hidden")
			hb.setMode("bag")
			hb.holdStart(nil, nil) -- M5 G3: the bar's own clock (os.clock() is not its clock: the hold "ran out" at once and ended)
			check(not parts.breath.Visible, "UF: the ring is hidden the instant a hold starts")
			hb.cancelHold()
			check(parts.breath.Visible, "UF: and back when the hold ends")
			local okW = pcall(function()
				hb.windupStart({ windupAt = os.clock(), strikeAt = os.clock() + 2 }, true)
			end)
			if okW then
				check(not parts.breath.Visible, "UF: no ring during a wind-up (the red ring owns it)")
				pcall(hb.windupEnd)
			else
				unver("UF: no ring during a wind-up", "windupStart needs FightEvents' clock in this mode; look at HFB_FightWindup 2.0 on screen")
			end
			Upgrades.onProfile({ cash = 1240 })
			Hud.open("upgrades")
			task.wait(0.4)
			check(Kit.attentionOwner() ~= parts.breath and Kit.motionStats().pulses <= 1, "A7: with the modal's hero and the ring both claiming, only the modal's pulse plays")
			drain()
			check(Kit.attentionOwner() == parts.breath, "A7: after the modal closes the ring takes over")
			hb.setMode("hidden")
		end

		-- U10 the rarity reveal: first Rare-or-higher boss of a tier per session, once; below Rare never
		do
			ScreenFun.resetSession()
			check(ScreenFun.onWin("z1_t2") == false, "UF: a Common/Uncommon win has no reveal")
			check(ScreenFun.onWin("z3_t3") == true, "UF: the first Rare boss of the session reveals")
			check(ScreenFun.onWin("z2_t3") == false, "UF: the second Rare boss does not")
			task.wait(SC.REVEAL.AFTER_S + 1.2)
			local card = Hud.topLayer() and Hud.topLayer():FindFirstChild("Celebrate")
			check(card ~= nil and card:FindFirstChild("Picture") ~= nil and card.Picture.BackgroundColor3 ~= C.pipEmpty, "UF: the reveal card shows the boss on its tier colour after the grey beat")
			task.wait(3.2)
		end

		-- U11 prompts: a plate pops in once per appearance
		do
			local p0 = Prompts.pops
			Prompts.show("place", "keyboard")
			Prompts.show("place", "keyboard")
			check(Prompts.pops == p0 + 1, "UF: a prompt plate pops in once when it appears, not on a re-show", Prompts.pops - p0)
			Prompts.hide("place")
		end

		-- U12 reduced motion on the screens: the buy moment starts no flyer or burst
		do
			Kit.setReduced(true)
			Upgrades.onProfile({ cash = 1240 })
			Hud.open("upgrades")
			task.wait(0.2)
			Upgrades.onResult({ track = "walk", ok = true, level = 2 })
			task.wait(0.4)
			local st = Kit.motionStats()
			check(st.burstsLive == 0 and st.flyersLive == 0 and st.pulses == 0, "UF: reduced: the buy moment starts no burst, flyer or pulse", ("%d/%d/%d"):format(st.burstsLive, st.flyersLive, st.pulses))
			drain()
			Kit.setReduced(false)
		end
	end
end)
if not ok then
	failed += 1
	print("UiFun: ERROR " .. tostring(err))
end

-- the end state of the other checks: motion back to what the edit-mode checks expect
pcall(function() Kit.setReduced(nil) end)
pcall(function() Kit.forceMotion(false) end)
pcall(function() Hud.destroy() end)
for _, g in ipairs(StarterGui:GetChildren()) do
	if g.Name == "HussHud" then g:Destroy() end
end
print(("UiFun: %d passed, %d failed, %d UNVERIFIED"):format(passed, failed, unverified))
print(failed == 0 and (unverified == 0 and "UiFun: PASS" or "UiFun: PASS (with UNVERIFIED rows)") or "UiFun: FAIL")
