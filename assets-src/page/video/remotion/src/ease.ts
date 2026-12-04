import { Easing } from "remotion";

export const clamp01 = (x: number) => Math.min(1, Math.max(0, x));
export const easeWhip = Easing.bezier(0.85, 0, 0.15, 1);
export const easePush = Easing.bezier(0.22, 1, 0.36, 1);
export const easeZoomOut = Easing.bezier(0.7, 0, 0.84, 0); // slow start, fast end (going through)
export const easeZoomIn = Easing.bezier(0.16, 1, 0.3, 1);
export const easeImpact = Easing.bezier(0.2, 0.9, 0.2, 1);
export const easeSettle = Easing.bezier(0.45, 0, 0.2, 1);
