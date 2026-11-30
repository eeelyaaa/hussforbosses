if workspace:GetAttribute("HussForBosses") ~= true then error("PLACE-GUARD: not the Huss for Bosses place; refusing to run", 0) end
-- M6-BUG (scripter-m6bugs, 2026-11-29; team/verification/m6-playtest-bugs.md): the SERVER half of N6 (invite cash) and N12 (sell a placed
-- boss), run in a real play session. Not a loader script: its body (from line 7; HTTP is off in the play server, so paste it) is the
-- `code` of run_script_in_play_mode (start_play, timeout 58). Last run 18/0 (+ the client half 5/0). Set in edit mode first: HFB_SaveOff = true, HFB_TutorialReset = true, HFB_ReferredBy = 1234, and the client half
-- installed (checks/TutorialLive.lua, Workspace TutorialLiveMode = "invite"). Stand-in profile only: it stops unless the session is "temp".
-- Every row is printed "M6S PASS|FAIL ..." (the call's logs carry them; a long return value came back empty).
local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local fails = 0
local function say(s) print("M6S " .. s) end
local function check(label, ok, extra) if not ok then fails += 1 end say((ok and "PASS " or "FAIL ") .. label .. (extra ~= nil and (" (" .. tostring(extra) .. ")") or "")) end
local Session = require(SSS.Data.Session)
local Rewards = require(SSS.Systems.Rewards)
local Referrals = require(SSS.Data.Referrals)
local Tut = require(SSS.Systems.Tutorial)
local Base = require(SSS.Systems.Base)
local Funnel = require(SSS.Systems.Funnel)
local Analytics = require(SSS.Systems.Analytics)
local Config = require(game.ReplicatedStorage.Shared.Config)
local T0 = os.clock()
local pl
repeat pl = Players:GetPlayers()[1] task.wait(0.2) until pl or os.clock() - T0 > 15
repeat task.wait(0.2) until Session.get(pl) or os.clock() - T0 > 20
say("session state " .. tostring(Session.state(pl)))
if Session.state(pl) ~= "temp" then say("ABORT: not a temp profile") return "abort" end
task.wait(1)
-- ===== N6, the invited friend's side
local p = Session.get(pl)
local t = os.clock() repeat task.wait(0.2) p = Session.get(pl) until p.referredBy ~= 0 or os.clock() - t > 5
check("N6 a first join with ReferredByPlayerId 1234 (HFB_ReferredBy) saves referredBy", p.referredBy == 1234, p.referredBy)
local cash0 = p.cash
workspace:SetAttribute("HFB_TutorialStep", 5)
task.wait(1.2)
local okS, why = Tut.skip(pl, { confirmed = true })
task.wait(1.5)
p = Session.get(pl)
check("N6 the invited friend gets $500 when their tutorial ends (here: skipped at T5)", p.tutorialDone == true and p.cash - cash0 == Config.Rewards.INVITE.INVITEE_CASH and p.referralWelcomed == true, ("skip %s %s; cash %d -> %d"):format(tostring(okS), tostring(why), cash0, p.cash))
local okR0, rec0 = Referrals.read(1234)
check("N6 no credit for the inviter before the friend places a boss", okR0 and #rec0.pending == 0, okR0 and #rec0.pending)
Funnel.mark(pl, "FirstBossPlaced")
task.wait(2)
local okR, rec = Referrals.read(1234)
local found = false
for _, e in ipairs(okR and rec.pending or {}) do if e.invitee == pl.UserId then found = true end end
check("N6 FirstBossPlaced writes one credit for inviter 1234 (the inbox: inviter offline or on another server)", found and Session.get(pl).referralDone == true, okR and #rec.pending)
Referrals.clear(1234)
-- ===== N6, the inviter's side (this player as the inviter, two friends' credits waiting)
Referrals.clear(pl.UserId)
Referrals.push(pl.UserId, 900001, os.time())
Referrals.push(pl.UserId, 900002, os.time())
local c1 = Session.get(pl).cash
local inc = Rewards.incomePerSecond(pl)
local want = Rewards.cashFor(inc, Config.Rewards.INVITE.INVITER_MINUTES, Config.Rewards.INVITE.INVITER_MIN)
local n = Rewards.pollInbox(pl, "inbox")
local c2 = Session.get(pl).cash
local st = Rewards.state(pl)
check("N6 the inviter's server takes one credit and pays it", n == 1 and c2 - c1 == want and st.invite.total == 1, ("granted %d cash +%d (want %d = max(%d, %d min x $%.2f/s))"):format(n, c2 - c1, want, Config.Rewards.INVITE.INVITER_MIN, Config.Rewards.INVITE.INVITER_MINUTES, inc))
check("N6 the State tells the card one more credit is waiting (pending 1) and the friend's gift ($500)", st.invite.pending == 1 and st.invite.friendCash == 500, ("pending %s friendCash %s welcomed %s"):format(tostring(st.invite.pending), tostring(st.invite.friendCash), tostring(st.invite.welcomed)))
local n2 = Rewards.pollInbox(pl, "inbox")
check("N6 a second credit waits GAP_S (60 s) before it pays", n2 == 0 and Session.get(pl).cash == c2, n2)
Rewards.sendState(pl)
-- ===== N12, selling a placed boss
local plot = Session.plot(pl)
local hrp = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
local function near(i) local s = plot:FindFirstChild("Spot_" .. i) if s and hrp then hrp.CFrame = s.CFrame + Vector3.new(0, 4, 3) end task.wait(0.3) end
local function grant(v) workspace:SetAttribute("HFB_GrantBoss", v) task.wait(0.4) workspace:SetAttribute("HFB_GrantBoss", nil) task.wait(0.2) end
local spy = {}
local realEN = Analytics.economyNow
Analytics.economyNow = function(player, sku, amount, ...) table.insert(spy, sku .. ":" .. tostring(amount)) return realEN(player, sku, amount, ...) end
grant("z1_t1,to=1,level=3")
grant("z1_t1,to=2,variant=titan")
grant("z1_t2,to=3,bought=spin,buyer=" .. pl.UserId)
grant("z1_t1,to=8,level=1") -- a cheaper boss, so spot 1 is neither the last boss nor the top earner by default: see the rows
local q = Session.get(pl)
local b1 = Base.bossAt(q, 1)
near(1)
local cA = Session.get(pl).cash
local v1 = b1 and Base.sellValue(pl, q, b1.creatureId, b1.level, b1.variant)
local pre1 = b1 and Base.precious(q, b1)
local r1 = Base.trySellPlaced(pl, 1, pre1 or nil)
local cB = Session.get(pl).cash
check("N12 a placed boss sells from its spot: gone, +20 x its income/s (+ its pad cash)", r1 == nil and Base.bossAt(Session.get(pl), 1) == nil and cB - cA >= (v1 or 1) - 0.01, ("reason %s cash +%.2f value %.2f precious %s"):format(tostring(r1), cB - cA, v1 or -1, tostring(pre1)))
local sawSell = false
for _, e in ipairs(spy) do if e:find("^sell_boss:") then sawSell = true end end
check("N12 the sale logs the analytics economy event sell_boss", sawSell, table.concat(spy, ","))
near(2)
local r2 = Base.trySellPlaced(pl, 2, nil)
check("N12 a Titan is refused without the strong confirm (sure)", r2 == "confirm" and Base.bossAt(Session.get(pl), 2) ~= nil, r2)
local r2b = Base.trySellPlaced(pl, 2, true)
check("N12 a Titan sells with sure = true", r2b == nil and Base.bossAt(Session.get(pl), 2) == nil, r2b)
near(3)
local r3 = Base.trySellPlaced(pl, 3, nil)
check("N12 a bought boss is refused without sure", r3 == "confirm" and Base.bossAt(Session.get(pl), 3) ~= nil, r3)
local r3b = Base.trySellPlaced(pl, 3, true)
check("N12 a bought boss sells with sure = true", r3b == nil and Base.bossAt(Session.get(pl), 3) == nil, r3b)
grant("z1_t1,to=4,level=6")
near(4)
local r4 = Base.trySellPlaced(pl, 4, nil)
check("N12 a level 5+ boss is precious: refused without sure", r4 == "confirm" and Base.bossAt(Session.get(pl), 4) ~= nil, r4)
near(8)
local r8 = Base.trySellPlaced(pl, 8, nil)
check("N12 an ordinary boss (level 1, not the top earner, not the last) sells without sure", r8 == nil and Base.bossAt(Session.get(pl), 8) == nil, r8)
if hrp then hrp.CFrame = hrp.CFrame + Vector3.new(0, 0, 150) end task.wait(0.3)
local rr = Base.trySellPlaced(pl, 4, true)
check("N12 out of range is refused", rr == "range" and Base.bossAt(Session.get(pl), 4) ~= nil, rr)
check("N12 a bad spot index is refused", Base.trySellPlaced(pl, 99, nil) == "bad")
near(7)
local re = Base.trySellPlaced(pl, 7, nil)
check("N12 an empty spot is refused", re == "spot", re)
grant("z1_t1,to=head")
near(4)
local rs = Base.trySellPlaced(pl, 4, true)
check("N12 carrying a boss, a placed sale is refused (state)", rs == "state", rs)
local cc = Session.get(pl).cash
local rc = Base.trySell(pl)
check("N12 the carried sale still works ({} payload)", rc == nil and Session.get(pl).cash > cc, rc)
Analytics.economyNow = realEN
-- N5: bosses stay placed for the client's level labels
grant("z1_t1,to=5,level=7")
grant("z2_t1,to=6,level=2")
local logF = game.ServerStorage:FindFirstChild("TutorialLiveLog")
local t1 = os.clock()
while os.clock() - t1 < 32 do
	local done = false
	for _, v in ipairs(logF and logF:GetChildren() or {}) do if v.Value:find("^DONE") then done = true end end
	if done then break end
	task.wait(0.5)
end
workspace:SetAttribute("HFB_TutorialStep", nil)
say(("SERVER fails %d, t %.0f"):format(fails, os.clock() - T0))
return "done"
