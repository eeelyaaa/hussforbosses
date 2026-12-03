--!nonstrict
-- Controllers/Ring: two jobs.
--  1. SHIM (M3-04, m3-contract.md section A). The timing ring is gone; the release huss lives in Controllers/Hold. Ui/BagPanel (and the studio
--     checks) still read Ring.onBagPad / current / onEvent until M3-31 moves BagPanel; M3-07 deletes this part after that.
--  2. M7 W2 (spec requirements/roadmap/m7-spec.md 1.6 item 4): the WORD on the giant's ground ring.
--       (none)       M7R2-B (the manager, 2026-12-02): the giant's "1.5x YOU" word is removed; wantedFor returns nil for every roamer.
--                    Was: the giant's ring (flag GIANT): the whole explanation of the scaled fight. The giant's Power is the server's (Giant.powerFor);
--                    the label states the fixed rule, never a number the client computed.
--     There is no warning label on any other boss and the fight button never changes its word (the manager, 2026-12-02: every boss can be
--     fought; the tag's difficulty word is the only signal).
--     The label is a Ui/WorldLabel (a BillboardGui sized in STUDS, so it shrinks with distance like the ring: the manager's world-label rule),
--     on a tiny invisible anchor part at the ring's edge nearest the player. Display only; the words are Names.ui.zoneGoal.
--     Ring.startLabels() (called by Ui/ZoneGoal.start; Ring itself is wired by hand in Main.client and never auto-started), Ring.step() (one poll),
--     Ring.snapshot(), Ring.wantedFor(state), Ring.stop(). Overrides for checks: Ring._giantOn (boolean).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hold = require(script.Parent:WaitForChild("Hold"))

local Ring = {
	onBagPad = Hold.onBagPad,
	current = Hold.current,
	onEvent = Hold.onEvent,
}
Ring._giantOn = nil

local TICK_S = 0.2 -- how often the labels are re-read (a few table reads)
local LABEL_W, LABEL_H = 9, 1.9 -- studs (the boss tag is 10 x 4.4); the label is a studs size, never pixels
local EDGE_SHARE = 0.82 -- the anchor sits this share of the ring's radius from its centre, toward the player
local LIFT = 1.4 -- studs above the ring's top

local labels = {} -- roamerId -> { anchor, gui, text, which }
local conn, acc = nil, 0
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

-- Which word a roamer's state wants: "giant" | nil. The giant's word is the fixed rule.
function Ring.wantedFor(st): string?
	if typeof(st) ~= "table" or st.gone or st.dying or st.beaten or st.taken then
		return nil
	end
	-- M7R2-B (the manager, 2026-12-02: "also get rid of the 1.5x you under the giant boss."): the giant's ring carries no word now, so no
	-- roamer wants one and no label is ever made. The giant's fight scaling is unchanged (server, Giant.powerFor).
	return nil
end

local function wordFor(_which: string): string
	return "" -- M7R2-B: no ring word exists any more (Names ringGiant removed)
end

local function colourFor(_which: string): Color3
	return require(Shared().Skin).Tokens.colors.band.hard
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

function Ring.step()
	stats.ticks += 1
	local pg = script.Parent.Parent
	local BV = lazy(script.Parent, "BossVisuals")
	local Kit = lazy(pg.Ui, "Kit")
	local WorldLabel = lazy(pg.Ui, "WorldLabel")
	if not (BV and Kit and WorldLabel and type(BV.roamIds) == "function") then
		return
	end
	local seen = {}
	for _, id in ipairs(BV.roamIds()) do
		local st = BV.roamState(id)
		local which = st and st.drawn and st.ring and st.ringShown and Ring.wantedFor(st) or nil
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
end

function Ring.stop()
	if conn then
		conn:Disconnect()
		conn = nil
	end
	for id in pairs(table.clone(labels)) do
		dropLabel(id)
	end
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
	return { labels = out, stats = stats }
end

return Ring
