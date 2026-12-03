if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- BoardPower client probe (M75-BOARD-PWR): for each step the server announces, finds that plot's board and checks BOTH faces: the name, the Power
-- row (text equals Counters.short of the value, i.e. the HUD's format; hidden when no owner), that the name and the row do not overlap and both
-- fit one line, that the gui is in studs and no BillboardGui or new Part exists on the board (z-fight 0).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")
local SPS = Players.LocalPlayer:WaitForChild("PlayerScripts")
local NameBoards = require(SPS:WaitForChild("Controllers"):WaitForChild("NameBoards"))
local Counters = require(SPS:WaitForChild("Ui"):WaitForChild("Counters"))
local ev = game:GetService("ReplicatedStorage"):WaitForChild("BoardPowerProbe")
local fails = 0
local function check(label, ok, detail)
	if not ok then fails += 1 end
	ev:FireServer(("BOARDPOWER CLI %s %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
end
-- the stand-in owner (-5) is not a real Player: the seam answers for it
NameBoards._powerFor = function(uid)
	if uid == -5 then return workspace:GetAttribute("BoardPowerOther") end
	return nil
end
local function findBoard(id)
	for _, b in ipairs(CollectionService:GetTagged("HFB_NameBoard")) do
		local m = b.Parent
		if m and m:GetAttribute("PlotId") == id then return b end
	end
end
-- M75-MERGE: the stand-in owner has no Player, so no Stat_power attribute signal fires when its Power moves; a real owner's change is
-- the Player attribute signal (proved on the own plot above). The seam's change is told to the boards here, as that signal would.
workspace:GetAttributeChangedSignal("BoardPowerOther"):Connect(function()
	for _, b in ipairs(CollectionService:GetTagged("HFB_NameBoard")) do NameBoards.apply(b) end
end)
local function fits(l, text)
	local p = Instance.new("GetTextBoundsParams")
	p.Text = text p.Font = l.FontFace p.Size = l.TextSize p.Width = 100000
	local ok, bounds = pcall(TextService.GetTextBoundsAsync, TextService, p)
	return ok and bounds.X <= l.AbsoluteSize.X + 1, ok and bounds or nil
end
local function run(raw)
	local _, id, name, pv, label = raw:match("^(%d+)|(%d+)|(.-)|(.-)|(.*)$")
	id = tonumber(id)
	local b
	for _ = 1, 24 do b = findBoard(id) if b then break end task.wait(0.25) end
	if not b then check(label .. ": board of plot " .. id .. " is streamed in", false) return end
	local expectP = ""
	if pv ~= "" and name ~= "" then expectP = Counters.short(tonumber(pv)) end
	local labels, powers = NameBoards.labels(b), NameBoards.powerLabels(b)
	check(label .. ": two faces, two Power rows", #labels == 2 and #powers == 2)
	local parts = 0
	for _, d in ipairs(b:GetDescendants()) do if d:IsA("BasePart") then parts += 1 end end
	check(label .. ": z-fight 0 - no extra Part on the board, no BillboardGui", parts == 0 and b:FindFirstChildWhichIsA("BillboardGui", true) == nil, parts)
	for i, l in ipairs(labels) do
		local g = l.Parent
		local pl = powers[i]
		local row = pl.Parent
		local face = g.Face.Name
		check(("%s: %s name == %q"):format(label, face, name), l.Text == (name), l.Text)
		check(("%s: %s Power text == %q"):format(label, face, expectP), pl.Text == expectP, pl.Text)
		check(label .. ": " .. face .. " Power row visible iff shown", row.Visible == (expectP ~= ""))
		check(label .. ": " .. face .. " gui in studs (PixelsPerStud)", g.SizingMode == Enum.SurfaceGuiSizingMode.PixelsPerStud and g:IsA("SurfaceGui"))
		if name ~= "" then
			local okN = fits(l, l.Text)
			check(label .. ": " .. face .. " name fits one line", okN, ("size %d label %.0fx%.0f"):format(l.TextSize, l.AbsoluteSize.X, l.AbsoluteSize.Y))
			check(label .. ": " .. face .. " name inside the face", l.AbsolutePosition.X >= g.AbsolutePosition.X and l.AbsolutePosition.X + l.AbsoluteSize.X <= g.AbsolutePosition.X + g.AbsoluteSize.X + 1)
		end
		if expectP ~= "" then
			local rowBottom = row.AbsolutePosition.Y + row.AbsoluteSize.Y
			check(label .. ": " .. face .. " name above the Power row (no overlap)", l.AbsolutePosition.Y + l.AbsoluteSize.Y <= row.AbsolutePosition.Y + 1, ("name bottom %.0f row top %.0f"):format(l.AbsolutePosition.Y + l.AbsoluteSize.Y, row.AbsolutePosition.Y))
			check(label .. ": " .. face .. " row inside the face", rowBottom <= g.AbsolutePosition.Y + g.AbsoluteSize.Y + 1)
			local okP = fits(pl, pl.Text)
			local icon = row:FindFirstChild("PowerIcon")
			check(label .. ": " .. face .. " fist icon + number fit the row", okP and icon ~= nil and icon.AbsoluteSize.X > 0 and (pl.AbsolutePosition.X + pl.AbsoluteSize.X) <= (row.AbsolutePosition.X + row.AbsoluteSize.X + 1), icon and ("icon %.0f px, text %.0f px wide"):format(icon.AbsoluteSize.X, pl.AbsoluteSize.X))
			check(label .. ": " .. face .. " the icon is the Power fist (ImageLabel)", icon ~= nil and icon:IsA("ImageLabel"))
			ev:FireServer(("BOARDPOWER CLI info %s %s nameSize=%d powerSize=%d guiAbs=%.0fx%.0f"):format(label, face, l.TextSize, pl.TextSize, g.AbsoluteSize.X, g.AbsoluteSize.Y))
		end
	end
	if pv == "12700" then check(label .. ": 12700 reads 12.7K (the HUD format)", powers[1].Text == "12.7K", powers[1].Text) end
	if pv == "1234567" then check(label .. ": 1234567 reads 1.2M", powers[1].Text == "1.2M", powers[1].Text) end
end
local last
local function onStep()
	local v = workspace:GetAttribute("BoardPowerStep")
	if v == last then return end
	last = v
	if v == "done" then ev:FireServer(("BOARDPOWER-CLIENT-DONE fails=%d"):format(fails)) return end
	if type(v) == "string" then task.spawn(run, v) end
end
workspace:GetAttributeChangedSignal("BoardPowerStep"):Connect(onStep)
onStep()
