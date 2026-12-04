// Tiny static server (with Range support) for the media a cut list uses.
// Usage: node scripts/serve-media.mjs <port> <media-map.json>
import fs from "node:fs";
import http from "node:http";

const port = Number(process.argv[2] ?? 3399);
const map = JSON.parse(fs.readFileSync(process.argv[3], "utf8"));
const types = { ".mp4": "video/mp4", ".mov": "video/quicktime", ".mp3": "audio/mpeg", ".wav": "audio/wav", ".png": "image/png", ".jpg": "image/jpeg" };

http
  .createServer((req, res) => {
    const id = decodeURIComponent((req.url ?? "").replace(/^\/f\//, "").split("?")[0]);
    const file = map[id];
    if (!file || !fs.existsSync(file)) {
      res.writeHead(404).end("not found");
      return;
    }
    const size = fs.statSync(file).size;
    const ext = file.slice(file.lastIndexOf(".")).toLowerCase();
    const base = { "Content-Type": types[ext] ?? "application/octet-stream", "Accept-Ranges": "bytes", "Access-Control-Allow-Origin": "*" };
    const m = /bytes=(\d*)-(\d*)/.exec(req.headers.range ?? "");
    if (m) {
      const start = m[1] ? Number(m[1]) : size - Number(m[2]);
      const end = m[1] && m[2] ? Number(m[2]) : size - 1;
      res.writeHead(206, { ...base, "Content-Range": `bytes ${start}-${end}/${size}`, "Content-Length": end - start + 1 });
      fs.createReadStream(file, { start, end }).pipe(res);
    } else {
      res.writeHead(200, { ...base, "Content-Length": size });
      fs.createReadStream(file).pipe(res);
    }
  })
  .listen(port, "127.0.0.1", () => console.log(`media server on ${port}`));
