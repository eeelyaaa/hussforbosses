import React from "react";
import { Composition } from "remotion";
import { FPS, H, W } from "./constants";
import { buildTimeline } from "./timeline";
import type { CutList } from "./types";
import { Vertical } from "./Vertical";

const empty: CutList = { name: "empty", shots: [{ src: "media/none.mp4", in: 0, out: 1 }] };

export const Root: React.FC = () => (
  <Composition
    id="Vertical"
    component={Vertical}
    width={W}
    height={H}
    fps={FPS}
    durationInFrames={60}
    defaultProps={empty}
    calculateMetadata={({ props }) => ({ durationInFrames: Math.max(1, buildTimeline(props).total) })}
  />
);
