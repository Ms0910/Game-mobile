// Aligera un modelo de Meshy (cerca de un millón de triángulos) para poder repetirlo en el mapa:
//   node aligerar.mjs <modelo.glb> <carpeta de salida>
// Quita las piezas sueltas, lo baja a TRIS triángulos sin tocar el reparto de la textura, pasa los surcos
// del modelo pesado a la textura de relieve y oscurece la corteza. Deja color.png, relieve.png y malla.json
// (con dos versiones más simples para verlo de lejos), que recoge crear_arbol.gd.
// Necesita: npm i @gltf-transform/core @gltf-transform/extensions meshoptimizer jpeg-js pngjs
import fs from 'fs';
import path from 'path';
import { createRequire } from 'module';
// Los paquetes se buscan en la carpeta desde la que se ejecuta, para no instalarlos en el juego.
const need = createRequire(path.join(process.cwd(), 'x.js'));
const { NodeIO } = need('@gltf-transform/core');
const { ALL_EXTENSIONS } = need('@gltf-transform/extensions');
const { MeshoptSimplifier: S } = need('meshoptimizer');
const jpeg = need('jpeg-js');
const { PNG } = need('pngjs');

const TRIS = 14000;
const FAR = [[4500, []], [1500, ['Permissive']]];
const SIZE = 2048;
/** Una pieza suelta a menos de esto (en unidades del modelo) del resto se queda: a la vista está unida. */
const TOUCH = 0.004;

const [, , input, out] = process.argv;
await S.ready;
fs.mkdirSync(out, { recursive: true });
const doc = await new NodeIO().registerExtensions(ALL_EXTENSIONS).read(input);
const prim = doc.getRoot().listMeshes()[0].listPrimitives()[0];
const material = prim.getMaterial();
const pos = prim.getAttribute('POSITION').getArray();
const nor = prim.getAttribute('NORMAL').getArray();
const uv = prim.getAttribute('TEXCOORD_0').getArray();
let idx = new Uint32Array(prim.getIndices().getArray());
const count = pos.length / 3;

// --- Piezas sueltas ---------------------------------------------------------------
function weldOf(p, n) {
  const seen = new Map(), weld = new Uint32Array(n);
  for (let i = 0; i < n; i++) {
    const key = p[i * 3] + ',' + p[i * 3 + 1] + ',' + p[i * 3 + 2];
    let j = seen.get(key);
    if (j === undefined) seen.set(key, j = i);
    weld[i] = j;
  }
  return weld;
}
{
  const weld = weldOf(pos, count);
  const parent = weld.slice();
  const find = a => { while (parent[a] !== a) { parent[a] = parent[parent[a]]; a = parent[a]; } return a; };
  for (let i = 0; i < idx.length; i += 3) {
    parent[find(weld[idx[i + 1]])] = find(weld[idx[i]]);
    parent[find(weld[idx[i + 2]])] = find(weld[idx[i]]);
  }
  const pieces = new Map();
  for (let i = 0; i < idx.length; i += 3) {
    const c = find(weld[idx[i]]);
    if (!pieces.has(c)) pieces.set(c, []);
    pieces.get(c).push(idx[i], idx[i + 1], idx[i + 2]);
  }
  const sorted = [...pieces.values()].sort((a, b) => b.length - a.length);
  const keep = [sorted[0]];
  const body = new Set(sorted[0]);
  for (const piece of sorted.slice(1)) {
    const verts = [...new Set(piece)];
    let best = Infinity;
    for (const b of body) for (let k = 0; k < verts.length; k += 7) {
      const v = verts[k];
      const d = (pos[b * 3] - pos[v * 3]) ** 2 + (pos[b * 3 + 1] - pos[v * 3 + 1]) ** 2 + (pos[b * 3 + 2] - pos[v * 3 + 2]) ** 2;
      if (d < best) best = d;
    }
    best = Math.sqrt(best);
    console.log(`pieza de ${piece.length / 3} triángulos a ${best.toFixed(4)}: ${best < TOUCH ? 'se queda' : 'fuera'}`);
    if (best < TOUCH) keep.push(piece);
  }
  idx = Uint32Array.from(keep.flat());
}

// --- Malla ligera -----------------------------------------------------------------
const [low, lowError] = S.simplifyWithAttributes(idx, pos, 3, uv, 2, [1, 1], null, TRIS * 3, 0.05);
// Solo se guardan los vértices que quedan, numerados por orden de uso.
const remap = new Map();
for (let i = 0; i < low.length; i++) {
  if (!remap.has(low[i])) remap.set(low[i], remap.size);
  low[i] = remap.get(low[i]);
}
const used = remap.size;
const P = new Float32Array(used * 3), U = new Float32Array(used * 2);
for (const [i, j] of remap) {
  P.set(pos.subarray(i * 3, i * 3 + 3), j * 3);
  U.set(uv.subarray(i * 2, i * 2 + 2), j * 2);
}
const lods = FAR.map(([tris, flags]) => {
  const [list, error] = S.simplifyWithAttributes(low, P, 3, U, 2, [0.5, 0.5], null, tris * 3, 0.2, flags);
  return { tris: list.length / 3, error: error * S.getScale(P, 3), indices: [...list] };
});
console.log('ligera', low.length / 3, 'error', lowError.toFixed(5), 'vértices', used, 'de lejos', lods.map(l => `${l.tris} (${l.error.toFixed(4)})`));

const sub = (a, i, j) => [a[i * 3] - a[j * 3], a[i * 3 + 1] - a[j * 3 + 1], a[i * 3 + 2] - a[j * 3 + 2]];
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const unit = a => { const l = Math.hypot(...a) || 1; return [a[0] / l, a[1] / l, a[2] / l]; };

/** Normales suaves (por posición, para que no se note la costura) y tangentes (por vértice). */
function frames(p, u, ix, n) {
  const weld = weldOf(p, n), N = new Float32Array(n * 3), T = new Float32Array(n * 4);
  const sum = new Float64Array(n * 3), su = new Float64Array(n * 3), sv = new Float64Array(n * 3);
  for (let i = 0; i < ix.length; i += 3) {
    const [a, b, c] = [ix[i], ix[i + 1], ix[i + 2]];
    const e1 = sub(p, b, a), e2 = sub(p, c, a), f = cross(e1, e2);
    const u1 = u[b * 2] - u[a * 2], v1 = u[b * 2 + 1] - u[a * 2 + 1], u2 = u[c * 2] - u[a * 2], v2 = u[c * 2 + 1] - u[a * 2 + 1];
    const s = Math.sign(u1 * v2 - u2 * v1);
    for (const w of [a, b, c]) for (let k = 0; k < 3; k++) {
      sum[weld[w] * 3 + k] += f[k];
      su[w * 3 + k] += s * (e1[k] * v2 - e2[k] * v1);
      sv[w * 3 + k] += s * (e2[k] * u1 - e1[k] * u2);
    }
  }
  for (let i = 0; i < n; i++) {
    const w = weld[i], m = unit([sum[w * 3], sum[w * 3 + 1], sum[w * 3 + 2]]);
    let t = [su[i * 3], su[i * 3 + 1], su[i * 3 + 2]];
    const d = dot(t, m);
    t = [t[0] - m[0] * d, t[1] - m[1] * d, t[2] - m[2] * d];
    if (Math.hypot(...t) < 1e-12) t = cross(m, Math.abs(m[1]) < 0.9 ? [0, 1, 0] : [1, 0, 0]);
    t = unit(t);
    // La v de la imagen crece hacia abajo y el verde del relieve, hacia arriba.
    const side = dot(cross(m, t), [sv[i * 3], sv[i * 3 + 1], sv[i * 3 + 2]]) > 0 ? -1 : 1;
    N.set(m, i * 3);
    T.set([...t, side], i * 4);
  }
  return { N, T };
}
const lowF = frames(P, U, low, used), highF = frames(pos, uv, idx, count);

// --- Relieve ----------------------------------------------------------------------
function readImage(t) {
  const bytes = Buffer.from(t.getImage());
  return t.getMimeType() === 'image/png' ? PNG.sync.read(bytes) : jpeg.decode(bytes, { maxMemoryUsageInMB: 4096, maxResolutionInMP: 200 });
}
const fine = readImage(material.getNormalTexture());

/** Recorre los píxeles de la textura que cubre cada triángulo. */
function raster(u, ix, visit) {
  for (let i = 0; i < ix.length; i += 3) {
    const [a, b, c] = [ix[i], ix[i + 1], ix[i + 2]];
    const ax = u[a * 2] * SIZE - 0.5, ay = u[a * 2 + 1] * SIZE - 0.5, bx = u[b * 2] * SIZE - 0.5, by = u[b * 2 + 1] * SIZE - 0.5, cx = u[c * 2] * SIZE - 0.5, cy = u[c * 2 + 1] * SIZE - 0.5;
    const area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay);
    if (Math.abs(area) < 1e-12) continue;
    const x1 = Math.min(SIZE - 1, Math.ceil(Math.max(ax, bx, cx))), y1 = Math.min(SIZE - 1, Math.ceil(Math.max(ay, by, cy)));
    for (let y = Math.max(0, Math.floor(Math.min(ay, by, cy))); y <= y1; y++) for (let x = Math.max(0, Math.floor(Math.min(ax, bx, cx))); x <= x1; x++) {
      const wb = ((x - ax) * (cy - ay) - (cx - ax) * (y - ay)) / area, wc = ((bx - ax) * (y - ay) - (x - ax) * (by - ay)) / area, wa = 1 - wb - wc;
      if (wa < -1e-6 || wb < -1e-6 || wc < -1e-6) continue;
      visit(y * SIZE + x, a, b, c, wa, wb, wc, x, y);
    }
  }
}
const mix = (arr, step, a, b, c, wa, wb, wc) => [0, 1, 2].map(k => arr[a * step + k] * wa + arr[b * step + k] * wb + arr[c * step + k] * wc);
const basis = (F, a, b, c, wa, wb, wc) => {
  const n = unit(mix(F.N, 3, a, b, c, wa, wb, wc)), t = unit(mix(F.T, 4, a, b, c, wa, wb, wc)), side = F.T[a * 4 + 3];
  const q = cross(n, t);
  return [t, [q[0] * side, q[1] * side, q[2] * side], n];
};
const detail = new Float32Array(SIZE * SIZE * 3), hit = new Uint8Array(SIZE * SIZE);
const ratio = fine.width / SIZE;
raster(uv, idx, (at, a, b, c, wa, wb, wc, x, y) => {
  const [t, q, n] = basis(highF, a, b, c, wa, wb, wc);
  const s = (Math.floor((y + 0.5) * ratio) * fine.width + Math.floor((x + 0.5) * ratio)) * 4;
  const m = [fine.data[s] / 127.5 - 1, fine.data[s + 1] / 127.5 - 1, fine.data[s + 2] / 127.5 - 1];
  for (let k = 0; k < 3; k++) detail[at * 3 + k] = t[k] * m[0] + q[k] * m[1] + n[k] * m[2];
  hit[at] = 1;
});
const relief = new PNG({ width: SIZE, height: SIZE });
let done = new Uint8Array(SIZE * SIZE);
raster(U, low, (at, a, b, c, wa, wb, wc) => {
  if (!hit[at]) return;
  const [t, q, n] = basis(lowF, a, b, c, wa, wb, wc), d = [detail[at * 3], detail[at * 3 + 1], detail[at * 3 + 2]];
  const v = unit([dot(d, t), dot(d, q), Math.max(0.15, dot(d, n))]);
  for (let k = 0; k < 3; k++) relief.data[at * 4 + k] = Math.round(v[k] * 127.5 + 127.5);
  done[at] = 1;
});
// Margen alrededor de cada isla, para que al alejarse no se cuele el fondo.
for (let pass = 0; pass < 8; pass++) {
  const next = done.slice();
  for (let i = 0; i < done.length; i++) {
    if (done[i]) continue;
    for (const j of [i - 1, i + 1, i - SIZE, i + SIZE]) if (j >= 0 && j < done.length && done[j]) {
      relief.data.copyWithin(i * 4, j * 4, j * 4 + 3);
      next[i] = 1;
      break;
    }
  }
  done = next;
}
for (let i = 0; i < done.length; i++) {
  if (!done[i]) relief.data.set([128, 128, 255], i * 4);
  relief.data[i * 4 + 3] = 255;
}
fs.writeFileSync(path.join(out, 'relieve.png'), PNG.sync.write(relief, { colorType: 2 }));

// --- Color ------------------------------------------------------------------------
// Corteza ceniza oscura: las vetas blancas se apagan, las grietas casi no cambian y el musgo pierde verde.
const src = readImage(material.getBaseColorTexture()), color = new PNG({ width: SIZE, height: SIZE });
const toLinear = Float32Array.from({ length: 256 }, (_, i) => { const c = i / 255; return c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4; });
const toByte = c => Math.round(255 * (c <= 0.0031308 ? c * 12.92 : 1.055 * c ** (1 / 2.4) - 0.055));
const step = src.width / SIZE;
let before = 0, after = 0;
for (let y = 0; y < SIZE; y++) for (let x = 0; x < SIZE; x++) {
  const c = [0, 0, 0];
  for (let j = 0; j < step; j++) for (let i = 0; i < step; i++) {
    const s = ((y * step + j) * src.width + x * step + i) * 4;
    for (let k = 0; k < 3; k++) c[k] += toLinear[src.data[s + k]] / (step * step);
  }
  const light = 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
  const want = 0.16 * light / (light + 0.32);
  const warm = [1.08, 0.98, 0.90];
  const at = (y * SIZE + x) * 4;
  for (let k = 0; k < 3; k++) color.data[at + k] = toByte(Math.min(1, want * (0.45 * warm[k] + 0.55 * c[k] / Math.max(light, 1e-4))));
  color.data[at + 3] = 255;
  before += light; after += want;
}
console.log('luz media de la corteza', (before / SIZE / SIZE).toFixed(3), '->', (after / SIZE / SIZE).toFixed(3));
fs.writeFileSync(path.join(out, 'color.png'), PNG.sync.write(color, { colorType: 2 }));
fs.writeFileSync(path.join(out, 'malla.json'), JSON.stringify({ pos: [...P], normal: [...lowF.N], tangent: [...lowF.T], uv: [...U], indices: [...low], lods }));
