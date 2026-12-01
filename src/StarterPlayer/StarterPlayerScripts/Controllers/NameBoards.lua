--!nonstrict
-- Controllers/NameBoards (release-name-board, 2026-12-01; the manager: "should we put the users name on this board?"): the owner's name on
-- every plot's NameBoard (the blue board over the entrance, tagged HFB_NameBoard), on BOTH faces, so it reads from the hub and from inside the
-- plot. Display only: it draws the board's replicated attribute OwnerName (the owner's Roblox display name, set by Systems/Plots; "" while
-- the plot is free, and then nothing is drawn). No remote.
--   * SurfaceGuis in studs (PixelsPerStud, no BillboardGui): the text shrinks with distance like the board. White heavy text with the ink
--     stroke, the same as the bag sign's. The baked SurfaceGui BuildPlots left on the yard face is reused; the other face gets one made here.
--   * Streaming-safe: boards arrive and leave with the tag signals; the attribute is read on arrival and watched while the board lives.
-- API: NameBoards.start(ctx) (AUTO_START); NameBoards.labels(board) -> { TextLabel } (for checks); NameBoards.apply(board) (re-read the attribute).
local CollectionService = game:GetService("CollectionService")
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

local C = Skin.Tokens.colors
local N = Skin.Names

local tracked = {} -- board -> { conn = RBXScriptConnection, labels = { TextLabel } }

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
local function fitSize(board: BasePart, text: string): number
	local s = board.Size
	local dims = { s.X, s.Y, s.Z }
	table.sort(dims)
	local wStuds, hStuds = dims[3], dims[2] -- the face: the two larger sizes (the board is wider than tall)
	local availW = ((wStuds - 2 * EDGE_STUDS) * PPS - 2 * STROKE_PX) * FIT
	local availH = hStuds * PPS * (1 - 2 * MARGIN_Y) - 2 * STROKE_PX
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

function NameBoards.apply(board: Instance)
	local rec = tracked[board]
	if not rec then
		return
	end
	local text = textFor(board:GetAttribute(ATTR))
	for _, l in ipairs(rec.labels) do
		if l.Parent then
			l.Text = text
			l.Visible = text ~= ""
			if text ~= "" then
				task.spawn(function() -- GetTextBoundsAsync yields
					local size = fitSize(board :: BasePart, text)
					if l.Parent and l.Text == text then
						l.TextSize = size
					end
				end)
			end
		end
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
	local rec = { labels = {}, guards = {} }
	for _, f in ipairs(faces(board)) do
		local l = labelFor(board, f)
		table.insert(rec.labels, l)
		table.insert(rec.guards, guard(l))
	end
	rec.conn = board:GetAttributeChangedSignal(ATTR):Connect(function()
		NameBoards.apply(board)
	end)
	tracked[board] = rec
	NameBoards.apply(board)
end

local function remove(board: Instance)
	local rec = tracked[board]
	if rec then
		rec.conn:Disconnect()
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

function NameBoards.start(_ctx)
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
	for _, b in ipairs(CollectionService:GetTagged(TAG)) do
		add(b)
	end
end

return NameBoards
