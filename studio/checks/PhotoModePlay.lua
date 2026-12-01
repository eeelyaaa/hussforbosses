if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Photo helper check, PLAY MODE (server), one shot a call: installed by PhotoMode.lua as ServerStorage.TmpChecks.PhotoModePlay, wrapped as
-- `return function(...) <this> end`. Run with run_script_in_play_mode (start_play):
--   require(game.ServerStorage.TmpChecks.PhotoModePlay)({ shot = "base" })        shot = base | punch | fight | icon | carry | flythrough | bosses | bagpower
-- flythrough / bosses / bagpower have their own sections below (ARGS.seconds for the flythrough length, ARGS.beat for the bosses; ARGS.variants = { 1, 2, 3 })
-- The edit-mode arming (PhotoMode.lua) set HFB_SaveOff and HFB_AgentGuard and the shot's HFB_Photo before play. Prints PASS / FAIL lines.
local ARGS = ...
local shot = ARGS and ARGS.shot or "base"
local Players = game:GetService("Players")
local LogService = game:GetService("LogService")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local TestHooks = require(RS.Shared.TestHooks)
local pass, fail = 0, 0
local function C(label, ok, detail)
	if ok then pass += 1 else fail += 1 end
	print(("%s PhotoMode/%s %s%s"):format(ok and "PASS" or "FAIL", shot, label, detail ~= nil and (" | " .. tostring(detail)) or ""))
	return ok
end
local errs = {}
local conn = LogService.MessageOut:Connect(function(m, t)
	if m:find("PASS PhotoMode", 1, true) or m:find("FAIL PhotoMode", 1, true) then return end
	if t == Enum.MessageType.MessageError then table.insert(errs, m)
	elseif t == Enum.MessageType.MessageWarning and (m:find("Photo", 1, true) or m:find("[HFB]", 1, true)) and not m:find("TestReport", 1, true) then table.insert(errs, m) end
end)
for _, e in ipairs(LogService:GetLogHistory()) do
	if e.messageType == Enum.MessageType.MessageError then table.insert(errs, "before: " .. e.message) end
end

local p = Players:GetPlayers()[1]
local t0 = os.clock()
while not p and os.clock() - t0 < 20 do task.wait(0.1) p = Players:GetPlayers()[1] end
assert(p, "no player")
C("HFB_SaveOff is true and the stand-in guard is armed (the manager's profile is never loaded)", workspace:GetAttribute("HFB_SaveOff") == true and (tonumber(workspace:GetAttribute("HFB_AgentGuard")) or 0) > os.time())
if ARGS and ARGS.seconds then workspace:SetAttribute("HFB_PhotoSeconds", ARGS.seconds) end
if ARGS and ARGS.tilt ~= nil then workspace:SetAttribute("HFB_PhotoTilt", ARGS.tilt) end
if ARGS and ARGS.beat then workspace:SetAttribute("HFB_PhotoBeat", ARGS.beat) end
if ARGS and ARGS.hud ~= nil then workspace:SetAttribute("HFB_PhotoHud", ARGS.hud) end
if workspace:GetAttribute("HFB_Photo") ~= shot then workspace:SetAttribute("HFB_Photo", shot) end
-- the helper is up when the server sets HFB_PhotoReady
local ready = false
t0 = os.clock()
while os.clock() - t0 < (ARGS and ARGS.wait or 50) do
	if p:GetAttribute("HFB_PhotoReady") == shot then ready = true break end
	task.wait(0.3)
end
C("the server helper reports ready for the shot", ready, ("%.1f s"):format(os.clock() - t0))
if not ready then
	print(("PhotoMode/%s pass=%d fail=%d"):format(shot, pass, fail)) conn:Disconnect() return
end
-- the boy: the applied description carries the verified Roblox-made hair, shirt and pants and white body colours
do
	local MPS = game:GetService("MarketplaceService")
	local want = { hair = { 63690008, "pal hair" }, shirt = { 144076358, "motorcycle" }, pants = { 144076760, "dark green jeans" } }
	local got = tostring(p:GetAttribute("HFB_PhotoAvatar") or "")
	local function field(k) return got:match(k .. "=([%w]+)") end
	for k, w in pairs(want) do
		local ok, info = pcall(function() return MPS:GetProductInfo(w[1], Enum.InfoType.Asset) end)
		local real = ok and tostring(info.Name):lower():find(w[2], 1, true) ~= nil and info.Creator.Id == 1
		print(("PhotoMode %s id %d: %s by %s"):format(k, w[1], ok and tostring(info.Name) or "not found", ok and tostring(info.Creator.Name) or "?"))
		C(("the applied %s is the verified Roblox-made item %d (GetProductInfo: name and creator Roblox)"):format(k, w[1]), real and field(k) == tostring(w[1]), got)
	end
	C("the body colours are white (head, torso, arms, legs f8f8f8)", field("head") == "f8f8f8" and field("torso") == "f8f8f8" and field("larm") == "f8f8f8" and field("lleg") == "f8f8f8", got)
end
task.wait(1.5)

-- ---------------------------------------------------------------- the flythrough and the bosses (their own checks)
local PARTS_FLOOR = 150 -- parts within 160 studs of the camera, counted once a second along the flythrough, and at each boss cut: never under this (the FLOOR)
local variants = (ARGS and ARGS.variants) or { 1, 2, 3 }
if shot == "flythrough" or shot == "bosses" then
	local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
	local PM = require(SPS:WaitForChild("HFB_PhotoMode"))
	local Config = require(RS.Shared.Config)
	C("the map constants the paths use are the game's own: gate Z of zones 1 to 6", (function() for n = 1, 6 do if PM.GATE(n) ~= Config.Zones.gateZ(n) then return false end end return true end)(), Config.Zones.gateZ(1) .. ".." .. Config.Zones.gateZ(6))
	local char = p.Character
	local seconds = tonumber(workspace:GetAttribute("HFB_PhotoSeconds")) or 12
	local beat = tonumber(workspace:GetAttribute("HFB_PhotoBeat")) or 0.93
		local tilt = math.clamp(tonumber(workspace:GetAttribute("HFB_PhotoTilt")) or 1, 0, 2)
	for _, v in ipairs(variants) do
		if shot == "flythrough" then
			-- geometry: a sphere (r 1.5) swept along the path every 0.05 s, and the camera point inside no part
			local path = PM.flyPath(v, seconds, tilt)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { char }
			local op = OverlapParams.new()
			op.FilterType = Enum.RaycastFilterType.Exclude
			op.FilterDescendantsInstances = { char }
			local hits, inside = {}, {}
			local prev = path.at(0)
			local steps = math.floor(seconds / 0.05)
			local rolls, minY, maxY, laneMin, laneMax, minPitch, maxPitch, startY, hubY = {}, math.huge, -math.huge, math.huge, -math.huge, math.huge, -math.huge, nil, nil
			for i = 0, steps do
				local eye, look, _, roll = path.at(i * 0.05)
				rolls[i] = math.deg(roll)
				minY, maxY = math.min(minY, eye.Y), math.max(maxY, eye.Y)
				local pitch = math.deg(math.asin((look - eye).Unit.Y))
				minPitch, maxPitch = math.min(minPitch, pitch), math.max(maxPitch, pitch)
				if i == 0 then startY = eye.Y end
				if not hubY and eye.Z >= 230 then hubY = eye.Y end
				if eye.Z >= PM.GATE(1) and eye.Z <= PM.GATE(6) + 100 then laneMin, laneMax = math.min(laneMin, eye.Y), math.max(laneMax, eye.Y) end
			end
			for i = 1, steps do
				local t = i * 0.05
				local eye = path.at(t)
				local d = eye - prev
				if d.Magnitude > 0.01 then
					local r = workspace:Spherecast(prev, 1.5, d, params)
					if r then table.insert(hits, ("t%.2f %s at (%d,%d,%d)"):format(t, r.Instance:GetFullName(), r.Position.X, r.Position.Y, r.Position.Z)) end
				end
				for _, part in ipairs(workspace:GetPartBoundsInRadius(eye, 1.5, op)) do
					table.insert(inside, ("t%.2f inside %s"):format(t, part:GetFullName()))
					break
				end
				prev = eye
			end
			for i = 1, math.min(#hits, 6) do print("PhotoMode/flythrough v" .. v .. " HIT " .. hits[i]) end
			for i = 1, math.min(#inside, 4) do print("PhotoMode/flythrough v" .. v .. " INSIDE " .. inside[i]) end
			C(("v%d the path has no geometry hit (sphere r 1.5 swept every 0.05 s, %d samples, %.0f studs)"):format(v, steps, path.length), #hits == 0 and #inside == 0, #hits .. " hits, " .. #inside .. " inside")
			-- the tilt (2026-11-30): the bank is bounded and smooth, the height band is the manager's, the pitch is stated
			local rmax, rateMax, accMax, prevRate = 0, 0, 0, 0
			for i = 0, steps do
				rmax = math.max(rmax, math.abs(rolls[i]))
				if i > 0 then
					local rate = (rolls[i] - rolls[i - 1]) / 0.05
					rateMax = math.max(rateMax, math.abs(rate))
					if i > 1 then accMax = math.max(accMax, math.abs(rate - prevRate) / 0.05) end
					prevRate = rate
				end
			end
			if v == 3 then
				C("v3 is not tilted (roll 0, the look as designed)", rmax == 0, ("max roll %.2f deg, pitch %.1f..%.1f"):format(rmax, minPitch, maxPitch))
			else
				C(("v%d roll is bounded: 2..%.0f deg at tilt %s (0 at tilt 0)"):format(v, 8 * tilt, tostring(tilt)), if tilt == 0 then rmax == 0 else (rmax <= 8 * tilt and rmax >= 2 * tilt), ("max %.2f deg"):format(rmax))
				C(("v%d roll is smooth (max rate %.1f deg/s <= %.0f, max change of the rate %.0f deg/s2 <= %.0f)"):format(v, rateMax, 20 * math.max(tilt, 1), accMax, 150 * math.max(tilt, 1)), rateMax <= 20 * math.max(tilt, 1) and accMax <= 150 * math.max(tilt, 1), ("rate %.1f acc %.0f"):format(rateMax, accMax))
				print(("PhotoMode/flythrough v%d tilt %s: eye Y %.1f..%.1f, start Y %.1f, Y at end of hub %.1f, lane Y %.1f..%.1f, pitch %.1f..%.1f deg, roll max %.2f deg, roll rate max %.1f deg/s"):format(v, tostring(tilt), minY, maxY, startY or 0, hubY or 0, laneMin, laneMax, minPitch, maxPitch, rmax, rateMax))
				if v == 1 then
					C("v1 flies low over the lane: Y 4.4 to 7.6 from gate 1 to the end of zone 6's lane (floor 0.4, the lintels' underside about 11)", laneMin >= 4.4 and laneMax <= 7.6, ("lane Y %.2f..%.2f"):format(laneMin, laneMax))
				else
					C("v2 starts about Y 55 and is about Y 22 at the end of the hub, then stays over the lintels (>= 21)", math.abs(startY - 55) <= 2 and math.abs((hubY or 0) - 22) <= 3 and laneMin >= 21, ("start %.1f hub end %.1f lane min %.1f"):format(startY, hubY or 0, laneMin))
				end
			end
		end
		p:SetAttribute("HFB_ProbeAsk", ("%s:%d:%d"):format(shot, v, math.floor(os.clock() * 1000)))
		local key = ("photo_%s_%d"):format(shot, v)
		TestHooks.reports[key] = nil
		local t = os.clock()
		while not TestHooks.reports[key] and os.clock() - t < (if shot == "flythrough" then seconds + 25 else beat * 10 + 30) do task.wait(0.3) end
		local r = TestHooks.reports[key]
		local d = r and HttpService:JSONDecode(r.json) or nil
		if C(("v%d the client probe answered"):format(v), d ~= nil) and d then
			if shot == "flythrough" then
				print(("PhotoMode/flythrough v%d stats: T=%s done=%s n=%s speed med %s p5 %s p95 %s max %s roll %s minParts %s at t %s z %s eyeMinY %s | parts %s"):format(v, tostring(d.T), tostring(d.doneAt), tostring(d.n), tostring(d.med), tostring(d.p5), tostring(d.p95), tostring(d.max), tostring(d.roll), tostring(d.minParts), tostring(d.minT), tostring(d.minZ), tostring(d.eyeMinY), tostring(d.parts)))
				C(("v%d total time matches HFB_PhotoSeconds (%.1f s) within 0.1 s"):format(v, seconds), d.doneAt ~= nil and math.abs(d.doneAt - seconds) <= 0.1, tostring(d.doneAt))
				local realRoll = d.roll ~= nil and math.deg(math.asin(math.min(d.roll, 1))) or 99
				C(("v%d the real camera's roll (measured on the camera every frame) is within the bound (<= %.0f deg at tilt %s)"):format(v, 8 * tilt, tostring(tilt)), if v == 3 or tilt == 0 then realRoll <= 0.2 else realRoll <= 8 * tilt + 0.3, ("%.2f deg"):format(realRoll))
				C(("v%d speed stays in a band (middle 60%%: 5th and 95th percentile within 20%% of the median)"):format(v), d.med ~= nil and d.med > 5 and d.p5 >= d.med * 0.8 and d.p95 <= d.med * 1.2, ("med %s p5 %s p95 %s"):format(tostring(d.med), tostring(d.p5), tostring(d.p95)))
				C(("v%d loaded parts near the camera (r 160) never fall under the floor of %d"):format(v, PARTS_FLOOR), d.minParts ~= nil and d.minParts >= PARTS_FLOOR, ("min %s at t %s, z %s"):format(tostring(d.minParts), tostring(d.minT), tostring(d.minZ)))
			else
				local ids, distinct, ok_in, ok_play, ok_tag, ok_parts, miss = {}, 0, true, true, true, true, {}
				for i, row in ipairs(d.rows) do
					local id, inside, worst, playing, tagged, parts, dist, move, h = row:match("^([%w_]+)|(%d)|(%-?%d+)|(%d)|(%d)|(%d+)|(%d+)|(%w+)|([%d%.]+)$")
					if not id then table.insert(miss, row) ok_in = false
					else
						if not ids[id] then ids[id] = true distinct += 1 end
						if inside ~= "1" then ok_in = false table.insert(miss, id .. " outside by " .. worst .. "/1000") end
						if playing ~= "1" and move == "nil" then ok_play = false table.insert(miss, id .. " no move") end
						if tagged ~= "0" then ok_tag = false end
						if tonumber(parts) < PARTS_FLOOR then ok_parts = false table.insert(miss, id .. " parts " .. parts) end
						print(("PhotoMode/bosses v%d cut %d %s inside=%s worst=%s playing=%s move=%s parts=%s dist=%s h=%s"):format(v, i, id, inside, worst, playing, move, parts, dist, h))
					end
				end
				C(("v%d ten distinct creatures"):format(v), distinct == 10 and #d.rows == 10, distinct)
				C(("v%d each creature's box is inside the safe 16:9 box at its cut"):format(v), ok_in, table.concat(miss, "; "))
				C(("v%d each creature plays a move (cheer or gloat) at its cut"):format(v), ok_play, table.concat(miss, "; "))
				C(("v%d loaded parts near the camera at every cut stay over the floor of %d"):format(v, PARTS_FLOOR), ok_parts, table.concat(miss, "; "))
				C(("v%d no clone is tagged, and none is left after the end (%s left, %s tagged), the depth-of-field effect is removed"):format(v, tostring(d.left), tostring(d.tagged)), ok_tag and d.left == 0 and d.tagged == 0 and d.dof == false, ("left %s tagged %s dof %s"):format(tostring(d.left), tostring(d.tagged), tostring(d.dof)))
				C(("v%d the ten cuts take 10 beats (%.2f s)"):format(v, beat * 10), d.doneAt ~= nil and d.doneAt > 0 and math.abs(d.doneAt - beat * 10) <= 0.25, tostring(d.doneAt))
			end
		end
	end
	task.wait(1)
	conn:Disconnect()
	C("no error in the log during the shot", #errs == 0, #errs > 0 and errs[1]:sub(1, 200) or nil)
	print(("PhotoMode/%s pass=%d fail=%d"):format(shot, pass, fail))
	return
end

local rows = {}
local power0 = 0
do local S0 = require(game:GetService("ServerScriptService"):WaitForChild("Data"):WaitForChild("Session")).get(p) power0 = S0 and S0.power or 0 end
for _, v in ipairs(variants) do
	p:SetAttribute("HFB_ProbeAsk", ("%s:%d:%d"):format(shot, v, math.floor(os.clock() * 1000)))
	local key = ("photo_%s_%d"):format(shot, v)
	TestHooks.reports[key] = nil
	local t = os.clock()
	while not TestHooks.reports[key] and os.clock() - t < 12 do task.wait(0.2) end
	local r = TestHooks.reports[key]
	local d = r and HttpService:JSONDecode(r.json) or nil
	rows[v] = d
	if C(("v%d the client probe answered"):format(v), d ~= nil) then
		C(("v%d subjects found (%d), the helper is ready"):format(v, d.n), d.ready == true and d.n >= (shot == "base" and 8 or 2), table.concat(d.pos, "; "))
		if shot == "bagpower" or d.counters ~= nil then
			local names = {} for n in tostring(d.guiNames):gmatch("[^,]+") do table.insert(names, n) end table.sort(names)
			C(("v%d HUD mode: only HussHud, HFB_Feel, HFB_FeelTop are enabled; CoreGui and prompts off"):format(v), table.concat(names, ",") == "HFB_Feel,HFB_FeelTop,HussHud" and d.core == false and d.prompts == false, tostring(d.guiNames))
			C(("v%d the power and cash counters are visible, the Huss button is visible and inside the safe box"):format(v), d.counters == true and d.huss == true and d.hussIn == true, ("counters=%s huss=%s hussIn=%s power='%s'"):format(tostring(d.counters), tostring(d.huss), tostring(d.hussIn), tostring(d.powerText)))
			C(("v%d the tiles, screens, toasts, prompts and event slot are not shown"):format(v), d.tilesOn == "", tostring(d.tilesOn))
			C(("v%d the hold bar shows while a burst is held (sampled 6 s)"):format(v), d.bar == true, tostring(d.bar))
		else
			C(("v%d HUD off: 0 enabled ScreenGuis, CoreGui off, ProximityPrompts off"):format(v), d.guis == 0 and d.core == false and d.prompts == false, ("guis=%s core=%s prompts=%s"):format(tostring(d.guis), tostring(d.core), tostring(d.prompts)))
		end
		C(("v%d every subject's screen position inside the safe box (left 72%%, below the top 12%%)"):format(v), #d.bad == 0, #d.bad > 0 and table.concat(d.bad, ",") or ("viewport %dx%d"):format(d.vp[1], d.vp[2]))
		C(("v%d the character's LocalTransparencyModifier is 0 on the frame after the camera update"):format(v), d.ltm == 0, d.ltm)
		C(("v%d the camera is the helper's (Scriptable, CFrame as solved), FOV %s"):format(v, tostring(d.fov)), d.camOk == true)
		if d.face ~= nil then C(("v%d the avatar faces its target within 15 degrees"):format(v), d.face <= 15, d.face .. " deg") end
		C(("v%d the plain avatar has a face (a Decal or the dynamic head FaceControls)"):format(v), d.faceDecal == true, d.headKids)
	end
end
-- the server's word on what was placed
local expect = p:GetAttribute("HFB_PhotoExpect") or 0
local nb = 0
if rows[1] then for _, n in ipairs(rows[1].pos) do if n:match("^boss") or n:match("^soft") then nb += 1 end end end
if shot == "bagpower" then
	local names = {} if rows[1] then for _, n in ipairs(rows[1].pos) do names[(n:match("^(%S+)"))] = true end end
	C("the avatar head, both gloves and the bag are framed (subjects avatar, gloveL, gloveR, bag)", names.avatar and names.gloveL and names.gloveR and names.bag or false, rows[1] and table.concat(rows[1].pos, "; ") or "")
	local S1 = require(game:GetService("ServerScriptService").Data.Session).get(p)
	local power1 = S1 and S1.power or 0
	C("Power rose while the shot ran (the counter climbs)", power1 > power0, ("%s -> %s"):format(tostring(power0), tostring(power1)))
end
if shot == "base" or shot == "punch" or shot == "bagpower" then C("every boss the shot grants is placed and framed (" .. expect .. ")", nb == expect, nb .. " seen") end
if shot == "fight" or shot == "icon" then C("a boss roamer is set for the shot and framed", p:GetAttribute("HFB_PhotoBoss") ~= nil and rows[1] ~= nil and (function() for _, n in ipairs(rows[1].pos) do if n:match("^boss") or n:match("^titan") or n:match("^frog") then return true end end return false end)(), p:GetAttribute("HFB_PhotoBoss")) end
task.wait(1)
conn:Disconnect()
C("no error in the log during the shot", #errs == 0, #errs > 0 and errs[1]:sub(1, 200) or nil)
print(("PhotoMode/%s pass=%d fail=%d"):format(shot, pass, fail))
