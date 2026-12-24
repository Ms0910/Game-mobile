// Voces de esfuerzo y de dolor, hechas por síntesis (sin grabaciones ni nada de terceros). Uso, desde la raíz del proyecto:
//   node art/sonidos/voces.js
// Escribe assets/sounds/voces/<cuerpo>_<que>_<letra>.ogg (hace falta ffmpeg). Con la misma semilla salen siempre iguales.
// Una garganta (pulsos con su temblor, y aire) por una boca: resonancias que se mueven de una vocal a otra.
const fs = require('fs'), path = require('path');
const { RATE, plant, dice, between, noise, track, filter, finish, save, all } = require('./piezas.js');

const OUT = path.join(__dirname, '../../assets/sounds/voces');
/** Resonancias de cada vocal en un hombre (Hz). */
const VOWELS = { a: [700, 1150, 2500, 3400], o: [520, 880, 2450, 3300], e: [560, 1650, 2500, 3500], u: [400, 800, 2300, 3200] };
const WIDE = [95, 110, 160, 230], LOUD = [1, 1.1, 1.0, 0.7];
/** Tono de cada cuerpo (Hz) y lo que se achica la boca. */
const BODIES = { masculino: { hz: 118, mouth: 1 }, femenino: { hz: 214, mouth: 1.17 } };

const at = (points, t) => { for (let i = 1; i < points.length; i++) if (t <= points[i][0]) { const [a, v] = points[i - 1], [b, w] = points[i]; return v + (w - v) * (t - a) / (b - a); } return points[points.length - 1][1]; };

/** `pitch`, `loud` y `air`: curvas [segundo, valor]. `from` y `to`, vocales. `rasp`: lo rota que va la voz. */
function voice(who, seconds, { pitch, loud, air, from, to, rasp }) {
	const body = BODIES[who], source = track(seconds), breath = track(seconds), out = track(seconds);
	let phase = 0, wobble = 0, power = 1, last = 0, odd = false;
	for (let i = 0; i < source.length; i++) {
		const t = i / RATE;
		phase += body.hz * at(pitch, t) * (1 + wobble) / RATE;
		if (phase >= 1) { phase -= 1; odd = !odd; wobble = (dice() - 0.5) * (0.025 + 0.10 * rasp); power = 1 - dice() * 0.25 * rasp - (odd ? 0.35 * rasp : 0); }
		// Se abre despacio y se cierra de golpe.
		const open = 0.62, flow = phase < open ? 0.5 - 0.5 * Math.cos(Math.PI * Math.min(phase / (open * 0.72), 1)) * 1 - (phase > open * 0.72 ? (phase - open * 0.72) / (open * 0.28) : 0) : 0;
		source[i] = (flow - last) * 26 * power * at(loud, t);
		last = flow;
		breath[i] = noise() * at(air, t) * (0.6 + 0.4 * (phase < open ? 1 : 0));
	}
	const thin = filter(breath, 'high', 500);
	// Forzando la voz, los agudos salen más.
	for (let i = source.length - 1; i > 0; i--) source[i] = source[i] * 3 - source[i - 1] * 2.7;
	for (let f = 0; f < 4; f++) {
		let y1 = 0, y2 = 0;
		const r = Math.exp(-Math.PI * WIDE[f] * body.mouth / RATE);
		for (let i = 0; i < out.length; i++) {
			const k = Math.min(1, i / out.length * 1.3), hz = (VOWELS[from][f] * (1 - k) + VOWELS[to][f] * k) * body.mouth;
			const y = (1 - r) * (source[i] + thin[i] * 0.5) * 6 + 2 * r * Math.cos(2 * Math.PI * hz / RATE) * y1 - r * r * y2;
			y2 = y1; y1 = y;
			out[i] += y * LOUD[f] * (f % 2 ? -1 : 1);
		}
	}
	return finish(filter(out, 'low', 6200), who === 'femenino' ? 150 : 85, -9, 0.75, 0.06);
}

/** «¡Ha!», el aire que se suelta con el golpe. */
const effort = (long, up) => who => voice(who, long, {
	pitch: [[0, 1.15 * up], [0.05, 1.45 * up], [long, 0.95 * up]], loud: [[0, 0], [0.035, 0.1], [0.06, 1], [long * 0.55, 0.6], [long * 0.9, 0]],
	air: [[0, 0], [0.02, 0.5], [0.07, 0.25], [long * 0.6, 0.35], [long, 0]], from: 'a', to: up > 1.05 ? 'e' : 'o', rasp: 0.35 });
/** «¡Ugh!», le han dado. */
const hurt = (long, up, vowel) => who => voice(who, long, {
	pitch: [[0, 1.7 * up], [0.04, 1.85 * up], [long * 0.5, 1.3 * up], [long, 0.85 * up]], loud: [[0, 0], [0.015, 1], [long * 0.4, 0.8], [long * 0.92, 0]],
	air: [[0, 0.3], [long * 0.5, 0.2], [long, 0]], from: vowel, to: 'u', rasp: 0.7 });
/** Cae. */
const fall = who => voice(who, 0.95, {
	pitch: [[0, 1.6], [0.08, 1.9], [0.45, 1.3], [0.95, 0.7]], loud: [[0, 0], [0.03, 1], [0.4, 0.75], [0.9, 0]], air: [[0, 0.2], [0.4, 0.3], [0.95, 0.05]], from: 'a', to: 'o', rasp: 0.8 });

const LINES = { golpe_a: effort(0.24, 1), golpe_b: effort(0.21, 1.08), golpe_c: effort(0.27, 0.94), fuerte_a: effort(0.42, 1.18), fuerte_b: effort(0.38, 1.1),
	dolor_a: hurt(0.30, 1, 'a'), dolor_b: hurt(0.26, 1.1, 'e'), dolor_c: hurt(0.34, 0.92, 'o'), caida_a: fall };

fs.mkdirSync(OUT, { recursive: true });
const todo = [];
let next = 900;
for (const who of Object.keys(BODIES)) for (const [name, line] of Object.entries(LINES)) { const from = next++; todo.push(() => { plant(from); return save(path.join(OUT, `${who}_${name}`), [line(who)]); }); }
all(todo).then(() => console.log('listo:', fs.readdirSync(OUT).filter(f => f.endsWith('.ogg')).length, 'voces'));
