# REL-UPG-3: Upgrades refused with the shop's text; full rows still selling (scripter-upgstale, opus, 2026-12-01)

The manager (live v841): "when my wife clicks upgrade it just says 'cash pack prices have been updated' and doesn't let her purchase ... steady
hands, extra hearts, strength multiplier, and few others ... also carry speed has a button to upgrade but its full. paid vault too".
Decision: `decisions.md` REL-UPG-3 (cause, fix, TEAM CALLs REL-UPG-3-1 and -2).

## Cause (confirmed)
The orchestrator's diagnosis holds, with one addition found in the code: why the State was missed. `Controllers/Audio` connects to
`Upgrades.State` (and `Bag.State`, `Profile.Changed`, `Boosts.State`) early in `Main.client`, and `Ui/Upgrades` connects later. An event
that reaches the client before any handler is connected is queued and handed over when a handler connects (docs:
create.roblox.com/docs/scripting/events/remote); the early handler took the join snapshot. `Training.sendState` sends only on a change, so
the panel never learned its levels (every track level 1): every buy `expect = 1` -> 'stale' with the real level -> the level was dropped
and `Toasts.reason('stale')` printed the shop's "Cash pack prices were refreshed." Full tracks were drawn at level 1, so they kept a button.
Not reproduced on the live client itself (needs the timing of a returning player on a real phone); reproduced in the panel by dropping
the State (check UpgradesStaleUi A).

## What changed (game repo `projects/huss-for-bosses`)
| File | Change |
|---|---|
| `src/StarterPlayer/StarterPlayerScripts/Ui/Upgrades.lua` | `onResult` keeps the server's level on ok/'stale'/'cap' and redraws (MAX at the cap); 'stale' toasts `upgradeStale`; `askState()` on open when no State or Bag.State (SPEED chip goes through `openAt` -> `open`); `S.haveState`; test seam `_resetAsk` |
| `src/ServerScriptService/Systems/Training.lua` | forced `sendState(player, true)` after 'stale' and 'cap'; `Training.requestState` (Upgrades.State c2s, cooldown 2 s, also sends Bag.State); stats `requests`, `requestsDropped` |
| `src/ServerScriptService/Systems/ClientReady.lua` (new) | the "client ready, resend" server: Profile.Ready -> begin / 15 states forced / done; held until join; cooldown 5 s; `register(key, fn)` |
| `src/StarterPlayer/StarterPlayerScripts/Controllers/ClientReady.lua` (new) | sends Profile.Ready last; sets `HFB_ClientReadyProgress` and `HFB_ClientReady` on the LocalPlayer; retries 8 s x 4; Studio-only TestReport `clientReady` on each done |
| `src/StarterPlayer/StarterPlayerScripts/Main.client.lua` | starts Controllers/ClientReady at the very end |
| `src/ReplicatedStorage/Shared/Net.lua` | small: `Upgrades.State` now both (c2s {} passive, rate 1); appended block `Profile.Ready` |
| `src/ServerScriptService/Data/Session.lua` | one line: `Session.resendProfile = sendAll` |
| `src/ReplicatedStorage/Shared/Config/Ready.lua` (new) | COOLDOWN_S 5, JOIN_SETTLE_S 0.5, UPGRADES_REQUEST_COOLDOWN_S 2, CLIENT_DELAY_S 0.25, CLIENT_RETRY_S 8, CLIENT_TRIES 4 |
| `src/ReplicatedStorage/Skins/brickbrawl/Names.lua`, `Skins/stub/Names.lua` | `ui.reasons.upgradeStale` = "Updated. Tap again." |
| `studio/checks/UpgradesStaleUi.lua`, `studio/checks/UpgradesStale.lua` (new) | the checks below |

## Checks run (Studio MCP, `studio` lock held, place guard true, PlaceId 139279056607944; after a DevSync of 229 files)
Stand-in profile only: `HFB_SaveOff` and `HFB_AgentGuard` set as the last edit-mode step and read back (true / now + 1800), every play
call started with `TmpChecks.StandIn` (HFB_Studio_GateStandIn store). Afterwards: TmpChecks folders removed, every `HFB_` attribute cleared
(read back: only `HussForBosses` left). Place not saved.

| Check | Mode | Result |
|---|---|---|
| `checks/UpgradesStaleUi.lua` (new: the bug reproduced with no State; stale tap -> "Updated. Tap again." -> next tap buys; Carry Speed / Pad Vault -> MAX after one tap; open asks once; a State in hand asks nothing) | edit | **25 / 0** (first run 24/1: the check's stand-in server answered the request without a Bag.State, so C asked again; fixed in the check, not the game) |
| `checks/UpgradesStale.lua` phase a (new: real client sent Profile.Ready and got 'done' on one ask, `HFB_ClientReady` true and progress 1 read back from the LocalPlayer; 'stale' and 'cap' force a State; the request + cooldown; ClientReady lists 15 states, none failing; cooldowns) | play | **21 / 0** |
| `checks/ScreensUp.lua` | edit | **3177 / 0** |
| `checks/SpeedChip.lua` | edit | **195 / 0** |
| `checks/PowerCounter.lua` (REL-HUD-2 rejoin) | edit | **11 / 0** |
| `checks/Training.lua` phase a | play | **21 / 2**. Both FAILs are other agents' in-flight changes, not this one: "Upgrades.Buy has a rate (5 a second)" reads 12 (NET-RATE-1 raised it in Net.lua), and the D 3.1 cost totals for `mult` / `cash` (Config.Training cost tables, being changed by the game-designer). Every 'stale' / State row passed. The check's two expectations need updating by those owners |
| `checks/Upgrades.lua` | - | not run: it needs the Gate's TmpChecks install (boss upgrades, Boss.Upgrade; not touched here) |
| repo scans: check_skin, check_labels, check_features, gate_scans, check_guard | - | clean (0 hits; 7 of 7; 303 scripts guarded) |

The real client's report: 15 of 15 join states had arrived before the resend's begin in Studio (Studio joins are slow enough that the
queue race does not show there); the resend still went through and set the attributes.

## Not covered by the built-in resend (TEAM CALL REL-UPG-3-1)
One-off events (Offline.Summary, Shop.Grant, results, notices, Fight.*, Base.Collected). Carry.State and Zones.Roam / RoamBeaten belong
to scripter-rejoin's systems (Roam re-sends on every spawn already); add them with `ClientReady.register("Family.Name", fn)` from their
system's start() if REL-MODEL-1 needs it. Pets also keeps its own timed re-send (M4-GATE-1).

## On-screen checks for the main session (UNVERIFIED until looked at)
1. Phone (Studio device emulator, e.g. iPhone 874x402) and desktop: join, open UPGRADES at once: every row shows the saved level; rows at
   the max show the blue MAX tag, no green button. Buy Steady Hands, Extra Hearts, Strength Multiplier: the first tap buys.
2. Force the bug: in play, run on the client command bar
   `require(game.Players.LocalPlayer.PlayerScripts.Ui.Upgrades)._resetAsk()` then open UPGRADES: the rows draw at level 1 for a moment
   and then correct themselves (the ask); or, with the panel already open after `_resetAsk`, tap a track the profile has above level 1:
   the toast reads "Updated. Tap again." (never "Cash pack prices were refreshed."), the row jumps to the right level, the next tap buys.
3. The SPEED chip opens Upgrades at Run Speed with the right level.
4. The loading screen (LOAD-1) hides on join once `HFB_ClientReady` is true (Output shows `[HFB] client ready: ...` once).
5. Live (published) only: a returning player on a phone, rejoin twice quickly: Upgrades right on the first open. UNVERIFIED until a live build.
