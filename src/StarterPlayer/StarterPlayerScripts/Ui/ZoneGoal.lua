--!nonstrict
-- Ui/ZoneGoal (M7 W2, gui-designer A; spec requirements/roadmap/m7-spec.md 6.1 to 6.3; contract requirements/m7-contract.md sections 3, 4, 7).
-- The next-zone chip, "ZONE n READY!" and its guide arrow. Flag ZONE_GOALS (Features.client; off = nothing is built or shown: the M6 strip).
--   The chip.    M7 HUD (the manager, 2026-12-02: "move the zone goal chip to bottom right"): ONE chip in the HUD's BOTTOM RIGHT corner, in the HUD frame
--                (no longer the top slot): on the bottom row: its right edge on the jump button's keep-out edge on touch (Kit.keepOut), on the right margin
--                with a mouse, and in both just LEFT of the Huss button's holder (the holder reaches 34 px from the bottom, so the row cannot pass under it). The zone's icon, "ZONE 3 at 2,500" and a thin bar of the player's
--                Power toward that number. Text never truncates: the full words, then "ZONE 3: 2.5K", then "ZONE 3" (the chip is measured to its text). The goal is the first zone from
--                Config.ZoneGoals.FIRST_GOAL_ZONE whose Common Power (Config.Zones.POWER of Ids.creature(n, 1)) the player has not reached; past the last
--                live zone it is "REBIRTH at 2,000,000" (Config.Rebirth.REQUIRED[rebirths + 1]), and also once the rebirth is ready and the next zone is more than
--                Config.ZoneGoals.ZONE_PAST_REBIRTH x its requirement (M75-FR-1; the rule is Config.ZoneGoals.nextGoal); nothing once every rebirth is done. Zone goals, not
--                gates: nothing is locked and the chip has no button (display only), so it is not in the gamepad chain. It hides in a fight and while the
--                tutorial holds the HUD (Hud.fightShowing, Hud.tutorialHolds); a top banner, a notice or the zone card no longer matter (it is not in the slot).
--   READY.       The server decides (Systems/ZoneGoals: once per zone per player, ever, waiting for a fight / carry / prompt, never in the tutorial) and
--                sends Profile.Notice { kind = "zoneReady", n = zone }. Here: the chip turns green and reads "ZONE 3 READY!" for READY_S with a punch
--                in and out (Kit.popScale), a burst of squares, the sound moment "zoneReady" (Kit.emitSound), and the world guide arrow
--                (Controllers/Arrow, owner "zoneReady") aims at that zone's gate until the player is past it, a fight or the tutorial starts, or
--                Config.ZoneGoals.ARROW_S passes. If a fight or the tutorial holds it, the moment waits (up to PENDING_S) then is dropped.
--                ZoneGoal.onReady(fn) lets the Feel pass hang the avatar's burst on the same moment.
-- Also starts Controllers/Ring's words (none since M7R2-B: the giant's "1.5x YOU" is removed): Ring is wired by hand in Main.client
-- and is not auto-started.
-- Display only; every word is Names.ui.zoneGoal; every colour a Tokens name; every number Config.ZoneGoals / Config.Zones / Config.Rebirth.
-- API for checks: build(opts), destroy(), tick(dt), view(), goal(power, rebirths), snapshot(), onNotice(p), onProfile(p), step() (the arrow poll),
--   _on (flag override), _power, _rebirths, _now (clock), _tutorial / _fight (guard overrides), _reduced.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared:WaitForChild("Skin"))
local Net = require(Shared:WaitForChild("Net"))
local Config = require(Shared:WaitForChild("Config"))
local Ids = require(Shared:WaitForChild("Ids"))
local C, TY, N = Skin.Tokens.colors, Skin.Tokens.type, Skin.Names

local ZoneGoal = { AUTO_START = true }
ZoneGoal._on = nil
ZoneGoal._power = nil
ZoneGoal._rebirths = nil
ZoneGoal._now = nil
ZoneGoal._tutorial = nil
ZoneGoal._fight = nil
ZoneGoal._reduced = nil

local CFG = Config.ZoneGoals
-- design px (874 x 402 frame): layout, not tuning. READY_S and PENDING_S are how long the moment shows and how long it waits for a free slot.
local L = { H = 32, ICON = 22, MIN_W = 60, PAD = 8, GAP = 6, BAR_H = 8, TEXT_H = 18, TICK_S = 0.5, READY_S = 3.5, PENDING_S = 20, ENTER_PAST = 6, EDGE = 16, BOTTOM = 8, KEEP_GAP = 6, THUMB_GAP = 8 } -- EDGE / BOTTOM: design px from the screen edges; KEEP_GAP: from the jump button keep-out

local built = false
local manual = false
local slot = nil
local root, plate, label, icon, barBack, barFill = nil, nil, nil, nil, nil, nil
local iconKey, lastMode = nil, nil
local hbConn, scaleSub, fightConn = nil, nil, nil
local acc = 0
local power, rebirths = nil, nil
local ready = nil -- { n, untilT } the READY moment on the chip
local pending = nil -- { n, since } a notice waiting for a free slot
local aimed = nil -- { n, untilT } the guide arrow's zone and its end
local readyListeners = {}
local stats = { ready = 0, arrows = 0, dropped = 0, bursts = 0 }

local function flagOn(): boolean
	if ZoneGoal._on ~= nil then
		return ZoneGoal._on == true
	end
	return Config.Features.client("ZONE_GOALS")
end

local function clock(): number
	return if ZoneGoal._now then ZoneGoal._now() else os.clock()
end

local function reduced(): boolean
	if ZoneGoal._reduced ~= nil then
		return ZoneGoal._reduced == true
	end
	return Kit.reduced()
end

local function words()
	return N.ui.zoneGoal
end

local function fill(text: string, vals): string
	return (string.gsub(text, "{(%w+)}", function(k)
		local v = vals and vals[k]
		return if v == nil then "" else tostring(v)
	end))
end

local function powerNow(): number
	if ZoneGoal._power ~= nil then
		return ZoneGoal._power
	end
	if power then
		return power
	end
	local lp = Players.LocalPlayer
	local v = lp and lp:GetAttribute("Stat_power")
	return if typeof(v) == "number" then v else 0
end

local function rebirthsNow(): number
	if ZoneGoal._rebirths ~= nil then
		return ZoneGoal._rebirths
	end
	if rebirths then
		return rebirths
	end
	local lp = Players.LocalPlayer
	local v = lp and lp:GetAttribute("Stat_rebirths")
	return if typeof(v) == "number" then v else 0
end

local function tutorialHolds(): boolean
	if ZoneGoal._tutorial ~= nil then
		return ZoneGoal._tutorial == true
	end
	return Hud.tutorialHolds()
end

local function fightActive(): boolean
	if ZoneGoal._fight ~= nil then
		return ZoneGoal._fight == true
	end
	return Hud.fightShowing()
end

-- ---------------------------------------------------------------- what the chip says

local function zoneCount(): number
	return Config.Zones.count() -- M7.5 (contract 1.1): 6 with ZONE7 off, 7 on (a running client reads Features.client)
end

-- the Common's Power of zone n (the threshold); zone 7's lives in the inert Z7 block until ZONE7 is on
local function thresholdOf(n: number): number?
	local id = Ids.creature(n, 1)
	local p = Config.Zones.POWER[id]
	if p == nil and Config.Zones.Z7 and Config.Zones.Z7.POWER then
		p = Config.Zones.Z7.POWER[id]
	end
	return if typeof(p) == "number" then p else nil
end
ZoneGoal.thresholdOf = thresholdOf

-- goal(power, rebirths) -> { kind = "zone", zone, need } | { kind = "rebirth", need, n } | nil (every rebirth done)
-- M7.5 friction F1 (TEAM CALL M75-FR-1): the rule is Config.ZoneGoals.nextGoal, the server's own (one copy): a ready rebirth outranks a zone
-- more than ZONE_PAST_REBIRTH x its requirement away. This only renames its fields for the chip.
function ZoneGoal.goal(p: number, r: number)
	local g = CFG.nextGoal(p, r, zoneCount())
	if not g then
		return nil
	end
	if g.kind == "zone" then
		return { kind = "zone", zone = g.zone, need = g.target }
	end
	return { kind = "rebirth", need = g.target, n = g.rebirth }
end

-- 2500 -> "2.5K", 1000000 -> "1M", 950 -> "950" (the compact wording of the chip)
function ZoneGoal.compact(n: number): string
	local function trim(x: number, unit: string): string
		local t = string.format("%.1f", math.floor(x * 10 + 1e-6) / 10)
		return string.gsub(t, "%.0$", "") .. unit
	end
	if n >= 1e9 then
		return trim(n / 1e9, "B")
	elseif n >= 1e6 then
		return trim(n / 1e6, "M")
	elseif n >= 1e3 then
		return trim(n / 1e3, "K")
	end
	return tostring(math.floor(n))
end

-- view(): nil (hide) or { goal, text, compact, short, icon, frac, ready }. The READY moment replaces the text for READY_S.
function ZoneGoal.view()
	if not flagOn() then
		return nil
	end
	local p = powerNow()
	local g = ZoneGoal.goal(p, rebirthsNow())
	local w = words()
	if ready then
		local t = fill(w.ready, { n = ready.n })
		return { goal = g, ready = true, text = t, compact = t, short = t, icon = "zone" .. ready.n, frac = 1 }
	end
	if not g then
		return nil
	end
	local frac = math.clamp(p / math.max(g.need, 1), 0, 1)
	if g.kind == "zone" then
		return { goal = g, text = fill(w.next, { n = g.zone, power = Kit.commas(g.need) }), compact = fill(w.nextCompact, { n = g.zone, power = ZoneGoal.compact(g.need) }), short = fill(w.nextShort, { n = g.zone }), icon = "zone" .. g.zone, frac = frac }
	end
	return { goal = g, text = fill(w.rebirth, { power = Kit.commas(g.need) }), compact = fill(w.rebirthCompact, { power = ZoneGoal.compact(g.need) }), short = w.rebirthShort, icon = "rebirth", frac = frac }
end

-- ---------------------------------------------------------------- the chip

local function rootInfo()
	local r = Hud.root()
	return r, Kit.scale()
end

local function destroyChip()
	if root then
		root:Destroy()
	end
	root, plate, label, icon, barBack, barFill = nil, nil, nil, nil, nil, nil
	iconKey, lastMode = nil, nil
end

local function buildChip()
	if root or not slot then
		return
	end -- slot = the HUD frame now
	root = Instance.new("Frame")
	root.Name = "ZoneGoalChip"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.zero
	root.Position = UDim2.fromOffset(0, 0)
	root.Size = UDim2.fromOffset(L.MIN_W, L.H)
	root.ZIndex = 41
	root.Visible = false
	root.Parent = slot
	plate = Kit.Plate(root, { name = "Plate", fill = C.plateBlue, size = UDim2.fromScale(1, 1) })
	plate.ZIndex = 2
	label = Kit.Text(plate, { name = "Label", text = "", size = TY.small, align = Enum.TextXAlignment.Left, position = UDim2.fromOffset(L.PAD + L.ICON + 4, 1), sizeU = UDim2.fromOffset(60, L.TEXT_H) })
	label.ZIndex = 4 -- never truncated: the chip is measured to its words (the manager saw "ZONE 4 at..." cut)
	local pb = Kit.ProgressBar(plate, { name = "Goal", size = UDim2.fromOffset(60, L.BAR_H), position = UDim2.fromOffset(L.PAD, L.H - L.BAR_H - 4), value = 0, text = "", textSize = TY.small, fill = C.cashGreen })
	pb.frame.ZIndex = 3
	pb.bar.ZIndex = 4
	pb.label.Visible = false
	barBack, barFill = pb.frame, pb
end

local function setIcon(key: string)
	if iconKey == key and icon and icon.Parent then
		return
	end
	if icon then
		icon:Destroy()
	end
	iconKey = key
	icon = Kit.Icon(plate, key, { name = "Icon", size = L.ICON, position = UDim2.fromOffset(L.PAD - 2, 2) })
	icon.ZIndex = 4
end

local function textWidth(text: string): number
	return math.ceil(Kit.measure(text, TY.small, 600, false).X)
end

-- design-px rect of a GuiObject in the HUD root
local function rectOf(o: GuiObject?)
	local r, s = rootInfo()
	if not (r and o and o.AbsoluteSize.X > 0) then
		return nil
	end
	local p, a = o.AbsolutePosition - r.AbsolutePosition, o.AbsoluteSize
	return { x0 = p.X / s, y0 = p.Y / s, x1 = (p.X + a.X) / s, y1 = (p.Y + a.Y) / s }
end

-- Where the chip goes (design px in the HUD frame): bottom right. Touch: right edge on the jump button's keep-out edge (left of the jump button);
-- mouse: on the right margin; in both, left of the Huss button's holder where the bottom row meets it (measured: the holder ends 34 px above the bottom). The words: the longest of full / compact / short
-- that fits between the thumbstick's zone (touch) or the screen's middle (mouse) and that edge; the shortest is used whatever the room (never "...").
-- Returns mode, width, x0, y0, avail.
local function place(v)
	local r, s = rootInfo()
	local rootW, rootH = r.AbsoluteSize.X / s, r.AbsoluteSize.Y / s
	local ins = Kit.safeInsets()
	local ko = Kit.keepOut(Vector2.new(rootW, rootH))
	local x1 = rootW - L.EDGE - ins.right
	local lo = rootW / 2
	if not Kit.isMouse() then
		x1 = math.min(x1, ko.jump.x0 - L.KEEP_GAP)
		lo = ko.thumb.x1 + L.THUMB_GAP
	end
	local y1 = rootH - L.BOTTOM - ins.bottom
	-- the Huss button's holder (its ring's start circle) ends only ~34 px above the bottom edge, so the chip's row would touch it: the chip sits
	-- on the bottom row just LEFT of the holder (the nearest clear spot at the bottom right) when its row meets the holder
	local hb = Hud.huss.instance()
	local hr = hb and rectOf(hb)
	if hr and y1 - L.H < hr.y1 + 0.5 and x1 > hr.x0 - L.KEEP_GAP then
		x1 = hr.x0 - L.KEEP_GAP
	end
	local pad = L.PAD + L.ICON + 4 + L.PAD
	local avail = x1 - lo
	local mode, cw = "short", nil
	for _, m in ipairs({ "full", "compact", "short" }) do
		local text = if m == "full" then v.text elseif m == "compact" then v.compact else v.short
		local w = math.max(L.MIN_W, pad + textWidth(text) + 4)
		mode, cw = m, w
		if w <= avail then
			break
		end
	end
	return mode, cw, x1 - cw, y1 - L.H, avail
end

local function refresh()
	if not built then
		return
	end
	if root and not root.Parent then
		destroyChip() -- the HUD was rebuilt under it
		slot = Hud.root()
	end
	local v = ZoneGoal.view()
	local show = v ~= nil and slot ~= nil and not fightActive() and not tutorialHolds()
	if not show then
		if root then
			root.Visible = false
		end
		return
	end
	buildChip()
	if not root then
		return
	end
	setIcon(v.icon)
	local fillC = if v.ready then C.cashGreen else C.plateBlue
	if plate.BackgroundColor3 ~= fillC then
		plate.BackgroundColor3 = fillC
	end
	local mode, cw, x0, y0, avail = place(v)
	local text = if mode == "full" then v.text elseif mode == "compact" then v.compact else v.short
	label.Text = text
	local left = L.PAD + L.ICON + 4
	label.Size = UDim2.fromOffset(math.max(10, cw - left - L.PAD), L.TEXT_H)
	barFill.frame.Size = UDim2.fromOffset(math.max(10, cw - 2 * L.PAD), L.BAR_H)
	barFill.set(v.frac, nil, false)
	root.Size = UDim2.fromOffset(cw, L.H)
	root.Position = UDim2.fromOffset(x0, y0)
	local was = root.Visible
	root.Visible = true
	if not was and not reduced() then
		Kit.popScale(root, 1.06, 0.06, 0.1)
	end
	lastMode = mode
	root:SetAttribute("Mode", mode)
	root:SetAttribute("Avail", avail)
	root:SetAttribute("Ready", v.ready == true)
	root:SetAttribute("Zone", v.goal and v.goal.zone or 0)
end

-- ---------------------------------------------------------------- READY and the arrow

local function lazy(folder: string, name: string)
	local f = script.Parent.Parent:FindFirstChild(folder)
	local m = f and f:FindFirstChild(name)
	if not m then
		return nil
	end
	local ok, mod = pcall(require, m)
	return if ok and type(mod) == "table" then mod else nil
end

-- the gate of zone n on the lane, flat on the ground (the same one Controllers/EventGuide aims at)
local function gatePoint(zone: number): Vector3
	local lane = Config.Zones.LANE
	local axis = Vector3.new(lane.axis.X, 0, lane.axis.Z)
	axis = if axis.Magnitude > 1e-6 then axis.Unit else Vector3.new(0, 0, 1)
	local o = Vector3.new(lane.origin.X, 0, lane.origin.Z)
	local E = Config.Funnel.EVENT_ARROW
	local F = Config.Zones.ROAM and Config.Zones.ROAM.FALLBACK_AREA
	local y = if F and typeof(F.GROUND_Y) == "number" then F.GROUND_Y else E.GROUND_Y
	local p = o + axis * Config.Zones.gateZ(zone)
	return Vector3.new(p.X, y, p.Z)
end

-- how far along the lane a position is (studs past the lane origin)
local function alongOf(pos: Vector3): number
	local lane = Config.Zones.LANE
	local axis = Vector3.new(lane.axis.X, 0, lane.axis.Z)
	axis = if axis.Magnitude > 1e-6 then axis.Unit else Vector3.new(0, 0, 1)
	return Vector3.new(pos.X - lane.origin.X, 0, pos.Z - lane.origin.Z):Dot(axis)
end

local function stopArrow()
	if aimed then
		aimed = nil
		local A = lazy("Controllers", "Arrow")
		if A and type(A.clear) == "function" then
			A.clear("zoneReady")
		end
	end
end

local function startArrow(n: number)
	local A = lazy("Controllers", "Arrow")
	if not (A and type(A.aim) == "function") then
		return
	end
	aimed = { n = n, untilT = clock() + CFG.ARROW_S }
	stats.arrows += 1
	local E = Config.Funnel.EVENT_ARROW
	A.aim({ owner = "zoneReady", name = "zoneReady_" .. n, pos = function() return gatePoint(n) end, lift = E.GATE_LIFT, column = true })
end

-- One poll of the arrow: ends it when the player is past the gate, a fight or the tutorial holds, or the time is up.
function ZoneGoal.step()
	if not aimed then
		return
	end
	local char = Players.LocalPlayer and Players.LocalPlayer.Character
	local rootPart = char and char:FindFirstChild("HumanoidRootPart")
	if clock() >= aimed.untilT or fightActive() or tutorialHolds() then
		return stopArrow()
	end
	if rootPart and alongOf(rootPart.Position) >= Config.Zones.gateZ(aimed.n) + L.ENTER_PAST then
		return stopArrow()
	end
end

local function playReady(n: number)
	ready = { n = n, untilT = clock() + L.READY_S }
	stats.ready += 1
	pending = nil
	refresh()
	if root and root.Visible then
		Kit.popScale(root, 1.2, 0.08, 0.14) -- the strip punches in and out (spec 6.2)
		Kit.emitSound("zoneReady", root)
		local top = Hud.topLayer()
		local rc = rectOf(root)
		if top and rc then
			stats.bursts += 1
			Kit.burst(top, Vector2.new((rc.x0 + rc.x1) / 2, (rc.y0 + rc.y1) / 2), { count = "small", colors = { C.cashGreen, C.white } })
		end
	else
		Kit.emitSound("zoneReady", nil)
	end
	startArrow(n)
	for _, fn in ipairs(table.clone(readyListeners)) do
		pcall(fn, n)
	end
end

local function canPlay(): boolean
	return flagOn() and not fightActive() and not tutorialHolds()
end

-- Profile.Notice { kind = "zoneReady", n }: the server decided; this only draws it, when nothing else holds the slot
function ZoneGoal.onNotice(p)
	if typeof(p) ~= "table" or p.kind ~= "zoneReady" or typeof(p.n) ~= "number" or not flagOn() then
		return
	end
	local n = math.floor(p.n)
	if n < CFG.FIRST_GOAL_ZONE or n > zoneCount() then
		return
	end
	pending = { n = n, since = clock() }
	if built and canPlay() then
		playReady(n)
	end
end

-- the Feel pass hangs the avatar's burst here: fn(zone)
function ZoneGoal.onReady(fn)
	table.insert(readyListeners, fn)
end

function ZoneGoal.onProfile(p)
	if typeof(p) ~= "table" then
		return
	end
	if typeof(p.power) == "number" then
		power = p.power
	end
	if typeof(p.rebirths) == "number" then
		rebirths = p.rebirths
	end
	if built then
		refresh()
	end
end

function ZoneGoal.tick(_dt: number?)
	if not built then
		return
	end
	if ready and clock() >= ready.untilT then
		ready = nil
	end
	if pending then
		if clock() - pending.since > L.PENDING_S then
			stats.dropped += 1
			pending = nil
		elseif canPlay() then
			playReady(pending.n)
		end
	end
	ZoneGoal.step()
	refresh()
end

-- ---------------------------------------------------------------- API

function ZoneGoal.snapshot()
	return {
		built = built,
		view = ZoneGoal.view(),
		root = root,
		plate = plate,
		label = label,
		icon = icon,
		bar = barFill,
		barBack = barBack,
		visible = root ~= nil and root.Visible,
		mode = lastMode,
		text = label and label.Text,
		ready = ready,
		pending = pending,
		aimed = aimed,
		stats = stats,
	}
end

function ZoneGoal.destroy()
	for _, c in ipairs({ hbConn, fightConn }) do
		if c then
			c:Disconnect()
		end
	end
	hbConn, fightConn = nil, nil
	if scaleSub then
		scaleSub.Disconnect()
		scaleSub = nil
	end
	stopArrow()
	destroyChip()
	built, slot = false, nil
	acc = 0
	ready, pending = nil, nil
end

-- Builds into the HUD frame (bottom right). opts.manual = true: no Heartbeat (a check drives tick). Keeps power and rebirths (what the server last said).
function ZoneGoal.build(opts)
	ZoneGoal.destroy()
	slot = Hud.root()
	if not slot then
		return false
	end
	built = true
	manual = opts ~= nil and opts.manual == true
	if not manual then
		hbConn = RunService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc >= L.TICK_S then
				local d = acc
				acc = 0
				ZoneGoal.tick(d)
			end
		end)
	end
	scaleSub = Kit.onScale(function()
		if built then
			refresh()
		end
	end)
	local parts = Hud.fight.parts()
	if parts and parts.plate then
		fightConn = parts.plate:GetPropertyChangedSignal("Visible"):Connect(function()
			if built then
				ZoneGoal.tick(0)
			end
		end)
	end
	refresh()
	return true
end

function ZoneGoal.start(_ctx)
	if not RunService:IsRunning() then
		return
	end
	ZoneGoal.build()
	local lp = Players.LocalPlayer
	if lp then
		lp:GetAttributeChangedSignal("Stat_power"):Connect(function()
			if built then
				refresh()
			end
		end)
	end
	local function listen(family: string, name: string, fn)
		task.spawn(function()
			local ok, r = pcall(Net.get, family, name)
			if ok and r then
				r.OnClientEvent:Connect(fn)
			end
		end)
	end
	listen("Profile", "Changed", ZoneGoal.onProfile)
	listen("Profile", "Notice", ZoneGoal.onNotice)
	local Ring = lazy("Controllers", "Ring")
	if Ring and type(Ring.startLabels) == "function" then
		Ring.startLabels()
	end
end

return ZoneGoal
