if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5-EV-1 (scripter-an1, 2026-11-29; written without Studio, UNVERIFIED until the G3 run): the event arrow. A CLIENT probe for play mode,
-- installed in EDIT mode as the LocalScript StarterPlayer.StarterPlayerScripts.HFB_EGProbe (guard line stripped, like EventBannerProbe) and
-- removed after the run: it must never ship. Studio only. Workspace attribute EGProbe = "run" (a plain Studio switch, cleared by the
-- probe) runs the scripted scenario below ONCE and reports Profile.TestReport "egp" { rows = { { id, ok, detail } ... } } (< 1 KB):
--   e1 a Titan in Events.State aims the arrow: owner "event", name "event_titan"        e2 the tutorial guard clears it, lifting it aims again
--   e3 a fight clears it, the fight ending aims again                                     e4 the event ending clears it (why noEvent)
--   e5 the player within ARRIVE_STUDS of the aim point rests it (why found); reaim() leads again (the banner tap's handler)
--   e6 a Rare Rush aims at its zone's gate (name event_rush)                              e7 a rank-100 tutorial aim beats the event's
--   e8 the small banner's button is being watched while the banner shows (the tap itself is UNVERIFIED: click it in Studio)
-- It uses the module's seams (EventGuide._now / _fightActive / _tutorialActive) and Config.Funnel.EVENT_ARROW.ARRIVE_STUDS, all restored.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then return end
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local Net = require(RS:WaitForChild("Shared"):WaitForChild("Net"))
local Config = require(RS.Shared:WaitForChild("Config"))
local Controllers = script.Parent:WaitForChild("Controllers")
local Ui = script.Parent:WaitForChild("Ui")
local EventGuide = require(Controllers:WaitForChild("EventGuide"))
local Arrow = require(Controllers:WaitForChild("Arrow"))
local EventBanner = require(Ui:WaitForChild("EventBanner"))

local rows = {}
local function row(id, ok, detail) table.insert(rows, { id, ok == true, detail ~= nil and tostring(detail):sub(1, 60) or nil }) end

local function run()
	local E = Config.Funnel.EVENT_ARROW
	local arriveOrig = E.ARRIVE_STUDS
	local t = 1000
	local fight, tut = false, false
	EventGuide._now = function() return t end
	EventGuide._fightActive = function() return fight end
	EventGuide._tutorialActive = function() return tut end
	local function aimed() local o, n = Arrow.aimed() return o, n end
	local function titan(ends) return { titan = { zone = 6, creatureId = "z6_t6", roamerId = "z6_titan", endsAt = ends or (t + 100) } } end
	E.ARRIVE_STUDS = 1 -- far zone 6: never "found" unless a row says so
	EventGuide.onState({})
	Arrow.clear(E.OWNER)
	EventGuide.onState(titan())
	local o, n = aimed()
	row("e1", o == "event" and n == "event_titan" and EventGuide.snapshot().aiming, tostring(o) .. "/" .. tostring(n))
	tut = true; EventGuide.step()
	local o2 = aimed()
	tut = false; EventGuide.step()
	local o3 = aimed()
	row("e2", o2 ~= "event" and o3 == "event", tostring(o2) .. " then " .. tostring(o3))
	fight = true; EventGuide.step()
	local o4 = aimed()
	fight = false; EventGuide.step()
	row("e3", o4 ~= "event" and aimed() == "event" and EventGuide.snapshot().why ~= "fight", tostring(o4))
	-- e7: the tutorial's own aim (rank 100) wins over ours while both exist
	Arrow.aim({ owner = "tutorial", name = "bag", pos = Vector3.new(0, 0, 0) })
	local o7 = aimed()
	Arrow.clear("tutorial")
	row("e7", o7 == "tutorial" and aimed() == "event", tostring(o7))
	t += 200; EventGuide.step()
	row("e4", aimed() ~= "event" and EventGuide.snapshot().why == "noEvent", EventGuide.snapshot().why)
	-- e5: found / re-aim (the zone-6 aim point is far; ARRIVE_STUDS huge = "near")
	t = 1000
	EventGuide.onState({ rush = { zone = 2, endsAt = t + 100 } })
	local oR, nR = aimed()
	row("e6", oR == "event" and nR == "event_rush", tostring(nR))
	E.ARRIVE_STUDS = 1e6; EventGuide.step()
	local foundWhy, foundAimed = EventGuide.snapshot().why, aimed()
	E.ARRIVE_STUDS = 1; EventGuide.reaim()
	row("e5", foundWhy == "found" and foundAimed ~= "event" and aimed() == "event", foundWhy)
	-- e8: the banner button is watched (the banner is shown with a fake state; the tap is a manual check)
	-- W5-FIX-A (G3's e8 FAIL "ebp pad=nobanner"): the banner reads endsAt against the REAL server clock (EventBanner's own now()),
	-- and the guide's seam time t (1000) put the rush 100 s into the past, so no small banner was ever drawn. Real time here; then
	-- one guide step (watchBanner runs from it) once the banner has had a frame to build.
	EventBanner.onState({ rush = { zone = 2, endsAt = workspace:GetServerTimeNow() + 100 } })
	local snapB = nil
	for _ = 1, 30 do
		task.wait(0.1)
		EventGuide.step()
		local okS, sn = pcall(EventBanner.snapshot)
		snapB = okS and sn or nil
		if EventGuide.snapshot().bannerWatched == true then break end
	end
	local bn = snapB and snapB.banner
	row("e8", EventGuide.snapshot().bannerWatched == true, bn and ("banner " .. tostring(bn.kind) .. " visible=" .. tostring(bn.visible)) or ("nobanner built=" .. tostring(snapB and snapB.built)))
	-- restore
	EventBanner.onState({})
	EventGuide.onState({})
	Arrow.clear(E.OWNER)
	E.ARRIVE_STUDS = arriveOrig
	EventGuide._now, EventGuide._fightActive, EventGuide._tutorialActive = nil, nil, nil
end

local function report()
	local ok, json = pcall(HttpService.JSONEncode, HttpService, { rows = rows })
	if ok then Net.get("Profile", "TestReport"):FireServer({ name = "egp", json = json:sub(1, 1000) }) end
end

workspace:GetAttributeChangedSignal("EGProbe"):Connect(function()
	if workspace:GetAttribute("EGProbe") == "run" then
		workspace:SetAttribute("EGProbe", nil)
		table.clear(rows)
		local ok, err = pcall(run)
		if not ok then row("error", false, err) end
		report()
	end
end)
