# Analytics fixes, diagnosis: NET-RATE-2, MOVES-TAILED-1, SND-404

Scripter-diag3 (opus), 2026-12-02. Requirement: `requirements/analytics-fixes-2026-12-02.md` (rows 1-3); numbers: `requirements/ad-campaign-1.md`
(Wed 2 notes). Diagnosis only: nothing in `src/` or `studio/` was edited, Studio was not used (a regression run holds it). Every patch
below is ready to apply after that run ends. Code read at HEAD 42c70a9 plus the working tree.

---

## 1. NET-RATE-2: `ServerIssue remoteRate` (Punch.Huss 72, Boss.Upgrade 11, Fight.Start 4, InviteReport 4, Upgrades.Buy 3, Shop.Buy 2, Carry.Drop 1)

### What the number is
`Net.onServerEvent` -> `Net.onDropped` -> `Analytics.issue(player, "remoteRate", key)`, **once per player per server visit per remote**
(`Analytics.once`). So "Punch.Huss 72" is 72 visits that lost at least one Huss message, not 72 messages. Most of the 28 days ran
the old limits (Punch.Huss 8/s, Boss.Upgrade 5/s, InviteReport 2/s, Upgrades.Buy 5/s, Fight.Start 2/s). The event carries no build,
so tomorrow's read cannot separate V963+ from older visits (see fix 1d).

### Cause (proven from code): the limiter's shape, not only its numbers
`Shared/Net.lua` `Net.rateOk` is a sliding 1 s window stamped with **server receipt time** (`os.clock()` on the server). Its burst
allowance equals its sustained rate. Every client sender spaces its sends at the client, but the server sees arrival times, and
reliable RemoteEvents that queue during a network stall (a phone on cellular, a lost packet being resent) all arrive in the same
frame. With a client sending `r` msgs/s and a stall of `X` s, the window after the stall holds `r*X + r` messages:

| Remote | Server limit now | Fastest client pacing (read from code) | Trips after a stall of |
|---|---|---|---|
| Punch.Huss | 20/s | `Controllers/Hold`: a down on every press with no open hold (even inside busy time) and an up on its release = 2 msgs per tap. One thumb mashing 7 taps/s = 14/s; two thumbs alternating (no overlap: each is its own hold) 12-15 taps/s = 24-30/s | 0.43 s at 7 taps/s; immediately at 10+ taps/s |
| Boss.Upgrade | 12/s | `Ui/BossPanel.sendPaced`: one per 0.12 s = 8.3/s, up to 4 queued | 0.45 s |
| Upgrades.Buy | 12/s | `Ui/Upgrades.press`: PRESS_LOCK_S 0.6 per track, 6+ tracks | several rows tapped during a stall |
| Fight.Start | 5/s | `Controllers/Fight.requestStart`: a `'ring'` refusal sets `pendingUntil = 0`, so **every** tap in the ring sends again (plus one auto-retry). Mashing HUSS while walking into a ring on lag = one send per tap | no stall needed at 5+ taps/s |
| Rewards.InviteReport | 8/s | `Ui/Rewards.invitePressed`: 2-3 stages per press, no press gate | two presses in a stall |
| Shop.Buy | 1/s | `Controllers/Shop.buy` has the pending gate, **but `Ui/BagPanel` sends `Shop.Buy` raw** (Auto Punch and Perfect Auto Punch buy buttons, lines 174 and 188): a double tap = 2 in < 1 s | always, on a double tap |
| Carry.Drop | 1/s | `Ui/DropConfirm.send`: client gap 1.1 s | any jitter > 0.1 s (first send late, second on time) |

Auto Punch + manual together does not double the Huss traffic: a hand press during an auto hold is a takeover (no new down,
`Hold.press`), and `Hold.autoDown` refuses while a hand hold is open. Gamepad R2, F, click and touch go through one Input path with
rawId matching; a second finger's press while holding is ignored (`holdingIgnored`) and its release is `wrongRaw`. Profile.Ready
(ClientReady resend) is `passive` and not in the report.

**What a drop costs the player** (why this is a real bug, not noise): a dropped Huss `down` means the server never opens the hold; the
`up` then fails `p.seq ~= h.seq` in `onUp` and is ignored, while the client already played the punch, so Power snaps back. A dropped
`up` leaves the server hold open until `barEnd + OVERHOLD_SLACK_S` and lands as 'over' (one huss): a perfect release paid as one.
A dropped Boss.Upgrade / Upgrades.Buy is a tap that "did nothing".

### Fix (keeps every judgement the server makes)
Every handler keeps all its checks: Punch's busy, seq, stamp (`claimed`), `RATE_TOLERANCE` and expiry; Boss.Upgrade's owner, range,
cap, cash; Training's own `Net.rateOk(.., BUY_RATE)` economy guard; Fight.canStartRoamer. Only the remote's front door changes shape:
a **token bucket**, same sustained rate, burst = 2 x rate (rate-1 remotes: burst 2). A flood is still cut at the sustained rate after
one burst, and extra Huss messages earn nothing (Punch judges each one).

**1a. `src/ReplicatedStorage/Shared/Net.lua`** (add below `Net.rateOk`; `Net.rateOk` itself stays a sliding window because
Training/Offers/Tutorial use it as an accepted-action guard and ~10 check rows pin its exact numbers):

```lua
-- NET-RATE-2: the remotes' front door is a token bucket: `perSec` tokens a second, up to `burst` saved (default 2 x perSec, at least 2).
-- Same sustained limit as the old 1 s window, but a lag burst (events queued during a stall, delivered in one frame) is not refused.
-- Net.rateOk (sliding window) stays for accepted-action guards (Training.BUY_RATE, Offers, Tutorial).
Net.BURST = {} :: { [string]: number } -- per "Family.Name" override; none needed today
local buckets: { [Player]: { [string]: { tokens: number, at: number } } } = {}
if RunService:IsServer() then
	Players.PlayerRemoving:Connect(function(p)
		buckets[p] = nil
	end)
end
function Net.limitOk(player: Player, key: string, perSec: number, burst: number?): boolean
	local cap = burst or Net.BURST[key] or math.max(2, perSec * 2)
	local byKey = buckets[player]
	if not byKey then
		byKey = {}
		buckets[player] = byKey
	end
	local now = os.clock()
	local b = byKey[key]
	if not b then
		b = { tokens = cap, at = now }
		byKey[key] = b
	end
	b.tokens = math.min(cap, b.tokens + (now - b.at) * perSec)
	b.at = now
	if b.tokens < 1 then
		local d = TestHooks.reports._dropped
		d[key] = (d[key] or 0) + 1
		return false
	end
	b.tokens -= 1
	return true
end
```

In `Net.onServerEvent`, before / after:

```lua
-- before
		if not Net.rateOk(player, key, perSec) then
-- after
		if not Net.limitOk(player, key, perSec) then
```

**1b. `src/StarterPlayer/StarterPlayerScripts/Controllers/Fight.lua`, `onState`** (a 'ring' refusal no longer reopens the gate for
every tap; the one auto-retry still runs at RING_RETRY_S):

```lua
-- before
		pendingUntil = if p.reason == "ring" then 0 else os.clock() + (Config.Fight.REFUSED_HOLD_S or 0)
-- after
		pendingUntil = os.clock() + (if p.reason == "ring" then (Config.Fight.RING_RETRY_S or 0.25) * 0.9 else (Config.Fight.REFUSED_HOLD_S or 0))
```

**1c. `src/StarterPlayer/StarterPlayerScripts/Ui/BagPanel.lua`** (the two pass buttons go through the controller's pending gate, like
every other buy button; `Shop` here is `Ui/Shop`, already required at line 14, whose `Shop.buy` calls `Controllers/Shop.buy`):

```lua
-- before (line 174)
			send("Shop", "Buy", { key = "pass_auto_punch" })
-- after
			Shop.buy("pass_auto_punch")
-- before (line 188)
				send("Shop", "Buy", { key = "pass_perfect_auto_punch" })
-- after
				Shop.buy("pass_perfect_auto_punch")
```

**1d. The build on the event (proposal, yes: it is missing).** `ServerIssue` has 2 of the 3 custom fields. Add the place version so
the dashboard splits old from new:

`src/ReplicatedStorage/Shared/Config/Analytics.lua`:
```lua
-- before
	ServerIssue = { value = "1", fields = { "kind", "where" } }, -- once per player ...
-- after
	ServerIssue = { value = "1", fields = { "kind", "where", "placeVersion" } }, -- once per player ...; placeVersion = game.PlaceVersion (NET-RATE-2: split builds)
```
`src/ServerScriptService/Systems/Analytics.lua`, `Analytics.issue`:
```lua
-- before
	Analytics.custom(player, "ServerIssue", 1, { kind = kind, where = w })
-- after
	Analytics.custom(player, "ServerIssue", 1, { kind = kind, where = w, placeVersion = game.PlaceVersion })
```
(`cleanField` turns the number into "963"; Studio reads 0.) Note for the day chat: the Wed-2 counts stay mixed; from the publish
with this field, filter `placeVersion >= <that version>`.

**Optional 1e (client, halves mash traffic; not needed with 1a):** in `Controllers/Hold.openHold`, when `startLocal > t` (a press
inside busy time) defer the `down` to `startLocal` (same `at = serverNow(t)`, same seq) and, in `finish`, when `d < 0` and the down was
never sent, send nothing. Server judging is unchanged (it computes `startAt = max(at, busyEndAt)` itself), but it touches the hold
logic and the Huss check phases, so only if 1a's numbers do not hold.

### Checks to rebaseline (vault inbox note 2026-12-02 "rebaseline every check a number change touches")
- Mute rows that drain the Huss limiter so the client's real Huss is dropped: `BurstValues.lua:31`, `FightBack.lua:77`,
  `FightClock.lua:56`, `Huss.lua:69`, `Refusals.lua:84`: change `Net.rateOk(p, "Punch.Huss", lim)` to `Net.limitOk(p, "Punch.Huss", lim)`
  (lim+1 a frame empties the 40-token bucket in 2 frames and keeps it empty).
- Rows that measure the remote limit: `Huss.lua:419-433`, `Roam.lua:309`, `Rewards.lua:530`, `PlaytimeRewards.lua:207`,
  `PermRate.lua:185`: switch to `Net.limitOk` and expect the burst (2 x rate) first, then the rate.
- New row (PermRate or Huss): through `Net.limitOk(p, "Punch.Huss", 20)`, feed 14/s for 2 s, then 28 messages in one call batch (a
  1 s stall + backlog), then 14/s for 2 s: 0 refused; a flood of 200 in 1 s: refused >= 200 - 40 - 20.
- `Training/a` BUY_RATE rows and `Offers`/`Tutorial` are untouched (they keep `Net.rateOk`).

### Needs Studio / live to confirm
Studio: the check rows above (no lag simulation exists for remotes; the stall row is synthetic through the seam). Live: after the
publish, `ServerIssue remoteRate` filtered to the new `placeVersion` should be near 0 for Punch.Huss / Boss.Upgrade.

---

## 2. MOVES-TAILED-1: `Moves.tailed:131: attempt to index nil with 'A'` (z4_t1, z4_t2, z4_t4)

### Cause (proven from code and from REL-MODEL-1's old-code run)
`Moves/tailed.lua:131` is `local gA, gB = geo.guard.A, geo.guard.B` in `T.build`. `Moves.get(bodyType, creatureId)` builds with
`Geo.of(creatureId, bodyType)`, which returns **the creature's own row** whenever it has one, whatever `bodyType` says. So
`Moves.get(3, "z4_t4")` feeds Frost Byte's biped row (no `guard`) into the tailed builder and errors. The body type comes from the
drawn model's `BodyType` attribute: `BossMoves.initState` (`bodyType = model:GetAttribute("BodyType") or 2`),
`BossVisuals.whenWarm` / the warm worker (`warmBt[cid]` from the model, else the skin row), `BossFx:885`, `BossMoves:1167`.
`makeModel` and `portraitModel` set the clone's `CreatureId` to the asked id but keep the template's `BodyType`. Before b799e51,
`templateFor` fell back to the same zone's nearest tier, so z4_t1 / z4_t2 (squat) and z4_t4 (biped) could be cloned from Flurry Fox
z4_t3 (tailed): CreatureId z4_tX + BodyType 3. That is the live warning set exactly, and `RelModelEdit` M3 reproduced it on the old
code (z2_t4, z4_t1, z4_t2, z4_t4, z5_t2, z5_t6, z6_t4). All three warnings are "first seen V841"; V963 (live ~07:45 Dec 2) carries the fix.

### Is the path closed? Yes for every path that exists today
Every client model of a creature goes through `BossVisuals.makeModel` / `portraitModel` -> `templateFor` (own template, or its
base's for a stand-in; nil until it arrives):
- placed (`Controllers/Base:194` `BossVisuals.make`), carried (`Carry:269, 313, 394, 457`), others' carries (`CarryOthers:181, 207`),
  roamers incl. Titan (`createBoss`, `extra` = scale only), the pool (key `creatureId|extra`, so a pooled clone is always its own id);
- pictures (FightOverlay, crate, cards, rewards): `portraitModel` -> `Kit` ViewportFrame, which strips scripts and Sounds and never
  animates (no Moves call);
- world bosses (`HFB_Boss` Persistent models, Fight/Feel/Watchers/BossFx) use the place's own attributes;
- Giant: `Controllers/Giant:813-814` sets CreatureId `sp_giant` + BodyType 1 = its skin row; stand-in rows take `base.bodyType` and
  have no Geo row, so they build from the type's reference.
- The only other `:Clone()` near bosses is `Base:425` (cash pile mesh).

Residual weaknesses (not a live path, but each turns a future mismatch into an error or a silent wrong set):
1. `Moves.get` trusts its caller's body type; with a creature row and a builder that does not error (e.g. a tailed row into
   `biped.build`) it would cache the wrong set in `built[creatureId]` (keyed by id only) for the rest of the session.
2. `Moves.warm` sets `warming[pk] = true` and never clears it when a build errors, so that (bt, id) can never warm again.
3. `warmBt[cid] = warmBt[cid] or bt`: the first body type seen for an id wins for the session.
4. `BossMoves.initState` defaults a missing `BodyType` to 2 (squat) for any creature.

### Patch: always the creature's own body type; one warning, never an error
**`src/ReplicatedStorage/Shared/Moves/init.lua`** (Skin is a Shared sibling that requires only Config and TestHooks, no cycle; lazy so
edit-mode checks that load Moves alone still work):

```lua
-- after `local built = {}` add:
-- MOVES-TAILED-1: the body type is the creature's own (its skin row), never the caller's guess. A caller that asks with another
-- type (a model cloned from another creature's template: REL-MODEL-1) gets the row's type and ONE warning per (id, asked type).
local skinMod = nil
local function ownBodyType(creatureId: string?): number?
	if type(creatureId) ~= "string" then
		return nil
	end
	if skinMod == nil then
		local ok, m = pcall(require, script.Parent.Skin)
		skinMod = if ok then m else false
	end
	if not skinMod then
		return nil
	end
	local ok, row = pcall(skinMod.creature, creatureId)
	return if ok and type(row) == "table" and type(row.bodyType) == "number" then row.bodyType else nil
end
local mismatchWarned = {}
Moves.mismatches = 0 -- for checks
local function trueType(bodyType: number, creatureId: string?): number
	local own = ownBodyType(creatureId)
	if own and own ~= bodyType then
		local k = tostring(creatureId) .. ":" .. tostring(bodyType)
		Moves.mismatches += 1
		if not mismatchWarned[k] then
			mismatchWarned[k] = true
			warn(("[HFB] Moves: %s asked as body type %s, is %d: using %d"):format(tostring(creatureId), tostring(bodyType), own, own))
		end
		return own
	end
	return bodyType
end
Moves.trueType = trueType
```

`Moves.get`, first line of the body:
```lua
-- before
function Moves.get(bodyType: number, creatureId: string?, step: (() -> ())?)
	local name = BODY_TYPE_MODULES[bodyType]
-- after
function Moves.get(bodyType: number, creatureId: string?, step: (() -> ())?)
	bodyType = trueType(bodyType, creatureId)
	local name = BODY_TYPE_MODULES[bodyType]
```

`Moves.resolve`, first line of the body:
```lua
-- before
	local pk = creatureId and (tostring(bodyType) .. ":" .. creatureId)
-- after
	bodyType = trueType(bodyType, creatureId)
	local pk = creatureId and (tostring(bodyType) .. ":" .. creatureId)
```

`Moves.warm` (correct the type; a failed build clears its flag and warns once instead of throwing):
```lua
-- before
	local pk = tostring(bodyType) .. ":" .. creatureId
	if prebuilt[pk] or warming[pk] then
		return
	end
	warming[pk] = true
	...
	warming[pk] = nil
end
-- after
	bodyType = trueType(bodyType, creatureId)
	local pk = tostring(bodyType) .. ":" .. creatureId
	if prebuilt[pk] or warming[pk] then
		return
	end
	warming[pk] = true
	local ok, err = pcall(function()
		local function step()
			task.wait()
		end
		Moves.get(bodyType, creatureId, step)
		task.wait()
		Moves.sig(creatureId, bodyType, step)
		task.wait()
		prebuilt[pk] = true
		for _, n in ipairs(Moves.DERIVED) do
			Moves.resolve(bodyType, creatureId, n)
			task.wait()
		end
		for _, n in ipairs(Moves.NAMES) do
			Moves.resolve(bodyType, creatureId, n)
			task.wait()
		end
	end)
	warming[pk] = nil
	if not ok then
		prebuilt[pk] = nil
		warn(("[HFB] Moves.warm %s (body %d) failed: %s"):format(creatureId, bodyType, tostring(err)))
	end
end
```
(`Moves.isWarm` keeps its signature; add `bodyType = trueType(bodyType, creatureId)` as its first line so `whenWarm` asks the same key.)

**`Controllers/BossMoves.lua` `initState`** (the state's type is the true one too, so `Settings.cycleLength(st.bodyType, ...)` and
every `Moves.resolve(st.bodyType, ...)` agree):
```lua
-- before
		bodyType = model:GetAttribute("BodyType") or 2,
-- after
		bodyType = Moves.trueType(model:GetAttribute("BodyType") or 2, model:GetAttribute("CreatureId")),
```
(BossMoves already requires Shared.Moves.) `BossVisuals` warm worker needs no change once `Moves.warm` corrects the type.

### Check row (edit mode; add to `studio/checks/RelModelEdit.lua` as M5, or a new `MovesBodyType.lua`)
```lua
-- M5 MOVES-TAILED-1: (a) every world template's BodyType equals its skin row's; (b) a wrong type asked never errors, warns once, and
-- builds the row's set; (c) a failed warm can warm again.
local Moves = require(game.ReplicatedStorage.Shared.Moves)
local Skin = require(game.ReplicatedStorage.Shared.Skin)
local CS = game:GetService("CollectionService")
local badA, badB = {}, {}
for _, m in ipairs(CS:GetTagged("HFB_Boss")) do
	local id = m:GetAttribute("CreatureId")
	local row = type(id) == "string" and Skin.creature(id)
	if row and not row.standIn and m:GetAttribute("BodyType") ~= row.bodyType then
		table.insert(badA, id .. "=" .. tostring(m:GetAttribute("BodyType")) .. "/" .. tostring(row.bodyType))
	end
end
local before = Moves.mismatches
for _, id in ipairs({ "z4_t1", "z4_t2", "z4_t4", "z2_t4", "z5_t2", "z5_t6", "z6_t4" }) do
	for _, wrong in ipairs({ 1, 2, 3, 5 }) do
		local ok, e = pcall(function()
			local set = Moves.get(wrong, id)
			assert(set and set.guard, "no guard")
			assert(Moves.resolve(wrong, id, "attack"), "no attack")
			Moves.warm(wrong, id)
		end)
		if not ok then table.insert(badB, id .. "@" .. wrong .. ": " .. tostring(e)) end
	end
end
check("M5a world BodyType = skin row for every creature", #badA == 0, table.concat(badA, "; "))
check("M5b a wrong body type builds the row's set, no error", #badB == 0, table.concat(badB, "; "):sub(1, 600))
check("M5c mismatches counted", Moves.mismatches > before, Moves.mismatches - before)
```
Run it on the OLD `Moves/init.lua` first: M5b must fail with the live `tailed:131` text; then on the new one: 3 / 3.

### Needs Studio / live to confirm
Studio: M5 on old and new code; `RelModelEdit` R1-R3, M1-M4 still 8 / 8. Live: the error report filtered to versions >= V963 should
show no `Moves.tailed:131`; after this patch any remaining mismatch shows as `[HFB] Moves: <id> asked as body type ...` (a warning that
names the id, the asked type and the real one) instead of a failed loop.

---

## 3. SND-404: server "Failed to load sound: Request asset was not found" x14 since V773

### What the code says (proven)
- **No server code makes a Sound.** `src/ServerScriptService` and `Shared` contain no `Instance.new("Sound")`, no `SoundId`, no
  `:Play()`, no `PreloadAsync` (grep, HEAD + working tree). Every Sound in `src/` is client-made (`ReplicatedFirst/Music.client`,
  `Controllers/Audio` x4, `Controllers/Watchers`) and never replicates to the server.
- **No world build script in `studio/` makes a Sound** (`Build*`, `Setup*`, `Seat*`, `Remove*`: no `"Sound"`, no `SoundId`).
- **Skin ids:** all 124 ids in `Skins/brickbrawl/Sounds.lua` appear in `team/assets.md`; no literal 0; every client maker goes through
  `Skin.assetUrl`, which returns nil for 0 / non-integers (the 0-guard exists). Those are client loads anyway, and "Request asset was
  not found" is not the permission message the client errors gave (`asset-permissions-audit.md`).
- 14 hits in 28 days is about the number of **server starts** in that time, not of players or plays (115 users, ~529 fights).

### Ranked hypotheses
1. **A Sound instance saved in the place file** (most likely). A server loads the content of Sounds that are in its DataModel at
   start; a deleted or never-existing id logs this once per server. Where it could have come from, since V773:
   a) an edit-mode check that drove `Controllers/Audio` or `Music` in edit mode and stopped before its cleanup: `AudioM4`
   (counts `bed_` Sounds under `SoundService`), `AudioM7` (`HFB_Audio` folder in Workspace, `HFB_*` SoundGroups in SoundService;
   cleanup at its lines 289-291 only runs if the check reaches the end), `Assets.lua` / `PermProbe.lua` (Sound made then destroyed:
   same risk on an error between);
   b) a Creator Store or Toolbox model inserted by hand or by the MCP `insert_model` (props often carry a Sound child, sometimes with a
   since-deleted id);
   c) a Sound under `StarterPlayer`, `StarterGui`, `ReplicatedStorage` or a template in `ServerStorage` (e.g. `KitScratch`, glove or
   pet templates) left from an import.
   Proof: the scan below finds a Sound whose id answers Failure / "not found" to `GetProductInfo`.
2. **A retired id still on a saved Sound.** The ids marked UNUSED in `assets.md` (`step_b1_1` 90090231629007, `titan_step_1`
   72512124092588, `step_b2_1` 98158422461394, REL-AUDIO-1) and any take swapped since V773 are candidates if one was archived; only
   matters if 1 finds a Sound carrying one. Proof: the same scan.
3. **Something the server loads per player** (an avatar item with a Sound, a Tool). Would scale with joins, not server starts
   (14 vs 115 users argues against). Proof: the error report's row detail (place version, count per server) and the scan finding nothing.

### Fastest proof (manager or main session, no Studio)
Creator Dashboard > Monitoring > Error report > the "Failed to load sound" server row: its detail line normally ends with the
`rbxassetid://<id>`. With the id, the fix is one search in the place for that id.

### Studio snippet for the fixer (edit mode, Studio MCP `run_code`, under the `studio` lock; read-only, changes nothing)
```lua
-- SND-404 probe: every Sound / AudioPlayer in the place (all services), its id, and whether that id exists.
local MarketplaceService = game:GetService("MarketplaceService")
local ContentProvider = game:GetService("ContentProvider")
local roots = { workspace, game:GetService("ReplicatedStorage"), game:GetService("ReplicatedFirst"), game:GetService("ServerStorage"),
	game:GetService("ServerScriptService"), game:GetService("StarterPlayer"), game:GetService("StarterGui"), game:GetService("StarterPack"),
	game:GetService("SoundService"), game:GetService("Lighting"), game:GetService("Teams"), game:GetService("Chat") }
local byId, out = {}, {}
for _, root in ipairs(roots) do
	for _, d in ipairs(root:GetDescendants()) do
		local id
		if d:IsA("Sound") then id = d.SoundId elseif d:IsA("AudioPlayer") then id = d.AssetId end
		if id ~= nil then
			local n = tonumber(string.match(id, "%d+") or "")
			local key = n and tostring(n) or ("raw:" .. id)
			byId[key] = byId[key] or {}
			table.insert(byId[key], d:GetFullName())
		end
	end
end
for key, where in pairs(byId) do
	local n = tonumber(key)
	local info, why = "-", "-"
	if n and n > 0 then
		local ok, r = pcall(MarketplaceService.GetProductInfo, MarketplaceService, n, Enum.InfoType.Asset)
		info = if ok then ("%s type=%s creator=%s"):format(tostring(r.Name), tostring(r.AssetTypeId), tostring(r.Creator and r.Creator.Name))
			else ("INFO FAIL " .. tostring(r))
		local s = Instance.new("Sound")
		s.SoundId = "rbxassetid://" .. n
		ContentProvider:PreloadAsync({ s }, function(_, status) why = tostring(status) end)
		s:Destroy()
	else
		why = "EMPTY/ZERO/NOT NUMERIC"
	end
	table.insert(out, ("%s | %s | preload %s | %d x | %s"):format(key, info, why, #where, table.concat(where, ", "):sub(1, 300)))
end
table.sort(out)
print(("SND-404: %d distinct ids on %d roots"):format(#out, #roots))
for _, l in ipairs(out) do print(l) end
```
Read: any line with `INFO FAIL`, `preload Enum.AssetFetchStatus.Failure` or `EMPTY/ZERO` is a candidate; a line whose path is not a
`Skins` id the team wired (Studio sessions are owner context, so a permission-only problem will still show Success; "not found" will
not). Expected healthy result: **0 lines** (the game makes every Sound at runtime on the client). Any Sound found in the place is a
leftover: delete it (not an id swap), save, and publish with the next save.

### Patch
- If the probe finds leftovers: delete them in edit mode, then add to `studio/CheckPlace.lua` a row "no Sound / AudioPlayer saved in the
  place outside the allowed list (none today)", so a check that dies before its cleanup cannot ship one again.
- If it finds nothing and the dashboard id is a Skin id: swap that id in `Skins/brickbrawl/Sounds.lua` for its take in `assets.md`
  (and mark the dead one in `assets.md`).
- Edit-mode audio checks (`AudioM4`, `AudioM7`): wrap the body in `pcall` and run the cleanup in all cases (recommendation for the
  check owner; `studio/` not edited here).

### Needs Studio / live to confirm
Studio: the probe (owner context). Live: the error report row's id, and after the publish no new "Failed to load sound" from servers.
