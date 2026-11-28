# M3-04: the release huss, client (scripter, 2026-11-27)
Studio MCP, `studio` lock held and released; server = M3-03's `Systems/Punch` as it stood (Punch.Huss / Hold / Result real, not stubbed). Probe: `studio/checks/ClientPunch.client.lua` (installed as StarterPlayerScripts.HFB_ClientPunchProbe plus a temp server setup script, both removed; hooks cleared). Phases bag1..bag4, hooks1..3, fight, auto, each under 40 s.

## Built
`Controllers/Hold.lua` (new), `AutoHold.lua` (new), `Ring.lua` (shim: onBagPad/current/onEvent), `AutoRing.lua` deleted, `BurstClock.lua` (1/2/3 hussies, `adjust`, jab cut, no sender), `Input.lua` (press/release edges with rawId, `buttonDown` claims the touch), `Fight.lua` client (Hold.setFight, beat grade names), `Audio.lua` (Ring reads removed; sting and thud on `three`), `Watchers.lua` (hussies on Punch.Burst), `TestClient.lua` (AutoRelease, AutoTap mapped, SendLag read by Hold), `Main.client.lua` (routing). check_streaming 0, check_guard 0.

## Results (PASS/FAIL, real client, real server)
- bag1 12/0: tap = one/tap, 1 beat, 1 single huss, one down + one up, landed('one') + setSpent; perfect = three, F once, landed('three'), beats 0 / 0.217 / 0.417, server three off 0.5 ms.
- bag2 8/0: near = two (2 beats, 2 single hussies, no F), early = one/early, late = one/late, over = one/over at barEnd with one up; server agrees on all.
- bag3 7/0: SendLag 0,300: predicted three, server one (holdMismatch 1), beat 3 cut, PERFECT not retracted (counted); stand-in answers: downgrade (1 beat, F faded), upgrade one->two (beat 2 added; found and fixed: a finished one-beat burst could not be extended), refusal (cancel, busy cleared).
- bag4 10/0: touch with stand-in InputObjects (GUI begin before / after the button down, another finger ignored, that touch's end releases), mouse, key F (second input ignored: sentDown +0, wrong release ignored), gamepad R2.
- hooks1..3 8/0: perfect, mix, tap, double (forged 3, server refused `holding` 3), early (kept, bar starts at busy end), mash (18 busy closes, server `busy` 9). No duplicate edges in the sent log.
- fight 7/0: band impossible zone w3 32 ms, perfect = three with 3 Fight.Beat, tap = one, a slot with no press draws Miss and the server's Fight.Heart follows, fight end cancels an open hold.
- auto 7/0: Auto Punch holds release as two (server two), hand takeover sends no new down and gets two (takeover=true), toggled off stops, Perfect Auto three.

## UNVERIFIED (main session, on screen)
1. A real finger on the Huss button, drag off the button, lift elsewhere: hold ends on that touch (stand-ins only here). Real F, click, R2.
2. The bar fills and drops with the hold, the zone bands follow Power, PERFECT floats on a three, two/one pops, spent dim after a one, press-and-hold glyph shows until the first two or three; phone sizes 874x402 and 640x300.
3. Jab clip cut after one and two hussies looks right; the two-huss sound (two singles) and the three-huss F voice sound right.
4. Fight Miss and attack timing by eye; a latency pass (SendLag only simulated).

## Gate run 2026-11-28 (scripter-gate1)
Huss e 8/1 (perfect: three 2, one 1, Huss.lua:712), CoreLoop a 20/0, b 36/0, NoDelay a 8/2 (sample thresholds). See m3-w1-gate.md. ClientPunch probe not re-run.

## Fix run 2026-11-28 (scripter-hussfix)
Huss e 10/0 twice (the `one` was TestClient dropping its plan when the check cleared the hook mid-hold; fixed in TestClient only). The probe's server side is now `studio/checks/ClientPunchSetup.lua` (the probe idles until it sets `HFB_M304Phase`): bag1 15/0, hooks1 6/0, auto 10/0; fight 2/1 (the client never sees itself in the ring: Fight start entry mid-edit by its owner). See m3-w1-gate.md, "Fix run".
