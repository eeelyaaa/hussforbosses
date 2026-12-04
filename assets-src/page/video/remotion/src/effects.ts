import { FPS } from "./constants";
import { clamp01, easeImpact, easeSettle } from "./ease";
import type { EffectSpec } from "./types";

export type Cam = { scale: number; x: number; y: number; rot: number };

/** Punch-in: fast ease up over 4 frames, slower settle back over 16. */
const punch = (frame: number, at: number, strength: number) => {
  const d = frame - at;
  if (d < 0) return 0;
  const up = clamp01(d / 4);
  const down = clamp01((d - 4) / 16);
  return strength * easeImpact(up) * (1 - easeSettle(down));
};

const shake = (frame: number, at: number, amp: number) => {
  const d = frame - at;
  const dur = 26;
  if (d < 0 || d > dur) return { x: 0, y: 0, rot: 0, env: 0 };
  const env = Math.pow(1 - d / dur, 2);
  return {
    x: amp * env * (Math.sin(d * 2.9) * 0.7 + Math.sin(d * 5.3 + 1) * 0.3),
    y: amp * env * (Math.cos(d * 3.7) * 0.7 + Math.cos(d * 6.1 + 2) * 0.3),
    rot: 0.5 * (amp / 18) * env * Math.sin(d * 2.1 + 0.5),
    env,
  };
};

/** Camera transform from the shot's punchIn and shake effects. `frame` is the shot-local frame. */
export const cameraAt = (effects: EffectSpec[] | undefined, frame: number): Cam => {
  let scale = 1;
  let x = 0;
  let y = 0;
  let rot = 0;
  for (const e of effects ?? []) {
    const at = Math.round(e.at * FPS);
    if (e.type === "punchIn") scale += punch(frame, at, e.strength ?? 0.04);
    if (e.type === "shake") {
      const amp = e.strength ?? 18;
      const s = shake(frame, at, amp);
      x += s.x;
      y += s.y;
      rot += s.rot;
      scale += (2.2 * amp * s.env) / 1080; // cover the edges the shake would show
    }
  }
  return { scale, x, y, rot };
};
