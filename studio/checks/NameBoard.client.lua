if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- NameBoard client probe: for each step the server announces, finds that plot's board, checks both faces' text and that it fits.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")
local SPS = Players.LocalPlayer:WaitForChild("PlayerScripts")
local NameBoards = require(SPS:WaitForChild("Controllers"):WaitForChild("NameBoards"))
local ev = game:GetService("ReplicatedStorage"):WaitForChild("NameBoardProbe")
local fails = 0
local function check(label, ok, detail)
	if not ok then fails += 1 end
	ev:FireServer(("NAMEBOARD CLI %s %s%s"):format(ok and "PASS" or "FAIL", label, detail and (" | " .. tostring(detail)) or ""))
end
local function findBoard(id)
	for _, b in ipairs(CollectionService:GetTagged("HFB_NameBoard")) do
		local m = b.Parent
		if m and m:GetAttribute("PlotId") == id then return b end
	end
end
local function run(raw)
	local n, id, expected, label = raw:match("^(%d+)|(%d+)|(.-)|(.*)$")
	id = tonumber(id)
	local b = findBoard(id)
	if not b then
		-- streamed out: ask for it (the plot's centre is not known to the client, so stream around every other plot's mate position)
		for _ = 1, 20 do
			b = findBoard(id)
			if b then break end
			task.wait(0.25)
		end
	end
	if not b then check(label .. ": board of plot " .. id .. " is streamed in on the client", false) return end
	local labels = NameBoards.labels(b)
	check(label .. ": two faces", #labels == 2)
	local faces = {}
	for _, l in ipairs(labels) do
		local g = l.Parent
		faces[g.Face.Name] = true
		check(("%s: face %s text == %q"):format(label, g.Face.Name, expected), l.Text == expected, l.Text)
		check(label .. ": " .. g.Face.Name .. " visible iff text", l.Visible == (expected ~= ""))
		check(label .. ": " .. g.Face.Name .. " gui is studs-sized (PixelsPerStud, not a billboard)", g.SizingMode == Enum.SurfaceGuiSizingMode.PixelsPerStud and not g:IsA("BillboardGui"))
		if expected ~= "" then
			local ts = l.TextSize
			local p = Instance.new("GetTextBoundsParams")
			p.Text = l.Text p.Font = l.FontFace p.Size = ts p.Width = 100000
			local ok, bounds = pcall(TextService.GetTextBoundsAsync, TextService, p)
			local pxW = g.AbsoluteSize.X
			local studsBoard = b.Size.X > b.Size.Z and b.Size.X or b.Size.Z
			local fitW = ok and bounds.X <= l.AbsoluteSize.X + 1
			check(label .. ": " .. g.Face.Name .. " text fits the label (one line)", fitW, ok and ("bounds %.0fx%.0f label %.0fx%.0f size %d TextFits=%s"):format(bounds.X, bounds.Y, l.AbsoluteSize.X, l.AbsoluteSize.Y, ts, tostring(l.TextFits)) or "bounds failed")
			check(label .. ": " .. g.Face.Name .. " label inside the board and TextSize <= 110", l.AbsoluteSize.X <= pxW and l.AbsoluteSize.Y <= g.AbsoluteSize.Y and ts <= 110, ("gui %.0fpx = %.1f studs of %.1f; textSize %d"):format(pxW, pxW / g.PixelsPerStud, studsBoard, ts))
			ev:FireServer(("NAMEBOARD CLI info %s %s textSize=%d guiAbs=%.0fx%.0f"):format(label, g.Face.Name, ts, g.AbsoluteSize.X, g.AbsoluteSize.Y))
		end
	end
	check(label .. ": the two labels are on opposite faces", (faces.Front and faces.Back) or (faces.Left and faces.Right) or (faces.Top and faces.Bottom))
end
local last
local function onStep()
	local v = workspace:GetAttribute("NameBoardStep")
	if v == last then return end
	last = v
	if v == "done" then ev:FireServer(("NAMEBOARD-CLIENT-DONE fails=%d"):format(fails)) return end
	if type(v) == "string" then task.spawn(run, v) end
end
workspace:GetAttributeChangedSignal("NameBoardStep"):Connect(onStep)
onStep()
