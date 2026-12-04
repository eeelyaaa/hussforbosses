import React from "react";
import { AbsoluteFill, OffthreadVideo, Sequence, useCurrentFrame } from "remotion";
import { H, W } from "../constants";
import { cameraAt } from "../effects";
import { clamp01, easePush, easeWhip, easeZoomIn, easeZoomOut } from "../ease";
import type { Item, Trans } from "../timeline";

type Pose = { x: number; y: number; scale: number; opacity: number; blurX: number; blur: number; dim: number };
const REST: Pose = { x: 0, y: 0, scale: 1, opacity: 1, blurX: 0, blur: 0, dim: 0 };

/** Incoming layer pose at progress k (0 = just arriving, 1 = settled). */
const incoming = (t: Trans, k: number): Pose => {
  if (t.type === "whip") {
    const e = easeWhip(k);
    const sign = t.direction === "right" ? -1 : 1;
    return { ...REST, x: sign * (1 - e) * W, scale: 1 + 0.06 * (1 - e), blurX: 90 * Math.sin(Math.PI * clamp01(k)) };
  }
  if (t.type === "push") {
    const e = easePush(k);
    return t.direction === "up" || t.direction === "down"
      ? { ...REST, y: (t.direction === "up" ? 1 : -1) * (1 - e) * H }
      : { ...REST, y: (1 - e) * H };
  }
  if (t.type === "zoomThrough") {
    const e = easeZoomIn(k);
    return { ...REST, scale: 0.78 + 0.22 * e, opacity: clamp01(k * 3), blur: 14 * (1 - e) };
  }
  return REST;
};

/** Outgoing layer pose at progress k. */
const outgoing = (t: Trans, k: number): Pose => {
  if (t.type === "whip") {
    const e = easeWhip(k);
    const sign = t.direction === "right" ? 1 : -1;
    return { ...REST, x: sign * e * W, scale: 1 + 0.06 * e, blurX: 90 * Math.sin(Math.PI * clamp01(k)) };
  }
  if (t.type === "push") {
    const e = easePush(k);
    return { ...REST, y: -e * H * 0.3, scale: 1 - 0.06 * e, dim: 0.55 * e };
  }
  if (t.type === "zoomThrough") {
    const e = easeZoomOut(k);
    return { ...REST, scale: 1 + 2.4 * e, opacity: 1 - clamp01((k - 0.45) / 0.55), blur: 26 * e };
  }
  return REST;
};

const videoBox = (shot: NonNullable<Item["shot"]>): React.CSSProperties => {
  const fit = shot.fit ?? "cover";
  const zoom = shot.zoom ?? 1;
  const pos = `${(shot.x ?? 0.5) * 100}% ${(shot.y ?? 0.5) * 100}%`;
  if (fit === "rot90") {
    // Footage recorded sideways: lay a 1920 x 1080 box on its side so it fills 1080 x 1920.
    return {
      position: "absolute",
      left: (W - H) / 2,
      top: (H - W) / 2,
      width: H,
      height: W,
      transform: `rotate(${shot.rotate === "ccw" ? -90 : 90}deg) scale(${zoom})`,
      objectFit: "cover",
      objectPosition: pos,
    };
  }
  return {
    position: "absolute",
    left: 0,
    top: 0,
    width: W,
    height: H,
    objectFit: "cover",
    objectPosition: pos,
    transform: zoom !== 1 ? `scale(${zoom})` : undefined,
    transformOrigin: pos,
  };
};

export const ShotLayer: React.FC<{
  item: Item;
  index: number;
  nextTin: Trans | null;
  nextOverlap: number;
  children?: React.ReactNode;
}> = ({ item, index, nextTin, nextOverlap, children }) => {
  const f = useCurrentFrame();
  let pose: Pose = REST;
  let z = 10 + index * 2;
  const inD = item.overlapIn;
  if (inD > 0 && f < inD) pose = incoming(item.tin, f / inD);
  const outStart = item.len - nextOverlap;
  if (nextTin && nextOverlap > 0 && f >= outStart) {
    pose = outgoing(nextTin, (f - outStart) / nextOverlap);
    if (nextTin.type === "zoomThrough") z = 10 + (index + 1) * 2 + 1; // goes through on top
  }
  const cam = cameraAt(item.shot?.effects, f);
  const filterId = `blur-${index}`;
  const filters: string[] = [];
  if (pose.blurX > 0.5) filters.push(`url(#${filterId})`);
  if (pose.blur > 0.5) filters.push(`blur(${pose.blur}px)`);
  const transform = `translate(${pose.x}px, ${pose.y}px) scale(${pose.scale})`;

  return (
    <AbsoluteFill style={{ zIndex: z, transform, opacity: pose.opacity, filter: filters.join(" ") || undefined, overflow: "hidden", backgroundColor: "#101820" }}>
      {pose.blurX > 0.5 ? (
        <svg width={0} height={0} style={{ position: "absolute" }}>
          <filter id={filterId} x="-20%" y="0" width="140%" height="100%">
            <feGaussianBlur stdDeviation={`${pose.blurX} 0`} />
          </filter>
        </svg>
      ) : null}
      <AbsoluteFill style={{ transform: `translate(${cam.x}px, ${cam.y}px) rotate(${cam.rot}deg) scale(${cam.scale})` }}>
        {item.shot
          ? item.segments.map((s, i) => (
              <Sequence key={i} from={s.from} durationInFrames={s.frames} layout="none">
                <OffthreadVideo
                  src={item.shot!.src}
                  muted
                  startFrom={Math.round(s.srcStart * 60)}
                  playbackRate={s.rate}
                  style={videoBox(item.shot!)}
                />
              </Sequence>
            ))
          : children}
      </AbsoluteFill>
      {pose.dim > 0 ? <AbsoluteFill style={{ backgroundColor: `rgba(0,0,0,${pose.dim})` }} /> : null}
    </AbsoluteFill>
  );
};
