# REL-MODEL-1: the wrong boss model after a rejoin (scripter-rejoin, Opus, 2026-12-01 late)

The manager, live version 841: "on my wifes playthrough... she left and rejoined the game. her cinder newt became a dragon, and other
things were different models and colors from what she had actually fought and caught... something going on with the models and what
is selected. fix this first." Later: "happens somewhere, idk where - like the shown one on the box is different than what it actually is."
Live error report (V841): "[HFB] Base: play failed: ReplicatedStorage.Shared.Moves.tailed:131: attempt to index nil with 'A'" x4 and
"BossVisuals: Moves.warm z4_t4: ReplicatedStorage.Shared.Moves.tailed:131: attempt to index nil with 'A'" x1.

## Root cause
A display bug on the client. The saves are right.

`Controllers/BossVisuals.templateFor` (before the fix) returned the creature's own template, ELSE the template of the same zone's
nearest tier:

```lua
-- The template for an id: its own, else (a model not imported yet) the template of the same zone nearest in tier.
local function templateFor(creatureId: string)
	local t = templates[creatureId]
	if t then return t end
	... for id, tpl in pairs(templates) do ... if z == zone then (nearest tier) ...
```

That was written at M2, when most creatures had no model. Since M6 every one of the 37 has its own model, so the fallback can only
ever draw the wrong creature. Templates are taken on the client from the 37 Persistent `Boss_<id>` world models (tag HFB_Boss), which
arrive after the join "soon after", before `Workspace.PersistentLoaded` (vault/roblox-docs/instance-streaming.md). Base.State (the
plot's placed bosses) can come first. So after a rejoin, a placed Cinder Newt (z5_t1) whose own model had not arrived yet was cloned
from Ember Drake (z5_t5, the dragon) if that one had, and `Controllers/Base` kept that clone until the boss's uid changed (it only
rebuilds on a new uid). Every model path goes through the same `makeModel` (placed, carried, dropped, another player's carry, roamers,
and `portraitModel` for every picture: boss panel, cards, rewards, reveals), so the same race could show a wrong creature anywhere: a
roamer drawn that way was also POOLED under the right creature's key and reused for the rest of the session ("happens somewhere").
The clone keeps the template's own BodyType attribute, so the moves were built for the wrong body: Frost Byte (z4_t4, biped) drawn
from Flurry Fox (z4_t3, tailed) is warmed as tailed, and `Moves/tailed.lua:131` reads `geo.guard.A`, which Frost Byte's geometry does
not have: exactly the live warnings. Same root cause.

The 15 s cap on the template watcher (`watch`) made it worse on a slow phone: a model that came whole later was never taken.

### The server holds one id end to end (read, and checked in play by RelModel S1-S5)
- roll: `Systems/Roam.arrive` sets `r.creatureId`; the wire entry carries it (`c`) on every new roll (`markDirty(id, true)`); the
  client drops and rebuilds a roamer when `c` changes (`BossVisuals.roamLeg`).
- fight: `Systems/Fight.beginRoamer` -> `f.creatureId = Roam.get(id).creatureId`; the roamer is held during the fight (no re-roll).
- win: `Fight.finish` -> `Zones.markBeaten` -> `Roam.markBeaten` returns `fightOf[player].creatureId` (the fought one).
- carry: `Carry` (line 569) `Carry.begin(player, f.creatureId, { variant = f.variant })`.
- place and save: `Base.tryPlace` -> `placeOp` writes `{ uid, creatureId = c.creatureId, ..., variant }` (save v7 shape).
- join: `Base.payload` sends `b.creatureId`; the client's level tag prints `N.creatures[data.creatureId]`: the pad said "Cinder Newt"
  over a dragon, which is how the player knew. **The save held the right id; no migration.**

## Fix (src/, game repo)
- `src/StarterPlayer/StarterPlayerScripts/Controllers/BossVisuals.lua`: `templateFor` returns only the id's own template (its base's
  for a stand-in), taking it on demand from the tagged world model; nil until it has arrived. `makeModel` and `portraitModel` use it
  (no more capture from a client clone). New `V.onTemplate(id, fn)` (fn runs once the template exists) and `V.templateId(id)` (checks).
  `capture` runs the waiters. The watcher waits 120 s (was 15).
- `src/StarterPlayer/StarterPlayerScripts/Controllers/Base.lua`: `showPlaced` with no model yet registers one waiter per spot and uid
  and draws the boss when ITS model arrives (still the same uid on that spot, not carried, nothing drawn there).
- Carry (head copy) and CarryOthers already retry every 0.25 s; roamers retry every tick; pictures fall back to the uploaded image or
  the silhouette (never another creature).
- Save schema unchanged (v7). Nothing server-side changed.

## Checks
- `studio/checks/RelModelEdit.lua` (edit mode, right after a sync): R1-R3 the join race (fail on the old code), W every id's world
  template, M1 make, M2 portraitModel, M4 Kit.Portrait by portrait key, M3 Moves.warm with the drawn model's BodyType, for all ids.
- `studio/checks/RelModel.lua` (play, TmpChecks via Gate install) + `studio/checks/RelModel.client.lua` (probe, installed by
  RelModelEdit with `Workspace.RelModelProbe = "install"`): S1-S5 the id end to end across a respawn as another creature and a
  leave + rejoin; C rows: every model the client draws is its own.

## Runs (2026-12-01 late, studio lock held by scripter-rejoin, Studio MCP, stand-in profile)
Place guard true, PlaceId 139279056607944. HFB_SaveOff and HFB_AgentGuard set as the last edit step and read back before every Play.

**Old code reproduces the bug** (BossVisuals.lua and Base.lua put back to HEAD 2e7f340, synced, RelModelEdit run fresh): 3 pass, 5 fail.
- R1 FAIL: Cinder Newt with Ember Drake loaded -> drawn with Body mesh 103282921017611 (Ember Drake's).
- R2 FAIL: Frost Byte with Flurry Fox loaded -> Body 85925832594434 (Flurry Fox's), BodyType 3 (tailed).
- R3 FAIL: no V.onTemplate.
- M1 FAIL for 31 of 38 ids: once any template of a zone is loaded, the old `makeModel` never takes the id's own model (it only looked
  for it when `templateFor` found nothing, and the fallback always finds something), so every other id of that zone drew a neighbour.
  This is how a whole plot came out as "all dragons" or "all gorillas": whichever model of the zone was taken first.
- M3 FAIL: `Moves.tailed:131: attempt to index nil with 'A'` for z2_t4, z4_t1, z4_t2, z4_t4, z5_t2, z5_t6, z6_t4: the live warning.
- (M2 and M4, the pictures, passed here only because portraitModel took the exact model from the world first in edit mode; in a live
  join race it used the same fallback.)

**New code** (synced, RelModelEdit run twice in a row): 8 pass, 0 fail both times (R1, R2, R3, W, M1, M2, M3, M4).

**Play** (Gate install, then `TmpChecks.StandIn` first in each call):
| Call | Pass | Fail |
|---|---|---|
| RelModel/a (new: S1-S5, C fight/carry/respawn/placed/rejoin) | 13 | 0 |
| Base/a | 39 | 0 |
| Base/b | 15 | 0 |
| Roam/a | 30 | 0 |
| Roam/b | 12 | 0 |
| Roam/c | 34 | 0 |
| E2E/all | 20 | 0 |
| RelCarry/v1 (the client draws the carry) | 12 | 0 |
| BossLock/a | 22 | 0 |
RelModel/a: fight on z1_roam1 forced to z1_t3 -> f.creatureId z1_t3; carry z1_t3; respawned as z1_t5 under the same id, carry still
z1_t3; placed, saved and Base.State z1_t3; after Leave + Rejoin saved and Base.State z1_t3, same uid; the client probe found every
drawn model its own at each step (6, 6, 7, 5, 1 models).
Not run: RelCarry a, b, c, v2-v4, d1, d2, s1-s6; BossLock/t; CarryVisible; E2EM5, E2EG3, E2EG5 (time). The change touches only the
client's model choice; the server is unchanged.

End state: probe and TmpChecks removed (Gate cleanup), Workspace attributes `HussForBosses` only, edit mode, lock released. The place
holds the synced fix (not saved; the main session saves).

## Join messages these controllers need (for scripter-upgstale's "client ready, resend")
- `Base.State` for every plot (Controllers/Base): a missed one leaves pads EMPTY (never wrong), and they fill on the next Base.State.
- `Zones.Roam` full set and `Zones.RoamBeaten` full (Controllers/Pads -> BossVisuals): a missed full set means roamers appear only as
  their next legs arrive.
- `Profile.Changed` power (Pads): only the ring and tag colours.
None of these chose the wrong model: the wrong models came from the template fallback above, not from a missing message.

## UNVERIFIED
- The real join race on a live server or a slow phone (Studio play sends the Persistent models at once, so the old bug never showed
  in play mode; it is reproduced in edit mode by hiding a model).
- Seen on screen: nothing yet (subagent; no computer use).
