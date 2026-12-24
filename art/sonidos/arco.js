// Sonidos del arco, hechos por síntesis (sin grabaciones ni nada de terceros). Uso, desde la raíz del proyecto:
//   node art/sonidos/arco.js
// Escribe assets/sounds/arco/*.ogg (hace falta ffmpeg). Con la misma semilla salen siempre iguales.
// tensar (la madera cruje al doblarse), soltar_* (la cuerda y la flecha que sale) y dónde se clava: cuerpo_*, paja_* y suelo_*.
const fs = require('fs'), path = require('path');
const { RATE, plant, dice, between, noise, track, filter, mix, spark, sub, hall, finish, save, all } = require('./piezas.js');

const OUT = path.join(__dirname, '../../assets/sounds/arco');

/** Tonos sueltos que se apagan: [Hz, fuerza, segundos]. */
function ring(seconds, tones) {
	const x = track(seconds);
	for (const [hz, gain, tau] of tones) { const off = dice() * 6; for (let i = 0; i < x.length; i++) { const t = i / RATE; x[i] += Math.sin(2 * Math.PI * hz * t + off) * gain * Math.exp(-t / tau) * Math.min(1, t / 0.0008); } }
	return x;
}

function burst(seconds, low, high, tau, top = 0) {
	const x = track(seconds);
	for (let i = 0; i < x.length; i++) { const t = i / RATE; x[i] = noise() * (t < top ? Math.pow(t / top, 2) : Math.exp(-(t - top) / tau)); }
	return filter(filter(x, 'high', low), 'low', high);
}

/** Crujido: tironcitos cada vez más juntos, que hacen sonar la madera. */
function draw() {
	const seconds = 0.62, ticks = track(seconds), x = track(seconds);
	let at = 0.03;
	while (at < seconds - 0.1) { const k = at / seconds; spark(ticks, at, between(0.4, 1) * (0.35 + 0.65 * Math.sin(Math.PI * Math.min(1, k * 1.15))), 0.0006); at += between(0.011, 0.024) * (1.25 - k * 0.7); }
	for (const [hz, gain, q] of [[310, 1.6, 9], [640, 1.3, 11], [1130, 0.8, 12], [1980, 0.4, 10]]) mix(x, filter(ticks, 'band', hz, q), gain);
	mix(x, burst(seconds, 1800, 5000, 0.2, 0.3), 0.015);
	return finish(x, 140, -17, 0.8, 0.12);
}

function loose(tone) {
	const seconds = 0.5, x = track(seconds), string = track(seconds);
	// La cuerda: golpea y vibra un momento, apagada por el arco.
	for (let n = 1; n <= 12; n++) { const off = dice() * 6, hz = 118 * tone * n * (1 + 0.0009 * n * n), tau = 0.075 / (0.7 + n * 0.22); for (let i = 0; i < x.length; i++) { const t = i / RATE; string[i] += Math.sin(2 * Math.PI * hz * (t + 0.0016 * (1 - Math.exp(-t / 0.02))) + off) / Math.pow(n, 0.85) * Math.exp(-t / tau); } }
	mix(x, string, 0.55);
	mix(x, ring(seconds, [[415 * tone, 0.5, 0.02], [930 * tone, 0.35, 0.014]]), 0.8);
	mix(x, burst(seconds, 900, 7000, 0.006), 0.9);
	// La flecha que se va.
	mix(x, burst(seconds, 1400, 6500, 0.075, 0.03), 0.28, 0.015);
	return finish(x, 80, -8, 0.9, 0.12);
}

function flesh(tone) {
	const seconds = 0.34, x = track(seconds);
	mix(x, sub(seconds, 105 * tone, 0.035), 0.8);
	mix(x, burst(seconds, 200, 1700 * tone, 0.018), 2.0);
	mix(x, ring(seconds, [[880, 0.6, 0.02], [1420, 0.6, 0.026], [2210, 0.4, 0.018]].map(([hz, g, tau]) => [hz * tone, g, tau])), 0.16);
	return finish(x, 70, -8, 1.0, 0.1);
}

function straw(tone) {
	const seconds = 0.34, x = track(seconds), stalks = track(seconds);
	for (let i = 0; i < 60; i++) { const at = -Math.log(1 - dice() * 0.95) * 0.03; if (at < seconds) spark(stalks, at, between(0.2, 1), between(0.0005, 0.002)); }
	mix(x, filter(stalks, 'high', 1100), 0.7);
	mix(x, sub(seconds, 95 * tone, 0.03), 0.8);
	mix(x, burst(seconds, 180, 1100, 0.02), 1.4);
	return finish(x, 70, -10, 0.9, 0.1);
}

/** Se clava en la tierra y el astil tiembla. */
function dirt(tone) {
	const seconds = 0.5, x = track(seconds), shaft = ring(seconds, [[196 * tone, 1, 0.09], [392 * tone, 0.5, 0.06], [655 * tone, 0.3, 0.035]]);
	for (let i = 0; i < shaft.length; i++) shaft[i] *= 0.55 + 0.45 * Math.sin(2 * Math.PI * 27 * i / RATE);
	mix(x, shaft, 0.35);
	mix(x, sub(seconds, 88 * tone, 0.03), 0.9);
	mix(x, burst(seconds, 250, 2400, 0.014), 1.3);
	return finish(x, 70, -10, 0.9, 0.12);
}

fs.mkdirSync(OUT, { recursive: true });
const todo = [];
let next = 700;
const make = (name, sound) => { const from = next++; todo.push(() => { plant(from); return save(path.join(OUT, name), [sound()]); }); };
make('tensar', draw);
for (const [letter, tone] of [['a', 1], ['b', 1.07]]) { make('soltar_' + letter, () => hall(loose(tone), 0.03)); make('cuerpo_' + letter, () => flesh(tone)); make('paja_' + letter, () => straw(tone)); make('suelo_' + letter, () => dirt(tone)); }
all(todo).then(() => console.log('listo:', fs.readdirSync(OUT).filter(f => f.endsWith('.ogg')).length, 'sonidos del arco'));
