import React from "react";
import { spring, useCurrentFrame } from "remotion";
import { COLORS, FONT_FAMILY, FPS, H, SAFE, W } from "../constants";
import { clamp01 } from "../ease";
import { fitText, LINE_EM, SHADOW_EM, SPACE_EM, STROKE_EM } from "../textfit";

export type CaptionProps = {
  text: string;
  highlight?: string;
  highlightColor: string;
  ink: string;
  /** Frames the caption stays (inside its Sequence). */
  hold: number;
  y?: "top" | "mid" | "low" | number;
  maxFont?: number;
};

const STAGGER = 4; // frames between words
const EXIT = 6;

export const placeBlock = (blockW: number, blockH: number, y: CaptionProps["y"]) => {
  const left = Math.min(SAFE.x1 - blockW, Math.max(SAFE.x0, W / 2 - blockW / 2));
  let top: number;
  if (y === "mid") top = (SAFE.y0 + SAFE.y1) / 2 - blockH / 2;
  else if (y === "low") top = SAFE.y1 - 18 - blockH;
  else if (typeof y === "number") top = y - blockH / 2;
  else top = SAFE.y0 + 18;
  top = Math.min(SAFE.y1 - blockH, Math.max(SAFE.y0, top));
  return { left, top };
};

export const Caption: React.FC<CaptionProps> = ({ text, highlight, highlightColor, ink, hold, y, maxFont }) => {
  const frame = useCurrentFrame();
  const fit = React.useMemo(() => fitText(text, SAFE.x1 - SAFE.x0, SAFE.y1 - SAFE.y0, maxFont ?? 150), [text, maxFont]);
  const { left, top } = placeBlock(fit.blockW, fit.blockH, y);
  const hl = new Set((highlight ?? "").toUpperCase().split(/\s+/).filter(Boolean));
  const fs = fit.fontSize;
  let wordIndex = 0;

  const exitK = clamp01((frame - (hold - EXIT)) / EXIT);
  const groupOpacity = 1 - exitK;
  const groupScale = 1 - 0.12 * exitK;

  return (
    <div
      style={{
        position: "absolute",
        left,
        top,
        width: fit.blockW,
        height: fit.blockH,
        opacity: groupOpacity,
        transform: `scale(${groupScale})`,
        transformOrigin: "50% 50%",
        fontFamily: FONT_FAMILY,
        fontWeight: 900,
        fontSize: fs,
        lineHeight: `${LINE_EM * fs}px`,
        textAlign: "center",
        whiteSpace: "nowrap",
      }}
    >
      {fit.lines.map((line, li) => (
        <div key={li} style={{ display: "flex", justifyContent: "center", gap: SPACE_EM * fs, height: LINE_EM * fs }}>
          {line.map((word, wi) => {
            const idx = wordIndex++;
            const f = frame - idx * STAGGER;
            const s = spring({ frame: f, fps: FPS, config: { damping: 11, stiffness: 260, mass: 0.5 } });
            const op = clamp01(f / 2);
            const isHl = hl.has(word.toUpperCase().replace(/[^A-Z0-9$+,.]/g, ""));
            return (
              <span
                key={wi}
                style={{
                  display: "inline-block",
                  opacity: op,
                  transform: `translateY(${(1 - s) * 0.5 * fs}px) scale(${0.35 + 0.65 * s})`,
                  color: isHl ? highlightColor : COLORS.white,
                  WebkitTextStroke: `${STROKE_EM * fs}px ${ink}`,
                  paintOrder: "stroke fill",
                  filter: `drop-shadow(0 ${SHADOW_EM * fs * 0.8}px 0 ${ink})`,
                  textTransform: "uppercase",
                }}
              >
                {word}
              </span>
            );
          })}
        </div>
      ))}
    </div>
  );
};
