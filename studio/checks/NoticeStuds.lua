if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M75-NOTICE-STUDS check (gui-m75improve, 2026-12-02; team/verification/m75-notice-studs.md). Edit mode, studio lock held, after a sync:
--   require(game.ServerStorage.DevSync:Clone()).run("checks/NoticeStuds.lua")
-- Optional: Workspace attribute NoticeStudsVp = 1..5 runs one viewport only (the MCP call stops near 60 s); unset runs all five.
-- Every notice the event banner can show (the 14 non-brief announcements) and the toasts (info, warn, good; Toasts.notice) at 874x402, 640x300,
-- 1024x768, 1280x720, 1920x1080: stud surface (a "Studs" tile on the plate, not white), the wording exactly as before, the text fits and sits in the
-- plate, the glyphs straight on the studs (REL-UI-1: Kit.studAudit strict), no overlap with the Huss button, hold bar, counters, slot stack and
-- right columns, inside the screen. The fight header's overlap is ScreensEvent E5 / FightHeader (run as regressions).
local StarterGui = game:GetService("StarterGui")
local StarterPlayer = game:GetService("StarterPlayer")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ui = StarterPlayer:WaitForChild("StarterPlayerScripts"):WaitForChild("Ui")
local Hud = require(Ui.Hud)
local Kit = require(Ui.Kit)
local Toasts = require(Ui.Toasts)
local EventBanner = require(Ui.EventBanner)
local Skin = require(ReplicatedStorage.Shared.Skin)
local C, N = Skin.Tokens.colors, Skin.Names

local VPS = {
	{ name = "phone 874x402", vp = Vector2.new(874, 402), mouse = false },
	{ name = "small phone 640x300", vp = Vector2.new(640, 300), mouse = false },
	{ name = "tablet 1024x768", vp = Vector2.new(1024, 768), mouse = false },
	{ name = "desktop 1280x720", vp = Vector2.new(1280, 720), mouse = true },
	{ name = "desktop 1920x1080", vp = Vector2.new(1920, 1080), mouse = true },
}
-- key, args, the words the player reads (as written before this change)
local ARGS = { zone = 3, creatureId = "z3_t5", userId = -5, count = 4, seconds = 30, minutes = 3 }
local NOTICES = {
	{ "titanSoon", ARGS, "A TITAN IS COMING TO ZONE 3!" },
	{ "titanBeaten", ARGS, "A player beat the Cannon Turtle!" },
	{ "titanMore", ARGS, "4 more players beat the Titan!" },
	{ "titanLeaving", ARGS, "The Titan leaves in 30 s!" },
	{ "titanGone", ARGS, "The Cannon Turtle Titan is gone." },
	{ "rushEnd", ARGS, "The Rare Rush in Zone 3 is over." },
	{ "titanBeatenGlobal", ARGS, "A Mythic Titan was beaten in another server!" },
	{ "giantSoon", ARGS, "THE GIANT WAKES IN 0:30!" },
	{ "giantLeaving", ARGS, "THE GIANT LEAVES IN 0:30!" },
	{ "giantGone", ARGS, "The giant has left. See you next Boss Hour." },
	{ "titanHourStart", ARGS, "TITAN HOUR! Titans keep coming." },
	{ "rushWeekendStart", ARGS, "RUSH WEEKEND! Rare Rushes all weekend." },
	{ "underdog", { zone = 3, creatureId = "z3_t5", userId = -5, count = 35 }, "UNDERDOG! A player beat Cannon Turtle at 3.5x their Power" }, -- M75-MERGE: the live Names.underdog has no "the" (unchanged in git; the expectation was wrong)
	{ "meterFull", ARGS, "HUSS METER FULL! 2x POWER FOR EVERYONE" },
}

local passed, failed = 0, 0
local function check(ok, what, detail)
	if ok then
		passed += 1
	else
		failed += 1
		print(("NoticeStuds: FAIL %s%s"):format(what, detail and (" [" .. tostring(detail) .. "]") or ""))
	end
end

local T0 = 1000000
local T = T0
EventBanner._now = function() return T end
local function snap() return EventBanner.snapshot() end
local function settled()
	local st = snap().stage
	if st then
		st.group.Position = UDim2.new(0.5, st.dx, 0, st.y)
		local sc = st.group:FindFirstChild("Shrink")
		if sc then sc.Scale = 1 end
	end
	return st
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
local function advance(sec, step)
	step = step or 0.5
	local left = sec
	while left > 1e-6 do
		local d = math.min(step, left)
		T += d
		EventBanner.tick(d)
		left -= d
	end
end
local function drain()
	local guard = 0
	while (snap().stage or snap().queue > 0) and guard < 400 do
		advance(0.25, 0.25)
		guard += 1
	end
end
local function textOf(tree)
	for _, d in ipairs(tree:GetDescendants()) do
		if d:IsA("TextLabel") and d.Name == "Text" then return d end
	end
end

-- the surface rules for one drawn plate (notice or toast)
local function surface(tag, root, plate, label, expected, touch)
	check(plate:FindFirstChild("Studs") ~= nil, tag .. ": the plate carries the stud tile (one grid)")
	local grids = 0
	for _, d in ipairs(plate:GetChildren()) do
		if d.Name == "Studs" then grids += 1 end
	end
	check(grids == 1, tag .. ": exactly one stud grid on the plate", grids)
	check(plate.BackgroundColor3 ~= C.white and plate:GetAttribute("TextWell") ~= true, tag .. ": not a flat white well", tostring(plate.BackgroundColor3))
	check(label ~= nil and label.Text == expected, tag .. ": wording unchanged", label and label.Text)
	if label then
		check(label.TextFits and label.TextBounds.X <= label.AbsoluteSize.X + 1 and label.TextBounds.Y <= label.AbsoluteSize.Y + 1, tag .. ": the text fits its label", ("bounds %.0fx%.0f label %.0fx%.0f"):format(label.TextBounds.X, label.TextBounds.Y, label.AbsoluteSize.X, label.AbsoluteSize.Y))
		check(label.AbsolutePosition.Y >= plate.AbsolutePosition.Y - 1 and label.AbsolutePosition.Y + label.AbsoluteSize.Y <= plate.AbsolutePosition.Y + plate.AbsoluteSize.Y + 1, tag .. ": the text sits inside the plate")
		check(Kit.contrast(label.TextColor3, plate.BackgroundColor3) >= 3 or label:FindFirstChild("Outline") ~= nil, tag .. ": readable (outlined white words)")
	end
	local a = Kit.studAudit(plate, true)
	-- M75-MERGE: Kit.studAudit walks the plate's DESCENDANTS only, so a plain plate checked 0 surfaces; the plate itself is judged here by
	-- the same rule (its Studs tile seen: Kit.studAlpha at or over the threshold), and no studded child may be flat or weak
	local st = plate:FindFirstChild("Studs")
	local need = if st and st:GetAttribute("Quiet") == true then Kit.STUD_MIN_ALPHA_QUIET else Kit.STUD_MIN_ALPHA
	local alpha = if st and st:IsA("ImageLabel") then Kit.studAlpha(st) else 0
	check(alpha >= need and #a.flat == 0 and #a.weak == 0, tag .. ": the stud audit passes (tile visible)", ("plate alpha %.2f need %.2f %s"):format(alpha, need, tostring(a.flat[1] or a.weak[1] or "")))
	check(#(a.underText or {}) + #(a.layoutSkipped or {}) == 0, tag .. ": every glyph straight on the studs and readable", (a.underText or {})[1] or (a.layoutSkipped or {})[1])
	local au = Kit.audit(plate)
	check(#au.smallText == 0, tag .. ": no text under 14 px on screen", au.smallText[1] and (au.smallText[1].name .. (" %.1f px"):format(au.smallText[1].px)))
end

local sel = workspace:GetAttribute("NoticeStudsVp")
for _, g in ipairs(StarterGui:GetChildren()) do
	if g.Name == "HussHud" then g:Destroy() end
end
local ok, err = pcall(function()
	for vi, v in ipairs(VPS) do
		if sel == nil or sel == vi then
			local touch = not v.mouse
			Hud.build(StarterGui, { viewport = v.vp, mouse = v.mouse })
			local root = Hud.root()
			Toasts.build(root)
			for i, n in ipairs({ "shop", "rebirth", "settings", "bag" }) do
				Hud.tile(n, N.ui.tiles[n], i, function() end)
			end
			Hud.huss.setMode("bag")
			task.wait()
			T = T0
			EventBanner.build({ manual = true })
			EventBanner._reduced = false
			task.wait()
			local slot = Hud.eventSlot()
			local rootW = root.AbsoluteSize.X / Kit.scale()
			local ctr = require(Ui.Counters).instance()
			for _, n in ipairs(NOTICES) do
				local key, args, expected = n[1], n[2], n[3]
				local tag = v.name .. " " .. key
				EventBanner.onAnnounce({ key = key, zone = args.zone, creatureId = args.creatureId, userId = args.userId, count = args.count, seconds = args.seconds, minutes = args.minutes })
				task.wait(0.25)
				local st = settled()
				check(st ~= nil and st.kind == "notice" and st.key == key, tag .. ": a notice shows", st and (st.kind .. "/" .. st.key))
				if st then
					local label = textOf(st.plate)
					surface(tag, root, st.plate, label, expected, touch)
					local pr = rect(root, st.plate)
					local hr = rect(root, Hud.huss.instance())
					local bp = require(Ui.HussBar).parts()
					local barR = bp and rect(root, bp.root)
					check(not overlap(pr, hr), tag .. ": clear of the Huss button", fmt(pr) .. " vs " .. fmt(hr))
					check(not barR or not overlap(pr, barR), tag .. ": clear of the hold bar", barR and (fmt(pr) .. " vs " .. fmt(barR)))
					check(not ctr or not overlap(pr, rect(root, ctr)), tag .. ": clear of the counters")
					for _, nm in ipairs({ "Tiles", "TilesR", "TilesS" }) do
						local rc = root:FindFirstChild(nm)
						local rr = rc and rc.Visible and rect(root, rc)
						check(not rr or not overlap(pr, rr), tag .. ": clear of " .. nm, rr and (fmt(pr) .. " vs " .. fmt(rr)))
					end
					check(pr.x0 >= 0 and pr.x1 <= rootW, tag .. ": inside the screen", fmt(pr))
					check(pr.x1 - pr.x0 <= 340 + 1 and pr.y1 - pr.y0 <= 76 + 1, tag .. ": size as before (<= 340 x 76 design px)", fmt(pr))
					if key == "underdog" then
						print(("NoticeStuds: INFO %s underdog plate %s fill %s"):format(v.name, fmt(pr), tostring(st.plate.BackgroundColor3)))
					end
				end
				drain()
			end
			-- the toasts: info (was white), warn, good, and a Profile.Notice line
			local cases = {
				{ "info", "Your base is full. Free a spot first." },
				{ "warn", "Not enough cash." },
				{ "good", "A boss was sent to your crate." },
			}
			for _, cse in ipairs(cases) do
				local tag = v.name .. " toast " .. cse[1]
				local plate = Toasts.show(cse[2], cse[1])
				task.wait(0.3)
				if plate then
					plate:FindFirstChild("Pop")
					local pop = plate:FindFirstChild("Pop")
					if pop and pop:IsA("UIScale") then pop.Scale = 1 end
				end
				check(plate ~= nil, tag .. ": a toast shows")
				if plate then
					surface(tag, root, plate, textOf(plate), cse[2], touch)
					local pr = rect(root, plate)
					check(pr.x0 >= 0 and pr.x1 <= rootW, tag .. ": inside the screen", fmt(pr))
					local hr = rect(root, Hud.huss.instance())
					check(not overlap(pr, hr), tag .. ": clear of the Huss button", fmt(pr) .. " vs " .. fmt(hr))
					local rr = root:FindFirstChild("Tiles")
					check(not (rr and rr.Visible) or not overlap(pr, rect(root, rr)), tag .. ": clear of the slot stack")
				end
				for _, c in ipairs(Toasts.instance():GetChildren()) do
					if c:IsA("Frame") then c:Destroy() end
				end
			end
			Toasts.notice("spotsFull")
			task.wait(0.3)
			local nt = Toasts.instance():FindFirstChild("Toast")
			check(nt ~= nil and nt:FindFirstChild("Studs") ~= nil and nt.BackgroundColor3 ~= C.white, v.name .. ": Toasts.notice (spotsFull) is a stud plate, not white")
			for _, c in ipairs(Toasts.instance():GetChildren()) do
				if c:IsA("Frame") then c:Destroy() end
			end
			EventBanner.destroy()
			for _, g in ipairs(StarterGui:GetChildren()) do
				if g.Name == "HussHud" then g:Destroy() end
			end
		end
	end
end)
EventBanner._now = nil
EventBanner._reduced = nil
for _, g in ipairs(StarterGui:GetChildren()) do
	if g.Name == "HussHud" then g:Destroy() end
end
if not ok then
	failed += 1
	print("NoticeStuds: FAIL script error: " .. tostring(err))
end
print(("NoticeStuds: %s %d passed, %d failed"):format(failed == 0 and "PASS" or "FAIL", passed, failed))
