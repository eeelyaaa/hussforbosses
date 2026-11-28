# M3-43 hub walk times from the 8 bag pads (scripter-closeA, 2026-11-28)
Play mode (server), the real character teleported to each plot's bag pad then walked with Humanoid:MoveTo to the plot's entrance, then to the hub exit (206, 232) (arrival = within 3 studs). `HFB_PassOwned` forced all passes off so WalkSpeed read 24 (the Studio account owns the Fast Carry pet: 30 otherwise). Script: `studio/checks/HubMeasure.lua` (pasted per call, 4 pads each, under 60 s).
| Plot | walk 24 | studs | carrier at 18 (computed from those studs) |
|---|---|---|---|
| 1 | 5.68 s | 129 | 7.15 s |
| 2 | 6.40 s | 151 | 8.39 s |
| 3 | 6.95 s | 160 | 8.90 s |
| 4 | 5.88 s | 134 | 7.47 s |
| 5 | 5.90 s | 134 | 7.45 s |
| 6 | 6.60 s | 153 | 8.50 s |
| 7 | 6.88 s | 160 | 8.87 s |
| 8 | 5.67 s | 129 | 7.17 s |
Walk and run are one speed in this game (Config.Carry.WALK 24); the carrier time is computed (a real carry needs a boss on the head, and Systems/Carry sets WalkSpeed itself). The computed paper values (5.5 to 6.7 s) hold.
**Found:** the review line's `GoPad` (about (215, 145) in the hub, a review-only teleport) is on the straight walk from plots 5 to 8 to the exit and flung the character to the review line (z -354) in the first runs; it was removed in the play copy only. It must go with `RemoveReviewLine.lua` before publishing, and real players crossing the hub hit it today.
