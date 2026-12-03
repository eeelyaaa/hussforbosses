if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M7 W2 (gui-designer A): zone goals, the Huss Meter bar, the NEXT WEEK card, the carry reward lines and the ring words
-- (Ui/ZoneGoal, Ui/MeterBar, Ui/Rewards, Ui/Rebirth, Controllers/Ring; spec m7-spec.md 2.1, 5, 6.1 to 6.3; contract sections 3, 4, 7).
--   require(game.ServerStorage.DevSync:Clone()).run("checks/ScreensM7Goals.lua")     (edit mode, studio lock held, after a sync)
-- Driven with overrides (ZoneGoal._power / _on / _now, MeterBar._state / _bag / _now, the published FeatureFlags copy), a fake Rewards.State and the
-- EventChip's own state, so nothing needs the server. At 874x402, 640x300, 1024x768 and desktop 1280x720 (mouse) it builds the HUD with every slot
-- stand-in, and checks (M7 HUD, the manager 2026-12-02: the event chip is gone; the zone chip is bottom right, the Huss Meter in a corner):
--   Z1 flag ZONE_GOALS off: no chip, no arrow aim, a READY notice is ignored          Z2 the goal: zone 2 at its Common's Power, never zone 1, zone 3.. as Power
--   passes each threshold, then REBIRTH at Config.Rebirth.REQUIRED, then nothing when every rebirth is done; the bar is Power / need
--   Z3 the chip hides in a fight and in the tutorial; a banner / notice does not hide it (it is not in the top slot)                    Z4 READY: green "ZONE 3 READY!", the sound moment,
--   the arrow aimed at gate 3 (owner zoneReady), back to the goal after READY_S, the arrow cleared after ARROW_S; zone 1 / garbage ignored; waits
--   for a fight; dropped after PENDING_S                                                                Z5 display only: no button in the chip (not in the pad chain)
--   M1 flag HUSS_METER off: no bar (even with state); no HussMeter folder and no state: no bar        M2 fill "SERVER HUSS METER 12,200 / 17,000" (METER-NAME + METER-10X, 2026-12-02), plate blue, bar 0.72; the drawn words fit (the count alone where the words do not)
--   M3 near (>= NEAR_FRAC): orange, "ALMOST!"; M4 a change applies at most once per PUBLISH_S; M5 resting: grey "RESTING 9:12"; M6 a new FilledAt:
--   "FULL! 2x POWER" green for FULL_HOLD_S and the sound moment, none for the fill already there at join; M7 hidden in a fight, in the tutorial,
--   away from a bag; a toast or a banner does NOT hide it (it is in a corner now)
--   H M7 HUD: the zone chip is in the BOTTOM RIGHT (touch: right edge on the jump button's keep-out edge, left of it and under the Huss button; mouse: on the
--   right margin), its words are never cut (no "...", the label's text fits its box) at 640x300, 874x402, 1024x768, 1280x720 and 1920x1080, falling
--   from "ZONE 4 at 2,500" to "ZONE 4: 2.5K" to "ZONE 4"; the Huss Meter is TOP RIGHT on touch (clear of the right column and Sell slot) and BOTTOM LEFT
--   with a mouse, and never in the middle fifth of the width; both clear of the jump button's and the thumbstick's rectangles
--   L overlap rows (design px) for the zone chip and the meter bar against the Huss button, the hold bar, the counters, the left stack, the right and
--   Sell columns, the jump button and thumbstick keep-outs, a live Titan's timer banner, each other and the screen edge; fit: one row high (chips), inside the screen
--   R the NEXT WEEK card: silhouette + "???" while next week's special is unowned, COMING SOON with one entry, picture + name once owned; none with the
--   flag off or without the server's fields; clear of the SPECIAL chip and inside the body; stud audit, 14 px, touch targets
--   B the carry lines: "Carry 2 bosses at once" at rebirth 1, "3" at rebirth 2, none at 3 and with CARRY_STACK off (then no "{carry}" is left in the text)
--   T the ring words: NONE (M7R2-B, the manager 2026-12-02: "get rid of the 1.5x you under the giant boss"): no boss, the giant included, gets one
--   G every flag off: nothing of any of it is built or drawn
-- Leaves nothing behind (HUD destroyed, hooks and flags restored). Prints INFO lines with the measured rectangles.
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Scripts = StarterPlayer:WaitForChild("StarterPlayerScripts")
local Ui = Scripts:WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Toasts = require(Ui.Toasts)
local EventBanner = require(Ui.EventBanner)
local EventChip = require(Ui.EventChip)
local ZoneGoal = require(Ui.ZoneGoal)
local MeterBar = require(Ui.MeterBar)
local Rewards = require(Ui.Rewards)
local Rebirth = require(Ui.Rebirth)
local Arrow = require(Scripts.Controllers.Arrow)
local Ring = require(Scripts.Controllers.Ring)
local Skin = require(ReplicatedStorage.Shared.Skin)
local Config = require(ReplicatedStorage.Shared.Config)
local Ids = require(ReplicatedStorage.Shared.Ids)
local N, C, U = Skin.Names, Skin.Tokens.colors, Skin.Tokens.ui
local Features = Config.Features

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
		print(("ScreensM7Goals: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or ""))
	end
end

local function rect(root, o)
	local s = Kit.scale()
	local p, a = o.AbsolutePosition - root.AbsolutePosition, o.AbsoluteSize
	return { x0 = p.X / s, y0 = p.Y / s, x1 = (p.X + a.X) / s, y1 = (p.Y + a.Y) / s }
end
local function overlap(a, b)
	return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5
end
local function fmt(r) return ("(%.0f,%.0f)-(%.0f,%.0f)"):format(r.x0, r.y0, r.x1, r.y1) end

local function auditTree(tag, tree, touch, wellsOnly)
	local a = Kit.studAudit(tree, true)
	check((wellsOnly or a.checked > 0) and #a.flat == 0, tag .. ": every surface carries the stud tile (" .. a.studded .. " of " .. a.checked .. ")", a.flat[1])
	check(#a.weak == 0, tag .. ": every tile is visible", a.weak[1])
	check(#(a.underText or {}) + #(a.layoutSkipped or {}) == 0, tag .. ": every glyph straight on the studs and readable", (a.underText or {})[1] or (a.layoutSkipped or {})[1])
	local au = Kit.audit(tree)
	check(#au.smallText == 0, tag .. ": no text under 14 px on screen (" .. au.texts .. " looked at)", au.smallText[1] and (au.smallText[1].name .. (" %.1f px"):format(au.smallText[1].px)))
	if touch then
		check(#au.smallTarget == 0, tag .. ": every touch target 44 px (" .. au.targets .. ")", au.smallTarget[1] and (au.smallTarget[1].name .. (" %.0fx%.0f"):format(au.smallTarget[1].w, au.smallTarget[1].h)))
	end
end

local function hasButton(tree)
	for _, d in ipairs(tree:GetDescendants()) do
		if d:IsA("GuiButton") or (d:IsA("GuiObject") and d.Selectable) then
			return true
		end
	end
	return false
end

local function hasText(tree, str)
	for _, d in ipairs(tree:GetDescendants()) do
		if d:IsA("TextLabel") and string.find(d.Text, str, 1, true) then
			return true
		end
	end
	return false
end

-- the published copy of the flags (edit mode: the loader may not have one); a flag is set on the copy and put back
local createdFlags = false
if ReplicatedStorage:FindFirstChild(Features.FOLDER) == nil then
	createdFlags = true
end
pcall(function() Features.publish() end)
local flagsCopy = ReplicatedStorage:FindFirstChild(Features.FOLDER)
local savedFlags = {}
-- M7.5 (M75-UI): Config.Zones.count() reads Features.on (the hook) in edit mode, so ZONE7 is mirrored on the Studio hook too (put back at the end)
local zone7HookWas = workspace:GetAttribute("HFB_Flag_ZONE7")
local function setFlag(name, on)
	if name == "ZONE7" then
		workspace:SetAttribute("HFB_Flag_ZONE7", if on then "on" else "off")
	end
	if flagsCopy then
		if savedFlags[name] == nil then
			savedFlags[name] = flagsCopy:GetAttribute(name) or false
		end
		flagsCopy:SetAttribute(name, on)
	end
end

local sounds = {}
local offSound = Kit.onSound(function(kind) sounds[kind] = (sounds[kind] or 0) + 1 end)

local E = Config.Events
local T0 = 1000000
local T = T0
EventChip._now = function() return T end
EventBanner._now = function() return T end

local ZG, MT = Config.ZoneGoals, Config.Meter
local W = N.ui.zoneGoal
local M = N.ui.meter

local function setup(v)
	Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
	local root = Hud.root()
	Toasts.build(root)
	for i, n in ipairs({ "shop", "upgrades", "pets", "rewards", "rebirth", "settings", "bag" }) do
		Hud.tile(n, N.ui.tiles[n], i, function() end)
	end
	Hud.huss.setMode("bag")
	task.wait()
	T = T0
	EventBanner.build({ manual = true })
	EventBanner._reduced = true
	EventChip._reduced = true
	EventChip._calendarOn, EventChip._bossHoursOn = true, true
	EventChip.markSeenLocal(true)
	EventChip.build({ manual = true })
	ZoneGoal._reduced, MeterBar._reduced = true, true
	task.wait()
	return root
end

for _, g in ipairs(StarterGui:GetChildren()) do
	if g.Name == "HussHud" then g:Destroy() end
end

local function evState(p) EventBanner.onState(p); EventChip.onState(p); EventChip.tick(0); task.wait() end

local ok, err = pcall(function()
	-- ------------------------------------------------------------------ the pure parts (once)
	-- T the ring words
	do
		local tag = "ring"
		Ring._giantOn = true
		local function st(over)
			local s = { kind = "anchor", power = "300", creatureId = "z1_t1", drawn = true }
			for k, v in pairs(over or {}) do s[k] = v end
			return s
		end
		check(Ring.wantedFor(st({ power = "5,000,000" }), 0) == nil and Ring.wantedFor(st({ power = "300" }), 100) == nil, tag .. ": T no ordinary boss gets a ring word, however strong (the manager 2026-12-02)")
		check(Ring.wantedFor(st({ kind = "giant", power = "10" }), 100) == nil, tag .. ": T M7R2-B: the giant's ring has no word (GIANT on)")
		check(Ring.wantedFor(st({ beaten = true }), 100) == nil and Ring.wantedFor(st({ dying = true }), 100) == nil and Ring.wantedFor(st({ taken = true }), 100) == nil, tag .. ": T a beaten, leaving or taken boss gets no word")
		Ring._giantOn = false
		check(Ring.wantedFor(st({ kind = "giant" }), 100) == nil, tag .. ": T GIANT off: no word either")
		Ring._giantOn = nil
		check(W.ringGiant == nil, tag .. ": T M7R2-B: Names has no ringGiant word any more", W.ringGiant)
		local snap = Ring.snapshot()
		check(next(snap.labels) == nil, tag .. ": T no label is left behind")
	end

	-- B the carry lines
	do
		local tag = "rebirth"
		check(Rebirth.carryGain ~= nil, tag .. ": B Rebirth.carryGain exists")
		setFlag("CARRY_STACK", true)
		check(Rebirth.carryGain(1) == 2, tag .. ": B rebirth 1 gives 2", tostring(Rebirth.carryGain(1)))
		check(Rebirth.carryGain(2) == 3, tag .. ": B rebirth 2 gives 3", tostring(Rebirth.carryGain(2)))
		check(Rebirth.carryGain(3) == nil and Rebirth.carryGain(4) == nil, tag .. ": B rebirth 3 and later add no line (the limit stays 3)")
		setFlag("CARRY_STACK", false)
		check(Rebirth.carryGain(1) == nil and Rebirth.carryGain(2) == nil, tag .. ": B CARRY_STACK off: no line")
		check(N.ui.rebirth.carryLine == "Carry {n} bosses at once\n", tag .. ": B the line is the manager's wording", N.ui.rebirth.carryLine)
	end

	for _, v in ipairs(VPS) do
		local tag = v.name
		local touch = not v.mouse
		for _, f in ipairs({ "ZONE_GOALS", "HUSS_METER", "DAY7_ROTATION", "CARRY_STACK" }) do setFlag(f, true) end
		setFlag("ZONE7", false)
		ZoneGoal._on, MeterBar._on = true, true
		ZoneGoal._power, ZoneGoal._rebirths, ZoneGoal._now = 0, 0, function() return T end
		ZoneGoal._tutorial, ZoneGoal._fight = false, false
		MeterBar._bag, MeterBar._tutorial, MeterBar._fight, MeterBar._toast = true, false, false, false
		MeterBar._now = function() return T end
		MeterBar._state = nil
		local root = setup(v)
		local slot = Hud.eventSlot()
		ZoneGoal.build({ manual = true })
		MeterBar.build({ manual = true })
		local function zsnap() return ZoneGoal.snapshot() end
		local function msnap() return MeterBar.snapshot() end
		local function zt(dt) T += (dt or 0); ZoneGoal.tick(dt or 0); task.wait() end
		local function mt() MeterBar.tick(0); task.wait() end

		-- Z1 flag off ---------------------------------------------------------------------------------------------------------------------
		ZoneGoal._on = false
		zt()
		check(not zsnap().visible and ZoneGoal.view() == nil, tag .. ": Z1 ZONE_GOALS off: no chip")
		ZoneGoal.onNotice({ kind = "zoneReady", n = 2 })
		zt()
		check(zsnap().ready == nil and zsnap().pending == nil and select(1, Arrow.aimed()) ~= "zoneReady", tag .. ": Z1 ZONE_GOALS off: a READY notice is ignored")
		ZoneGoal._on = true

		-- Z2 the goal -----------------------------------------------------------------------------------------------------------------------
		local need2, need3 = Config.Zones.POWER[Ids.creature(2, 1)], Config.Zones.POWER[Ids.creature(3, 1)]
		local needLast = Config.Zones.POWER[Ids.creature(6, 1)]
		check(type(need2) == "number" and type(need3) == "number", tag .. ": Z2 the thresholds come from Config.Zones.POWER", tostring(need2))
		ZoneGoal._power = 0
		zt()
		local s = zsnap()
		check(s.view and s.view.goal.kind == "zone" and s.view.goal.zone == ZG.FIRST_GOAL_ZONE and s.view.goal.need == need2, tag .. ": Z2 first goal is zone 2 at its Common's Power (never zone 1)")
		local want = ("ZONE 2 at %s"):format(Kit.commas(need2))
		check(s.view and s.view.text == want, tag .. ": Z2 the chip reads '" .. want .. "'", s.view and s.view.text)
		check(s.visible and s.text ~= nil and (s.text == want or s.text == s.view.compact or s.text == s.view.short), tag .. ": Z2 the chip is drawn", s.text)
		check(s.view and s.view.icon == "zone2", tag .. ": Z2 the zone's icon")
		check(s.bar and math.abs(s.bar.value - 0) < 0.01, tag .. ": Z2 the bar is empty at 0 Power", s.bar and s.bar.value)
		ZoneGoal._power = need2 / 2
		zt()
		check(zsnap().bar and math.abs(zsnap().bar.value - 0.5) < 0.01, tag .. ": Z2 the bar is Power / need (0.5)", zsnap().bar and zsnap().bar.value)
		ZoneGoal._power = need2
		zt()
		check(ZoneGoal.view().goal.zone == 3 and ZoneGoal.view().goal.need == need3, tag .. ": Z2 at zone 2's Power the goal is zone 3")
		ZoneGoal._power = needLast
		setFlag("ZONE7", true)
		zt()
		-- M7.5 friction F1 (TEAM CALL M75-FR-1): rebased. Was "at zone 6's Power, run 1, ZONE7 on: zone 7 at 25M"; the rebirth (2M) is ready and
		-- zone 7 is 12.5x it, so run 1 reads REBIRTH. Zone 7 is the last goal in run 2 (rebirths 1, 20M to 25M).
		local need7 = Config.Zones.Z7.POWER[Ids.creature(7, 1)]
		check(ZoneGoal.view().goal.kind == "rebirth" and ZoneGoal.view().goal.need == Config.Rebirth.REQUIRED[1], tag .. ": Z2 (M75-FR-1) ZONE7 on, run 1 at zone 6's Power: REBIRTH at 2M, not zone 7", tostring(ZoneGoal.view().text))
		ZoneGoal._power, ZoneGoal._rebirths = 22e6, 1
		zt()
		check(ZoneGoal.view().goal.kind == "zone" and ZoneGoal.view().goal.zone == 7 and ZoneGoal.view().goal.need == need7, tag .. ": Z2 with ZONE7 on, run 2 at 22M: zone 7 is the last goal (25,000,000)", tostring(ZoneGoal.view().text))
		-- the client's chip and the server's rule agree (one rule: Config.ZoneGoals.nextGoal), ZONE7 on and off, runs 1 to 3
		local fr = { { 3e6, 0, "rebirth", nil }, { 2.2e6, 0, "zone", 6 }, { 22e6, 1, "zone", 7 }, { 26e6, 1, "rebirth", nil } }
		for _, row in ipairs(fr) do
			local g = ZoneGoal.goal(row[1], row[2])
			check(g and g.kind == row[3] and (row[4] == nil or g.zone == row[4]), tag .. (": Z2 (M75-FR-1) ZONE7 on, %s Power, %d rebirths: %s %s"):format(ZoneGoal.compact(row[1]), row[2], row[3], tostring(row[4] or "")), g and (g.kind .. " " .. tostring(g.zone or g.n)))
		end
		local agreeBad = 0
		for _, on in ipairs({ true, false }) do
			setFlag("ZONE7", on)
			for r = 0, 2 do
				for _, pw in ipairs({ 0, 250, 2499, 2500, 2e6 - 1, 2e6, 2.2e6, 2.5e6 - 1, 2.5e6, 2.5e6 + 1, 3e6, 20e6 - 1, 20e6, 22e6, 25e6 - 1, 25e6, 26e6, 30e6, 100e6, 150e6, 1e12 }) do
					local a, b = ZoneGoal.goal(pw, r), ZG.nextGoal(pw, r)
					local same = (a == nil and b == nil) or (a ~= nil and b ~= nil and a.kind == b.kind and a.need == b.target and a.zone == b.zone and (a.kind ~= "rebirth" or a.n == b.rebirth))
					if not same then agreeBad += 1 end
				end
			end
		end
		check(agreeBad == 0, tag .. ": Z2 (M75-FR-1) the chip's goal = Config.ZoneGoals.nextGoal on 126 rows (ZONE7 on and off, runs 1 to 3)", agreeBad)
		ZoneGoal._power, ZoneGoal._rebirths = needLast, 0
		setFlag("ZONE7", false)
		zt()
		local rq = Config.Rebirth.REQUIRED
		check(ZoneGoal.view().goal.kind == "rebirth" and ZoneGoal.view().goal.need == rq[1], tag .. ": Z2 past the last zone the goal is the rebirth's Power", tostring(ZoneGoal.view().goal.need))
		check(ZoneGoal.view().text == ("REBIRTH at %s"):format(Kit.commas(rq[1])), tag .. ": Z2 'REBIRTH at ...'", ZoneGoal.view().text)
		ZoneGoal._rebirths = 1
		check(ZoneGoal.view().goal.need == rq[2], tag .. ": Z2 after a rebirth the next one's Power")
		ZoneGoal._rebirths = #rq
		zt()
		check(ZoneGoal.view() == nil and not zsnap().visible, tag .. ": Z2 every rebirth done: no chip")
		ZoneGoal._rebirths, ZoneGoal._power = 0, need2 * 0.5
		zt()

		-- Z3 hidden in a fight / the tutorial / a banner ---------------------------------------------------------------------------------------
		ZoneGoal._fight = true; zt()
		check(not zsnap().visible, tag .. ": Z3 hidden in a fight")
		ZoneGoal._fight = false; zt()
		ZoneGoal._tutorial = true; zt()
		check(not zsnap().visible, tag .. ": Z3 hidden while the tutorial holds")
		ZoneGoal._tutorial = false; zt()
		check(zsnap().visible, tag .. ": Z3 back after")
		EventBanner.onAnnounce({ key = "giantHere" })
		task.wait(0.25)
		zt()
		check(EventBanner.snapshot().stage ~= nil and zsnap().visible, tag .. ": Z3 a banner at the top does not hide the bottom-right chip")
		local guard = 0
		while (EventBanner.snapshot().stage or EventBanner.snapshot().queue > 0) and guard < 400 do
			T += 0.25
			EventBanner.tick(0.25)
			task.wait()
			guard += 1
		end
		zt()
		check(zsnap().visible, tag .. ": Z3 still there after the banner")

		-- Z5 display only -------------------------------------------------------------------------------------------------------------------
		check(zsnap().root ~= nil and not hasButton(zsnap().root), tag .. ": Z5 the chip has no button (display only, not in the pad chain)")

		-- overlap rows: a live Titan's small banner is up (the top slot's only permanent thing) ---------------------------------------------------------
		evState({ titan = { zone = 3, creatureId = "z3_t5", endsAt = T + 137 } })
		ZoneGoal._power = need2 * 0.5
		zt()
		MeterBar._state = { Count = 12200, Target = 17000, RestUntil = 0, FilledAt = 0 } -- METER-10X: 5-digit numbers (TARGET[8] = 17,000)
		MeterBar.build({ manual = true })
		mt()
		local rootW, rootH = root.AbsoluteSize.X / Kit.scale(), root.AbsoluteSize.Y / Kit.scale()
		local ko = Kit.keepOut(Vector2.new(rootW, rootH))
		local hr = rect(root, Hud.huss.instance())
		local hold = require(Ui.HussBar).parts()
		local holdR = hold and rect(root, hold.root)
		local ctr = require(Ui.Counters).instance()
		local ctrR = ctr and rect(root, ctr)
		local function clear(name, label, r, rr)
			check(not rr or not overlap(r, rr), tag .. ": L " .. label .. " clear of " .. name, rr and (fmt(r) .. " vs " .. fmt(rr)))
		end
		local function rowsAgainst(label, r)
			clear("the Huss button", label, r, hr)
			clear("the hold bar", label, r, holdR)
			clear("the counters", label, r, ctrR)
			if touch then
				clear("the jump button's keep-out", label, r, ko.jump)
				clear("the thumbstick zone", label, r, ko.thumb)
			end
			for _, nm in ipairs({ "Tiles", "TilesR", "TilesS", "TilesC" }) do
				local rc = root:FindFirstChild(nm)
				if rc and rc.Visible then
					for _, h in ipairs(rc:GetChildren()) do
						if h:IsA("GuiObject") and h.Visible and h.AbsoluteSize.X > 0 then
							clear(nm .. "." .. h.Name, label, r, rect(root, h))
						end
					end
				end
			end
			check(r.x0 >= 0 and r.x1 <= rootW and r.y0 >= 0 and r.y1 <= rootH, tag .. ": L " .. label .. " inside the screen", fmt(r))
		end
		local zs, ms = zsnap(), msnap()
		check(zs.visible and ms.visible, tag .. ": L zone chip and meter bar show together", tostring(zs.visible) .. tostring(ms.visible))
		check(not EventChip.snapshot().visible and EventChip.snapshot().root == nil, tag .. ": L no event chip exists")
		local zr, mr = rect(root, zs.root), rect(root, ms.root)
		rowsAgainst("zone chip", zr)
		rowsAgainst("meter bar", mr)
		clear("the zone chip", "meter bar", mr, zr)
		local eb = EventBanner.snapshot().banner
		if eb and eb.visible then
			local br = rect(root, eb.root)
			clear("the Titan's timer banner", "meter bar", mr, br)
			clear("the Titan's timer banner", "zone chip", zr, br)
		end
		check(zr.y1 - zr.y0 <= 32.5 and mr.y1 - mr.y0 <= 24.5, tag .. ": L the chip is one row (32) and the bar 24 high", fmt(zr) .. " " .. fmt(mr))
		-- H the corners
		check(zr.x1 > rootW * 0.5 and zr.y0 > rootH * 0.7, tag .. ": H the zone chip is in the bottom right", fmt(zr))
		if touch then
			check(zr.x1 <= ko.jump.x0 + 0.5, tag .. ": H touch: the zone chip is left of the jump button's keep-out", fmt(zr) .. " vs " .. fmt(ko.jump))
			check(zr.x1 <= hr.x0 + 0.5, tag .. ": H touch: the zone chip sits just left of the Huss button's holder on the bottom row", fmt(zr) .. " vs " .. fmt(hr))
			check(mr.x1 > rootW * 0.6 and mr.y0 < rootH * 0.3, tag .. ": H touch: the Huss Meter is in the top right", fmt(mr))
		else
			check(zr.x1 <= hr.x0 + 0.5 and zr.x1 > rootW * 0.5, tag .. ": H mouse: the zone chip is bottom right, left of the Huss button's holder", fmt(zr))
			check(mr.x0 < rootW * 0.2 and mr.y1 > rootH * 0.9, tag .. ": H mouse: the Huss Meter is in the bottom left", fmt(mr))
		end
		check(math.abs((mr.x0 + mr.x1) / 2 - rootW / 2) > rootW * 0.15, tag .. ": H the Huss Meter is out of the middle of the screen", fmt(mr))
		check(ms.root:GetAttribute("Corner") == (touch and "topRight" or "bottomLeft"), tag .. ": H the corner is named", tostring(ms.root:GetAttribute("Corner")))
		do -- METER-REWARD: the reward chip beside the bar (desktop right of it, touch left of it), what the top slot holds (debug)
			local sl = Hud.eventSlot()
			local parts = {}
			for _, ch in ipairs(sl and sl:GetChildren() or {}) do
				if ch:IsA("GuiObject") and ch.Visible then table.insert(parts, ch.Name .. fmt(rect(root, ch))) end
			end
			print(("ScreensM7Goals: INFO %s reward chip attr %s slot %s"):format(tag, tostring(msnap().root and msnap().root:GetAttribute("RewardChip")), table.concat(parts, " ")))
		end
		print(("ScreensM7Goals: INFO %s scale %.3f root %.0fx%.0f zone %s mode %s | meter %s mode %s corner %s | huss %s | jump keep-out %s thumb %s"):format(tag, Kit.scale(), rootW, rootH, fmt(zr), tostring(zs.mode), fmt(mr), tostring(ms.mode), tostring(ms.root:GetAttribute("Corner")), fmt(hr), fmt(ko.jump), fmt(ko.thumb)))
		-- the words are never cut: every goal text the chip can show, at every size
		local function whole(label)
			local z2 = zsnap()
			if z2.visible and z2.label then
				local lb = z2.label
				check(not string.find(lb.Text, "...", 1, true) and not string.find(lb.Text, "\u{2026}", 1, true), tag .. ": H " .. label .. " no ellipsis in '" .. lb.Text .. "'")
				check(lb.TextTruncate == Enum.TextTruncate.None, tag .. ": H " .. label .. " the label does not truncate")
				check(lb.TextBounds.X <= lb.AbsoluteSize.X + 1, tag .. ": H " .. label .. " '" .. lb.Text .. "' fits its box (" .. lb.TextBounds.X .. " of " .. lb.AbsoluteSize.X .. ")")
				local r2 = rect(root, z2.root)
				rowsAgainst("zone chip (" .. lb.Text .. ")", r2)
			end
		end
		local longest = nil
		for _, p in ipairs({ 0, need2, need3, needLast, needLast * 100 }) do
			ZoneGoal._power, ZoneGoal._rebirths = p, 0
			zt(); mt()
			whole("goal power " .. tostring(p))
		end
		ZoneGoal._power, ZoneGoal._rebirths = Config.Zones.POWER[Ids.creature(6, 1)] * 10, 0
		zt()
		whole("rebirth goal")
		check(zsnap().visible and zsnap().label.Text ~= "", tag .. ": H the full text shows when it fits (" .. tostring(zsnap().label and zsnap().label.Text) .. ")")
		-- wording chain: full -> compact -> short (the pure view; the chip picks by room)
		ZoneGoal._power = 0
		local vw = ZoneGoal.view()
		check(vw.text == ("ZONE 2 at %s"):format(Kit.commas(need2)) and vw.compact == ("ZONE 2: %s"):format(ZoneGoal.compact(need2)) and vw.short == "ZONE 2", tag .. ": H the wording chain", vw.text .. " | " .. vw.compact .. " | " .. vw.short)
		check(ZoneGoal.compact(2500) == "2.5K" and ZoneGoal.compact(1000000) == "1M" and ZoneGoal.compact(950) == "950" and ZoneGoal.compact(25000000) == "25M" and ZoneGoal.compact(1500000) == "1.5M", tag .. ": H compact numbers (2.5K, 1M, 950, 25M, 1.5M)")
		ZoneGoal._rebirths = 0
		ZoneGoal._power = need2 * 0.5
		zt(); mt()
		auditTree(tag .. " zone chip", zsnap().root, touch)
		auditTree(tag .. " meter bar", msnap().root, touch, true) -- the bar is clean text wells (no stud surface to count)
		check(msnap().root ~= nil and not hasButton(msnap().root), tag .. ": Z5 the meter bar has no button (display only)")

		-- Z4 READY ---------------------------------------------------------------------------------------------------------------------------
		sounds = {}
		ZoneGoal._power = need3
		T = T0
		ZoneGoal.onNotice({ kind = "zoneReady", n = 1 })
		ZoneGoal.onNotice({ kind = "zoneReady", n = "x" })
		ZoneGoal.onNotice("junk")
		ZoneGoal.onNotice({ kind = "other", n = 3 })
		zt()
		check(zsnap().ready == nil and zsnap().pending == nil, tag .. ": Z4 zone 1, garbage and other kinds are ignored")
		ZoneGoal.onNotice({ kind = "zoneReady", n = 3 })
		zt()
		s = zsnap()
		check(s.ready ~= nil and s.ready.n == 3, tag .. ": Z4 the READY moment starts for zone 3")
		check(s.view and s.view.text == "ZONE 3 READY!" and s.view.ready, tag .. ": Z4 the chip reads ZONE 3 READY!", s.view and s.view.text)
		check(s.plate and s.plate.BackgroundColor3 == C.cashGreen, tag .. ": Z4 the chip is green")
		check((sounds.zoneReady or 0) >= 1, tag .. ": Z4 the sound moment zoneReady is emitted", sounds.zoneReady)
		local owner, name = Arrow.aimed()
		check(owner == "zoneReady" and name == "zoneReady_3", tag .. ": Z4 the guide arrow aims at gate 3", tostring(owner) .. "/" .. tostring(name))
		check(s.aimed and s.aimed.untilT == T0 + ZG.ARROW_S or (s.aimed and math.abs(s.aimed.untilT - (T + ZG.ARROW_S)) < 5), tag .. ": Z4 the arrow lasts ARROW_S (" .. ZG.ARROW_S .. " s)")
		rowsAgainst("READY chip", rect(root, zsnap().root))
		zt(4)
		check(zsnap().ready == nil and zsnap().view.text ~= "ZONE 3 READY!", tag .. ": Z4 the chip is back to the goal after READY_S")
		check(select(1, Arrow.aimed()) == "zoneReady", tag .. ": Z4 the arrow is still on")
		zt(ZG.ARROW_S)
		check(select(1, Arrow.aimed()) ~= "zoneReady" and zsnap().aimed == nil, tag .. ": Z4 the arrow is gone after ARROW_S")
		-- a fight holds it, then it plays; and it is dropped when the wait is too long
		ZoneGoal._fight = true
		ZoneGoal.onNotice({ kind = "zoneReady", n = 2 })
		zt()
		check(zsnap().ready == nil and zsnap().pending ~= nil, tag .. ": Z4 a READY during a fight waits")
		ZoneGoal._fight = false
		zt()
		check(zsnap().ready ~= nil and zsnap().ready.n == 2 and zsnap().pending == nil, tag .. ": Z4 it plays when the fight is over")
		zt(10)
		ZoneGoal._fight = true
		ZoneGoal.onNotice({ kind = "zoneReady", n = 4 })
		zt(25)
		check(zsnap().pending == nil and zsnap().stats.dropped >= 1, tag .. ": Z4 a READY held for too long is dropped, not stacked")
		ZoneGoal._fight = false
		zt(ZG.ARROW_S)
		check(select(1, Arrow.aimed()) ~= "zoneReady", tag .. ": Z4 no arrow is left behind")
		pcall(function() Arrow.clear("zoneReady") end)

		-- the fight plate: the chip and the bar step aside ------------------------------------------------------------------------------------------
		ZoneGoal._fight, MeterBar._fight = nil, nil
		Hud.fight.show({ creatureId = "z1_t1", band = "hard", health = 150, maxHealth = 250, hearts = 3 })
		task.wait()
		zt(); mt()
		check(not zsnap().visible and not msnap().visible, tag .. ": L in a fight the zone chip and the meter bar are hidden (the event chip is icon-only under the plate)")
		Hud.fight.hide()
		task.wait()
		ZoneGoal._fight, MeterBar._fight = false, false
		zt(); mt()

		-- Meter ----------------------------------------------------------------------------------------------------------------------------------
		-- M1 flag off / no folder
		MeterBar._on = false
		mt()
		check(not msnap().visible and MeterBar.view() == nil, tag .. ": M1 HUSS_METER off: no bar even with state")
		MeterBar._on = true
		local keep = MeterBar._state
		MeterBar._state = nil
		mt()
		check(not msnap().visible, tag .. ": M1 no HussMeter folder and no state: no bar")
		MeterBar._state = keep
		MeterBar.build({ manual = true })
		mt()
		-- M2 fill
		ms = msnap()
		check(ms.visible and ms.view.mode == "fill" and ms.view.text == "SERVER HUSS METER 12,200 / 17,000" and ms.view.short == "12,200 / 17,000", tag .. ": M2 filling reads SERVER HUSS METER 12,200 / 17,000 (short: the count)", ms.view and ms.view.text)
		check(ms.bar and math.abs(ms.bar.value - 12200 / 17000) < 0.01 and ms.view.fill == C.plateBlue, tag .. ": M2 the bar is 0.72, plate blue", ms.bar and ms.bar.value)
		do -- METER-10X / METER-NAME: the drawn words fit inside the bar at this size (the words, or the count alone), never cut
			local lab = ms.bar and ms.bar.label
			local drawn = lab and lab.Text or ""
			check(lab ~= nil and (drawn == ms.view.text or drawn == ms.view.short) and lab.TextBounds.X <= lab.AbsoluteSize.X + 1 and lab.TextBounds.X <= ms.bar.frame.AbsoluteSize.X + 1 and not lab.TextScaled, tag .. ": M2 the drawn meter words fit the bar (" .. drawn .. ")", lab and ("%.0f > %.0f"):format(lab.TextBounds.X, lab.AbsoluteSize.X))
			if Kit.isMouse() then
				check(drawn == ms.view.text, tag .. ": M2 desktop shows the words SERVER HUSS METER with the 5-digit count", drawn)
			end
			local rr = rect(root, ms.root)
			check(rr.x0 >= -0.5 and rr.x1 <= rootW + 0.5 and rr.y0 >= -0.5 and rr.y1 <= rootH + 0.5, tag .. ": M2 the bar is on screen (design px)", fmt(rr) .. (" in %.0f x %.0f"):format(rootW, rootH))
		end
		-- M4 at most once per PUBLISH_S: a change inside the window is held, then applied
		MeterBar._state = { Count = 12300, Target = 17000, RestUntil = 0, FilledAt = 0 }
		mt()
		check(msnap().shown.count == 12200, tag .. ": M4 a change inside PUBLISH_S is held", msnap().shown.count)
		task.wait((MT.PUBLISH_S or 1) + 0.1)
		mt()
		check(msnap().shown.count == 12300, tag .. ": M4 and applied after it", msnap().shown.count)
		-- M3 near
		MeterBar._state = { Count = 15600, Target = 17000, RestUntil = 0, FilledAt = 0 }
		task.wait((MT.PUBLISH_S or 1) + 0.1)
		mt()
		ms = msnap()
		check(ms.view.mode == "near" and ms.view.fill == C.alarmOrange and ms.view.text == "ALMOST! 15,600 / 17,000", tag .. ": M3 near: orange, ALMOST! 15,600 / 17,000", ms.view.text)
		check((sounds.meterNear or 0) >= 1, tag .. ": M3 the sound moment meterNear", sounds.meterNear)
		-- M6 full: a new FilledAt (the first read at join is not a callout)
		sounds = {}
		MeterBar._state = { Count = 0, Target = 17000, RestUntil = T + MT.REST_S, FilledAt = T - 1 }
		task.wait((MT.PUBLISH_S or 1) + 0.1)
		mt()
		ms = msnap()
		check(ms.view.mode == "full" and ms.view.text == "FULL! 2x POWER" and ms.view.fill == C.cashGreen, tag .. ": M6 a new FilledAt: FULL! 2x POWER, green", ms.view.mode .. " " .. tostring(ms.view.text))
		check((sounds.meterFull or 0) == 1, tag .. ": M6 meterFull once", sounds.meterFull)
		task.wait(3.2)
		mt()
		-- M5 resting
		ms = msnap()
		local left = MT.REST_S
		check(ms.view.mode == "rest" and ms.view.fill == C.disabledGrey, tag .. ": M5 after the callout the bar rests, grey", ms.view.mode)
		check(ms.view.text == "RESTING 10:00" or ms.view.text == "RESTING 9:59", tag .. ": M5 RESTING from RestUntil (" .. left .. " s = 10:00)", ms.view.text)
		T += 48
		mt()
		check(MeterBar.view().text == "RESTING 9:12", tag .. ": M5 RESTING 9:12 after 48 s", MeterBar.view().text)
		check((sounds.meterRest or 0) == 1, tag .. ": M5 the sound moment meterRest once", sounds.meterRest)
		check(not hasText(msnap().root, "{"), tag .. ": M5 no raw placeholder on the bar")
		-- M7 hidden
		MeterBar._fight = true; mt()
		check(not msnap().visible, tag .. ": M7 hidden in a fight")
		MeterBar._fight = false; MeterBar._tutorial = true; mt()
		check(not msnap().visible, tag .. ": M7 hidden in the tutorial")
		MeterBar._tutorial = false; MeterBar._bag = false; mt()
		check(not msnap().visible, tag .. ": M7 hidden away from the bag and the plot")
		MeterBar._bag = true; mt()
		check(msnap().visible, tag .. ": M7 back when clear")
		rowsAgainst("meter bar (resting)", rect(root, msnap().root))
		-- M7 HUD: a toast or a notice at the top no longer hides the bar (it is in a corner)
		MeterBar._toast = nil
		Toasts.show("Test line", nil, 2)
		task.wait(0.3)
		mt()
		check(msnap().visible, tag .. ": M7 a toast does not hide the bar (it is in a corner)")
		EventBanner.onAnnounce({ key = "titanHourStart" })
		task.wait(0.3)
		mt()
		check(msnap().visible, tag .. ": M7 a notice does not hide the bar")
		local mr2 = rect(root, msnap().root)
		local stg = EventBanner.snapshot().stage
		if stg and stg.plate then
			clear("the notice plate", "meter bar", mr2, rect(root, stg.plate))
		end
		task.wait(2.5)
		do
			local guard2 = 0
			while (EventBanner.snapshot().stage or EventBanner.snapshot().queue > 0) and guard2 < 400 do
				T += 0.25
				EventBanner.tick(0.25)
				task.wait()
				guard2 += 1
			end
		end

		-- R the NEXT WEEK card ------------------------------------------------------------------------------------------------------------------
		Rewards.reset()
		Rewards._fire = function() end
		Rewards._now = function() return 1000000 end
		local cards = {}
		for i, row in ipairs(Config.Rewards.DAILY) do
			local c = { kind = row.kind }
			if row.kind == "boost" then c.boost, c.seconds = row.boost, row.seconds else c.cash = 1000 * i end
			if row.kind == "special" then c.creatureId = Ids.SPECIAL end
			cards[i] = c
		end
		local function feed(extra)
			Rewards.onQuote({ quoteKey = "k7", expiresAt = 1000300, day = 20000, index = 7, claimable = true, cards = cards, nextDayAt = 1000000 + 5 * 3600 })
			local st = { daily = { index = 7, claimable = true, lastDay = 19999, weeks = 0, nextDayAt = 1000000 + 5 * 3600 }, group = { rewarded = true, claimable = false, cash = 1500, seconds = 1800 }, invite = { total = 0, today = 0, cap = 5, cash = 1200 } }
			for k, val in pairs(extra or {}) do st[k] = val end
			Rewards.onState(st)
		end
		Rewards.start({ Hud = Hud })
		task.wait()
		local function body() return Hud.layer():FindFirstChild("Modal_Rewards") end
		local function nextCard() local b = body() return b and b:FindFirstChild("NextWeek", true) end
		local function reopen()
			Rewards.close(); task.wait(); Rewards.open(); task.wait(0.2)
		end
		feed({ nextSpecial = "sp_scrap", nextOwned = false })
		reopen()
		local nc = nextCard()
		check(nc ~= nil and hasText(nc, "NEXT WEEK") and hasText(nc, "???"), tag .. ": R unowned next special: 'NEXT WEEK ???'")
		check(nc ~= nil and nc:FindFirstChild("Silhouette", true) ~= nil, tag .. ": R with a black silhouette")
		if nc then
			local sil = nc:FindFirstChild("Silhouette", true)
			local tint = sil and sil:FindFirstChild("Head") and sil.Head.BackgroundColor3
			check(tint ~= nil and tint.R < 0.12 and tint.G < 0.14 and tint.B < 0.16, tag .. ": R the silhouette is black (the ink)", tint and tint:ToHex())
		end
		feed({ nextSpecial = nil, nextOwned = false })
		reopen()
		nc = nextCard()
		check(nc ~= nil and hasText(nc, "COMING SOON") and not hasText(nc, "???"), tag .. ": R one entry in the rotation: 'COMING SOON'")
		feed({ nextSpecial = "sp_champ", nextOwned = true })
		reopen()
		nc = nextCard()
		check(nc ~= nil and hasText(nc, N.creatures.sp_champ) and nc:FindFirstChild("Silhouette", true) == nil, tag .. ": R owned: its picture and name, no silhouette")
		feed({})
		reopen()
		check(nextCard() == nil, tag .. ": R the server sends no rotation fields (flag off there): no card")
		feed({ nextSpecial = "sp_scrap", nextOwned = false })
		setFlag("DAY7_ROTATION", false)
		reopen()
		check(nextCard() == nil, tag .. ": R DAY7_ROTATION off here: no card")
		setFlag("DAY7_ROTATION", true)
		reopen()
		nc = nextCard()
		check(nc ~= nil, tag .. ": R back on")
		local rb = body()
		if rb and nc then
			local nr = rect(root, nc)
			local br = rect(root, rb)
			check(nr.x0 >= br.x0 - 0.5 and nr.x1 <= br.x1 + 0.5 and nr.y0 >= br.y0 - 0.5, tag .. ": R the card is inside the body", fmt(nr) .. " in " .. fmt(br))
			for _, d in ipairs(rb:GetDescendants()) do
				if d.Name == "SpecialChip" and d:IsA("GuiObject") then
					check(not overlap(nr, rect(root, d)), tag .. ": R clear of the SPECIAL chip", fmt(nr) .. " vs " .. fmt(rect(root, d)))
				end
			end
			local strip = rb:FindFirstChild("Strip", true)
			if strip then
				check(nr.y1 <= rect(root, strip).y0 + 0.5, tag .. ": R the card sits in the chip band, above the strip", fmt(nr))
			end
			print(("ScreensM7Goals: INFO %s next-week card %s body %s"):format(tag, fmt(nr), fmt(br)))
			auditTree(tag .. " rewards", rb, touch)
		end
		Rewards.close()

		-- B the carry lines on the screen ---------------------------------------------------------------------------------------------------------
		Rebirth.start()
		task.wait()
		local function rebirthHas(str)
			Rebirth.close(); task.wait(); Rebirth.open(); task.wait(0.2)
			local lay = Hud.layer()
			local found = hasText(lay, str)
			return found
		end
		setFlag("CARRY_STACK", true)
		Rebirth.onProfile({ power = 0, rebirths = 0, spinTickets = 0, boughtCash = 0 })
		check(rebirthHas("Carry 2 bosses at once"), tag .. ": B rebirth 1's YOU GET lists 'Carry 2 bosses at once'")
		Rebirth.onProfile({ rebirths = 1 })
		check(rebirthHas("Carry 3 bosses at once"), tag .. ": B rebirth 2's YOU GET lists 'Carry 3 bosses at once'")
		Rebirth.onProfile({ rebirths = 2 })
		check(not rebirthHas("bosses at once"), tag .. ": B rebirth 3 adds no carry line")
		check(not hasText(Hud.layer(), "{"), tag .. ": B no raw placeholder on the screen")
		Rebirth.onProfile({ rebirths = 0 })
		Rebirth.openConfirm()
		task.wait(0.2)
		check(hasText(Hud.layer(), "carry 2 bosses at once, "), tag .. ": B the confirm text names it too")
		setFlag("CARRY_STACK", false)
		check(not rebirthHas("bosses at once") and not hasText(Hud.layer(), "{carry}"), tag .. ": B CARRY_STACK off: the M6 text, no placeholder left")
		Rebirth.close()

		-- G every flag off: nothing of it exists ------------------------------------------------------------------------------------------------
		ZoneGoal._on, MeterBar._on = false, false
		for _, f in ipairs({ "ZONE_GOALS", "HUSS_METER", "DAY7_ROTATION", "CARRY_STACK" }) do setFlag(f, false) end
		evState({})
		zt(); mt()
		check(not zsnap().visible and not msnap().visible, tag .. ": G all flags off: no zone chip, no meter bar")
		local stray = 0
		for _, d in ipairs(root:GetDescendants()) do
			if (d.Name == "ZoneGoalChip" or d.Name == "HussMeterBar") and d:IsA("GuiObject") and d.Visible then stray += 1 end
		end
		check(stray == 0, tag .. ": G no visible ZoneGoalChip / HussMeterBar in the HUD", stray)
		Rewards.reset()
		feed({ nextSpecial = "sp_scrap", nextOwned = false })
		reopen()
		check(nextCard() == nil, tag .. ": G no NEXT WEEK card")
		Rewards.close()

		ZoneGoal.destroy()
		MeterBar.destroy()
		EventChip.destroy()
		EventBanner.destroy()
		pcall(function() Arrow.clear("zoneReady") end)
		Rebirth.close()
		Hud.destroy()
		sounds = {}
	end
end)
if not ok then
	failed += 1
	print("ScreensM7Goals: ERROR " .. tostring(err))
end
offSound()
ZoneGoal._on, ZoneGoal._power, ZoneGoal._rebirths, ZoneGoal._now, ZoneGoal._tutorial, ZoneGoal._fight, ZoneGoal._reduced = nil, nil, nil, nil, nil, nil, nil
MeterBar._on, MeterBar._state, MeterBar._now, MeterBar._bag, MeterBar._tutorial, MeterBar._fight, MeterBar._toast, MeterBar._reduced = nil, nil, nil, nil, nil, nil, nil, nil
Ring._giantOn = nil
EventChip._now, EventChip._reduced, EventChip._calendarOn, EventChip._bossHoursOn = nil, nil, nil, nil
EventBanner._now, EventBanner._reduced = nil, nil
Rewards._fire, Rewards._now = nil, nil
pcall(function() ZoneGoal.destroy() end)
pcall(function() MeterBar.destroy() end)
pcall(function() EventChip.destroy() end)
pcall(function() EventBanner.destroy() end)
pcall(function() Arrow.clear("zoneReady") end)
pcall(function() Ring.stop() end)
pcall(function() Hud.destroy() end)
workspace:SetAttribute("HFB_Flag_ZONE7", zone7HookWas)
if flagsCopy then
	for name, v in pairs(savedFlags) do flagsCopy:SetAttribute(name, v) end
end
if createdFlags then
	local f = ReplicatedStorage:FindFirstChild(Features.FOLDER)
	if f then f:Destroy() end
end
for _, g in ipairs(StarterGui:GetChildren()) do
	if g.Name == "HussHud" then g:Destroy() end
end
print(("ScreensM7Goals: %d passed, %d failed"):format(passed, failed))
print(failed == 0 and "ScreensM7Goals: PASS" or "ScreensM7Goals: FAIL")
