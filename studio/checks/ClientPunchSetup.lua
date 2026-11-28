if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M3-04 / M3 gate (2026-11-28): the SERVER side of the ClientPunch probe (studio/checks/ClientPunch.client.lua), in a file so
-- the gate can run it. PLAY MODE, one call per probe phase (the probe runs one phase per play session):
--   edit mode first: the probe installed as StarterPlayerScripts.HFB_ClientPunchProbe and this module in TmpChecks
--   (Gate "install" does both), then
--   require(game.ServerStorage.TmpChecks.ClientPunchSetup)({ phase = "bag1" })   -- bag1..bag4, hooks1..hooks3, fight, auto
-- Per phase it wipes the profile, forces every pass off (auto: Auto Punch and Perfect Auto Punch on), sets Power, stands the
-- player on the own bag pad (bag, hooks, auto) or inside Chomp Frog's ring next to the boss (fight, Power 5: a low-Power
-- band, so the fight lasts the probe's perfect, tap and Miss), then sets HFB_M304Phase, which starts the probe. The probe's
-- PASS / FAIL lines (Profile.TestReport m304_<n>) become this check's rows; no DONE line in 45 s is a FAIL.
-- Clears HFB_M304Phase and every hook it set at the end; the gate's cleanup removes the probe.
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local L = {}
require(game.ServerStorage.TmpChecks.CheckLib)(L)
local Session, Carry = L.Session, L.Carry

local PHASES = { bag1 = true, bag2 = true, bag3 = true, bag4 = true, hooks1 = true, hooks2 = true, hooks3 = true, fight = true, auto = true }
local phase = tostring(ARGS.phase or "bag1")
local ctx = L.begin("ClientPunch", { phase = phase })
local p = ctx.p
L.rootY(ctx)

local ok, err = xpcall(function()
	if not PHASES[phase] then
		L.check(ctx, "a known probe phase (bag1..bag4, hooks1..hooks3, fight, auto)", false, phase)
		return
	end
	if not game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("HFB_ClientPunchProbe") then
		L.check(ctx, "the probe is installed (StarterPlayerScripts.HFB_ClientPunchProbe, Gate 'install', edit mode)", false)
		return
	end
	L.hook(ctx, "Wipe", true)
	task.wait(0.3)
	if Carry.get(p) then Carry.lose(p, "check") end
	if phase == "auto" then
		L.passesOff(ctx, { pass_auto_punch = "on", pass_perfect_auto_punch = "on" })
	else
		L.passesOff(ctx)
	end
	ctx.expect = "check"
	Session.set(p, "power", if phase == "fight" then 5 else 25)
	ctx.expect = nil
	if phase == "fight" then
		L.tp(ctx, L.nearBoss(ctx, "z1_anchor"))
	else
		L.tp(ctx, L.onPart(ctx, workspace.Plots.Plot1.BagPad))
	end
	task.wait(0.5)
	local r0 = #ctx.reports
	L.hook(ctx, "M304Phase", phase)
	-- the probe's rows, as it sends them; the fight boss patrols: keep the player in the ring until the fight starts
	local seen, done = r0, nil
	local t0 = os.clock()
	while os.clock() - t0 < 45 and not done do
		for i = seen + 1, #ctx.reports do
			local r = ctx.reports[i]
			seen = i
			local line = type(r.data) == "table" and r.data.line
			if type(r.name) == "string" and r.name:sub(1, 5) == "m304_" and type(line) == "string" then
				local kind, rest = line:match("^(%u+) (.*)$")
				if kind == "PASS" or kind == "FAIL" then
					local label, detail = rest:match("^(.-) | (.*)$")
					L.check(ctx, "probe: " .. (label or rest), kind == "PASS", detail)
				elseif kind == "DONE" then
					done = line
				else
					L.note(ctx, "probe: " .. line)
				end
			end
		end
		if phase == "fight" and not L.Fight.get(p) and os.clock() - t0 < 6 and not done then
			L.tp(ctx, L.nearBoss(ctx, "z1_anchor"))
		end
		task.wait(0.1)
	end
	L.check(ctx, "the probe finished its phase (DONE line) within 45 s", done ~= nil, done)
	if L.Fight.get(p) then L.Fight.finish(p, L.Fight.get(p), "run") end
	if Carry.get(p) then Carry.lose(p, "check") end
end, debug.traceback)
if not ok then L.check(ctx, "the check ran without a script error", false, tostring(err):sub(1, 500)) end
workspace:SetAttribute("HFB_M304Phase", nil)
for _, n in ipairs({ "AutoRelease", "AutoMix", "SendLag" }) do workspace:SetAttribute("HFB_" .. n, nil) end
L.finish(ctx)
