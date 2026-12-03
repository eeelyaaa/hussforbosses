--!strict
-- Config.Features: the feature flags (requirements/m7-plan.md, task W0-FLAGS; built by PTR-0, requirements/playtime-rewards.md 5).
-- The manager, 2026-11-30: "we just won't wire in things for players unless we are in dev mode in studio to test it out."
--
-- Rules (team/CLAUDE.md, "Feature flags"):
--   * One named flag per feature of M7 and later: { Studio = true, Live = false }, read through Config.Env. Off for players on
--     Live, on in Studio.
--   * ONE value turns a finished feature on for Live: that flag's Live = true, at its release and only then (a commit; the
--     release is the manager's). GATES names the verification file that holds the passed gate; studio/checks/Features.lua and
--     tools/check_features.py fail if a Live-on flag has no gate entry, or (the repo scan) its file has no "GATE: PASS" line or
--     has a "GATE: FAIL" line.
--   * Studio test hook HFB_Flag_<NAME> = "on" | "off" forces a flag either way (TestHooks; Studio only, nil on Live).
--   * Server authority: Features.on(name) is the SERVER's answer and the only one any rule may read. The server publishes a
--     read-only copy as attributes of ReplicatedStorage.FeatureFlags (Features.publish, from Main.server.lua); a client reads
--     it with Features.client(name) to decide what to DRAW, never what is allowed. A client changing its copy changes nothing
--     on the server. Every remote of an off feature refuses ("off", nothing written) and its server timers do not run.
--   * Nothing of an off feature is visible: the client builds its UI only when Features.client(name) is true.
-- This module requires only TestHooks (a leaf) at load, and Config (its parent) lazily at call time, so Config can require it.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TestHooks = require(script.Parent.Parent.TestHooks)

local Features = {}

-- The server, or Studio edit mode (where checks run headless and IsServer is false): never a running client.
local function serverSide(): boolean
	return RunService:IsServer() or not RunService:IsRunning()
end

type Flag = { Studio: boolean, Live: boolean }

-- Every flag. Live = false until that feature's release gate passes (then the one-line change, nothing else).
Features.FLAGS = {
	-- playtime gifts (requirements/playtime-rewards.md; quiet release before M7)
	PLAYTIME_REWARDS = { Studio = true, Live = true }, -- released 2026-12-01 (the manager: "i want to publish playtime rewards today"); gate: team/verification/playtime-rewards.md
	-- M7 part one / part two and Update 1 (requirements/m7-plan.md W0-FLAGS list, in its order)
	GIANT = { Studio = true, Live = true }, -- M7R2-G: Live with the manager's next publish (gate: m7-part-one-gate.md)
	BOSS_HOURS = { Studio = true, Live = true }, -- M7R2-G: Live with the manager's next publish (gate: m7-part-one-gate.md)
	CALENDAR = { Studio = true, Live = true }, -- M7R2-G: Live with the manager's next publish (gate: m7-part-one-gate.md)
	ZONE_GOALS = { Studio = true, Live = true }, -- M7R2-G: Live with the manager's next publish (gate: m7-part-one-gate.md)
	UNDERDOG = { Studio = true, Live = true }, -- M7R2-G: Live with the manager's next publish (gate: m7-part-one-gate.md)
	HUSS_METER = { Studio = true, Live = true }, -- M7R2-G: Live with the manager's next publish (gate: m7-part-one-gate.md)
	PET_PROMPTS = { Studio = true, Live = true }, -- M7R2-G: Live with the manager's next publish (gate: m7-part-one-gate.md)
	DAY7_ROTATION = { Studio = true, Live = true }, -- M7R2-G: Live with the manager's next publish (gate: m7-part-one-gate.md)
	ZONE7 = { Studio = true, Live = true }, -- REL75 2026-12-03: Live with the Friday release (the manager: "get rid of things behind a flag since everything we can get ready for a release with event, instead of publishing earlier."; gate: team/verification/m75-gate.md + m75-release.md)
	RED_PANDA = { Studio = true, Live = true }, -- REL75 2026-12-03: Live with the Friday release (the manager: "get rid of things behind a flag since everything we can get ready for a release with event, instead of publishing earlier."; gate: team/verification/m75-gate.md + m75-release.md)
	BOSS_BOOK = { Studio = true, Live = false },
	STARS = { Studio = true, Live = false },
	PERKS = { Studio = true, Live = false },
	BAG_UPGRADES = { Studio = true, Live = false },
	FUSION = { Studio = true, Live = false },
	BIG_BASE = { Studio = true, Live = false },
	QUESTS = { Studio = true, Live = false },
	GLOVES = { Studio = true, Live = false },
	LIKES = { Studio = true, Live = false },
	BOSS_RUSH = { Studio = true, Live = false },
	BOXING_RING = { Studio = true, Live = false },
	SEASON = { Studio = true, Live = false },
	-- M7 goals added by the manager on 2026-12-01 and the part-one teaser (R0-2 contract, requirements/m7-contract.md section 5)
	ZONE7_TEASE = { Studio = true, Live = true }, -- M7R2-G: Live with the manager's next publish (gate: m7-part-one-gate.md) -- the cracked end wall, loose bricks, Big Bag sway, the "???" strip slot (part one)
	CARRY_STACK = { Studio = true, Live = true }, -- M7R2-G: Live with the manager's next publish (gate: m7-part-one-gate.md) -- carry 2 / 3 by rebirth (off: the limit is 1 for everyone)
	BAG7 = { Studio = true, Live = true }, -- the seventh bag for Strength 31..35 (off: Bag tier clamps at 6, today's look). REL75 2026-12-03: Live with the Friday release (the manager: "get rid of things behind a flag since everything we can get ready for a release with event, instead of publishing earlier."; gate: team/verification/m75-gate.md + m75-release.md)
	BASE_RARITY = { Studio = true, Live = false }, -- rarity shown on bosses standing on base pads
	-- the Auto Collect pass (requirements/auto-collect-pass.md, 2026-12-01; quiet release, the pass created off sale until then)
	AUTO_COLLECT = { Studio = true, Live = true },
	-- the three weekly leaderboards (2026-12-01, the manager: "3 different leaderboards that we can publish right away"; Systems/Leaderboards,
	-- Controllers/Leaderboards, the hub boards). The main session flips Live at its release.
	LEADERBOARDS = { Studio = true, Live = true }, -- Live since the evening build of 2026-12-01 (gate in leaderboards.md)
} :: { [string]: Flag }

-- flag -> the verification file (repo path from the game root) that holds its passed release gate. A flag may be Live = true
-- only with an entry here whose file carries "GATE: PASS" (tools/check_features.py reads the file; the Studio check cannot).
Features.GATES = {
	PLAYTIME_REWARDS = "team/verification/playtime-rewards.md",
	AUTO_COLLECT = "team/verification/auto-collect-pass.md",
	LEADERBOARDS = "team/verification/leaderboards.md",
	-- M7R2-G (the manager, 2026-12-02: "just enalbe all the flags. i will ship them with my next publish. no reason to hide them anymore."):
	-- the ten built M7 part-one flags. BASE_RARITY and every M8+ flag stay off (not built). (ZONE7, RED_PANDA, BAG7: Live since REL75, below.)
	GIANT = "team/verification/m7-part-one-gate.md",
	BOSS_HOURS = "team/verification/m7-part-one-gate.md",
	CALENDAR = "team/verification/m7-part-one-gate.md",
	ZONE_GOALS = "team/verification/m7-part-one-gate.md",
	UNDERDOG = "team/verification/m7-part-one-gate.md",
	HUSS_METER = "team/verification/m7-part-one-gate.md",
	PET_PROMPTS = "team/verification/m7-part-one-gate.md",
	DAY7_ROTATION = "team/verification/m7-part-one-gate.md",
	ZONE7_TEASE = "team/verification/m7-part-one-gate.md",
	CARRY_STACK = "team/verification/m7-part-one-gate.md",
	-- M7.5 (M75-CT, requirements/m7.5-plan.md and m7.5-contract.md section 8): the gate file of the three M7.5 flags. Live = true since
	-- REL75 (2026-12-03, the manager after the M7.5 playtest: "get rid of things behind a flag since everything we can get ready for a
	-- release with event, instead of publishing earlier."); the file carries the "GATE: PASS" line, the release run is m75-release.md.
	ZONE7 = "team/verification/m75-gate.md",
	RED_PANDA = "team/verification/m75-gate.md",
	BAG7 = "team/verification/m75-gate.md",
} :: { [string]: string }

Features.FOLDER = "FeatureFlags" -- ReplicatedStorage.<FOLDER>: the clients' read-only copy (one boolean attribute per flag)

local function env(): string
	-- Config.Env ("Studio" | "Live"), read at call time (Config requires this module; no cycle at load)
	local C = require(script.Parent) :: any
	return if C.Env == "Studio" then "Studio" else "Live"
end

local function flag(name: string): Flag
	local f = Features.FLAGS[name]
	assert(f, "Features: unknown flag " .. tostring(name) .. " (add it to Config.Features.FLAGS)")
	return f
end

-- Every flag name, sorted.
function Features.names(): { string }
	local t = {}
	for k in pairs(Features.FLAGS) do
		table.insert(t, k)
	end
	table.sort(t)
	return t
end

-- The configured value for an environment, ignoring hooks (the release value when env = "Live").
function Features.configured(name: string, envName: string?): boolean
	local f = flag(name)
	local e = envName or env()
	return (f :: any)[e] == true
end

-- The Studio hook's forced value for a flag: true / false, or nil when unset (always nil outside Studio).
function Features.forced(name: string): boolean?
	flag(name)
	local v = TestHooks.get("Flag_" .. name)
	if v == "on" then
		return true
	elseif v == "off" then
		return false
	end
	return nil
end

-- SERVER: is the feature on here and now? (configured value for Config.Env, or the Studio hook's).
function Features.on(name: string): boolean
	assert(serverSide(), "Features.on is server only; a client reads Features.client(name) (a copy for drawing)")
	local forced = Features.forced(name)
	if forced ~= nil then
		return forced
	end
	return Features.configured(name)
end

-- Pure audit for the checks: problems with a flag table (every flag both booleans; a Live-on flag needs a GATES entry).
function Features.audit(flags: { [string]: any }, gates: { [string]: any }): { string }
	local problems = {}
	for name, f in pairs(flags) do
		if type(name) ~= "string" or not string.match(name, "^[A-Z][A-Z0-9_]*$") or #name > 40 then
			table.insert(problems, "bad flag name " .. tostring(name))
		elseif type(f) ~= "table" or type(f.Studio) ~= "boolean" or type(f.Live) ~= "boolean" then
			table.insert(problems, name .. ": Studio and Live must both be booleans")
		else
			for k in pairs(f) do
				if k ~= "Studio" and k ~= "Live" then
					table.insert(problems, name .. ": unknown key " .. tostring(k))
				end
			end
			if f.Live == true and (type(gates[name]) ~= "string" or #gates[name] == 0) then
				table.insert(problems, name .. ": Live = true without a GATES entry")
			end
		end
	end
	for name in pairs(gates) do
		if flags[name] == nil then
			table.insert(problems, "GATES names an unknown flag " .. tostring(name))
		end
	end
	table.sort(problems)
	return problems
end

-- ------------------------------------------------------------------------------------------------ server: the clients' copy
local changedFns: { (string, boolean) -> () } = {}
local published: { [string]: boolean } = {}
local publishStarted = false

-- SERVER: fn(name, on) whenever a flag's server value changes after publish (only a Studio hook can change it at runtime).
function Features.onChanged(fn: (string, boolean) -> ())
	assert(serverSide(), "Features.onChanged is server only")
	table.insert(changedFns, fn)
end

local function writeCopy(folder: Instance)
	for _, name in ipairs(Features.names()) do
		local v = Features.on(name)
		local was = published[name]
		published[name] = v
		folder:SetAttribute(name, v)
		if was ~= nil and was ~= v then
			for _, fn in ipairs(changedFns) do
				task.spawn(fn, name, v)
			end
		end
	end
end

-- SERVER, once, from Main.server.lua after Net.serverInit: ReplicatedStorage.FeatureFlags gets one boolean attribute per flag
-- (the server's value). In Studio it follows the HFB_Flag_<NAME> hooks live (and tells Features.onChanged listeners).
function Features.publish()
	assert(serverSide(), "Features.publish is server only")
	local folder = ReplicatedStorage:FindFirstChild(Features.FOLDER)
	if not folder then
		folder = Instance.new("Configuration")
		folder.Name = Features.FOLDER
		folder.Parent = ReplicatedStorage
	end
	writeCopy(folder :: Instance)
	if publishStarted then
		return
	end
	publishStarted = true
	if RunService:IsStudio() then
		local conn: RBXScriptConnection
		conn = workspace.AttributeChanged:Connect(function(attr: string)
			-- M75-MERGE: an edit-mode check that called publish() leaves this listener behind; after a DevSync swap this module
			-- instance is gone (script.Parent nil) and env()'s require(script.Parent) errored on every later flag hook.
			if script.Parent == nil then
				conn:Disconnect()
				return
			end
			if string.sub(attr, 1, #TestHooks.PREFIX + 5) == TestHooks.PREFIX .. "Flag_" then
				local f = ReplicatedStorage:FindFirstChild(Features.FOLDER)
				if f then
					writeCopy(f)
				end
			end
		end)
	end
end

-- ------------------------------------------------------------------------------------------------ client: the read-only copy
-- CLIENT (or anyone): the server's published value, false until it arrives. For drawing only.
function Features.client(name: string): boolean
	flag(name)
	local folder = ReplicatedStorage:FindFirstChild(Features.FOLDER)
	return folder ~= nil and folder:GetAttribute(name) == true
end

-- CLIENT: fn(on) now and whenever the server's copy of the flag changes. Returns a disconnect function.
function Features.clientChanged(name: string, fn: (boolean) -> ()): () -> ()
	flag(name)
	local conn: RBXScriptConnection? = nil
	local alive = true
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild(Features.FOLDER, 30)
		if not folder or not alive then
			return
		end
		fn(folder:GetAttribute(name) == true)
		conn = folder:GetAttributeChangedSignal(name):Connect(function()
			fn(folder:GetAttribute(name) == true)
		end)
	end)
	return function()
		alive = false
		if conn then
			conn:Disconnect()
		end
	end
end

return Features
