# M5 TUT-FIX-2: what else is on screen during the tutorial (scripter-tutfix2, opus, 2026-11-29)

Bug (orchestrator's real play look, `verification/m5-w3-look/README.md`, `tutorial-step1.jpg`; art director's correction,
`audits/m5-look-review.md` M1 and M4): with `HFB_SaveOff` + `HFB_TutorialReset`, T1 shows, but (1) a "Starter Pack ... OWNED" card is
open in the middle, (2) the hole reads as an opaque stud panel, (3) the arrow sits on the card, (4) G3: the T6 hole 4.6 px off the boss.
Base 651f35c. Stand-in profile only (SaveOff + AgentGuard armed every run); the manager's profile was never loaded.

## 1. Reproduction (committed code, the extended probe, one real play session)
`git stash` of the src changes, sync, the new `TutorialLive` walk: **257 pass / 29 fail**. The failures:
- `J (join, T1 up) M nothing else open: Celebrate` and the same at T1, T2, T3 at desktop, 874x402, 640x300 (12 rows): the card is the
  **"GOT IT!" grant card** (`ScreenFun.grantCard`, title "Starter Pack", big word "OWNED"), not the Starter offer.
- `T1 O the hole is a clear cut-out: hole 1: ...HussHud.Root.Celebrations.Celebrate.Studs` and T2/T3 at phone sizes (5 rows): the
  card's stud face crosses the hole. The rim frames themselves were empty (BackgroundTransparency 1, a UICorner and a UIStroke only):
  the "opaque stud panel" was the card seen UNDIMMED through the hole (the art director's reading, confirmed).
- `T1 A the arrow is not on the avatar` (arrow (634,231)-(698,295), avatar (684,277)): the arrow went left of the hole, over the player.
- `T1 H hole on the bag pad + the bag: 238.9 px` (2 rows): the hole framed only a 110 px box on the pad's top point (review M4a).
- `Z ... zone card` and `T6 M nothing else open: ZoneCard(first)`: the zone 1 card stood in the top slot during T6's counter.
- `T6 (boss, animated) H centre 4.1 px` (G3's 4.6 px item): the world target was read every 0.1 s and eased toward.
- `E` rows: the end of the walk (the queue rows, new).

## 2. Causes
1. **The card**: `Systems/Shop` answered EVERY `Passes.onChanged(owned)` with `Shop.Grant { ok = true }`, and `Systems/Passes` fires
   onChanged for every owned pass when the profile goes live (`Session.onJoin -> changed(player, k, true, fresh = true)`). The Studio
   account owns the real Starter Pack pass, so each join drew "GOT IT! Starter Pack OWNED". T-1's "hold the offer until T14" was never on
   this path: the offer (`StarterPack.offer`) already refuses an owned pass. The vault already held the lesson as an inbox note
   (`2026-11-28-pass-purchase-signal-vs-ownership-change.md`); `Passes` passes `fresh` for exactly this; Shop did not read it.
2. **No auto-open guard on the client**: nothing that opens by itself (grant card, Offline summary, Rewards auto-open, event big plate,
   zone card, Starter offer) asked whether the tutorial was running; only the server held the offer and the daily pop-up.
3. **The hole**: not broken. Nothing drawn inside it; the rim is an empty stroke. It showed what was under it: the card.
4. **Arrow and T1 hole**: T1's target was the pad's top point (a 110 px box beside the avatar), and the arrow side order put it left.
5. **T6 lag**: world targets re-read every `WORLD_READ_S` (0.1 s) and eased at `WORLD_TRACK` 25/s, drawn on Heartbeat (the frame
   after the camera moved).
6. Found by the new E rows: **the T14 reward card never left.** `Ui/Tutorial` deletes the card's "Tap"; `Kit.celebrate`'s close then
   indexed `card:FindFirstChild("Tap").Active` and threw inside a pcall, so the card stayed (under Rewards) and `Kit.celebrateActive()`
   stayed true all session.

## 3. The fix
- `Systems/Shop.lua`: the grant only for `owned and not fresh` (a confirmed purchase or a hook flip), never a join's first answer.
- `Controllers/Tutorial.lua`: `holdsAuto()` (true while a step shows, and before the first State for up to 25 s), `later(key, fn)` (keyed
  queue), `heldKeys()`; the queue runs after done / skip, one at a time, each when no modal and no celebration card is up.
- `Ui/Hud.lua`: `modalShowing()` (an open modal whose frame is visible), `tutorialHolds()`, `afterTutorial(key, fn)`.
- Held through it: `Ui/Shop` grant card, `Ui/Offline.show`, `Ui/Rewards` auto-open, `Ui/EventBanner` pump (the queue waits),
  `Ui/ZoneCard.show` (the newest card shows after), `Ui/StarterOffer.show` (+ never for an owned or given pack, the controller's answer
  too) and `Controllers/Shop._onOffer` (waits without counting toward its 300 s).
- `Ui/Tutorial.lua`: world targets projected every frame, no easing (only the 0.25 s move between targets); drawn in
  `BindToRenderStep(Camera + 1)` (Heartbeat fallback); a `{ union = { ... } }` target (review M4a); arrow side (review M4b): above when the
  hole's top is 88 px (72 + 8 + 8) below the plate, else the side farther from the avatar, then the other, then below; rim frames carry
  `TutorialHole`.
- `Controllers/Tutorial.lua`: T1 target `bagArea` = the plot's `BagPad` + `Bag` model (the voxel arrow still stands over the pad).
- `Ui/Kit.lua`: `studAudit` exempts `TutorialHole` frames and `^Rim` names (both modes, `out.holes` counts them); `StudTile` refuses them;
  `celebrate`'s close tolerates a card without "Tap" (cause 6).
- `Ui/Counters.lua` (review M4e): the cash plate reads "$0" from the first frame.
- Review M4c (three dim steps): present, measured: 0.15 / 0.30 / 0.45 at a 0.60 dim, 0.10 / 0.20 / 0.30 at T6's 0.40 (R rows). M4d:
  the overlay's ScreenGui (DisplayOrder 3) is already above every modal and celebration card (the HUD's ScreenGui, 1) and under Feel's top
  layer (5); the M row "no screen layer above the tutorial's" passes at every step. Nothing changed.

## 4. The live walk after the fix: TutorialLive walk 287/0, skip 11/0
Studio window 1367 x 478 (desktop), plus the HUD/overlay viewport override at 874x402 and 640x300 (GUI targets). World projections are
measured at the real window only (the camera is not emulated). Times from the join: T1-T14 in 88 s.

| Step | Nothing else open (M) | Hole clear (O) / dim steps (R) | Hole vs target (H) | Arrow tip to hole (A) |
|---|---|---|---|---|
| join | PASS (held: none; no grant is sent now) | | | |
| T1 bag | PASS x4 sizes | PASS / PASS | pad + Bag union 0.0 px; 20 frames worst 0.0 px | right, 6.9 px, off the avatar |
| T2 Huss | PASS x3 | PASS / PASS x3 | 0.0 px x3 | 7.1 / 8.0 / 5.9 px |
| T3 hold | PASS x3 | PASS / PASS x3 | button + bar 0.0 px x3 | 7.1 / 8.0 / 5.9 px |
| T4 Power | PASS x3 | (world) | (no target) | |
| T5 boss | PASS; zone 1 card held (0 -> 0, `zoneCard` queued) | (world) | voxel arrow 1.3 stud | |
| T6 counter | PASS (held: zoneCard) | PASS / PASS (0.40 dim) | button 0.0; boss centre 0.0; 10 frames worst 0.0 px | right, 7.1 px |
| T8-T10 | PASS | (world) | voxel arrows 0.0 / 0.0 / 0.5 stud | |
| T11 boss | PASS (stage 2: the boss panel allowed) | PASS / PASS | placed boss 0.0; UPGRADE 0.0 x3 | 7.6; 7.1 / 8.0 / 6.2 px |
| T12 Upgrades | PASS (stage 2: Upgrades allowed) | PASS / PASS | tile 0.0 x3; Strength 0.0 x3 | 7.1 / 8.0 / 6.6 px x2 |
| T13 tiles | PASS | PASS / PASS | Pets 0.0, Rebirth 0.0 | 7.1 / 7.1 px |
| T14 CLAIM | PASS (the card allowed) | | | |
| End | the reward card gone; queue ran: the zone card showed (0 -> 1) after Rewards closed | | | |

Skip run (11/0): at T5 the probe delivered a pack grant, an offline summary and a daily auto-open to the real client handlers: nothing
opened (M PASS), all three held; after SKIP the grant card opened, then (after it closed) the offline summary; Rewards waited behind it.

Regression (edit mode, after the fix): ScreensTutorial 6058/0, ScreensC 5169/0, ScreensZoneCard PASS, UiLook PASS. Repo scans: guard 0,
skin 0, streaming 0, labels 0, nosteal 0, assets 0 missing. NOT run: `Robux` (play-mode install through CheckAll; it reads Shop.Grant after
hint / hook flips, which still send it: G4 runs it), Tutorial a-h (server, unchanged).

## 5. Why the 138-row walk passed with the card on screen
Every row asked a question about the tutorial overlay: is it drawn, is the hole on the target's rect, does the line fit. None asked what
ELSE was on the screen, or whether the player could SEE the target through the hole. A hole computed exactly on the bag pad is still
useless when a card covers the pad; the geometry was right and the picture was wrong. The probe now asks per step: no other modal or card
open, no layer above the tutorial, nothing opaque inside the hole, the arrow on its hole and off the avatar, and checks what was held runs
afterwards. (Same class as TUT-FIX: rows that read the module, not the screen.)

## 6. On-screen list for the orchestrator (computer use; desktop, then the phone emulator 874x402 and 640x300)
1. Fresh profile: `HFB_SaveOff = true`, `HFB_TutorialReset = true`, play. T1: dim with the hole around the bag AND its pad (the hole's
   top runs up under the plate: the Bag model includes the gallows), the arrow on the hole's side away from the avatar, **no card**.
   Cash plate reads "$0".
2. Walk into zone 1 during T5: no zone card; after CLAIM and closing Rewards, the zone card drops in.
3. T6: the hole stays on the Brute while it winds up (no trailing).
4. After CLAIM: the reward card is gone once Rewards closes (it used to stay under Rewards).
5. A real pass purchase (published game only) still shows the GOT IT card: UNVERIFIED in Studio.
UNVERIFIED until looked at: all of the above on screen; a real phone.

## 7. End state
Play stopped; probe, RemoteEvent, listener and log folder removed; `TutorialLiveMode` and every `HFB_` attribute cleared (SaveOff,
TutorialReset, AgentGuard); log key removed; TmpChecks absent. The place holds the synced fix; NOT saved. Lock released. Nothing committed.
