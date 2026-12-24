// Sonidos de la espada, hechos por síntesis (sin grabaciones ni nada de terceros). Uso, desde la raíz del proyecto:
//   node art/sonidos/espada.js
// Escribe assets/sounds/espada/*.ogg (hace falta ffmpeg). Con la misma semilla salen siempre iguales.
// tajo_a y tajo_b (el silbido de la hoja) y tajo_fuerte; golpe_cuerpo_* (contra alguien con armadura) y golpe_paja_* (contra
// el muñeco), con las mismas tres variantes; choque_* (un golpe bloqueado) y parada (devuelto); esquiva; aviso; sacar y guardar.
const fs = require('fs'), path = require('path');
const { RATE, plant, dice, between, noise, track, filter, mix, spark, sub, hall, finish, save, all } = require('./piezas.js');

const OUT = path.join(__dirname, '../../assets/sounds/espada');

// --- Piezas ---------------------------------------------------------------------------

/** Aire que corta la hoja: ruido por un filtro que sube y baja con su velocidad. `top`: segundo en que va más deprisa. */
function air(seconds, top, wide, from, to, q) {
	const x = track(seconds);
	let low = 0, band = 0;
	for (let i = 0; i < x.length; i++) {
		const t = i / RATE, side = t < top ? wide : wide * 1.5, v = Math.exp(-Math.pow((t - top) / side, 2));
		const f = 2 * Math.sin(Math.PI * (from + (to - from) * v) / RATE);
		low += f * band;
		band += f * (noise() - low - q * band);
		x[i] = band * v * v;
	}
	return x;
}

/** Algo que resuena al golpearlo: tonos sueltos [Hz, fuerza, segundos]. */
function ring(seconds, tones, bend = 0) {
	const x = track(seconds);
	for (const [hz, gain, tau] of tones) {
		const off = dice() * 6;
		for (let i = 0; i < x.length; i++) { const t = i / RATE; x[i] += Math.sin(2 * Math.PI * hz * (t + bend * (1 - Math.exp(-t / 0.01))) + off) * gain * Math.exp(-t / tau) * Math.min(1, t / 0.0008); }
	}
	return x;
}

/** Golpe sordo: ruido oscuro que se apaga. */
function thud(seconds, hz, tau) {
	const x = track(seconds);
	for (let i = 0; i < x.length; i++) { const t = i / RATE; x[i] = noise() * Math.exp(-t / tau) * Math.min(1, t / 0.001); }
	return filter(filter(x, 'low', hz), 'low', hz * 1.6);
}

/** Muchos chasquidos pequeños: paja que cruje, anillas que tintinean. */
function rattle(seconds, many, tau, low, high) {
	const x = track(seconds);
	for (let i = 0; i < many; i++) { const at = -Math.log(1 - dice() * 0.98) * tau; if (at < seconds) spark(x, at, between(0.2, 1) * Math.exp(-at / tau), between(0.0004, 0.0022)); }
	return filter(filter(x, 'high', low), 'low', high);
}

// --- Los sonidos ----------------------------------------------------------------------

function slash(heavy, tone) {
	const seconds = heavy ? 0.46 : 0.32, top = heavy ? 0.10 : 0.075, wide = heavy ? 0.058 : 0.040, x = track(seconds);
	mix(x, air(seconds, top, wide, 260 * tone, (heavy ? 1500 : 2100) * tone, 0.55), 1);
	mix(x, air(seconds, top + 0.008, wide * 0.7, 900 * tone, (heavy ? 3600 : 4800) * tone, 0.22), 0.34);
	if (heavy) mix(x, air(seconds, top + 0.012, wide * 1.3, 90, 420, 0.5), 1.1);
	return finish(x, heavy ? 80 : 180, heavy ? -7 : -10, 0.9, 0.08);
}

function body(heavy, tone) {
	const seconds = heavy ? 0.62 : 0.36, k = heavy ? 1.5 : 1, x = track(seconds);
	mix(x, sub(seconds, (heavy ? 62 : 92) * tone, 0.055 * k * k), heavy ? 1.1 : 0.75);
	mix(x, thud(seconds, 1500 * tone, 0.024 * k), 3.2);
	mix(x, thud(seconds, 420, 0.05 * k), 3.0);
	// La hoja contra las placas: metal corto y apagado, que no es una campana.
	const steel = [[742, 0.9, 0.050], [1187, 1, 0.062], [1893, 0.8, 0.052], [2741, 0.6, 0.040], [3967, 0.45, 0.030], [5310, 0.25, 0.022]];
	mix(x, ring(seconds, steel.map(([hz, g, tau]) => [hz * tone * between(0.985, 1.015), g, tau * k])), heavy ? 0.17 : 0.13);
	mix(x, rattle(seconds, heavy ? 34 : 16, 0.05 * k, 2200, 9000), heavy ? 0.9 : 0.6);
	return finish(hall(x, heavy ? 0.07 : 0.04), heavy ? 38 : 60, heavy ? -3 : -6, heavy ? 1.5 : 1.2, 0.12);
}

function straw(heavy, tone) {
	const seconds = heavy ? 0.55 : 0.34, k = heavy ? 1.4 : 1, x = track(seconds);
	mix(x, sub(seconds, (heavy ? 78 : 112) * tone, 0.045 * k), heavy ? 0.9 : 0.6);
	mix(x, ring(seconds, [[196, 1, 0.050], [431, 0.7, 0.034], [823, 0.45, 0.020], [1370, 0.25, 0.012]].map(([hz, g, tau]) => [hz * tone, g, tau * k]), 0.0006), 0.55);
	mix(x, thud(seconds, 900 * tone, 0.030 * k), 3.0);
	mix(x, rattle(seconds, heavy ? 130 : 75, 0.055 * k, 1500, 7500), 1.0);
	return finish(hall(x, 0.03), 55, heavy ? -4 : -7, 1.1, 0.12);
}

/** La hoja roza la vaina; al salir del todo, canta. Al guardarla, roza al revés y topa. */
function sheath(out) {
	const seconds = out ? 0.75 : 0.42, long = out ? 0.17 : 0.20, x = track(seconds), rub = track(seconds);
	let low = 0, band = 0;
	for (let i = 0; i < rub.length; i++) {
		const t = i / RATE, p = Math.min(t / long, 1), way = out ? p : 1 - p;
		const f = 2 * Math.sin(Math.PI * (1700 + 2900 * way) / RATE);
		low += f * band;
		band += f * (noise() - low - 0.35 * band);
		rub[i] = band * (0.4 + 0.6 * p) * Math.min(1, t / 0.012) * (t < long ? 1 : Math.exp(-(t - long) / 0.018));
	}
	mix(x, rub, 0.55);
	if (out) mix(x, ring(seconds - long, [[2093, 0.5, 0.20], [3322, 0.7, 0.17], [4710, 0.5, 0.12], [6480, 0.3, 0.08]]), 0.16, long * 0.9);
	else { mix(x, thud(0.12, 1100, 0.016), 3.4, long); mix(x, ring(0.15, [[610, 1, 0.022], [1480, 0.6, 0.018]]), 0.3, long); }
	return finish(hall(x, out ? 0.05 : 0.02), 260, out ? -12 : -14, 0.8, out ? 0.25 : 0.1);
}

/** Dos hojas que chocan. Devuelto (`parry`), más limpio y agudo, y se queda cantando. */
function clash(parry, tone) {
	const seconds = parry ? 0.95 : 0.5, k = parry ? 2.6 : 1, x = track(seconds);
	const steel = [[1108, 0.7, 0.085], [1764, 1, 0.105], [2637, 0.9, 0.090], [3729, 0.8, 0.070], [5274, 0.55, 0.050], [7040, 0.3, 0.034]];
	mix(x, ring(seconds, steel.map(([hz, g, tau]) => [hz * tone * between(0.99, 1.01), g, tau * k])), 0.30);
	mix(x, ring(seconds, steel.map(([hz, g, tau]) => [hz * tone * 1.043, g * 0.6, tau * k * 0.8])), 0.22);
	mix(x, thud(seconds, 3200, 0.007), 1.6);
	mix(x, sub(seconds, 118 * tone, 0.04), parry ? 0.35 : 0.55);
	mix(x, rattle(seconds, parry ? 40 : 26, 0.03, 3000, 11000), 0.6);
	return finish(hall(x, parry ? 0.09 : 0.05), 110, parry ? -5 : -7, 0.9, 0.2);
}

/** Un paso rápido: ropa y aire, sin filo. */
function step() {
	const seconds = 0.34, x = track(seconds);
	mix(x, air(seconds, 0.07, 0.055, 160, 900, 0.7), 1);
	mix(x, thud(seconds, 260, 0.03), 1.4, 0.0);
	mix(x, rattle(seconds, 22, 0.07, 900, 4200), 0.25);
	return finish(x, 70, -13, 0.7, 0.1);
}

/** El filo canta un momento, fino y corto: avisa de que viene un ataque. */
function warn() {
	const seconds = 0.5, x = track(seconds);
	mix(x, ring(seconds, [[2960, 1, 0.09], [4440, 0.8, 0.075], [5920, 0.5, 0.05]]), 0.5);
	mix(x, ring(seconds, [[2985, 0.8, 0.09], [4478, 0.6, 0.07]]), 0.4, 0.03);
	return finish(hall(x, 0.06), 900, -11, 0.7, 0.2);
}

// --- Escribir -------------------------------------------------------------------------

fs.mkdirSync(OUT, { recursive: true });
const todo = [];
let next = 100;
const make = (name, sound) => { const from = next++; todo.push(() => { plant(from); return save(path.join(OUT, name), [sound()]); }); };
for (const [name, sound] of [['tajo', slash], ['golpe_cuerpo', body], ['golpe_paja', straw]]) {
	make(name + '_a', () => sound(false, 1));
	make(name + '_b', () => sound(false, 0.9));
	make(name + '_fuerte', () => sound(true, 1));
}
make('sacar', () => sheath(true));
make('guardar', () => sheath(false));
make('choque_a', () => clash(false, 1));
make('choque_b', () => clash(false, 0.92));
make('parada', () => clash(true, 1.12));
make('esquiva', step);
make('aviso', warn);
all(todo).then(() => console.log('listo:', fs.readdirSync(OUT).filter(f => f.endsWith('.ogg')).length, 'sonidos'));
