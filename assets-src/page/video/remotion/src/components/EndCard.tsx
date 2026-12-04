import React from "react";
import { AbsoluteFill, Img, spring, useCurrentFrame } from "remotion";
import { COLORS, FONT_FAMILY, FPS, SAFE } from "../constants";
import { clamp01 } from "../ease";
import { fitText, SHADOW_EM, STROKE_EM } from "../textfit";
import type { EndCardSpec } from "../types";

const outline = (fs: number, ink: string): React.CSSProperties => ({
  WebkitTextStroke: `${STROKE_EM * fs}px ${ink}`,
  paintOrder: "stroke fill",
  filter: `drop-shadow(0 ${SHADOW_EM * fs * 0.8}px 0 ${ink})`,
});

const Pop: React.FC<{ delay: number; children: React.ReactNode; style?: React.CSSProperties }> = ({ delay, children, style }) => {
  const f = useCurrentFrame() - delay;
  const s = spring({ frame: f, fps: FPS, config: { damping: 10, stiffness: 240, mass: 0.6 } });
  return <div style={{ opacity: clamp01(f / 3), transform: `translateY(${(1 - s) * 50}px) scale(${0.5 + 0.5 * s})`, ...style }}>{children}</div>;
};

export const EndCard: React.FC<{ spec: EndCardSpec; highlight: string; ink: string }> = ({ spec, highlight, ink }) => {
  const frame = useCurrentFrame();
  const boxW = SAFE.x1 - SAFE.x0;
  const huss = React.useMemo(() => fitText("HUSS", boxW, 400, 220, 1), [boxW]);
  const forBosses = React.useMemo(() => fitText("FOR BOSSES", boxW - 60, 300, 130, 1), [boxW]);
  const line = React.useMemo(() => (spec.line ? fitText(spec.line, boxW, 260, 56, 2) : null), [spec.line, boxW]);
  const cta = React.useMemo(() => fitText(spec.cta ?? "Search HUSS FOR BOSSES on Roblox", boxW - 100, 300, 58, 3), [spec.cta, boxW]);
  const text = (fit: { fontSize: number }, color: string, extra?: React.CSSProperties): React.CSSProperties => ({
    fontFamily: FONT_FAMILY,
    fontWeight: 900,
    fontSize: fit.fontSize,
    lineHeight: 1.08,
    color,
    textAlign: "center",
    whiteSpace: "nowrap",
    ...outline(fit.fontSize, ink),
    ...extra,
  });
  // Slow push-in on the whole card so it never sits dead still.
  const drift = 1 + 0.03 * clamp01(frame / 140);
  return (
    <AbsoluteFill style={{ background: `radial-gradient(circle at 50% 38%, ${COLORS.plate} 0%, #123b78 55%, ${ink} 100%)` }}>
      <AbsoluteFill style={{ transform: `scale(${drift})` }}>
        <div style={{ position: "absolute", left: SAFE.x0, width: boxW, top: SAFE.y0, height: SAFE.y1 - SAFE.y0, display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: 14 }}>
          {spec.image ? (
            <Pop delay={0}>
              <Img src={spec.image} style={{ width: 170, height: 170, objectFit: "contain" }} />
            </Pop>
          ) : null}
          <Pop delay={3}>
            <div style={text(huss, highlight === COLORS.flash ? COLORS.huss : highlight)}>HUSS</div>
          </Pop>
          <Pop delay={9}>
            <div style={text(forBosses, COLORS.white)}>FOR BOSSES</div>
          </Pop>
          {line ? (
            <Pop delay={16} style={{ marginTop: 20 }}>
              <div style={text(line, COLORS.white)}>
                {line.lines.map((l, i) => (
                  <div key={i}>{l.join(" ")}</div>
                ))}
              </div>
            </Pop>
          ) : null}
          <Pop delay={26} style={{ marginTop: 36, width: boxW - 60 }}>
            <div
              style={{
                background: COLORS.cash,
                border: `8px solid ${ink}`,
                borderRadius: 36,
                boxShadow: `0 14px 0 ${ink}`,
                padding: "26px 20px",
                display: "flex",
                flexDirection: "column",
                alignItems: "center",
              }}
            >
              <div style={text(cta, COLORS.white)}>
                {cta.lines.map((l, i) => (
                  <div key={i}>{l.join(" ")}</div>
                ))}
              </div>
            </div>
          </Pop>
        </div>
      </AbsoluteFill>
    </AbsoluteFill>
  );
};
