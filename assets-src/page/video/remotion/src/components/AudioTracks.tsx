import React from "react";
import { Audio, Sequence } from "remotion";
import { FPS } from "../constants";
import { clamp01 } from "../ease";
import type { AudioTrack } from "../types";

const ATTACK = 8;
const RELEASE = 36;

export const AudioTracks: React.FC<{ tracks: AudioTrack[]; total: number }> = ({ tracks, total }) => {
  const byId = new Map(tracks.filter((t) => t.id).map((t) => [t.id!, t]));
  return (
    <>
      {tracks.map((t, i) => {
        const startF = Math.round(t.at * FPS);
        const fromSec = t.from ?? 0;
        const avail = t.duration !== undefined ? Math.round((t.duration - fromSec) * FPS) : total;
        const dur = Math.max(1, Math.min(avail, total - startF));
        const base = t.volume ?? 1;
        const master = t.duckUnder ? byId.get(t.duckUnder) : undefined;
        const duckGain = Math.pow(10, (t.duckDb ?? -12) / 20);
        const mStart = master ? Math.round(master.at * FPS) : 0;
        const mEnd = master ? mStart + Math.round(((master.duration ?? 0) - (master.from ?? 0)) * FPS) : 0;
        const fadeInF = Math.round((t.fadeIn ?? 0) * FPS);
        const fadeOutF = Math.round((t.fadeOut ?? 0) * FPS);
        return (
          <Sequence key={i} from={startF} durationInFrames={dur} layout="none">
            <Audio
              src={t.src}
              startFrom={Math.round(fromSec * FPS)}
              volume={(local) => {
                const abs = local + startF;
                let g = base;
                if (fadeInF > 0) g *= clamp01(local / fadeInF);
                if (fadeOutF > 0) g *= clamp01((total - abs) / fadeOutF);
                if (master) {
                  const down = clamp01((abs - mStart) / ATTACK);
                  const up = clamp01((abs - mEnd) / RELEASE);
                  const k = Math.max(0, down - up); // 0 outside the master, 1 while it plays
                  g *= 1 + (duckGain - 1) * k;
                }
                return g;
              }}
            />
          </Sequence>
        );
      })}
    </>
  );
};
