// Resolve a cut list for rendering: give every media file a flat id, write .cache/media-map.json
// (id -> absolute path, served by scripts/serve-media.mjs) and rewrite src to a http URL;
// fill audio durations with ffprobe. Nothing is copied.
// Usage: node scripts/prepare.mjs <cutlist.json>   -> prints the path of the props file.
import fs from "node:fs";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, ".."); // .../remotion
const assetsRoot = path.resolve(root, "..", "..", ".."); // game repo assets-src/
const cutPath = path.resolve(process.argv[2]);
const cl = JSON.parse(fs.readFileSync(cutPath, "utf8"));
const PORT = process.env.HUSS_MEDIA_PORT ?? "3399";
const map = {};

const seen = new Map();
const stage = (p) => {
  if (!p) return p;
  if (seen.has(p)) return seen.get(p);
  const abs = path.isAbsolute(p) ? p : path.resolve(assetsRoot, p);
  if (!fs.existsSync(abs)) throw new Error(`media not found: ${p} (looked at ${abs})`);
  const flat = abs.replace(/^[a-zA-Z]:/, "").replace(/[^a-zA-Z0-9.]+/g, "_").replace(/^_+/, "");
  map[flat] = abs;
  const rel = `http://127.0.0.1:${PORT}/f/${flat}`;
  seen.set(p, rel);
  return rel;
};

const probe = (abs) =>
  parseFloat(execFileSync("ffprobe", ["-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", abs]).toString().trim());

for (const s of cl.shots ?? []) s.src = stage(s.src);
if (cl.endCard?.image) cl.endCard.image = stage(cl.endCard.image);
for (const a of cl.audio ?? []) {
  const abs = path.isAbsolute(a.src) ? a.src : path.join(assetsRoot, a.src);
  if (a.duration === undefined) a.duration = probe(abs);
  a.src = stage(a.src);
}
if (process.env.HUSS_DEBUG_BOX === "1") cl.debugSafeBox = true;
if (process.env.HUSS_DEBUG_BOX === "0") cl.debugSafeBox = false;

const outDir = path.join(root, ".cache");
fs.mkdirSync(outDir, { recursive: true });
const out = path.join(outDir, `${path.basename(cutPath, ".json")}.props.json`);
fs.writeFileSync(path.join(outDir, "media-map.json"), JSON.stringify(map));
fs.writeFileSync(out, JSON.stringify(cl, null, 2));
console.log(out);
