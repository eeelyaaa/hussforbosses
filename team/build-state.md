# Build state: huss-for-bosses

The orchestrator rewrites this file before and after every wave. A new session reads it first and trusts files and
`git status` over anything written here about work "in flight".

Updated: 2026-11-29 (producer, after the M5 gate)
Milestone: **M5 BUILT AND GATED.** Commit `6b0e748`; place saved to Roblox 2026-11-29 11:48.
**STOP POINT REACHED.** Waiting for the manager's playtest and answers. Read `review-m5.md` first.

## Milestones
| # | Status | Checked how | Commit |
|---|---|---|---|
| M0 | done | `verification/m0-setup.md` | 96bbb68 |
| M1 | done | `verification/m1-exit-checks.md` | a70ff0f |
| M2 | done | `verification/m2-gate.md` | 02d1d52 |
| M3 | done | `verification/m3-gate-run.md` (19/1/2) | 612b32e |
| M4 | done | `verification/m4-gate-run.md` (7/3/4), `review-m2-m4.md` | 8eaeaa3 |
| M5 | built, gated, waiting for the manager | `verification/m5-gate-run.md`: 28 PASS, 2 FAIL (H26 asset ownership, H27 hub gate 6,142 loaded parts), 2 not run (H31 no /audit, H32 PERF-2); `review-m5.md` | 6b0e748 |

M5 commits in order (local, 8 ahead of GitHub, never pushed): 8591829 start, 2239be9 W0, a54f586 W1, ede6ebf W2,
651f35c W3, 6b0e748 W4+W5. Saves: 11-28 17:46, 23:49; 11-29 04:31, 07:59, 11:48.

## What remains (in order, after the manager's playtest and answers)
1. Fixes from the manager's playtest (his G/P-style notes become the next spec); log answers to `review-m5.md` s4.
2. PERF-2 (opus, own Studio turn): hub gate 142 parts over 6,000 at radius 448 -> `verification/m5-perf2.md`.
3. `/audit` (auditor, fable) -> `audits/m5-au1-audit.md`; device pass FR-2 (gui sonnet) -> `audits/m5-fr2-devices.md`;
   Feel review FE-1 (animator-vfx + audio sonnet) -> `verification/m5-fe1-feel.md`.
4. Look review LATER items L1-L7 (`audits/m5-look-review.md`), M5-FX-3 world fixes if the playtest asks.
5. The 30 other bosses: only after the manager's yes on the six (Q8).
6. Manager-only blockers for publishing: steal items off sale, mesh ownership, pet pass prices and 4 new passes, music
   licence, Referral Rewards banner after a day live (`manager-todo.md`, `review-m5.md` s4a).
7. Two-device tests and the published-only checklist; M6 release prep (remove the review line via
   `studio/RemoveReviewLine.lua`, game page, icon, release notes).

## Owed by the main session
- Nothing in flight. No agent spawned, no Studio lock held, play stopped, only `HussForBosses` on Workspace.
- Before any gate: arm nothing by hand; every `studio/checks/` run arms `HFB_AgentGuard` for 30 min (clears at cleanup).
- Never wipe the Studio test profile (Power 636.7, $1,918, 1 boss, v4, tutorial done): checks use stand-in profiles;
  tutorial and reward tests use `HFB_SaveOff` + `HFB_TutorialReset`.
- File > Save to Roblox after every gate and import. Local commit per milestone (approval allows; never push).
- Wiring is done: icons (23 images), 97 sounds, Bag Brute + voxel arrow meshes. Held: `music`, 109 tier C takes.

## Open questions (all in `manager-todo.md`; defaults in use, none blocks)
`review-m5.md` section 4: 28 decisions (5 block publishing). Older defaults from `review-m2-m4.md` s4 still stand.

## Notes to carry into briefs (still true)
- UI: studs on panels, headers, buttons, counters, cards, slots, toasts; text sits in clean wells (`Kit.textWell`) with
  a solid patch behind every glyph (`Kit.clearUnder`); one stud grid per surface.
- World: tall studded walls; no floor arrows, no gate sign boards; labels in studs, never constant screen size.
  Zone n gate at Z 236 + 200 (n-1), rooms 200 x 92, end wall Z 1436; read `Config.Zones`, never a literal. Rebuild order
  `BuildSlice -> BuildStrip -> BuildHazards -> BuildZones` (+ BuildHub, BuildPlots, BuildSkyline, SetStreamingModes,
  BuildBags after SetStreamingModes, ApplyShadows).
- Streaming radius 448, zone Regions Nonatomic, StreamOutBehavior Opportunistic. Budget: triangles in view <= 300k,
  draw calls <= 150, shadow calls <= 120, loaded parts <= 6,000, place <= 11,000.
- Walk 24. The Studio account owns real passes: checks force `PassOwned` off and stub `Shop.setPromptFn`.
- Checks: a play call stops near 60 s (use GateAuto for long batches); one fresh session per batch; `run_code` runs in
  the edit DataModel even in play; client console is not visible through the MCP; a skipped check row must fail.
- Check what real play shows: sample positions at render, drive the real client, never a server seam alone.
- Hot files have one owner per wave; a sync pulls everyone's files: report a broken file you don't own.

## Exists only in the place (hand-built; kept by the saved place)
- The `HussForBosses` marker, `ServerStorage.DevSync` loader and synced scripts (rebuild steps in `team/CLAUDE.md`).
- Imported meshes in `ServerStorage.PetScratch` and `BossScratch` (Bag Brute, arrow); `PetTemplates` built by `SetupPets.lua`.
- The boss review line (7 bosses, 2 dummies) and its driver: removed at M6.

## Spend
Higgsfield credits used in the build: 14.72 (M1-M4 10.72; M5 4.0 for nine icons). Balance 20.24 (computed).
Uploads in M5: 23 images, 97 sounds (audio quota 1,894 of 2,000 left). Models: Bag Brute (6 meshes) + arrow (1) imported.
