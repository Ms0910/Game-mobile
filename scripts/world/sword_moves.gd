class_name SwordMoves
extends RefCounted
## Movimientos de la espada (los hace HeroCombat; qué es cada valor de las claves está en HeroCombat.MOVES).
##
## Los tajos son los de un guerrero con mandoble: se cargan atrás con todo el cuerpo, la cadera y el tronco arrancan
## antes que las manos, la hoja pasa muy rápido por delante y frena en seco. Cada uno acaba donde se carga el siguiente. El
## revés (tajo2) corta con el otro filo, sin darle la vuelta a la espada en las manos: por eso los dos primeros giran
## sobre ejes parecidos. Las muñecas mandan: si se cambia una clave, comprobar que la hoja llega a donde dice
## (tests/sword_test.gd).
##
## Cada complexión pelea a su manera (STYLES):
## - Masculina, de frente: guardia con la espada por delante; tajo de lado, revés y un golpe de arriba abajo.
## - Femenina, de perfil: guardia alta, con la espada junto al hombro; tajo en diagonal hacia abajo, revés que sube por el
##   mismo camino y un barrido de lado a lado con toda la cadera.
## «bloqueo»: la hoja cruzada por delante, mientras se mantiene.
##
## Cuándo corta («cut»), cuándo se encadena («chain») y lo que quita cada tajo son iguales en las dos: elegir cuerpo no da
## ventaja (lo comprueba tests/sword_test.gd).

## Nudillos que miran hacia donde corta el tajo.
const CUT := Vector3.ZERO

const MASCULINE := {
	"guardia": {"hold": true, "keys": [
		[0.26, Vector3(-0.21, -0.50, 0.60), Vector3(0.20, 0.80, 0.57), Vector3(0.10, -0.60, 0.80), Vector3(2, -30, 0), 0.0, Vector3(0, 0, 0)]]},
	"tajo1": {"cut": [0.19, 0.30], "chain": 0.46, "axis": Vector3(0.50, 0.87, 0.0), "keys": [
		[0.12, Vector3(-0.62, 0.38, -0.04), Vector3(-0.26, 0.62, -0.74), CUT, Vector3(-10, -74, -15), -0.4, Vector3(-0.08, 0.04, -0.14)],
		[0.185, Vector3(-0.61, 0.27, 0.32), Vector3(-0.58, 0.64, -0.5), CUT, Vector3(0, -34, -7), 1.0, Vector3(-0.01, 0.01, 0.04)],
		[0.25, Vector3(0.02, -0.14, 1.0), Vector3(-0.42, 0.36, 0.83), CUT, Vector3(11, 13, 3), 1.45, Vector3(0.03, -0.03, 0.19)],
		[0.269, Vector3(0.3, -0.28, 0.9), Vector3(0.14, 0.04, 0.99), CUT, Vector3(15, 29, 5), 1.55, Vector3(0.04, -0.04, 0.21)],
		[0.293, Vector3(0.52, -0.32, 0.7), Vector3(0.62, -0.13, 0.78), CUT, Vector3(17, 46, 7), 1.55, Vector3(0.05, -0.05, 0.21)],
		[0.355, Vector3(0.61, -0.3, 0.38), Vector3(0.99, 0.04, 0.12), CUT, Vector3(13, 71, 10), 1.5, Vector3(0.07, -0.05, 0.19)],
		[0.5, Vector3(0.6, -0.3, 0.35), Vector3(0.99, 0.03, 0.11), CUT, Vector3(10, 71, 9), 1.2, Vector3(0.07, -0.03, 0.12)],
		[0.86, Vector3(-0.21, -0.50, 0.60), Vector3(0.20, 0.80, 0.57), Vector3(0.10, -0.60, 0.80), Vector3(2, -30, 0), 0.0, Vector3(0, 0, 0)]]},
	"tajo2": {"cut": [0.145, 0.265], "chain": 0.46, "axis": Vector3(0.30, 0.95, 0.0), "keys": [
		[0.07, Vector3(0.61, -0.3, 0.3), Vector3(0.99, -0.02, 0.04), CUT, Vector3(10, 74, 9), 0.5, Vector3(0.09, -0.03, -0.06)],
		[0.15, Vector3(0.56, -0.25, 0.44), Vector3(0.89, -0.18, 0.42), CUT, Vector3(12, 48, 5), 1.2, Vector3(0.04, -0.04, 0.08)],
		[0.2, Vector3(0.08, -0.18, 1.04), Vector3(0.08, 0.05, 1.0), CUT, Vector3(11, -12, -2), 1.5, Vector3(0.0, -0.05, 0.2)],
		[0.236, Vector3(-0.52, 0.06, 0.76), Vector3(-0.8, 0.28, 0.52), CUT, Vector3(5, -48, -8), 1.5, Vector3(-0.04, -0.03, 0.2)],
		[0.272, Vector3(-0.74, 0.18, 0.46), Vector3(-0.8, 0.6, 0.04), CUT, Vector3(-2, -64, -12), 1.3, Vector3(-0.07, 0.0, 0.17)],
		[0.335, Vector3(-0.66, 0.28, 0.22), Vector3(-0.56, 0.66, -0.5), CUT, Vector3(-6, -70, -14), 1.0, Vector3(-0.09, 0.02, 0.09)],
		[0.5, Vector3(-0.6, 0.34, 0.08), Vector3(-0.4, 0.66, -0.63), CUT, Vector3(-8, -70, -13), 0.5, Vector3(-0.09, 0.03, -0.01)],
		[0.86, Vector3(-0.21, -0.50, 0.60), Vector3(0.20, 0.80, 0.57), Vector3(0.10, -0.60, 0.80), Vector3(2, -30, 0), 0.0, Vector3(0, 0, 0)]]},
	"tajo3": {"cut": [0.27, 0.365], "chain": 0.62, "axis": Vector3(1, 0, 0), "keys": [
		[0.12, Vector3(-0.26, 0.68, 0.1), Vector3(-0.2, 0.66, -0.72), CUT, Vector3(-14, -34, -9), -0.4, Vector3(-0.04, 0.05, -0.12)],
		[0.235, Vector3(-0.05, 0.92, 0.02), Vector3(-0.05, 0.3, -0.95), CUT, Vector3(-26, -12, -2), 0.1, Vector3(0.0, 0.07, -0.13)],
		[0.292, Vector3(0.06, 0.7, 0.64), Vector3(-0.05, 0.97, -0.22), CUT, Vector3(-8, -4, 0), 1.3, Vector3(0.0, 0.03, 0.08)],
		[0.325, Vector3(-0.05, 0.1, 1.08), Vector3(0.0, 0.82, 0.57), CUT, Vector3(14, 2, 1), 1.8, Vector3(0.0, -0.04, 0.2)],
		[0.356, Vector3(-0.08, -0.38, 1.03), Vector3(0.02, 0.06, 1.0), CUT, Vector3(24, 4, 2), 2.0, Vector3(0.0, -0.09, 0.24)],
		[0.42, Vector3(-0.09, -0.45, 0.95), Vector3(0.02, -0.06, 1.0), CUT, Vector3(25, 4, 2), 1.95, Vector3(0.0, -0.1, 0.23)],
		[0.62, Vector3(-0.1, -0.43, 0.88), Vector3(0.02, -0.02, 1.0), CUT, Vector3(16, 0, 0), 1.4, Vector3(0.0, -0.06, 0.15)],
		[1.0, Vector3(-0.21, -0.50, 0.60), Vector3(0.20, 0.80, 0.57), Vector3(0.10, -0.60, 0.80), Vector3(2, -30, 0), 0.0, Vector3(0, 0, 0)]]},
	"bloqueo": {"hold": true, "chain": 0.0, "keys": [
		[0.09, Vector3(-0.34, -0.10, 0.74), Vector3(0.80, 0.58, 0.14), Vector3(0.0, -0.25, 0.97), Vector3(8, -14, 0), 0.5, Vector3(0, -0.05, -0.03)]]},
}

const FEMININE := {
	"guardia": {"hold": true, "keys": [
		[0.26, Vector3(-0.31, -0.20, 0.48), Vector3(0.02, 0.95, 0.30), Vector3(0.60, -0.25, 0.75), Vector3(1, -42, -2), 0.0, Vector3(0, 0, 0)]]},
	"tajo1": {"cut": [0.19, 0.30], "chain": 0.46, "axis": Vector3(0.78, 0.62, 0.0), "keys": [
		[0.12, Vector3(-0.49, 0.49, -0.07), Vector3(-0.29, 0.66, -0.69), CUT, Vector3(-12, -70, -14), -0.4, Vector3(-0.08, 0.05, -0.14)],
		[0.185, Vector3(-0.47, 0.33, 0.34), Vector3(-0.41, 0.79, -0.46), CUT, Vector3(-1, -32, -6), 1.0, Vector3(-0.01, 0.02, 0.04)],
		[0.25, Vector3(0.02, -0.07, 1.02), Vector3(-0.24, 0.55, 0.8), CUT, Vector3(12, 10, 2), 1.45, Vector3(0.03, -0.03, 0.19)],
		[0.269, Vector3(0.2, -0.3, 0.92), Vector3(0.2, 0.14, 0.97), CUT, Vector3(14, 25, 7), 1.55, Vector3(0.04, -0.05, 0.21)],
		[0.293, Vector3(0.38, -0.46, 0.71), Vector3(0.36, -0.32, 0.87), CUT, Vector3(14, 38, 10), 1.55, Vector3(0.05, -0.07, 0.21)],
		[0.355, Vector3(0.48, -0.58, 0.39), Vector3(0.69, -0.62, 0.38), CUT, Vector3(17, 61, 8), 1.5, Vector3(0.07, -0.08, 0.19)],
		[0.5, Vector3(0.44, -0.6, 0.35), Vector3(0.75, -0.63, 0.22), CUT, Vector3(16, 63, 10), 1.2, Vector3(0.07, -0.06, 0.12)],
		[0.86, Vector3(-0.31, -0.20, 0.48), Vector3(0.02, 0.95, 0.30), Vector3(0.60, -0.25, 0.75), Vector3(1, -42, -2), 0.0, Vector3(0, 0, 0)]]},
	"tajo2": {"cut": [0.145, 0.265], "chain": 0.46, "axis": Vector3(0.74, 0.67, 0.0), "keys": [
		[0.07, Vector3(0.46, -0.58, 0.36), Vector3(0.74, -0.6, 0.26), CUT, Vector3(13, 66, 9), 0.5, Vector3(0.09, -0.06, -0.06)],
		[0.15, Vector3(0.42, -0.5, 0.52), Vector3(0.64, -0.52, 0.56), CUT, Vector3(17, 44, 5), 1.2, Vector3(0.04, -0.06, 0.08)],
		[0.2, Vector3(0.04, -0.24, 1.04), Vector3(0.06, -0.06, 1.0), CUT, Vector3(10, -10, -2), 1.5, Vector3(0.0, -0.04, 0.2)],
		[0.236, Vector3(-0.4, 0.18, 0.84), Vector3(-0.58, 0.52, 0.62), CUT, Vector3(0, -42, -8), 1.5, Vector3(-0.04, 0.0, 0.2)],
		[0.272, Vector3(-0.56, 0.4, 0.5), Vector3(-0.58, 0.8, 0.16), CUT, Vector3(-7, -58, -12), 1.3, Vector3(-0.07, 0.03, 0.17)],
		[0.335, Vector3(-0.56, 0.5, 0.22), Vector3(-0.42, 0.8, -0.42), CUT, Vector3(-11, -66, -14), 1.0, Vector3(-0.09, 0.04, 0.09)],
		[0.5, Vector3(-0.54, 0.5, 0.06), Vector3(-0.34, 0.72, -0.6), CUT, Vector3(-12, -68, -13), 0.5, Vector3(-0.09, 0.04, -0.01)],
		[0.86, Vector3(-0.31, -0.20, 0.48), Vector3(0.02, 0.95, 0.30), Vector3(0.60, -0.25, 0.75), Vector3(1, -42, -2), 0.0, Vector3(0, 0, 0)]]},
	"tajo3": {"cut": [0.27, 0.365], "chain": 0.62, "axis": Vector3(0.14, 0.99, 0.0), "keys": [
		[0.12, Vector3(-0.69, 0.25, -0.04), Vector3(-0.44, 0.44, -0.78), CUT, Vector3(-9, -77, -9), -0.4, Vector3(-0.06, 0.02, -0.12)],
		[0.235, Vector3(-0.76, 0.01, 0.07), Vector3(-0.66, 0.18, -0.73), CUT, Vector3(-5, -84, -3), 0.1, Vector3(-0.04, 0.0, -0.13)],
		[0.292, Vector3(-0.48, -0.11, 0.65), Vector3(-0.83, 0.49, 0.24), CUT, Vector3(2, -38, 1), 1.3, Vector3(0.0, -0.02, 0.08)],
		[0.325, Vector3(0.08, -0.16, 1.06), Vector3(-0.25, 0.38, 0.89), CUT, Vector3(8, 15, -1), 1.8, Vector3(0.03, -0.05, 0.2)],
		[0.356, Vector3(0.47, -0.29, 0.87), Vector3(0.62, 0.35, 0.7), CUT, Vector3(11, 37, 4), 2.0, Vector3(0.05, -0.07, 0.24)],
		[0.42, Vector3(0.74, -0.28, 0.33), Vector3(0.99, 0.07, 0.15), CUT, Vector3(15, 72, 12), 1.95, Vector3(0.07, -0.07, 0.23)],
		[0.47, Vector3(0.7, -0.27, 0.36), Vector3(0.99, 0.08, 0.13), CUT, Vector3(12, 71, 9), 1.7, Vector3(0.07, -0.06, 0.19)],
		[0.62, Vector3(0.12, -0.16, 0.74), Vector3(0.35, 0.85, 0.4), Vector3(0.82, -0.48, 0.31), Vector3(4, 16, 2), 0.9, Vector3(0.03, -0.01, 0.07)],
		[1.0, Vector3(-0.31, -0.20, 0.48), Vector3(0.02, 0.95, 0.30), Vector3(0.60, -0.25, 0.75), Vector3(1, -42, -2), 0.0, Vector3(0, 0, 0)]]},
	"bloqueo": {"hold": true, "chain": 0.0, "keys": [
		[0.09, Vector3(-0.28, 0.10, 0.74), Vector3(0.90, 0.40, 0.16), Vector3(0.0, -0.25, 0.97), Vector3(5, -26, -3), 0.5, Vector3(0, -0.05, -0.04)]]},
}

## «run»: corriendo con la espada en la mano, en alto junto al hombro derecho, lista para el tajo y sin apoyarla en él.
## «ways»: hacia dónde empuja cada tajo, además de hacia atrás (de lado: -1, a la izquierda, y 1, a la derecha; y hacia arriba).
## «body»: cómo se planta
## (HeroStride.manner).
const STYLES := {
	"masculino": {"moves": MASCULINE, "ways": [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1)], "body": {},
		"run": [0.0, Vector3(-0.32, -0.40, 0.52), Vector3(-0.22, 0.96, 0.10), Vector3(-0.10, -0.12, 0.96), Vector3(2, -10, 0), 0.0, Vector3.ZERO]},
	"femenino": {"moves": FEMININE, "ways": [Vector2(-1, -0.6), Vector2(1, 0.6), Vector2(-1, 0)], "body": {"stance": Vector2(0.075, 0.25), "lunge": Vector2(0.28, 0.13)},
		"run": [0.0, Vector3(-0.32, -0.40, 0.52), Vector3(-0.22, 0.96, 0.10), Vector3(-0.10, -0.12, 0.96), Vector3(2, -10, 0), 0.0, Vector3.ZERO]},
}
