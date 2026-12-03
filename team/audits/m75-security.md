# M75-SEC: security read of M7.5 (qa-exploit-reviewer, opus, 2026-12-02 night)

Scope: every `src/` change since commit `f198e22` (`git diff f198e22 --stat -- src`: 60 files, plus untracked
`Systems/RedPanda.lua`, `Controllers/Stampede.lua`, `Controllers/PandaMoves.lua`, `Ui/Stampede.lua`, `Shared/Moves/_z7|_geo7|sig/*`),
and `Systems/FlagWorld.lua` (unchanged since f198e22 but in scope). **Read from code only**: no Studio turn (another agent held
`studio` all night, per `requirements/m75-w2-common.md`). Nothing here was run; each finding says how it was established.
Checklists: `roblox-security`, `roblox-networking`, the qa-exploit-reviewer playbook. `src/` was not edited (the merge scripter owns it).

**Result: 0 CRITICAL, 0 HIGH, 1 MEDIUM, 3 LOW, 3 INFO.** The plan row's bar ("No CRITICAL or HIGH open; each finding with an owner")
is met. No new remote, no payload change except `Zones.Clock.offset` (s2c), no new saved field, save still v7.

## Findings

### M1 (MEDIUM) A place saved with a flag's world shown ships it: FlagWorld never pulls it back on a fresh server
- **Where:** `src/ServerScriptService/Systems/FlagWorld.lua` 277-285 (`apply`: a new server's `rec` is `{ shown = false }`, so
  `want == rec.shown` returns before `hide()` runs) and 386-394 (`start` has no reconcile).
- **Path (read from code):** `studio/checks/WorldZ7.lua` (and any edit-mode check that flips `HFB_Flag_ZONE7`) calls
  `FlagWorld.apply` in EDIT mode: zone 7's pieces go to `Workspace.FlagWorld.ZONE7` and the `EndWallHide` / `EndGuardHide` parts go to
  `ServerStorage.FlagWorld._held.ZONE7`. If that check stops half way (an error, an MCP timeout near 60 s, a lock lost mid-call) and the
  place is then saved (the main session saves the place for every bug-fix build), a Live server starts with `ZONE7` off, `apply`
  sees nothing to change, and every player gets: the zone 7 room, gate and hero pieces, **`Z7Templates` (the ten unreleased creature
  models, replicated to every client)**, and a hole where the zone 6 end wall was (those parts sit in ServerStorage with no record to
  restore them). Not a client exploit; a leak of unreleased content and a broken released world from one bad save. The server side stays
  safe (hazard 7, roam box and roll all check `Zones.isLive`), so nothing is earned from it.
- **Smallest fix (owner: scripter, merge; then orchestrator for the release check):**
  1. In `FlagWorld.start()`, before `FlagWorld.refresh()`:
     ```lua
     -- M75-SEC M1: a place saved with a flag's world shown must not ship it. Put every shown piece back in ServerStorage before the
     -- first apply; released parts a Hide directive took out cannot be restored without the record: say so loudly.
     local wsRoot = workspace:FindFirstChild(FlagWorld.STORE)
     if wsRoot then
     	for _, f in ipairs(wsRoot:GetChildren()) do
     		local back = folderIn(folderIn(ServerStorage, FlagWorld.STORE), f.Name)
     		for _, c in ipairs(f:GetChildren()) do
     			c.Parent = back
     		end
     	end
     	wsRoot:Destroy()
     	warn("[HFB] FlagWorld: the place was saved with Workspace." .. FlagWorld.STORE .. " shown; pieces put back in ServerStorage")
     end
     local s0 = store()
     local held0 = s0 and s0:FindFirstChild(FlagWorld.HELD)
     if held0 and #held0:GetDescendants() > 0 then
     	warn("[HFB] FlagWorld: the place was saved with released parts held (" .. held0:GetFullName() .. "): the world is missing them")
     end
     ```
  2. `release-readiness.md`, "Bug-fix builds", before Save: an edit-mode line that FAILS unless `workspace:FindFirstChild("FlagWorld") == nil`
     and `ServerStorage.FlagWorld:FindFirstChild("_held") == nil` (add it to `studio/checks/FlagsOffM7.lua` or a pre-save check).

### L1 (LOW, ZONE7 on only) The Stampede's start reads the client-owned root position, not the fight's zone
- **Where:** `Systems/Carry.lua` 238-248 (`inStampedeRoom` reads `Bag.root(player).Position`), 252-262 (the start rule), 969
  (`Fight.onEnd` calls `Carry.begin` with no zone).
- **Path (read from code):** an exploiter wins any fight (say a zone 6 boss) and, while the fight runs, CFrames their own character into
  zone 7's room (1466..1636 Z); a non-carrier's position is not speed-checked, and `Fight` only places them at the start. At the win the
  carry starts with the pack: walk x1.25 for the trip home and the larger hazard tolerance (L2). Small gain, and only once `ZONE7` is live.
- **Fix (owner: scripter, merge; file owner M75-HZ):** pass the fight's zone and require it.
  `Carry.lua` 969: `Carry.begin(player, f.creatureId, { variant = (f :: any).variant, fightZone = (Ids.parseRoamer(f.padId)) })`;
  `Carry.lua` 638: `stampedeOnNewCarry(player, origin, o.fightZone)`; in `stampedeOnNewCarry(player, origin, fightZone)` add
  `or fightZone ~= #Config.Zones.Z7.ZONE_MIX` to the early-return condition (keep the room check). A Titan in zone 7 is a zone 7 roamer,
  so it still counts.

### L2 (LOW, design; M75-HZ-4) The pack makes its own carrier harder to stomp, and at 80 studs/s immune to hazard 7
- **Where:** `Systems/Hazards.lua` 181 (`toleranceFor(Carry.speed(player))`), `Config/Hazards.lua` 46-51.
- **Is it an exploit?** No. `Carry.speed` is server state (Boosts providers, the pass cache); no server code reads the `Stampede` or
  `CarrySpeed` attributes (grep: the only server `GetAttribute` of them is Carry 253, clearing `StampedeLostAt`), and a client's own
  attribute writes do not replicate. So the immunity is reachable only by legit speed (walk 60 + Rocket Duck + the pack), as it already is
  for the ice block and the anchor at 75. **But** the pack raises the tolerance it is meant to be risked against: 27 -> 45 studs/s cuts a
  print's hit area 56 -> 19 sq studs, and a top player never sees PACK LOST, so the +0.25 carryShare / x1.25 walk is free for them.
- **Fix (owner: game-designer decides in W3's friction pass; scripter patches):** cap hazard 7's tolerance:
  `Config/Hazards.lua` STOMP: add `tol_max = 3`; `Systems/Hazards.lua` 181:
  ```lua
  local tol = Config.Hazards.toleranceFor(Carry.speed(player))
  if id == STOMP_ID then
  	tol = math.min(tol, Config.Hazards.STOMP.tol_max or math.huge) -- M75-SEC L2: the pack cannot make its carrier unstompable
  end
  hit, vol = SharedHazards.hitsId(id, track, pos, t, tol)
  ```
  (Or compute the tolerance from the speed without the `stampede` provider.) Re-run `Stomp` / `StompPlay` / `Stampede*` after.

### L3 (LOW) A carried special sells without `sure`: the server's confirm covers the placed sale only
- **Where:** `Systems/Base.lua` 596-638 (`trySell`, no `precious` / `sure` test), 873-878 (routing), client `Ui/Confirm.lua` 126
  (`send("Base", "Sell", {})`).
- **Path:** a modified or buggy client sells a carried Champ Roo / giant / panda with one `Base.Sell {}`. Only the player's own loss (the
  client's hold-to-sell covers every honest sale, REL-SELL-1), so not an exploit; but the brief for this read asked that the server refuse a
  special's sale without the confirm, and the carried path does not.
- **Fix (owner: scripter, merge):** client `Ui/Confirm.lua` 126: `send("Base", "Sell", { sure = true })`; server 877:
  `Base.trySell(player, payload.sure)`; `trySell(player: Player, sure: any)` after the `notCarrying` test:
  `if Ids.isSpecial(c.creatureId) and sure ~= true then return result(player, "sell", "confirm") end`.
  Ship the client and server lines in one sync.

### INFO
- **I1 Unreleased data in ReplicatedStorage.** Zone 7 names, `Moves/sig/z7_*`, `Moves/_z7`, `Skins/*/Models` rows, `Config.Zones.Z7`,
  `sp_scrap` rows replicate to every client with the flags off (contract 1.1: "skin rows are inert data"). A dataminer can read the
  names and numbers; no gameplay effect. The models themselves stay in ServerStorage (`SetupBosses` builds `Z7Templates` there) unless M1.
- **I2 `NameBoards._powerFor`** is a client-local test seam; it can only change what that client draws. Fine.
- **I3 Hit test vs a jump.** The stomp box is 6 studs tall from the lane; a jump lifts the feet above it for about 0.3 s of the 0.5 s
  down window, so a well-timed jump can shave a hit. Same shared body test as every hazard; skill, not an exploit. For the playtest.

## Checked and clean (read from code)
- **Zone 7 switch.** Every server site that took a zone number now uses `Config.Zones.isLive` / `count()`: `Events.titanZone`,
  `rushZone`, the two EventStart hook args (Studio), `Roam.spawnSpare`, `Roam.spawnTitan`, `readWorld` (boxes need Workspace AND
  `isLive`; blocks need Workspace), `spawnAll` loops to `count()`, `Zones.crossing/crossingHome`, `onSetZonesBeaten` (Studio hook),
  `Income.bestZone`, `Income.baseOf` (clamp + the home-zone gate: a z7 creature earns nil with the flag off), `Rewards.highestZone`,
  `day7Of`, `cards`, `Upgrades.specialPriceZone/specialLevelCap`, `ZoneGoals`. `Zones.pickTier/mixRow/oddsRow` read the switch's rows
  (row 7 nil while off). The POWER/INCOME merge is inert off: nothing creates a z7 id (no roamer, roll, spin, grant); `Carry.begin`'s
  `POWER[id] ~= nil` gate now admits z7 ids, but only the GrantBoss hook (Studio) can pass one. Studio and Live stores are separate by
  `Config.Env`, so a Studio-made z7 record never reaches Live.
- **No c2s remote takes a zone, tier or creature id except `Spin` (zone 1..6, KEPT by policy).** `Fight.Start` takes a roamer id that
  must exist (`Zones.pad`); zone 7 roamers exist only at `count() == 7`. Spin byte for byte untouched (`Systems/Spin.lua` 79).
- **Big Stomp.** Server timing only (`Zones.now()`); registered only while the model is in Workspace AND `isLive(7)`, re-checked on
  `AncestryChanged` and a flag flip; the ServerStorage copy is watched, never tracked. `StompForce` through `TestHooks.get` (nil outside
  Studio). Same drop / push / cooldown / one HazardHit as hazards 1..6. The per-id `force` override is a local of `step()`; no state leaks.
- **The Stampede.** Started only in `Carry.begin` for a NEW fight carry with `ZONE7` on (flag read first, so off writes nothing but the
  clearing of a stale `StampedeLostAt`). Ends in `drop` (hazard = lost, the button = ended), `lose`, the last `take`, a wipe, a flag-off flip,
  and `PlayerRemoving`. Never restarts on a push or a re-grab (`tryGrab` rebuilds the stack without it). Provider answers nil unless the
  server table says on AND the flag is on. The movement check (`checkMove`, step + window) reads the same `Carry.speed`, so 45 / 56.25 /
  80 pass and nothing above `walk.max` 80 does. A client cannot forge `Stampede` / `StampedeLostAt` / `CarrySpeed`: the server never reads
  them, and client attribute writes do not replicate.
- **Red panda runner.** No remote, nothing saved, no profile field. Runs only with `RED_PANDA` on, a live profile (`Session.isSaving`:
  live, saving, not leaving), the owner on their own plot, a panda placed and not carried. One timer per PLAYER (two pandas change
  nothing), one run per interval (`busy` + the timer reset at the run's start), `PandaEvery` Studio-only. After the 0.6 s dash it re-checks
  everything and that the same uid is still on that spot (sell, pick up, crate, rebirth, swap -> abort). `Income.collect` settles and zeroes
  the pad inside one synchronous `Session.mutate`, so a walk-over or the Auto Collect pass in the same window pays only what filled since:
  no double pay. A leaving player fails `isSaving` (and `mutate` refuses). Waits on the offline summary. Stats lists are capped (100 / 50).
  `Ids.SPECIALS` now holds `sp_scrap` always, but the only server reader that grants from it (`Rewards` 169) also requires the flag;
  `ALL_CREATURES` / `isOwnable` have no server reader.
- **Bag 7.** The tier is visual only (`BagTier` plot attribute + `Bag.State.tier`); no rule reads it. Server `Bag.TIER` defaults to
  `Bag.tierMax()` = 6 with `BAG7` off; `BagSwap` clamps a stale 7 to `tierMax()`. No client value read.
- **Rebirth 2M.** `Systems/Rebirth` reads `Config.Rebirth.REQUIRED[rebirths + 1]` live (2e6); no cached 1M on the server (grep). The
  client fallbacks (`Ui/Rebirth`, `Tutorial`) say 2e6; `Migrations`' frozen `V6_REBIRTH_REQUIRED` is the old v6 table, used only to raise
  `powerBest` on migration (unchanged).
- **Board Power.** `Stat_power` is written only by `Data/Session` (server, line 157) on the Player; a client cannot change what others see.
- **Clock M75-CLK-1.** `Zones.clockOffset()` = `TestHooks.get("ClockOffset")`, nil outside Studio, so `offset` = 0 on Live; the client
  takes the sent number (finite, < 1e7) and only for its own drawing. No server rule reads a client clock.
- **Special sale (placed).** `Base.precious` now `Ids.isSpecial` (all three); `trySellPlaced` refuses without `sure == true`; the
  client's test matches. (Carried: L3.)
- **Test hooks.** New ones `StompForce`, `PandaEvery` read through `TestHooks.get` (nil outside Studio); no direct `HFB_` attribute read
  in the new code (grep of added lines and the four new files). New client code calls no remote (no `FireServer` / `InvokeServer`);
  `PandaBusy` / `StampedePack` attributes are on client-local models.
- **Save.** `src/ServerScriptService/Data` unchanged since f198e22; `Schema.VERSION = 7`. In-session state only (`stampedes`, panda
  timers). `Schema.isCreature`'s `b` form (shipped, ACCEPT-7): length <= 12, `^z([1-9]%d?)_t([1-9])b$`, zone <= `LIMITS.zones`,
  `Ids.isSecondTier` (zone 7 tiers 1..4 only): `z6_t1b`, `z7_t5b`, `z07_t1`, `z7_t4bb` are refused.

## Not reviewed
- Client-only look code (Audio, Feel, NameBoards layout, Ui screens, PandaMoves, Stampede controller) beyond remote calls and attribute
  writes. `studio/` build and check scripts beyond what M1 needs. Performance of the panda loop (0.25 s poll over all players: cheap).
- Nothing was run: every "clean" above is a code read.

## Published-only / two-device checks (for the producer's checklist)
1. Live build, phone: walk to the lane's end: the zone 6 end wall is whole, no gate 7, no zone 7 room or creature anywhere (M1).
2. Live build, server console (F9, owner): `game.Players.<you>:GetAttributes()` while carrying home: no `Stampede`, `StampedeLostAt`,
   `PandaRun`; `workspace:FindFirstChild("FlagWorld")` holds only `ZONE7_TEASE` and `HUSS_METER`.
3. Live: Strength 31+ shows bag tier 6, not 7.
4. Live, two devices: each plot board shows its owner's Power and updates when they punch; neither device can change the other's.
5. Live, phone on a slow connection: hazards line up with their shadows from the first second after joining (offset 0).
6. Live: rebirth refused at 1.9M Power, allowed at 2M.
7. Live: selling a carried and a placed Champ Roo both need the hold.
8. After ZONE7's release (later gate): a stomp carrier at top speed CAN still be hit if L2 is taken; PACK LOST shows to the other device.
