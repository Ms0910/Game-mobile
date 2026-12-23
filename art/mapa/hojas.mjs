// Dibuja las láminas recortadas de las plantas: node hojas.mjs <carpeta de salida>   (necesita pngjs)
// pino.png, una rama de pino; hojas.png, un ramillete de hojas; hierba.png, una mata.
import fs from 'fs';
import path from 'path';
import { createRequire } from 'module';
const { PNG } = createRequire(path.join(process.cwd(), 'x.js'))('pngjs');
const SIZE = 512, S = 2, N = SIZE * S;
let seed = 7;
const rnd = (a = 0, b = 1) => { seed = (seed * 1664525 + 1013904223) >>> 0; return a + (b - a) * seed / 4294967296; };

/** Lienzo al doble de tamaño; se reduce al guardar. */
function canvas() {
  const rgb = new Float32Array(N * N * 3), a = new Uint8Array(N * N);
  const dot = (x, y, r, c) => {
    for (let j = Math.max(0, Math.floor(y - r)); j <= Math.min(N - 1, y + r); j++) for (let i = Math.max(0, Math.floor(x - r)); i <= Math.min(N - 1, x + r); i++) {
      if ((i - x) ** 2 + (j - y) ** 2 > r * r) continue;
      const k = j * N + i; a[k] = 1; rgb.set(c, k * 3);
    }
  };
  /** Trazo que se afina: de (x, y) hacia el ángulo, con curva. */
  const stroke = (x, y, angle, length, wide, thin, bend, c0, c1) => {
    const steps = Math.ceil(length / 1.2);
    for (let s = 0; s <= steps; s++) {
      const t = s / steps;
      dot(x, y, Math.max(0.8, wide + (thin - wide) * t), c0.map((v, k) => v + (c1[k] - v) * t));
      x += Math.cos(angle) * length / steps; y += Math.sin(angle) * length / steps; angle += bend / steps;
    }
    return [x, y];
  };
  const save = file => {
    const out = new PNG({ width: SIZE, height: SIZE });
    let mean = [0, 0, 0], n = 0;
    for (let k = 0; k < N * N; k++) if (a[k]) { n++; for (let c = 0; c < 3; c++) mean[c] += rgb[k * 3 + c]; }
    mean = mean.map(v => v / n);
    for (let y = 0; y < SIZE; y++) for (let x = 0; x < SIZE; x++) {
      let on = 0; const c = [0, 0, 0];
      for (let j = 0; j < S; j++) for (let i = 0; i < S; i++) { const k = (y * S + j) * N + x * S + i; if (a[k]) { on++; for (let q = 0; q < 3; q++) c[q] += rgb[k * 3 + q]; } }
      // Donde no hay nada, el color medio: así no salen bordes negros de lejos.
      out.data.set([...(on ? c.map(v => v / on) : mean).map(v => Math.max(0, Math.min(255, Math.round(v)))), Math.round(255 * on / (S * S))], (y * SIZE + x) * 4);
    }
    fs.writeFileSync(file, PNG.sync.write(out));
    console.log(path.basename(file), 'cubre', (100 * n / N / N).toFixed(0) + ' %');
  };
  return { dot, stroke, save };
}
const out = process.argv[2];
fs.mkdirSync(out, { recursive: true });
const up = -Math.PI / 2;
const shade = (c, k) => c.map(v => v * k);

{ // Rama de pino: nace abajo en el centro y crece hacia arriba, con ramitas a los lados llenas de agujas.
  const g = canvas(), wood = [70, 52, 38];
  const needles = (x, y, angle, length, size) => {
    const n = Math.floor(length / 5);
    for (let i = 0; i < n; i++) {
      const t = i / n, px = x + Math.cos(angle) * length * t, py = y + Math.sin(angle) * length * t;
      for (const side of [-1, 1]) {
        const green = shade([92, 128, 74], rnd(0.55, 1.15));
        g.stroke(px, py, angle + side * rnd(0.5, 0.95), size * rnd(0.7, 1.15) * (1 - t * 0.35), 3.0, 1.2, side * -0.25, shade(green, 0.7), green);
      }
    }
  };
  for (let i = 0; i < 15; i++) {
    const t = i / 15, y = N * (0.97 - 0.80 * t), length = N * 0.46 * (1 - t * 0.78) * rnd(0.85, 1.05);
    for (const side of [-1, 1]) {
      const angle = up + side * (1.12 - t * 0.35 + rnd(-0.08, 0.08));
      g.stroke(N / 2, y, angle, length, 5, 2, side * 0.12, wood, wood);
      needles(N / 2, y, angle, length, 50);
    }
  }
  g.stroke(N / 2, N * 0.995, up, N * 0.93, 9, 3, 0, wood, wood);
  needles(N / 2, N * 0.9, up, N * 0.82, 46);
  g.save(path.join(out, 'pino.png'));
}
{ // Ramillete de hojas anchas.
  const g = canvas(), wood = [66, 50, 36], tips = [];
  for (let i = 0; i < 17; i++) {
    const angle = i / 17 * Math.PI * 2 + rnd(-0.2, 0.2), length = N * rnd(0.20, 0.40);
    g.stroke(N / 2, N / 2, angle, length, 6, 2, rnd(-0.6, 0.6), wood, wood);
    for (let k = 0; k < 13; k++) { const t = rnd(0.15, 1.05); tips.push([N / 2 + Math.cos(angle) * length * t, N / 2 + Math.sin(angle) * length * t, angle]); }
  }
  tips.sort(() => rnd() - 0.5);
  tips.forEach(([x, y, base], i) => {
    const angle = base + rnd(-1.3, 1.3), size = rnd(48, 78), wide = size * rnd(0.24, 0.32), tone = shade([104, 132, 58], 0.5 + 0.65 * i / tips.length + rnd(-0.1, 0.1));
    for (let s = 0; s <= 40; s++) {
      const t = s / 40, r = wide * Math.sin(Math.PI * Math.min(1, t * 0.92 + 0.06)) ** 0.8;
      const px = x + Math.cos(angle) * size * t, py = y + Math.sin(angle) * size * t;
      if (px - r < 3 || py - r < 3 || px + r > N - 3 || py + r > N - 3) continue;
      g.dot(px, py, Math.max(1, r), shade(tone, 0.85 + 0.25 * t));
    }
    g.stroke(x, y, angle, size * 0.85, 1.6, 0.8, 0, shade(tone, 0.72), shade(tone, 0.8));
  });
  g.save(path.join(out, 'hojas.png'));
}
{ // Mata de hierba.
  const g = canvas();
  for (let i = 0; i < 95; i++) {
    const x = N * (0.5 + rnd(-0.40, 0.40)), away = (x / N - 0.5) * 2;
    const tone = shade([120, 138, 66], 0.5 + 0.6 * i / 95 + rnd(-0.1, 0.1));
    g.stroke(x, N * 0.998, up + away * 0.28 + rnd(-0.14, 0.14), N * rnd(0.42, 0.93) * (1 - Math.abs(away) * 0.35), rnd(7, 11), 1, away * 0.55 + rnd(-0.4, 0.4), shade(tone, 0.5), shade(tone, 1.15));
  }
  g.save(path.join(out, 'hierba.png'));
}
