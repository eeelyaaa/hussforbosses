if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- AdminGiftLive (scripter-presave3, 2026-12-02): ADMIN-GIFT's Live safety, in PLAY mode, on the stand-in profile.
-- Installed as ServerStorage.HFB_GiftLive (wrapped `return function() <this> end`) and run by GateAuto's probe mode
-- ({ probe = true, run = "HFB_GiftLive" }, which does the StandIn swap first). Set in EDIT mode before Play: HFB_AdminAs = "other",
-- StarterPlayerScripts.HFB_AdminGiftProbe (checks/AdminGiftLiveProbe.client.lua), HFB_SaveOff, HFB_AgentGuard last.
--   L1-L6  a non-creator CLIENT: no GIFT button, no panel, T / R1 / open do nothing, no GiftAccess / GiftState / Gifted ever received,
--          every Profile.Gift action refused on the server, nothing written (profile flags, pending store)
--   E1-E4  Live semantics: with the Studio gate off (seam) or Config.Env = "Live", the AdminAs hook is ignored (a non-creator with
--          AdminAs = creator is refused); control: in Studio the hook does answer
--   J1-J5  a failing pending store at join (errors, throws, hangs) never delays or breaks a normal player's load
-- Returns the PASS / FAIL lines (GateAuto counts them). Restores every seam, store and setting it changed.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")
local Config = require(ReplicatedStorage.Shared.Config)
local TestHooks = require(ReplicatedStorage.Shared.TestHooks)
local Session = require(SSS.Data.Session)
local AG = require(SSS.Systems.AdminGift)
local T = Session._test
local out = {}
local np, nf = 0, 0
local function C(label, ok, detail)
	if ok then np += 1 else nf += 1 end
	table.insert(out, ("%s AdminGiftLive %s%s"):format(ok and "PASS" or "FAIL", label, detail ~= nil and (" | " .. tostring(detail)) or ""))
end
local function waitFor(fn, s)
	local t0 = os.clock()
	while os.clock() - t0 < s do
		local v = fn()
		if v then return v end
		task.wait(0.1)
	end
	return nil
end
local p = Players:GetPlayers()[1]
local giftFlags = function()
	local n = 0
	local prof = Session.get(p)
	for k in pairs((prof and prof.flags) or {}) do
		if string.sub(k, 1, #Config.Admin.GIFT_FLAG) == Config.Admin.GIFT_FLAG then n += 1 end
	end
	return n
end
local function refusedBy()
	return AG.stats.refusedBy[p.UserId] or 0
end

local memCalls = { get = 0, update = 0 }
local mem = {
	name = "mem",
	get = function() memCalls.get += 1 return true, nil end,
	update = function() memCalls.update += 1 return true, nil end,
}
local realStore = AG.store()
AG.setStore(mem)
local okAll, errAll = pcall(function()
	waitFor(function() return Session.state(p) == "live" end, 15)
	C("L0 stand-in profile live and saving, AdminAs = 'other'", Session.state(p) == "live" and Session.isSaving(p) and TestHooks.get("AdminAs") == "other", ("%s saving %s hook %s"):format(tostring(Session.state(p)), tostring(Session.isSaving(p)), tostring(TestHooks.get("AdminAs"))))
	C("L1 the server: not a creator, never told access", AG.isCreator(p) == false and ((AG.stats.sentTo[p.UserId] or {}).access or 0) == 0, HttpService:JSONEncode(AG.stats.sentTo[p.UserId] or {}))
	local flags0, ref0, state0, gifted0 = giftFlags(), refusedBy(), AG.stats.sent.state, AG.stats.sent.gifted
	local gives0, removes0 = AG.stats.gives, AG.stats.removes
	TestHooks.reports.adminGiftLive = nil
	workspace:SetAttribute("HFB_GiftProbeGo", true)
	local rep = waitFor(function() return TestHooks.reports.adminGiftLive end, 25)
	workspace:SetAttribute("HFB_GiftProbeGo", nil)
	local r = rep and HttpService:JSONDecode(rep.json) or {}
	C("L2 client report arrived", rep ~= nil)
	C("L3 client: no GIFT button, no panel, no instance named *gift* in PlayerGui (before, after pressing, at the end)",
		r.mod == true and r.button == false and r.buttonAfter == false and #(r.uiBefore or { 1 }) == 0 and #(r.uiAfterPress or { 1 }) == 0 and #(r.uiEnd or { 1 }) == 0,
		HttpService:JSONEncode({ r.button, r.buttonAfter, r.uiBefore, r.uiAfterPress, r.uiEnd }))
	C("L4 client: the keybind path (toggle) and open() open nothing; no access at any point", r.access == false and r.accessEnd == false and r.openBefore == false and r.openAfter == false)
	local g = r.got or {}
	C("L5 client: received 0 GiftAccess, 0 GiftState, 0 Gifted since its join (no gift data)", g.GiftAccess == 0 and g.GiftState == 0 and g.Gifted == 0, HttpService:JSONEncode(g))
	C("L6 server: every one of the client's Profile.Gift calls refused as a non-creator (the non-table one may stop at Net first), nothing given, removed or sent",
		(r.fired or 0) == 8 and refusedBy() - ref0 >= 7 and AG.stats.gives == gives0 and AG.stats.removes == removes0 and AG.stats.sent.state == state0 and AG.stats.sent.gifted == gifted0,
		("fired %s refused %d"):format(tostring(r.fired), refusedBy() - ref0))
	C("L7 nothing written: no GiftPet_ flag, no pending store write", giftFlags() == flags0 and giftFlags() == 0 and memCalls.update == 0, ("flags %d writes %d"):format(giftFlags(), memCalls.update))

	-- Live semantics: the hook ignored
	local creators = Config.Admin.CREATORS
	local seamStudio = AG.seam.isStudio
	Config.Admin.CREATORS = {}
	AG.seam.isStudio = function() return false end
	workspace:SetAttribute("HFB_AdminAs", "creator")
	task.wait(0.3)
	local ref1, st1 = refusedBy(), AG.stats.sent.state
	local c1 = AG.isCreator(p)
	pcall(AG.handle, p, { action = "list" })
	pcall(AG.handle, p, { action = "give", userId = p.UserId, petId = "pet_cash" })
	C("E1 Studio gate off (a live server): AdminAs = 'creator' ignored, a non-creator is refused, nothing sent or given",
		c1 == false and AG.hookAs() == nil and refusedBy() - ref1 == 2 and AG.stats.sent.state == st1 and giftFlags() == 0, ("isCreator %s refused %d"):format(tostring(c1), refusedBy() - ref1))
	AG.seam.isStudio = seamStudio
	local env = Config.Env
	local cStudio = AG.isCreator(p)
	Config.Env = "Live" -- no yield until restored
	local cLive, hLive = AG.isCreator(p), AG.hookAs()
	Config.Env = env
	C("E2 Config.Env = 'Live': AdminAs = 'creator' ignored (isCreator false, hook nil)", cLive == false and hLive == nil, ("%s %s"):format(tostring(cLive), tostring(hLive)))
	C("E3 control: in Studio the same hook does answer (the gate is what turned it off)", cStudio == true)
	workspace:SetAttribute("HFB_AdminAs", "other")
	task.wait(0.3)
	Config.Admin.CREATORS = creators
	C("E4 restored: creators list, Studio seam, Env", Config.Admin.CREATORS == creators and AG.seam.isStudio == seamStudio and Config.Env == env and AG.isCreator(p) == false)

	-- a failing pending store at join
	local PS = AG.pendingStats
	local function rejoin(store, label)
		AG.setStore(store)
		local before = { readFails = PS.readFails, reads = PS.reads }
		T.leave(p, "giftlive")
		local t0 = os.clock()
		T.join(p)
		local live = waitFor(function() return Session.state(p) == "live" end, 15)
		local loadS = os.clock() - t0
		return live ~= nil, loadS, before
	end
	-- control: the memory store
	local okC, loadC = rejoin(mem, "control")
	C("J0 control rejoin (memory store): live", okC, ("%.2f s"):format(loadC))
	-- a store answering false (the real store's pcall on a DataStore outage)
	local errStore = { name = "err", get = function() return false, "simulated DataStore outage" end, update = function() return false, "simulated" end }
	local okE, loadE, bE = rejoin(errStore, "err")
	C("J1 store answers an error: the load is not delayed (live, saving)", okE and Session.isSaving(p) and loadE < loadC + 2, ("%.2f s vs %.2f s"):format(loadE, loadC))
	waitFor(function() return PS.readFails > bE.readFails end, Config.Admin.PENDING_DELAY_S + 4)
	C("J2 ... the pending read ran after the delay, failed and was counted; the session is untouched", PS.readFails == bE.readFails + 1 and Session.state(p) == "live" and Session.isSaving(p), ("readFails %d -> %d"):format(bE.readFails, PS.readFails))
	-- a store that throws
	local throwStore = { name = "throw", get = function() error("simulated throw") end, update = function() error("simulated throw") end }
	local okT, loadT, bT = rejoin(throwStore, "throw")
	waitFor(function() return PS.readFails > bT.readFails end, Config.Admin.PENDING_DELAY_S + 4)
	local okAgain = pcall(AG.applyPending, p)
	C("J3 store throws: load not delayed, the read counted as failed, and a later apply is not blocked (applying cleared)",
		okT and loadT < loadC + 2 and PS.readFails >= bT.readFails + 2 and okAgain and Session.state(p) == "live", ("%.2f s readFails %d -> %d again %s"):format(loadT, bT.readFails, PS.readFails, tostring(okAgain)))
	-- a store that hangs (a throttled DataStore queue)
	local hangStore = { name = "hang", get = function() task.wait(30) return true, nil end, update = function() return true, nil end }
	local okH, loadH, bH = rejoin(hangStore, "hang")
	task.wait(Config.Admin.PENDING_DELAY_S + 1)
	local okMut = Session.mutate(p, function(q) q.flags.HFB_GiftLiveProbe = true end)
	Session.mutate(p, function(q) q.flags.HFB_GiftLiveProbe = nil end)
	C("J4 store hangs: load not delayed; while the read is still out the profile is live and changes apply",
		okH and loadH < loadC + 2 and PS.reads > bH.reads and okMut ~= false and Session.state(p) == "live", ("%.2f s reads %d -> %d mutate %s"):format(loadH, bH.reads, PS.reads, tostring(okMut)))
	C("J5 no GiftPet_ flag written by any of it", giftFlags() == 0)
end)
if not okAll then C("run without error", false, tostring(errAll):sub(1, 300)) end
AG.setStore(realStore)
workspace:SetAttribute("HFB_GiftProbeGo", nil)
table.insert(out, ("AdminGiftLive summary: %d PASS, %d FAIL"):format(np, nf))
for _, l in ipairs(out) do print(l) end
return table.concat(out, "\n")
