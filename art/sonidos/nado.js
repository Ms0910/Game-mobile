// Lo que suena al nadar, hecho por síntesis (sin grabaciones ni nada de terceros). Uso, desde la raíz del proyecto:
//   node art/sonidos/nado.js
// Escribe assets/sounds/agua/<cual>_1….ogg (hace falta ffmpeg). Con la misma semilla salen siempre iguales. Las pisadas en el agua, en pasos.js.
const fs = require('fs'), path = require('path');
const { RATE, plant, dice, between, noise, track, filter, mix, sub, finish, save, all } = require('./piezas.js');

const OUT = path.join(__dirname, '../../assets/sounds/agua');

/** Agua que se agita entre dos frecuencias: sube en `rise`, se apaga en `tau` (s) y borbotea. */
function wash(seconds, at, low, high, rise, tau, rough) {
	const x = track(seconds);
	let want = 1, grain = 1;
	for (let i = Math.round(at * RATE); i < x.length; i++) {
		const t = i / RATE - at;
		if (i % 260 === 0) want = 1 - rough + rough * 2 * dice();
		grain += (want - grain) * 0.01;
		x[i] = noise() * grain * Math.min(1, t / rise) * Math.exp(-Math.max(0, t - rise) / tau);
	}
	return filter(filter(x, 'high', low), 'low', high);
}

/** Burbuja: un tono corto que sube. */
function bubble(x, at, hz, gain, tau = between(0.012, 0.035)) {
	const first = Math.round(at * RATE);
	let phase = 0;
	for (let i = 0; i < tau * 6 * RATE && first + i < x.length; i++) { const t = i / RATE; phase += hz * (1 + t * 7) / RATE; x[first + i] += Math.sin(2 * Math.PI * phase) * gain * Math.exp(-t / tau) * Math.min(1, t / 0.002); }
}

/** Muchas, entre dos momentos. */
function bubbles(x, many, from, to, low, high, gain) {
	for (let i = 0; i < many; i++) bubble(x, between(from, to), between(low, high), between(gain * 0.3, gain));
}

const SOUNDS = {
	// La mano entra y tira: un golpe corto y el agua que corre detrás.
	brazada: [4, () => {
		const x = wash(0.95, 0, 450, 4200, 0.012, 0.07, 0.7);
		mix(x, wash(0.95, 0.08, 220, 1700, 0.16, 0.16, 0.6), 0.85);
		bubbles(x, 9, 0.05, 0.5, 300, 1100, 0.10);
		return finish(x, 80, -11, 0.7, 0.25);
	}],
	// Todo el cuerpo al agua: el golpe, la cortina que cae y las burbujas.
	zambullida: [2, () => {
		const x = wash(1.8, 0, 260, 5200, 0.015, 0.16, 0.6);
		mix(x, sub(1.8, between(62, 74), 0.12), 0.55);
		mix(x, wash(1.8, 0.16, 700, 6500, 0.14, 0.26, 0.9), 0.6);
		mix(x, wash(1.8, 0.05, 120, 700, 0.10, 0.30, 0.6), 0.7);
		bubbles(x, 26, 0.12, 1.1, 180, 900, 0.16);
		return finish(x, 45, -7, 0.9, 0.5);
	}],
	// Quieto a flote: el agua que chapalea.
	flote: [3, () => {
		const x = wash(0.9, 0.02, 260, 1900, 0.14, 0.13, 0.8);
		bubbles(x, 6, 0.08, 0.6, 260, 800, 0.16);
		return finish(x, 90, -12, 0.5, 0.25);
	}],
	// Se pone de pie: el agua que escurre y gotea.
	salida: [2, () => {
		const x = wash(1.6, 0, 500, 5200, 0.10, 0.22, 0.9);
		for (let i = 0; i < 26; i++) { const at = 0.2 + 1.1 * Math.pow(dice(), 1.3); bubble(x, at, between(900, 2600), between(0.04, 0.16) * (1.5 - at), between(0.005, 0.014)); }
		return finish(x, 120, -11, 0.6, 0.4);
	}],
};

fs.mkdirSync(OUT, { recursive: true });
const todo = [];
let next = 900;
for (const [name, [many, sound]] of Object.entries(SOUNDS)) for (let n = 1; n <= many; n++) { const from = next++; todo.push(() => { plant(from); return save(path.join(OUT, `${name}_${n}`), [sound()], 4); }); }
all(todo).then(() => console.log('listo:', fs.readdirSync(OUT).filter(f => f.endsWith('.ogg')).length, 'sonidos'));
