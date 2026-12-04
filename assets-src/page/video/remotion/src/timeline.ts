import { FPS } from "./constants";
import type { CutList, ShotSpec, SpeedRamp, TransitionSpec, TransitionType } from "./types";

export const speedAt = (speed: number | SpeedRamp | undefined, t: number): number => {
  if (speed === undefined) return 1;
  if (typeof speed === "number") return speed;
  const r = [...speed].sort((a, b) => a.t - b.t);
  if (r.length === 0) return 1;
  if (t <= r[0].t) return r[0].speed;
  for (let i = 1; i < r.length; i++) {
    if (t <= r[i].t) {
      const k = (t - r[i - 1].t) / (r[i].t - r[i - 1].t || 1);
      return r[i - 1].speed + (r[i].speed - r[i - 1].speed) * k;
    }
  }
  return r[r.length - 1].speed;
};

/** Source seconds consumed after f output frames. */
const srcOffset = (shot: ShotSpec, f: number): number => {
  const sp = shot.speed;
  if (sp === undefined || typeof sp === "number") return (f / FPS) * (sp ?? 1);
  let acc = 0;
  for (let i = 0; i < f; i++) acc += speedAt(sp, (i + 0.5) / FPS) / FPS;
  return acc;
};

export const shotFrames = (shot: ShotSpec): number => {
  const srcLen = shot.out - shot.in;
  const sp = shot.speed;
  if (sp === undefined || typeof sp === "number") return Math.max(1, Math.round((srcLen / (sp ?? 1)) * FPS));
  let acc = 0;
  let f = 0;
  while (acc < srcLen && f < 100000) {
    acc += speedAt(sp, (f + 0.5) / FPS) / FPS;
    f++;
  }
  return Math.max(1, f);
};

export type Segment = { from: number; frames: number; srcStart: number; rate: number };

/** Constant speed = one segment; a ramp = short constant-speed segments (6 frames). */
export const shotSegments = (shot: ShotSpec, len: number): Segment[] => {
  const sp = shot.speed;
  if (sp === undefined || typeof sp === "number") {
    return [{ from: 0, frames: len, srcStart: shot.in, rate: sp ?? 1 }];
  }
  const segs: Segment[] = [];
  const STEP = 6;
  for (let f = 0; f < len; f += STEP) {
    const frames = Math.min(STEP, len - f);
    const a = srcOffset(shot, f);
    const b = srcOffset(shot, f + frames);
    segs.push({ from: f, frames, srcStart: shot.in + a, rate: (b - a) / (frames / FPS) });
  }
  return segs;
};

export type Trans = { type: TransitionType; duration: number; direction: "left" | "right" | "up" | "down" };

const DEFAULT_DUR: Record<TransitionType, number> = { cut: 0, whip: 10, push: 16, zoomThrough: 18, flash: 10 };

export const parseTransition = (t: TransitionSpec | undefined): Trans => {
  if (t === undefined) return { type: "cut", duration: 0, direction: "left" };
  if (typeof t === "string") return { type: t, duration: DEFAULT_DUR[t], direction: "left" };
  return { type: t.type, duration: t.duration ?? DEFAULT_DUR[t.type], direction: t.direction ?? "left" };
};

/** Transitions that overlap two shots. Flash and cut do not. */
export const overlapOf = (t: Trans): number => (t.type === "whip" || t.type === "push" || t.type === "zoomThrough" ? t.duration : 0);

export type Item = {
  kind: "shot" | "endCard";
  shot?: ShotSpec;
  start: number;
  len: number;
  tin: Trans;
  overlapIn: number;
  segments: Segment[];
};

export type Timeline = { items: Item[]; total: number };

export const END_CARD_DEFAULT = 2.4;

export const buildTimeline = (cl: CutList): Timeline => {
  const items: Item[] = [];
  let prevEnd = 0;
  const push = (kind: Item["kind"], len: number, tin: Trans, shot?: ShotSpec) => {
    const prevLen = items.length ? items[items.length - 1].len : 0;
    let overlap = items.length ? Math.min(overlapOf(tin), len - 1, prevLen - 1) : 0;
    if (overlap < 0) overlap = 0;
    const start = items.length ? prevEnd - overlap : 0;
    items.push({
      kind,
      shot,
      start,
      len,
      tin: items.length ? tin : { type: "cut", duration: 0, direction: "left" },
      overlapIn: overlap,
      segments: shot ? shotSegments(shot, len) : [],
    });
    prevEnd = start + len;
  };
  for (const shot of cl.shots) push("shot", shotFrames(shot), parseTransition(shot.transitionIn), shot);
  if (cl.endCard) {
    push("endCard", Math.round((cl.endCard.duration ?? END_CARD_DEFAULT) * FPS), parseTransition(cl.endCard.transitionIn ?? "flash"));
  }
  return { items, total: prevEnd };
};
