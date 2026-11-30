if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M5 G0 (scripter-g0, 2026-11-28): the REAL v3 -> v4 step (Migrations.steps[3]) on a copy of the manager's own v3 record,
-- the record that will migrate the first time he plays M5. PLAY MODE, installed by Gate.lua (TmpChecks.MigrateV3) and run
-- as a GateRun call after Saving/c (which swaps steps[V0] for a stand-in and must put the real one back). Reads the backup
-- that checks/ProfileGuard.lua made (HFB_Studio_ProfileBackups/player_<id>_<tag>, tag from ARGS.tag, default "g0"),
-- writes it into the CHECK store (HFB_Studio_PlayersCheck), joins from there and compares; the real store is never
-- touched. Afterwards the player is back on the store it came from (the gate's stand-in store).
local ARGS = ...
if type(ARGS) ~= "table" then ARGS = {} end
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Config = require(ReplicatedStorage.Shared.Config)
local Session = require(SSS.Data.Session)
local T = Session._test
local Schema = T.schema

local pass, fail = 0, 0
local function check(ok, what, detail)
	if ok then pass += 1 else fail += 1 end
	print(("MigrateV3: %s %s%s"):format(ok and "PASS" or "FAIL", what, detail ~= nil and (" (" .. tostring(detail) .. ")") or ""))
end
local function j(v) local ok, s = pcall(HttpService.JSONEncode, HttpService, v) return ok and s or tostring(v) end

local P = Players:GetPlayers()[1]
assert(P, "MigrateV3: no player")
local uid = P.UserId
local o = Instance.new("DataStoreGetOptions")
o.UseCache = false
local backup = DataStoreService:GetDataStore(("HFB_%s_ProfileBackups"):format(Config.Env)):GetAsync(Config.Data.KEY_PREFIX .. uid .. "_" .. (ARGS.tag or "g0"), o)
if ARGS.savingC then
	-- the Saving/c phase first, in this session: it swaps steps[V0] for a stand-in and must put the real one back
	require(game.ServerStorage.TmpChecks.Saving)("c")
end
check(type(backup) == "table" and backup.version == 3, "the manager's backup is a v3 record", backup and backup.version)
check(type(T.migrations.steps[3]) == "function" and Schema.VERSION >= 4, "the real v3 -> v4 step is in place (Saving/c put it back) and the code is v4 or later (v5 since M6-CT-1)", Schema.VERSION)

local base0 = Config.Data.STORE_BASE
local ok, err = pcall(function()
	T.leave(P, "check")
	Config.Data.STORE_BASE = "PlayersCheck"
	local rec = Schema.copy(backup)
	rec.lock = nil
	T.rawWrite(uid, rec)
	T.join(P)
	local p = Session.get(P)
	check(Session.state(P) == "live" and p.version == Schema.VERSION, "the copy loads live as the current version", Session.state(P) .. " v" .. tostring(p and p.version))
	local same = true
	local diffs = {}
	for k, v in pairs(backup) do
		if k ~= "version" and k ~= "lock" and k ~= "leftAt" and not Schema.equal(p[k], v) then
			same = false
			table.insert(diffs, k)
		end
	end
	check(same, "every v3 value kept (power, cash, boss, zones, flags, pets, upgrades, purchases, settings)", #diffs > 0 and table.concat(diffs, ",") or nil)
	check(p.tutorialDone == true and p.tutorialStep == 14 and p.welcomePadCash == true, "a saved FirstBossPlaced player never sees the tutorial (done, step 14, pad cash given)", j({ p.tutorialDone, p.tutorialStep, p.welcomePadCash }))
	check(Schema.equal(p.zonesSeen, backup.zonesBeaten), "zonesSeen seeded from zonesBeaten", j(p.zonesSeen))
	check(p.daily and p.daily.nextIndex == 1 and p.groupRewarded == false and p.referredBy == 0 and p.referralDone == false and type(p.boosts) == "table", "the new reward keys start empty", j({ d = p.daily, b = p.boosts }))
	local okR, w = T.rawRead(uid)
	local okV, why = Schema.validate(w)
	check(okR and w.version == Schema.VERSION and okV, "the migrated record is written back valid in the load's write", why)
	T.leave(P, "check")
	T.rawRemove(uid)
end)
if not ok then check(false, "ran without error", tostring(err)) end
Config.Data.STORE_BASE = base0
T.join(P)
check(Session.state(P) == "live" and Config.Data.STORE_BASE == base0, "back on the store it came from", Config.Data.STORE_BASE)
print(("CHECK MigrateV3 TOTAL pass=%d fail=%d"):format(pass, fail))
