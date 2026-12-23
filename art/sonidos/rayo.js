// Sonidos del rayo de la varita, hechos por síntesis (sin grabaciones ni nada de terceros). Uso, desde la raíz del proyecto:
//   node art/sonidos/rayo.js
// Escribe assets/sounds/rayo/*.ogg (hace falta ffmpeg). Con la misma semilla salen siempre iguales.
// Por cada rango (1 a 5): toque_N_a y toque_N_b (un toque, dos variantes), cargado_N (cargado del todo), carga_N (zumbido
// mientras se carga, en bucle) y listo_N (ya está cargado).
const fs = require('fs'), os = require('os'), path = require('path');
const { execFile } = require('child_process');

const RATE = 44100;
const OUT = path.join(__dirname, '../../assets/sounds/rayo');

// Lo que cambia de un rango a otro. De la chispa seca y aguda al trueno que se queda rodando.
//   long: segundos que dura el toque y el cargado. low: por debajo de qué frecuencia se quita (Hz): cuanto menos, más cuerpo.
//   crack: fuerza del chasquido. buzz: [Hz, fuerza] del arco eléctrico. zap: [de, a (Hz), fuerza] de la caída de tono.
//   thunder: fuerza del trueno. sub: [Hz, fuerza] del golpe grave. strikes: relámpagos seguidos, de un toque y cargado.
//   hall: eco. drone: fuerza del acorde grave. peak: volumen máximo (dB), de un toque y cargado.
//   hum: Hz del zumbido al cargar. bell: Hz del aviso.
const RANKS = [
	{ long: [0.32, 0.75], low: 380, crack: 0.8, buzz: [190, 0.35], zap: [2600, 500, 0.30], thunder: 0.0, sub: [120, 0.0], strikes: [1, 1], hall: 0.05, drone: 0, peak: [-10, -7], hum: 150, bell: 1320 },
	{ long: [0.45, 1.0], low: 220, crack: 0.9, buzz: [150, 0.45], zap: [2100, 320, 0.32], thunder: 0.18, sub: [105, 0.15], strikes: [1, 2], hall: 0.10, drone: 0, peak: [-9, -6], hum: 120, bell: 1100 },
	{ long: [0.65, 1.5], low: 110, crack: 1.3, buzz: [120, 0.50], zap: [1700, 180, 0.32], thunder: 0.45, sub: [88, 0.40], strikes: [2, 3], hall: 0.16, drone: 0, peak: [-8.5, -5], hum: 95, bell: 880 },
	{ long: [0.95, 2.2], low: 55, crack: 1.8, buzz: [95, 0.50], zap: [1300, 110, 0.32], thunder: 0.85, sub: [72, 0.75], strikes: [2, 4], hall: 0.24, drone: 0.10, peak: [-7.5, -4], hum: 72, bell: 660 },
	{ long: [1.3, 3.2], low: 32, crack: 2.4, buzz: [80, 0.45], zap: [1100, 70, 0.30], thunder: 1.25, sub: [60, 1.05], strikes: [3, 6], hall: 0.32, drone: 0.24, peak: [-6.5, -3], hum: 55, bell: 523 },
];

// --- Piezas ---------------------------------------------------------------------------

let seed = 1;
const dice = () => { seed = (seed + 0x6D2B79F5) | 0; let t = Math.imul(seed ^ (seed >>> 15), 1 | seed); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const between = (a, b) => a + (b - a) * dice();
const noise = () => dice() * 2 - 1;
const track = seconds => new Float64Array(Math.ceil(seconds * RATE));
const db = v => Math.pow(10, v / 20);

/** Filtro de segundo orden: 'low', 'high' o 'band'. */
function filter(x, type, hz, q = 0.707) {
	const w = 2 * Math.PI * Math.min(hz, RATE * 0.45) / RATE, c = Math.cos(w), a = Math.sin(w) / (2 * q), n = 1 + a;
	const b = type === 'low' ? [(1 - c) / 2, 1 - c, (1 - c) / 2] : type === 'high' ? [(1 + c) / 2, -(1 + c), (1 + c) / 2] : [a, 0, -a];
	const out = new Float64Array(x.length);
	let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
	for (let i = 0; i < x.length; i++) {
		const y = (b[0] * x[i] + b[1] * x1 + b[2] * x2 + 2 * c * y1 - (1 - a) * y2) / n;
		x2 = x1; x1 = x[i]; y2 = y1; y1 = y; out[i] = y;
	}
	return out;
}

function mix(to, from, gain = 1, at = 0) {
	const first = Math.round(at * RATE);
	for (let i = 0; i < from.length && first + i < to.length; i++) to[first + i] += from[i] * gain;
	return to;
}

/** Una descarga suelta: ruido que se apaga en milésimas. */
function spark(x, at, gain, tau) {
	const first = Math.round(at * RATE), count = Math.round(tau * 7 * RATE);
	for (let i = 0; i < count && first + i < x.length; i++) x[first + i] += noise() * gain * Math.exp(-i / RATE / tau);
}

/** Chasquido del relámpago: un golpe seco y otros más pequeños pegados. */
function crack(seconds, body) {
	const x = track(seconds);
	spark(x, 0, 1, 0.0035);
	spark(x, 0.002, 0.7, 0.012 + body * 0.012);
	for (let i = 0; i < 5; i++) spark(x, between(0.006, 0.05), between(0.2, 0.6), between(0.001, 0.005));
	return x;
}

/** Chisporroteo: descargas al azar, cada vez más separadas. `rate`: cuántas por segundo al empezar. */
function crackle(seconds, rate, tau) {
	const x = track(seconds);
	for (let t = 0.01; t < seconds;) {
		const left = tau ? Math.exp(-t / tau) : 1;
		spark(x, t, Math.pow(dice(), 2.2) * (0.35 + 0.65 * left), between(0.0004, 0.0028));
		t += -Math.log(1 - dice()) / (rate * left + 6);
	}
	return filter(filter(x, 'high', 1400), 'low', 10500);
}

/** Arco eléctrico: descargas a ritmo de zumbido, algo desiguales. */
function buzz(seconds, hz, tau) {
	const x = track(seconds);
	for (let t = 0; t < seconds; t += between(0.88, 1.12) / hz) spark(x, t, Math.exp(-t / tau) * between(0.5, 1), 0.0011);
	return filter(filter(x, 'band', 2300, 0.5), 'high', 500);
}

/** Caída de tono sucia: lo que hace que suene a hechizo y no a cable. */
function zap(seconds, from, to, tau) {
	const x = track(seconds);
	let phase = 0, wobble = 0;
	for (let i = 0; i < x.length; i++) {
		const t = i / RATE;
		wobble += (noise() - wobble) * 0.06;
		phase += (to + (from - to) * Math.exp(-t / (tau * 0.45))) * (1 + wobble * 1.6) / RATE;
		const saw = 2 * (phase % 1) - 1, second = 2 * ((phase * 1.503) % 1) - 1;
		x[i] = (saw + second * 0.6) * Math.exp(-t / tau) * Math.min(1, t / 0.002);
	}
	return filter(x, 'low', 5200);
}

/** Trueno: ruido grave que se oscurece, a empellones. */
function thunder(seconds, claps) {
	const x = track(seconds), swell = track(seconds);
	for (let n = 0; n < claps; n++) {
		const at = n === 0 ? 0 : seconds * 0.62 * Math.pow(dice(), 1.4), gain = n === 0 ? 1 : between(0.3, 0.8), rise = n === 0 ? 0.004 : between(0.02, 0.07), tau = between(0.10, 0.26) * Math.sqrt(seconds);
		for (let i = Math.round(at * RATE); i < x.length; i++) { const t = i / RATE - at; swell[i] += gain * Math.min(1, t / rise) * Math.exp(-t / tau); }
	}
	let a = 0, b = 0;
	for (let i = 0; i < x.length; i++) {
		const t = i / RATE, k = 1 - Math.exp(-2 * Math.PI * (110 + 1500 * Math.exp(-t / (seconds * 0.16))) / RATE);
		a += (noise() - a) * k; b += (a - b) * k;
		x[i] = b * swell[i] * 5 * Math.exp(-t / (seconds * 0.5));
	}
	return x;
}

/** Golpe grave que cae. */
function sub(seconds, hz, tau) {
	const x = track(seconds);
	let phase = 0;
	for (let i = 0; i < x.length; i++) {
		const t = i / RATE;
		phase += hz * (0.62 + 1.1 * Math.exp(-t / 0.05)) / RATE;
		// Algo de armónicos, para que se note también en altavoces pequeños.
		x[i] = Math.tanh(Math.sin(2 * Math.PI * phase) * 1.8) * Math.exp(-t / tau) * Math.min(1, t / 0.004);
	}
	return x;
}

/** Acorde grave y áspero, de los rangos altos. */
function drone(seconds, hz, tau) {
	const x = track(seconds), tones = [1, 1.005, 1.5, 2.003, 3.01];
	for (let i = 0; i < x.length; i++) {
		const t = i / RATE;
		let v = 0;
		for (const k of tones) v += (2 * ((t * hz * k) % 1) - 1) / tones.length;
		x[i] = v * Math.min(1, t / 0.03) * Math.exp(-t / tau);
	}
	return filter(x, 'low', 900);
}

/** Eco de campo abierto: cuatro retardos que se realimentan. */
function hall(x, wet) {
	const out = Float64Array.from(x);
	for (const [delay, back] of [[0.0437, 0.74], [0.0571, 0.71], [0.0713, 0.68], [0.0893, 0.64]]) {
		const n = Math.round(delay * RATE), line = new Float64Array(n);
		let soft = 0;
		for (let i = 0; i < x.length; i++) {
			const heard = line[i % n];
			soft += (heard - soft) * 0.35;
			line[i % n] = x[i] + soft * back;
			out[i] += heard * wet;
		}
	}
	return out;
}

/** Quita lo que sobra por abajo, redondea los picos y lo deja a ese volumen, sin cortes al final. */
function finish(x, low, peak, drive = 1.6, tail = 0.12) {
	x = filter(filter(x, 'high', low), 'high', 24);
	let most = 0;
	for (const v of x) most = Math.max(most, Math.abs(v));
	const end = Math.round(tail * RATE);
	for (let i = 0; i < x.length; i++) x[i] = Math.tanh(x[i] / most * drive * 1.6) / Math.tanh(drive * 1.6) * db(peak) * Math.min(1, (x.length - 1 - i) / end);
	return x;
}

// --- Los sonidos ----------------------------------------------------------------------

function strike(rank, full) {
	const r = RANKS[rank], seconds = r.long[full], size = full ? 1.35 : 1, x = track(seconds);
	const count = r.strikes[full];
	for (let n = 0; n < count; n++) {
		// Igual que se ve: cada golpe, unas centésimas después del anterior.
		const at = n === 0 ? 0 : n * 0.07 + between(-0.012, 0.012) + (n > 2 ? (n - 2) * 0.05 : 0), gain = n === 0 ? 1 : between(0.45, 0.75);
		mix(x, crack(0.25, rank / 4), r.crack * gain, at);
		if (n > 0) mix(x, thunder(Math.min(seconds - at, 0.9), 2), r.thunder * 0.5 * gain, at);
	}
	mix(x, buzz(seconds, r.buzz[0], seconds * 0.20), r.buzz[1] * 2.2 * size);
	mix(x, zap(Math.min(seconds, 0.6), r.zap[0] * between(0.9, 1.1), r.zap[1], 0.055 * size * (1 + rank * 0.25)), r.zap[2] * size);
	mix(x, crackle(seconds, 90 + rank * 45, seconds * 0.28), 0.75 * size);
	if (r.thunder) mix(x, thunder(seconds, 3 + rank * 2), r.thunder * size);
	if (r.sub[1]) mix(x, sub(seconds, r.sub[0], (0.10 + rank * 0.05) * size * size), r.sub[1] * size * 0.8);
	if (r.drone) mix(x, drone(seconds, r.sub[0], seconds * 0.30), r.drone * (full ? 1.8 : 1));
	return finish(hall(x, r.hall * (full ? 1.2 : 0.8)), full ? r.low * 0.75 : r.low, r.peak[full], 1.2 + rank * 0.2, seconds * 0.3);
}

/** Zumbido en bucle: el final se funde con el principio. */
function charging(rank) {
	const r = RANKS[rank], seconds = 1.6, over = 0.25, x = track(seconds + over);
	// Vueltas enteras en lo que dura el bucle, para que empalme.
	const hz = Math.round(r.hum * seconds) / seconds, shake = Math.round((9 + rank) * seconds) / seconds;
	mix(x, crackle(seconds + over, 26 + rank * 18, 0), 2.2);
	const arc = track(seconds + over);
	for (let t = 0; t < arc.length / RATE; t += between(0.9, 1.1) / hz) spark(arc, t, between(0.2, 0.7), 0.0009);
	mix(x, filter(arc, 'band', 2600, 0.6), 1.6);
	const n = Math.round(seconds * RATE), m = Math.round(over * RATE), loop = new Float64Array(n);
	for (let i = 0; i < n; i++) loop[i] = x[i];
	for (let i = 0; i < m; i++) { const k = i / m; loop[i] = x[i] * Math.sqrt(k) + x[n + i] * Math.sqrt(1 - k); }
	// El tono ya empalma solo: fundido consigo mismo daría un bote de volumen en cada vuelta.
	for (let i = 0; i < n; i++) {
		const t = i / RATE;
		let v = 0;
		for (const [k, g] of [[1, 1], [2, 0.6], [3, 0.45], [4, 0.25], [6, 0.2], [9, 0.12]]) v += Math.sin(2 * Math.PI * hz * k * t + k) * g;
		loop[i] += v * 0.22 * (0.8 + 0.2 * Math.sin(2 * Math.PI * shake * t));
	}
	let most = 0;
	for (const v of loop) most = Math.max(most, Math.abs(v));
	return loop.map(v => Math.tanh(v / most * 1.8) / Math.tanh(1.8) * db(-9));
}

/** Ya está cargado: el cristal canta, con un chispazo. */
function ready(rank) {
	const r = RANKS[rank], seconds = 0.55 + rank * 0.12, x = track(seconds);
	const tones = [[1, 1], [2.0, 0.45], [2.76, 0.5], [5.4, 0.22]];
	if (rank >= 2) tones.push([1.5, 0.6]);
	if (rank >= 3) tones.push([0.5, 0.8]);
	if (rank >= 4) tones.push([0.25, 0.7], [1.25, 0.5]);
	for (let i = 0; i < x.length; i++) {
		const t = i / RATE;
		let v = 0;
		// El tono llega desde abajo en un suspiro.
		const bend = t - 0.012 * (1 - Math.exp(-t / 0.03));
		for (const [k, g] of tones) v += Math.sin(2 * Math.PI * r.bell * k * bend) * g * Math.exp(-t * (3.2 + k * 2.4) / Math.sqrt(1 + rank * 0.5));
		x[i] = v * 0.4 * Math.min(1, t / 0.003);
	}
	mix(x, crackle(seconds, 120 + rank * 40, 0.08), 0.6);
	return finish(hall(x, 0.10 + rank * 0.03), 90, -13 + rank * 1.2, 0.5, 0.2);
}

// --- Escribir -------------------------------------------------------------------------

function save(name, x) {
	const data = Buffer.alloc(44 + x.length * 2);
	data.write('RIFF', 0); data.writeUInt32LE(36 + x.length * 2, 4); data.write('WAVEfmt ', 8); data.writeUInt32LE(16, 16);
	data.writeUInt16LE(1, 20); data.writeUInt16LE(1, 22); data.writeUInt32LE(RATE, 24); data.writeUInt32LE(RATE * 2, 28);
	data.writeUInt16LE(2, 32); data.writeUInt16LE(16, 34); data.write('data', 36); data.writeUInt32LE(x.length * 2, 40);
	for (let i = 0; i < x.length; i++) data.writeInt16LE(Math.round(Math.max(-1, Math.min(1, x[i])) * 32767), 44 + i * 2);
	const wav = path.join(os.tmpdir(), `rayo_${process.pid}_${name}.wav`);
	fs.writeFileSync(wav, data);
	return new Promise((done, fail) => execFile('ffmpeg', ['-y', '-loglevel', 'error', '-i', wav, '-map_metadata', '-1', '-fflags', '+bitexact', '-flags:a', '+bitexact', '-serial_offset', '1', '-c:a', 'libvorbis', '-q:a', '5', path.join(OUT, name + '.ogg')], error => {
		fs.unlinkSync(wav);
		if (error) fail(error); else done();
	}));
}

fs.mkdirSync(OUT, { recursive: true });
const todo = [];
for (let rank = 0; rank < RANKS.length; rank++) {
	const make = (name, extra, sound) => todo.push(() => { seed = 1000 * (rank + 1) + extra; return save(name, sound()); });
	make(`toque_${rank + 1}_a`, 1, () => strike(rank, 0));
	make(`toque_${rank + 1}_b`, 2, () => strike(rank, 0));
	make(`cargado_${rank + 1}`, 3, () => strike(rank, 1));
	make(`carga_${rank + 1}`, 4, () => charging(rank));
	make(`listo_${rank + 1}`, 5, () => ready(rank));
}
// De seis en seis.
const worker = async () => { while (todo.length) await todo.shift()(); };
Promise.all(Array.from({ length: 6 }, worker)).then(() => console.log('listo:', fs.readdirSync(OUT).filter(f => f.endsWith('.ogg')).length, 'sonidos'));
