import { FONT_FAMILY, SAFE } from "./constants";

let ctx: CanvasRenderingContext2D | null = null;
const measure100 = (text: string): number => {
  if (!ctx) ctx = document.createElement("canvas").getContext("2d")!;
  ctx.font = `900 100px ${FONT_FAMILY}`;
  return ctx.measureText(text).width;
};

export const STROKE_EM = 0.11; // outline width in em (centre-stroked, so half shows outside)
export const SHADOW_EM = 0.1; // hard ink shadow offset in em
export const SPACE_EM = 0.3;
export const LINE_EM = 1.08;

export type Fitted = {
  lines: string[][]; // words per line
  fontSize: number;
  lineWidths: number[]; // px, glyph advance only
  blockW: number; // px including stroke
  blockH: number; // px including stroke and shadow
};

const lineWidth100 = (words: string[]): number =>
  words.reduce((a, w) => a + measure100(w), 0) + SPACE_EM * 100 * Math.max(0, words.length - 1);

/** All splits of `words` into 1..maxLines contiguous lines. */
const splits = (words: string[], maxLines: number): string[][][] => {
  const out: string[][][] = [];
  const rec = (start: number, acc: string[][]) => {
    if (start === words.length) {
      out.push(acc);
      return;
    }
    if (acc.length >= maxLines) return;
    for (let end = start + 1; end <= words.length; end++) rec(end, [...acc, words.slice(start, end)]);
  };
  rec(0, []);
  return out;
};

/**
 * Pick the line breaks and the font size that make the biggest type fit inside maxW x maxH.
 * Because the size comes from the measured widest line, the block can never be wider than maxW.
 */
export const fitText = (
  text: string,
  maxW = SAFE.x1 - SAFE.x0,
  maxH = SAFE.y1 - SAFE.y0,
  maxFont = 150,
  maxLines = 3,
): Fitted => {
  maxW -= 14; // stroke and side-bearing slop
  const words = text.trim().split(/\s+/).filter(Boolean);
  let best: { score: number; f: Fitted } | null = null;
  for (const lines of splits(words, maxLines)) {
    const w100 = lines.map(lineWidth100);
    const widest = Math.max(...w100);
    const fW = maxW / (widest / 100 + STROKE_EM * 100 / 100);
    const fH = maxH / (lines.length * LINE_EM + STROKE_EM + SHADOW_EM);
    const fontSize = Math.floor(Math.min(maxFont, fW, fH));
    const score = fontSize - 10 * (lines.length - 1);
    if (!best || score > best.score) {
      const lineWidths = w100.map((w) => (w * fontSize) / 100);
      best = {
        score,
        f: {
          lines,
          fontSize,
          lineWidths,
          blockW: Math.max(...lineWidths) + STROKE_EM * fontSize,
          blockH: lines.length * LINE_EM * fontSize + (STROKE_EM + SHADOW_EM) * fontSize * 0.5,
        },
      };
    }
  }
  return best!.f;
};
