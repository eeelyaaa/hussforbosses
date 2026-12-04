import React from "react";
import { H, SAFE, W } from "../constants";

export const DebugSafeBox: React.FC = () => (
  <svg width={W} height={H} style={{ position: "absolute", left: 0, top: 0, zIndex: 1000, pointerEvents: "none" }}>
    <rect x={SAFE.x0} y={SAFE.y0} width={SAFE.x1 - SAFE.x0} height={SAFE.y1 - SAFE.y0} fill="rgba(0,255,255,0.06)" stroke="#00FFFF" strokeWidth={4} strokeDasharray="24 12" />
    <line x1={W / 2} y1={0} x2={W / 2} y2={H} stroke="#00FFFF" strokeWidth={2} opacity={0.5} />
    <text x={SAFE.x0 + 10} y={SAFE.y0 - 10} fill="#00FFFF" fontSize={28} fontFamily="monospace">safe box x120..888 y288..1248</text>
  </svg>
);
