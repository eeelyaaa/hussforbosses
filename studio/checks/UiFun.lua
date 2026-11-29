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
		for _, m in ipairs({ Ui.Kit, Ui.Hud, Ui.Counters, Ui.Alerts, Ui.Toasts, Ui.FunShow }) do
			local okS, src = pcall(function() return m.Source end)
			if okS then
				for _, pat in ipairs({ "RenderStepped", "Heartbeat", "Stepped", "while true" }) do
					if string.find(src, pat, 1, true) then
						-- the words may sit in a comment that says there are none; count only code lines
						for line in string.gmatch(src, "[^\n]+") do
							local code = string.gsub(line, "%-%-.*$", "")
							if string.find(code, pat, 1, true) then
								table.insert(bad, m.Name .. ": " .. pat)
							end
						end
					end
				end
			end
		end
		check(#bad == 0, "A6: no RenderStepped / Heartbeat / Stepped / while-true loop in Kit, Hud, Counters, Alerts, Toasts, FunShow", bad[1])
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
		local before = Kit.motionStats().started
		m.refresh()
		task.wait(0.1)
		local f2 = Hud.layer():FindFirstChild("Modal_FunProbe")
		check(Kit.motionStats().started == before and f2 ~= nil and f2.Panel:FindFirstChild("Open") == nil, "A4: refresh() on an open modal starts no tween and shows the panel at rest", tostring(Kit.motionStats().started - before))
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
		local rb = Hud.root().Tiles:FindFirstChild("Tile_rebirth")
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
