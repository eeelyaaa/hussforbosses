if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6-CASH: the play-run client probe for the cash pile (verification/m6-kit-e.md "Cash pile in the game"). Installed by hand into
-- StarterPlayer.StarterPlayerScripts as HFB_CashPileProbe (guard line stripped) and REMOVED after the run. Every 0.25 s it reads what the real
-- client draws (Controllers/Base.snapshot, the CashPile MeshParts in HFB_ClientFx and the nearest CashPad of each) and keeps one row each time
-- it changes; when the server sets the Workspace attribute CashPileProbeSend it sends the rows as Profile.TestReport "cpile<n>" chunks
-- (<= 1 KB each; the server warns them as "[HFB] TestReport cpile<n> ..."). Reads no hook, changes nothing.
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local SP = script.Parent
local Base = require(SP:WaitForChild("Controllers"):WaitForChild("Base"))
local Net = require(RS:WaitForChild("Shared"):WaitForChild("Net"))
local t0 = os.clock()
local rows, last = {}, ""
local function look()
	local fx = workspace:FindFirstChild("HFB_ClientFx")
	local parts = {}
	if fx then
		for _, c in ipairs(fx:GetChildren()) do
			if c.Name == "CashPile" or string.sub(c.Name, 1, 4) == "Slab" then
				local best, bd = nil, math.huge
				for _, p in ipairs(CollectionService:GetTagged("HFB_CashPad")) do
					local d = (p.Position - c.Position).Magnitude
					if d < bd then best, bd = p, d end
				end
				if best then
					local l = best.CFrame:PointToObjectSpace(c.Position)
					local bottom = l.Y - c.Size.Y / 2 - best.Size.Y / 2
					table.insert(parts, ("%s@%s b%.2f o%.1f,%.1f s%.1f,%.1f,%.1f"):format(c.Name == "CashPile" and "M" or "s", best.Name, bottom, l.X, l.Z, c.Size.X, c.Size.Y, c.Size.Z))
				end
			end
		end
	end
	table.sort(parts)
	local snap = Base.snapshot()
	local pads = {}
	for k, v in pairs(snap.pads) do table.insert(pads, ("%s=%d/%s/%s"):format(k, v[1], tostring(v[3]), tostring(v[4]))) end
	table.sort(pads)
	return table.concat(pads, ";") .. " | " .. table.concat(parts, ";")
end
local sent = false
while true do
	local s = look()
	if s ~= last then
		-- slab rows that only differ in the pop's size are noise: key the log on counts
		last = s
		table.insert(rows, ("%.1f %s"):format(os.clock() - t0, s))
		if #rows > 80 then table.remove(rows, 1) end
	end
	if workspace:GetAttribute("CashPileProbeSend") and not sent then
		sent = true
		local ev = Net.get("Profile", "TestReport")
		local chunk, size, n = {}, 0, 0
		local function flush()
			if #chunk == 0 then return end
			n += 1
			ev:FireServer({ name = "cpile" .. n, json = HttpService:JSONEncode(chunk) })
			chunk, size = {}, 0
			task.wait(0.3)
		end
		for _, r in ipairs(rows) do
			r = r:sub(1, 400)
			if size + #r > 760 then flush() end
			table.insert(chunk, r)
			size += #r + 4
		end
		flush()
	end
	task.wait(0.25)
end
