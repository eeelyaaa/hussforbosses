--!nonstrict
-- Controllers/Leaderboards (LB-W, builder-leaderboards, 2026-12-01; the manager: "3 different leaderboards ... time played, most power, and most
-- cash earned. this week."): the display of the three weekly boards in the hub (studio/BuildLeaderboards.lua builds the frames and the three face
-- parts, tagged HFB_Leaderboard with the attribute Board = time | power | cash). Display only: it draws what the server sends (Leaderboards.State)
-- and sends nothing.
--   State = { weekId, endsAt (unix), boards = { time = B, power = B, cash = B, bosses = B } }, B = { top = { { rank, userId, name, value } ... up to 10 },
--   you = { value, rank? (set within the top 100), beyond? (true: a score outside the top 100) } }. A board that is absent or malformed draws the empty state; nothing is believed beyond its type.
--   * One SurfaceGui per face in studs (PixelsPerStud, LightInfluence 0, NO BillboardGui: the board shrinks with distance like the world).
--     Title with the board's icon, "THIS WEEK" and "Resets in <time>", ten rows (rank, name, value), the top three marked gold / silver /
--     bronze (existing tokens), a pinned "YOU" row. Colours, icons and words only through the skin. Names are other players' display names:
--     plain text (RichText off), measured and clipped to their column, never overflowing.
--   * Streaming-safe: faces arrive and leave with the tag signals. Nothing per frame: the clock line is one 1 s loop that runs only while a
--     face exists and only touches a label when its text changes, for boards within RANGE studs of the camera.
--   * Flag: Config.Features.client("LEADERBOARDS"). Off = no gui and the whole board model is hidden and not solid for this player
--     (LocalTransparencyModifier 1, CanCollide off, CastShadow off); on = restored. Default off until the server's copy arrives.
-- API: start(ctx) (AUTO_START); onState(p) (clamp + draw); setEnabled(on); record(face) -> rec (checks); refresh(); rowTextSizes() for checks.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Net = require(Shared:WaitForChild("Net"))
local Config = require(Shared:WaitForChild("Config"))
local Kit = require(script.Parent.Parent.Ui.Kit)
local Counters = require(script.Parent.Parent.Ui.Counters)

local Leaderboards = { AUTO_START = true }

local TAG = "HFB_Leaderboard"
local FLAG = "LEADERBOARDS"
local PPS = 40 -- canvas pixels per stud: an 8 x 11 stud face is 320 x 440 px
local RANGE = 220 -- studs: the clock line is only kept up to date for boards this near the camera
local ROWS = 10 -- rows the server sends (clamped)
local SHOWN = 5 -- rows drawn (LB-W-7: the boards are stall-sized, so the top 5 and the YOU row; ten rows would be under 0.9 stud tall)

-- layout, in canvas px (face 320 x 440 = 8 x 11 studs)
local W, H = 8 * PPS, 11 * PPS
local TITLE_H = 88 -- 2.2 studs
local SUB_H = 52 -- 1.3 studs, two small lines
local ROW_H = 48 -- 1.2 studs
local ROWS_Y = TITLE_H + SUB_H -- 140
local YOU_Y = ROWS_Y + SHOWN * ROW_H + 4 -- 384
local YOU_H = H - YOU_Y -- 56
local PAD = 6
local GAP = 4
local RANK_W = 36
local VALUE_W = 124
local NAME_W = W - 2 * PAD - RANK_W - GAP - VALUE_W - GAP -- 144
local ROW_TEXT = 40 -- 1.0 stud
local MIN_TEXT = 20
local TITLE_TEXT_MAX = 40
local YOU_TEXT = 40

local C = Skin.Tokens.colors
local N = Skin.Names.ui.leaderboards
local CASH_PREFIX = Skin.Names.ui.cashPrefix

local BOARDS = {
	time = { title = "timeTitle", icon = "timer", color = "plateBlue" },
	power = { title = "powerTitle", icon = "power", color = "hussRed" },
	cash = { title = "cashTitle", icon = "cash", color = "cashGreen" },
	bosses = { title = "bossesTitle", icon = "bossBeaten", color = "tier4" }, -- LB-W-10: the boss-beaten icon, the Epic purple (not the other three's colours)
}
-- the top three: existing tokens (the skin has no medal colours): shop gold, pad stone as silver, the fence-rail tan as bronze
local MEDAL = { C.shopGold, C.padStone, C.fenceRail or C.arrowYellow }

local enabled = false
local remote = nil -- Leaderboards.State once found
local lastAsk = -1e9
local state = nil -- the last clamped State
local recs = {} -- face -> rec
local roots = {} -- face -> root Instance hidden / shown by the flag
local clockRunning = false
local measureCache = {}
local cacheN = 0

-- ------------------------------------------------------------------------------------------ text
local function measure(text: string, size: number, width: number?): Vector2
	local key = text .. "\0" .. size .. "\0" .. tostring(width)
	local hit = measureCache[key]
	if hit then
		return hit
	end
	local ok, b = pcall(function()
		local params = Instance.new("GetTextBoundsParams")
		params.Text = text
		params.Font = Kit.Font()
		params.Size = size
		params.Width = width or 100000
		return TextService:GetTextBoundsAsync(params)
	end)
	local v
	if ok and b then
		v = b
	else
		v = Vector2.new((utf8.len(text) or #text) * size * 0.72, size * 1.2) -- no measure: a generous estimate
	end
	cacheN += 1
	if cacheN > 400 then
		measureCache, cacheN = {}, 1
	end
	measureCache[key] = v
	return v
end

-- One line fitted into width: the largest size from `size` down to MIN_TEXT that fits; if even MIN_TEXT is too wide the text is cut to fit
-- with an ellipsis (measured, by characters, never by bytes). Returns text, size.
local function fitLine(text: string, width: number, size: number): (string, number)
	local s = size
	while s > MIN_TEXT and measure(text, s).X > width do
		s -= 2
	end
	if measure(text, s).X <= width then
		return text, s
	end
	local n = utf8.len(text) or #text
	while n > 1 do
		n -= 1
		local cut = string.sub(text, 1, (utf8.offset(text, n + 1) or (#text + 1)) - 1) .. "…"
		if measure(cut, s).X <= width then
			return cut, s
		end
	end
	return "…", s
end

local function fmtTime(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	local h = seconds // 3600
	local m = (seconds % 3600) // 60
	if h <= 0 then
		return (string.gsub(N.mins, "{m}", tostring(m)))
	end
	return (string.gsub(string.gsub(N.hoursMins, "{h}", Kit.commas(h)), "{m}", tostring(m)))
end

local function fmtValue(kind: string, v: number): string
	if kind == "time" then
		return fmtTime(v)
	elseif kind == "cash" then
		return CASH_PREFIX .. Counters.short(v)
	elseif kind == "bosses" then
		return (v > 99999) and Counters.short(v) or Kit.commas(v) -- a plain whole number, shortened above 99,999
	end
	return Counters.short(v)
end

local function fmtReset(endsAt: number?): string
	if type(endsAt) ~= "number" then
		return ""
	end
	local left = math.max(0, math.floor(endsAt - workspace:GetServerTimeNow()))
	local d, h, m = left // 86400, (left % 86400) // 3600, (left % 3600) // 60
	local t
	if d >= 1 then
		t = string.gsub(string.gsub(N.days, "{d}", tostring(d)), "{h}", tostring(h))
	elseif h >= 1 then
		t = string.gsub(string.gsub(N.hoursMins, "{h}", tostring(h)), "{m}", tostring(m))
	else
		t = string.gsub(N.mins, "{m}", tostring(math.max(m, 1)))
	end
	return (string.gsub(N.resets, "{time}", t))
end

-- ------------------------------------------------------------------------------------------ state
local function clamp(p)
	if type(p) ~= "table" or type(p.boards) ~= "table" then
		return nil
	end
	local out = { weekId = p.weekId, endsAt = type(p.endsAt) == "number" and p.endsAt or nil, boards = {} }
	for kind in pairs(BOARDS) do
		local b = p.boards[kind]
		local ob = { top = {}, you = nil }
		if type(b) == "table" then
			if type(b.top) == "table" then
				for i = 1, math.min(#b.top, ROWS) do
					local r = b.top[i]
					if type(r) == "table" and type(r.value) == "number" and r.value == r.value then
						table.insert(ob.top, {
							rank = (type(r.rank) == "number") and math.floor(r.rank) or i,
							userId = r.userId,
							name = (type(r.name) == "string" and r.name ~= "") and r.name or N.unknownName, -- "" = could not be resolved (LB-S-5)
							value = math.max(0, r.value),
						})
					end
				end
			end
			if type(b.you) == "table" and type(b.you.value) == "number" and b.you.value == b.you.value then
				ob.you = { value = math.max(0, b.you.value), rank = (type(b.you.rank) == "number" and b.you.rank >= 1) and math.floor(b.you.rank) or nil, beyond = b.you.beyond == true }
			end
		end
		out.boards[kind] = ob
	end
	return out
end

-- ------------------------------------------------------------------------------------------ gui
local function label(parent, name, x, y, w, h, align)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromOffset(x, y)
	l.Size = UDim2.fromOffset(w, h)
	l.FontFace = Kit.Font()
	l.TextSize = ROW_TEXT
	l.TextColor3 = C.ink
	l.TextXAlignment = align or Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Center
	l.TextWrapped = false
	l.RichText = false -- names are other players' words: plain text only
	l.TextTruncate = Enum.TextTruncate.AtEnd -- a backstop; the measured fit below is what normally keeps it inside
	l.ClipsDescendants = true
	l.Text = ""
	l.Parent = parent
	return l
end

local function frame(parent, name, x, y, w, h, color)
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	if color then
		f.BackgroundColor3 = color
	else
		f.BackgroundTransparency = 1
	end
	f.Parent = parent
	return f
end

local function normalId(face: BasePart): Enum.NormalId
	local n = face:GetAttribute("Face")
	return (type(n) == "string" and Enum.NormalId[n]) or Enum.NormalId.Back
end

local function build(face: BasePart, kind: string)
	local def = BOARDS[kind]
	local boardColor = (def.color == "tier4") and C.tier[4] or C[def.color]
	local g = Instance.new("SurfaceGui")
	g.Name = "LeaderboardFace"
	g.Face = normalId(face)
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud -- studs, not pixels: it shrinks with distance like the board
	g.PixelsPerStud = PPS
	g.LightInfluence = 0
	g.AlwaysOnTop = false
	g.ClipsDescendants = true
	g.ResetOnSpawn = false
	g.Parent = face

	local rec = { face = face, kind = kind, gui = g, rows = {}, ver = 0, resetText = nil }

	local bar = frame(g, "TitleBar", 0, 0, W, TITLE_H, boardColor)
	local iconId = Skin.Icons and Skin.Icons[def.icon]
	local url = iconId and iconId ~= 0 and Skin.assetUrl(iconId) or nil
	local iconW = 0
	if url then
		local im = Instance.new("ImageLabel")
		im.Name = "Icon"
		im.BackgroundTransparency = 1
		im.Image = url
		im.ScaleType = Enum.ScaleType.Fit
		im.Position = UDim2.fromOffset(8, (TITLE_H - 64) // 2)
		im.Size = UDim2.fromOffset(64, 64)
		im.Parent = bar
		iconW = 64
	end
	local tx = 8 + iconW + 6
	local t = label(bar, "Title", tx, 6, W - tx - 8, TITLE_H - 12, Enum.TextXAlignment.Left)
	t.TextWrapped = true
	t.TextTruncate = Enum.TextTruncate.None
	t.TextColor3 = C.white
	t.Text = N[def.title]
	local stroke = Instance.new("UIStroke")
	stroke.Color = C.ink
	stroke.Thickness = 4
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = t
	rec.title = t
	rec.titleBox = Vector2.new(W - tx - 8, TITLE_H - 12)

	rec.week = label(g, "ThisWeek", PAD, TITLE_H + 2, W - 2 * PAD, SUB_H // 2 - 2, Enum.TextXAlignment.Center)
	rec.week.TextSize = 24
	rec.week.Text = N.thisWeek
	rec.reset = label(g, "Reset", PAD, TITLE_H + SUB_H // 2, W - 2 * PAD, SUB_H // 2 - 2, Enum.TextXAlignment.Center)
	rec.reset.TextSize = 22
	rec.reset.TextColor3 = C.plateBlue

	for i = 1, SHOWN do
		local y = ROWS_Y + (i - 1) * ROW_H
		local f = frame(g, "Row" .. i, 0, y, W, ROW_H - 4, (i % 2 == 1) and C.white or Kit.lighten(C.panelGrey, 0.45))
		local badge = frame(f, "Badge", PAD, 4, RANK_W, ROW_H - 12, MEDAL[i])
		badge.BackgroundTransparency = MEDAL[i] and 0 or 1
		local rk = label(badge, "Rank", 0, 0, RANK_W, ROW_H - 12, Enum.TextXAlignment.Center)
		local nm = label(f, "Name", PAD + RANK_W + GAP, 0, NAME_W, ROW_H - 4, Enum.TextXAlignment.Left)
		local vl = label(f, "Value", PAD + RANK_W + GAP + NAME_W + GAP, 0, VALUE_W, ROW_H - 4, Enum.TextXAlignment.Right)
		f.Visible = false
		rec.rows[i] = { frame = f, rank = rk, name = nm, value = vl }
	end

	rec.empty = label(g, "Empty", PAD + 6, ROWS_Y + 10, W - 2 * PAD - 12, 200, Enum.TextXAlignment.Center)
	rec.empty.TextWrapped = true
	rec.empty.TextTruncate = Enum.TextTruncate.None
	rec.empty.TextYAlignment = Enum.TextYAlignment.Top
	rec.empty.Text = N.empty
	rec.empty.TextSize = 34
	rec.empty.Visible = false

	local you = frame(g, "You", 0, YOU_Y, W, YOU_H, C.shopGold) -- the highlight: shop gold, unlike the ten white / grey rows
	rec.you = you
	rec.youName = label(you, "YouName", PAD + 2, 0, NAME_W + RANK_W, YOU_H, Enum.TextXAlignment.Left)
	rec.youName.TextColor3 = C.ink
	rec.youValue = label(you, "YouValue", PAD + RANK_W + GAP + NAME_W, 0, VALUE_W + GAP, YOU_H, Enum.TextXAlignment.Right)
	rec.youValue.TextColor3 = C.ink
	you.Visible = false
	return rec
end

-- Fit the title into its box (wrapped, at most two lines): the largest size that fits.
local function fitTitle(rec)
	local text = rec.title.Text
	local box = rec.titleBox
	local s = TITLE_TEXT_MAX
	while s > 24 do
		local b = measure(text, s, box.X)
		if b.X <= box.X and b.Y <= box.Y then
			break
		end
		s -= 2
	end
	rec.title.TextSize = s
end

local function refreshRec(rec)
	rec.ver += 1
	local ver = rec.ver
	task.spawn(function() -- the measures yield
		if not rec.gui.Parent then
			return
		end
		fitTitle(rec)
		if rec.ver ~= ver then
			return
		end
		local board = state and state.boards[rec.kind]
		local loaded = board ~= nil
		local top = board and board.top or {}
		rec.empty.Visible = loaded and #top == 0
		for i = 1, SHOWN do
			local row = rec.rows[i]
			local r = top[i]
			if r then
				local nt, ns = fitLine(r.name, NAME_W, ROW_TEXT)
				local vt, vs = fitLine(fmtValue(rec.kind, r.value), VALUE_W, ROW_TEXT)
				if rec.ver ~= ver or not rec.gui.Parent then
					return
				end
				row.rank.Text = tostring(r.rank)
				row.rank.TextSize = ROW_TEXT
				row.name.Text = nt
				row.name.TextSize = ns
				row.value.Text = vt
				row.value.TextSize = vs
				row.frame.Visible = true
			else
				row.frame.Visible = false
			end
		end
		local you = board and board.you
		rec.you.Visible = loaded and you ~= nil
		if you then
			local who, showValue = N.you, true
			if you.rank then
				who = (string.gsub(N.youRank, "{rank}", tostring(you.rank)))
			elseif you.beyond then
				who = N.youBeyond
			elseif you.value <= 0 then
				who, showValue = N.youNone, false
			end
			local yt, ys = "", YOU_TEXT
			if showValue then
				yt, ys = fitLine(fmtValue(rec.kind, you.value), VALUE_W + GAP, YOU_TEXT)
			end
			local wt, ws = fitLine(who, NAME_W + RANK_W, YOU_TEXT)
			if rec.ver ~= ver or not rec.gui.Parent then
				return
			end
			rec.youName.Text = wt
			rec.youName.TextSize = ws
			rec.youValue.Text = yt
			rec.youValue.TextSize = ys
		end
		local rt = fmtReset(state and state.endsAt)
		rec.reset.Text = rt
		rec.resetText = rt
	end)
end

function Leaderboards.refresh()
	for _, rec in pairs(recs) do
		refreshRec(rec)
	end
end

-- ------------------------------------------------------------------------------------------ the flag
local function applyVisible(root: Instance, on: boolean)
	local list = root:GetDescendants()
	table.insert(list, root)
	for _, d in ipairs(list) do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = on and 0 or 1
			if on then
				local sh = d:GetAttribute("LbShadow") -- the shadow flag the build gave it, kept when it was hidden
				if sh ~= nil then
					d.CastShadow = sh
					d:SetAttribute("LbShadow", nil)
				end
			else
				if d:GetAttribute("LbShadow") == nil then
					d:SetAttribute("LbShadow", d.CastShadow)
				end
				d.CastShadow = false
			end
			d.CanCollide = on and d:GetAttribute("Solid") == true
		end
	end
end

local function rootOf(face: Instance): Instance
	local m = face:FindFirstAncestorOfClass("Model")
	return m or face
end

local function drop(face)
	local rec = recs[face]
	if rec then
		rec.ver += 1
		if rec.gui then
			rec.gui:Destroy()
		end
		recs[face] = nil
	end
end

local function clockLoop()
	if clockRunning then
		return
	end
	clockRunning = true
	task.spawn(function()
		while next(recs) ~= nil do
			task.wait(1)
			local cam = workspace.CurrentCamera
			if cam and state and enabled then
				local text = fmtReset(state.endsAt)
				for face, rec in pairs(recs) do
					if (face.Position - cam.CFrame.Position).Magnitude <= RANGE and rec.resetText ~= text then
						rec.resetText = text
						rec.reset.Text = text
					end
				end
			end
		end
		clockRunning = false
	end)
end

local function add(face: Instance)
	if not face:IsA("BasePart") then
		return
	end
	local root = rootOf(face)
	roots[face] = root
	applyVisible(root, enabled)
	if not enabled or recs[face] then
		return
	end
	local kind = face:GetAttribute("Board")
	if not BOARDS[kind] then
		return
	end
	recs[face] = build(face, kind)
	refreshRec(recs[face])
	clockLoop()
end

local function remove(face: Instance)
	drop(face)
	roots[face] = nil
end

-- ask the server for the cached boards again (its c2s "send me the board again"; one answer per 10 s per player, none while its flag is off).
-- The join send can land before this controller connects, so this runs once on connect and whenever the flag turns on.
local function ask()
	if remote and os.clock() - lastAsk >= 10 then
		lastAsk = os.clock()
		pcall(function() remote:FireServer({}) end)
	end
end

function Leaderboards.setEnabled(on: boolean)
	enabled = on
	if on then
		ask()
	end
	for face, root in pairs(roots) do
		applyVisible(root, on)
	end
	if on then
		for _, face in ipairs(CollectionService:GetTagged(TAG)) do
			add(face)
		end
	else
		for face in pairs(recs) do
			drop(face)
		end
	end
end

function Leaderboards.onState(p)
	local s = clamp(p)
	if not s then
		return
	end
	state = s
	Leaderboards.refresh()
end

function Leaderboards.record(face)
	return recs[face]
end

function Leaderboards.isEnabled(): boolean
	return enabled
end

-- the sizes the rows drew at (checks): { kind -> { name = {px...}, value = {px...} } }
function Leaderboards.rowTextSizes()
	local out = {}
	for _, rec in pairs(recs) do
		local t = { name = {}, value = {} }
		for i = 1, SHOWN do
			local r = rec.rows[i]
			if r.frame.Visible then
				table.insert(t.name, r.name.TextSize)
				table.insert(t.value, r.value.TextSize)
			end
		end
		out[rec.kind] = t
	end
	return out
end

Leaderboards.PPS = PPS
Leaderboards.ROW_TEXT = ROW_TEXT
Leaderboards.ROW_STUDS = ROW_H / PPS

function Leaderboards.start(_ctx)
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
	Config.Features.clientChanged(FLAG, function(on)
		Leaderboards.setEnabled(on)
	end)
	for _, f in ipairs(CollectionService:GetTagged(TAG)) do
		add(f) -- hides the board until the flag's copy arrives
	end
	task.spawn(function()
		for _ = 1, 4 do -- the remote may not exist yet (the server agent adds the family)
			local ok, r = pcall(Net.get, "Leaderboards", "State")
			if ok and r then
				r.OnClientEvent:Connect(Leaderboards.onState)
				remote = r
				if enabled then
					ask()
				end
				return
			end
			task.wait(5)
		end
	end)
end

return Leaderboards
