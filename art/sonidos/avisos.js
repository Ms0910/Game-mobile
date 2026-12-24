// Avisos de la partida, hechos por síntesis (sin grabaciones ni nada de terceros). Uso, desde la raíz del proyecto:
//   node art/sonidos/avisos.js
// Escribe assets/sounds/avisos/*.ogg (hace falta ffmpeg). Con la misma semilla salen siempre iguales.
// nivel (se sube de nivel), mision (se cumple una misión), jefe (te ha visto el jefe final) y temblor (golpea el suelo).
const fs = require('fs'), path = require('path');
const { RATE, plant, dice, noise, track, mix, sub, hall, finish, save, all } = require('./piezas.js');

const OUT = path.join(__dirname, '../../assets/sounds/avisos');

/** Cuerda pulsada: una nota con sus armónicos, que se apagan antes cuanto más agudos. */
function pluck(seconds, hz, tau) {
	const x = track(seconds);
	for (let n = 1; n <= 9; n++) {
		const off = dice() * 6, gain = 1 / Math.pow(n, 1.35), fall = tau / (0.6 + n * 0.4), up = hz * n * Math.sqrt(1 + 0.0004 * n * n);
		for (let i = 0; i < x.length; i++) { const t = i / RATE; x[i] += Math.sin(2 * Math.PI * up * t + off) * gain * Math.exp(-t / fall) * Math.min(1, t / 0.003); }
	}
	return x;
}

/** Cuerno: nota sostenida que entra y sale poco a poco, con un poco de temblor. */
function horn(seconds, hz, into, out) {
	const x = track(seconds);
	for (let n = 1; n <= 7; n++) {
		const off = dice() * 6, gain = 1 / Math.pow(n, 1.1 + 0.25 * n / 7);
		for (let i = 0; i < x.length; i++) {
			const t = i / RATE, body = Math.min(1, t / into) * Math.min(1, Math.max(0, (seconds - t) / out));
			x[i] += Math.sin(2 * Math.PI * hz * n * (t + 0.0006 * Math.sin(t * 31)) + off) * gain * Math.pow(body, 1 + n * 0.35);
		}
	}
	return x;
}

function chord(seconds, notes, tau, wet) {
	const x = track(seconds);
	for (const [hz, at, gain] of notes) mix(x, pluck(seconds - at, hz, tau), gain, at);
	return finish(hall(x, wet), 90, -7, 0.8, 0.4);
}

/** Tambor grave. */
function drum(x, at, gain) {
	mix(x, sub(0.9, 52, 0.22), gain, at);
	const skin = track(0.12);
	for (let i = 0; i < skin.length; i++) skin[i] = noise() * Math.exp(-i / RATE / 0.02) * 0.25;
	mix(x, skin, gain, at);
}

function boss() {
	const seconds = 3.2, x = track(seconds);
	mix(x, horn(2.6, 73.4, 0.25, 0.9), 0.35, 0.1);
	mix(x, horn(2.3, 77.8, 0.5, 0.9), 0.22, 0.4);
	mix(x, horn(2.0, 110, 0.5, 0.8), 0.16, 0.7);
	for (const at of [0, 0.75, 1.5]) drum(x, at, 1.3);
	return finish(hall(x, 0.16), 40, -6, 1.1, 0.5);
}

/** El suelo retumba: un golpe muy grave y piedras que ruedan. */
function quake() {
	const seconds = 1.5, x = track(seconds), stones = track(seconds);
	drum(x, 0, 1.6);
	mix(x, sub(1.2, 38, 0.35), 1.2, 0.02);
	let low = 0;
	for (let i = 0; i < stones.length; i++) { const t = i / RATE; low += (noise() - low) * 0.09; stones[i] = low * Math.exp(-t / 0.4) * (0.6 + 0.4 * Math.sin(t * 47)); }
	mix(x, stones, 1.6);
	return finish(hall(x, 0.1), 32, -4, 1.3, 0.3);
}

fs.mkdirSync(OUT, { recursive: true });
const todo = [];
let next = 300;
const make = (name, sound) => { const from = next++; todo.push(() => { plant(from); return save(path.join(OUT, name), [sound()]); }); };
// Re mayor que sube hasta la octava, y se queda.
make('nivel', () => chord(2.6, [[293.7, 0, 0.5], [370, 0.09, 0.5], [440, 0.18, 0.5], [587.3, 0.30, 0.75], [880, 0.42, 0.4], [146.8, 0.30, 0.6]], 0.75, 0.12));
make('mision', () => chord(1.8, [[440, 0, 0.6], [587.3, 0.12, 0.7], [220, 0.12, 0.35]], 0.55, 0.10));
make('jefe', boss);
make('temblor', quake);
all(todo).then(() => console.log('listo:', fs.readdirSync(OUT).filter(f => f.endsWith('.ogg')).length, 'avisos'));
