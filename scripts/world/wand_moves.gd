class_name WandMoves
extends RefCounted
## Movimientos de la varita, a lo duelo de magos (los hace HeroCombat, con las mismas claves que sus MOVES):
## - «duelo»: en guardia, de lado, con la varita por delante y el otro brazo atrás.
## - «hechizo1» a «hechizo4»: toques seguidos. Cada uno prepara por un sitio y suelta un golpe de muñeca hacia el
##   blanco: de fuera adentro, de revés, de abajo arriba y, el último, un giro sobre la cabeza con todo el cuerpo.
## - «cargar»: manteniendo, la varita en alto detrás de la cabeza, apuntando, y la otra mano hacia el blanco.
## - «lanzar»: al soltar lo cargado, un latigazo por encima del hombro con un paso adelante.

## Los toques, en orden, y todo lo que lleva la varita hacia el blanco.
const SPELLS := ["hechizo1", "hechizo2", "hechizo3", "hechizo4"]
const CASTS := ["hechizo1", "hechizo2", "hechizo3", "hechizo4", "lanzar"]

const MOVES := {
	"duelo": {"hold": true, "keys": [
		[0.30, Vector3(-0.19, -0.18, 0.94), Vector3(0.08, 0.36, 0.93), Vector3(-0.15, -0.93, 0.36), Vector3(1, 38, 0), 0.0, Vector3.ZERO]]},
	"hechizo1": {"fire": 0.17, "chain": 0.31, "keys": [
		[0.08, Vector3(-0.56, 0.26, 0.48), Vector3(-0.42, 0.88, -0.20), Vector3(0.0, 0.22, 0.97), Vector3(-4, 10, -4), 0.1, Vector3.ZERO],
		[0.17, Vector3(-0.15, 0.06, 1.25), Vector3(-0.18, -0.08, 0.98), Vector3(0.10, -0.99, -0.08), Vector3(7, 46, 3), 0.9, Vector3.ZERO],
		[0.25, Vector3(0.02, -0.08, 1.20), Vector3(0.42, -0.14, 0.90), Vector3(-0.50, -0.85, 0.0), Vector3(9, 54, 4), 1.0, Vector3.ZERO],
		[0.56, Vector3(-0.19, -0.18, 0.94), Vector3(0.08, 0.36, 0.93), Vector3(-0.15, -0.93, 0.36), Vector3(1, 38, 0), 0.0, Vector3.ZERO]]},
	"hechizo2": {"fire": 0.17, "chain": 0.31, "keys": [
		[0.08, Vector3(0.28, 0.08, 0.66), Vector3(0.80, 0.55, 0.0), Vector3(0.20, -0.30, 0.93), Vector3(1, 62, 4), 0.1, Vector3.ZERO],
		[0.17, Vector3(-0.17, 0.05, 1.22), Vector3(-0.04, 0.12, 0.99), Vector3(0.45, -0.88, 0.10), Vector3(6, 32, -3), 0.8, Vector3.ZERO],
		[0.25, Vector3(-0.44, 0.05, 1.08), Vector3(-0.55, 0.12, 0.82), Vector3(0.45, -0.88, 0.10), Vector3(6, 16, -5), 0.9, Vector3.ZERO],
		[0.56, Vector3(-0.19, -0.18, 0.94), Vector3(0.08, 0.36, 0.93), Vector3(-0.15, -0.93, 0.36), Vector3(1, 38, 0), 0.0, Vector3.ZERO]]},
	"hechizo3": {"fire": 0.17, "chain": 0.31, "keys": [
		[0.08, Vector3(-0.46, -0.60, 0.42), Vector3(-0.12, -0.40, 0.91), Vector3(-0.05, -0.91, -0.40), Vector3(6, 16, -4), 0.2, Vector3.ZERO],
		[0.17, Vector3(-0.16, 0.04, 1.23), Vector3(-0.03, -0.06, 1.0), Vector3(0.0, -1.0, -0.06), Vector3(2, 46, 2), 0.9, Vector3.ZERO],
		[0.26, Vector3(-0.14, 0.30, 1.14), Vector3(0.06, 0.84, 0.54), Vector3(0.0, -0.54, 0.84), Vector3(-5, 48, 2), 0.8, Vector3.ZERO],
		[0.58, Vector3(-0.19, -0.18, 0.94), Vector3(0.08, 0.36, 0.93), Vector3(-0.15, -0.93, 0.36), Vector3(1, 38, 0), 0.0, Vector3.ZERO]]},
	"hechizo4": {"fire": 0.25, "chain": 0.48, "keys": [
		[0.08, Vector3(-0.48, 0.42, 0.46), Vector3(-0.60, 0.78, 0.10), Vector3(0.0, 0.0, 1.0), Vector3(-6, 14, -4), 0.2, Vector3.ZERO],
		[0.16, Vector3(-0.22, 0.66, 0.42), Vector3(0.45, 0.75, -0.48), Vector3(0.1, 0.50, 0.85), Vector3(-9, 20, 4), 0.4, Vector3.ZERO],
		[0.25, Vector3(-0.13, 0.06, 1.28), Vector3(-0.15, -0.10, 0.98), Vector3(-0.20, -0.97, -0.13), Vector3(13, 54, 2), 1.3, Vector3.ZERO],
		[0.35, Vector3(-0.11, -0.12, 1.26), Vector3(0.04, -0.30, 0.95), Vector3(-0.15, -0.93, -0.30), Vector3(16, 58, 2), 1.4, Vector3.ZERO],
		[0.80, Vector3(-0.19, -0.18, 0.94), Vector3(0.08, 0.36, 0.93), Vector3(-0.15, -0.93, 0.36), Vector3(1, 38, 0), 0.0, Vector3.ZERO]]},
	"cargar": {"hold": true, "keys": [
		[0.10, Vector3(-0.42, 0.08, 0.62), Vector3(-0.10, 0.80, 0.58), Vector3(0.0, -0.58, 0.80), Vector3(-1, 24, 0), 0.0, Vector3.ZERO],
		[0.42, Vector3(-0.58, 0.50, 0.08), Vector3(0.20, 0.42, 0.88), Vector3(0.0, -0.90, 0.42), Vector3(-5, -30, -3), 0.0, Vector3.ZERO]]},
	"lanzar": {"fire": 0.16, "chain": 0.46, "keys": [
		[0.08, Vector3(-0.40, 0.62, 0.50), Vector3(-0.08, 0.92, 0.10), Vector3(0.0, -0.10, 1.0), Vector3(-3, 2, 0), 0.6, Vector3.ZERO],
		[0.16, Vector3(-0.12, 0.07, 1.28), Vector3(-0.13, -0.10, 0.99), Vector3(-0.15, -0.98, -0.12), Vector3(12, 48, 2), 1.3, Vector3.ZERO],
		[0.34, Vector3(-0.11, -0.02, 1.30), Vector3(0.03, -0.12, 0.99), Vector3(-0.15, -0.98, -0.12), Vector3(15, 56, 2), 1.4, Vector3.ZERO],
		[0.84, Vector3(-0.19, -0.18, 0.94), Vector3(0.08, 0.36, 0.93), Vector3(-0.15, -0.93, 0.36), Vector3(1, 38, 0), 0.0, Vector3.ZERO]]},
}
## Dónde va la mano izquierda en cada movimiento (en largos de brazo desde el medio de los hombros): atrás, para
## equilibrar, o hacia el blanco al cargar.
const FREE := {
	"duelo": Vector3(0.60, -0.76, -0.16),
	"hechizo1": Vector3(0.70, -0.40, -0.55),
	"hechizo2": Vector3(0.66, -0.52, -0.30),
	"hechizo3": Vector3(0.72, -0.50, -0.50),
	"hechizo4": Vector3(0.74, -0.18, -0.62),
	"cargar": Vector3(0.20, -0.04, 1.02),
	"lanzar": Vector3(0.74, -0.24, -0.60),
}
## Rapidez con la que la mano izquierda va de un sitio a otro, y lo que se mueve con el paso (largos de brazo por
## cada metro entre los pies).
const FREE_RATE := 11.0
const FREE_SWING := 0.35
## Segundos que se queda en guardia tras el último hechizo.
const READY := 2.6
## Cargando, la punta hace círculos: radianes y vueltas por segundo.
const CIRCLE := Vector2(0.13, 1.1)
