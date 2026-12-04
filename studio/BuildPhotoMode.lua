if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6 release art: the STUDIO-ONLY photo helper (the orchestrator's captures for the game page, team/verification/m6-photo-mode.md).
-- Installs: Script HFB_PhotoModeServer (ServerScriptService), LocalScript HFB_PhotoModeClient and ModuleScript HFB_PhotoMode (StarterPlayerScripts),
-- from studio/photo/. Both scripts delete themselves (and the module) on a live server; the server script purges FIRST, whatever the place marker says.
-- Driven by Workspace.HFB_Photo = base | punch | fight | icon | carry | flythrough | bosses | bagpower | shot (test hook, Shared/TestHooks), plus HFB_PhotoVariant, HFB_PhotoSeconds, HFB_PhotoBeat, HFB_PhotoHud. Re-runnable. Take it out before publishing:
--   require(game.ServerStorage.DevSync:Clone()).run("RemovePhotoMode.lua")
--   require(game.ServerStorage.DevSync:Clone()).run("BuildPhotoMode.lua")     (needs the DevSync sync first: TestHooks has the Photo rows)
local HttpService = game:GetService("HttpService")
local SSS = game:GetService("ServerScriptService")
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local BASE = "http://127.0.0.1:34874/studio/photo/"
local fails = 0
local function check(l, ok, x) print(("BuildPhotoMode: %s %s%s"):format(ok and "PASS" or "FAIL", l, x and (" (" .. x .. ")") or "")) if not ok then fails += 1 end end

for _, p in ipairs({ { SPS, "HFB_PhotoMode" }, { SPS, "HFB_CamRig" }, { SPS, "HFB_Shots" }, { SPS, "HFB_PhotoModeClient" }, { SPS, "HFB_PhotoProbe" }, { SSS, "HFB_PhotoModeServer" } }) do
	local o = p[1]:FindFirstChild(p[2]) if o then o:Destroy() end
end

local GUARD = 'if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end'
local function mk(cls, name, file, parent)
	local s = Instance.new(cls) s.Name = name
	local text = HttpService:GetAsync(BASE .. file, true)
	local nl = text:find("\n", 1, true)
	-- only ever drop the place-guard line (runtime copies gate on IsStudio; the server one purges first)
	assert(nl and text:sub(1, nl - 1):gsub("\r$", "") == GUARD, "BuildPhotoMode: " .. file .. " does not start with the place-guard line; refusing to install it")
	s.Source = text:sub(nl + 1)
	s.Parent = parent
	return s
end
local mod = mk("ModuleScript", "HFB_PhotoMode", "Rigs.lua", SPS)
local rig = mk("ModuleScript", "HFB_CamRig", "CamRig.lua", SPS) -- the camera rig (HFB_Photo = shot): pure maths
local shots = mk("ModuleScript", "HFB_Shots", "Shots.lua", SPS) -- its shot list, as data
local cl = mk("LocalScript", "HFB_PhotoModeClient", "Client.lua", SPS)
local sv = mk("Script", "HFB_PhotoModeServer", "Server.lua", SSS)

for _, s in ipairs({ sv, cl, mod, rig, shots }) do local f, e = loadstring(s.Source) check(s.Name .. " compiles", f ~= nil, e) end
-- the hook rows exist (read only through TestHooks.get)
local TH = require(game.ReplicatedStorage.Shared.TestHooks)
check("TestHooks lists Photo (string), PhotoVariant, PhotoSeconds, PhotoBeat, PhotoTilt (number) and PhotoHud (boolean)", TH.HOOKS.Photo ~= nil and TH.HOOKS.Photo.type == "string" and TH.HOOKS.PhotoVariant ~= nil and TH.HOOKS.PhotoVariant.type == "number" and TH.HOOKS.PhotoSeconds ~= nil and TH.HOOKS.PhotoSeconds.type == "number" and TH.HOOKS.PhotoBeat ~= nil and TH.HOOKS.PhotoBeat.type == "number" and TH.HOOKS.PhotoTilt ~= nil and TH.HOOKS.PhotoTilt.type == "number" and TH.HOOKS.PhotoHud ~= nil and TH.HOOKS.PhotoHud.type == "boolean", "run the DevSync sync first if this fails")
do
	local want = { PhotoShot = "string", PhotoBossId = "string", PhotoTimeScale = "number", PhotoFrame = "number", PhotoFps = "number", PhotoRot90 = "boolean" }
	local ok, bad = true, {}
	for n, ty in pairs(want) do if not (TH.HOOKS[n] and TH.HOOKS[n].type == ty) then ok = false table.insert(bad, n) end end
	check("TestHooks lists the camera-rig hooks (PhotoShot, PhotoBossId, PhotoTimeScale, PhotoFrame, PhotoFps, PhotoRot90)", ok, table.concat(bad, ","))
end

-- a live server (no place marker, not Studio) runs the installed scripts: both purge and never read the marker
local function liveRun(src, destroyedWant)
	local fn, cerr = loadstring(src)
	if not fn then return false, {}, "compile: " .. tostring(cerr) end
	local destroyed = {}
	local function obj(n) return { Name = n, Destroy = function() table.insert(destroyed, n) end } end
	local sps = { FindFirstChild = function(_, n) return obj(n) end }
	local ws = { GetAttribute = function() return nil end, FindFirstChild = function() return nil end, WaitForChild = function() return nil end }
	-- GetService("StarterPlayer") must answer too: the server script purges through game:GetService("StarterPlayer").StarterPlayerScripts (the old fake returned {} there, so the purge
	-- errored on a nil index inside the FAKE and the row failed; the installed script was fine)
	local fakeGame = { GetService = function(_, n) return if n == "RunService" then { IsStudio = function() return false end } elseif n == "StarterPlayer" then { StarterPlayerScripts = sps } else {} end, StarterPlayer = { StarterPlayerScripts = sps } }
	local fakeScript = obj("script") fakeScript.Parent = sps
	setfenv(fn, setmetatable({ workspace = ws, game = fakeGame, script = fakeScript }, { __index = getfenv(1) }))
	local ok, err = pcall(fn)
	return ok, destroyed, err
end
local ok1, gone1, e1 = liveRun(sv.Source)
local want = { HFB_PhotoMode = true, HFB_PhotoModeClient = true, script = true }
local n1 = 0 for _, g in ipairs(gone1) do if want[g] then n1 += 1 end end
check("the installed server script on a live server (no marker, not Studio) purges the module, the client script and itself, no error", ok1 and n1 == 3, ("ok=%s destroyed=%s err=%s"):format(tostring(ok1), table.concat(gone1, ","), tostring(e1)))
local ok2, gone2, e2 = liveRun(cl.Source)
local n2 = 0 for _, g in ipairs(gone2) do if g == "HFB_PhotoMode" or g == "script" then n2 += 1 end end
check("the installed client script on a live client deletes the module and itself, no error", ok2 and n2 == 2, ("ok=%s destroyed=%s err=%s"):format(tostring(ok2), table.concat(gone2, ","), tostring(e2)))
for _, s in ipairs({ sv, cl, mod, rig, shots }) do
	check(s.Name .. " never reads the place marker", not s.Source:find("HussForBosses", 1, true))
end
print(("BuildPhotoMode: %s, %d failed. Set Workspace.HFB_SaveOff = true and HFB_Photo = base|punch|fight|icon|carry|flythrough|bosses|bagpower|shot (+ HFB_PhotoShot), then Play."):format(fails == 0 and "installed" or "INSTALLED WITH FAILS", fails))
