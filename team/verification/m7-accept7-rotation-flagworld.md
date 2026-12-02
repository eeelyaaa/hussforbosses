# M7 W2: ACCEPT-7, the day-7 rotation, Systems/FlagWorld (scripterD-m7w2, opus, 2026-12-02)

Brief `requirements/m7-w2-common.md`; contract `requirements/m7-contract.md` sections 2, 3, 4, 5, 8; spec `roadmap/m7-spec.md` 2.1. Game repo
only. Not saved, not published, nothing committed. TEAM CALLs M7-D-1..5 in `decisions.md`.

## What changed
| File | Change |
|---|---|
| `Shared/Ids.lua` | ACCEPT-7: `ZONES_ALL {1..7}`, `ZONE_MAX`, `SECOND_TIERS {[7] = {1..4}}`, `creature(z, t, k?)` (k 2 = `z7_t2b`), `parseCreature` zone 1..7 + the `b` form (third value 2 only for it), `isSecondTier`, `tierCreatures`, `portraitKey` (`portraitZ7T2b`), `parseRoamer` zones 1..7 (still only `z1_giant`), `CREATURES_Z7` (ten), `rollable(n)`. `ZONES` / `CREATURES` / `ROLLABLE` / `ALL_CREATURES` unchanged. `DAY7_GIVES`. W2 owner lines: `EVENT_ANNOUNCES += underdog`, `NOTICES += zoneReady`. `BAGS` untouched (bag 7 held) |
| `Data/Schema.lua` | `isCreature` gains the `b` pattern (only where `Ids.SECOND_TIERS` has the tier, zone within `LIMITS.zones`) |
| `Config/Data.lua` | `LIMITS.zones = 7` |
| `Systems/Rewards.lua` | The rotation (flag DAY7_ROTATION): `rotationOn`, `day7Active`, `day7Weeks` (HFB_Day7Week), `holds`, `ownsSpecial`, `day7Of` (pure: new / star / back / full), card 7 + `special`, `give`, `stars` (`full` = kind `boss`, the Epic of the best zone); claim recomputes on the view and again on the copy inside the ONE write (else `stale` + new quote); a star settles the special's pads at the old rate first; Result + `special/give/stars`; State + `nextSpecial` / `nextOwned`; State re-sent on crate / specials changes while on. Off = M6 exactly |
| `Systems/FlagWorld.lua` (new) | `ServerStorage.FlagWorld.<FLAG>` pieces moved (same instances) to `Workspace.FlagWorld.<FLAG>` while shown, back while not; `UNLESS { ZONE7_TEASE = { ZONE7 } }`; Configuration directives (Tag + copied attributes, or Hide) applied and undone exactly; BagSway root defaults to `Skyline.BigBag`; `Workspace.FlagWorld` exists only while something is shown; problems printed once |
| `Shared/Net.lua` | M7 block: Rewards Quote / Result / State growth; the contract's W2 docs for Carry.State stack, Offline.Summary, Shop.OfferSeen / Buy `offer`, Profile.Notice `zoneReady` |
| `Shared/TestHooks.lua`, `team/test-hooks.md` | W2 hooks from contract 8: ZoneReadyReset, UnderdogGap, OfferForce, OfferReset (scripter C), Day7Week (mine), CarryLimit (scripter E) |
| `studio/checks/Accept7.lua`, `Rotation.lua`, `FlagWorld.lua`, `W2DInstall.lua` (new) | the checks below |
| `studio/checks/SaveV6.lua` (Z4-Z6, R1), `Saving.lua` (a: bad zone = LIMITS + 1), `Rewards.lua` (phase f runs with DAY7_ROTATION off: it is the M6 rule) | rows rebased on the shipped 7 |

## Checks (Studio MCP, lock `scripterD-m7w2`, 2026-12-02)
DevSync of `src/` (253 files). Every play call on the stand-in (`HFB_SaveOff` + `HFB_AgentGuard` set last, read back `true true` before each Play).
Installed with Gate `install` + `checks/W2DInstall.lua`.

| Check | Mode | Result |
|---|---|---|
| Accept7 (A Ids 11, B save 6, C stand-in sessions 6 incl. v5 migrate and a refused z7_t5b, D shows / pays nothing 4) | edit | **29 / 0** |
| Accept7 play: a stand-in record rewritten with z7_t6 on spot 1, z7_t2b in the crate, both books, zones 1 + 7; rejoin | play | **11 / 0**: live, every entry kept, Base.State spot income 0, no Skin row / template (nothing drawn), B and day-7 zone stay 6, no errors |
| Rotation (R1-R8) | play | **22 / 0** (first run 20/2: R8 precondition, and leftover builder attributes `HFB_World*Log` in the place, cleared) |
| FlagWorld (W1-W6, the builder's real folders) | play | **14 / 0** (first run 13/1: a nil old attribute was not restored; fixed) |
| SaveV6 / SaveV7 / ContractM7 / Features | edit | 49/0 (book worst case now 50 entries) / 23/0 / 28/0 / 14/0 |
| Saving a / b / c / d / e | play | **60/0** (59/1 before the rebase: `{ 7 }` was the "bad zone") / 20/0 / 24/0 / 47/0 / 14/0 |
| MigrateV3/savingC | play | 9/0 |
| Rewards a / b / c / d / e / f | play | 36/0 / 16/0 / 32/0 / 18/0 / 12/0 / 28/0 |
| FlagsOffM7 (26 Live-off flags off from server start) | play | **10/0**; plus, same flags: no `Workspace.FlagWorld`, tube and cracks in ServerStorage, Big Bag not tagged, Rewards State / card 7 carry no rotation field |
| `tools/gate_scans.py` / `check_guard.py` / `check_features.py` / `check_skin.py` | repo | 7 of 7 / 334, 0 without / 29 flags 0 problems / 0 hits |

Left: Studio in edit mode, Workspace attributes `HussForBosses` only, Gate cleanup run (no TmpChecks, no probe, no `Workspace.FlagWorld`),
lock released. Not run: MigrateV3 other phases (only `savingC` is in GateData).

## Lines for other owners
- **gui-designer A (`Ui/Rewards.lua`, NEXT WEEK card)**: with DAY7_ROTATION on, `Rewards.State.nextSpecial` nil = silhouette + COMING SOON
  (today: Champ Roo alone); an id with `nextOwned == false` = that creature's silhouette + "???"; `nextOwned == true` = shown. Card 7:
  `cards[7].give` new / star / back / full, `stars` after the claim, `special` = this week's id; `full` comes as kind `boss` (+ tier 4,
  creatureId the Epic). Result carries the same three. Words needed in Names (both skins): e.g. "+1 STAR", "BACK!", "COMING SOON", "???".
- **builder**: nothing required (BagSway root defaults to `Skyline.BigBag`). Optional: `sway:SetAttribute("Root", "Skyline.BigBag")`.
- **scripter C / E**: their hooks and `underdog` / `zoneReady` ids are in; no lines received from them yet in an evidence file.
- **qa-exploit-reviewer**: new server paths to read: `Rewards.claimDaily` rotation branch, `Systems/FlagWorld`.

## Known, not done
- Controllers/Sway forgets a part when its tag is removed without restoring its CFrame: a Studio flag flip mid-swing leaves the Big Bag
  tilted on that client until rejoin. Live flags never flip at runtime. Animator / builder's file.
- A rollback-only case: a zone 7 boss on a spot in today's game shows an empty pad (no model; Base.State income 0). Unreachable while
  ZONE7 has never been on for Live.
- Analytics has no `give` field on DailyClaimed (Config/Analytics is scripter C's this wave); suggest `give` when the rotation ships.

## On-screen checks owed (main session; UNVERIFIED)
1. Phone 874x402 and desktop, `HFB_Flag_ZONE7 = "off"` set before Play: zone 6's end wall shows the cracks and glow, three bricks on the
   floor, the Big Bag sways; with no override (ZONE7 on in Studio) the wall is the M6 wall and the bag hangs still.
2. Any size: the hub meter tube stands at (244, 174) with HUSS_METER on; with `HFB_Flag_HUSS_METER = "off"` before Play, no tube.
3. Rewards screen, day 7 with a Roo owned (`HFB_DailyDay` + a stand-in at nextIndex 7): the card reads as a star, not a second Roo
   (gui A's card, once built).
