if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Photo helper check, PLAY MODE (server), one shot a call: installed by PhotoMode.lua as ServerStorage.TmpChecks.PhotoModePlay, wrapped as
-- `return function(...) <this> end`. Run with run_script_in_play_mode (start_play):
--   require(game.ServerStorage.TmpChecks.PhotoModePlay)({ shot = "base" })        shot = base | punch | fight | icon | carry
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

local rows = {}
for v = 1, 3 do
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
		C(("v%d HUD off: 0 enabled ScreenGuis, CoreGui off, ProximityPrompts off"):format(v), d.guis == 0 and d.core == false and d.prompts == false, ("guis=%s core=%s prompts=%s"):format(tostring(d.guis), tostring(d.core), tostring(d.prompts)))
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
if rows[1] then for _, n in ipairs(rows[1].pos) do if n:match("^boss") then nb += 1 end end end
if shot == "base" or shot == "punch" then C("every boss the shot grants is placed and framed (" .. expect .. ")", nb == expect, nb .. " seen") end
if shot == "fight" or shot == "icon" then C("a boss roamer is set for the shot and framed", p:GetAttribute("HFB_PhotoBoss") ~= nil and rows[1] ~= nil and (function() for _, n in ipairs(rows[1].pos) do if n:match("^boss") or n:match("^titan") or n:match("^frog") then return true end end return false end)(), p:GetAttribute("HFB_PhotoBoss")) end
task.wait(1)
conn:Disconnect()
C("no error in the log during the shot", #errs == 0, #errs > 0 and errs[1]:sub(1, 200) or nil)
print(("PhotoMode/%s pass=%d fail=%d"):format(shot, pass, fail))
