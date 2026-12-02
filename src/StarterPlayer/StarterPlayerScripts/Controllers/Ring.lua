--!nonstrict
-- Controllers/Ring: two jobs.
--  1. SHIM (M3-04, m3-contract.md section A). The timing ring is gone; the release huss lives in Controllers/Hold. Ui/BagPanel (and the studio
--     checks) still read Ring.onBagPad / current / onEvent until M3-31 moves BagPanel; M3-07 deletes this part after that.
--  2. M7 W2 (gui-designer A; spec requirements/roadmap/m7-spec.md 6.3 and 1.6 item 4; contract m7-contract.md sections 4 and 7): the WORDS on a
--     roaming boss's ground ring and on the fight button.
--       TOO STRONG   a boss whose Power is above Config.ZoneGoals.TOO_STRONG_RATIO x the player's Power (m7-numbers 1.5: 2.5x, not 3x): the words
--                    hang over the ring's near edge and the fight button reads TOO STRONG. The fight STILL STARTS if pressed: no confirm, nothing
--                    here blocks anything. Flag ZONE_GOALS (off: the M6 ring and the word FIGHT).
--       1.5x YOU     the giant's ring (flag GIANT): the whole explanation of the scaled fight. The giant's Power is the server's (Giant.powerFor);
--                    the label states the fixed rule, never a number the client computed.
--     The label is a Ui/WorldLabel (a BillboardGui sized in STUDS, so it shrinks with distance like the ring: the manager's world-label rule),
--     on a tiny invisible anchor part at the ring's edge nearest the player. Display only; all words are Names.ui.zoneGoal.
--     Ring.startLabels() (called by Ui/ZoneGoal.start; Ring itself is wired by hand in Main.client and never auto-started), Ring.step() (one poll),
--     Ring.snapshot(), Ring.wantedFor(state, power), Ring.stop(). Overrides for checks: Ring._zoneGoalsOn / Ring._giantOn (booleans), Ring._power (number).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hold = require(script.Parent:WaitForChild("Hold"))

local Ring = {
	onBagPad = Hold.onBagPad,
	current = Hold.current,
	onEvent = Hold.onEvent,
}
Ring._zoneGoalsOn = nil
Ring._giantOn = nil
Ring._power = nil

local TICK_S = 0.2 -- how often the labels are re-read (a few table reads)
local LABEL_W, LABEL_H = 9, 1.9 -- studs (the boss tag is 10 x 4.4); the label is a studs size, never pixels
local EDGE_SHARE = 0.82 -- the anchor sits this share of the ring's radius from its centre, toward the player
local LIFT = 1.4 -- studs above the ring's top
local RATIO_FALLBACK = 2.5 -- m7-numbers 1.5, used only until Config.ZoneGoals.TOO_STRONG_RATIO exists

local labels = {} -- roamerId -> { anchor, gui, text, which }
local conn, acc = nil, 0
local promptChanged = nil -- the start prompt's own word, kept to put back
local promptWhich = nil
local stats = { ticks = 0, made = 0, destroyed = 0 }

local function lazy(parent: Instance, name: string)
	local m = parent:FindFirstChild(name)
	if not m then
		return nil
	end
	local ok, mod = pcall(require, m)
	return if ok and type(mod) == "table" then mod else nil
end

local function Shared()
	return ReplicatedStorage:WaitForChild("Shared")
end

local function flagOn(name: string, override): boolean
	if override ~= nil then
		return override == true
	end
	local ok, on = pcall(function()
		return require(Shared().Config).Features.client(name)
	end)
	return ok and on == true
end

local function ratioLimit(): number
	local ok, r = pcall(function()
		return require(Shared().Config).ZoneGoals.TOO_STRONG_RATIO
	end)
	return if ok and typeof(r) == "number" then r else RATIO_FALLBACK
end

local function myPower(): number
	if Ring._power ~= nil then
		return Ring._power
	end
	local lp = Players.LocalPlayer
	local v = lp and lp:GetAttribute("Stat_power")
	return if typeof(v) == "number" then v else 0
end

local function words()
	local Skin = require(Shared().Skin)
	return Skin.Names.ui.zoneGoal
end

-- The boss's Power as this client draws it: the number on its tag (BossVisuals prints Zones.POWER with the titan multiplier), else the table.
local function bossPower(st): number?
	if typeof(st.power) == "string" then
		local digits = string.gsub(st.power, "%D", "")
		local n = tonumber(digits)
		if n then
			return n
		end
	end
	local ok, p = pcall(function()
		return require(Shared().Config).Zones.POWER[st.creatureId]
	end)
	return if ok and typeof(p) == "number" then p else nil
end

-- Which word a roamer's state wants: "giant" | "tooStrong" | nil. A giant's word is the fixed rule; TOO STRONG needs Power above the ratio.
function Ring.wantedFor(st, power: number?): string?
	if typeof(st) ~= "table" or st.gone or st.dying or st.beaten or st.taken then
		return nil
	end
	if st.kind == "giant" then
		return if flagOn("GIANT", Ring._giantOn) then "giant" else nil
	end
	if not flagOn("ZONE_GOALS", Ring._zoneGoalsOn) then
		return nil
	end
	local bp = bossPower(st)
	local mine = power or myPower()
	if bp and bp / math.max(mine, 1) > ratioLimit() then
		return "tooStrong"
	end
	return nil
end

local function wordFor(which: string): string
	local w = words()
	return if which == "giant" then w.ringGiant else w.tooStrong
end

local function colourFor(which: string): Color3
	local C = require(Shared().Skin).Tokens.colors
	return if which == "giant" then C.band.hard else C.band.impossible
end

local function dropLabel(id: string)
	local l = labels[id]
	if l then
		if l.gui then
			l.gui:Destroy()
		end
		if l.anchor then
			l.anchor:Destroy()
		end
		labels[id] = nil
		stats.destroyed += 1
	end
end

local function makeLabel(id: string, st, which: string, BV, Kit, WorldLabel)
	local anchor = Instance.new("Part")
	anchor.Name = "RingWord_" .. id
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch, anchor.CastShadow = true, false, false, false, false
	anchor.CFrame = CFrame.new(st.ring.Position + Vector3.new(0, LIFT, 0))
	anchor.Parent = BV.fx()
	local gui = WorldLabel.new({ name = "RingWord", adornee = anchor, studsW = LABEL_W, studsH = LABEL_H, maxDistance = 90, nearStuds = 14 })
	local C = require(Shared().Skin).Tokens
	local plate = WorldLabel.plate(gui, C.colors.ink, 0.78, C.colors.ink)
	plate.Name = "Plate"
	local t = Instance.new("TextLabel")
	t.Name = "Word"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(0.94, 0.78)
	t.Position = UDim2.fromScale(0.03, 0.11)
	t.FontFace = Kit.Font()
	t.TextScaled = true
	t.TextColor3 = colourFor(which)
	t.Text = string.upper(wordFor(which))
	t.ZIndex = 3
	t.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = C.ui.textOutlinePx
	stroke.Color = C.colors.ink
	stroke.Parent = t
	labels[id] = { anchor = anchor, gui = gui, word = t, which = which }
	stats.made += 1
end

local function placeAnchor(l, st)
	local ring = st.ring
	if not (ring and ring.Parent) then
		return
	end
	local lp = Players.LocalPlayer
	local root = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	local centre = ring.Position
	local range = ring.Size.Y / 2 -- the cylinder's diameter lies along Y after its turn: Size = (0.2, 2r, 2r)
	local dir = Vector3.new(0, 0, 1)
	if root then
		local d = Vector3.new(root.Position.X - centre.X, 0, root.Position.Z - centre.Z)
		if d.Magnitude > 0.5 then
			dir = d.Unit
		end
	end
	l.anchor.CFrame = CFrame.new(centre + dir * range * EDGE_SHARE + Vector3.new(0, LIFT, 0))
end

-- the fight button's word: TOO STRONG while the boss in the player's fight range is above the ratio (the fight still starts), FIGHT otherwise
local function updatePrompt(BV, Prompts)
	local parts = Prompts and Prompts.parts()
	local k = parts and parts.kinds and parts.kinds.start
	if not (k and k.button and k.button.label) then
		return
	end
	local want = nil
	local lp = Players.LocalPlayer
	local root = lp and lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if root and k.button.root.Visible then
		local id = BV.inRange(root.Position)
		local st = id and BV.roamState(id)
		want = st and Ring.wantedFor(st) or nil
		if want == "giant" then
			want = nil -- the giant's fight button keeps its own word (FIGHT / the refusal toasts)
		end
	end
	local label = k.button.label
	if want == "tooStrong" then
		local text = string.upper(words().tooStrong)
		if label.Text ~= text then
			promptChanged = promptChanged or label.Text
			label.Text = text
		end
		promptWhich = want
	elseif promptWhich ~= nil then
		if promptChanged and label.Text ~= promptChanged then
			label.Text = promptChanged
		end
		promptChanged, promptWhich = nil, nil
	end
end

function Ring.step()
	stats.ticks += 1
	local pg = script.Parent.Parent
	local BV = lazy(script.Parent, "BossVisuals")
	local Kit = lazy(pg.Ui, "Kit")
	local WorldLabel = lazy(pg.Ui, "WorldLabel")
	if not (BV and Kit and WorldLabel and type(BV.roamIds) == "function") then
		return
	end
	local power = myPower()
	local seen = {}
	for _, id in ipairs(BV.roamIds()) do
		local st = BV.roamState(id)
		local which = st and st.drawn and st.ring and st.ringShown and Ring.wantedFor(st, power) or nil
		if which then
			seen[id] = true
			local l = labels[id]
			if l and l.which ~= which then
				dropLabel(id)
				l = nil
			end
			if not l then
				makeLabel(id, st, which, BV, Kit, WorldLabel)
				l = labels[id]
			end
			placeAnchor(l, st)
		end
	end
	for id in pairs(labels) do
		if not seen[id] then
			dropLabel(id)
		end
	end
	local Prompts = lazy(pg.Ui, "Prompts")
	updatePrompt(BV, Prompts)
end

function Ring.stop()
	if conn then
		conn:Disconnect()
		conn = nil
	end
	for id in pairs(table.clone(labels)) do
		dropLabel(id)
	end
	local pg = script.Parent.Parent
	local Prompts = lazy(pg.Ui, "Prompts")
	local parts = Prompts and Prompts.parts()
	local k = parts and parts.kinds and parts.kinds.start
	if promptChanged and k and k.button and k.button.label then
		k.button.label.Text = promptChanged
	end
	promptChanged, promptWhich = nil, nil
end

function Ring.startLabels()
	if conn or not RunService:IsRunning() then
		return
	end
	conn = RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= TICK_S then
			acc = 0
			local ok, err = pcall(Ring.step)
			if not ok then
				warn("[HFB] Ring.step: " .. tostring(err))
			end
		end
	end)
end

function Ring.snapshot()
	local out = {}
	for id, l in pairs(labels) do
		out[id] = { which = l.which, text = l.word and l.word.Text, gui = l.gui, anchor = l.anchor }
	end
	return { labels = out, promptWhich = promptWhich, stats = stats }
end

return Ring
