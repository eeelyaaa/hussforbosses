# M75-SM sound candidates: measurements (audio-specialist, 2026-12-02)
Source: `assets-src/audio/m75/measurements.json` (written by `tools/audio/m75_build.py`; run `C:/Users/elya/Desktop/ro-team/.venv-audio/Scripts/python.exe tools/audio/m75_build.py` from the game repo root). Listening page: `assets-src/audio/m75/candidates/index.html` (15 slots, 45 candidates, 80 files with takes).
Every number is a measurement of the local wav; nothing here says how a sound sounds (**UNVERIFIED by ear** until the manager listens). LUFS reads -70 under 0.4 s (too short); those are levelled by peak (-1 dBFS). `lead` = time to -30 dB under the loudest 5 ms; `tail` flag CUT = last 10 ms above -40 dBFS (all non-loop files end in a 50 to 150 ms linear fade, so it is a loud-tail note, not a click; the stomp_warn riser and loops end loud on purpose). No Studio probe was run (no store ids, Studio MCP not connected, nothing uploaded).

| File | Length s | Peak dBFS @ s | LUFS | Lead ms | Tail |
|---|---|---|---|---|---|
| bed_z7/A_1 | 30.00 | -6.5 @ 16.76 | -22.0 | 0 | cut |
| bed_z7/B_1 | 30.00 | -11.9 @ 24.89 | -22.0 | 0 | cut |
| bed_z7/C_1 | 30.00 | -2.3 @ 12.35 | -22.0 | 0 | cut |
| gate7_open/A_1 | 2.00 | -1.0 @ 0.46 | -20.6 | 1 | faded/ok |
| gate7_open/B_1 | 2.06 | -1.0 @ 0.30 | -15.1 | 0 | faded/ok |
| gate7_open/C_1 | 0.85 | -1.0 @ 0.01 | -18.1 | 0 | faded/ok |
| stomp_warn/A_1 | 0.90 | -2.2 @ 0.87 | -14.0 | 0 | cut |
| stomp_warn/B_1 | 0.90 | -3.3 @ 0.46 | -14.0 | 0 | cut |
| stomp_warn/C_1 | 0.90 | -3.3 @ 0.44 | -14.0 | 0 | cut |
| stomp_foot/A_1 | 0.31 | -1.0 @ 0.12 | -70.0 | 0 | faded/ok |
| stomp_foot/A_2 | 0.31 | -1.0 @ 0.11 | -70.0 | 0 | faded/ok |
| stomp_foot/B_1 | 0.70 | -1.0 @ 0.01 | -16.8 | 0 | faded/ok |
| stomp_foot/B_2 | 0.70 | -1.0 @ 0.04 | -15.8 | 0 | faded/ok |
| stomp_foot/C_1 | 0.70 | -1.1 @ 0.06 | -19.2 | 0 | faded/ok |
| stomp_foot/C_2 | 0.70 | -1.0 @ 0.07 | -17.4 | 0 | faded/ok |
| stampede_start/A_1 | 1.15 | -1.4 @ 0.36 | -14.0 | 0 | faded/ok |
| stampede_start/B_1 | 1.30 | -1.0 @ 0.36 | -23.7 | 2 | faded/ok |
| stampede_start/C_1 | 1.30 | -1.9 @ 0.59 | -14.0 | 124 | faded/ok |
| stampede_loop/A_1 | 2.40 | -1.0 @ 0.36 | -24.1 | 3 | faded/ok |
| stampede_loop/B_1 | 0.52 | -10.3 @ 0.10 | -24.0 | 2 | faded/ok |
| stampede_loop/C_1 | 3.18 | -11.8 @ 2.29 | -24.0 | 0 | faded/ok |
| stampede_scatter/A_1 | 0.68 | -3.7 @ 0.19 | -14.0 | 3 | faded/ok |
| stampede_scatter/B_1 | 0.90 | -2.9 @ 0.75 | -14.0 | 0 | faded/ok |
| stampede_scatter/C_1 | 0.51 | -3.3 @ 0.01 | -14.0 | 0 | faded/ok |
| voice_z7/A_1 | 0.39 | -1.0 @ 0.04 | -70.0 | 0 | faded/ok |
| voice_z7/A_2 | 0.39 | -1.0 @ 0.04 | -70.0 | 0 | faded/ok |
| voice_z7/A_3 | 0.40 | -1.0 @ 0.06 | -70.0 | 0 | faded/ok |
| voice_z7/B_1 | 0.50 | -1.8 @ 0.37 | -14.0 | 0 | cut |
| voice_z7/B_2 | 0.50 | -2.4 @ 0.37 | -14.0 | 0 | cut |
| voice_z7/B_3 | 0.50 | -2.5 @ 0.37 | -14.0 | 0 | cut |
| voice_z7/C_1 | 0.50 | -1.0 @ 0.33 | -14.1 | 0 | faded/ok |
| voice_z7/C_2 | 0.50 | -1.4 @ 0.19 | -14.0 | 0 | cut |
| voice_z7/C_3 | 0.50 | -1.7 @ 0.35 | -14.0 | 0 | faded/ok |
| element_z7/A_1 | 0.15 | -1.0 @ 0.02 | -70.0 | 0 | cut |
| element_z7/A_2 | 0.15 | -1.0 @ 0.00 | -70.0 | 0 | cut |
| element_z7/B_1 | 0.15 | -1.0 @ 0.01 | -70.0 | 0 | faded/ok |
| element_z7/B_2 | 0.15 | -1.0 @ 0.01 | -70.0 | 0 | faded/ok |
| element_z7/C_1 | 0.15 | -1.0 @ 0.00 | -70.0 | 0 | faded/ok |
| element_z7/C_2 | 0.15 | -1.0 @ 0.00 | -70.0 | 0 | faded/ok |
| rex_collapse/A_1 | 1.82 | -1.0 @ 0.25 | -14.8 | 0 | faded/ok |
| rex_collapse/B_1 | 0.84 | -1.0 @ 0.20 | -15.1 | 0 | faded/ok |
| rex_collapse/C_1 | 1.05 | -1.0 @ 0.59 | -15.8 | 30 | faded/ok |
| panda_scary/A_1 | 1.26 | -2.9 @ 0.64 | -14.0 | 1 | faded/ok |
| panda_scary/B_1 | 1.21 | -1.0 @ 0.01 | -17.8 | 0 | faded/ok |
| panda_scary/C_1 | 1.14 | -1.2 @ 0.22 | -14.0 | 1 | faded/ok |
| panda_dash/A_1 | 0.31 | -1.0 @ 0.04 | -70.0 | 2 | faded/ok |
| panda_dash/B_1 | 0.60 | -5.8 @ 0.27 | -14.0 | 0 | faded/ok |
| panda_dash/C_1 | 0.33 | -1.0 @ 0.04 | -70.0 | 2 | faded/ok |
| panda_slap/A_1 | 0.26 | -1.0 @ 0.00 | -70.0 | 0 | faded/ok |
| panda_slap/B_1 | 0.40 | -1.0 @ 0.00 | -70.0 | 0 | faded/ok |
| panda_slap/C_1 | 0.40 | -1.0 @ 0.01 | -16.6 | 0 | faded/ok |
| thud_bag7/A_1 | 0.31 | -1.0 @ 0.01 | -70.0 | 0 | faded/ok |
| thud_bag7/A_2 | 0.31 | -1.0 @ 0.01 | -70.0 | 0 | faded/ok |
| thud_bag7/B_1 | 0.45 | -1.6 @ 0.01 | -14.1 | 0 | faded/ok |
| thud_bag7/B_2 | 0.45 | -4.0 @ 0.01 | -14.0 | 0 | cut |
| thud_bag7/C_1 | 0.45 | -1.1 @ 0.01 | -14.0 | 0 | faded/ok |
| thud_bag7/C_2 | 0.45 | -1.9 @ 0.02 | -14.0 | 0 | faded/ok |
| sig_rattle/A_1 | 0.65 | -3.5 @ 0.08 | -14.0 | 0 | faded/ok |
| sig_rattle/B_1 | 0.80 | -5.0 @ 0.30 | -14.0 | 0 | faded/ok |
| sig_rattle/C_1 | 0.80 | -5.9 @ 0.15 | -14.0 | 0 | faded/ok |

## Notes
- `bed_z7` candidates are seamless loops (earshot loop mode), 30 s, -22 LUFS; the loop seam is unheard.
- `stampede_loop` is a periodic loop (8 ms fades at the seam): A 2.40 s, B 0.52 s (short; repeats fast), C 3.18 s composite; the loop point is UNVERIFIED by ear.
- `stampede_start/B` measures -23.7 LUFS because its trot peaks sharply: at peak -1 dBFS it is quieter than the others (gain not raised to avoid clipping).
- `stomp_warn` ends at its loudest on purpose (a riser aligned to the foot).
- Final set (the defaults, A) = `assets-src/audio/m75/final/` (20 files). Quota arithmetic: `assets-src/audio/m75/upload-list.md`.
