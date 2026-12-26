// Writes scripts/lib/vault_drill_ring.png: the gauge band at 128 fill levels (16x8 cells of 128 px).
// Fill starts lower left (225 degrees clockwise from the top) and grows clockwise. White takes the
// draw colour; the black edge stays black. Run from the mod folder: node tools/make_ring.cjs
const fs = require("fs"), zlib = require("zlib");
const CELL = 128, COLS = 16, FRAMES = 128, WIDTH = CELL * COLS, HEIGHT = CELL * (FRAMES / COLS), AA = 4;
const OUTER = 62, INNER = OUTER * 37 / 51.5, EDGE = 1.8, EDGE_ALPHA = 0.6; // sizes measured from the game

const raw = Buffer.alloc((WIDTH * 4 + 1) * HEIGHT); // one filter byte (0) per row
for (let i = 1; i < FRAMES; i++) { // level 0 stays empty
  const sweep = (i / (FRAMES - 1)) * 2 * Math.PI;
  for (let py = 0; py < CELL; py++) for (let px = 0; px < CELL; px++) {
    let white = 0, black = 0;
    for (let s = 0; s < AA * AA; s++) {
      const x = px + ((s % AA) + 0.5) / AA - CELL / 2, y = py + (Math.floor(s / AA) + 0.5) / AA - CELL / 2;
      const r = Math.hypot(x, y);
      if (r > OUTER || r < INNER) continue;
      const a = (Math.atan2(x, -y) - 1.25 * Math.PI + 4 * Math.PI) % (2 * Math.PI);
      if (a > sweep) continue;
      const nearEnd = i < FRAMES - 1 && Math.min(a, sweep - a) * r < EDGE;
      if (r > OUTER - EDGE || r < INNER + EDGE || nearEnd) black++; else white++;
    }
    const n = white + black * EDGE_ALPHA;
    if (!n) continue;
    const at = (Math.floor(i / COLS) * CELL + py) * (WIDTH * 4 + 1) + 1 + ((i % COLS) * CELL + px) * 4;
    raw.fill(Math.round((255 * white) / n), at, at + 3);
    raw[at + 3] = Math.round((255 * n) / (AA * AA));
  }
}

function chunk(type, data) {
  const body = Buffer.concat([Buffer.from(type), data]), out = Buffer.alloc(8 + body.length);
  out.writeUInt32BE(data.length, 0);
  body.copy(out, 4);
  out.writeUInt32BE(zlib.crc32(body), 4 + body.length);
  return out;
}
const header = Buffer.alloc(13);
header.writeUInt32BE(WIDTH, 0);
header.writeUInt32BE(HEIGHT, 4);
header.set([8, 6, 0, 0, 0], 8); // 8-bit RGBA
fs.writeFileSync("scripts/lib/vault_drill_ring.png", Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]),
  chunk("IHDR", header), chunk("IDAT", zlib.deflateSync(raw, { level: 9 })), chunk("IEND", Buffer.alloc(0))]));
