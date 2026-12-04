# Remotion edit stage (Huss for Bosses short videos)

One composition, `Vertical` (1080 x 1920, 60 fps), driven entirely by a JSON cut list. A new video is a new file in `cuts/`, no code.
Made 2026-12-03 (proposal row V3, `vault/proposals/2026-12-03-video-producer.md`).

## Render
Run from this folder in Git Bash (Node 18 and ffprobe on PATH).
```
./render.sh cuts/test-b.json ../vertical/vertical-b-test.mp4      # H.264, target 14 Mbps, measured 12.5 Mbps on the test (HUSS_BITRATE=16M to change), yuv420p, AAC 192k
./still.sh  cuts/test-b.json 330 out/frame330.png                  # one frame; frame number is at 60 fps
HUSS_DEBUG_BOX=1 ./render.sh ...                                   # draws the safe box (or set "debugSafeBox": true in the file)
npx remotion studio src/index.ts                                   # live preview (media only plays through render.sh / still.sh)
```
`render.sh` and `still.sh` run `scripts/prepare.mjs` (resolves media, ffprobes audio lengths, writes `.cache/<name>.props.json`) and `scripts/serve-media.mjs`
(a local server on 127.0.0.1:3399, `HUSS_MEDIA_PORT` to change) so the 1+ GB of clips is never copied into the bundle.

## Cut list
Paths (`src`, `image`) are relative to the game repo's `assets-src/` (for example `page/video/clips/hq2/fight_v1.mp4`, `audio/a_huss4_full_levelled.wav`), or absolute. All times are seconds, all `at` values inside a shot count from that shot's start.

Top level: `name`, `shots[]`, `audio[]`, `endCard`, `debugSafeBox` (bool), `style` `{highlight, ink}` (defaults: highlight `#E02A2A` Huss red (flash yellow `#FFF36B` is kept for in-game hit feedback), ink `#101820`).

Shot: 
- `src`, `in`, `out`: source file and range (seconds in the source).
- `speed`: a number (2 = twice as fast) or a ramp `[{"t":0,"speed":1.4},{"t":1,"speed":0.45}]` (t = seconds of output time, linear between points, played as 6-frame constant-speed steps). The shot's length is worked out so it consumes exactly `in..out`.
- `fit`: `"cover"` (true vertical footage), `"crop"` (16:9 footage: a 9:16 window, `x`/`y` anchor 0..1, default 0.5), `"rot90"` (footage recorded sideways; `rotate` `"cw"` default or `"ccw"`). `zoom` (1 = none) works with all three.
- `caption`: a string or `{text, highlight, at, duration, y, maxFont}`. `highlight` = word(s) painted in the highlight colour. `y` = `"top"` (default) | `"mid"` | `"low"` | a centre y in px. Without `duration` it stays until the shot ends (or until its outgoing transition starts).
- `effects[]`: `{type, at, strength, text, color}`:
  - `punchIn`: scale up `strength` (default 0.04 = 4%) in 4 frames, settle back over 16.
  - `shake`: `strength` px (default 18), 26 frames, decaying; the picture scales a little so edges never show. Captions do not shake.
  - `flash`: white overlay, `strength` 0..1 (default 0.85), 9 frames out.
  - `numberPop`: `text` (e.g. `"+$12,400"`) on a cash-green plate, springs in, rises, fades (66 frames); `strength` = size multiplier, `color` = plate colour.
- `transitionIn`: how this shot arrives, a string or `{type, duration (frames), direction}`. Types and defaults: `cut`; `whip` (10 f, directional blur, `left` default or `right`); `push` (16 f, incoming slides over the dimmed outgoing, `up`/`down`/default from below); `zoomThrough` (18 f, outgoing zooms past the camera while fading, incoming settles from 78%); `flash` (10 f, white peak on the cut frame). `whip`, `push` and `zoomThrough` overlap the two shots (the video gets shorter by that overlap); `flash` is a hard cut under a flash. Each type has its own easing (`src/ease.ts`).

Audio track: `{id, src, at, from, volume, duckUnder, duckDb, fadeIn, fadeOut}`. `from` = start inside the file. `duckUnder` = another track's `id`: this track drops by `duckDb` (default -12 dB) over 8 frames when that track starts, comes back over 36 frames after it ends. `fadeOut` = seconds faded at the end of the video. No loudness normalisation is applied (measure and level in ffmpeg if needed).

`endCard`: `{image, line, cta, duration (default 2.4), transitionIn (default flash)}`. Shows the HUSS FOR BOSSES wordmark (set in code in Montserrat Black, as the style guide says the HUSS lettering is), an optional image, a line, and a green call-to-action plate. Default cta text: "Search HUSS FOR BOSSES on Roblox".

## Layout rules the code enforces
- Safe box x 120..888, y 288..1248 (`src/constants.ts`). Every caption, number pop and the end card is sized from measured text widths (`src/textfit.ts`) so it fits inside it; the type picks its line breaks and size itself (up to `maxFont`, 150 default).
- Captions animate word by word, 4 frames apart, on a spring; they sit above all shots so a transition never carries them out of the box.

## Font
Montserrat Black (the game's one family, `team/pack/style-guide.md` Type) as `public/fonts/Montserrat-Black.woff2`, taken from the `@fontsource/montserrat` 5.2.8 package (latin subset). Licence SIL Open Font License 1.1 (`public/fonts/OFL-Montserrat.txt`). It is loaded under the name `HussDisplay`; if it fails to load the render stops, there is no system fallback.

## Installed (2026-12-03, Node 18.14.2, npm 9.5.0), exact versions in package.json
`remotion` 4.0.548, `@remotion/cli` 4.0.548, `react` and `react-dom` 18.3.1, dev: `typescript` 5.5.4, `@types/react` 18.3.3, `@fontsource/montserrat` 5.2.8 (only used to take the font file once).
`node_modules` is 271 MB after `npm install`; the first render made Remotion download a Chrome Headless Shell into `node_modules/.remotion`, which brought it to 819 MB. Gitignored: `node_modules/`, `out/`, `.cache/`. `npm audit` reports 6 high-severity advisories in dev tooling dependencies; not acted on.

## Licence
Remotion is free for individuals and for companies of up to 3 people (commercial use included); larger companies need a company licence (https://www.remotion.dev/docs/license/pricing). Re-check if the team grows.

## Known limits
- A shot's tail overlapped by a transition is part of its range (the cut happens inside the transition, nothing past `out` is shown).
- Ramped speed is stepped every 6 frames (no frame blending); the `punchIn` scales footage, which softens it slightly.
- The preview in `remotion studio` needs the media server running (`node scripts/serve-media.mjs 3399 .cache/media-map.json` after a `prepare.mjs` run).
