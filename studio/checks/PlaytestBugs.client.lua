if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5 playtest bugs P2 and P6 (scripter-p126, 2026-11-28): the client probe. studio/checks/PlaytestBugs.lua installs it as the
-- LocalScript HFB_BugProbe (first line stripped: a real client starts before the marker attribute replicates) and removes it.
-- The earlier checks looked at one still frame or a static model; these watch the REAL client for seconds while the avatar
-- walks among walking roamers, every frame:
--   P2 tags  (zone 1, ~12 s): per drawn roamer exactly one RoamTag; no RoamTag or BillboardGui anywhere else in HFB_ClientFx;
--            per tag, the visible mode (full / power / dot) changes at most 1 time in any 2 s and never twice inside 1 s;
--            the tag's height offset changes at most 1 time a second; Enabled never flips on and off inside 1 s;
--            two tags never sit within 1.5 studs of each other (a stacked pair).
--   P6 auras (zone 6, ~12 s): every live AuraPad in workspace.FxClient is within 1.5 studs (ground plane) of a DRAWN boss's pivot
--            on every frame, never at an invisible template (a Boss_* on a hidden pad), and the cubes orbit within 1.2 H of it.
-- Lines go to the server (RemoteEvent BugProbe) as "BUGPROBE ..."; the last is "BUGPROBE-DONE fails=<n>".
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ev = RS:WaitForChild("BugProbe", 20)
local lp = Players.LocalPlayer
local fails = 0
local function say(line)
	print("BUGPROBE " .. line)
	if ev then
		ev:FireServer(line)
	end
end
local function check(label, ok, extra)
	if not ok then
		fails += 1
	end
	say((ok and "PASS " or "FAIL ") .. label .. (extra ~= nil and (" (" .. tostring(extra) .. ")") or ""))
end
local function info(l)
	say("INFO " .. l)
end

-- M5-Z-3: the lane and the gates come from Config.Zones (gate n at GATE_FIRST + GATE_STEP (n - 1): 236 + 120 n on the M4 layout,
-- 236 + 200 n on the M5 one), never typed. The walk legs are fractions of the live roam area.
local ZoneCfg = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")).Zones
local LANE_X = ZoneCfg.LANE.origin.X
local GATE_FIRST, GATE_STEP = ZoneCfg.ROAM.FALLBACK_AREA.GATE_FIRST, ZoneCfg.ROAM.FALLBACK_AREA.GATE_STEP

local function fxFolder()
	return workspace:FindFirstChild("HFB_ClientFx") -- stream-ok: client-created folder
end

local function drawnRoamers(): { Model }
	local out = {}
	local f = fxFolder()
	if f then
		for _, m in ipairs(f:GetChildren()) do
			if m:IsA("Model") and m:GetAttribute("RoamerId") ~= nil then
				table.insert(out, m)
			end
		end
	end
	return out
end

local function hidden(m: Model): boolean
	local b = m.PrimaryPart or m:FindFirstChild("Body", true)
	return b ~= nil and b:IsA("BasePart") and b.LocalTransparencyModifier >= 0.99
end

-- walk the avatar along the lane (the camera follows and turns), at `zone` from along a to b
local function walk(root: BasePart, hum: Humanoid, zone: number, secs: number, sample: (number) -> ())
	local z0 = GATE_FIRST + GATE_STEP * (zone - 1)
	root.CFrame = CFrame.new(LANE_X, 4, z0 + 12)
	task.wait(2.5) -- the roamers of the room get drawn (one create a frame)
	local t0 = os.clock()
	local R = ZoneCfg.REGION
	local span, side = R.ROAM_ALONG_MAX - R.ROAM_ALONG_MIN, R.ROAM_HALF_WIDTH * 0.4
	local function along(f) return z0 + R.ROAM_ALONG_MIN + span * f end
	local legs = { Vector3.new(LANE_X - side, 3, along(0.35)), Vector3.new(LANE_X + side, 3, along(0.15)), Vector3.new(LANE_X, 3, along(0.8)), Vector3.new(LANE_X - side * 0.7, 3, along(0.02)) }
	local i = 0
	local conn = RunService.RenderStepped:Connect(function()
		sample(os.clock() - t0)
	end)
	while os.clock() - t0 < secs do
		i = i % #legs + 1
		hum:MoveTo(legs[i])
		hum.MoveToFinished:Wait()
	end
	conn:Disconnect()
end

local function main()
	local ch = lp.Character or lp.CharacterAdded:Wait()
	local root = ch:WaitForChild("HumanoidRootPart") :: BasePart
	local hum = ch:WaitForChild("Humanoid") :: Humanoid
	task.wait(2)

	-- ------------------------------------------------------------------ P2: tags in zone 1
	local per = {} -- gui -> { modes = {t}, offs = {t}, en = {t}, last = {mode, off, en} }
	local worstDup, strays, multi, frames = 0, 0, 0, 0
	local dupPairs = 0
	local overlapSince, maxOverlap = {}, 0
	walk(root, hum, 1, 10, function(t)
		frames += 1
		local f = fxFolder()
		if not f then
			return
		end
		local tags = {}
		for _, m in ipairs(drawnRoamers()) do
			local n = 0
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BillboardGui") then
					n += 1
					if d.Name == "RoamTag" then
						table.insert(tags, d)
					end
				end
			end
			if n > 1 then
				multi += 1
			end
		end
		for _, d in ipairs(f:GetDescendants()) do
			if d:IsA("BillboardGui") then
				local m = d:FindFirstAncestorOfClass("Model")
				if not (m and m:GetAttribute("RoamerId") ~= nil and m.Parent == f) then
					strays += 1
				end
			end
		end
		local shown, screen = {}, {}
		for _, g in ipairs(tags) do
			local name, power, dot = g:FindFirstChild("Name"), g:FindFirstChild("Power"), g:FindFirstChild("Dot")
			local attr = g:GetAttribute("TagMode") -- set by BossVisuals since the P2 fix (elements fade; Visible stays true)
			local mode = if not g.Enabled then "off" elseif attr ~= nil then attr elseif dot and dot.Visible then "dot" elseif name and name.Visible then "full" elseif power and power.Visible then "power" else "none"
			local off = g.StudsOffset.Y
			local r = per[g]
			if not r then
				r = { modes = {}, offs = {}, en = {}, last = { mode, off, g.Enabled } }
				per[g] = r
			else
				if mode ~= r.last[1] then
					table.insert(r.modes, t)
				end
				if math.abs(off - r.last[2]) > 0.05 then
					table.insert(r.offs, t)
				end
				if g.Enabled ~= r.last[3] then
					table.insert(r.en, t)
				end
				r.last = { mode, off, g.Enabled }
			end
			if g.Enabled and g.Adornee and (mode == "full" or mode == "power") then
				local cp = workspace.CurrentCamera.CFrame.Position
				local wp = g.Adornee.Position + g.StudsOffset
				if (wp - cp).Magnitude < 90 then
					table.insert(shown, wp)
					local cam = workspace.CurrentCamera
					local sp, on = cam:WorldToViewportPoint(wp)
					if on and sp.Z > 0 then
						local f = math.clamp(sp.Z / 30, 0.25, 1)
						local h = 4.4 * f * cam.ViewportSize.Y / (2 * sp.Z * math.tan(math.rad(cam.FieldOfView) / 2))
						table.insert(screen, { key = g.Parent and g.Parent.Parent and g.Parent.Parent.Name or "?", x = sp.X, y = sp.Y, h = h })
					end
				end
			end
		end
		-- two text tags covering each other on screen (the screenshot's stacked "Chomp Frog" pair): how long a pair stays covered
		local now = os.clock()
		local live = {}
		for a = 1, #screen do
			for b = a + 1, #screen do
				local A, B = screen[a], screen[b]
				local lim = math.max(A.h, B.h) * 0.7
				if math.abs(A.x - B.x) < lim * (10 / 4.4) * 0.6 and math.abs(A.y - B.y) < lim then
					local k = if A.key < B.key then A.key .. "|" .. B.key else B.key .. "|" .. A.key
					live[k] = true
					overlapSince[k] = overlapSince[k] or now
					maxOverlap = math.max(maxOverlap, now - overlapSince[k])
				end
			end
		end
		for k in pairs(overlapSince) do
			if not live[k] then
				overlapSince[k] = nil
			end
		end
		for a = 1, #shown do
			for b = a + 1, #shown do
				local d = (shown[a] - shown[b]).Magnitude
				if d < 1.5 then
					dupPairs += 1
				end
			end
		end
	end)
	local function worst(list: { number }, window: number): number
		local w = 0
		for i = 1, #list do
			local n = 0
			for j = i, #list do
				if list[j] - list[i] <= window then
					n += 1
				end
			end
			w = math.max(w, n)
		end
		return w
	end
	local tagCount, modeW1, modeW2, offW, enW, total = 0, 0, 0, 0, 0, 0
	for _, r in pairs(per) do
		tagCount += 1
		modeW1 = math.max(modeW1, worst(r.modes, 1))
		modeW2 = math.max(modeW2, worst(r.modes, 2))
		offW = math.max(offW, worst(r.offs, 1))
		enW = math.max(enW, worst(r.en, 1))
		total += #r.modes + #r.offs
	end
	info(("P2 zone 1: %d frames, %d tags seen, %d mode/offset changes in all"):format(frames, tagCount, total))
	check("P2 tags seen while walking in zone 1", tagCount >= 3, tagCount)
	check("P2 one BillboardGui per drawn roamer (frames with a second one)", multi == 0, multi)
	check("P2 no BillboardGui in HFB_ClientFx outside a drawn roamer (stray tag-frames)", strays == 0, strays)
	check("P2 no two shown tags within 1.5 studs (stacked pair-frames)", dupPairs == 0, dupPairs)
	check("P2 two text tags never cover each other on screen for more than 1.5 s", maxOverlap <= 1.5, ("%.2f s"):format(maxOverlap))
	check("P2 a tag's mode changes at most once in any 1 s", modeW1 <= 1, modeW1)
	check("P2 a tag's mode changes at most twice in any 2 s", modeW2 <= 2, modeW2)
	check("P2 a tag's height offset changes at most once in any 1 s", offW <= 1, offW)
	check("P2 a tag's Enabled never flips twice inside 1 s", enW <= 1, enW)

	-- ------------------------------------------------------------------ P6: auras in zone 6
	local maxOff, atHidden, cubeFar, padFrames, worstWhat = 0, 0, 0, 0, ""
	local seenMoving = 0
	local lastPos, moved, movingAura = {}, {}, 0
	local forced = nil
	walk(root, hum, 6, 10, function(t)
		if not forced and t > 0.5 then
			-- a moving aura must be in the sample: the nearest walking roamer is drawn as a Titan on this client only
			-- (BossFx re-reads Variant every 0.25 s; a Titan has a full aura whatever its tier). Put back after the window.
			local best, bd = nil, math.huge
			for _, m in ipairs(drawnRoamers()) do
				local d = (m:GetPivot().Position - root.Position).Magnitude
				local moving = lastPos[m] ~= nil and (m:GetPivot().Position - lastPos[m]).Magnitude > 0.01
				if d < bd and not hidden(m) and moving and not string.find(m.Name, "anchor", 1, true) then
					best, bd = m, d
				end
			end
			if best then
				forced = { m = best, v = best:GetAttribute("Variant") }
				best:SetAttribute("Variant", "titan")
			end
		end
		local fx = workspace:FindFirstChild("FxClient") -- stream-ok: client-created folder
		if not fx then
			return
		end
		local bosses = {} -- every drawn boss on this client: roamers, placed (base pads) and carried clones
		local all = {}
		local f = fxFolder()
		if f then
			for _, m in ipairs(f:GetDescendants()) do
				if m:IsA("Model") and m:GetAttribute("CreatureId") ~= nil then
					table.insert(all, m)
				end
			end
		end
		for _, m in ipairs(all) do
			if not hidden(m) then
				table.insert(bosses, m)
				local p = m:GetPivot().Position
				moved[m] = lastPos[m] ~= nil and (p - lastPos[m]).Magnitude > 0.01
				if moved[m] then
					seenMoving += 1
				end
				lastPos[m] = p
			end
		end
		local templ = {}
		for _, m in ipairs(CollectionService:GetTagged("HFB_Boss")) do
			if m:IsA("Model") and m:IsDescendantOf(workspace) and hidden(m) then
				table.insert(templ, m:GetPivot().Position)
			end
		end
		for _, pad in ipairs(fx:GetChildren()) do
			if pad.Name == "AuraPad" then
				padFrames += 1
				local best, bestM = math.huge, nil
				for _, m in ipairs(bosses) do
					local p = m:GetPivot().Position
					local d = Vector2.new(pad.Position.X - p.X, pad.Position.Z - p.Z).Magnitude
					if d < best then
						best, bestM = d, m
					end
				end
				for _, tp in ipairs(templ) do
					if Vector2.new(pad.Position.X - tp.X, pad.Position.Z - tp.Z).Magnitude < 1.5 then
						atHidden += 1
					end
				end
				if bestM and moved[bestM] then
					movingAura += 1
				end
				if best > maxOff then
					maxOff = best
					worstWhat = if bestM then bestM.Name else "no drawn boss"
				end
			end
		end
		for _, c in ipairs(fx:GetChildren()) do
			if c.Name == "AuraCube" then
				local best = math.huge
				for _, m in ipairs(bosses) do
					local h = m:GetAttribute("H") or 8
					best = math.min(best, (c.Position - m:GetPivot().Position).Magnitude / math.max(h, 1))
				end
				if best > 1.2 then
					cubeFar += 1
				end
			end
		end
	end)
	if forced and forced.m.Parent then
		forced.m:SetAttribute("Variant", forced.v)
	end
	info(("P6 forced Titan look on %s"):format(forced and forced.m.Name or "none"))
	info(("P6 zone 6: %d aura-pad frames, boss moves seen %d, worst pad offset %.2f studs (%s)"):format(padFrames, seenMoving, maxOff, worstWhat))
	check("P6 auras seen while walking in zone 6", padFrames > 0, padFrames)
	check("P6 drawn bosses walked during the window", seenMoving > 30, seenMoving)
	check("P6 aura frames on a boss that MOVED that frame (the follow is really measured)", movingAura > 30, movingAura)
	check("P6 no aura on an invisible template boss (pad-frames)", atHidden == 0, atHidden)
	check("P6 every aura ground ring within 1.5 studs of its drawn boss, every frame", maxOff <= 1.5, ("%.2f"):format(maxOff))
	check("P6 every orbit cube within 1.2 H of a drawn boss (cube-frames out)", cubeFar == 0, cubeFar)
	root.CFrame = CFrame.new(LANE_X, 4, 120) -- back to the hub
end

local ok, err = pcall(main)
if not ok then
	fails += 1
	say("FAIL probe error " .. tostring(err))
end
say("-DONE fails=" .. fails)
print("BUGPROBE-DONE fails=" .. fails)
