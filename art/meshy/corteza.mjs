// Desenrolla la corteza del tronco del árbol seco de Meshy y la hace repetible, para otros árboles:
//   node corteza.mjs <modelo.glb> <carpeta de salida>
// Deja corteza_color.png y corteza_relieve.png. Coge el tramo de tronco sin raíces, hueco ni rama partida.
// Necesita los mismos paquetes que aligerar.mjs.
import fs from 'fs';
import path from 'path';
import { createRequire } from 'module';
const need = createRequire(path.join(process.cwd(), 'x.js'));
const { NodeIO } = need('@gltf-transform/core');
const { ALL_EXTENSIONS } = need('@gltf-transform/extensions');
const jpeg = need('jpeg-js');
const { PNG } = need('pngjs');

/** Tramo que se usa, en unidades del modelo y en grados alrededor del tronco (0 = +x, 90 = +z). */
const LOW = -0.60, HIGH = -0.12, FROM = 22, TO = 228;
const SIZE = 1024;
/** Parte de más que se funde con el borde contrario para que no se note la repetición. */
const OVER = 0.22;
const FULL = Math.round(SIZE * (1 + OVER));

const [, , input, out] = process.argv;
fs.mkdirSync(out, { recursive: true });
const doc = await new NodeIO().registerExtensions(ALL_EXTENSIONS).read(input);
const prim = doc.getRoot().listMeshes()[0].listPrimitives()[0], material = prim.getMaterial();
const pos = prim.getAttribute('POSITION').getArray(), nor = prim.getAttribute('NORMAL').getArray(), uv = prim.getAttribute('TEXCOORD_0').getArray();
const idx = prim.getIndices().getArray();
const src = jpeg.decode(Buffer.from(material.getBaseColorTexture().getImage()), { maxMemoryUsageInMB: 4096, maxResolutionInMP: 200 });
const linear = Float32Array.from({ length: 256 }, (_, i) => { const c = i / 255; return c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4; });
const toByte = c => Math.round(255 * Math.min(1, c <= 0.0031308 ? c * 12.92 : 1.055 * c ** (1 / 2.4) - 0.055));

// Centro del tronco a cada altura: se sigue desde abajo, contando solo lo que queda cerca del centro anterior
// (así no se cuelan las ramas que cuelgan).
const SLICES = 40, slices = Array.from({ length: SLICES }, () => []);
const sliceOf = y => (y - LOW) / (HIGH - LOW) * (SLICES - 1);
for (let i = 0; i < pos.length; i += 3) {
  const s = Math.round(sliceOf(pos[i + 1]));
  if (s >= 0 && s < SLICES) slices[s].push([pos[i], pos[i + 2]]);
}
const middle = list => { const m = list.slice().sort((p, q) => p - q); return (m[Math.floor(m.length * 0.02)] + m[Math.floor(m.length * 0.98)]) / 2; };
let last = [middle(slices[0].map(p => p[0])), middle(slices[0].map(p => p[1]))];
const centers = slices.map(list => {
  const near = list.filter(p => Math.hypot(p[0] - last[0], p[1] - last[1]) < 0.19);
  return last = [middle(near.map(p => p[0])), middle(near.map(p => p[1]))];
});
const soft = centers.map((_, i) => { let x = 0, z = 0, n = 0; for (let j = Math.max(0, i - 5); j <= Math.min(SLICES - 1, i + 5); j++) { x += centers[j][0]; z += centers[j][1]; n++; } return [x / n, z / n]; });
const centerAt = y => { const s = Math.max(0, Math.min(SLICES - 1.001, sliceOf(y))), i = Math.floor(s), f = s - i; return [soft[i][0] * (1 - f) + soft[i + 1][0] * f, soft[i][1] * (1 - f) + soft[i + 1][1] * f]; };
console.log('centros', soft.filter((_, i) => i % 13 === 0).map(c => c.map(v => v.toFixed(3)).join(',')).join(' | '));

// --- Desenrollar --------------------------------------------------------------------
const light = new Float32Array(FULL * FULL), nx = new Float32Array(FULL * FULL), ny = new Float32Array(FULL * FULL), depth = new Float32Array(FULL * FULL).fill(-1);
function place(i) {
  const [cx, cz] = centerAt(pos[i * 3 + 1]), x = pos[i * 3] - cx, z = pos[i * 3 + 2] - cz;
  let a = Math.atan2(z, x) * 180 / Math.PI;
  if (a < -45) a += 360;
  // Visto desde fuera, el ángulo crece hacia la izquierda.
  return [(TO - a) / (TO - FROM) * FULL, (HIGH - pos[i * 3 + 1]) / (HIGH - LOW) * FULL, Math.hypot(x, z), a * Math.PI / 180];
}
for (let i = 0; i < idx.length; i += 3) {
  const v = [idx[i], idx[i + 1], idx[i + 2]];
  if (v.every(k => pos[k * 3 + 1] < LOW) || v.every(k => pos[k * 3 + 1] > HIGH)) continue;
  const [a, b, c] = v.map(place);
  if (Math.max(a[2], b[2], c[2]) > 0.28 || Math.max(a[0], b[0], c[0]) - Math.min(a[0], b[0], c[0]) > FULL / 4) continue;
  const area = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1]);
  if (Math.abs(area) < 1e-9) continue;
  for (let y = Math.max(0, Math.floor(Math.min(a[1], b[1], c[1]))); y <= Math.min(FULL - 1, Math.ceil(Math.max(a[1], b[1], c[1]))); y++) for (let x = Math.max(0, Math.floor(Math.min(a[0], b[0], c[0]))); x <= Math.min(FULL - 1, Math.ceil(Math.max(a[0], b[0], c[0]))); x++) {
    const wb = ((x - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (y - a[1])) / area, wc = ((b[0] - a[0]) * (y - a[1]) - (x - a[0]) * (b[1] - a[1])) / area, wa = 1 - wb - wc;
    if (wa < -1e-4 || wb < -1e-4 || wc < -1e-4) continue;
    const r = a[2] * wa + b[2] * wb + c[2] * wc, at = y * FULL + x;
    if (r <= depth[at]) continue;
    depth[at] = r;
    const w = [wa, wb, wc], mixed = (arr, step, k) => w.reduce((s, q, j) => s + q * arr[v[j] * step + k], 0);
    const n = [0, 1, 2].map(k => mixed(nor, 3, k)), t = a[3] * wa + b[3] * wb + c[3] * wc;
    const out3 = Math.max(0.2, n[0] * Math.cos(t) + n[2] * Math.sin(t));
    nx[at] = (n[0] * Math.sin(t) - n[2] * Math.cos(t)) / out3;
    ny[at] = n[1] / out3;
    const s = (Math.min(src.height - 1, Math.floor(mixed(uv, 2, 1) * src.height)) * src.width + Math.min(src.width - 1, Math.floor(mixed(uv, 2, 0) * src.width))) * 4;
    light[at] = 0.2126 * linear[src.data[s]] + 0.7152 * linear[src.data[s + 1]] + 0.0722 * linear[src.data[s + 2]];
  }
}
let holes = 0;
for (let i = 0; i < depth.length; i++) if (depth[i] < 0) { holes++; if (i) { light[i] = light[i - 1]; nx[i] = nx[i - 1]; ny[i] = ny[i - 1]; } }
console.log('huecos', (100 * holes / depth.length).toFixed(2) + ' %');

// --- Igualar y hacer repetible -------------------------------------------------------
/** Media en un cuadrado grande: lo que cambia despacio (la curva del tronco, el musgo de abajo). */
function blur(a, r) {
  const pass = (from, dx, dy) => {
    const to = new Float32Array(from.length);
    for (let l = 0; l < FULL; l++) {
      let sum = 0, n = 0;
      const at = k => l * (dx ? FULL : 1) + k * (dx ? 1 : FULL);
      for (let k = 0; k < r; k++) { sum += from[at(k)]; n++; }
      for (let k = 0; k < FULL; k++) {
        if (k + r < FULL) { sum += from[at(k + r)]; n++; }
        if (k - r - 1 >= 0) { sum -= from[at(k - r - 1)]; n--; }
        to[at(k)] = sum / n;
      }
    }
    return to;
  };
  return pass(pass(a, 1, 0), 0, 1);
}
const mean = light.reduce((s, v) => s + v, 0) / light.length;
const bl = blur(light, 110), bx = blur(nx, 90), by = blur(ny, 90);
for (let i = 0; i < light.length; i++) { light[i] *= mean / Math.max(bl[i], 1e-3); nx[i] -= bx[i]; ny[i] -= by[i]; }
/** Funde el borde de más con el principio, en los dos sentidos. */
function tile(a) {
  const over = FULL - SIZE, smooth = t => t * t * (3 - 2 * t);
  const wide = new Float32Array(SIZE * FULL), done = new Float32Array(SIZE * SIZE);
  for (let y = 0; y < FULL; y++) for (let x = 0; x < SIZE; x++) {
    const f = x < over ? smooth(x / over) : 1;
    wide[y * SIZE + x] = a[y * FULL + x] * f + (f < 1 ? a[y * FULL + x + SIZE] * (1 - f) : 0);
  }
  for (let y = 0; y < SIZE; y++) for (let x = 0; x < SIZE; x++) {
    const f = y < over ? smooth(y / over) : 1;
    done[y * SIZE + x] = wide[y * SIZE + x] * f + (f < 1 ? wide[(y + SIZE) * SIZE + x] * (1 - f) : 0);
  }
  return done;
}
const L = tile(light), X = tile(nx), Y = tile(ny);
const color = new PNG({ width: SIZE, height: SIZE }), relief = new PNG({ width: SIZE, height: SIZE });
const tint = [1.06, 0.985, 0.94];
for (let i = 0; i < SIZE * SIZE; i++) {
  // La misma curva que el árbol de Meshy, para que hagan juego.
  const want = 0.16 * L[i] / (L[i] + 0.32), l = Math.hypot(X[i], Y[i], 1);
  color.data.set([...tint.map(t => toByte(want * t)), 255], i * 4);
  relief.data.set([X[i] / l, Y[i] / l, 1 / l].map(n => Math.round(n * 127.5 + 127.5)).concat(255), i * 4);
}
fs.writeFileSync(path.join(out, 'corteza_color.png'), PNG.sync.write(color, { colorType: 2 }));
fs.writeFileSync(path.join(out, 'corteza_relieve.png'), PNG.sync.write(relief, { colorType: 2 }));
// Muestra de 2 × 2 y aclarada, para mirar que no se note la junta.
const show = new PNG({ width: SIZE * 2, height: SIZE });
for (let y = 0; y < SIZE; y++) for (let x = 0; x < SIZE; x++) {
  const c = (((y * 2) % SIZE) * SIZE + (x * 2) % SIZE) * 4;
  show.data.set([0, 1, 2].map(k => Math.min(255, color.data[c + k] * 2)).concat(255), (y * SIZE * 2 + x) * 4);
  show.data.set([...relief.data.subarray(c, c + 4)], (y * SIZE * 2 + x + SIZE) * 4);
}
fs.writeFileSync(path.join(out, 'muestra.png'), PNG.sync.write(show, { colorType: 2 }));
