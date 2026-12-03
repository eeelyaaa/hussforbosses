--!nonstrict
-- Controllers/NameBoards (release-name-board, 2026-12-01; the manager: "should we put the users name on this board?"): the owner's name on
-- every plot's NameBoard (the blue board over the entrance, tagged HFB_NameBoard), on BOTH faces, so it reads from the hub and from inside the
-- plot. Display only: it draws the board's replicated attribute OwnerName (the owner's Roblox display name, set by Systems/Plots; "" while
-- the plot is free, and then nothing is drawn). No remote.
--   * SurfaceGuis in studs (PixelsPerStud, no BillboardGui): the text shrinks with distance like the board. White heavy text with the ink
--     stroke, the same as the bag sign's. The baked SurfaceGui BuildPlots left on the yard face is reused; the other face gets one made here.
--   * Streaming-safe: boards arrive and leave with the tag signals; the attribute is read on arrival and watched while the board lives.
-- M75-BOARD-PWR (the manager, 2026-12-02: "it should say users power on their board. how much power they have"): under the name, on BOTH faces, a
-- Power row: the Power fist icon and the owner's Power in the HUD's short format (Counters.short: 12.7K, 1.2M). The value is the owner's
-- Player attribute Stat_power, which Data/Session already sets on every Power change (REL-HUD-2) and which replicates to every client, so no
-- server line and no remote. The owner is the plot's OwnerUserId (the board's parent Model). The row shows only while the plot has an owner
-- (OwnerName ~= "") and the owner's Power is known on this client; otherwise the name is centred as before. Same SurfaceGui in studs as the
-- name: it shrinks with distance, no BillboardGui, no new Part (nothing to z-fight).
-- API: NameBoards.start(ctx) (AUTO_START); NameBoards.labels(board) -> { TextLabel } (for checks); NameBoards.apply(board) (re-read the attribute);
-- NameBoards.powerLabels(board) -> { TextLabel } (the Power numbers, "" when hidden); NameBoards.powerOf(userId) -> number? (check seam: set
-- NameBoards._powerFor = function(userId) -> number? to override; nil falls through to the real attribute).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Skin = require(Shared.Skin)
local Kit = require(script.Parent.Parent.Ui.Kit)

local NameBoards = { AUTO_START = true }

local TAG = "HFB_NameBoard"
local ATTR = "OwnerName"
local PPS = 50 -- pixels per stud, as the bag sign's
-- REL-NB-3: 100, not 110. TextLabel.TextSize and GetTextBoundsParams.Size are both capped at 100 by the engine (measured in Studio
-- 2026-12-01: Size 110 reads back 100 and measures the same 893 px as 100). fitSize measured at 100 but scaled from 110, so every long
-- name came out 10% too big ("classictestsaccount": 85 px, 767 of the 800 px board, past the 704 px label and under the yard face's
-- posts). Short names are drawn at 100 exactly as before (110 was always clamped to 100).
local MAX_TEXT_PX = 100 -- 2 studs on a 4 stud board
local MARGIN_Y = 0.12 -- of the face, top and bottom
-- REL-NB-3 (the manager's screenshots, 2026-12-01: "classictestsaccount" cut off at both ends): the label was 88% of the board's 16 studs
-- and a 19 to 20 character name was measured to fill 697 of its 704 px, so with the stroke it reached 0.9 stud from each end. The yard
-- face's two end studs are behind the entrance posts (NameBoardPostA/B, 1 x 1, touching that face at both ends: BuildPlots), and any
-- difference between the measure and the device's render had no room. Now: EDGE_STUDS clear at each end on BOTH faces (the post plus
-- a margin), the measure aims at FIT of the room left, and the label's own rendered TextBounds shrink it further if a device still
-- draws it wider (TextBounds is what the device drew, not a prediction).
local EDGE_STUDS = 1.5 -- each end: 1 stud of entrance post + 0.5 stud of blue margin
local FIT = 0.95 -- the measured width aims at 95% of the room
local WIDEST_EM = 1.08 -- no measure: the widest glyph ("W", measured 1.03 em in Montserrat Heavy) for every character
local STROKE_PX = 4 -- as the bag sign's

-- M75-BOARD-PWR: the board's height (a 4 stud board = 200 px) is shared by the name and the Power row. NAME_FRAC of the room between the
-- margins is the name's (it was all of it), the rest the Power row's. Width is what limits a long name, so those still fit exactly as before.
local POWER_ATTR = "Stat_power"
local NAME_FRAC = 0.62
local POWER_STROKE_PX = 3

local C = Skin.Tokens.colors
local N = Skin.Names

local tracked = {} -- board -> { conn, labels = { TextLabel }, rows = { { row, text } }, guards, ownerConn, powerConn, shown = boolean }

-- The two faces of a board: the thin axis is its thickness; its two sides are the board's faces. (Parts here are never rotated.)
local function faces(board: BasePart): { Enum.NormalId }
	local s = board.Size
	if s.Z <= s.X and s.Z <= s.Y then
		return { Enum.NormalId.Front, Enum.NormalId.Back }
	elseif s.X <= s.Y then
		return { Enum.NormalId.Left, Enum.NormalId.Right }
	end
	return { Enum.NormalId.Top, Enum.NormalId.Bottom }
end

local function styleLabel(l: TextLabel)
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromScale(0.5, 0.5)
	l.Size = UDim2.new(1, -math.floor(2 * EDGE_STUDS * PPS), 1 - 2 * MARGIN_Y, 0) -- (offsets are canvas px: PixelsPerStud)
	l.FontFace = Kit.Font()
	-- REL-NB-2 (orchestrator, on screen 2026-12-01): TextScaled drew the name at about 8 px on both faces (a speck on the board).
	-- The size is computed instead (fitSize below): one line, as big as fits, never over MAX_TEXT_PX.
	l.TextScaled = false
	l.TextWrapped = false
	l.TextSize = MAX_TEXT_PX
	l.TextXAlignment = Enum.TextXAlignment.Center
	l.TextYAlignment = Enum.TextYAlignment.Center
	l.TextColor3 = C.white
	local con = l:FindFirstChildOfClass("UITextSizeConstraint")
	if con then
		con:Destroy()
	end
	local st = l:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	st.Color = C.ink
	st.Thickness = STROKE_PX
	st.Parent = l
end

-- The name label's place: the whole room between the margins (no Power row), or its top NAME_FRAC (with the Power row under it).
local function placeName(l: TextLabel, withPower: boolean)
	local room = 1 - 2 * MARGIN_Y
	l.AnchorPoint = Vector2.new(0.5, 0)
	l.Position = UDim2.fromScale(0.5, MARGIN_Y)
	l.Size = UDim2.new(1, -math.floor(2 * EDGE_STUDS * PPS), if withPower then room * NAME_FRAC else room, 0)
end

-- The Power row of one face's SurfaceGui: [fist icon][number], centred, in the bottom part of the room. Created once; hidden while empty.
local function powerRowFor(g: SurfaceGui): { row: Frame, text: TextLabel }
	local row = g:FindFirstChild("PowerRow")
	if row and row:IsA("Frame") then
		return { row = row, text = row:FindFirstChild("PowerText") :: TextLabel }
	end
	local room = 1 - 2 * MARGIN_Y
	row = Instance.new("Frame")
	row.Name = "PowerRow"
	row.BackgroundTransparency = 1
	row.AnchorPoint = Vector2.new(0.5, 0)
	row.Position = UDim2.fromScale(0.5, MARGIN_Y + room * NAME_FRAC)
	row.Size = UDim2.new(1, -math.floor(2 * EDGE_STUDS * PPS), room * (1 - NAME_FRAC), 0)
	row.Visible = false
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 8)
	list.Parent = row
	local iconPx = math.floor(g.PixelsPerStud * 4 * room * (1 - NAME_FRAC))
	local icon = Kit.Icon(row, "power", { name = "PowerIcon", size = iconPx })
	icon.LayoutOrder = 1
	local t = Instance.new("TextLabel")
	t.Name = "PowerText"
	t.BackgroundTransparency = 1
	t.AutomaticSize = Enum.AutomaticSize.X
	t.Size = UDim2.fromOffset(0, iconPx)
	t.FontFace = Kit.Font()
	t.TextScaled = false
	t.TextWrapped = false
	t.TextSize = math.max(12, iconPx - 4)
	t.TextColor3 = C.white
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextYAlignment = Enum.TextYAlignment.Center
	t.Text = ""
	t.LayoutOrder = 2
	local st = Instance.new("UIStroke")
	st.Color = C.ink
	st.Thickness = POWER_STROKE_PX
	st.Parent = t
	t.Parent = row
	row.Parent = g
	return { row = row, text = t }
end

-- One label per face: the baked SurfaceGui on that face is reused (its TextLabel "OwnerName"), else one is made.
local function labelFor(board: BasePart, face: Enum.NormalId): TextLabel
	for _, g in ipairs(board:GetChildren()) do
		if g:IsA("SurfaceGui") and g.Face == face then
			local l = g:FindFirstChild("OwnerName")
			if l and l:IsA("TextLabel") then
				g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
				g.PixelsPerStud = PPS
				g.LightInfluence = 0
				styleLabel(l)
				return l
			end
		end
	end
	local g = Instance.new("SurfaceGui")
	g.Name = "NameFace" .. face.Name
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud -- studs, not pixels: it shrinks with distance like the board
	g.PixelsPerStud = PPS
	g.LightInfluence = 0
	g.Parent = board
	local l = Instance.new("TextLabel")
	l.Name = "OwnerName"
	l.Text = ""
	styleLabel(l)
	l.Parent = g
	return l
end

local function textFor(name)
	if typeof(name) ~= "string" or name == "" then
		return ""
	end
	return (string.gsub(N.ui.plotBoard, "{name}", function()
		return name
	end))
end

-- The text size (px on the board's canvas) at which `text` fits one line inside the label, at most MAX_TEXT_PX.
local function fitSize(board: BasePart, text: string, heightFrac: number?): number
	local s = board.Size
	local dims = { s.X, s.Y, s.Z }
	table.sort(dims)
	local wStuds, hStuds = dims[3], dims[2] -- the face: the two larger sizes (the board is wider than tall)
	local availW = ((wStuds - 2 * EDGE_STUDS) * PPS - 2 * STROKE_PX) * FIT
	local availH = hStuds * PPS * (1 - 2 * MARGIN_Y) * (heightFrac or 1) - 2 * STROKE_PX
	local size = math.min(MAX_TEXT_PX, math.floor(availH))
	local ok, bounds = pcall(function()
		local params = Instance.new("GetTextBoundsParams")
		params.Text = text
		params.Font = Kit.Font()
		params.Size = size
		params.Width = 100000
		return TextService:GetTextBoundsAsync(params)
	end)
	if ok and bounds and bounds.X > availW then
		size = math.max(12, math.floor(size * availW / bounds.X))
	elseif not ok then
		size = math.max(12, math.min(size, math.floor(availW / math.max(utf8.len(text) or #text, 1) / WIDEST_EM))) -- no measure: fits even 20 x W
	end
	return size
end

-- M75-BOARD-PWR: the owner's Power as the HUD writes it, or nil (no owner, no such player on this client, no number yet).
NameBoards._powerFor = nil :: ((number) -> number?)? -- check seam
function NameBoards.powerOf(userId: number): number?
	if NameBoards._powerFor then
		local v = NameBoards._powerFor(userId)
		if v ~= nil then
			return v
		end
	end
	local p = Players:GetPlayerByUserId(userId)
	local v = p and p:GetAttribute(POWER_ATTR)
	if typeof(v) == "number" and v == v and v >= 0 then
		return v
	end
	return nil
end

local function shortNumber(n: number): string
	local ok, Counters = pcall(function()
		return require(script.Parent.Parent.Ui.Counters)
	end)
	if ok and type(Counters) == "table" and type(Counters.short) == "function" then
		return Counters.short(n)
	end
	return Kit.commas(math.floor(n + 0.5))
end

-- the plot Model that carries OwnerUserId (the board's parent), and the id (nil / 0 while free)
local function ownerOf(board: Instance): (number?, Instance?)
	local cur = board.Parent
	while cur and cur ~= workspace do
		local uid = cur:GetAttribute("OwnerUserId")
		if typeof(uid) == "number" then
			return (if uid ~= 0 then uid else nil), cur
		end
		cur = cur.Parent
	end
	return nil, nil
end

local function powerTextFor(board: Instance, name: string): string?
	if name == "" then
		return nil
	end
	local uid = ownerOf(board)
	local v = uid and NameBoards.powerOf(uid)
	if v == nil then
		return nil
	end
	return shortNumber(v)
end

function NameBoards.apply(board: Instance)
	local rec = tracked[board]
	if not rec then
		return
	end
	local text = textFor(board:GetAttribute(ATTR))
	local power = powerTextFor(board, text)
	rec.shown = power ~= nil
	for i, l in ipairs(rec.labels) do
		if l.Parent then
			local pr = rec.rows[i]
			placeName(l, power ~= nil)
			l.Text = text
			l.Visible = text ~= ""
			if pr then
				pr.text.Text = power or ""
				pr.row.Visible = power ~= nil
			end
			if text ~= "" then
				local frac = if power ~= nil then NAME_FRAC else nil
				task.spawn(function() -- GetTextBoundsAsync yields
					local size = fitSize(board :: BasePart, text, frac)
					if l.Parent and l.Text == text then
						l.TextSize = size
					end
				end)
			end
		end
	end
end

-- The Power moved: only the number changes while the row stays shown; a row appearing or going re-lays the name out (apply).
local function refreshPower(board: Instance)
	local rec = tracked[board]
	if not rec then
		return
	end
	local text = textFor(board:GetAttribute(ATTR))
	local power = powerTextFor(board, text)
	if (power ~= nil) ~= (rec.shown == true) then
		NameBoards.apply(board)
		return
	end
	if power then
		for _, pr in ipairs(rec.rows) do
			pr.text.Text = power
		end
	end
end

-- Follow the owner's Player attribute (it moves with every punch) and the plot's OwnerUserId (a join, a leave).
local function bind(board: Instance)
	local rec = tracked[board]
	if not rec then
		return
	end
	if rec.powerConn then
		rec.powerConn:Disconnect()
		rec.powerConn = nil
	end
	local uid, plot = ownerOf(board)
	if plot and not rec.ownerConn then
		rec.ownerConn = plot:GetAttributeChangedSignal("OwnerUserId"):Connect(function()
			bind(board)
			NameBoards.apply(board)
		end)
	end
	local p = uid and Players:GetPlayerByUserId(uid)
	if p then
		rec.powerConn = p:GetAttributeChangedSignal(POWER_ATTR):Connect(function()
			refreshPower(board)
		end)
	end
end

-- REL-NB-3 backstop: when the device has laid the text out wider than the label's room, shrink to what it drew. Only ever shrinks
-- (the next apply starts from the measure again), so it cannot oscillate; nothing per frame.
local function guard(l: TextLabel): RBXScriptConnection
	return l:GetPropertyChangedSignal("TextBounds"):Connect(function()
		local room = l.AbsoluteSize.X - 2 * STROKE_PX
		local w = l.TextBounds.X
		if l.Text ~= "" and room > 0 and w > room and l.TextSize > 12 then
			l.TextSize = math.max(12, math.floor(l.TextSize * room * FIT / w))
		end
	end)
end

local function add(board: Instance)
	if not board:IsA("BasePart") or tracked[board] then
		return
	end
	local rec = { labels = {}, guards = {}, rows = {}, shown = false }
	for _, f in ipairs(faces(board)) do
		local l = labelFor(board, f)
		table.insert(rec.labels, l)
		table.insert(rec.guards, guard(l))
		table.insert(rec.rows, powerRowFor(l.Parent :: SurfaceGui))
	end
	rec.conn = board:GetAttributeChangedSignal(ATTR):Connect(function()
		NameBoards.apply(board)
	end)
	tracked[board] = rec
	bind(board)
	NameBoards.apply(board)
end

local function remove(board: Instance)
	local rec = tracked[board]
	if rec then
		rec.conn:Disconnect()
		if rec.powerConn then
			rec.powerConn:Disconnect()
		end
		if rec.ownerConn then
			rec.ownerConn:Disconnect()
		end
		for _, g in ipairs(rec.guards) do
			g:Disconnect()
		end
		tracked[board] = nil
	end
end

function NameBoards.labels(board: Instance): { TextLabel }
	local rec = tracked[board]
	return rec and rec.labels or {}
end

-- the Power numbers, one per face ("" while the row is hidden)
function NameBoards.powerLabels(board: Instance): { TextLabel }
	local rec = tracked[board]
	local out = {}
	if rec then
		for _, pr in ipairs(rec.rows) do
			table.insert(out, pr.text)
		end
	end
	return out
end

function NameBoards.start(_ctx)
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
	for _, b in ipairs(CollectionService:GetTagged(TAG)) do
		add(b)
	end
	-- a player's attribute is only reachable once the player is here: a board whose owner arrives later binds then
	Players.PlayerAdded:Connect(function()
		task.defer(function()
			for b in pairs(tracked) do
				bind(b)
				refreshPower(b)
			end
		end)
	end)
end

return NameBoards
