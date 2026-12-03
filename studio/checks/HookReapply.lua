if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- HookReapply (scripter-m7r2, 2026-12-02): the Studio-only harness fix F. EDIT MODE, reads sources only, changes nothing.
--   require(game.ServerStorage.DevSync:Clone()).run("checks/HookReapply.lua")
-- Data/Session hookNumber keeps the last SetPower / SetCash value in Session._lastStateHook; Systems/Tutorial resetInMemory (TutorialReset)
-- applies it again to the fresh in-memory profile. Proves the write and the re-apply can only happen in Studio:
--   H1 the _lastStateHook write sits inside hookNumber, whose only caller path is TestHooks.onSet (nil outside Studio)
--   H2 TestHooks.onSet and TestHooks.get return nil when RunService:IsStudio() is false (source)
--   H3 resetInMemory is called only from the TutorialReset onSet handler, which is registered inside `if RunService:IsStudio()`
--   H4 resetInMemory re-applies power and cash from _lastStateHook (the fix itself)
--   H5 nothing else in src/ reads or writes _lastStateHook
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local pass, fail = 0, 0
local function check(label, ok, detail)
	if ok then pass += 1; print("HookReapply: PASS " .. label) else fail += 1; print("HookReapply: FAIL " .. label .. (detail and (" | " .. tostring(detail)) or "")) end
end
local session = SSS.Data.Session.Source
local tut = SSS.Systems.Tutorial.Source
local hooks = RS.Shared.TestHooks.Source

local hn = string.match(session, "local function hookNumber%(.-\nend\n")
check("H1 _lastStateHook is written inside hookNumber, inside its TestHooks.onSet handler", hn ~= nil and string.find(hn, "TestHooks.onSet", 1, true) ~= nil
	and string.find(hn, "_lastStateHook[key] = value", 1, true) ~= nil and string.find(hn, "TestHooks.onSet", 1, true) < string.find(hn, "_lastStateHook", 1, true))
local onSet = string.match(hooks, "function TestHooks%.onSet%(.-\n\tlocal busy")
local get = string.match(hooks, "function TestHooks%.get%(.-\nend\n")
check("H2 TestHooks.onSet and TestHooks.get return nil outside Studio", onSet ~= nil and string.find(onSet, "if not RunService:IsStudio() then\n\t\treturn nil", 1, true) ~= nil
	and get ~= nil and string.find(get, "if not RunService:IsStudio() then\n\t\treturn nil", 1, true) ~= nil)
local calls = 0
for _ in string.gmatch(tut, "resetInMemory%(") do calls += 1 end
local studioAt = string.find(tut, "if RunService:IsStudio() then\n\t\tlocal function first", 1, true)
local resetAt = string.find(tut, 'TestHooks.onSet("TutorialReset"', 1, true)
local callAt = string.find(tut, "resetInMemory(pl)", 1, true)
check("H3 resetInMemory: defined once, called once, from the TutorialReset handler inside the Studio block", calls == 2 and studioAt ~= nil and resetAt ~= nil and callAt ~= nil and studioAt < resetAt and resetAt < callAt, calls)
local rim = string.match(tut, "local function resetInMemory%(.-\nend\n")
check("H4 resetInMemory re-applies power and cash from Session._lastStateHook", rim ~= nil and string.find(rim, '{ "power", "cash" }', 1, true) ~= nil and string.find(rim, "_lastStateHook", 1, true) ~= nil and string.find(rim, "Session.set(player, key, v)", 1, true) ~= nil)
local others = {}
for _, d in ipairs({ game:GetService("ServerScriptService"), RS, game:GetService("StarterPlayer"), game:GetService("ReplicatedFirst") }) do
	for _, s in ipairs(d:GetDescendants()) do
		if s:IsA("LuaSourceContainer") and s ~= SSS.Data.Session and s ~= SSS.Systems.Tutorial and string.find(s.Source, "_lastStateHook", 1, true) then table.insert(others, s:GetFullName()) end
	end
end
check("H5 no other script reads or writes _lastStateHook", #others == 0, table.concat(others, ","))
print(("HookReapply summary: %d PASS, %d FAIL"):format(pass, fail))
