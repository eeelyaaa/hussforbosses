import React from "react";
import { spring, useCurrentFrame } from "remotion";
import { COLORS, FONT_FAMILY, FPS, SAFE, W } from "../constants";
import { clamp01 } from "../ease";
import { fitText, SHADOW_EM, STROKE_EM } from "../textfit";

export const NUMBER_POP_FRAMES = 66;

export const NumberPop: React.FC<{ text: string; strength: number; color: string; ink: string }> = ({ text, strength, color, ink }) => {
  const frame = useCurrentFrame();
  const fit = React.useMemo(() => fitText(text, SAFE.x1 - SAFE.x0 - 0.5 * 190, 400, 170 * strength, 1), [text, strength]);
  const fs = fit.fontSize;
  const s = spring({ frame, fps: FPS, config: { damping: 12, stiffness: 320, mass: 0.55 } });
  const rise = clamp01(frame / NUMBER_POP_FRAMES);
  const fade = 1 - clamp01((frame - (NUMBER_POP_FRAMES - 12)) / 12);
  const cx = Math.min(SAFE.x1 - fit.blockW / 2, Math.max(SAFE.x0 + fit.blockW / 2, W / 2));
  // Centre y 900 rising 90 px; the block (with pop overshoot) stays inside the safe box.
  const cy = 940 - 90 * rise;
  return (
    <div
      style={{
        position: "absolute",
        left: cx - fit.blockW / 2,
        top: cy - fit.blockH / 2,
        width: fit.blockW,
        height: fit.blockH,
        display: "flex",
        alignItems: "center",
        justifyContent: "center",
        opacity: fade * clamp01(frame / 2),
        transform: `scale(${0.3 + 0.7 * s}) rotate(${(1 - s) * -8}deg)`,
        fontFamily: FONT_FAMILY,
        fontWeight: 900,
        fontSize: fs,
        whiteSpace: "nowrap",
        color: COLORS.white,
        WebkitTextStroke: `${STROKE_EM * fs}px ${ink}`,
        paintOrder: "stroke fill",
      }}
    >
      {/* A cash-green plate (the game's cash plate) so the number reads on green grass too. */}
      <div style={{ position: "absolute", inset: `${-0.08 * fs}px ${-0.12 * fs}px`, background: color, border: `${0.07 * fs}px solid ${ink}`, borderRadius: 0.22 * fs, boxShadow: `0 ${0.1 * fs}px 0 ${ink}`, zIndex: -1 }} />
      {text}
    </div>
  );
};

export const NUMBER_DEFAULT_COLOR = COLORS.cash;
