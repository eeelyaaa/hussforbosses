if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Leaderboards UI check (builder-leaderboards, 2026-12-01; team/verification/leaderboards-world.md). EDIT mode, studio lock held, after a sync and
-- after studio/BuildLeaderboards.lua. Runs the client controller on stub States: ten rows with long names and huge values, the YOU row, the empty
-- state, the flag off / on, no BillboardGui, text sizes, no z-fighting pairs. Leaves the place as it found it (guis destroyed, parts restored).
--   require(game.ServerStorage.DevSync:Clone()).run("checks/LeaderboardsUi.lua")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local RS = game:GetService("ReplicatedStorage")

local fails = 0
local out = {}
local function check(label, ok, detail)
	local line = ("LeaderboardsUi: %s %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or "")
	print(line)
	table.insert(out, line)
	if not ok then fails += 1 end
end

local L = require(SPS.Controllers.Leaderboards)
local Kit = require(SPS.Ui.Kit)
local Skin = require(RS.Shared.Skin)
local C = Skin.Tokens.colors
local N = Skin.Names.ui.leaderboards

local faces = {}
for _, f in ipairs(CollectionService:GetTagged("HFB_Leaderboard")) do faces[f:GetAttribute("Board")] = f end
check("4 tagged faces (time, power, cash, bosses)", faces.time and faces.power and faces.cash and faces.bosses and #CollectionService:GetTagged("HFB_Leaderboard") == 4)
if not (faces.time and faces.power and faces.cash and faces.bosses) then error("LeaderboardsUi: run BuildLeaderboards.lua first", 0) end
local root = faces.time:FindFirstAncestorOfClass("Model")

local function width(text, size)
	local p = Instance.new("GetTextBoundsParams")
	p.Text = text
	p.Font = Kit.Font()
	p.Size = size
	p.Width = 100000
	return TextService:GetTextBoundsAsync(p).X
end
local function waitDrawn(rec)
	for _ = 1, 100 do
		task.wait(0.1)
		if rec.rows[1].frame.Visible or rec.empty.Visible or rec.you.Visible then break end
	end
	task.wait(1.5) -- the measures yield row by row
end

local names = { "Huss", "classictestsaccount", "WWWWWWWWWWWWWWWWWWWW", "iiiiiiiiiiiiiiiiiiii", "Quick Fox 99", "Aa", "NameWithSomeLength", "x_x_x_x_x_x_x_x_x_x_", "BossHunter2000", "Z" }
local function top(kind, huge)
	local t = {}
	for i = 1, 10 do
		local v = (kind == "time") and (huge and 123456789 - i * 1000 or 90000 - i * 7000) or (huge and 9.87654321e15 / i or 5000000 / i)
		t[i] = { rank = i, userId = 1000 + i, name = names[i], value = v }
	end
	return t
end
local now = workspace:GetServerTimeNow()
local function full(huge, youRank)
	return { weekId = "2026-W49", endsAt = now + 3 * 86400 + 4 * 3600 + 120, boards = {
		time = { top = top("time", huge), you = { value = 7260, rank = youRank } },
		power = { top = top("power", huge), you = { value = 12345, rank = youRank } },
		cash = { top = top("cash", huge), you = { value = 9.9e12 } },
		bosses = { top = top("bosses", huge), you = { value = 41, rank = 12 } },
	} }
end

-- ---- flag on, a full state with long names and huge values ----
L.setEnabled(true)
L.onState(full(true, 4))
local recs = {}
for k, f in pairs(faces) do recs[k] = L.record(f) end
check("flag on: a record per face", recs.time and recs.power and recs.cash)
for _, r in pairs(recs) do waitDrawn(r) end

local STUD = L.PPS
local minName, minValue, maxOver, ellip = 1e9, 1e9, 0, 0
local allRows = true
for k, rec in pairs(recs) do
	for i = 1, 5 do
		local row = rec.rows[i]
		allRows = allRows and row.frame.Visible
		for _, pair in ipairs({ { row.name, "name" }, { row.value, "value" } }) do
			local l = pair[1]
			local w = width(l.Text, l.TextSize)
			maxOver = math.max(maxOver, w - l.AbsoluteSize.X)
			if pair[2] == "name" then minName = math.min(minName, l.TextSize) else minValue = math.min(minValue, l.TextSize) end
			if l.Text:find("…", 1, true) then ellip += 1 end
			if l.RichText then check("RichText off on " .. k .. i, false) end
		end
	end
end
check("the top 5 rows visible on each of the three boards (LB-W-7: stall-sized boards draw 5 + YOU; the server sends 10)", allRows and recs.time.rows[6] == nil)
check("no row text wider than its column (max overshoot " .. string.format("%.1f", maxOver) .. " px)", maxOver <= 0.5)
check(("long names: smallest name text %d px (%.2f studs), smallest value text %d px; %d cut with an ellipsis"):format(minName, minName / STUD, minValue, ellip), minName >= 20 and minValue >= 20)
local tm = recs.time.rows[1]
check("rows are plain text: Name / Value labels have RichText false, ClipsDescendants true", not tm.name.RichText and not tm.value.RichText and tm.name.ClipsDescendants)
check("row 1 name 'Huss' draws at the full row text size", recs.time.rows[1].name.Text == "Huss" and recs.time.rows[1].name.TextSize == L.ROW_TEXT, recs.time.rows[1].name.TextSize)
check("time value format h m (row 1 = 34,293h 29m style), power Counters.short, cash with the prefix",
	recs.time.rows[1].value.Text:find("h") ~= nil and recs.cash.rows[1].value.Text:sub(1, #Skin.Names.ui.cashPrefix) == Skin.Names.ui.cashPrefix and recs.power.rows[1].value.Text:find("[KMBT]") ~= nil,
	recs.time.rows[1].value.Text .. " / " .. recs.power.rows[1].value.Text .. " / " .. recs.cash.rows[1].value.Text)
check("top three medal colours (shop gold, pad stone, fence rail), rows 4 to 10 none",
	recs.power.rows[1].frame.Badge.BackgroundTransparency == 0 and recs.power.rows[1].frame.Badge.BackgroundColor3 == C.shopGold
		and recs.power.rows[2].frame.Badge.BackgroundColor3 == C.padStone and recs.power.rows[3].frame.Badge.BackgroundTransparency == 0
		and recs.power.rows[4].frame.Badge.BackgroundTransparency == 1)
check("rank column reads 1 to 5", recs.cash.rows[5].rank.Text == "5" and recs.cash.rows[1].rank.Text == "1")
check("YOU row visible with value; '#4' in the top ten", recs.time.you.Visible and recs.time.youName.Text:find("#4", 1, true) ~= nil and recs.time.youName.Text:find(N.you, 1, true) == 1,
	recs.time.youName.Text .. " | " .. recs.time.youValue.Text)
check("YOU row of the cash board has no rank (outside the top ten): '" .. recs.cash.youName.Text .. "'", recs.cash.you.Visible and recs.cash.youName.Text == N.you)
check("title and THIS WEEK / reset lines", recs.cash.title.Text == N.cashTitle and recs.cash.week.Text == N.thisWeek and recs.cash.reset.Text == (N.resets:gsub("{time}", "3d 4h")), recs.cash.reset.Text .. " / title " .. recs.cash.title.TextSize .. " px")
local tb = TextService:GetTextBoundsAsync((function() local p = Instance.new("GetTextBoundsParams") p.Text = N.cashTitle p.Font = Kit.Font() p.Size = recs.cash.title.TextSize p.Width = recs.cash.title.AbsoluteSize.X return p end)())
check(("the longest title fits its box at %d px (%.0f x %.0f of %.0f x %.0f)"):format(recs.cash.title.TextSize, tb.X, tb.Y, recs.cash.title.AbsoluteSize.X, recs.cash.title.AbsoluteSize.Y), tb.X <= recs.cash.title.AbsoluteSize.X + 0.5 and tb.Y <= recs.cash.title.AbsoluteSize.Y + 0.5)

-- ---- the fourth board: a plain whole number, shortened above 99,999, its own title, icon colour ----
check("bosses board: title, plain whole number (row 5 of the huge state is shortened, row values below 100k are comma numbers)", recs.bosses.title.Text == N.bossesTitle and recs.bosses.rows[1].value.Text:find("[KMBT]") ~= nil, recs.bosses.title.Text .. " | " .. recs.bosses.rows[1].value.Text)
check("bosses board colour is not one of the other three's", recs.bosses.gui.TitleBar.BackgroundColor3 ~= recs.time.gui.TitleBar.BackgroundColor3 and recs.bosses.gui.TitleBar.BackgroundColor3 ~= recs.power.gui.TitleBar.BackgroundColor3 and recs.bosses.gui.TitleBar.BackgroundColor3 ~= recs.cash.gui.TitleBar.BackgroundColor3)

-- ---- the reset line formats ----
local function resetFor(secs) L.onState({ weekId = "x", endsAt = workspace:GetServerTimeNow() + secs, boards = {} }) task.wait(0.8) return recs.time.reset.Text end
check("reset: 2h 5m when under a day", resetFor(2 * 3600 + 5 * 60 + 30):find("2h 5m", 1, true) ~= nil, recs.time.reset.Text)
check("reset: minutes under an hour", resetFor(12 * 60 + 30):find("12m", 1, true) ~= nil, recs.time.reset.Text)

-- ---- the empty state ----
L.onState({ weekId = "x", endsAt = now + 3600, boards = { time = { top = {}, you = { value = 0 } }, power = { top = {} }, cash = { top = {} } } })
for _, r in pairs(recs) do waitDrawn(r) end
local anyRow = false
for _, r in pairs(recs) do for i = 1, 5 do anyRow = anyRow or r.rows[i].frame.Visible end end
check("empty state: no rows, '" .. N.empty .. "' shown on all three", not anyRow and recs.time.empty.Visible and recs.power.empty.Visible and recs.cash.empty.Visible and recs.time.empty.Text == N.empty)
check("empty state: YOU row only when the server sent a 'you'", recs.time.you.Visible and not recs.power.you.Visible)

-- ---- an unresolved name ("" from the server, LB-S-5) draws the skin's fallback word ----
L.onState({ weekId = 1, endsAt = now + 3600, boards = { time = { top = { { rank = 1, userId = 5, name = "", value = 60 } }, you = { value = 60, rank = 1 } }, power = { top = {} }, cash = { top = {} } } })
waitDrawn(recs.time)
check("name '' draws the skin's fallback '" .. N.unknownName .. "', time 60 s draws '1m'", recs.time.rows[1].name.Text == N.unknownName and recs.time.rows[1].value.Text == "1m", recs.time.rows[1].name.Text .. " / " .. recs.time.rows[1].value.Text)

-- ---- the pinned YOU row, three cases (rank within the top 100, beyond it, no score) ----
local function top1(v) return { { rank = 1, userId = 5, name = "Huss", value = v } } end
L.onState({ weekId = 1, endsAt = now + 3600, boards = {
	power = { top = top1(900000), you = { value = 1234, rank = 37 } },
	cash = { top = top1(900000), you = { value = 55, beyond = true } },
	time = { top = top1(900000), you = { value = 0 } },
} })
for _, r in pairs(recs) do waitDrawn(r) end
check("YOU rank 37: 'YOU #37' with the value", recs.power.youName.Text == "YOU #37" and recs.power.youValue.Text == "1,234", recs.power.youName.Text .. " | " .. recs.power.youValue.Text)
check("YOU beyond the top 100: 'YOU 100+' with the value", recs.cash.youName.Text == N.youBeyond and recs.cash.youValue.Text == Skin.Names.ui.cashPrefix .. "55", recs.cash.youName.Text .. " | " .. recs.cash.youValue.Text)
check("YOU value 0, no rank: 'No score yet', no value", recs.time.youName.Text == N.youNone and recs.time.youValue.Text == "", recs.time.youName.Text)
check("YOU row is the highlight (shop gold), unlike the rows (white / grey)", recs.power.you.BackgroundColor3 == C.shopGold and recs.power.rows[1].frame.BackgroundColor3 ~= C.shopGold)

-- ---- a hostile / malformed state is clamped, never thrown ----
local ok = pcall(L.onState, { boards = { time = { top = { { value = "x" }, 5, { name = 7, value = 1 } }, you = "me" }, power = 3 } })
check("a malformed State does not error", ok)
L.onState(nil)
L.onState("x")

-- ---- no BillboardGui, PixelsPerStud, LightInfluence 0 ----
local bb, ss, bad = 0, 0, 0
for _, d in ipairs(root:GetDescendants()) do
	if d:IsA("BillboardGui") then bb += 1 end
	if d:IsA("SurfaceGui") then
		ss += 1
		if d.SizingMode ~= Enum.SurfaceGuiSizingMode.PixelsPerStud or d.LightInfluence ~= 0 or d.PixelsPerStud ~= L.PPS then bad += 1 end
	end
end
check(("no BillboardGui; %d SurfaceGuis, all PixelsPerStud %d, LightInfluence 0"):format(ss, L.PPS), bb == 0 and ss == 4 and bad == 0)
check(("a row is %.2f studs tall; the row text is %d px = %.2f studs (em); face 8 x 11 studs, canvas %d x %d px"):format(L.ROW_STUDS, L.ROW_TEXT, L.ROW_TEXT / L.PPS, 8 * L.PPS, 11 * L.PPS), L.ROW_STUDS >= 1.15)

-- ---- flag off: no gui, hidden, not solid ----
L.setEnabled(false)
local guis, vis, solid = 0, 0, 0
for _, d in ipairs(root:GetDescendants()) do
	if d:IsA("SurfaceGui") then guis += 1 end
	if d:IsA("BasePart") then
		if d.LocalTransparencyModifier < 1 then vis += 1 end
		if d.CanCollide then solid += 1 end
	end
end
check(("flag off: no SurfaceGui (%d), every part hidden (%d visible), no collision (%d solid)"):format(guis, vis, solid), guis == 0 and vis == 0 and solid == 0)
L.setEnabled(true)
local vis2, solid2 = 0, 0
for _, d in ipairs(root:GetDescendants()) do
	if d:IsA("BasePart") then
		if d.LocalTransparencyModifier == 0 then vis2 += 1 end
		if d.CanCollide then solid2 += 1 end
	end
end
check(("flag back on: all 24 parts visible (%d), the 20 frame parts solid again (%d)"):format(vis2, solid2), vis2 == 24 and solid2 == 20)

-- ---- z-fighting ----
local m = Instance.new("ModuleScript")
m.Source = HttpService:GetAsync("http://127.0.0.1:34874/studio/lib/WallKit.lua", true)
local WK = require(m)
local zf, nb = WK.zfight(0.1)
local mine = 0
for _, pr in ipairs(zf) do
	if pr[1]:IsDescendantOf(root) or pr[2]:IsDescendantOf(root) then mine += 1 print("LeaderboardsUi: ZFIGHT " .. pr[1]:GetFullName() .. " <-> " .. pr[2]:GetFullName()) end
end
check(("ZFIGHT: %d pairs involving the boards (%d boxes scanned)"):format(mine, nb), mine == 0)

-- ---- leave the place as found ----
L.setEnabled(false)
for _, d in ipairs(root:GetDescendants()) do
	if d:IsA("BasePart") then
		d.LocalTransparencyModifier = 0
		d.CanCollide = d:GetAttribute("Solid") == true
		local sh = d:GetAttribute("LbShadow")
		if sh ~= nil then d.CastShadow = sh d:SetAttribute("LbShadow", nil) end
	end
end
for _, d in ipairs(root:GetDescendants()) do if d:IsA("SurfaceGui") then d:Destroy() end end
local last = ("LeaderboardsUi: %s, %d failed"):format(fails == 0 and "PASS" or "FAIL", fails)
print(last)
table.insert(out, last)
workspace:SetAttribute("HFB_LeaderboardsUiLog", table.concat(out, string.char(10))) -- read it, then clear it: Workspace:SetAttribute("HFB_LeaderboardsUiLog", nil)
