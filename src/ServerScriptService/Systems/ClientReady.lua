--!strict
-- Systems/ClientReady: the "client ready, resend" step (REL-UPG-3, scripter-upgstale, 2026-12-01; contract in Shared/Net.lua, Profile.Ready).
--
-- Why: a RemoteEvent fired before any client handler is connected is queued and handed to the FIRST handler that connects. Several client
-- modules listen to the same join-time state (Controllers/Audio connects early, Ui/Upgrades late), so on a quick join the snapshot could
-- reach only the first one. States that are re-sent "only when changed" (Upgrades.State) then never came again: the wife's Upgrades panel
-- read every level as 1, every buy was refused 'stale', and full rows kept a buy button (the manager, live v841).
--
-- What: Controllers/ClientReady sends Profile.Ready {} once every client module has started. The server answers the owner with
--   Profile.Ready { phase = 'begin', expect = { "Family.Name", ... } }, then each registered owner state again, forced, then
--   Profile.Ready { phase = 'done' }. Reliable remotes arrive in order, so 'done' means every state is in (the loading screen reads it
--   through the client's HFB_ClientReady attribute).
-- Rules: passive (not activity), Net rate 1/s, and at most one answer per Config.Ready.COOLDOWN_S per player (inside the window: dropped,
--   counted). A Ready before the profile is live is held and answered Config.Ready.JOIN_SETTLE_S after Session.onJoin. Every sender is an
--   idempotent STATE (the client handlers keep the last value and act on edges), never a one-off event: Offline.Summary, Shop.Grant,
--   results and notices are NOT re-sent. Each sender runs in its own pcall; a failing one is counted and skipped.
-- API: ClientReady.register(key, fn(player)) for any other system's join-time state (key = "Family.Name", shown to the client in
--   'expect'); ClientReady.answer(player) (the checks' seam: answers now, past the cooldown); ClientReady.stats.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Session = require(ServerScriptService.Data.Session)

local ClientReady = {}

ClientReady.stats = {
	answers = 0,
	held = 0,
	dropped = 0,
	failed = {} :: { [string]: number },
	last = nil :: any, -- { userId, keys, at }
	byUser = {} :: { [number]: number }, -- answers per user id (this server)
}

type Sender = { key: string, fn: (Player) -> () }
local senders: { Sender } = {}
local lastAnswer: { [Player]: number } = {}
local held: { [Player]: boolean } = {}

local function CFG(): any
	return (Config :: any).Ready or {}
end

local function isReal(player: any): boolean
	return typeof(player) == "Instance" and player:IsA("Player") and player.Parent == Players
end

-- Adds (or replaces) the sender for key. fn(player) must send ONE idempotent owner state and never yield for long.
function ClientReady.register(key: string, fn: (Player) -> ())
	for _, s in ipairs(senders) do
		if s.key == key then
			s.fn = fn
			return
		end
	end
	table.insert(senders, { key = key, fn = fn })
end

function ClientReady.keys(): { string }
	local out = {}
	for _, s in ipairs(senders) do
		table.insert(out, s.key)
	end
	return out
end

-- Answers now (no cooldown): begin, every state, done. Returns the keys sent, or nil when the player has no live profile.
function ClientReady.answer(player: Player): { string }?
	if not isReal(player) or not Session.get(player) then
		return nil
	end
	lastAnswer[player] = os.clock()
	local keys = ClientReady.keys()
	Net.fire("Profile", "Ready", player, { phase = "begin", expect = keys })
	for _, s in ipairs(senders) do
		local ok, err = pcall(s.fn, player)
		if not ok then
			ClientReady.stats.failed[s.key] = (ClientReady.stats.failed[s.key] or 0) + 1
			warn(("[HFB] ClientReady: %s failed: %s"):format(s.key, tostring(err)))
		end
	end
	if player.Parent == Players then
		Net.fire("Profile", "Ready", player, { phase = "done" })
	end
	ClientReady.stats.answers += 1
	ClientReady.stats.byUser[player.UserId] = (ClientReady.stats.byUser[player.UserId] or 0) + 1
	ClientReady.stats.last = { userId = player.UserId, keys = keys, at = os.clock() }
	-- TUT-BAG-1: the analytics event "ClientReady", once per visit (Analytics keeps the once), after the answer is out; its own pcall
	pcall(function()
		local Analytics = require(ServerScriptService.Systems.Analytics) :: any
		if Analytics.clientReady then
			Analytics.clientReady(player)
		end
	end)
	return keys
end

-- The Profile.Ready handler after Net's limiter (shape already a table; nothing in it is read).
function ClientReady.request(player: Player)
	if not isReal(player) then
		return
	end
	if not Session.get(player) then
		if not held[player] then
			held[player] = true
			ClientReady.stats.held += 1
		end
		return
	end
	local last = lastAnswer[player]
	if last and os.clock() - last < (CFG().COOLDOWN_S or 5) then
		ClientReady.stats.dropped += 1
		return
	end
	ClientReady.answer(player)
end

-- The built-in senders: every owner state a client needs at join, in the order the join sends them. Late requires (pcall) so a system
-- that is missing or fails to load only drops its own line.
local function sys(name: string): any
	local m = ServerScriptService.Systems:FindFirstChild(name)
	if not m then
		return nil
	end
	local ok, r = pcall(require, m)
	return if ok and type(r) == "table" then r else nil
end

local function registerBuiltIns()
	ClientReady.register("Profile.Changed", function(p)
		Session.resendProfile(p)
	end)
	ClientReady.register("Bag.State", function(p)
		local Bag = sys("Bag")
		if Bag and Bag.sendState then
			Bag.sendState(p)
		end
	end)
	ClientReady.register("Upgrades.State", function(p)
		local Training = sys("Training")
		if Training and Training.sendState then
			Training.sendState(p, true)
		end
	end)
	ClientReady.register("Punch.Schedule", function(p)
		local Punch = sys("Punch")
		if Punch and Punch.sendSchedule then
			Punch.sendSchedule(p)
		end
	end)
	ClientReady.register("Boosts.State", function(p)
		local Boosts = sys("Boosts")
		if Boosts and Boosts.sendTimed then
			Boosts.sendTimed(p)
		end
	end)
	ClientReady.register("Pets.State", function(p)
		local Pets = sys("Pets")
		if Pets and Pets.owned and Pets.shown then
			Net.fire("Pets", "State", p, { owned = Pets.owned(p), shown = Pets.shown(p) }) -- Systems/Pets' own State payload (sendNow)
		end
	end)
	ClientReady.register("Shop.State", function(p)
		local Shop = sys("Shop")
		if Shop and Shop.sendState then
			Shop.sendState(p)
		end
	end)
	ClientReady.register("Shop.Prices", function(p)
		local Shop = sys("Shop")
		if Shop and Shop.sendPrices then
			Shop.sendPrices(p)
		end
	end)
	ClientReady.register("Tutorial.State", function(p)
		local Tutorial = sys("Tutorial")
		if Tutorial and Tutorial.send then
			Tutorial.send(p, true)
		end
	end)
	ClientReady.register("Events.State", function(p)
		local Events = sys("Events")
		if Events and Events.state then
			Net.fire("Events", "State", p, Events.state()) -- Systems/Events' own payload (sendState)
		end
	end)
	ClientReady.register("Rewards.State", function(p)
		local Rewards = sys("Rewards")
		if Rewards and Rewards.sendState then
			Rewards.sendState(p) -- the once-a-day auto open is keyed by day on the server: a re-send never opens it again
		end
	end)
	ClientReady.register("PlaytimeRewards.State", function(p)
		local PT = sys("PlaytimeRewards")
		if PT and PT.sendState then
			PT.sendState(p) -- sends nothing while its flag is off (state() is nil)
		end
	end)
	ClientReady.register("Leaderboards.State", function(p)
		local LB = sys("Leaderboards")
		if LB and LB.send then
			LB.send(p) -- nothing while its flag is off
		end
	end)
	-- every plot's state (pads, placed bosses: what Controllers/Base, BossPanel and the boss visuals draw) and the crate, as Base's join does
	ClientReady.register("Base.State", function(p)
		local Base = sys("Base")
		local root = workspace:FindFirstChild("Plots")
		if Base and Base.payload and root then
			for _, plot in ipairs(root:GetChildren()) do
				if plot:IsA("Model") and typeof(plot:GetAttribute("PlotId")) == "number" and p.Parent == Players then
					Net.get("Base", "State"):FireClient(p, Base.payload(plot))
				end
			end
		end
	end)
	ClientReady.register("Base.Crate", function(p)
		local Base = sys("Base")
		if Base and Base.sendCrate then
			Base.sendCrate(p)
		end
	end)
end

local started = false
function ClientReady.start()
	if started then
		return
	end
	started = true
	registerBuiltIns()
	Net.onServerEvent("Profile", "Ready", function(player, _payload)
		ClientReady.request(player)
	end)
	Session.onJoin(function(player)
		if held[player] then
			task.delay(CFG().JOIN_SETTLE_S or 0.5, function()
				if held[player] and isReal(player) then
					held[player] = nil
					ClientReady.answer(player)
				end
			end)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastAnswer[player] = nil
		held[player] = nil
	end)
end

return ClientReady
