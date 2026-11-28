# M3-F8 no stealing: evidence (tech-lead, 2026-11-27)

Spec: the manager's F8 (`decisions.md`, 2026-11-27). What was removed: `requirements/m3-no-stealing.md`.

## Repo scans (run from the game repo root, 2026-11-27)
| Scan | Result |
|---|---|
| `python tools/check_nosteal.py` (new, gate row G18) | 0 hits, 4 PENDING lines (comments in files other roles own: `Shared/Net.lua` 79 in the Punch entry, `Controllers/Audio.lua` 11 and 212, `Controllers/Hold.lua` 8), 39 allowed lines (the migration step, the Saving c0 fixture, two removal assertions, a boss model's "shield-shaped" plate, the scan itself, the cleanup script) |
| `python tools/check_skin.py` | 0 hits, 0 files that do not lex (products read from Names: 14) |
| `python tools/check_guard.py` | 87 studio scripts, 0 without the guard |
| `python tools/check_streaming.py` | 0 unmarked one-shot lookups, 0 boss builders without a streaming mode |
| `python tools/check_labels.py` | 1 BillboardGui creation, 0 problems |
| grep for `Systems.Steal`, `Systems.Shield`, `Data.Transfer`, `setLockCheck`, `Carry.setSlow`, `LockBoard`, `StealAlert`, `Prompts.wire` in `src/` and `studio/` | only the removal assertions in Base / Hazards checks and two history comments |

## Studio (Studio MCP, `studio` lock as `techlead-nosteal`, 2026-11-27/28; lock released, no loop left)
| Step | Result |
|---|---|
| Sync `src/` (DevSync) | ok; Systems.Steal, Data.Transfer, Ui.StealAlert gone from the place; `Schema.VERSION` 2 |
| `studio/RemoveRetiredPlotParts.lua` | removed the LockPad / LockBoard parts (second run: 0 removed, PASS 0 left). **The place is not saved:** File > Save to Roblox owed (main session) |
| CheckSync | PASS, 0 failed |
| CheckSkin | 12 PASS / 1 FAIL: B shape diff, 31 differences, **all in `Dressing.hub`** (brickbrawl has hub keys the stub lacks: the builder's in-flight hub work, not this task). A1/A2 (every key, both skins) PASS. ForceSkin disarmed at once |
| Saving a / b / c (play) | 50/0, 20/0, 18/0. c0: a pre-removal v1 record (transferNote with a resolved note, an unconfirmed note and an arrival note, shieldReadyAt, breakerCharges) loads live as v2: keys gone, the unconfirmed boss back in the crate with level 6 and its pack mark, the stale copy dropped, every other boss and number kept, written back as v2 and valid |
| Base a | 37/0 (incl. "no lock seam", crate take-out with no pending refusal) |
| Rebirth a | 19/0 (RESET + KEPT cover the v2 schema exactly) |
| Policy a | 16/0 |
| Robux a / b / c | 53/0, 10/0, 18/0. b: both retired ids PurchaseGranted, again on redelivery, nothing granted, logged; unknown id still NotProcessedYet. (First run of b/c failed only the "no [HFB] warnings" row: the expected retired-receipt warns arrived after the filter; fixed with a 0.3 s wait, and c's "before the check" lines were my ad-hoc run without GateRun's log window) |
| Hazards b | 26/0 |
| ScreensA / ScreensB / ScreensC / UiKit (edit) | 1900/0, 815/0, 5047/0 (after fixing the restricted card count 16 -> 11), 350/0 |
| Play-mode start | 0 errors, 0 [HFB] warnings in the log after about 8 s; HussHud built |
| Gate cleanup | PASS: nothing of the gate left, 0 HFB_ attributes |

## UNVERIFIED
- `ShopClient.client.lua` and the M2 `Gate` full run (needs the client probes; the orchestrator's gate run covers it).
- On screen (main session, computer use): the shop's last section reads "THE LUCKY BOSS SPIN" with one card; no timer plate top right of the HUD; no lock pad or board on the plots; the rebirth screen's "YOU KEEP" column without charges. Phone and desktop.
- Published-only: a real late receipt for a retired product after the manager takes them off sale.
