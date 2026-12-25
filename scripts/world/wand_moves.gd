class_name WandMoves
extends RefCounted
## Movimientos de la varita, a lo duelo de magos (los hace HeroCombat, con las mismas claves que sus MOVES):
## - «duelo»: en guardia, de lado y con la varita por delante.
## - «hechizo1» a «hechizo4»: toques seguidos. Cada uno prepara por un sitio y suelta hacia el blanco.
## - «cargar»: manteniendo, y «lanzar»: al soltar lo cargado.
## - «invocar»: la varita sube al cielo, se para un momento y cae hacia el blanco. «alzar»: la levanta, para lo que rodea a quien lo hace.
##   Son de los hechizos del libro (GameData.SPELLS, «move»).
##
## Cada complexión los hace a su manera (STYLES):
## - Masculina, a golpes: piernas abiertas y dobladas, codo hacia fuera, todo el peso detrás y parada en seco. Puñetazo,
##   revés, gancho y mazazo; carga con el brazo atrás, como una jabalina. La otra mano, en puño y en guardia.
## - Femenina, con la muñeca: erguida, pies juntos, codo recogido y arcos que acaban floreando hacia arriba. Pluma,
##   abanico, cuchara y voluta; carga con el brazo arqueado sobre la cabeza. El otro brazo se abre y equilibra.
##
## Cuándo sale el hechizo («fire»), cuándo se encadena («chain») y lo que dura todo es igual en las dos: elegir cuerpo
## no da ventaja (lo comprueba tests/aim_test.gd).

## Los toques, en orden, y todo lo que lleva la varita hacia el blanco.
const SPELLS := ["hechizo1", "hechizo2", "hechizo3", "hechizo4"]
const CASTS := ["hechizo1", "hechizo2", "hechizo3", "hechizo4", "lanzar", "invocar", "alzar"]

const MASCULINE := {
	"duelo": {"hold": true, "keys": [
		[0.30, Vector3(-0.27, -0.27, 0.80), Vector3(0.10, 0.40, 0.91), Vector3(0.45, -0.82, 0.32), Vector3(7, 24, 0), 0.0, Vector3.ZERO]]},
	"hechizo1": {"fire": 0.17, "chain": 0.31, "keys": [
		[0.08, Vector3(-0.66, -0.14, 0.44), Vector3(0.04, 0.24, 0.97), Vector3(0.45, -0.86, 0.20), Vector3(3, -14, -3), 0.0, Vector3(0, -0.01, -0.02)],
		[0.17, Vector3(-0.15, -0.02, 1.52), Vector3(-0.04, 0, 1), Vector3(0.70, -0.71, 0.0), Vector3(15, 46, 0), 1.2, Vector3(0, -0.02, 0.03)],
		[0.32, Vector3(-0.13, -0.05, 1.52), Vector3(0, -0.02, 1), Vector3(0.70, -0.71, 0.0), Vector3(17, 52, 0), 1.3, Vector3(0, -0.03, 0.03)],
		[0.56, Vector3(-0.27, -0.27, 0.80), Vector3(0.10, 0.40, 0.91), Vector3(0.45, -0.82, 0.32), Vector3(7, 24, 0), 0.0, Vector3.ZERO]]},
	"hechizo2": {"fire": 0.17, "chain": 0.31, "keys": [
		[0.08, Vector3(0.32, 0.0, 0.70), Vector3(0.80, 0.55, 0.20), Vector3(0.20, -0.30, 0.93), Vector3(9, 64, 6), 0.2, Vector3(0.02, -0.01, 0)],
		[0.17, Vector3(-0.19, 0.02, 1.48), Vector3(-0.02, 0.02, 1), Vector3(0.70, -0.71, 0.0), Vector3(13, 30, -3), 1.1, Vector3(0, -0.02, 0.02)],
		[0.27, Vector3(-0.86, -0.02, 1.06), Vector3(-0.72, 0.04, 0.69), Vector3(0.50, -0.70, 0.50), Vector3(11, -4, -7), 1.1, Vector3(-0.02, -0.02, 0.02)],
		[0.56, Vector3(-0.27, -0.27, 0.80), Vector3(0.10, 0.40, 0.91), Vector3(0.45, -0.82, 0.32), Vector3(7, 24, 0), 0.0, Vector3.ZERO]]},
	"hechizo3": {"fire": 0.17, "chain": 0.31, "keys": [
		[0.08, Vector3(-0.46, -0.46, 0.60), Vector3(-0.06, -0.36, 0.93), Vector3(0.20, -0.91, -0.35), Vector3(17, 0, -9), 0.2, Vector3(-0.02, -0.06, 0)],
		[0.17, Vector3(-0.16, 0.06, 1.48), Vector3(-0.03, 0, 1), Vector3(0.70, -0.71, 0.0), Vector3(5, 46, 4), 1.2, Vector3(0, -0.01, 0.03)],
		[0.27, Vector3(-0.16, 0.6, 1.24), Vector3(0.02, 0.8, 0.6), Vector3(0.45, -0.45, 0.77), Vector3(-7, 52, 5), 1.0, Vector3(0, 0.01, 0.03)],
		[0.58, Vector3(-0.27, -0.27, 0.80), Vector3(0.10, 0.40, 0.91), Vector3(0.45, -0.82, 0.32), Vector3(7, 24, 0), 0.0, Vector3.ZERO]]},
	"hechizo4": {"fire": 0.25, "chain": 0.48, "keys": [
		[0.08, Vector3(-0.54, 0.36, 0.30), Vector3(-0.30, 0.92, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(-6, -8, -5), 0.0, Vector3(0, 0, -0.03)],
		[0.17, Vector3(-0.28, 0.76, 0.20), Vector3(0.02, 0.74, -0.67), Vector3(0.0, 0.67, 0.74), Vector3(-16, 0, 0), 0.0, Vector3(0, 0.02, -0.04)],
		[0.25, Vector3(-0.15, -0.06, 1.54), Vector3(-0.05, -0.02, 1), Vector3(0.70, -0.71, 0.0), Vector3(20, 44, 0), 1.5, Vector3(0, -0.04, 0.04)],
		[0.34, Vector3(-0.12, -0.62, 1.26), Vector3(0.02, -0.60, 0.80), Vector3(0.60, -0.64, -0.48), Vector3(30, 50, 0), 1.6, Vector3(0, -0.07, 0.05)],
		[0.48, Vector3(-0.12, -0.62, 1.24), Vector3(0.02, -0.56, 0.83), Vector3(0.60, -0.66, -0.45), Vector3(29, 48, 0), 1.5, Vector3(0, -0.06, 0.05)],
		[0.80, Vector3(-0.27, -0.27, 0.80), Vector3(0.10, 0.40, 0.91), Vector3(0.45, -0.82, 0.32), Vector3(7, 24, 0), 0.0, Vector3.ZERO]]},
	"cargar": {"hold": true, "keys": [
		[0.10, Vector3(-0.46, -0.02, 0.50), Vector3(-0.08, 0.66, 0.75), Vector3(0.0, -0.75, 0.66), Vector3(3, 8, 0), 0.0, Vector3.ZERO],
		[0.42, Vector3(-0.78, 0.20, 0.04), Vector3(0.12, 0.70, 0.70), Vector3(0.20, -0.70, 0.68), Vector3(5, -44, -5), 0.0, Vector3(0, -0.03, -0.02)]]},
	"lanzar": {"fire": 0.16, "chain": 0.46, "keys": [
		[0.08, Vector3(-0.54, 0.28, 0.48), Vector3(-0.08, 0.40, 0.91), Vector3(0.45, -0.82, 0.38), Vector3(7, 4, -2), 0.8, Vector3(0, -0.02, 0)],
		[0.16, Vector3(-0.15, -0.05, 1.58), Vector3(-0.05, 0, 1), Vector3(0.70, -0.71, 0.0), Vector3(19, 50, 0), 1.6, Vector3(0, -0.04, 0.05)],
		[0.40, Vector3(-0.13, -0.11, 1.6), Vector3(0, -0.03, 1), Vector3(0.70, -0.71, 0.0), Vector3(23, 58, 0), 1.7, Vector3(0, -0.05, 0.05)],
		[0.84, Vector3(-0.27, -0.27, 0.80), Vector3(0.10, 0.40, 0.91), Vector3(0.45, -0.82, 0.32), Vector3(7, 24, 0), 0.0, Vector3.ZERO]]},
	"invocar": {"fire": 0.48, "chain": 0.76, "keys": [
		[0.16, Vector3(-0.54, 0.36, 0.30), Vector3(-0.30, 0.92, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(-6, -8, -5), 0.0, Vector3(0, 0, -0.03)],
		[0.36, Vector3(-0.28, 0.76, 0.20), Vector3(0.02, 0.86, -0.50), Vector3(0.0, 0.50, 0.86), Vector3(-15, 0, 0), 0.0, Vector3(0, 0.02, -0.04)],
		[0.48, Vector3(-0.15, -0.06, 1.54), Vector3(-0.05, -0.02, 1), Vector3(0.70, -0.71, 0.0), Vector3(20, 44, 0), 1.5, Vector3(0, -0.04, 0.04)],
		[0.60, Vector3(-0.12, -0.52, 1.30), Vector3(0.02, -0.52, 0.85), Vector3(0.60, -0.67, -0.42), Vector3(28, 49, 0), 1.6, Vector3(0, -0.06, 0.05)],
		[0.78, Vector3(-0.12, -0.52, 1.28), Vector3(0.02, -0.48, 0.88), Vector3(0.60, -0.68, -0.40), Vector3(27, 47, 0), 1.5, Vector3(0, -0.05, 0.05)],
		[1.12, Vector3(-0.27, -0.27, 0.80), Vector3(0.10, 0.40, 0.91), Vector3(0.45, -0.82, 0.32), Vector3(7, 24, 0), 0.0, Vector3.ZERO]]},
	"alzar": {"fire": 0.30, "chain": 0.52, "keys": [
		[0.12, Vector3(-0.44, -0.10, 0.62), Vector3(-0.08, 0.66, 0.75), Vector3(0.0, -0.75, 0.66), Vector3(6, 10, 0), 0.0, Vector3(0, -0.03, 0)],
		[0.30, Vector3(-0.34, 0.74, 0.52), Vector3(0.04, 0.96, 0.28), Vector3(0.0, -0.28, 0.96), Vector3(-9, 12, 0), 0.0, Vector3(0, 0.01, 0)],
		[0.50, Vector3(-0.34, 0.77, 0.50), Vector3(0.05, 0.98, 0.18), Vector3(0.0, -0.18, 0.98), Vector3(-10, 14, 0), 0.0, Vector3(0, 0.01, 0)],
		[0.88, Vector3(-0.27, -0.27, 0.80), Vector3(0.10, 0.40, 0.91), Vector3(0.45, -0.82, 0.32), Vector3(7, 24, 0), 0.0, Vector3.ZERO]]},
}

const FEMININE := {
	"duelo": {"hold": true, "keys": [
		[0.30, Vector3(-0.20, -0.08, 0.84), Vector3(0.10, 0.70, 0.71), Vector3(-0.10, -0.71, 0.70), Vector3(-4, 44, 3), 0.0, Vector3(0.02, 0, 0)]]},
	"hechizo1": {"fire": 0.17, "chain": 0.31, "keys": [
		[0.08, Vector3(-0.40, 0.24, 0.64), Vector3(-0.30, 0.94, 0.05), Vector3(0.0, -0.05, 1.0), Vector3(-7, 28, -4), 0.0, Vector3(-0.01, 0, 0)],
		[0.17, Vector3(-0.17, 0.1, 1.32), Vector3(-0.08, 0.02, 1), Vector3(0.70, -0.71, 0.0), Vector3(-1, 48, 4), 0.6, Vector3(0.02, 0, 0.01)],
		[0.26, Vector3(-0.1, 0.03, 1.32), Vector3(0.26, -0.16, 0.95), Vector3(0.45, -0.89, 0), Vector3(0, 52, 5), 0.7, Vector3(0.03, 0, 0.01)],
		[0.40, Vector3(-0.12, 0.12, 1.04), Vector3(0.14, 0.72, 0.68), Vector3(-0.15, -0.68, 0.72), Vector3(-5, 50, 5), 0.4, Vector3(0.03, 0, 0)],
		[0.56, Vector3(-0.20, -0.08, 0.84), Vector3(0.10, 0.70, 0.71), Vector3(-0.10, -0.71, 0.70), Vector3(-4, 44, 3), 0.0, Vector3(0.02, 0, 0)]]},
	"hechizo2": {"fire": 0.17, "chain": 0.31, "keys": [
		[0.08, Vector3(0.16, 0.14, 0.70), Vector3(0.60, 0.80, 0.05), Vector3(0.20, -0.20, 0.96), Vector3(-3, 60, 6), 0.0, Vector3(0.03, 0, 0)],
		[0.17, Vector3(-0.19, 0.12, 1.3), Vector3(-0.03, 0.08, 1.0), Vector3(0.70, -0.71, 0.0), Vector3(-2, 42, -1), 0.6, Vector3(0, 0, 0.01)],
		[0.27, Vector3(-0.52, 0.17, 1.12), Vector3(-0.60, 0.30, 0.74), Vector3(0.40, -0.88, 0.20), Vector3(-5, 30, -6), 0.6, Vector3(-0.02, 0, 0)],
		[0.40, Vector3(-0.42, 0.22, 0.90), Vector3(-0.40, 0.80, 0.45), Vector3(0.10, -0.45, 0.88), Vector3(-7, 32, -5), 0.3, Vector3(-0.02, 0, 0)],
		[0.56, Vector3(-0.20, -0.08, 0.84), Vector3(0.10, 0.70, 0.71), Vector3(-0.10, -0.71, 0.70), Vector3(-4, 44, 3), 0.0, Vector3(0.02, 0, 0)]]},
	"hechizo3": {"fire": 0.17, "chain": 0.31, "keys": [
		[0.08, Vector3(-0.34, -0.42, 0.66), Vector3(0.10, -0.40, 0.91), Vector3(-0.05, -0.91, -0.40), Vector3(3, 34, -5), 0.0, Vector3(-0.02, -0.01, 0)],
		[0.17, Vector3(-0.17, 0.1, 1.32), Vector3(-0.03, 0.02, 1.0), Vector3(0.70, -0.71, 0.0), Vector3(-4, 48, 3), 0.6, Vector3(0.01, 0, 0.01)],
		[0.28, Vector3(-0.17, 0.54, 1.06), Vector3(-0.06, 0.95, 0.30), Vector3(0.0, -0.30, 0.95), Vector3(-10, 50, 6), 0.6, Vector3(0.03, 0.01, 0)],
		[0.58, Vector3(-0.20, -0.08, 0.84), Vector3(0.10, 0.70, 0.71), Vector3(-0.10, -0.71, 0.70), Vector3(-4, 44, 3), 0.0, Vector3(0.02, 0, 0)]]},
	"hechizo4": {"fire": 0.25, "chain": 0.48, "keys": [
		[0.08, Vector3(-0.40, 0.48, 0.50), Vector3(-0.55, 0.82, 0.15), Vector3(0.0, -0.10, 1.0), Vector3(-6, 20, -6), 0.0, Vector3(-0.02, 0, 0)],
		[0.16, Vector3(-0.16, 0.74, 0.44), Vector3(0.50, 0.76, -0.42), Vector3(0.1, 0.45, 0.88), Vector3(-10, 30, 7), 0.2, Vector3(0.02, 0.01, 0)],
		[0.25, Vector3(-0.15, 0.12, 1.38), Vector3(-0.06, 0.02, 1), Vector3(0.70, -0.71, 0.0), Vector3(2, 54, 2), 0.9, Vector3(0.02, 0, 0.01)],
		[0.36, Vector3(-0.1, 0, 1.36), Vector3(0.26, -0.26, 0.93), Vector3(0.45, -0.89, 0), Vector3(3, 58, 5), 1.0, Vector3(0.03, 0, 0.01)],
		[0.54, Vector3(-0.13, 0.14, 1.04), Vector3(0.08, 0.76, 0.64), Vector3(-0.10, -0.64, 0.76), Vector3(-6, 52, 5), 0.5, Vector3(0.03, 0, 0)],
		[0.80, Vector3(-0.20, -0.08, 0.84), Vector3(0.10, 0.70, 0.71), Vector3(-0.10, -0.71, 0.70), Vector3(-4, 44, 3), 0.0, Vector3(0.02, 0, 0)]]},
	"cargar": {"hold": true, "keys": [
		[0.10, Vector3(-0.34, 0.22, 0.62), Vector3(-0.05, 0.90, 0.43), Vector3(0.0, -0.43, 0.90), Vector3(-4, 28, 0), 0.0, Vector3.ZERO],
		[0.42, Vector3(-0.46, 0.70, 0.32), Vector3(0.38, 0.88, 0.20), Vector3(0.10, -0.25, 0.96), Vector3(-9, -6, -6), 0.0, Vector3(-0.03, 0.01, 0)]]},
	"lanzar": {"fire": 0.16, "chain": 0.46, "keys": [
		[0.08, Vector3(-0.28, 0.72, 0.54), Vector3(-0.05, 0.94, 0.33), Vector3(0.0, -0.33, 0.94), Vector3(-7, 16, -3), 0.4, Vector3(-0.01, 0.01, 0)],
		[0.16, Vector3(-0.14, 0.12, 1.42), Vector3(-0.06, 0.02, 1), Vector3(0.70, -0.71, 0.0), Vector3(3, 50, 2), 1.1, Vector3(0.02, 0, 0.02)],
		[0.34, Vector3(-0.11, 0.06, 1.42), Vector3(0.08, 0.04, 1), Vector3(0.70, -0.71, 0.0), Vector3(1, 58, 5), 1.2, Vector3(0.03, 0, 0.02)],
		[0.54, Vector3(-0.13, 0.14, 1.08), Vector3(0.08, 0.68, 0.73), Vector3(-0.10, -0.73, 0.68), Vector3(-5, 54, 5), 0.6, Vector3(0.03, 0, 0)],
		[0.84, Vector3(-0.20, -0.08, 0.84), Vector3(0.10, 0.70, 0.71), Vector3(-0.10, -0.71, 0.70), Vector3(-4, 44, 3), 0.0, Vector3(0.02, 0, 0)]]},
	"invocar": {"fire": 0.48, "chain": 0.76, "keys": [
		[0.16, Vector3(-0.40, 0.48, 0.50), Vector3(-0.55, 0.82, 0.15), Vector3(0.0, -0.10, 1.0), Vector3(-6, 20, -6), 0.0, Vector3(-0.02, 0, 0)],
		[0.36, Vector3(-0.20, 0.78, 0.44), Vector3(0.36, 0.88, -0.30), Vector3(0.1, 0.32, 0.93), Vector3(-10, 30, 7), 0.2, Vector3(0.02, 0.01, 0)],
		[0.48, Vector3(-0.15, 0.12, 1.38), Vector3(-0.06, 0.02, 1), Vector3(0.70, -0.71, 0.0), Vector3(2, 54, 2), 0.9, Vector3(0.02, 0, 0.01)],
		[0.60, Vector3(-0.1, 0, 1.36), Vector3(0.26, -0.26, 0.93), Vector3(0.45, -0.89, 0), Vector3(3, 58, 5), 1.0, Vector3(0.03, 0, 0.01)],
		[0.84, Vector3(-0.13, 0.14, 1.04), Vector3(0.08, 0.76, 0.64), Vector3(-0.10, -0.64, 0.76), Vector3(-6, 52, 5), 0.5, Vector3(0.03, 0, 0)],
		[1.12, Vector3(-0.20, -0.08, 0.84), Vector3(0.10, 0.70, 0.71), Vector3(-0.10, -0.71, 0.70), Vector3(-4, 44, 3), 0.0, Vector3(0.02, 0, 0)]]},
	"alzar": {"fire": 0.30, "chain": 0.52, "keys": [
		[0.12, Vector3(-0.32, 0.10, 0.74), Vector3(-0.10, 0.86, 0.50), Vector3(0.0, -0.50, 0.86), Vector3(-3, 34, -2), 0.0, Vector3.ZERO],
		[0.30, Vector3(-0.30, 0.78, 0.46), Vector3(0.18, 0.96, 0.20), Vector3(0.05, -0.20, 0.98), Vector3(-10, 22, -5), 0.0, Vector3(-0.02, 0.01, 0)],
		[0.50, Vector3(-0.26, 0.80, 0.44), Vector3(0.26, 0.95, 0.14), Vector3(0.05, -0.16, 0.98), Vector3(-11, 26, -4), 0.0, Vector3(-0.01, 0.01, 0)],
		[0.88, Vector3(-0.20, -0.08, 0.84), Vector3(0.10, 0.70, 0.71), Vector3(-0.10, -0.71, 0.70), Vector3(-4, 44, 3), 0.0, Vector3(0.02, 0, 0)]]},
}

## Cómo lo hace cada complexión:
## - «moves»: los movimientos.
## - «free»: dónde va la mano izquierda en cada uno, y desde qué segundo (en largos de brazo desde el medio de los
##   hombros). «free_rate»: rapidez con la que va de un sitio a otro; se pasa un poco y vuelve.
## - «elbow» y «free_elbow»: hacia dónde van los codos, el de la varita y el otro.
##   «elbows», los movimientos en los que el de la varita va a otro lado: nunca en la misma línea que el brazo, que el codo
##   se voltea.
## - «free_ride»: 1 si «free» se cuenta desde el pecho (la mano va con él al girar), 0 si desde el cuerpo sin girar.
## - «hand» y «free_hand»: posturas de HeroGestures.HANDS, la de la varita y la de la otra; «free_hands», las que cambian.
## - «circle»: cargando, la punta hace círculos (radianes y vueltas por segundo).
## - «alive»: en guardia y cargando no se queda quieto: lo que se mece el tronco (grados: hacia delante, girado, ladeado),
##   lo que flota la varita detrás de él («alive_hand», largos de brazo) y las veces por segundo («alive_rate»).
## - «body»: las piernas y la cadera, en lugar de las constantes de HeroStride con el mismo nombre.
const STYLES := {
	"masculino": {"moves": MASCULINE,
		"free": {
			"duelo": [[0.0, Vector3(0.30, -0.12, 0.60)]],
			"hechizo1": [[0.0, Vector3(0.30, -0.06, 0.70)], [0.09, Vector3(0.34, -0.16, 0.56)]],
			"hechizo2": [[0.0, Vector3(0.46, -0.30, 0.50)], [0.09, Vector3(0.40, -0.18, 0.56)]],
			"hechizo3": [[0.0, Vector3(0.30, -0.04, 0.68)], [0.09, Vector3(0.34, -0.16, 0.56)]],
			"hechizo4": [[0.0, Vector3(0.32, 0.08, 0.72)], [0.17, Vector3(0.42, -0.28, 0.54)]],
			"cargar": [[0.0, Vector3(0.30, -0.12, 0.60)], [0.16, Vector3(0.80, -0.04, 0.60)]],
			"lanzar": [[0.0, Vector3(0.42, -0.24, 0.54)]],
			"invocar": [[0.0, Vector3(0.44, 0.10, 0.70)], [0.38, Vector3(0.42, -0.28, 0.54)]],
			"alzar": [[0.0, Vector3(0.50, -0.20, 0.52)], [0.14, Vector3(0.80, -0.10, 0.46)]],
		},
		"free_rate": 12.0, "elbow": Vector3(-0.85, -0.55, -0.25), "free_elbow": Vector3(0.55, -0.85, -0.20),
		"elbows": {"cargar": Vector3(-0.35, -0.85, -0.60), "hechizo2": Vector3(-0.45, -0.90, 0.10)},
		"free_ride": 1.0,
		"hand": "varita_firme", "free_hand": "punio", "free_hands": {"cargar": "abierta"},
		"circle": Vector2(0.05, 0.8), "alive": Vector3(2.0, 3.5, 1.2), "alive_hand": 0.022, "alive_rate": 0.55,
		"body": {"stance": Vector2(0.075, 0.20), "width": 0.125, "crouch": Vector2(0.065, 0.080), "lunge": Vector2(0.17, 0.095),
			"sway": 0.016, "roll": 1.8, "heel": 0.0, "kick": 0.65}},
	"femenino": {"moves": FEMININE,
		"free": {
			"duelo": [[0.0, Vector3(0.74, -0.62, -0.20)]],
			"hechizo1": [[0.0, Vector3(0.56, -0.40, 0.24)], [0.09, Vector3(0.98, -0.14, -0.50)]],
			"hechizo2": [[0.0, Vector3(0.50, -0.30, 0.40)], [0.09, Vector3(1.02, -0.20, -0.30)]],
			"hechizo3": [[0.0, Vector3(0.74, 0.04, -0.20)], [0.09, Vector3(0.86, -0.52, -0.44)]],
			"hechizo4": [[0.0, Vector3(0.66, -0.20, 0.36)], [0.17, Vector3(0.98, 0.12, -0.54)]],
			"cargar": [[0.0, Vector3(0.34, -0.04, 0.88)]],
			"lanzar": [[0.0, Vector3(0.98, 0.08, -0.58)]],
			"invocar": [[0.0, Vector3(0.66, 0.10, 0.40)], [0.38, Vector3(0.98, 0.12, -0.54)]],
			"alzar": [[0.0, Vector3(0.60, -0.30, 0.30)], [0.14, Vector3(0.96, 0.06, -0.10)]],
		},
		"free_rate": 10.0, "elbow": Vector3(-0.60, -0.90, -0.20), "free_elbow": Vector3(0.35, -0.85, -0.45),
		"elbows": {}, "free_ride": 0.0,
		"hand": "varita_fina", "free_hand": "delicada", "free_hands": {},
		"circle": Vector2(0.12, 1.0), "alive": Vector3(1.6, 4.0, 3.2), "alive_hand": 0.034, "alive_rate": 0.42,
		"body": {"stance": Vector2(-0.015, 0.11), "width": 0.055, "crouch": Vector2(0.004, 0.050), "stretch": 0.97, "lunge": Vector2(0.11, 0.075),
			"sway": 0.028, "roll": 4.2, "heel": 26.0, "kick": 0.25}},
}
## Lo que se mueve la mano izquierda con el paso (largos de brazo por cada metro entre los pies).
const FREE_SWING := 0.35
## Segundos que se queda en guardia tras el último hechizo.
const READY := 2.6


## Dónde va la mano izquierda en ese segundo del movimiento.
static func free_at(style: Dictionary, move: String, time: float) -> Vector3:
	var at := Vector3.ZERO
	for place: Array in style["free"][move]:
		if time >= place[0]:
			at = place[1]
	return at
