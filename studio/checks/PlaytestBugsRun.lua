if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5 playtest bugs (scripter-p126, 2026-11-28): the play-mode half. studio/checks/PlaytestBugs.lua installs this as the ModuleScript
-- ServerStorage.HFB_BugRun (first line stripped). In play mode (run_script_in_play_mode, start_play):
--   return require(game.ServerStorage.HFB_BugRun)()
-- P1 on the real joined player (the manager's account owns every pet pass): an empty Show means NONE follow, stays none through
-- the record round trip, toggling one off never re-adds another, and "never chose" still gets the default. The player's own
-- petsShown / petsChosen are put back exactly as they were before the run ends (the manager's profile is left as it was).
-- Then it collects the client probe's BUGPROBE lines (P2 tags, P6 auras) until BUGPROBE-DONE or 46 s.
return function()
	local Players = game:GetService("Players")
	local RS = game:GetService("ReplicatedStorage")
	local SSS = game:GetService("ServerScriptService")
	local lines, fails = {}, 0
	local function out(l)
		table.insert(lines, l)
	end
	local function check(label, ok, extra)
		if not ok then
			fails += 1
		end
		out((ok and "PASS " or "FAIL ") .. label .. (extra ~= nil and (" (" .. tostring(extra) .. ")") or ""))
	end
	local done = false
	local ev = RS:WaitForChild("BugProbe", 10)
	if ev then
		ev.OnServerEvent:Connect(function(_, line)
			line = tostring(line)
			out("CLIENT " .. line)
			if line:find("DONE", 1, true) then
				done = true
			end
			if line:sub(1, 4) == "FAIL" then
				fails += 1
			end
		end)
	end
	local t0 = os.clock()
	local p = Players:GetPlayers()[1]
	while not p and os.clock() - t0 < 15 do
		task.wait(0.2)
		p = Players:GetPlayers()[1]
	end
	local Session = require(SSS.Data.Session)
	local Pets = require(SSS.Systems.Pets)
	local Schema = require(SSS.Data.Schema)
	while p and Session.state(p) ~= "live" and os.clock() - t0 < 20 do
		task.wait(0.2)
	end
	task.wait(2.5) -- the pass answers land (about 1.9 s)
	local function list(t)
		return table.concat(t or {}, ",")
	end
	local function same(a, b)
		if #a ~= #b then
			return false
		end
		for i = 1, #a do
			if a[i] ~= b[i] then
				return false
			end
		end
		return true
	end
	local prof = p and Session.get(p)
	if not prof then
		check("P1 a live profile", false)
	else
		local origShown, origChosen = table.clone(prof.petsShown or {}), prof.petsChosen
		out(("INFO P1 before: petsShown={%s} petsChosen=%s owned={%s} shown={%s}"):format(list(origShown), tostring(origChosen), list(Pets.owned(p)), list(Pets.shown(p))))
		local owned = Pets.owned(p)
		if #owned >= 3 then
			local three = { owned[1], owned[2], owned[3] }
			local r = Pets.show(p, { shown = three })
			check("P1 show three: saved and shown", r == nil and same(Pets.shown(p), three), list(Pets.shown(p)))
			Pets.show(p, { shown = { owned[1], owned[3] } })
			check("P1 toggle the middle one off: exactly the other two, nothing re-added", same(Pets.shown(p), { owned[1], owned[3] }), list(Pets.shown(p)))
			Pets.show(p, { shown = { owned[3] } })
			check("P1 toggle another off: exactly one", same(Pets.shown(p), { owned[3] }), list(Pets.shown(p)))
			local r0 = Pets.show(p, { shown = {} })
			check("P1 toggle the last off: ZERO pets follow (the manager's bug: all three came back)", r0 == nil and #Pets.shown(p) == 0, list(Pets.shown(p)))
			local rec = Schema.toRecord(Session.get(p))
			local back = Schema.reconcile(Schema.copy(rec))
			local okV = Schema.validate(back)
			check("P1 the saved record keeps 'chose none' through write + load (petsChosen true, petsShown empty, valid)", back.petsChosen == true and #back.petsShown == 0 and okV == true, tostring(back.petsChosen) .. " " .. list(back.petsShown))
			local resolve = rawget(Pets, "resolve")
			if type(resolve) == "function" then
				check("P1 resolve: never chose -> the first three owned", same(resolve(owned, {}, false), three), list(resolve(owned, {}, false)))
				check("P1 resolve: chose none -> none", #resolve(owned, {}, true) == 0)
				check("P1 resolve: an old record with a list and no flag -> that list", same(resolve(owned, { owned[2] }, nil), { owned[2] }))
				check("P1 resolve: chose a pet whose pass reads not owned now -> none, never the default", #resolve({ owned[1] }, { "pet_unowned_x" }, true) == 0)
			else
				check("P1 Pets.resolve exists (the pure rule the check reads)", false)
			end
			Pets.show(p, { shown = { owned[2] } })
			check("P1 buying back in: one shown after none", same(Pets.shown(p), { owned[2] }), list(Pets.shown(p)))
		else
			out("INFO P1 fewer than 3 pets owned: " .. list(owned))
		end
		-- put the manager's profile back exactly
		local okR = Session.mutate(p, function(q)
			q.petsShown = table.clone(origShown)
			q.petsChosen = origChosen
		end, Session.claim("Pets"))
		local now = Session.get(p)
		check("P1 restore: petsShown and petsChosen exactly as before the run", okR and same(now.petsShown, origShown) and now.petsChosen == origChosen, list(now.petsShown) .. " " .. tostring(now.petsChosen))
		Pets.send(p)
	end
	while not done and os.clock() - t0 < 46 do
		task.wait(0.25)
	end
	check("client probe finished", done)
	out(("BUGRUN fails=%d"):format(fails))
	local s = table.concat(lines, "\n")
	print(s)
	return s
end
