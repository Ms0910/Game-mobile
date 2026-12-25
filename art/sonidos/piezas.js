// Piezas con las que rayo.js, espada.js y ambiente.js hacen los sonidos: dados, filtros, chispas, trueno, eco y escribir el archivo.
const fs = require('fs'), os = require('os'), path = require('path');
const { execFile } = require('child_process');

const RATE = 44100;

let seed = 1;
/** Empieza los dados por ahí: con la misma semilla sale siempre lo mismo. */
const plant = n => { seed = n; };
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

/** Donde está Blender: sabe escribir .ogg, por si no hay ffmpeg. */
const BLENDER = process.env.BLENDER || 'C:/Program Files/Blender Foundation/Blender 5.3/blender.exe';

function encodeByBlender(wav, file, many, quality) {
	const kbps = Math.round((40 + quality * 16) * many);
	const code = `import aud,sys\na=sys.argv[sys.argv.index("--")+1:]\naud.Sound.file(a[0]).write(a[1],${RATE},${many === 1 ? 'aud.CHANNELS_MONO' : 'aud.CHANNELS_STEREO'},aud.FORMAT_FLOAT32,aud.CONTAINER_OGG,aud.CODEC_VORBIS,${kbps * 1000})`;
	return new Promise((done, fail) => execFile(BLENDER, ['-b', '--factory-startup', '--python-exit-code', '1', '--python-expr', code, '--', wav, file + '.ogg'], error => error ? fail(error) : done()));
}

/** Escribe un .ogg con un canal por pista (una, mono; dos, estéreo). */
function save(file, tracks, quality = 5) {
	const many = tracks.length, length = tracks[0].length, data = Buffer.alloc(44 + length * 2 * many);
	data.write('RIFF', 0); data.writeUInt32LE(36 + length * 2 * many, 4); data.write('WAVEfmt ', 8); data.writeUInt32LE(16, 16);
	data.writeUInt16LE(1, 20); data.writeUInt16LE(many, 22); data.writeUInt32LE(RATE, 24); data.writeUInt32LE(RATE * 2 * many, 28);
	data.writeUInt16LE(2 * many, 32); data.writeUInt16LE(16, 34); data.write('data', 36); data.writeUInt32LE(length * 2 * many, 40);
	for (let i = 0; i < length; i++) for (let c = 0; c < many; c++) data.writeInt16LE(Math.round(Math.max(-1, Math.min(1, tracks[c][i])) * 32767), 44 + (i * many + c) * 2);
	const wav = path.join(os.tmpdir(), `sonido_${process.pid}_${path.basename(file)}.wav`);
	fs.writeFileSync(wav, data);
	return new Promise((done, fail) => execFile('ffmpeg', ['-y', '-loglevel', 'error', '-i', wav, '-map_metadata', '-1', '-fflags', '+bitexact', '-flags:a', '+bitexact', '-serial_offset', '1', '-c:a', 'libvorbis', '-q:a', String(quality), file + '.ogg'], error => {
		if (error && error.code === 'ENOENT') { encodeByBlender(wav, file, many, quality).then(done, fail).finally(() => fs.unlinkSync(wav)); return; }
		fs.unlinkSync(wav);
		if (error) fail(error); else done();
	}));
}

/** Hace todos los encargos, de seis en seis. */
function all(todo) {
	const worker = async () => { while (todo.length) await todo.shift()(); };
	return Promise.all(Array.from({ length: 6 }, worker));
}

module.exports = { RATE, plant, dice, between, noise, track, db, filter, mix, spark, thunder, sub, hall, finish, save, all };
