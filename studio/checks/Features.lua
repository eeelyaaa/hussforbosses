if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- Features (PTR-0 = W0-FLAGS, requirements/m7-plan.md; scripter-playtime 2026-12-01): the feature-flag module. EDIT MODE, after a sync,
-- holding the studio lock:   require(game.ServerStorage.DevSync:Clone()).run("checks/Features.lua")
-- Touches no profile. Sets only HFB_Flag_* attributes and clears them; creates ReplicatedStorage.FeatureFlags only if it was not there
-- and destroys it again (nothing is left in the place). The repo half (each Live-on flag's GATES file holds "GATE: PASS") is
-- tools/check_features.py: a Studio script cannot read team/ files.
--   F1 the table: every flag { Studio = boolean, Live = boolean }, names A-Z0-9_, the audit finds nothing
--   F2 the names: PLAYTIME_REWARDS and the 22 M7 names of the m7-plan W0-FLAGS list; every one Studio = true
--   F3 Live-on flags: each has a GATES entry (the release rule); PLAYTIME_REWARDS's GATES entry is verification/playtime-rewards.md;
--      INFO line lists the flags on for Live now
--   F4 a deliberately wrong table (ZONE7 Live = true with no gate; was GIANT until M7R2-G) makes the audit FAIL; with a gate entry it passes
--   F5 Features.on in Studio = the Studio value; HFB_Flag_<NAME> "off" / "on" forces it; any other value = unset; unknown name errors
--   F6 TestHooks: the Flag_ family is accepted by pattern, a bad name errors, clearAll clears every HFB_Flag_*
--   F7 publish: ReplicatedStorage.FeatureFlags carries the server value per flag; a hook change re-publishes it; Features.client
--      reads the copy (false when the folder is missing)
-- Summary line: "Features summary: <n> PASS, <m> FAIL".
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local pass, fail = 0, 0
local function check(label, ok, detail)
	if ok then pass += 1 else fail += 1 end
	print(("%s Features %s%s"):format(ok and "PASS" or "FAIL", label, (detail ~= nil and not ok) and (" | " .. tostring(detail)) or ""))
end
local function j(v)
	local ok, s = pcall(HttpService.JSONEncode, HttpService, v)
	return ok and s or tostring(v)
end

local Config = require(RS.Shared.Config) :: any
local TestHooks = require(RS.Shared.TestHooks) :: any
local F = Config.Features

local M7 = { "GIANT", "BOSS_HOURS", "CALENDAR", "ZONE_GOALS", "UNDERDOG", "HUSS_METER", "PET_PROMPTS", "DAY7_ROTATION", "ZONE7", "RED_PANDA",
	"BOSS_BOOK", "STARS", "PERKS", "BAG_UPGRADES", "FUSION", "BIG_BASE", "QUESTS", "GLOVES", "LIKES", "BOSS_RUSH", "BOXING_RING", "SEASON" }
local hadFolder = RS:FindFirstChild("FeatureFlags") ~= nil

local ok, err = pcall(function()
	check("F0 Config.Features loads with on / configured / forced / publish / client / audit", type(F) == "table" and type(F.on) == "function" and type(F.publish) == "function"
		and type(F.client) == "function" and type(F.audit) == "function" and type(F.FLAGS) == "table" and type(F.GATES) == "table")
	local problems = F.audit(F.FLAGS, F.GATES)
	check("F1 every flag is { Studio = boolean, Live = boolean } with a good name; no Live-on flag without a gate; GATES names known flags", #problems == 0, table.concat(problems, "; "))
	local miss, notStudio = {}, {}
	for _, n in ipairs(M7) do
		if F.FLAGS[n] == nil then table.insert(miss, n) end
	end
	if F.FLAGS.PLAYTIME_REWARDS == nil then table.insert(miss, "PLAYTIME_REWARDS") end
	for n, f in pairs(F.FLAGS) do
		if f.Studio ~= true then table.insert(notStudio, n) end
	end
	local nFlags = #F.names()
	check(("F2 PLAYTIME_REWARDS and the 22 M7 names are flags (%d in all), every one on in Studio"):format(nFlags), #miss == 0 and #notStudio == 0 and nFlags >= 23, "missing " .. table.concat(miss, ",") .. " notStudio " .. table.concat(notStudio, ","))
	local liveOn = {}
	for _, n in ipairs(F.names()) do
		if F.configured(n, "Live") then table.insert(liveOn, n) end
	end
	print("INFO Features on for Live now: " .. (if #liveOn > 0 then table.concat(liveOn, ", ") else "none"))
	local gatesOk = true
	for _, n in ipairs(liveOn) do
		if type(F.GATES[n]) ~= "string" then gatesOk = false end
	end
	check("F3 each Live-on flag has a GATES entry; PLAYTIME_REWARDS's names team/verification/playtime-rewards.md", gatesOk and F.GATES.PLAYTIME_REWARDS == "team/verification/playtime-rewards.md", j(liveOn))
	-- F4: a deliberately wrong table
	local wrong = table.clone(F.FLAGS)
	wrong.BASE_RARITY = { Studio = true, Live = true } -- M75-CT: ZONE7 got its GATES row (m75-gate.md); BASE_RARITY (off for Live, no gate) is the wrong one
	local p1 = F.audit(wrong, F.GATES)
	local gates2 = table.clone(F.GATES)
	gates2.BASE_RARITY = "team/verification/m7-part-one-gate.md"
	local p2 = F.audit(wrong, gates2)
	local p3 = F.audit({ X = { Studio = true } }, {})
	print("INFO Features deliberately wrong table (BASE_RARITY Live = true, no gate): " .. table.concat(p1, "; "))
	check("F4 a deliberately wrong table fails the audit (BASE_RARITY Live-on with no gate; a flag missing Live); with its gate entry it passes", #p1 == 1 and string.find(p1[1], "BASE_RARITY", 1, true) ~= nil and #p2 == 0 and #p3 >= 1, j({ p1, p2, p3 }))
	-- F5: the hook
	local attr = "HFB_Flag_PLAYTIME_REWARDS"
	workspace:SetAttribute(attr, nil)
	local studioVal = F.on("PLAYTIME_REWARDS")
	workspace:SetAttribute(attr, "off")
	local forcedOff = F.on("PLAYTIME_REWARDS")
	workspace:SetAttribute(attr, "on")
	local forcedOn = F.on("PLAYTIME_REWARDS")
	workspace:SetAttribute(attr, "maybe")
	local junk = F.on("PLAYTIME_REWARDS")
	workspace:SetAttribute(attr, nil)
	local okUnknown = pcall(F.on, "NOT_A_FLAG")
	check("F5 Features.on: Studio value true; HFB_Flag 'off' -> false, 'on' -> true, 'maybe' -> unset (true); an unknown name errors",
		Config.Env == "Studio" and studioVal == true and forcedOff == false and forcedOn == true and junk == true and not okUnknown, j({ studioVal, forcedOff, forcedOn, junk }))
	check("F5b configured('PLAYTIME_REWARDS', 'Studio') = true and the Live value is a boolean (the release value; INFO above)", F.configured("PLAYTIME_REWARDS", "Studio") == true and type(F.configured("PLAYTIME_REWARDS", "Live")) == "boolean")
	-- F6: TestHooks family
	local okGet = pcall(TestHooks.get, "Flag_PLAYTIME_REWARDS")
	local okBad = pcall(TestHooks.get, "Flag_lower")
	local okBad2 = pcall(TestHooks.get, "NotAHook")
	workspace:SetAttribute("HFB_Flag_GIANT", "on")
	workspace:SetAttribute("HFB_Flag_SEASON", "off")
	TestHooks.clearAll()
	check("F6 TestHooks: Flag_<NAME> accepted by pattern, 'Flag_lower' and an unlisted hook error, clearAll clears every HFB_Flag_*",
		okGet and not okBad and not okBad2 and workspace:GetAttribute("HFB_Flag_GIANT") == nil and workspace:GetAttribute("HFB_Flag_SEASON") == nil)
	check("F6b TestHooks.HOOKS lists PlaytimeSeconds (state, number)", TestHooks.HOOKS.PlaytimeSeconds ~= nil and TestHooks.HOOKS.PlaytimeSeconds.kind == "state")
	-- F7: publish and the clients' copy
	if not hadFolder then
		check("F7a Features.client is false while ReplicatedStorage.FeatureFlags does not exist", F.client("PLAYTIME_REWARDS") == false)
	end
	F.publish()
	local folder = RS:FindFirstChild("FeatureFlags")
	local allBool = folder ~= nil
	if folder then
		for _, n in ipairs(F.names()) do
			if folder:GetAttribute(n) ~= F.on(n) then allBool = false end
		end
	end
	check("F7 publish: ReplicatedStorage.FeatureFlags holds the server value of every flag; Features.client reads it (PLAYTIME_REWARDS true in Studio)", allBool and F.client("PLAYTIME_REWARDS") == true)
	workspace:SetAttribute("HFB_Flag_PLAYTIME_REWARDS", "off")
	task.wait(0.1)
	local copyOff = F.client("PLAYTIME_REWARDS")
	workspace:SetAttribute("HFB_Flag_PLAYTIME_REWARDS", nil)
	task.wait(0.1)
	local copyBack = F.client("PLAYTIME_REWARDS")
	check("F7b the hook re-publishes the copy live: 'off' -> the copy reads false; cleared -> true", copyOff == false and copyBack == true, j({ copyOff, copyBack }))
	local okClientOn = pcall(function() return F.client("NOT_A_FLAG") end)
	check("F7c Features.client on an unknown name errors (no silent typo)", not okClientOn)
end)
if not ok then check("the check ran to the end", false, tostring(err)) end

-- cleanup: hooks and the folder this run created
TestHooks.clearAll()
if not hadFolder then
	local f = RS:FindFirstChild("FeatureFlags")
	if f then f:Destroy() end
end
local leftHooks = {}
for a in pairs(workspace:GetAttributes()) do
	if string.sub(a, 1, 9) == "HFB_Flag_" then table.insert(leftHooks, a) end
end
check("C1 cleanup: no HFB_Flag_* left, FeatureFlags folder as it was", #leftHooks == 0 and (hadFolder or RS:FindFirstChild("FeatureFlags") == nil), table.concat(leftHooks, ","))
print(("Features summary: %d PASS, %d FAIL"):format(pass, fail))
