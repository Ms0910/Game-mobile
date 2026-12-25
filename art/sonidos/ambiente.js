// Sonido ambiente de las cinco zonas, hecho por síntesis (sin grabaciones ni nada de terceros). Uso, desde la raíz del proyecto:
//   node art/sonidos/ambiente.js            (todos)
//   node art/sonidos/ambiente.js rana buho  (solo los que empiezan así)
// Escribe assets/sounds/ambiente/*.ogg (hace falta ffmpeg). Con la misma semilla salen siempre iguales.
// fondo_N: lo que se oye sin parar en la zona N, en estéreo y en bucle. Los demás son sonidos sueltos, en mono, que el juego
// coloca alrededor del jugador (scripts/world/ambience.gd); los que acaban en _1, _2… son variantes de lo mismo.
const fs = require('fs'), path = require('path');
const { RATE, plant, dice, between, noise, track, db, filter, mix, spark, thunder, sub, hall, finish, save, all } = require('./piezas.js');

const OUT = path.join(__dirname, '../../assets/sounds/ambiente');
/** Lo que dura cada fondo y lo que se funde el final con el principio (s). */
const LONG = 24, OVER = 3;
/** Volumen medio de los fondos (dB) y volumen máximo de los sueltos. */
const BED = -25, PEAK = -6;

const TAU = Math.PI * 2;

// --- Piezas ---------------------------------------------------------------------------

/** Curva suave al azar entre `low` y `high`, con un valor nuevo cada `every` segundos. */
function drift(seconds, every, low, high, power = 1) {
	const x = track(seconds), points = Array.from({ length: Math.ceil(seconds / every) + 2 }, () => low + (high - low) * Math.pow(dice(), power));
	for (let i = 0; i < x.length; i++) {
		const at = i / RATE / every, n = Math.floor(at), k = (1 - Math.cos((at - n) * Math.PI)) / 2;
		x[i] = points[n] * (1 - k) + points[n + 1] * k;
	}
	return x;
}

const hiss = seconds => track(seconds).map(noise);
const times = (x, y) => x.map((v, i) => v * y[i]);

/** Ruido grave, como el viento de lejos. */
function brown(seconds) {
	const x = track(seconds);
	let v = 0;
	for (let i = 0; i < x.length; i++) { v = v * 0.998 + noise() * 0.06; x[i] = v; }
	return x;
}

/** Filtro de banda que se mueve: `hz` es una curva o un número. */
function band(x, hz, q) {
	const out = new Float64Array(x.length);
	let low = 0, mid = 0;
	for (let i = 0; i < x.length; i++) {
		const g = Math.tan(Math.PI * Math.min(typeof hz === 'number' ? hz : hz[i], RATE * 0.4) / RATE), k = 1 / q;
		const a = 1 / (1 + g * (g + k)), v3 = x[i] - low, v1 = a * mid + g * a * v3, v2 = low + g * v1;
		mid = 2 * v1 - mid; low = 2 * v2 - low;
		out[i] = v1 * k;
	}
	return out;
}

/** Voz: un zumbido (o lo que sea) por varias resonancias [Hz, fuerza, q]. */
const formants = (x, list) => list.reduce((sum, [hz, gain, q]) => mix(sum, band(x, hz, q), gain), new Float64Array(x.length));

/** Una nota que va de `a` a `b` pasando por `m` (Hz), con principio y final suaves. `rough`: temblor de tono. */
function note(x, at, long, [a, m, b], gain, { second = 0.12, rough = 0, trill = 0, soft = 0.7 } = {}) {
	const first = Math.round(at * RATE), count = Math.round(long * RATE);
	let phase = 0;
	for (let i = 0; i < count && first + i < x.length; i++) {
		const k = i / count, hz = a * (1 - k) * (1 - k) + 2 * (2 * m - (a + b) / 2) * k * (1 - k) + b * k * k;
		phase += hz * (1 + rough * noise() + trill * Math.sin(TAU * 38 * i / RATE)) / RATE;
		const shape = Math.pow(Math.sin(Math.PI * Math.min(1, k * 0.98 + 0.01)), soft);
		x[first + i] += (Math.sin(TAU * phase) + second * Math.sin(TAU * phase * 2)) * shape * gain;
	}
	return x;
}

/** Diente de sierra con el tono y el volumen en curvas, algo irregular: la garganta de un animal. */
function throat(hz, loud, shake) {
	const x = new Float64Array(hz.length);
	let phase = 0, off = 0;
	for (let i = 0; i < x.length; i++) {
		off += (noise() - off) * 0.01;
		phase += hz[i] * (1 + off * shake * 10) / RATE;
		x[i] = (1 - 2 * (phase % 1)) * loud[i];
	}
	return x;
}

/** Curva por puntos [segundo, valor]. */
function curve(seconds, points) {
	const x = track(seconds);
	let n = 0;
	for (let i = 0; i < x.length; i++) {
		const t = i / RATE;
		while (n < points.length - 2 && t > points[n + 1][0]) n++;
		const [t0, a] = points[n], [t1, b] = points[n + 1], k = Math.max(0, Math.min(1, (t - t0) / (t1 - t0)));
		x[i] = a + (b - a) * k * k * (3 - 2 * k);
	}
	return x;
}

/** De lejos: sin agudos y más eco que sonido. */
const far = (x, low, wet, dry = 1) => { const soft = filter(x, 'low', low), wide = hall(soft, wet); return wide.map((v, i) => v - soft[i] * (1 - dry)); };

/** Una burbuja: el tono sube mientras se cierra. */
function blop(x, at, hz, gain, tau) {
	const first = Math.round(at * RATE);
	let phase = 0;
	for (let i = 0; i < tau * 7 * RATE && first + i < x.length; i++) {
		const t = i / RATE;
		phase += hz * (1 + 1.2 * t / tau * 0.3) / RATE;
		x[first + i] += Math.sin(TAU * phase) * Math.exp(-t / tau) * Math.min(1, t / 0.003) * gain;
	}
}

/** Hojas: miles de roces pequeños, más cuanto más sopla. */
function leaves(gust, low, high, grain) {
	const seconds = gust.length / RATE, x = track(seconds);
	const flutter = drift(seconds, 0.09, 0.45, 1), rustle = filter(filter(hiss(seconds), 'high', low), 'low', high);
	for (let i = 0; i < x.length; i++) x[i] = rustle[i] * flutter[i] * gust[i] * gust[i];
	const bits = track(seconds);
	for (let t = 0; t < seconds; t += -Math.log(1 - dice()) / (grain * (0.15 + gust[Math.min(x.length - 1, Math.round(t * RATE))]))) spark(bits, t, Math.pow(dice(), 2) * 0.5, between(0.002, 0.009));
	return mix(x, filter(filter(bits, 'high', low), 'low', high), 0.6);
}

/** Grillo: grupos de golpecitos a una nota muy aguda. */
function cricket(x, hz, gain, every, pulses, pace) {
	for (let t = between(0, every); t < x.length / RATE; t += every * between(0.93, 1.07)) {
		for (let n = 0; n < pulses; n++) note(x, t + n * pace, pace * 0.7, [hz, hz * 1.01, hz * 0.99], gain * (0.6 + 0.4 * n / pulses), { second: 0.05 });
	}
}

/** Crepitar del fuego: chasquidos secos, casi todos pequeños y a veces varios seguidos. */
function crackle(seconds, rate) {
	const x = track(seconds);
	for (let t = 0; t < seconds; t += -Math.log(1 - dice()) / rate) {
		const many = dice() < 0.12 ? 5 : 1;
		for (let n = 0; n < many; n++) spark(x, t + n * between(0.01, 0.04), Math.pow(dice(), 3), between(0.0006, 0.004));
	}
	return filter(filter(x, 'high', 700), 'low', 9000);
}

/** Funde el final con el principio para que dé la vuelta sin notarse. */
function loop(x, seconds, over) {
	const n = Math.round(seconds * RATE), m = Math.round(over * RATE), out = x.slice(0, n);
	for (let i = 0; i < m; i++) { const k = i / m; out[i] = x[i] * Math.sqrt(k) + x[n + i] * Math.sqrt(1 - k); }
	return out;
}

/** Nota sostenida que da vueltas enteras en `seconds`, para añadirla ya hecho el bucle. `beat`: cuántas veces respira. */
function hold(x, seconds, hz, gain, beat, turn) {
	const whole = Math.round(hz * seconds) / seconds;
	for (let i = 0; i < x.length; i++) { const t = i / RATE; x[i] += Math.sin(TAU * whole * t + turn) * gain * (0.6 + 0.4 * Math.sin(TAU * beat * t / seconds + turn * 2)); }
}

/** Deja los dos canales a ese volumen medio, con los picos redondeados. */
function level(pair, loud) {
	let sum = 0;
	for (const x of pair) for (const v of x) sum += v * v;
	const gain = db(loud) / Math.sqrt(sum / pair.length / pair[0].length);
	return pair.map(x => x.map(v => Math.tanh(v * gain * 1.5) / 1.5));
}

// --- Los fondos -----------------------------------------------------------------------

/** Hace el fondo: `side` devuelve un canal (con lo que comparten los dos en `gust`) y `after` añade lo que ya da la vuelta. */
function bed(gust, side, after) {
	return level([0, 1].map(n => {
		// El filtro, antes de cerrar el bucle: arranca de cero y en el empalme daría un chasquido.
		const x = loop(filter(side(gust, n), 'high', 28), LONG, OVER);
		if (after) after(x, n);
		return x;
	}), BED);
}
const ALL = LONG + OVER;

const beds = [
	// Claro del Alba: brisa, hierba y algún saltamontes.
	() => bed(drift(ALL, 2.6, 0.25, 1, 1.3), (gust, n) => {
		const x = times(band(hiss(ALL), gust.map(g => 260 + 420 * g), 0.8), gust);
		mix(x, leaves(gust, 2200, 7500, 50), 0.16);
		const bug = track(ALL);
		for (let t = between(0.5, 3); t < ALL; t += between(2.5, 6)) {
			const long = between(0.5, 1.3), hz = between(5200, 6400), gain = between(0.3, 1);
			for (let k = 0; k < long; k += 1 / 24) note(bug, t + k, 0.026, [hz, hz, hz], gain * Math.sin(Math.PI * k / long), { rough: 0.22 });
		}
		return mix(x, bug, 0.018);
	}),
	// Bosque Viejo: copas altas que se mecen, con más cuerpo.
	() => bed(drift(ALL, 3.4, 0.2, 1, 1.2), (gust, n) => {
		const x = times(band(hiss(ALL), gust.map(g => 170 + 260 * g), 0.9), gust);
		mix(x, brown(ALL), 0.05);
		return mix(x, leaves(gust, 1300, 5600, 110), 0.40);
	}),
	// Ciénaga: aire quieto, grillos por todas partes, agua y algún mosquito.
	() => bed(drift(ALL, 5, 0.3, 0.7), (gust, n) => {
		const x = mix(times(band(hiss(ALL), 150, 0.7), gust), brown(ALL), 0.03);
		const bugs = track(ALL);
		for (const [hz, gain, every, pulses, pace, left] of [[3850, 1, 0.62, 3, 0.034, 0.9], [4180, 0.8, 0.81, 4, 0.029, 0.15], [4520, 0.6, 0.47, 2, 0.04, 0.6], [3320, 0.5, 1.13, 5, 0.026, 0.35], [2870, 0.35, 1.9, 9, 0.022, 0.75]]) {
			plant(9000 + hz + n);
			cricket(bugs, hz, gain * Math.sqrt(n ? 1 - left : left), every, pulses, pace);
		}
		mix(x, bugs, 0.075);
		const water = track(ALL);
		for (let t = 0; t < ALL; t += between(0.08, 0.7)) blop(water, t, between(380, 1100), Math.pow(dice(), 2), between(0.012, 0.03));
		mix(x, water, 0.22);
		const fly = track(ALL);
		for (let t = between(2, 6); t < ALL - 3; t += between(6, 11)) { const hz = between(520, 610); note(fly, t, between(1.4, 2.6), [hz, hz * 1.12, hz * 0.94], 1, { second: 0.5, rough: 0.05, soft: 2 }); }
		return mix(x, fly, 0.03);
	}),
	// Bosque de los Muertos: viento hueco que silba entre las ramas, un acorde que no resuelve y susurros.
	() => bed(drift(ALL, 3.8, 0.1, 1, 1.5), (gust, n) => {
		const air = hiss(ALL), x = mix(times(band(air, gust.map(g => 130 + 170 * g), 1.2), gust), brown(ALL), 0.06);
		mix(x, times(band(air, drift(ALL, 2.3, 380, 720), 16), gust), 1.0);
		mix(x, times(band(air, drift(ALL, 3.1, 820, 1260), 24), times(gust, gust)), 0.7);
		const breath = drift(ALL, 0.17, 0, 1, 2.5), come = drift(ALL, 4, 0, 1, 3), voice = formants(hiss(ALL), [[drift(ALL, 0.2, 500, 1100), 1, 6], [drift(ALL, 0.23, 1500, 2700), 0.8, 8]]);
		return mix(x, times(times(voice, breath), come), 0.5);
	}, (x, n) => {
		for (const [hz, gain, beat] of [[55, 0.05, 2], [82.6, 0.028, 3], [87.3, 0.022, 5], [110.4, 0.016, 4], [164.8, 0.006, 7]]) hold(x, LONG, hz + n * 0.13, gain, beat, hz + n);
	}),
	// Tierra Quemada: la tierra ronca, el fuego sopla y todo crepita.
	() => bed(drift(ALL, 3, 0.35, 1), (gust, n) => {
		const deep = filter(brown(ALL), 'low', 95), x = times(deep.map(v => Math.tanh(v * 2.2)), gust);
		mix(x, times(times(band(hiss(ALL), 240, 0.7), drift(ALL, 0.11, 0.5, 1)), gust), 1.5);
		mix(x, times(band(hiss(ALL), gust.map(g => 500 + 500 * g), 1.5), gust), 0.6);
		return mix(x, crackle(ALL, 26), 1.1);
	}, (x, n) => {
		for (const [hz, gain, beat] of [[41.2, 0.10, 2], [61.8, 0.05, 3], [43.7, 0.05, 5]]) hold(x, LONG, hz + n * 0.09, gain, beat, hz + n);
	}),
];

// --- Los sueltos ----------------------------------------------------------------------

/** Pájaros del día: cada uno, su canción. */
const songs = [
	// Petirrojo: frase de notas todas distintas.
	x => { let t = 0.05; for (let n = 0; n < 8; n++) { const a = between(2600, 4600), long = between(0.07, 0.19); note(x, t, long, [a, a * between(0.8, 1.3), a * between(0.75, 1.2)], between(0.5, 1), { trill: dice() < 0.35 ? 0.05 : 0 }); t += long + between(0.03, 0.12); } },
	// Carbonero: dos notas, arriba y abajo, varias veces.
	x => { for (let n = 0; n < 4; n++) { note(x, 0.05 + n * 0.36, 0.13, [4100, 4250, 4150], 1, { second: 0.2 }); note(x, 0.22 + n * 0.36, 0.13, [3150, 3100, 3050], 0.8, { second: 0.2 }); } },
	// Pinzón: notas cada vez más rápidas que caen, y un remate.
	x => { let t = 0.05, hz = 4700; for (let n = 0; n < 11; n++) { note(x, t, 0.065, [hz * 1.15, hz, hz * 0.85], 0.4 + n * 0.05); t += 0.135 - n * 0.006; hz *= 0.945; } note(x, t + 0.02, 0.17, [2500, 4300, 3300], 1, { trill: 0.03 }); },
	// Mirlo: despacio, grave y aflautado.
	x => { let t = 0.05; for (const [a, m, b, long] of [[1900, 2100, 1750, 0.22], [2300, 2250, 2600, 0.18], [1700, 1650, 1950, 0.30], [2900, 3700, 2500, 0.12]]) { const k = between(0.95, 1.06); note(x, t, long, [a * k, m * k, b * k], 1, { second: 0.08 }); t += long + between(0.05, 0.11); } },
	// Gorjeo corto.
	x => { for (let n = 0; n < 3; n++) note(x, 0.05 + n * 0.16, 0.08, [3400, 5200, 3900], 0.8, { second: 0.15 }); },
];
const song = n => { const x = track(2.6); songs[n](x); return finish(hall(x, 0.12), 900, PEAK, 0.3, 0.4); };

function cuckoo() {
	const x = track(3.4);
	for (let n = 0; n < 2; n++) { note(x, 0.05 + n * 1.15, 0.17, [690, 705, 690], 1, { second: 0.1 }); note(x, 0.40 + n * 1.15, 0.26, [560, 565, 550], 0.9, { second: 0.1 }); }
	return finish(far(x, 2200, 0.22), 300, PEAK, 0.3, 0.5);
}

/** Pájaro carpintero: el tronco suena a hueco. */
function woodpecker() {
	const x = track(1.8), hits = track(1.8);
	for (let n = 0; n < 15; n++) spark(hits, 0.03 + n * 0.054 - n * n * 0.0004, 1 - Math.abs(n - 5) / 14, 0.004);
	mix(x, formants(hits, [[720, 1, 9], [1240, 0.8, 9], [2100, 0.4, 6]]));
	return finish(far(x, 3600, 0.25), 250, PEAK, 0.6, 0.4);
}

/** Tronco que cruje al mecerse: se agarra y se suelta, cada vez a otro ritmo. */
function creak() {
	const long = between(0.9, 1.6), x = track(long + 0.9), pace = drift(long, 0.25, 16, 75);
	for (let t = 0.02; t < long;) { spark(x, t, Math.sin(Math.PI * t / long) * between(0.5, 1), 0.0016); t += between(0.8, 1.2) / pace[Math.min(pace.length - 1, Math.round(t * RATE))]; }
	const k = between(0.8, 1.2);
	return finish(far(formants(x, [[310 * k, 1, 8], [640 * k, 0.9, 10], [1180 * k, 0.5, 10], [2050 * k, 0.25, 8]]), 3000, 0.2), 140, PEAK, 0.8, 0.4);
}

/** Una rama que se parte, no muy lejos. */
function twig() {
	const x = track(1.0);
	spark(x, 0.02, 1, 0.003);
	for (let n = 0; n < 6; n++) spark(x, 0.02 + between(0.01, 0.16), between(0.15, 0.6), between(0.001, 0.005));
	return finish(far(mix(formants(x, [[900, 1, 4], [1900, 0.8, 4]]), x, 0.3), 5200, 0.16), 300, PEAK, 0.8, 0.3);
}

/** Ranas: la garganta suelta golpes y la boca resuena. [golpes por s, resonancias, duración, veces, pausa] */
const FROGS = [[42, [[520, 1, 5], [1250, 0.9, 6]], 0.24, 3, 0.36], [27, [[780, 1, 7], [1900, 0.7, 7]], 0.34, 2, 0.5], [88, [[240, 1, 4], [610, 0.7, 5]], 0.55, 1, 0.8], [64, [[1450, 1, 8], [2600, 0.6, 8]], 0.12, 5, 0.19]];
function frog(n) {
	const [pace, mouth, long, many, gap] = FROGS[n], x = track(many * gap + 1.0);
	for (let k = 0; k < many; k++) for (let t = 0; t < long; t += between(0.96, 1.04) / pace) spark(x, 0.03 + k * gap + t, Math.pow(Math.sin(Math.PI * (0.08 + 0.9 * t / long)), 0.6), 0.0022);
	return finish(hall(formants(x, mouth), 0.10), 90, PEAK, 1, 0.4);
}

function bubbles() {
	const x = track(1.6);
	for (let t = 0.03, n = Math.round(between(2, 5)); n > 0; n--) { blop(x, t, between(170, 420), between(0.4, 1), between(0.03, 0.07)); t += between(0.07, 0.24); }
	return finish(hall(x, 0.08), 90, PEAK, 0.4, 0.3);
}

/** Algo que se mete en el agua. */
function plunge() {
	const x = track(1.7), splash = filter(filter(times(hiss(1.7), curve(1.7, [[0, 0], [0.02, 1], [0.12, 0.35], [0.7, 0]])), 'high', 500), 'low', 5200);
	mix(x, splash, 0.6);
	blop(x, 0.03, 190, 1, 0.07);
	for (let n = 0; n < 7; n++) blop(x, between(0.12, 0.8), between(500, 1400), between(0.05, 0.3), between(0.012, 0.03));
	return finish(hall(x, 0.10), 110, PEAK, 0.5, 0.4);
}

/** Graznido: garganta rota por tres resonancias. */
function crow(n) {
	const many = [1, 2, 3][n], gap = 0.46, x = track(many * gap + 1.4);
	for (let k = 0; k < many; k++) {
		const long = between(0.26, 0.36), top = between(430, 520);
		const hz = curve(long, [[0, top * 0.8], [long * 0.2, top], [long, top * 0.72]]), loud = curve(long, [[0, 0], [0.03, 1], [long * 0.65, 0.8], [long, 0]]);
		const raw = mix(throat(hz, loud, 0.5), times(hiss(long), loud), 0.7).map((v, i) => v * (0.65 + 0.35 * Math.sin(TAU * 74 * i / RATE)));
		mix(x, formants(raw, [[1050, 1, 3.5], [1620, 0.9, 5], [2900, 0.45, 5]]), between(0.8, 1), 0.02 + k * gap * between(0.95, 1.1));
	}
	return finish(hall(x, 0.20), 350, PEAK, 1.1, 0.5);
}

function owl() {
	const x = track(4.6);
	for (const [at, long, gain] of [[0.05, 0.42, 0.9], [1.05, 0.16, 0.5], [1.32, 0.16, 0.6], [1.62, 0.75, 1]]) {
		note(x, at, long, [375, 398, 362], gain, { second: 0.10, rough: 0.03, trill: long > 0.5 ? 0.012 : 0 });
		mix(x, times(band(hiss(long), 400, 5), curve(long, [[0, 0], [long / 2, 1], [long, 0]])), 0.35 * gain, at);
	}
	return finish(far(x, 1500, 0.34), 180, PEAK, 0.3, 0.8);
}

/** Lamento de alguien que ya no está del todo: «ooo-aaa-ooo», muy lejos. */
function moan(n) {
	const long = [2.6, 3.4, 2.0][n], base = [118, 92, 146][n], x = track(long + 2.4);
	const hz = curve(long, [[0, base * 0.9], [long * 0.35, base * 1.28], [long, base * 0.74]]).map((v, i) => v * (1 + 0.018 * Math.sin(TAU * 4.6 * i / RATE)));
	const loud = curve(long, [[0, 0], [long * 0.3, 1], [long * 0.6, 0.75], [long, 0]]);
	const mouth = curve(long, [[0, 0], [long * 0.45, 1], [long, 0]]);
	const raw = mix(throat(hz, loud, 0.35), times(hiss(long), loud), 0.25);
	mix(x, formants(raw, [[mouth.map(m => 330 + 330 * m), 1, 6], [mouth.map(m => 780 + 380 * m), 0.7, 8], [2450, 0.12, 8]]), 1, 0.05);
	return finish(far(x, 1700, 0.5, 0.45), 90, PEAK, 0.5, 1.0);
}

/** Una campana rajada, a lo lejos. */
function bell() {
	const x = track(8);
	for (const [k, gain, tau] of [[0.5, 0.6, 4.5], [1, 0.8, 3], [1.19, 0.7, 2.6], [1.52, 0.35, 1.8], [2.01, 0.6, 1.6], [2.63, 0.3, 0.9], [3.05, 0.2, 0.7], [4.2, 0.15, 0.4]])
		for (const off of [1, 1.004]) for (let i = 0; i < x.length; i++) { const t = i / RATE; x[i] += Math.sin(TAU * 196 * k * off * t) * gain * 0.5 * Math.exp(-t / tau) * Math.min(1, t / 0.004); }
	return finish(far(x, 1500, 0.35, 0.7), 70, PEAK, 0.3, 2.5);
}

/** Algo revienta bajo la tierra. */
function boom() {
	const x = track(5);
	mix(x, thunder(5, 6), 1.2);
	mix(x, sub(2, between(44, 56), 0.5), 0.7);
	return finish(far(x, 900, 0.25), 30, PEAK, 1, 1.6);
}

/** Lava espesa: burbujas lentas que se abren y salpican. */
function lava() {
	const x = track(1.8);
	for (let t = 0.03, n = Math.round(between(2, 4)); n > 0; n--) {
		blop(x, t, between(72, 135), 1, between(0.06, 0.12));
		mix(x, times(band(hiss(0.3), between(350, 700), 1.2), curve(0.3, [[0, 0], [0.02, 1], [0.3, 0]])), 0.35, t + 0.09);
		t += between(0.2, 0.42);
	}
	return finish(hall(x, 0.10), 45, PEAK, 0.9, 0.4);
}

/** Alas: golpes de aire. `birds` pájaros a `beat` golpes por segundo, cada vez más lejos. */
function wings(birds, beat, low, high, seconds) {
	const x = track(seconds);
	for (let n = 0; n < birds; n++) {
		const pace = beat * between(0.88, 1.15), late = birds > 1 ? between(0, 0.35) : 0;
		for (let t = late; t < seconds - 0.1; t += 1 / pace) {
			const long = Math.min(0.09, 0.6 / pace), puff = times(hiss(long), curve(long, [[0, 0], [long * 0.25, 1], [long, 0]]));
			mix(x, puff, Math.exp(-(t - late) / (seconds * 0.33)) * between(0.7, 1) / Math.sqrt(birds), t);
		}
	}
	return finish(filter(filter(x, 'high', low), 'low', high), low, PEAK, 0.5, 0.4);
}

/** El fuego de un brasero, en bucle. */
function fire() {
	const seconds = 8, over = 1, whole = seconds + over;
	const x = times(band(hiss(whole), 210, 0.7), drift(whole, 0.10, 0.35, 1));
	mix(x, times(band(hiss(whole), 900, 0.8), drift(whole, 0.13, 0, 1, 2)), 0.25);
	mix(x, crackle(whole, 15), 1.1);
	return level([loop(x, seconds, over)], -22)[0];
}

/** Agua que corre, en bucle: el rumor de abajo, el siseo de arriba y miles de burbujas. `rush`: 0, un río tranquilo; 1, una cascada. */
function water(rush) {
	const seconds = 12, over = 2, whole = seconds + over;
	const swell = drift(whole, 1.7, 0.7, 1), x = times(band(hiss(whole), 330 - 120 * rush, 0.6), swell);
	mix(x, times(band(hiss(whole), 900 + 500 * rush, 0.5), drift(whole, 0.45, 0.45, 1)), 0.5 + 0.5 * rush);
	mix(x, times(filter(filter(hiss(whole), 'high', 2200), 'low', 8500), drift(whole, 0.23, 0.3, 1)), 0.05 + 0.22 * rush);
	if (rush) mix(x, times(filter(brown(whole), 'low', 120), drift(whole, 0.8, 0.6, 1)), 0.9 * rush);
	const drops = track(whole);
	for (let t = 0; t < whole - 0.2; t += -Math.log(1 - dice()) / (60 - 30 * rush)) blop(drops, t, between(380, 1500), Math.pow(dice(), 2.5), between(0.006, 0.028));
	mix(x, drops, 0.85 - 0.6 * rush);
	return level([loop(filter(x, 'high', 45), seconds, over)], -22)[0];
}

// --- Escribir -------------------------------------------------------------------------

fs.mkdirSync(OUT, { recursive: true });
const only = process.argv.slice(2), todo = [];
let next = 0;
function make(name, sound, quality) {
	const seed = 7001 + 37 * next++;
	if (only.length && !only.some(o => name.startsWith(o))) return;
	todo.push(() => { plant(seed); const made = sound(); return save(path.join(OUT, name), Array.isArray(made) ? made : [made], quality); });
}
const several = (name, many, sound) => { for (let n = 0; n < many; n++) make(`${name}_${n + 1}`, () => sound(n)); };

beds.forEach((sound, zone) => make(`fondo_${zone}`, sound, 4));
several('pajaro', songs.length, song);
make('cuco_1', cuckoo);
several('carpintero', 2, woodpecker);
several('crujido', 3, creak);
several('rama', 2, twig);
several('rana', FROGS.length, frog);
several('burbujas', 3, bubbles);
several('chapuzon', 2, plunge);
several('cuervo', 3, crow);
make('buho_1', owl);
several('lamento', 3, moan);
make('campana_1', bell);
several('erupcion', 2, boom);
several('lava', 3, lava);
several('bandada', 2, () => wings(6, 15, 500, 6500, 1.8));
several('alas', 2, () => wings(1, 6.5, 160, 2600, 2.0));
make('fuego', fire);
make('rio', () => water(0));
make('cascada', () => water(1));
all(todo).then(() => console.log('listo:', fs.readdirSync(OUT).filter(f => f.endsWith('.ogg')).length, 'sonidos'));
