// Sonidos de los poderes de las tres clases (GameData.SPELLS), hechos por síntesis (sin grabaciones ni nada de terceros). Uso, desde la raíz:
//   node art/sonidos/hechizos.js            todos
//   node art/sonidos/hechizos.js brasa      solo ese
// Escribe assets/sounds/hechizos/*.ogg (con ffmpeg o, si no está, con Blender). Con la misma semilla salen siempre iguales.
const fs = require('fs'), path = require('path');
const { RATE, plant, dice, between, noise, track, filter, mix, spark, thunder, sub, hall, finish, save, all } = require('./piezas.js');

const OUT = path.join(__dirname, '../../assets/sounds/hechizos');
const TAU = Math.PI * 2;

// --- Piezas ---------------------------------------------------------------------------

/** Soplo de ruido cuyo color va de `from` a `to` (Hz), con el volumen que diga `shape(t de 0 a 1)`. */
function breath(seconds, from, to, q, shape) {
	const x = track(seconds);
	let low = 0, band = 0;
	for (let i = 0; i < x.length; i++) {
		const k = i / x.length, hz = from * Math.pow(to / from, k), f = 2 * Math.sin(Math.PI * Math.min(hz, 9000) / RATE);
		low += f * band;
		band += f * (noise() - low - band / q);
		x[i] = band * shape(k);
	}
	return x;
}

/** Campana o cristal: un tono con sus armónicos desafinados, que se apagan antes cuanto más agudos. */
function bell(seconds, hz, tau, tones = [[1, 1], [2.0, 0.4], [2.76, 0.45], [5.4, 0.2]], soft = 0.003) {
	const x = track(seconds);
	for (let i = 0; i < x.length; i++) {
		const t = i / RATE;
		let v = 0;
		for (const [k, g] of tones) v += Math.sin(TAU * hz * k * t) * g * Math.exp(-t / tau * Math.sqrt(k));
		x[i] = v * Math.min(1, t / soft);
	}
	return x;
}

/** Tono que se desliza de una nota a otra, con el volumen que diga `shape`. */
function glide(seconds, from, to, shape, rough = 0) {
	const x = track(seconds);
	let phase = 0;
	for (let i = 0; i < x.length; i++) {
		const k = i / x.length;
		phase += from * Math.pow(to / from, k) * (1 + noise() * rough) / RATE;
		x[i] = (Math.sin(TAU * phase) + 0.35 * Math.sin(TAU * phase * 2.01) + 0.15 * Math.sin(TAU * phase * 3.02)) * shape(k);
	}
	return x;
}

const swell = k => Math.sin(Math.PI * k);
const early = k => Math.min(1, k / 0.06) * Math.pow(1 - k, 2);
const late = k => Math.pow(k, 2.5) * Math.min(1, (1 - k) / 0.04);

/** Chasquidos sueltos: leña, hielo o raíces. */
function snaps(seconds, count, sharp, spread = 1) {
	const x = track(seconds);
	for (let i = 0; i < count; i++) spark(x, seconds * spread * Math.pow(dice(), 1.5) * 0.9, between(0.25, 1), between(sharp * 0.4, sharp * 1.6));
	return x;
}

/** Acorde de campanillas, una detrás de otra. */
function chimes(seconds, notes, gap, tau) {
	const x = track(seconds);
	notes.forEach((hz, i) => mix(x, bell(seconds - i * gap, hz, tau), between(0.6, 1), i * gap));
	return x;
}

// --- Los hechizos -----------------------------------------------------------------------

// Cada uno sale de una semilla que depende de su sitio en la lista: los nuevos, al final.
const SOUNDS = {
	// --- Hechicero
	/** El orbe sale: una llamarada que se aleja. */
	brasa() {
		const x = track(0.9);
		mix(x, breath(0.8, 900, 260, 1.2, early), 1.6);
		mix(x, breath(0.5, 300, 1500, 2.0, early), 0.7);
		mix(x, filter(snaps(0.9, 26, 0.002), 'high', 1500), 0.5);
		mix(x, sub(0.5, 95, 0.12), 0.35);
		return finish(hall(x, 0.10), 60, -8, 1.2, 0.3);
	},
	brasa_estalla() {
		const x = track(1.7);
		spark(x, 0, 1.2, 0.010);
		mix(x, thunder(1.7, 4), 1.5);
		mix(x, sub(1.2, 62, 0.28), 1.0);
		mix(x, breath(1.2, 2400, 180, 0.9, early), 1.4);
		mix(x, filter(snaps(1.6, 60, 0.002), 'high', 1200), 0.55);
		return finish(hall(x, 0.20), 34, -4.5, 1.6, 0.5);
	},
	/** El hielo brota y cruje. */
	escarcha() {
		const x = track(1.9);
		mix(x, breath(0.7, 5200, 1400, 1.4, early), 1.0);
		mix(x, filter(snaps(1.0, 70, 0.0016, 0.7), 'high', 2200), 1.1);
		mix(x, chimes(1.8, [1568, 1976, 2349, 2794, 3520], 0.045, 0.30), 0.30);
		mix(x, sub(0.8, 80, 0.16), 0.6);
		mix(x, breath(1.6, 1800, 700, 3.0, k => 0.4 * swell(k)), 0.7);
		return finish(hall(x, 0.26), 60, -6.5, 1.1, 0.6);
	},
	/** Un coro que se cierra alrededor. */
	egida() {
		const x = track(1.6);
		for (const [hz, g] of [[220, 0.7], [330, 0.8], [440, 0.6], [554, 0.5]]) mix(x, glide(1.5, hz * 0.94, hz, swell), g * 0.5);
		mix(x, chimes(1.5, [880, 1109, 1319, 1760], 0.07, 0.42), 0.28);
		mix(x, breath(1.0, 600, 3000, 2.5, swell), 0.4);
		return finish(hall(x, 0.28), 90, -9, 0.7, 0.5);
	},
	egida_rota() {
		const x = track(1.4);
		spark(x, 0, 1.0, 0.004);
		mix(x, filter(snaps(0.9, 46, 0.0014, 0.6), 'high', 2600), 1.2);
		for (let i = 0; i < 9; i++) mix(x, bell(1.0, between(1500, 4600), between(0.05, 0.22)), between(0.10, 0.28), between(0, 0.22));
		mix(x, sub(0.8, 74, 0.18), 0.9);
		mix(x, breath(0.7, 3000, 300, 1.0, early), 0.9);
		return finish(hall(x, 0.22), 45, -5.5, 1.4, 0.4);
	},
	/** Cinco chasquidos eléctricos, cada uno algo más agudo y flojo: los saltos. */
	cadena() {
		const x = track(1.2);
		for (let n = 0; n < 5; n++) {
			const at = n * 0.09, gain = Math.pow(0.82, n);
			spark(x, at, 1.3 * gain, 0.005);
			spark(x, at + 0.004, 0.8 * gain, 0.016);
			mix(x, filter(glide(0.16, 2400 + n * 320, 320, early, 0.5), 'low', 6500), 0.55 * gain, at);
			for (let t = at; t < at + 0.16; t += between(0.88, 1.12) / 130) spark(x, t, 0.5 * gain * Math.exp(-(t - at) / 0.06), 0.0011);
		}
		mix(x, thunder(1.1, 5), 0.45);
		return finish(hall(x, 0.16), 120, -6, 1.6, 0.3);
	},
	/** Tierra que se abre y madera que se retuerce. */
	raices() {
		const x = track(1.8);
		mix(x, thunder(1.4, 7), 0.9);
		mix(x, filter(snaps(1.3, 40, 0.006, 0.9), 'band', 700, 0.6), 1.6);
		for (let i = 0; i < 6; i++) mix(x, filter(glide(between(0.25, 0.5), between(90, 160), between(170, 300), swell, 3.0), 'band', between(350, 800), 1.4), 0.55, i * 0.13);
		mix(x, chimes(1.5, [392, 494, 587], 0.12, 0.35), 0.10, 0.2);
		return finish(hall(x, 0.14), 45, -6, 1.3, 0.5);
	},
	/** El aire se encoge y se estira de golpe. */
	paso() {
		const x = track(0.9);
		mix(x, breath(0.22, 500, 6500, 2.2, late), 1.3);
		spark(x, 0.20, 0.7, 0.008);
		mix(x, breath(0.55, 6000, 500, 1.6, early), 1.0, 0.20);
		mix(x, chimes(0.65, [1319, 1760, 2637], 0.03, 0.18), 0.30, 0.20);
		return finish(hall(x, 0.20), 150, -8.5, 1.0, 0.3);
	},
	/** Tres segundos de succión que sube. */
	vortice() {
		const x = track(3.2);
		mix(x, sub(0.9, 55, 0.35), 0.8);
		const hum = track(3.2);
		for (let i = 0; i < hum.length; i++) {
			const t = i / RATE, k = t / 3.2, hz = 46 * (1 + 0.5 * k), beat = 0.6 + 0.4 * Math.sin(TAU * (3 + 7 * k) * t);
			hum[i] = (((t * hz) % 1) * 2 - 1 + (((t * hz * 1.503) % 1) * 2 - 1) * 0.7) * beat * Math.min(1, t / 0.3);
		}
		mix(x, filter(hum, 'low', 420), 0.9);
		mix(x, breath(3.2, 240, 1500, 2.2, k => (0.3 + 0.7 * k) * Math.min(1, k / 0.08) * (0.7 + 0.3 * Math.sin(k * 70))), 1.1);
		return finish(hall(x, 0.18), 34, -8, 1.2, 0.12);
	},
	vortice_cierra() {
		const x = track(2.0);
		mix(x, breath(0.16, 300, 3000, 1.6, late), 1.0);
		spark(x, 0.15, 1.2, 0.012);
		mix(x, sub(1.7, 44, 0.45), 1.3, 0.15);
		mix(x, thunder(1.8, 4), 1.4, 0.15);
		mix(x, breath(1.2, 1600, 90, 1.2, early), 1.1, 0.15);
		return finish(hall(x, 0.30), 28, -3.5, 1.7, 0.6);
	},
	/** El cielo se abre: campanas altas que bajan. */
	estrellas() {
		const x = track(2.2);
		mix(x, chimes(2.1, [2637, 2349, 1976, 1760, 1568, 1319, 1175], 0.10, 0.50), 0.32);
		for (const hz of [262, 392, 523]) mix(x, glide(2.0, hz * 1.03, hz, swell), 0.22);
		mix(x, breath(2.0, 5000, 900, 3.0, swell), 0.5);
		return finish(hall(x, 0.34), 120, -9, 0.7, 0.7);
	},
	estrella_a: () => star(1),
	estrella_b: () => star(1.16),
	// --- Guerrero
	/** Hierro contra el suelo, y la tierra que contesta. */
	sismo() {
		const x = track(1.6);
		spark(x, 0, 1.2, 0.010);
		mix(x, sub(1.3, 52, 0.26), 1.3);
		mix(x, thunder(1.4, 5), 1.2);
		mix(x, bell(0.7, 410, 0.07, [[1, 1], [2.7, 0.7], [4.9, 0.5]]), 0.30);
		mix(x, filter(snaps(1.2, 60, 0.004, 0.8), 'band', 900, 0.6), 1.3, 0.05);
		return finish(hall(x, 0.16), 32, -5, 1.6, 0.5);
	},
	/** Un cuerno de guerra corto, con el aire detrás. */
	grito() {
		const x = track(1.5);
		for (const [hz, g] of [[98, 0.9], [147, 0.8], [196, 0.6], [294, 0.35]]) mix(x, glide(1.3, hz * 0.88, hz, k => Math.min(1, k / 0.12) * Math.pow(1 - k, 0.8), 0.12), g * 0.55);
		mix(x, breath(1.1, 400, 1600, 1.4, early), 0.9);
		mix(x, sub(0.6, 62, 0.16), 0.7);
		return finish(hall(x, 0.26), 60, -6.5, 1.9, 0.5);
	},
	/** Madera que crece y se cierra. */
	roble() {
		const x = track(1.4);
		for (let i = 0; i < 7; i++) mix(x, filter(glide(between(0.22, 0.4), between(110, 180), between(220, 360), swell, 2.6), 'band', between(420, 900), 1.6), 0.6, i * 0.10);
		mix(x, filter(snaps(1.0, 30, 0.005, 0.9), 'band', 1100, 0.7), 1.0);
		mix(x, chimes(1.2, [294, 370, 440], 0.10, 0.40), 0.24, 0.25);
		mix(x, sub(0.6, 80, 0.15), 0.6, 0.55);
		return finish(hall(x, 0.16), 60, -7.5, 1.2, 0.4);
	},
	roble_rota() {
		const x = track(1.2);
		spark(x, 0, 1.0, 0.008);
		mix(x, filter(snaps(1.0, 70, 0.005, 0.6), 'band', 1300, 0.6), 1.8);
		mix(x, thunder(1.0, 3), 0.9);
		mix(x, sub(0.7, 70, 0.16), 0.9);
		return finish(hall(x, 0.14), 45, -5.5, 1.5, 0.35);
	},
	/** El tirón de la carrera y la capa al viento. */
	embestida() {
		const x = track(0.9);
		mix(x, breath(0.75, 250, 2600, 1.4, k => Math.sin(Math.PI * Math.pow(k, 0.6))), 1.7);
		mix(x, sub(0.5, 70, 0.12), 0.9);
		mix(x, bell(0.6, 1900, 0.10, [[1, 1], [2.7, 0.5]]), 0.12, 0.05);
		return finish(hall(x, 0.10), 60, -7, 1.4, 0.3);
	},
	/** Dos segundos de hoja dando vueltas. */
	torbellino() {
		const x = track(2.3);
		for (let i = 0; i < 5; i++) mix(x, breath(0.5, 500, 1900, 1.8, swell), 1.1, i * 0.42);
		mix(x, breath(2.3, 220, 500, 1.4, k => swell(k) * 0.8), 0.9);
		return finish(hall(x, 0.10), 60, -9, 1.2, 0.4);
	},
	/** Un tajo que canta y se va. */
	onda() {
		const x = track(1.1);
		mix(x, breath(0.18, 900, 5200, 1.8, late), 1.2);
		mix(x, breath(0.9, 5200, 700, 2.4, early), 1.2, 0.14);
		mix(x, bell(0.9, 1480, 0.26, [[1, 1], [2.76, 0.5], [5.4, 0.25]]), 0.30, 0.13);
		return finish(hall(x, 0.18), 120, -7.5, 1.1, 0.4);
	},
	/** Dos golpes en el escudo y el cuerno. */
	reto() {
		const x = track(1.7);
		for (const at of [0, 0.22]) {
			spark(x, at, 0.9, 0.007);
			mix(x, bell(0.8, 330, 0.12, [[1, 1], [2.3, 0.8], [3.9, 0.5], [6.1, 0.3]]), 0.45, at);
			mix(x, sub(0.5, 75, 0.12), 0.8, at);
		}
		for (const [hz, g] of [[82, 0.9], [123, 0.8], [165, 0.6]]) mix(x, glide(1.2, hz, hz * 1.12, k => Math.min(1, k / 0.1) * Math.pow(1 - k, 0.7), 0.15), g * 0.55, 0.42);
		return finish(hall(x, 0.26), 50, -6, 1.8, 0.5);
	},
	/** La montaña se despierta: un trueno largo por debajo de todo. */
	montana() {
		const x = track(2.8);
		spark(x, 0, 1.2, 0.012);
		mix(x, sub(2.4, 40, 0.55), 1.4);
		mix(x, thunder(2.6, 3), 1.6);
		mix(x, filter(snaps(2.4, 120, 0.006, 0.9), 'band', 600, 0.6), 1.5, 0.1);
		mix(x, breath(2.4, 90, 420, 1.2, swell), 1.2);
		return finish(hall(x, 0.24), 26, -4, 1.8, 0.8);
	},
	// --- Arquero (la cuerda suena aparte: BowSound)
	/** Un silbido que corta el aire. */
	perforante() {
		const x = track(0.9);
		mix(x, breath(0.8, 6500, 1300, 5.0, early), 1.5);
		mix(x, glide(0.6, 2100, 900, early, 0.05), 0.14);
		mix(x, sub(0.3, 110, 0.07), 0.6);
		return finish(hall(x, 0.14), 90, -8, 1.2, 0.3);
	},
	helada() {
		const x = track(1.0);
		mix(x, breath(0.8, 5200, 2200, 4.0, early), 1.1);
		mix(x, chimes(0.9, [2349, 2794, 3520], 0.05, 0.20), 0.34);
		mix(x, filter(snaps(0.8, 20, 0.0012), 'high', 3000), 0.5);
		return finish(hall(x, 0.24), 150, -9.5, 1.0, 0.4);
	},
	/** Hojas y un salto. */
	corzo() {
		const x = track(1.0);
		mix(x, breath(0.45, 400, 2600, 1.5, swell), 1.2);
		mix(x, filter(snaps(0.8, 50, 0.002, 0.8), 'high', 2200), 0.9, 0.08);
		mix(x, sub(0.35, 95, 0.08), 0.7);
		return finish(hall(x, 0.10), 80, -9, 1.0, 0.3);
	},
	/** Cinco flechas casi a la vez. */
	abanico() {
		const x = track(0.9);
		for (let i = 0; i < 5; i++) mix(x, breath(between(0.4, 0.6), between(4200, 6400), between(1100, 1700), 4.0, early), 0.8, i * 0.022);
		mix(x, sub(0.3, 120, 0.06), 0.5);
		return finish(hall(x, 0.12), 100, -8, 1.3, 0.3);
	},
	/** El grito de un halcón, lejos, y todo en silencio. */
	halcon() {
		const x = track(1.7);
		mix(x, filter(glide(0.75, 3100, 1900, k => Math.min(1, k / 0.05) * Math.pow(1 - k, 0.9), 0.55), 'band', 2500, 1.6), 0.9);
		mix(x, chimes(1.5, [659, 988, 1319], 0.09, 0.45), 0.24, 0.2);
		mix(x, breath(1.4, 900, 2600, 3.0, swell), 0.3);
		return finish(hall(x, 0.36), 150, -10, 0.9, 0.6);
	},
	/** Una flecha que lleva llama. */
	ascua() {
		const x = track(0.9);
		mix(x, breath(0.8, 1700, 420, 1.3, early), 1.5);
		mix(x, breath(0.6, 5200, 1500, 4.0, early), 0.7);
		mix(x, filter(snaps(0.9, 30, 0.002), 'high', 1600), 0.6);
		return finish(hall(x, 0.10), 70, -8, 1.2, 0.3);
	},
	zarzal() {
		const x = track(1.1);
		mix(x, breath(0.8, 4600, 1200, 4.0, early), 1.0);
		mix(x, filter(snaps(1.0, 26, 0.004, 0.9), 'band', 900, 0.7), 0.8, 0.1);
		mix(x, chimes(0.9, [523, 659, 784], 0.07, 0.25), 0.20, 0.1);
		return finish(hall(x, 0.16), 90, -9, 1.0, 0.4);
	},
	/** Muchas que suben, y luego el aire lleno. */
	lluvia() {
		const x = track(3.2);
		for (let i = 0; i < 4; i++) mix(x, breath(0.7, 1300, 5200, 4.0, early), 0.8, i * 0.03);
		for (let i = 0; i < 26; i++) mix(x, breath(between(0.22, 0.36), 6200, between(1400, 2400), 4.5, late), between(0.25, 0.55), 0.6 + i * 0.085);
		return finish(hall(x, 0.20), 110, -9.5, 1.1, 0.5);
	},
	/** Una flecha que gotea: el silbido, un siseo húmedo y burbujas. Al final, para no cambiar la semilla de los demás. */
	veneno() {
		const x = track(1.0);
		mix(x, breath(0.5, 4800, 1300, 4.0, early), 0.9);
		mix(x, breath(0.8, 2600, 900, 2.2, swell), 0.6, 0.08);
		for (let i = 0; i < 6; i++) mix(x, filter(glide(0.09, between(300, 460), between(620, 900), k => Math.sin(Math.PI * k), 0.1), 'low', 1600), 0.5, 0.16 + i * 0.085);
		return finish(hall(x, 0.14), 90, -9, 1.0, 0.4);
	},
};

/** Una estrella da en el suelo. */
function star(high) {
	const x = track(1.0);
	spark(x, 0, 1.1, 0.007);
	mix(x, sub(0.8, 78 * high, 0.15), 1.0);
	mix(x, thunder(0.9, 2), 0.9);
	mix(x, breath(0.6, 3200 * high, 300, 1.1, early), 0.9);
	mix(x, bell(0.9, 1760 * high, 0.16), 0.30);
	return finish(hall(x, 0.20), 45, -6.5, 1.3, 0.35);
}

// --- Escribir -------------------------------------------------------------------------

fs.mkdirSync(OUT, { recursive: true });
const names = Object.keys(SOUNDS), wanted = process.argv.slice(2);
all(names.filter(n => !wanted.length || wanted.includes(n)).map(name => () => { plant(5000 + names.indexOf(name) * 17); return save(path.join(OUT, name), [SOUNDS[name]()], 5); }))
	.then(() => console.log('listo:', fs.readdirSync(OUT).filter(f => f.endsWith('.ogg')).length, 'sonidos'));
