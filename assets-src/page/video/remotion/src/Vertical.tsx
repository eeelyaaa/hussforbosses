import React from "react";
import { AbsoluteFill, cancelRender, continueRender, delayRender, Sequence, staticFile, useCurrentFrame } from "remotion";
import { AudioTracks } from "./components/AudioTracks";
import { Caption } from "./components/Caption";
import { DebugSafeBox } from "./components/DebugSafeBox";
import { EndCard } from "./components/EndCard";
import { NUMBER_DEFAULT_COLOR, NUMBER_POP_FRAMES, NumberPop } from "./components/NumberPop";
import { ShotLayer } from "./components/Shot";
import { COLORS, FONT_FAMILY, FPS, H, W } from "./constants";
import { clamp01 } from "./ease";
import { buildTimeline } from "./timeline";
import type { CutList } from "./types";

const useFont = () => {
  const [handle] = React.useState(() => delayRender("load HussDisplay font"));
  const [ready, setReady] = React.useState(false);
  React.useEffect(() => {
    const face = new FontFace(FONT_FAMILY, `url(${staticFile("fonts/Montserrat-Black.woff2")})`, { weight: "900" });
    face
      .load()
      .then((f) => {
        (document.fonts as unknown as { add(f: FontFace): void }).add(f);
        return document.fonts.load(`900 100px ${FONT_FAMILY}`);
      })
      .then(() => {
        if (!document.fonts.check(`900 100px ${FONT_FAMILY}`)) throw new Error("font not available after load");
        setReady(true);
        continueRender(handle);
      })
      .catch((e) => cancelRender(e));
  }, [handle]);
  return ready;
};

type FlashEv = { frame: number; strength: number; before: number; after: number };

export const Vertical: React.FC<CutList> = (cl) => {
  const ready = useFont();
  const { items, total } = React.useMemo(() => buildTimeline(cl), [cl]);
  if (!ready) return null;

  const ink = cl.style?.ink ?? COLORS.ink;
  const highlight = cl.style?.highlight ?? COLORS.huss;
  const flashes: FlashEv[] = [];
  const pops: { frame: number; text: string; strength: number; color: string }[] = [];

  items.forEach((it, i) => {
    if (i > 0 && it.tin.type === "flash") {
      const d = it.tin.duration;
      flashes.push({ frame: it.start, strength: 1, before: Math.max(1, Math.round(d * 0.3)), after: Math.max(2, Math.round(d * 0.7)) });
    }
    for (const e of it.shot?.effects ?? []) {
      const fr = it.start + Math.round(e.at * FPS);
      if (e.type === "flash") flashes.push({ frame: fr, strength: e.strength ?? 0.85, before: 1, after: 9 });
      if (e.type === "numberPop") pops.push({ frame: fr, text: e.text ?? "+$12,400", strength: e.strength ?? 1, color: e.color ?? NUMBER_DEFAULT_COLOR });
    }
  });

  return (
    <AbsoluteFill style={{ backgroundColor: ink, width: W, height: H }}>
      {items.map((it, i) => {
        const next = items[i + 1];
        return (
          <Sequence key={i} from={it.start} durationInFrames={it.len} layout="none" name={`shot ${i}`}>
            <ShotLayer item={it} index={i} nextTin={next ? next.tin : null} nextOverlap={next ? next.overlapIn : 0}>
              {it.kind === "endCard" && cl.endCard ? <EndCard spec={cl.endCard} highlight={highlight} ink={ink} /> : null}
            </ShotLayer>
          </Sequence>
        );
      })}

      {/* Captions sit above every shot so a transition never carries them out of the safe box. */}
      {items.map((it, i) => {
        const cap = it.shot?.caption;
        if (!cap) return null;
        const c = typeof cap === "string" ? { text: cap } : cap;
        const next = items[i + 1];
        const start = it.start + Math.round((c.at ?? 0) * FPS);
        const end = c.duration !== undefined ? start + Math.round(c.duration * FPS) : it.start + it.len - (next ? next.overlapIn : 0);
        const hold = Math.max(8, end - start);
        return (
          <Sequence key={`c${i}`} from={start} durationInFrames={hold} layout="none" name={`caption ${i}`}>
            <AbsoluteFill style={{ zIndex: 200 }}>
              <Caption text={c.text} highlight={"highlight" in c ? c.highlight : undefined} highlightColor={highlight} ink={ink} hold={hold} y={"y" in c ? c.y : undefined} maxFont={"maxFont" in c ? c.maxFont : undefined} />
            </AbsoluteFill>
          </Sequence>
        );
      })}

      {pops.map((p, i) => (
        <Sequence key={`p${i}`} from={p.frame} durationInFrames={NUMBER_POP_FRAMES} layout="none">
          <AbsoluteFill style={{ zIndex: 210 }}>
            <NumberPop text={p.text} strength={p.strength} color={p.color} ink={ink} />
          </AbsoluteFill>
        </Sequence>
      ))}

      <FlashLayer flashes={flashes} />
      <AudioTracks tracks={cl.audio ?? []} total={total} />
      {cl.debugSafeBox ? <DebugSafeBox /> : null}
    </AbsoluteFill>
  );
};

const FlashLayer: React.FC<{ flashes: FlashEv[] }> = ({ flashes }) => {
  const f = useCurrentFrame();
  let o = 0;
  for (const e of flashes) {
    const d = f - e.frame;
    let v = 0;
    if (d >= -e.before && d <= 0) v = clamp01((d + e.before) / e.before); // ramp up to full white on the cut frame
    if (d > 0 && d <= e.after) v = Math.pow(1 - d / e.after, 1.6);
    o = Math.max(o, v * e.strength);
  }
  if (o <= 0) return null;
  return <AbsoluteFill style={{ zIndex: 300, backgroundColor: "#fff", opacity: o, pointerEvents: "none" }} />;
};
