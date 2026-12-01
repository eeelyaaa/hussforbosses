if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M1-16: the check probe, a CLIENT script. CheckAll ("prepare") installs this file as the LocalScript
-- StarterPlayer.StarterPlayerScripts.HFB_CheckProbe for the checks and "cleanup" removes it (it must never ship).
-- It idles until the Studio-script switch Workspace.HFB_CheckProbe is set (team/test-hooks.md, "Studio-script switches"):
--   "fuzz"  : malformed payloads to every c2s remote, paced under each remote's rate limit (Refusals phase b)
--   "rate"  : 10 calls of each c2s remote in one frame (Refusals phase b, the rate limits)
--   "buy:<track>:<expect>" : one valid Upgrades.Buy { track, expect } (checks/E2E.lua, W3 integration)
--   "moves" : wraps the client's BossMoves.play and reports every play: the move, the overlay it cut, the overlay after
--             (NoDelay). The wrapper stays until the play session ends.
--   "carry:..." (REL-CARRY-7, what the client draws) and "walkto:..." (REL-CARRY-10 / REL-HAZ-1, a real walk): see their functions.
-- Reports go out as Profile.TestReport "probe" (Studio only, <= 1 KB). Never runs outside Studio.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))

local function report(data)
	local ok, json = pcall(HttpService.JSONEncode, HttpService, data)
	if ok then
		if #json > 1000 then json = json:sub(1, 1000) end
		Net.get("Profile", "TestReport"):FireServer({ name = "probe", json = json })
	end
end

local NAN, INF = 0 / 0, math.huge
local junk = { 5, "x", true, {}, { 1, 2, 3 }, { nested = { deep = {} } } } -- plus nil, sent first
local FUZZ = {
	{ "Punch", "Report", {
		{ seq = "1", context = "bag", grade = "good", tapServerTime = 1 },
		{ seq = NAN, context = "bag", grade = "good" },
		{ seq = INF, context = "bag", grade = "good" },
		{ seq = 1e308, context = "bag", grade = "good" },
		{ seq = -1, context = "bag", grade = "good" },
		{ seq = 1.5, context = "bag", grade = "good" },
		{ seq = 7, context = "cake", grade = "good" },
		{ seq = 8, context = "bag", grade = "great" },
		{ seq = 9, context = "bag" },
		{ seq = 10, grade = "good" },
		{ seq = 11, context = "bag", grade = "good", tapServerTime = NAN },
		{ seq = 12, context = "bag", grade = "good", tapServerTime = "now" },
		{ seq = 13, context = { "bag" }, grade = "good" },
	} },
	-- W3 integration: Fight.Start takes { roamerId }; a legacy { padId } (even a live roamer's id) starts nothing
	{ "Fight", "Start", { { padId = 5 }, { padId = NAN }, { padId = true }, { padId = { "z1_fixed" } }, { padId = string.rep("z", 500) }, { pad = "z1_fixed" }, { padId = "nope" },
		{ roamerId = 5 }, { roamerId = NAN }, { roamerId = "z9_anchor" }, { roamerId = "z1_fixed" }, { roamerId = "z1_roam9" }, { roamerId = string.rep("z", 500) }, { roamerId = { "z1_anchor" } }, { padId = "z1_anchor" } } },
	-- W2/W3's new c2s remotes (M3-F6-1 Upgrades.Buy, M3-F9-4 Pets.Show), paced under their limits like the others
	{ "Upgrades", "Buy", { { track = 1 }, { track = "x" }, { track = "walk", expect = NAN }, { track = "walk", expect = -1 }, { track = string.rep("w", 500) }, { track = { "walk" } }, { expect = 0 } } },
	{ "Pets", "Show", { { shown = "pet_power" }, { shown = { 1, 2, 3, 4 } }, { shown = { "pet_power", "pet_power" } }, { shown = { "nope" } }, { shown = { NAN } }, { shown = { "pet_power", "pet_cash", "pet_zoom", "pet_focus" } }, { list = {} } } },
	{ "Fight", "Run", { { 1, 2 }, { x = NAN } } },
	{ "Carry", "Grab", { { uid = 42 }, { uid = NAN }, { uid = true }, { uid = string.rep("u", 500) }, { id = "x" }, { uid = { "x" } } } },
	-- REL-CARRY-2: Carry.Drop (rate 1/s from Shared/Net): only sure == true may drop; none of these is
	{ "Carry", "Drop", { { sure = "true" }, { sure = 1 }, { sure = NAN }, { sure = false }, { sure = { true } }, { yes = true } } },
	{ "Base", "Place", { { spotIndex = 0 }, { spotIndex = 11 }, { spotIndex = 1.5 }, { spotIndex = "1" }, { spotIndex = NAN }, { spotIndex = INF }, { spotIndex = 1e308 }, { spot = 1 }, { spotIndex = { 1 } } } },
	{ "Profile", "TestReport", { { name = 5, json = "{}" }, { name = "fz", json = 5 }, { name = string.rep("n", 41), json = "{}" }, { name = "fz", json = string.rep("j", 1100) }, { name = "_dropped", json = "{}" }, { json = "{}" } } },
}

local function fuzz()
	local sent = {}
	local threads = 0
	for _, fr in ipairs(FUZZ) do
		threads += 1
		task.spawn(function()
			local key = fr[1] .. "." .. fr[2]
			local remote = Net.get(fr[1], fr[2])
			local list = {}
			for _, j in ipairs(junk) do table.insert(list, { v = j }) end
			table.insert(list, 1, { v = nil })
			for _, pl in ipairs(fr[3]) do table.insert(list, { v = pl }) end
			local gap = if key == "Profile.TestReport" then 0.35 else 1.05 / (require(ReplicatedStorage.Shared.Config).Punch.RATE[key] or Net.rateFor(fr[1], fr[2]) or 1) -- REL-CARRY-2: an M2+ entry's own rate -- TestReport shares its 10/s with the TestClient reports
			local n = 0
			for _, item in ipairs(list) do
				remote:FireServer(item.v)
				n += 1
				task.wait(gap)
			end
			sent[key] = n
			threads -= 1
		end)
	end
	local t = os.clock()
	while threads > 0 and os.clock() - t < 22 do task.wait(0.1) end
	task.wait(1.2) -- the TestReport window empties before the done report
	report({ done = "fuzz", sent = sent })
end

local function rate()
	local sent = {}
	for _, fr in ipairs({ { "Punch", "Report", { seq = "x" } }, { "Fight", "Start", { padId = 5 } }, { "Fight", "Run", {} }, { "Carry", "Grab", { uid = 42 } }, { "Base", "Place", { spotIndex = 0 } }, { "Carry", "Drop", { sure = false } } }) do
		local remote = Net.get(fr[1], fr[2])
		for _ = 1, 10 do remote:FireServer(fr[3]) end
		sent[fr[1] .. "." .. fr[2]] = 10
	end
	task.wait(0.3)
	report({ done = "rate", sent = sent })
end

local movesOn = false
local function moves()
	if movesOn then return end
	movesOn = true
	local ps = game:GetService("Players").LocalPlayer:WaitForChild("PlayerScripts")
	local BM = require(ps:WaitForChild("Controllers"):WaitForChild("BossMoves"))
	local orig = BM.play
	local buf = {}
	local t0 = os.clock()
	BM.play = function(model, name, opts)
		local _, before = BM.current(model)
		local r = orig(model, name, opts)
		local _, after = BM.current(model)
		-- M2-28: the review line (M2-32) loops every move on its own bosses all the time; only the fight's boss counts
		local rl = workspace:FindFirstChild("ReviewLine")
		if not (rl and typeof(model) == "Instance" and model:IsDescendantOf(rl)) then
			table.insert(buf, { name, before or false, after or false, math.floor((os.clock() - t0) * 1000) })
		end
		return r
	end
	task.spawn(function()
		while true do
			task.wait(1)
			if #buf > 0 then
				local out = {}
				while #buf > 0 and #out < 14 do table.insert(out, table.remove(buf, 1)) end
				report({ moves = out })
			end
		end
	end)
	report({ done = "moves" })
end

-- REL-CARRY-7 (the manager's playtest, 2026-11-30: "if you drop something, then fight another one and pick it up, it doesn't go on top of
-- your character"): "carry:<n>:<secs>:<walk 0|1>[:<dropX>,<dropY>,<dropZ>]" watches what this client DRAWS for <secs> s, every frame,
-- independent of Controllers/Carry's own bookkeeping: every boss model in Workspace.HFB_ClientFx (a CreatureId, no RoamerId: not a roamer)
-- whose bounding box is over the head (centre flat <= 2.5 studs, bottom 1 below to 4 above the head's top) counts as ON THE HEAD; one within 4 studs
-- (flat) of the drop point counts as ON THE GROUND. walk 1: the humanoid walks +X 1 s, -X 1 s (and so on) while it watches. Reports
-- Profile.TestReport "probe" { carry = n, frames, one (frames with exactly one on the head), zero, many, maxFlat, dyMin, dyMax, visible
-- (frames whose head model's Body draws), walked (the farthest the root got from where it started), first (frame of the first one on the head), ground (max models at the drop), st/uid/carried/hop (Controllers/Carry.snapshot at the end) }.
local function carryWatch(n, secs, walk, dropAt)
	local Players = game:GetService("Players")
	local lp = Players.LocalPlayer
	local ps = lp:WaitForChild("PlayerScripts")
	local CarryC = require(ps:WaitForChild("Controllers"):WaitForChild("Carry"))
	local r = { carry = n, frames = 0, one = 0, zero = 0, many = 0, maxFlat = 0, dyMin = 99, dyMax = -99, visible = 0, ground = 0, walked = 0 }
	local t0 = os.clock()
	local dir = 1
	local nextTurn = t0 + 1
	local conn
	local done = false
	local startPos
	-- the default control script calls Humanoid:Move every frame with the (empty) input: switch it off while the probe walks
	local controls = nil
	if walk then
		pcall(function()
			local pm = ps:FindFirstChild("PlayerModule")
			controls = pm and require(pm):GetControls() or nil
			if controls then controls:Disable() end
		end)
	end
	t0 = os.clock()
	nextTurn = t0 + 1
	-- WHEN to sample (measured 2026-11-30): what is drawn is the state after every RenderStepped handler of the frame. Studio (window in the
	-- background) runs about 4 Heartbeats per drawn frame and BossMoves poses a carried body in its own space on each one; Controllers/Carry
	-- re-bases it onto the head on RenderStepped. Stepped and a BindToRenderStep callback (even at priority Last + 1) both see the body
	-- BEFORE that re-base (12 studs off while walking; Carry's own after-write error 0). So the probe samples from a task.defer queued in
	-- its RenderStepped handler: it runs after the frame's other RenderStepped handlers, before the frame is drawn.
	local hb, hbMax = 0, 0
	local hbConn = RunService.Heartbeat:Connect(function() hb += 1 end)
	local rsConn
	conn = { Disconnect = function() rsConn:Disconnect(); hbConn:Disconnect(); r.hbMax = hbMax end }
	local sample
	rsConn = RunService.RenderStepped:Connect(function()
		hbMax = math.max(hbMax, hb)
		hb = 0
		task.defer(sample)
	end)
	sample = function()
		if done then return end
		local ch = lp.Character
		local head = ch and ch:FindFirstChild("Head")
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if not (head and hum and root) then return end
		startPos = startPos or root.Position
		if walk then
			if os.clock() >= nextTurn then dir = -dir; nextTurn += 1 end
			hum:Move(Vector3.new(dir, 0, 0), false)
		end
		local top = head.Position.Y + head.Size.Y / 2
		local fx = workspace:FindFirstChild("HFB_ClientFx")
		local onHead, ground = 0, 0
		if fx then
			for _, m in ipairs(fx:GetChildren()) do
				if m:IsA("Model") and m:GetAttribute("CreatureId") ~= nil and m:GetAttribute("RoamerId") == nil then
					-- the model's box: its centre over the head (flat), its bottom against the head's top (dy)
					local bcf, bsz = m:GetBoundingBox()
					local pv = bcf.Position
					local flat = Vector2.new(pv.X - head.Position.X, pv.Z - head.Position.Z).Magnitude
					local dy = pv.Y - bsz.Y / 2 - top
					if flat <= 8 and dy > -3 and dy < 8 then r.near = math.max(r.near or 0, math.floor(flat * 100 + 0.5) / 100) end
					if r.frames % 10 == 0 and flat < 30 then
						r.trace = r.trace or {}
						local bp = m.PrimaryPart and m.PrimaryPart.Position or pv
						local hp = m:FindFirstChild("Head") and m.Head.Position or pv
						local cs = CarryC.snapshot()
						local cw = (cs.px and cs.pz) and Vector2.new(cs.px - m:GetPivot().Position.X, cs.pz - m:GetPivot().Position.Z).Magnitude or -1
						if #r.trace < 14 then table.insert(r.trace, ("%.1f,%.1f b%.1f h%.1f e%s w%.1f"):format(flat, dy,
							Vector2.new(bp.X - head.Position.X, bp.Z - head.Position.Z).Magnitude, Vector2.new(hp.X - head.Position.X, hp.Z - head.Position.Z).Magnitude, tostring(cs.headDist), cw)) end
					end
					if flat <= 2.5 and dy >= -1 and dy <= 4 then
						onHead += 1
						r.maxFlat = math.max(r.maxFlat, math.floor(flat * 100 + 0.5) / 100)
						r.dyMin = math.min(r.dyMin, math.floor(dy * 100 + 0.5) / 100)
						r.dyMax = math.max(r.dyMax, math.floor(dy * 100 + 0.5) / 100)
						local body = m.PrimaryPart
						if body and body.Transparency < 1 and body.LocalTransparencyModifier < 1 then r.visible += 1 end
					elseif dropAt and Vector2.new(pv.X - dropAt.X, pv.Z - dropAt.Z).Magnitude <= 4 then
						ground += 1
					end
				end
			end
		end
		r.frames += 1
		if onHead == 1 then r.one += 1; r.first = r.first or r.frames elseif onHead == 0 then r.zero += 1 else r.many += 1 end
		r.walked = math.max(r.walked, math.floor(((root.Position - startPos) * Vector3.new(1, 0, 1)).Magnitude * 10 + 0.5) / 10)
		r.ground = math.max(r.ground, ground)
	end
	while os.clock() - t0 < secs do task.wait(0.05) end
	done = true
	conn:Disconnect()
	local ch = lp.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if hum and walk then hum:Move(Vector3.zero, false) end
	if controls then pcall(function() controls:Enable() end) end
	local s = CarryC.snapshot()
	r.st, r.uid, r.carried, r.hop, r.dropped = s.st, s.uid, s.carried, s.hop, s.dropped
	report(r)
end

-- REL-CARRY-10 / REL-HAZ-1: "walkto:<n>:<x>,<z>:<secs>" makes THIS client's humanoid walk (Humanoid:MoveTo, the default controls off, as a
-- player holding the stick) to the flat point (x, z) at its own height, for at most <secs> s; then it stands still and the controls come back.
-- No PivotTo: the server sees a real walk (its walk-in grab and its hazard hit test). Reports { walkto = n, reached, dist, x, z }.
local function walkTo(n, x, z, secs)
	local Players = game:GetService("Players")
	local lp = Players.LocalPlayer
	local ps = lp:WaitForChild("PlayerScripts")
	local controls = nil
	pcall(function()
		local pm = ps:FindFirstChild("PlayerModule")
		controls = pm and require(pm):GetControls() or nil
		if controls then controls:Disable() end
	end)
	local t0 = os.clock()
	local reached, dist = false, -1
	while os.clock() - t0 < secs do
		local ch = lp.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if hum and root then
			local goal = Vector3.new(x, root.Position.Y, z)
			dist = ((goal - root.Position) * Vector3.new(1, 0, 1)).Magnitude
			if dist <= 0.8 then reached = true break end
			hum:MoveTo(goal)
		end
		task.wait(0.1)
	end
	local ch = lp.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if hum and root then hum:MoveTo(root.Position); hum:Move(Vector3.zero, false) end
	if controls then pcall(function() controls:Enable() end) end
	report({ walkto = n, reached = reached, dist = math.floor(dist * 100 + 0.5) / 100, x = root and math.floor(root.Position.X * 10) / 10, z = root and math.floor(root.Position.Z * 10) / 10 })
end

local function onMode()
	local m = workspace:GetAttribute("HFB_CheckProbe")
	if type(m) == "string" and m:sub(1, 7) == "walkto:" then
		local n, x, z, secs = m:match("^walkto:(%d+):([%-%d%.]+),([%-%d%.]+):([%d%.]+)$")
		if n then task.spawn(walkTo, tonumber(n), tonumber(x), tonumber(z), tonumber(secs)) end
		return
	end
	if type(m) == "string" and m:sub(1, 6) == "carry:" then
		local n, secs, walk, rest = m:match("^carry:(%d+):([%d%.]+):(%d)(.*)$")
		local dropAt = nil
		if rest and rest ~= "" then
			local x, y, z = rest:match("^:([%-%d%.]+),([%-%d%.]+),([%-%d%.]+)$")
			if x then dropAt = Vector3.new(tonumber(x), tonumber(y), tonumber(z)) end
		end
		if n then task.spawn(carryWatch, tonumber(n), tonumber(secs), walk == "1", dropAt) end
		return
	end
	if m == "fuzz" then task.spawn(fuzz)
	elseif m == "rate" then task.spawn(rate)
	elseif m == "moves" then task.spawn(moves)
	-- W3 integration (checks/E2E.lua): one valid Upgrades.Buy from the real client, as the Upgrades screen's buy button sends it
	elseif type(m) == "string" and m:sub(1, 4) == "buy:" then
		local track, expect = m:match("^buy:([%w_]+):(%d+)$")
		if track then
			Net.get("Upgrades", "Buy"):FireServer({ track = track, expect = tonumber(expect) })
			report({ done = "buy", track = track })
		end
	end
end
workspace:GetAttributeChangedSignal("HFB_CheckProbe"):Connect(onMode)
onMode()
