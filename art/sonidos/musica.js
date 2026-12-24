// La música: una pieza por zona, la del combate y la del jefe. Hecha por síntesis, sin grabaciones ni nada de terceros. Uso:
//   node art/sonidos/musica.js            (todas; hace falta ffmpeg)
//   node art/sonidos/musica.js combate    (solo esa)
// Escribe assets/sounds/musica/*.ogg. Las de las zonas empiezan y acaban; «combate» y «jefe» dan la vuelta sin que se note.
// Todas salen del mismo tema (el del Claro), que se va haciendo más oscuro.
const fs = require('fs'), path = require('path');
const { RATE, plant, dice, between, noise, track, db, filter, mix, sub, save, all } = require('./piezas.js');

const OUT = path.join(__dirname, '../../assets/sounds/musica');

// --- Notas ----------------------------------------------------------------------------

const STEPS = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 };
/** «F#4» → número de nota. */
function midi(name) { const m = /^([A-G])([#b]?)(-?\d)$/.exec(name); if (!m) throw new Error('nota: ' + name); return STEPS[m[1]] + (m[2] === '#' ? 1 : m[2] === 'b' ? -1 : 0) + 12 * (+m[3] + 1); }
const hertz = n => 440 * Math.pow(2, (n - 69) / 12);
/** «D5:1.5 E5:.5 R:2» → [pulso, nota, pulsos]. Un «+» junta notas a la vez. */
function line(text, from = 0) {
	const list = [];
	let beat = from;
	for (const word of text.replace(/\|/g, ' ').trim().split(/\s+/)) { const [names, long] = word.split(':'), beats = +(long || 1); if (names !== 'R') for (const n of names.split('+')) list.push([beat, midi(n), beats]); beat += beats; }
	return list;
}

// --- Instrumentos: cada uno devuelve una nota suelta ------------------------------------

/** Cuerda pulsada (arpa, laúd): un golpe de ruido que da vueltas y se va apagando. `soft`: lo apagado del dedo. */
function string(n, seconds, soft, keep) {
	const hz = hertz(n), x = track(seconds), size = RATE / hz, whole = Math.floor(size - 0.7), part = size - 0.5 - whole, loop = new Float64Array(whole);
	let low = 0;
	for (let i = 0; i < whole; i++) { low += (noise() - low) * soft; loop[i] = low; }
	// Se pulsa a un quinto de la cuerda.
	const skip = Math.round(whole * 0.2), hit = Float64Array.from(loop);
	for (let i = 0; i < whole; i++) loop[i] = hit[i] - hit[(i + whole - skip) % whole] * 0.8;
	const lose = Math.pow(0.001, 1 / (keep * hz));
	let last = 0, ap = 0, lastIn = 0;
	const c = (1 - part) / (1 + part);
	for (let i = 0, at = 0; i < x.length; i++) {
		const v = loop[at], mean = (v + last) * 0.5 * lose;
		last = v;
		ap = c * (mean - ap) + lastIn; lastIn = mean;
		loop[at] = ap; at = (at + 1) % whole;
		x[i] = v * Math.min(1, (x.length - i) / 2000);
	}
	return x;
}

/** Nota sostenida por armónicos: `tone(k, hz)` da la fuerza de cada uno; `voices`, cuántos la tocan a la vez. */
function sustained(n, seconds, { attack, release, tone, voices = 1, spread = 0, vibrato = 0, rate = 5, many = 14, swell = 0 }) {
	const base = hertz(n), x = track(seconds + release);
	for (let v = 0; v < voices; v++) {
		const tune = 1 + (voices > 1 ? (v / (voices - 1) - 0.5) * 2 * spread : 0) + between(-0.0004, 0.0004), beat = rate * between(0.9, 1.1), late = dice() * 6;
		for (let k = 1; k <= many && base * k < 9000; k++) {
			const gain = tone(k, base * k) / voices, off = dice() * 6.28;
			if (gain < 0.0008) continue;
			let phase = off;
			for (let i = 0; i < x.length; i++) {
				const t = i / RATE, body = Math.min(1, t / attack) * (t > seconds ? Math.max(0, 1 - (t - seconds) / release) : 1);
				phase += 2 * Math.PI * base * k * tune * (1 + vibrato * Math.min(1, t / 0.5) * Math.sin(2 * Math.PI * beat * t + late)) / RATE;
				// Los armónicos altos llegan después: así se «abre» el sonido.
				x[i] += Math.sin(phase) * gain * (swell > 0 ? Math.pow(body, 1 + swell * k) : body * body * (3 - 2 * body));
			}
		}
	}
	return x;
}

const peak = (hz, at, wide) => Math.exp(-Math.pow((hz - at) / wide, 2));
const PLAY = {
	arpa: n => string(n, 3.2, 0.35, 2.6),
	laud: n => string(n, 2.2, 0.75, 1.5),
	sorda: n => { const x = string(n, 0.8, 0.22, 0.45); mix(x, sub(0.3, hertz(n), 0.05), 0.12); return x; },
	flauta: (n, s) => { const x = sustained(n, s, { attack: 0.07, release: 0.16, vibrato: 0.0045, rate: 5.2, many: 6, tone: k => [0, 1, 0.34, 0.16, 0.05, 0.03, 0.01][k] }), air = track(x.length / RATE); for (let i = 0; i < air.length; i++) { const t = i / RATE; air[i] = noise() * Math.min(1, t / 0.03) * Math.max(0, Math.min(1, (s + 0.1 - t) / 0.1)); } return mix(x, filter(air, 'band', hertz(n) * 2, 2.5), 0.10); },
	clarinete: (n, s) => sustained(n, s, { attack: 0.10, release: 0.2, vibrato: 0.002, rate: 4.6, many: 11, tone: k => (k % 2 ? 1 : 0.12) / Math.pow(k, 1.25) }),
	cuerdas: (n, s) => sustained(n, s, { attack: 0.7, release: 1.1, voices: 4, spread: 0.0032, vibrato: 0.002, rate: 4.8, tone: (k, hz) => 1 / Math.pow(k, 1.15) / (1 + Math.pow(hz / 1900, 2)) }),
	chelo: (n, s) => sustained(n, s, { attack: 0.11, release: 0.25, voices: 2, spread: 0.0012, vibrato: 0.004, rate: 5.4, tone: (k, hz) => (0.5 + peak(hz, 260, 160) + 0.8 * peak(hz, 640, 260)) / Math.pow(k, 0.95) / (1 + Math.pow(hz / 2300, 2)) }),
	arcos: (n, s) => { const x = sustained(n, Math.min(s, 0.12), { attack: 0.012, release: 0.13, voices: 3, spread: 0.0030, many: 16, tone: (k, hz) => 1 / Math.pow(k, 0.65) / (1 + Math.pow(hz / 3200, 2)) }), bite = track(0.05); for (let i = 0; i < bite.length; i++) bite[i] = noise() * Math.exp(-i / RATE / 0.008); return mix(x, filter(bite, 'band', 2600, 0.9), 0.25); },
	coro: (n, s) => sustained(n, s, { attack: 0.8, release: 1.4, voices: 5, spread: 0.0055, vibrato: 0.004, rate: 5.0, many: 22, tone: (k, hz) => (0.15 + peak(hz, 480, 190) + 0.55 * peak(hz, 850, 200) + 0.16 * peak(hz, 2600, 420)) / Math.sqrt(k) }),
	trompa: (n, s) => sustained(n, s, { attack: 0.10, release: 0.3, voices: 2, spread: 0.0014, vibrato: 0.001, many: 12, swell: 0.32, tone: (k, hz) => 1 / Math.pow(k, 0.6) / (1 + Math.pow(hz / 1700, 2)) }),
	campana: n => { const x = track(3.4), hz = hertz(n); for (const [part, gain, tau] of [[1, 1, 1.3], [2.0, 0.45, 0.8], [3.01, 0.28, 0.45], [5.43, 0.10, 0.18], [8.9, 0.04, 0.08]]) { const off = dice() * 6; for (let i = 0; i < x.length; i++) { const t = i / RATE; x[i] += Math.sin(2 * Math.PI * hz * part * t + off) * gain * Math.exp(-t / tau) * Math.min(1, t / 0.002) * Math.min(1, (3.4 - t) / 0.3); } } return x; },
	// Tambores: la «nota» es la altura.
	tambor: n => { const x = sub(1.1, hertz(n), 0.26), skin = track(0.09); for (let i = 0; i < skin.length; i++) skin[i] = noise() * Math.exp(-i / RATE / 0.014); return mix(x, filter(skin, 'low', 2200), 0.55); },
	pandero: () => { const x = track(0.35); for (let i = 0; i < x.length; i++) { const t = i / RATE; x[i] = noise() * Math.exp(-t / 0.035) + Math.sin(2 * Math.PI * 185 * t) * Math.exp(-t / 0.05) * 0.8; } return filter(filter(x, 'high', 130), 'low', 4200); },
	aro: () => { const x = track(0.12); for (let i = 0; i < x.length; i++) { const t = i / RATE; x[i] = noise() * Math.exp(-t / 0.006) + Math.sin(2 * Math.PI * 820 * t) * Math.exp(-t / 0.012) * 0.7; } return filter(x, 'high', 500); },
	metal: () => { const x = track(2.6); for (let i = 0; i < x.length; i++) { const t = i / RATE; x[i] = noise() * Math.min(1, Math.pow(t / 1.5, 3)) * Math.exp(-Math.max(0, t - 1.5) / 0.35); } return filter(filter(x, 'high', 3200), 'low', 9500); },
};
/** Lo fuerte que suena cada uno: así los volúmenes de las piezas se comparan entre sí. */
const LEVEL = { arpa: 0.20, laud: 0.18, sorda: 0.20, flauta: 0.15, clarinete: 0.14, cuerdas: 0.10, chelo: 0.15, arcos: 0.17, coro: 0.10, trompa: 0.15, campana: 0.13, tambor: 0.36, pandero: 0.16, aro: 0.10, metal: 0.07 };

/** Deja la nota a su volumen, por la media de su trozo más fuerte (0,25 s). */
function level(x, want) {
	const size = Math.round(0.25 * RATE);
	let sum = 0, most = 0;
	for (let i = 0; i < x.length; i++) { sum += x[i] * x[i]; if (i >= size) sum -= x[i - size] * x[i - size]; most = Math.max(most, sum); }
	const k = want / Math.sqrt(most / Math.min(size, x.length));
	return x.map(v => v * k);
}

// --- La sala ----------------------------------------------------------------------------

/** Eco de sala grande (ocho retardos amortiguados y cuatro que difuminan), distinto en cada oído. */
function room(x, side, size, damp) {
	const out = new Float64Array(x.length), shift = side * 23;
	for (const n of [1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617]) {
		const line = new Float64Array(n + shift);
		let soft = 0;
		for (let i = 0, at = 0; i < x.length; i++) { const v = line[at]; soft = v * (1 - damp) + soft * damp; line[at] = x[i] + soft * size; at = at + 1 === line.length ? 0 : at + 1; out[i] += v; }
	}
	for (const n of [556, 441, 341, 225]) {
		const line = new Float64Array(n + shift);
		for (let i = 0, at = 0; i < x.length; i++) { const v = line[at], y = v - out[i]; line[at] = out[i] + v * 0.5; at = at + 1 === line.length ? 0 : at + 1; out[i] = y; }
	}
	return out;
}

// --- Montar una pieza ---------------------------------------------------------------------

/** `parts`: {play, notes, gain, pan (-1 a 1), wet}. `beats`: lo que dura. `round`: da la vuelta. */
function song({ bpm, beats, parts, round = false, tail = 5, hall = 0.88, damp = 0.35, loud = -19 }) {
	const beat = 60 / bpm, long = Math.round((beats * beat + (round ? 0 : tail)) * RATE), dry = [new Float64Array(long), new Float64Array(long)], send = new Float64Array(long), kept = new Map();
	for (const { play, notes, gain = 1, pan = 0, wet = 0.3, loose = 0.007 } of parts) {
		const left = Math.cos((pan + 1) * Math.PI / 4), right = Math.sin((pan + 1) * Math.PI / 4);
		for (const [when, note, beats, force = 1] of notes) {
			const key = [play, note, beats].join();
			if (!kept.has(key)) kept.set(key, level(PLAY[play](note, beats * beat), LEVEL[play]));
			const x = kept.get(key), first = Math.max(0, Math.round((when * beat + (dice() - 0.5) * 2 * loose) * RATE)), g = gain * force * between(0.9, 1.08);
			for (let i = 0; i < x.length; i++) { let at = first + i; if (at >= long) { if (!round) break; at %= long; } dry[0][at] += x[i] * g * left; dry[1][at] += x[i] * g * right; send[at] += x[i] * g * wet; }
		}
	}
	const out = [0, 1].map(c => {
		// Para dar la vuelta, el eco se calcula dos veces seguidas y vale la segunda: así lleva dentro el final.
		let echo;
		if (round) { const twice = new Float64Array(long * 2); twice.set(send); twice.set(send, long); echo = room(twice, c, hall, damp).subarray(long); } else echo = room(send, c, hall, damp);
		const x = dry[c].map((v, i) => v + echo[i] * 0.07);
		return round ? around(x) : filter(x, 'high', 32);
	});
	let sum = 0;
	for (const x of out) for (const v of x) sum += v * v;
	const k = db(loud) / Math.sqrt(sum / long / 2), fade = Math.round(3 * RATE);
	return out.map(x => x.map((v, i) => { const y = v * k, most = 0.62; const s = Math.abs(y) < most ? y : Math.sign(y) * (most + (0.95 - most) * Math.tanh((Math.abs(y) - most) / (0.95 - most))); return round ? s : s * Math.min(1, (long - 1 - i) / fade); }));
}

/** Quita lo más grave de algo que da la vuelta, sin que se note la costura. */
function around(x) { const twice = new Float64Array(x.length * 2); twice.set(x); twice.set(x, x.length); return filter(twice, 'high', 32).slice(x.length); }

/** Acordes: «D3 A3 D4 F#4» por compás (de `bar` pulsos), tenidos. */
const held = (chords, bar, from = 0) => chords.flatMap((c, i) => c.split(' ').map(n => [from + i * bar, midi(n), bar]));
/** Los mismos, nota a nota: `order` dice cuál toca en cada paso (-1, ninguna). */
const broken = (chords, bar, order, from = 0, accent = 0.25) => chords.flatMap((c, i) => { const notes = c.split(' '); return order.map((o, s) => o < 0 ? null : [from + i * bar + s * bar / order.length, midi(notes[o % notes.length]) + 12 * Math.floor(o / notes.length), bar / order.length, s === 0 ? 1 : 1 - accent * (s % 2 ? 1 : 0.5)]).filter(Boolean); });
/** Golpes: una «x» fuerte, una «o» floja y «.» nada, a `each` pulsos; se repite hasta `beats`. */
function beatIt(pattern, each, note, from, beats) { const list = [], p = pattern.replace(/\s/g, ''); for (let s = 0; s * each < beats - 0.001; s++) { const c = p[s % p.length]; if (c !== '.') list.push([from + s * each, note, each, c === 'x' ? 1 : 0.55]); } return list; }
const again = (list, by, up = 0) => list.map(([w, n, b, f]) => [w + by, n + up, b, f]);

const SONGS = {
	// Claro del Alba: re mayor, arpa y flauta. Aquí se oye el tema entero.
	zona_0: () => {
		const A = ['D3 A3 D4 F#4', 'A2 E3 C#4 E4', 'B2 F#3 B3 D4', 'G2 D3 G3 B3'], A2 = ['D3 A3 D4 F#4', 'A2 E3 A3 C#4', 'G2 D3 G3 B3', 'A2 E3 A3 C#4'];
		const B = ['B2 F#3 B3 D4', 'G2 D3 G3 B3', 'D3 A3 D4 F#4', 'A2 E3 A3 C#4', 'E3 B3 E4 G4', 'G2 D3 G3 B3', 'A2 E3 A3 C#4', 'A2 E3 A3 C#4'], END = ['E3 B3 E4 G4', 'A2 E3 A3 C#4', 'D3 A3 D4 F#4', 'D3 A3 D4 F#4'];
		const chords = [...A2.slice(0, 1), ...A2.slice(2, 4), ...A2.slice(0, 1), ...A, ...A2, ...B, ...A, ...END], theme = 'F#5:1.5 E5:.5 D5 A4 | E5:2 C#5 A4 | D5:1.5 E5:.5 F#5 D5 | B4:3 R';
		const tune = line(`${theme} | A4 D5 F#5 A5 | G5:1.5 F#5:.5 E5:2 | D5 B4 G4 B4 | A4:3 R`, 16), middle = line('B4 D5 F#5:1.5 E5:.5 | D5:2 B4:2 | A4 D5 F#5 A5 | E5:3 R | G5:1.5 F#5:.5 E5 B4 | D5:2 B4 G4 | C#5 D5 E5 G5 | E5:3 R', 48), last = line(`${theme} | G5 F#5 E5 B4 | C#5:1.5 D5:.5 E5:2 | D5:4`, 80);
		return song({ bpm: 80, beats: 112, parts: [
			{ play: 'arpa', notes: broken(chords, 4, [0, 1, 2, 3, 4, 3, 2, 1]), gain: 0.85, pan: -0.25, wet: 0.4 },
			{ play: 'cuerdas', notes: held(chords.slice(4), 4, 16), gain: 0.42, pan: 0.15, wet: 0.5 },
			{ play: 'flauta', notes: [...tune, ...last], gain: 0.85, pan: 0.25, wet: 0.55 },
			{ play: 'chelo', notes: again(middle, 0, -12), gain: 0.75, pan: 0.05, wet: 0.45 },
			{ play: 'campana', notes: line('F#6:4 | R:4 | D6:4 | R:4 | A5:4', 80), gain: 0.22, pan: 0.5, wet: 0.7 }] });
	},
	// Bosque Viejo: mi dórico, laúd y cuerda grave. El tema, en menor y más despacio.
	zona_1: () => {
		const A = ['E3 B3 E4 G4', 'D3 A3 D4 F#4', 'E3 B3 E4 G4', 'A2 E3 A3 C#4', 'E3 B3 E4 G4', 'G2 D3 G3 B3', 'D3 A3 D4 F#4', 'E3 B3 E4 G4'], B = ['C3 G3 C4 E4', 'D3 A3 D4 F#4', 'E3 B3 E4 G4', 'B2 F#3 B3 D4', 'C3 G3 C4 E4', 'G2 D3 G3 B3', 'A2 E3 A3 C#4', 'B2 F#3 B3 D4'];
		const chords = [A[0], A[0], ...A, ...B, ...A.slice(0, 4), A[1], A[0]];
		const tune = line('G4:1.5 F#4:.5 E4 B3 | F#4:2 D4 A3 | E4:1.5 F#4:.5 G4 E4 | C#4:3 R | B3 E4 G4 B4 | A4:1.5 G4:.5 D4:2 | F#4 D4 A3 D4 | E4:3 R', 8), high = line('E5 G5 E5:1.5 D5:.5 | F#5:2 D5:2 | E5 B4 G4 B4 | D5:3 R | E5 G5 B5:1.5 G5:.5 | D5:2 B4 D5 | C#5 E5 A5 G5 | F#5:3 R', 40), last = line('G5:1.5 F#5:.5 E5 B4 | F#5:2 D5 A4 | E5:1.5 F#5:.5 G5 E5 | C#5:3 R | D5:2 F#4:2 | E4:4', 72);
		return song({ bpm: 70, beats: 96, parts: [
			{ play: 'laud', notes: broken(chords, 4, [0, 2, 1, 3, 2, 1, 3, 2]), gain: 0.75, pan: -0.3, wet: 0.35 },
			{ play: 'cuerdas', notes: held(chords.map(c => c.split(' ').slice(0, 3).join(' ')), 4), gain: 0.5, pan: 0.2, wet: 0.5 },
			{ play: 'chelo', notes: tune, gain: 0.95, pan: 0.1, wet: 0.45 },
			{ play: 'flauta', notes: [...high, ...last], gain: 0.7, pan: 0.35, wet: 0.65 },
			{ play: 'tambor', notes: beatIt('x...o.o.', 0.5, midi('E2'), 8, 80), gain: 0.22, pan: 0, wet: 0.5 }] });
	},
	// Ciénaga: sol frigio, muy despacio; notas sordas que gotean y un clarinete perdido.
	zona_2: () => {
		const chords = ['G2 D3 G3 Bb3', 'G2 D3 G3 Bb3', 'Ab2 Eb3 Ab3 C4', 'G2 D3 G3 Bb3', 'Eb3 Bb3 Eb4 G4', 'F2 C3 F3 Ab3', 'Ab2 Eb3 Ab3 C4', 'G2 D3 G3 Bb3', 'C3 G3 C4 Eb4', 'Ab2 Eb3 Ab3 C4', 'F2 C3 F3 Ab3', 'G2 D3 G3 Bb3', 'Ab2 Eb3 Ab3 C4', 'G2 D3 G3 Bb3'];
		return song({ bpm: 56, beats: 56, tail: 6, hall: 0.91, damp: 0.5, parts: [
			{ play: 'sorda', notes: broken(chords, 4, [0, -1, 2, 5, -1, 3, -1, 4], 0, 0.4), gain: 0.7, pan: -0.35, wet: 0.6, loose: 0.02 },
			{ play: 'sorda', notes: broken(chords, 4, [-1, -1, -1, 6, -1, -1, 7, -1], 0, 0.4), gain: 0.4, pan: 0.5, wet: 0.8, loose: 0.03 },
			{ play: 'cuerdas', notes: held(chords.map(c => c.split(' ').slice(0, 2).join(' ')), 4), gain: 0.65, wet: 0.5 },
			{ play: 'coro', notes: held(['G3 Bb3', 'Ab3 C4', 'G3 Bb3', 'Ab3 C4', 'G3 D4'], 8, 16), gain: 0.35, pan: -0.1, wet: 0.7 },
			{ play: 'clarinete', notes: line('Bb4:1.5 Ab4:.5 G4 D4 | Ab4:2 Eb4:2 | G4:3 R | R:4 | C5:1.5 Bb4:.5 Ab4 F4 | Ab4 G4:3 | R:4 | Eb5:1.5 D5:.5 C5 G4 | C5:2 Ab4:2 | F4 G4 Ab4 C5 | Bb4:1 G4:3 | Ab4:2 F4:2 | G4:4', 4), gain: 0.75, pan: 0.25, wet: 0.65 }] });
	},
	// Bosque de los Muertos: la menor, campanas y voces.
	zona_3: () => {
		const chords = ['A2 E3 A3 C4', 'F2 C3 F3 A3', 'D3 A3 D4 F4', 'E3 B3 E4 G#4', 'A2 E3 A3 C4', 'C3 G3 C4 E4', 'D3 A3 D4 F4', 'E3 B3 E4 G#4', 'F2 C3 F3 A3', 'C3 G3 C4 E4', 'D3 A3 D4 F4', 'E3 B3 E4 G#4', 'A2 E3 A3 C4', 'A2 E3 A3 C4'];
		return song({ bpm: 54, beats: 56, tail: 7, hall: 0.93, damp: 0.25, parts: [
			{ play: 'campana', notes: line('C6:1.5 B5:.5 A5 E5 | C6:2 A5 F5 | A5:1.5 B5:.5 C6 A5 | G#5:3 R | E5 A5 C6 E6 | D6:1.5 C6:.5 G5:2 | F5 A5 D6 C6 | B5:3 R | R:8 | R:8 | C6:1.5 B5:.5 A5 E5 | A5:4'), gain: 0.65, pan: 0.3, wet: 0.8 },
			{ play: 'coro', notes: held(chords.map(c => c.split(' ').slice(1).join(' ')), 4), gain: 0.6, pan: -0.1, wet: 0.7 },
			{ play: 'cuerdas', notes: held(chords.map(c => c.split(' ')[0]), 4), gain: 0.8, wet: 0.5 },
			{ play: 'arpa', notes: broken(chords, 4, [0, -1, 1, -1, 2, -1, 3, -1]), gain: 0.35, pan: -0.4, wet: 0.7, loose: 0.015 },
			{ play: 'chelo', notes: line('A3:1.5 G3:.5 F3 C4 | E4:2 G3:2 | F3 A3 D4 F4 | E4:3 R', 32), gain: 0.8, pan: 0.05, wet: 0.6 }] });
	},
	// Tierra Quemada: re frigio, tambores lentos y trompas.
	zona_4: () => {
		const chords = ['D2 A2 D3 F3', 'D2 A2 D3 F3', 'Eb2 Bb2 Eb3 G3', 'D2 A2 D3 F3', 'C2 G2 C3 Eb3', 'Bb1 F2 Bb2 D3', 'Eb2 Bb2 Eb3 G3', 'D2 A2 D3 F3'], twice = [...chords, ...chords];
		const tune = line('F3:1.5 Eb3:.5 D3 A2 | Eb3:2 Bb2:2 | D3:3 R | C3 Eb3 G3 C4 | Bb3:2 F3:2 | G3 F3 Eb3 G3 | F3:1 D3:3', 4);
		return song({ bpm: 62, beats: 64, tail: 5, hall: 0.9, damp: 0.45, parts: [
			{ play: 'cuerdas', notes: held(twice, 4), gain: 0.75, wet: 0.45 },
			{ play: 'trompa', notes: [...tune, ...again(tune, 32)], gain: 0.85, pan: 0.2, wet: 0.6 },
			{ play: 'coro', notes: held(twice.slice(8).map(c => c.split(' ').slice(2).join(' ')), 4, 32).map(([w, n, b]) => [w, n + 12, b]), gain: 0.5, pan: -0.2, wet: 0.7 },
			{ play: 'tambor', notes: beatIt('x.....o. x...o.oo', 0.5, midi('D2'), 0, 64), gain: 0.42, wet: 0.5 },
			{ play: 'aro', notes: beatIt('....o... ....o.o.', 0.5, 60, 32, 32), gain: 0.4, pan: 0.5, wet: 0.7 },
			{ play: 'metal', notes: [[28, 60, 1], [60, 60, 1]], gain: 0.5, pan: -0.4, wet: 0.5 }] });
	},
	// Combate: re menor, arcos que no paran y tambores. 32 compases que dan la vuelta.
	combate: () => {
		const bass = ['D2', 'D2', 'Bb1', 'C2', 'D2', 'D2', 'G2', 'A2'], A = [['D3', 'F3'], ['D3', 'F3'], ['Bb2', 'D3'], ['C3', 'E3'], ['D3', 'F3'], ['D3', 'F3'], ['G3', 'Bb3'], ['A3', 'C#4']];
		const run = []; for (let bar = 0; bar < 32; bar++) { const [root, third] = A[bar % 8].map(midi); [0, 0, 12, 0, third - root, 0, 7, 0].forEach((up, s) => run.push([bar * 4 + s * 0.5, root + up, 0.5, s % 4 === 0 ? 1 : 0.68])); }
		const theme = line('F4:1.5 E4:.5 D4 A3 | F4:2 D4:2 | D4:1.5 E4:.5 F4 D4 | E4:3 R | A3 D4 F4 A4 | G4:1.5 F4:.5 D4:2 | Bb3 D4 G4 F4 | E4:2 C#4:2', 32), answer = line('A4:3 F4 | G4:3 E4 | F4:1.5 E4:.5 D4:2 | E4:2 C4:2 | D4:3 F4 | A4:3 D4 | Bb4:2 G4:2 | A4:4', 64);
		return song({ bpm: 132, beats: 128, round: true, hall: 0.80, damp: 0.4, loud: -18, parts: [
			{ play: 'arcos', notes: run, gain: 1.05, pan: -0.25, wet: 0.25 },
			{ play: 'arcos', notes: again(run.filter((_, i) => i % 2 === 0), 0, -12), gain: 0.45, pan: 0.25, wet: 0.25 },
			{ play: 'chelo', notes: Array.from({ length: 32 }, (_, b) => [b * 4, midi(bass[b % 8]), 4]), gain: 0.5, wet: 0.3 },
			{ play: 'trompa', notes: [...theme, ...again(theme, 64)], gain: 1.1, pan: 0.2, wet: 0.5 },
			{ play: 'cuerdas', notes: again(answer, 0, 12), gain: 0.7, pan: -0.1, wet: 0.5 },
			{ play: 'tambor', notes: [...beatIt('x..x..x. x..x.xo.', 0.5, midi('D2'), 0, 128), ...beatIt('........ ......xx', 0.5, midi('A2'), 0, 128)], gain: 0.42, wet: 0.35 },
			{ play: 'pandero', notes: beatIt('..x...x. ..x..ox.', 0.5, 60, 32, 96), gain: 0.75, pan: 0.35, wet: 0.35 },
			{ play: 'metal', notes: [[28.6, 60, 1], [92.6, 60, 1]], gain: 0.7, pan: -0.4, wet: 0.4 }] });
	},
	// El Rey de Ceniza: do menor, más deprisa y con todo.
	jefe: () => {
		const A = [['C2', 'C3 G3 C4 Eb4'], ['C2', 'C3 G3 C4 Eb4'], ['Ab1', 'Ab2 Eb3 Ab3 C4'], ['Bb1', 'Bb2 F3 Bb3 D4'], ['C2', 'C3 G3 C4 Eb4'], ['Db2', 'Db3 Ab3 Db4 F4'], ['F2', 'F3 C4 F4 Ab4'], ['G2', 'G3 B3 D4 G4']];
		const run = []; for (let bar = 0; bar < 40; bar++) { const root = midi(A[bar % 8][0]) + 24, minor = [2, 3, 5, 7].includes(bar % 8) ? 4 : 3; [0, 7, 12, 7, 0, 12 + minor, 12, 7].forEach((up, s) => run.push([bar * 4 + s * 0.5, root + up, 0.5, s % 4 === 0 ? 1 : 0.66])); }
		const theme = line('Eb4:1.5 D4:.5 C4 G3 | Eb4:2 C4:2 | C4:1.5 D4:.5 Eb4 C4 | D4:2 Bb3:2 | G3 C4 Eb4 G4 | F4:1.5 Eb4:.5 Db4:2 | Ab4 G4 F4 C4 | D4:2 B3:2', 32), high = line('G5:4 | Eb5:4 | C5:2 Eb5:2 | D5:4 | G5:4 | Ab5:4 | F5:2 Ab5:2 | G5:4', 96);
		const bars = Array.from({ length: 40 }, (_, b) => b);
		return song({ bpm: 144, beats: 160, round: true, hall: 0.84, damp: 0.35, loud: -17.5, parts: [
			{ play: 'arcos', notes: run, gain: 1.0, pan: -0.3, wet: 0.25 },
			{ play: 'chelo', notes: bars.flatMap(b => [[b * 4, midi(A[b % 8][0]) + 12, 3], [b * 4 + 3, midi(A[b % 8][0]) + 12, 1]]), gain: 0.55, pan: 0.15, wet: 0.3 },
			{ play: 'coro', notes: held(bars.filter(b => b >= 16).map(b => A[b % 8][1]), 4, 64), gain: 0.85, wet: 0.6 },
			{ play: 'trompa', notes: [...theme, ...again(theme, 32), ...again(theme, 96)], gain: 1.15, pan: 0.2, wet: 0.5 },
			{ play: 'trompa', notes: again([...again(theme, 32), ...again(theme, 96)], 0, -12), gain: 0.7, pan: 0.35, wet: 0.5 },
			{ play: 'cuerdas', notes: high, gain: 0.7, pan: -0.15, wet: 0.5 },
			{ play: 'tambor', notes: [...beatIt('x.oxx.o. x.oxx.xx', 0.5, midi('C2'), 0, 160), ...beatIt('....x... ....x.oo', 0.5, midi('G2'), 32, 128)], gain: 0.45, wet: 0.35 },
			{ play: 'pandero', notes: beatIt('..x...x.', 0.5, 60, 0, 160), gain: 0.75, pan: 0.4, wet: 0.35 },
			{ play: 'campana', notes: beatIt('x', 16, midi('C5'), 0, 160), gain: 0.5, pan: -0.45, wet: 0.7 },
			{ play: 'metal', notes: [[28.4, 60, 1], [60.4, 60, 1], [92.4, 60, 1], [156.4, 60, 1]], gain: 0.8, pan: -0.4, wet: 0.4 }] });
	},
};

fs.mkdirSync(OUT, { recursive: true });
const only = process.argv.slice(2);
const todo = Object.keys(SONGS).filter(id => !only.length || only.includes(id)).map(id => () => { plant(1000 + Object.keys(SONGS).indexOf(id)); return save(path.join(OUT, id), SONGS[id](), 3); });
all(todo).then(() => console.log('listo:', only.length ? only.join(' ') : Object.keys(SONGS).length + ' piezas'));
