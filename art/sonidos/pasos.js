// Pisadas según el suelo, hechas por síntesis (sin grabaciones ni nada de terceros). Uso, desde la raíz del proyecto:
//   node art/sonidos/pasos.js
// Escribe assets/sounds/pasos/<suelo>_1…4.ogg (hace falta ffmpeg). Con la misma semilla salen siempre iguales.
const fs = require('fs'), path = require('path');
const { RATE, plant, dice, between, noise, track, filter, mix, spark, sub, finish, save, all } = require('./piezas.js');

const OUT = path.join(__dirname, '../../assets/sounds/pasos');
const LONG = 0.42, MANY = 4;

/** Ruido entre dos frecuencias, que sube en `rise` y se apaga en `tau` (s). */
function brush(low, high, rise, tau, rough = 0) {
	const x = track(LONG);
	let grain = 1;
	for (let i = 0; i < x.length; i++) {
		const t = i / RATE;
		if (rough > 0 && i % 90 === 0) grain = 1 - rough + rough * 2 * dice();
		x[i] = noise() * grain * Math.min(1, t / rise) * Math.exp(-Math.max(0, t - rise) / tau);
	}
	return filter(filter(x, 'high', low), 'low', high);
}

/** Granos sueltos que crujen: tierra, hojas, brasas. */
function grit(many, tau, low, high, size) {
	const x = track(LONG);
	for (let i = 0; i < many; i++) { const at = -Math.log(1 - dice() * 0.95) * tau; if (at < LONG) spark(x, at, between(0.15, 1) * Math.exp(-at / tau * 0.6), between(size * 0.4, size)); }
	return filter(filter(x, 'high', low), 'low', high);
}

/** El peso del pie. */
const weight = (hz, tau) => filter(sub(LONG, hz * between(0.92, 1.08), tau), 'low', 260);

/** Ruido por un filtro que resuena y se mueve: el chapoteo del barro. */
function squelch(from, top, to, seconds) {
	const x = track(LONG);
	let low = 0, band = 0;
	for (let i = 0; i < x.length; i++) {
		const t = i / RATE, k = Math.min(1, t / seconds), hz = k < 0.45 ? from + (top - from) * k / 0.45 : top + (to - top) * (k - 0.45) / 0.55;
		const f = 2 * Math.sin(Math.PI * hz / RATE);
		low += f * band; band += f * (noise() - low - 0.16 * band);
		x[i] = band * Math.sin(Math.PI * k) * (k < 1 ? 1 : 0);
	}
	return x;
}

/** Burbuja: un tono corto que sube. */
function bubble(x, at, hz, gain) {
	const first = Math.round(at * RATE), tau = between(0.012, 0.03);
	let phase = 0;
	for (let i = 0; i < tau * 6 * RATE && first + i < x.length; i++) { const t = i / RATE; phase += hz * (1 + t * 9) / RATE; x[first + i] += Math.sin(2 * Math.PI * phase) * gain * Math.exp(-t / tau) * Math.min(1, t / 0.002); }
}

/** Apoya el talón y luego la punta: el mismo sonido dos veces, más flojo la segunda. */
function heelToe(heel, toe, gain = 0.6) {
	const x = track(LONG);
	mix(x, heel, 1);
	mix(x, toe, gain, between(0.055, 0.08));
	return x;
}

const GROUNDS = {
	hierba: () => { const x = heelToe(brush(900, 5200, 0.012, 0.035, 0.6), brush(1300, 6500, 0.02, 0.045, 0.6)); mix(x, weight(74, 0.035), 0.16); return finish(x, 60, -13, 0.7, 0.08); },
	tierra: () => { const x = heelToe(grit(70, 0.030, 700, 6000, 0.0012), grit(60, 0.040, 1100, 7500, 0.0010), 0.7); mix(x, brush(250, 1500, 0.003, 0.018), 0.8); mix(x, weight(82, 0.032), 0.24); return finish(x, 60, -11, 0.8, 0.08); },
	hojas: () => { const x = heelToe(grit(110, 0.045, 1200, 9000, 0.0020), grit(90, 0.055, 1600, 9500, 0.0016), 0.8); mix(x, brush(1500, 7000, 0.015, 0.05, 0.9), 0.5); mix(x, weight(70, 0.035), 0.14); return finish(x, 60, -12, 0.8, 0.08); },
	barro: () => { const x = heelToe(squelch(between(260, 340), between(700, 950), 300, 0.13), squelch(500, between(1100, 1500), 420, 0.09), 0.5); mix(x, weight(66, 0.05), 0.45); for (let i = 0; i < 3; i++) bubble(x, between(0.05, 0.2), between(380, 900), 0.10); return finish(x, 45, -11, 0.8, 0.1); },
	agua: () => { const x = heelToe(brush(500, 5500, 0.008, 0.055, 0.7), brush(900, 7500, 0.03, 0.08, 0.8), 0.7); mix(x, weight(70, 0.05), 0.25); for (let i = 0; i < 9; i++) bubble(x, between(0.02, 0.28), between(500, 1900), between(0.05, 0.18)); return finish(x, 60, -10, 0.8, 0.1); },
	ceniza: () => { const x = heelToe(brush(300, 2300, 0.008, 0.032, 0.4), brush(500, 3000, 0.015, 0.045, 0.4), 0.6); mix(x, weight(68, 0.045), 0.26); mix(x, grit(16, 0.07, 2500, 9000, 0.0014), 0.5); return finish(x, 50, -12, 0.8, 0.08); },
};

fs.mkdirSync(OUT, { recursive: true });
const todo = [];
let next = 500;
for (const [ground, sound] of Object.entries(GROUNDS)) for (let n = 1; n <= MANY; n++) { const from = next++; todo.push(() => { plant(from); return save(path.join(OUT, `${ground}_${n}`), [sound()], 4); }); }
all(todo).then(() => console.log('listo:', fs.readdirSync(OUT).filter(f => f.endsWith('.ogg')).length, 'pisadas'));
