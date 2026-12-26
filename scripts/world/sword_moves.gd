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
		[0.26, Vector3(-0.21, -0.50, 0.60), Vector3(0.20, 0.80, 0.57), Vector3(0.10, -0.60, 0.80), Vector3(9, -30, 0), 0.0, Vector3(0, 0, 0)]]},
	"tajo1": {"cut": [0.19, 0.30], "chain": 0.46, "axis": Vector3(0.50, 0.87, 0.0), "keys": [
		[0.12, Vector3(-0.67, 0.41, -0.33), Vector3(-0.08, 0.35, -0.93), CUT, Vector3(-10, -92, -15), -0.6, Vector3(-0.1, 0.01, -0.19)],
		[0.185, Vector3(-0.55, 0.23, 0.29), Vector3(-0.56, 0.79, -0.25), CUT, Vector3(1, -41, -12), 1.0, Vector3(-0.02, -0.01, 0.04)],
		[0.25, Vector3(0.09, -0.15, 1.02), Vector3(-0.24, 0.38, 0.89), CUT, Vector3(12, 14, 7), 1.6, Vector3(0.03, -0.05, 0.23)],
		[0.269, Vector3(0.28, -0.27, 0.89), Vector3(0.08, 0.07, 0.99), CUT, Vector3(19, 26, 6), 1.75, Vector3(0.04, -0.07, 0.27)],
		[0.293, Vector3(0.52, -0.41, 0.68), Vector3(0.57, -0.07, 0.82), CUT, Vector3(12, 48, 2), 1.8, Vector3(0.05, -0.09, 0.28)],
		[0.355, Vector3(0.47, -0.3, 0.15), Vector3(0.98, 0.02, -0.19), CUT, Vector3(18, 86, 10), 1.75, Vector3(0.08, -0.1, 0.26)],
		[0.5, Vector3(0.61, -0.26, 0.18), Vector3(0.96, 0.05, -0.29), CUT, Vector3(18, 84, 11), 1.45, Vector3(0.08, -0.08, 0.18)],
		[0.86, Vector3(-0.21, -0.50, 0.60), Vector3(0.20, 0.80, 0.57), Vector3(0.10, -0.60, 0.80), Vector3(9, -30, 0), 0.0, Vector3(0, 0, 0)]]},
	"tajo2": {"cut": [0.145, 0.265], "chain": 0.46, "axis": Vector3(0.30, 0.95, 0.0), "keys": [
		[0.07, Vector3(0.65, -0.28, 0.22), Vector3(0.98, 0, -0.22), CUT, Vector3(15, 84, 8), 0.5, Vector3(0.1, -0.07, -0.1)],
		[0.15, Vector3(0.6, -0.25, 0.4), Vector3(0.94, -0.14, 0.3), CUT, Vector3(19, 55, -2), 1.3, Vector3(0.05, -0.08, 0.09)],
		[0.2, Vector3(0.1, -0.14, 1.02), Vector3(0.08, 0.05, 1), CUT, Vector3(16, -2, 0), 1.7, Vector3(0, -0.09, 0.26)],
		[0.236, Vector3(-0.52, 0.06, 0.76), Vector3(-0.79, 0.22, 0.58), CUT, Vector3(12, -47, -13), 1.75, Vector3(-0.05, -0.07, 0.27)],
		[0.272, Vector3(-0.76, 0.23, 0.38), Vector3(-0.68, 0.6, -0.42), CUT, Vector3(0, -77, -21), 1.5, Vector3(-0.08, -0.04, 0.23)],
		[0.335, Vector3(-0.65, 0.3, -0.01), Vector3(-0.32, 0.54, -0.78), CUT, Vector3(-4, -92, -19), 1.1, Vector3(-0.1, 0, 0.12)],
		[0.5, Vector3(-0.61, 0.33, -0.1), Vector3(-0.13, 0.46, -0.88), CUT, Vector3(-7, -80, -17), 0.5, Vector3(-0.1, 0.01, -0.03)],
		[0.86, Vector3(-0.21, -0.50, 0.60), Vector3(0.20, 0.80, 0.57), Vector3(0.10, -0.60, 0.80), Vector3(9, -30, 0), 0.0, Vector3(0, 0, 0)]]},
	"tajo3": {"cut": [0.27, 0.365], "chain": 0.62, "axis": Vector3(1, 0, 0), "keys": [
		[0.12, Vector3(-0.26, 0.7, 0.04), Vector3(-0.18, 0.52, -0.84), CUT, Vector3(-18, -38, -10), -0.6, Vector3(-0.05, 0.04, -0.17)],
		[0.235, Vector3(-0.04, 0.93, -0.06), Vector3(-0.04, 0.05, -1), CUT, Vector3(-33, -13, -2), 0.0, Vector3(0, 0.06, -0.2)],
		[0.292, Vector3(0.06, 0.7, 0.64), Vector3(-0.05, 0.97, -0.22), CUT, Vector3(-9, -4, 0), 1.4, Vector3(0, 0.01, 0.09)],
		[0.325, Vector3(-0.05, 0.1, 1.08), Vector3(0.0, 0.82, 0.57), CUT, Vector3(18, 2, 1), 2.0, Vector3(0, -0.08, 0.25)],
		[0.356, Vector3(-0.08, -0.46, 1), Vector3(0.02, -0.04, 1), CUT, Vector3(31, 4, 2), 2.2, Vector3(0, -0.15, 0.31)],
		[0.42, Vector3(-0.09, -0.56, 0.9), Vector3(0.02, -0.2, 0.98), CUT, Vector3(35, 4, 2), 2.15, Vector3(0, -0.18, 0.3)],
		[0.62, Vector3(-0.1, -0.52, 0.86), Vector3(0.02, -0.12, 0.99), CUT, Vector3(25, 0, 0), 1.6, Vector3(0, -0.12, 0.2)],
		[1.0, Vector3(-0.21, -0.50, 0.60), Vector3(0.20, 0.80, 0.57), Vector3(0.10, -0.60, 0.80), Vector3(9, -30, 0), 0.0, Vector3(0, 0, 0)]]},
	"bloqueo": {"hold": true, "chain": 0.0, "keys": [
		[0.09, Vector3(-0.34, -0.10, 0.74), Vector3(0.80, 0.58, 0.14), Vector3(0.0, -0.25, 0.97), Vector3(8, -14, 0), 0.5, Vector3(0, -0.05, -0.03)]]},
}

const FEMININE := {
	"guardia": {"hold": true, "keys": [
		[0.26, Vector3(-0.31, -0.20, 0.48), Vector3(0.02, 0.95, 0.30), Vector3(0.60, -0.25, 0.75), Vector3(7, -42, -2), 0.0, Vector3(0, 0, 0)]]},
	"tajo1": {"cut": [0.19, 0.30], "chain": 0.46, "axis": Vector3(0.78, 0.62, 0.0), "keys": [
		[0.12, Vector3(-0.5, 0.47, -0.22), Vector3(-0.38, 0.44, -0.82), CUT, Vector3(-14, -84, -8), -0.6, Vector3(-0.1, 0.02, -0.19)],
		[0.185, Vector3(-0.47, 0.36, 0.29), Vector3(-0.28, 0.84, -0.46), CUT, Vector3(-2, -39, -8), 1.0, Vector3(-0.02, 0, 0.04)],
		[0.25, Vector3(0, -0.15, 0.95), Vector3(-0.12, 0.54, 0.83), CUT, Vector3(13, 12, 7), 1.6, Vector3(0.03, -0.05, 0.23)],
		[0.269, Vector3(0.16, -0.41, 0.79), Vector3(0.14, 0.18, 0.97), CUT, Vector3(25, 31, 7), 1.75, Vector3(0.04, -0.08, 0.27)],
		[0.293, Vector3(0.43, -0.46, 0.62), Vector3(0.41, -0.27, 0.87), CUT, Vector3(18, 44, 3), 1.8, Vector3(0.05, -0.11, 0.28)],
		[0.355, Vector3(0.45, -0.61, 0.11), Vector3(0.84, -0.53, -0.12), CUT, Vector3(7, 68, 6), 1.75, Vector3(0.08, -0.13, 0.26)],
		[0.5, Vector3(0.47, -0.6, 0.18), Vector3(0.85, -0.49, -0.16), CUT, Vector3(17, 80, 5), 1.45, Vector3(0.08, -0.1, 0.18)],
		[0.86, Vector3(-0.31, -0.20, 0.48), Vector3(0.02, 0.95, 0.30), Vector3(0.60, -0.25, 0.75), Vector3(7, -42, -2), 0.0, Vector3(0, 0, 0)]]},
	"tajo2": {"cut": [0.145, 0.265], "chain": 0.46, "axis": Vector3(0.74, 0.67, 0.0), "keys": [
		[0.07, Vector3(0.5, -0.58, 0.27), Vector3(0.87, -0.49, 0.06), CUT, Vector3(16, 79, 8), 0.5, Vector3(0.1, -0.09, -0.1)],
		[0.15, Vector3(0.45, -0.5, 0.48), Vector3(0.8, -0.4, 0.45), CUT, Vector3(19, 52, 0), 1.3, Vector3(0.05, -0.1, 0.09)],
		[0.2, Vector3(0.02, -0.16, 1.02), Vector3(0.06, -0.06, 1), CUT, Vector3(12, -10, -2), 1.7, Vector3(0, -0.08, 0.26)],
		[0.236, Vector3(-0.4, 0.18, 0.84), Vector3(-0.55, 0.33, 0.77), CUT, Vector3(5, -39, -5), 1.75, Vector3(-0.05, -0.03, 0.27)],
		[0.272, Vector3(-0.6, 0.44, 0.42), Vector3(-0.36, 0.93, -0.03), CUT, Vector3(-4, -64, -12), 1.5, Vector3(-0.08, 0.01, 0.23)],
		[0.335, Vector3(-0.57, 0.49, -0.01), Vector3(-0.32, 0.54, -0.78), CUT, Vector3(-8, -76, -17), 1.1, Vector3(-0.1, 0.03, 0.12)],
		[0.5, Vector3(-0.54, 0.47, -0.08), Vector3(-0.15, 0.38, -0.91), CUT, Vector3(-11, -77, -17), 0.5, Vector3(-0.1, 0.03, -0.03)],
		[0.86, Vector3(-0.31, -0.20, 0.48), Vector3(0.02, 0.95, 0.30), Vector3(0.60, -0.25, 0.75), Vector3(7, -42, -2), 0.0, Vector3(0, 0, 0)]]},
	"tajo3": {"cut": [0.27, 0.365], "chain": 0.62, "axis": Vector3(0.14, 0.99, 0.0), "keys": [
		[0.12, Vector3(-0.77, 0.25, -0.14), Vector3(-0.26, 0.37, -0.89), CUT, Vector3(-8, -92, -5), -0.6, Vector3(-0.08, -0.01, -0.17)],
		[0.235, Vector3(-0.75, 0.01, 0.01), Vector3(-0.47, 0.23, -0.85), CUT, Vector3(-6, -97, 4), 0.0, Vector3(-0.05, -0.03, -0.19)],
		[0.292, Vector3(-0.45, -0.12, 0.72), Vector3(-0.85, 0.46, 0.25), CUT, Vector3(0, -45, -2), 1.4, Vector3(0, -0.05, 0.09)],
		[0.325, Vector3(0.13, -0.24, 0.92), Vector3(-0.31, 0.51, 0.81), CUT, Vector3(5, 7, 0), 2.0, Vector3(0.03, -0.09, 0.25)],
		[0.356, Vector3(0.45, -0.27, 0.82), Vector3(0.43, 0.4, 0.81), CUT, Vector3(13, 42, 4), 2.2, Vector3(0.05, -0.12, 0.31)],
		[0.42, Vector3(0.75, -0.2, 0.09), Vector3(0.97, 0.12, -0.23), CUT, Vector3(23, 90, 18), 2.15, Vector3(0.08, -0.12, 0.29)],
		[0.47, Vector3(0.76, -0.25, 0.2), Vector3(1, 0.09, -0.03), CUT, Vector3(20, 85, 6), 1.9, Vector3(0.08, -0.11, 0.23)],
		[0.62, Vector3(0.13, -0.09, 0.7), Vector3(0.14, 0.94, 0.3), Vector3(0.82, -0.48, 0.31), Vector3(4, 16, 2), 0.9, Vector3(0.03, -0.01, 0.07)],
		[1.0, Vector3(-0.31, -0.20, 0.48), Vector3(0.02, 0.95, 0.30), Vector3(0.60, -0.25, 0.75), Vector3(7, -42, -2), 0.0, Vector3(0, 0, 0)]]},
	"bloqueo": {"hold": true, "chain": 0.0, "keys": [
		[0.09, Vector3(-0.28, 0.10, 0.74), Vector3(0.90, 0.40, 0.16), Vector3(0.0, -0.25, 0.97), Vector3(5, -26, -3), 0.5, Vector3(0, -0.05, -0.04)]]},
}

## Los de los poderes del guerrero (GameData.SPELLS, «move»), iguales para las dos complexiones: al acabar, HeroCombat vuelve a la guardia de
## cada una. El poder sale en «fire». «machaque»: la espada, de arriba abajo contra el suelo, más cargada que el tajo fuerte.
## «clamor»: la alza al cielo. «estocada»: por delante, con todo el cuerpo detrás. «girar»: extendida de lado, mientras FighterCombat hace dar
## vueltas al cuerpo. «segar»: un tajo de lado a lado, más largo que los otros.
const POWERS := {
	"machaque": {"cut": [0.40, 0.52], "fire": 0.50, "chain": 0.92, "axis": Vector3(1, 0, 0), "keys": [
		[0.17, Vector3(-0.24, 0.72, 0.06), Vector3(-0.16, 0.60, -0.78), CUT, Vector3(-16, -34, -8), -0.6, Vector3(-0.05, 0.04, -0.17)],
		[0.36, Vector3(-0.03, 0.95, -0.08), Vector3(-0.03, 0.02, -1), CUT, Vector3(-34, -10, -2), 0.0, Vector3(0, 0.07, -0.2)],
		[0.425, Vector3(0.05, 0.7, 0.64), Vector3(-0.05, 0.97, -0.22), CUT, Vector3(-9, -4, 0), 1.4, Vector3(0, 0.01, 0.09)],
		[0.465, Vector3(-0.05, 0.1, 1.08), Vector3(0.0, 0.82, 0.57), CUT, Vector3(18, 2, 1), 2.0, Vector3(0, -0.08, 0.25)],
		[0.50, Vector3(-0.08, -0.52, 0.98), Vector3(0.02, -0.12, 0.99), CUT, Vector3(33, 4, 2), 2.2, Vector3(0, -0.17, 0.31)],
		[0.60, Vector3(-0.09, -0.64, 0.88), Vector3(0.02, -0.28, 0.96), CUT, Vector3(38, 4, 2), 2.15, Vector3(0, -0.21, 0.3)],
		[0.88, Vector3(-0.1, -0.60, 0.86), Vector3(0.02, -0.22, 0.97), CUT, Vector3(33, 2, 1), 1.9, Vector3(0, -0.18, 0.26)],
		[1.25, Vector3(-0.21, -0.50, 0.60), Vector3(0.20, 0.80, 0.57), Vector3(0.10, -0.60, 0.80), Vector3(9, -30, 0), 0.0, Vector3(0, 0, 0)]]},
	"clamor": {"fire": 0.34, "chain": 0.72, "keys": [
		[0.16, Vector3(-0.26, -0.42, 0.56), Vector3(0.10, 0.94, 0.30), Vector3(0.10, -0.40, 0.90), Vector3(17, -14, 0), 0.4, Vector3(0, -0.07, -0.02)],
		[0.34, Vector3(-0.16, 0.74, 0.34), Vector3(0.02, 1.0, 0.04), Vector3(0.10, -0.10, 0.99), Vector3(-15, -6, 0), 0.9, Vector3(0, 0.02, 0.05)],
		[0.66, Vector3(-0.16, 0.78, 0.32), Vector3(0.02, 1.0, -0.02), Vector3(0.10, -0.05, 0.99), Vector3(-17, -4, 0), 0.9, Vector3(0, 0.02, 0.05)],
		[1.02, Vector3(-0.21, -0.50, 0.60), Vector3(0.20, 0.80, 0.57), Vector3(0.10, -0.60, 0.80), Vector3(9, -30, 0), 0.0, Vector3(0, 0, 0)]]},
	"estocada": {"cut": [0.18, 0.56], "fire": 0.18, "chain": 0.62, "axis": Vector3(1, 0, 0), "keys": [
		[0.13, Vector3(-0.42, -0.16, 0.10), Vector3(0.12, 0.10, 0.99), Vector3(0.10, -0.98, 0.10), Vector3(8, -58, -4), -0.3, Vector3(-0.05, -0.07, -0.16)],
		[0.22, Vector3(-0.10, -0.02, 0.98), Vector3(0.03, 0.02, 1.0), Vector3(0.05, -0.99, 0.02), Vector3(22, -12, 2), 1.8, Vector3(0, -0.13, 0.30)],
		[0.54, Vector3(-0.08, -0.02, 1.02), Vector3(0.03, 0.02, 1.0), Vector3(0.05, -0.99, 0.02), Vector3(24, -8, 2), 1.8, Vector3(0, -0.14, 0.30)],
		[0.90, Vector3(-0.21, -0.50, 0.60), Vector3(0.20, 0.80, 0.57), Vector3(0.10, -0.60, 0.80), Vector3(9, -30, 0), 0.0, Vector3(0, 0, 0)]]},
	"girar": {"hold": true, "fire": 0.14, "axis": Vector3(0, 1, 0), "keys": [
		[0.12, Vector3(0.30, -0.16, 0.86), Vector3(0.78, 0.02, 0.62), CUT, Vector3(10, 34, 4), 0.6, Vector3(0.02, -0.08, 0.04)]]},
	"segar": {"cut": [0.25, 0.37], "fire": 0.31, "chain": 0.60, "axis": Vector3(0.12, 0.99, 0.0), "keys": [
		[0.18, Vector3(-0.72, 0.18, -0.18), Vector3(-0.22, 0.30, -0.92), CUT, Vector3(-6, -96, -8), -0.6, Vector3(-0.1, -0.02, -0.19)],
		[0.245, Vector3(-0.58, 0.06, 0.34), Vector3(-0.72, 0.52, -0.30), CUT, Vector3(2, -44, -6), 1.0, Vector3(-0.02, -0.04, 0.05)],
		[0.31, Vector3(0.06, -0.08, 1.04), Vector3(-0.22, 0.22, 0.95), CUT, Vector3(12, 12, 4), 1.8, Vector3(0.03, -0.09, 0.25)],
		[0.355, Vector3(0.52, -0.16, 0.72), Vector3(0.66, 0.06, 0.75), CUT, Vector3(12, 50, 2), 1.95, Vector3(0.05, -0.11, 0.29)],
		[0.42, Vector3(0.52, -0.12, 0.16), Vector3(0.98, 0.06, -0.17), CUT, Vector3(16, 88, 8), 1.85, Vector3(0.08, -0.11, 0.27)],
		[0.60, Vector3(0.60, -0.16, 0.18), Vector3(0.96, 0.08, -0.26), CUT, Vector3(16, 84, 9), 1.4, Vector3(0.08, -0.08, 0.17)],
		[0.98, Vector3(-0.21, -0.50, 0.60), Vector3(0.20, 0.80, 0.57), Vector3(0.10, -0.60, 0.80), Vector3(9, -30, 0), 0.0, Vector3(0, 0, 0)]]},
}

## «run»: corriendo con la espada en la mano, en alto junto al hombro derecho, lista para el tajo y sin apoyarla en él.
## «ways»: hacia dónde empuja cada tajo, además de hacia atrás (de lado: -1, a la izquierda, y 1, a la derecha; y hacia arriba).
## «body»: cómo se planta
## (HeroStride.manner).
const STYLES := {
	"masculino": {"moves": MASCULINE, "ways": [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1)], "body": {"stance": Vector2(0.17, 0.30), "crouch": Vector2(0.10, 0.11), "lunge": Vector2(0.33, 0.15), "width": 0.20},
		"run": [0.0, Vector3(-0.32, -0.40, 0.52), Vector3(-0.22, 0.96, 0.10), Vector3(-0.10, -0.12, 0.96), Vector3(2, -10, 0), 0.0, Vector3.ZERO]},
	"femenino": {"moves": FEMININE, "ways": [Vector2(-1, -0.6), Vector2(1, 0.6), Vector2(-1, 0)], "body": {"stance": Vector2(0.12, 0.31), "crouch": Vector2(0.085, 0.10), "lunge": Vector2(0.35, 0.155), "width": 0.185},
		"run": [0.0, Vector3(-0.32, -0.40, 0.52), Vector3(-0.22, 0.96, 0.10), Vector3(-0.10, -0.12, 0.96), Vector3(2, -10, 0), 0.0, Vector3.ZERO]},
}
