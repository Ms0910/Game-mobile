class_name HeroCombat
extends SkeletonModifier3D
## Ataques del protagonista adulto, hechos por código. Va entre HeroPose y HeroGestures: gira el tronco, planta
## los pies y lleva las manos con cinemática inversa. Lo que se anima es el arma: cada movimiento de MOVES dice por
## dónde pasa la empuñadura y hacia dónde apunta, y las manos la siguen. No sabe de daño ni de objetivos: eso es de
## FighterCombat, que pide movimientos (play) y mira `cutting` y la señal `fired`.
##
## Para cambiar un movimiento por un clip de Mixamo basta con reproducirlo en AdultModel y no llamar aquí a play:
## `fired` y `cutting` son los momentos que hay que respetar.
##
## Espacio del esqueleto: arriba +Y, delante +Z, la izquierda del personaje +X.

## El disparo sale: la flecha o el hechizo.
signal fired
## La mano ha llegado al arma en la espalda, para cogerla o para dejarla.
signal grabbed
## Se ha acabado un movimiento (no los que se mantienen).
signal finished(move: String)

## Movimientos. «keys»: [segundo, empuñadura (en largos de brazo desde el medio de los hombros), hacia dónde apunta
## el arma, hacia dónde van los nudillos (el filo; CUT, hacia donde corta), giro del tronco (grados: inclinado hacia
## delante, girado a la izquierda, ladeado), paso del pie izquierdo (0 a 1; menos de 0, atrás), cadera (m: a la
## izquierda, arriba, adelante)]. «axis»: eje alrededor del que gira la hoja en un tajo. «cut»: cuándo corta. «fire»:
## cuándo sale el disparo. «chain»: desde cuándo se puede encadenar otro. «hold»: se queda en la última clave.
## Los de la varita están en WandMoves.
##
## Los tajos son los de un guerrero con mandoble: se cargan atrás con todo el cuerpo, la cadera y el tronco arrancan
## antes que las manos, la hoja pasa muy rápido por delante y sigue hasta detrás. Cada uno acaba donde se carga el
## siguiente. El revés (tajo2) corta con el otro filo, sin darle la vuelta a la espada en las manos: por eso los dos
## primeros giran sobre ejes parecidos. Las muñecas mandan: si se cambia una clave, comprobar que la hoja llega a donde
## dice (tests/sword_test.gd).
const CUT := Vector3.ZERO
const MOVES := {
	"guardia": {"hold": true, "keys": [
		[0.26, Vector3(-0.21, -0.50, 0.60), Vector3(0.20, 0.80, 0.57), Vector3(0.10, -0.60, 0.80), Vector3(2, -30, 0), 0.0, Vector3(0, 0, 0)]]},
	"tajo1": {"cut": [0.19, 0.32], "chain": 0.46, "axis": Vector3(0.50, 0.87, 0.0), "keys": [
		[0.13, Vector3(-0.58, 0.36, 0.0), Vector3(-0.24, 0.64, -0.72), CUT, Vector3(-7, -66, -14), -0.3, Vector3(-0.06, 0.03, -0.11)],
		[0.195, Vector3(-0.6, 0.24, 0.38), Vector3(-0.6, 0.62, -0.48), CUT, Vector3(0, -30, -6), 0.8, Vector3(-0.01, 0.0, 0.03)],
		[0.26, Vector3(0.02, -0.16, 1.0), Vector3(-0.32, 0.26, 0.91), CUT, Vector3(8, 14, 4), 1.2, Vector3(0.03, -0.03, 0.15)],
		[0.283, Vector3(0.3, -0.28, 0.9), Vector3(0.25, 0.0, 0.97), CUT, Vector3(13, 30, 6), 1.3, Vector3(0.04, -0.04, 0.17)],
		[0.312, Vector3(0.52, -0.32, 0.68), Vector3(0.69, -0.14, 0.7), CUT, Vector3(14, 46, 8), 1.3, Vector3(0.05, -0.05, 0.17)],
		[0.4, Vector3(0.6, -0.24, 0.36), Vector3(0.99, 0.06, 0.1), CUT, Vector3(10, 70, 11), 1.25, Vector3(0.07, -0.04, 0.15)],
		[0.5, Vector3(0.6, -0.25, 0.33), Vector3(0.99, 0.05, 0.07), CUT, Vector3(9, 72, 10), 1.1, Vector3(0.07, -0.03, 0.1)],
		[0.86, Vector3(-0.21, -0.50, 0.60), Vector3(0.20, 0.80, 0.57), Vector3(0.10, -0.60, 0.80), Vector3(2, -30, 0), 0.0, Vector3(0, 0, 0)]]},
	"tajo2": {"cut": [0.16, 0.29], "chain": 0.46, "axis": Vector3(0.30, 0.95, 0.0), "keys": [
		[0.08, Vector3(0.6, -0.26, 0.28), Vector3(0.99, 0.0, 0.02), CUT, Vector3(9, 72, 9), 0.6, Vector3(0.08, -0.03, -0.02)],
		[0.165, Vector3(0.54, -0.24, 0.46), Vector3(0.86, -0.18, 0.46), CUT, Vector3(9, 46, 5), 1.0, Vector3(0.04, -0.04, 0.07)],
		[0.22, Vector3(0.08, -0.18, 1.02), Vector3(0.08, 0.05, 1.0), CUT, Vector3(7, -8, -2), 1.2, Vector3(0.0, -0.05, 0.16)],
		[0.265, Vector3(-0.52, 0.06, 0.74), Vector3(-0.8, 0.28, 0.52), CUT, Vector3(3, -42, -8), 1.2, Vector3(-0.04, -0.03, 0.16)],
		[0.315, Vector3(-0.72, 0.18, 0.46), Vector3(-0.8, 0.6, 0.04), CUT, Vector3(-2, -60, -12), 1.05, Vector3(-0.07, 0.0, 0.13)],
		[0.39, Vector3(-0.62, 0.3, 0.18), Vector3(-0.5, 0.64, -0.56), CUT, Vector3(-6, -68, -14), 0.8, Vector3(-0.09, 0.02, 0.06)],
		[0.5, Vector3(-0.58, 0.32, 0.12), Vector3(-0.4, 0.66, -0.63), CUT, Vector3(-6, -66, -12), 0.6, Vector3(-0.09, 0.02, 0.02)],
		[0.86, Vector3(-0.21, -0.50, 0.60), Vector3(0.20, 0.80, 0.57), Vector3(0.10, -0.60, 0.80), Vector3(2, -30, 0), 0.0, Vector3(0, 0, 0)]]},
	"tajo3": {"cut": [0.27, 0.38], "chain": 0.62, "axis": Vector3(1, 0, 0), "keys": [
		[0.12, Vector3(-0.26, 0.66, 0.12), Vector3(-0.2, 0.68, -0.7), CUT, Vector3(-12, -32, -8), -0.4, Vector3(-0.04, 0.04, -0.1)],
		[0.22, Vector3(-0.06, 0.9, 0.06), Vector3(-0.05, 0.4, -0.91), CUT, Vector3(-22, -12, -2), -0.1, Vector3(0.0, 0.06, -0.11)],
		[0.29, Vector3(0.06, 0.68, 0.64), Vector3(-0.05, 0.97, -0.22), CUT, Vector3(-8, -4, 0), 1.0, Vector3(0.0, 0.03, 0.06)],
		[0.33, Vector3(-0.05, 0.1, 1.08), Vector3(0.0, 0.82, 0.57), CUT, Vector3(10, 2, 1), 1.5, Vector3(0.0, -0.03, 0.17)],
		[0.37, Vector3(-0.08, -0.36, 1.02), Vector3(0.02, 0.06, 1.0), CUT, Vector3(19, 4, 2), 1.7, Vector3(0.0, -0.07, 0.2)],
		[0.45, Vector3(-0.09, -0.44, 0.94), Vector3(0.02, -0.07, 1.0), CUT, Vector3(21, 4, 2), 1.65, Vector3(0.0, -0.08, 0.19)],
		[0.62, Vector3(-0.1, -0.43, 0.88), Vector3(0.02, -0.02, 1.0), CUT, Vector3(16, 0, 0), 1.35, Vector3(0.0, -0.06, 0.14)],
		[1.0, Vector3(-0.21, -0.50, 0.60), Vector3(0.20, 0.80, 0.57), Vector3(0.10, -0.60, 0.80), Vector3(2, -30, 0), 0.0, Vector3(0, 0, 0)]]},
	"molinete": {"chain": 0.0, "axis": Vector3(1, 0, 0), "keys": [
		[0.12, Vector3(-0.66, -0.20, 0.62), Vector3(-0.10, 0.80, 0.60), CUT, Vector3(2, -24, -3), 0.6, Vector3(-0.02, 0.0, 0.05)],
		[0.36, Vector3(-0.70, -0.12, 0.52), Vector3(-0.10, 0.92, 0.38), CUT, Vector3(0, -36, -4), 0.2, Vector3(-0.03, 0.01, 0.0)],
		[0.68, Vector3(-0.21, -0.50, 0.60), Vector3(0.20, 0.80, 0.57), Vector3(0.10, -0.60, 0.80), Vector3(2, -30, 0), 0.0, Vector3(0, 0, 0)]]},
	"tensar": {"hold": true, "keys": [
		[0.22, Vector3(0.20, -0.10, 1.05), Vector3(0.10, 1.0, 0.05), Vector3(0.0, 0.0, 1.0), Vector3(1, -52, 0), 0.3, Vector3.ZERO],
		[0.50, Vector3(0.0, 0.18, 1.30), Vector3(-0.08, 1.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(-2, -72, 0), 0.5, Vector3.ZERO],
		[0.86, Vector3(0.0, 0.18, 1.30), Vector3(-0.08, 1.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(-4, -80, 0), 0.55, Vector3.ZERO]]},
	"soltar": {"fire": 0.0, "chain": 0.42, "keys": [
		[0.09, Vector3(0.0, 0.18, 1.30), Vector3(-0.08, 1.0, 0.06), Vector3(0.0, 0.0, 1.0), Vector3(-5, -85, 0), 0.55, Vector3.ZERO],
		[0.38, Vector3(0.0, 0.14, 1.28), Vector3(-0.08, 0.95, 0.20), Vector3(0.0, -0.20, 1.0), Vector3(-3, -80, 0), 0.5, Vector3.ZERO],
		[0.86, Vector3(0.40, -0.62, 0.62), Vector3(0.0, 0.70, 0.70), Vector3(0.0, -0.70, 0.70), Vector3(2, -18, 0), 0.0, Vector3.ZERO]]},
}
## El molinete: al acabar el combo sin seguir atacando, hace girar la espada con una mano. Cuándo sale en el último tajo (s),
## entre qué segundos da la vuelta, cuándo suelta y vuelve a coger el mango la izquierda, y alrededor de qué gira la hoja.
const WHIRL_FROM := 0.70
const WHIRL := Vector2(0.05, 0.47)
const WHIRL_LET := Vector2(0.0, 0.09)
const WHIRL_TAKE := Vector2(0.44, 0.60)
const WHIRL_AXIS := Vector3(0.97, -0.25, 0.0)
## Si lo corta otro movimiento, lo que acelera y lo que frena para acabar la vuelta cuanto antes (vueltas/s²).
const WHIRL_RUSH := Vector2(42.0, 38.0)
## Mano que lleva cada arma y mano que ayuda (la otra).
const MAIN := {"espada": "Right", "varita": "Right", "arco": "Left"}
## Corriendo con la espada en la mano: en alto junto al hombro derecho, lista para el tajo y sin apoyarla en él.
const GUARD_RUN := [0.0, Vector3(-0.32, -0.40, 0.52), Vector3(-0.22, 0.96, 0.10), Vector3(-0.10, -0.12, 0.96), Vector3(2, -10, 0), 0.0, Vector3.ZERO]
## Corriendo, lo que se mueven con cada paso las manos (largos de brazo: de lado y atrás, por lo que se abren las piernas;
## arriba, por cada metro que bota la cadera), la hoja (radianes, igual) y el pecho (grados), y la rapidez con la que siguen.
const RUN_HANDS := Vector3(0.10, 1.0, -0.07)
const RUN_BLADE := Vector2(0.14, 1.6)
const RUN_CHEST := 16.0
const RUN_RATE := 16.0
## Codos con la espada: rapidez con la que cambian de lado y lo más deprisa que giran (grados por segundo).
const SWIVEL := Vector2(20.0, 900.0)
## Lo que tarda en volver a la guardia al acabar un tajo y al dejarlo a medias para echar a andar (s).
const READY := Vector2(0.26, 0.42)
## Lo más deprisa que la hoja va a donde se carga un tajo (grados por segundo): si está lejos, tarda algo más en salir.
const LOAD_RATE := 700.0
## Vaivén en guardia, al respirar: cuánto suben las manos (largos de brazo), cuánto baja la cadera (m) y su ritmo.
const SWAY := Vector2(0.030, 0.012)
const SWAY_RATE := 0.62
## Y a la mitad de ese ritmo, el peso pasa de un pie al otro: tronco (grados: adelante, giro, ladeo), cadera (m), manos
## (largos de brazo) y punta (radianes).
const SHIFT := Vector3(1.5, 6.0, 3.0)
const SHIFT_HIPS := 0.016
const SHIFT_HANDS := 0.028
const SHIFT_BLADE := 0.025
## Dónde va la mano izquierda en la espada, por debajo de la derecha (m).
const SECOND_HAND := 0.165
## Arco: de la empuñadura a la cuerda y lo que sube la flecha sobre la mano (m).
const STRING := 0.1525
const REST := 0.03
## Dónde se lleva la cuerda, desde el hueso de la cabeza (en largos de brazo): junto a la mandíbula, sin tapar la cara.
const ANCHOR := Vector3(-0.20, -0.13, -0.03)
## Cuándo empieza a tensar y cuánto tarda (s), y cuándo sube el arco hasta su sitio.
const DRAW := Vector2(0.20, 0.62)
const RAISE := Vector2(0.04, 0.38)
## Lo que se va atrás la mano al soltar (en largos de brazo).
const FOLLOW := 0.20
## Lo más que se dobla la muñeca y lo que gira el antebrazo, en grados.
const WRIST_SWING := 62.0
const WRIST_TWIST := 115.0
## Segundos que tarda en llegar la mano al arma de la espalda.
const GRAB := 0.17
## Rapidez con la que los brazos dejan los clips y vuelven a ellos.
const FADE_IN := 9.0
const FADE_OUT := 5.0
## En guardia con la espada, se anda con pasos y no con los clips hasta esta velocidad (m/s), si no es de frente (grados).
const STRAFE := Vector2(2.6, 35.0)
## Con la espada y la varita: parte del giro del tronco que deshace la cabeza, para no perder de vista al enemigo. Con la
## espada, también parte de lo que se ladea y más de lo que se agacha.
const HEAD_STAY := Vector2(0.55, 0.80)
const HEAD_LEVEL := 0.6
const HEAD_UP := 0.78
## Lo que acompaña la clavícula al brazo, y como mucho (grados).
const SHRUG := Vector2(0.35, 24.0)
## Lo que puede rodar cada mano alrededor del mango para no forzar la muñeca (grados): la derecha, poco, que lleva el
## filo; la izquierda, mucho más. Y desde cuánto cuesta doblar la muñeca y girar el antebrazo.
const SPIN := Vector2(40.0, 100.0)
const SPIN_STEP := 10.0
const EASY := Vector2(30.0, 75.0)
## La varita es redonda: la mano la coge por donde le venga mejor a la muñeca, dándole la vuelta entera si hace falta. Lo
## que cuesta apartarse de los nudillos que pide la clave, y la rapidez con la que rueda.
const WAND_SPIN := 180.0
const WAND_SPIN_COST := 0.012
const WAND_SPIN_RATE := 18.0
## El antebrazo derecho gira mucho hacia fuera (+, palma arriba) y casi nada hacia dentro: medio y lo que se aparta de él
## cómodo y como mucho (grados). Sin esto, la muñeca salta de un tope al otro al pasar por detrás.
const WAND_TWIST := Vector3(42.0, 55.0, 95.0)
## Rapidez con la que cambia de sitio el codo de la varita, y con la que el brazo deja de ir con el pecho al lanzar.
const ELBOW_RATE := 20.0
const RIDE_RATE := 14.0
## Mientras el brazo va con el pecho: parte de ese giro que hace la varita (el resto lo absorbe la muñeca, que la punta
## no barra de lado a lado con cada paso) y parte de LOOSE_STEP que queda.
const RIDE_WAND := 0.3
const RIDE_STEP := 0.6
## Con la varita, lo más cerca que está una muñeca de su hombro (largos de brazo): más cerca, el codo se pliega más de lo
## que puede y da un tirón.
const FOLD := 0.36
## Con la varita el tronco va suelto: cada vértebra es un muelle que persigue el giro del movimiento, de la cintura (la más
## rápida) al pecho, que llega el último. Rapidez de cada una (rad/s) y freno (1 = sin pasarse).
const LOOSE := [62.0, 44.0, 32.0]
const LOOSE_DAMP := 0.58
## Lo que gira el pecho en contra de la cadera con cada paso (grados por cada metro entre los pies).
const LOOSE_STEP := 26.0
## Con la espada, el tajo sube por el cuerpo: la cadera arranca, y la siguen la cintura, el pecho, las manos y la hoja. Lo
## que se adelantan (s) la cadera y cada vértebra, de la cintura al pecho; la rapidez del muelle de cada una (rad/s) y su
## freno: el pecho se pasa un poco y vuelve.
const COIL_HIPS := 0.055
const COIL_LEAD := [0.053, 0.042, 0.030]
const COIL := [46.0, 38.0, 30.0]
const COIL_DAMP := 0.72
## Parte de lo que se ladea el tronco que hace la cadera al revés: así la espalda hace curva y no es una tabla.
const COIL_HIP_TILT := 0.25
## Parte de lo que el pecho se adelanta o se retrasa en la que lo acompañan las manos: sin ella, las muñecas se fuerzan.
const COIL_RIDE := 0.6
## Al atacar andando, lo que gira el pecho en contra de la cadera (como LOOSE_STEP).
const COIL_STEP := 13.0
## La cabeza también es un muelle: no pierde de vista al enemigo, pero llega un poco tarde.
const WATCH := Vector2(27.0, 0.62)
## Freno de la mano libre, que también se pasa un poco.
const FREE_DAMP := 0.6

## Lo pone AdultModel: arma, cómo se coge en cada mano (en el hueso) y dónde está a la espalda (en el esqueleto).
var kind := ""
var holds := {}
var back_place := Transform3D.IDENTITY
## Postura de HeroGestures.HANDS que rodea el mango de la espada con las manos de este cuerpo.
var sword_hand := "mango"
## Cómo maneja la varita este cuerpo (WandMoves.STYLES, por complexión).
var wand: Dictionary = WandMoves.STYLES["masculino"]
## Arma en la mano. La varita siempre lo está.
var drawn := false
## 1 quieto, 0 en marcha.
var idle := 1.0
## Inclinación con la que se apunta, en radianes (+ hacia arriba).
var aim_pitch := 0.0
## La hoja está cortando.
var cutting := false
## Ritmo de los movimientos, y el de preparar un tajo antes de que corte (1 = normal).
var tempo := 1.0
var windup := 1.0
## 0 a 1: cuerda tensada, y dónde está la flecha en ella (respecto a la empuñadura; X hacia el blanco).
var pull := 0.0
var nock := Vector3(-STRING, REST, 0)
var _loosed := 0.0
## Piernas, cadera y tronco al atacar.
var stride := HeroStride.new()
## Arco: lo que está en alto, lo que cabecea y lo que lleva la mano a la cuerda (cuánto, dónde respecto a _middle y
## cuánto se echa atrás su hombro). Los «_was» son los de cuando empezó el movimiento, para seguir desde ahí.
var _raised := 0.0
var _nod := 0.0
var _string_on := 0.0
var _string_at := Vector3.ZERO
var _open := 0.0
## Cuánto sigue el arma la altura del blanco, y dónde va la mano que no lleva la varita.
var _aimed := 0.0
var _free := Vector3.ZERO
var _free_speed := Vector3.ZERO
## Varita: velocidad de cada vértebra de stride.chain (grados por segundo).
var _chain_speed := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
## Espada: el giro del tronco que la cabeza está deshaciendo (grados), y su velocidad.
var _watch := Vector3.ZERO
var _watch_speed := Vector3.ZERO
## Hacia dónde va el codo de la varita, y cuánto va el brazo con lo que el pecho se mece de más (0 a 1).
var _elbow := Vector3.ZERO
var _ride := 0.0
var _raised_was := 0.0
var _nod_was := 0.0
var _string_was := 0.0
var _string_from := Vector3.ZERO

var _gestures: HeroGestures
var _bones := {}
var _move := ""
var _time := 0.0
var _fired := false
var _weight := 0.0
## Pose de ahora y la de cuando empezó el movimiento: [empuñadura, giro del arma, tronco, paso, cadera].
var _now := []
var _from := []
## Espada: la pose del fotograma anterior a _now y a _from y los segundos que las separan, para empezar cada movimiento a
## la velocidad que ya se traía.
var _last := []
var _last_step := 0.0
var _from_last := []
var _from_step := 0.0
## Segundo en el que empieza el movimiento (menos de 0 si la hoja está lejos de donde se carga), y lo que tarda la guardia.
var _start := 0.0
var _ready_in := READY.x
## Hacia dónde queda doblado cada codo con la espada.
var _elbows := {}
## Corriendo con la espada: qué pierna va delante (+ la izquierda), lo que sube y baja la cadera y su media (m).
var _stride_swing := 0.0
var _bounce := 0.0
var _hips_level := 0.0
## "": nada; "sacar" o "guardar", con su tiempo.
var _grab := ""
var _grab_time := 0.0
## Lo que ha rodado cada mano alrededor del mango (radianes).
var _spin := {"Left": 0.0, "Right": 0.0}
var _delta := 0.0
## Con las manos rodando este fotograma; si no, el arma vuelve poco a poco a su sitio en la mano.
var _rolling := false
## Molinete: la parte de la vuelta que lleva la espada (0 a 1; 1 y 0 es lo mismo) y cuánto coge el mango la izquierda.
var _whirl := 0.0
var _whirl_speed := 0.0
var _second := 1.0
var _roll := 0.0


func setup(gestures: HeroGestures) -> void:
	_gestures = gestures
	stride.gestures = gestures


## Empieza un movimiento desde la pose de ahora.
func play(move: String) -> void:
	var fresh := _weight < 0.05
	if _weight < 0.05 or _now.is_empty():
		_now = _key(_data(move)["keys"][0], _data(move).get("axis", Vector3.ZERO))
		_raised = 0.0
		_nod = 0.0
		_string_on = 0.0
		_open = 0.0
	_raised_was = _raised
	_nod_was = _nod
	_string_was = _string_on
	_string_from = _string_at
	_begin_from_now()
	if fresh:
		_from_step = 0.0
		_elbows.clear()
	_ready_in = READY.y if move == "guardia" and _move != "" else READY.x
	_start = 0.0
	if kind == "espada" and not fresh and _data(move).has("cut"):
		var first: Array = _data(move)["keys"][0]
		var far := ((_now[1] as Quaternion) * Vector3.UP).angle_to((first[2] as Vector3).normalized())
		_start = minf(float(first[0]) - rad_to_deg(far) / LOAD_RATE * windup, 0.0)
	if move == "soltar":
		_loosed = pull
	if fresh and wand["moves"].has(move):
		_free = WandMoves.free_at(wand, move, 0.0)
		_free_speed = Vector3.ZERO
		_elbow = _wand_elbow(move)
		stride.chain = []
	_move = move
	_time = _start
	_fired = false
	cutting = false


## El movimiento que empieza sale de la pose de ahora, con la velocidad que lleva.
func _begin_from_now() -> void:
	_from = _now
	_from_last = _last
	_from_step = _last_step if kind == "espada" and not _last.is_empty() else 0.0


func _data(move: String) -> Dictionary:
	return wand["moves"][move] if wand["moves"].has(move) else MOVES[move]


func move() -> String:
	return _move


func time() -> float:
	return _time


## Atacando (o preparando el ataque), no solo en guardia.
func is_busy() -> bool:
	return _grab != "" or not _move in ["", "guardia", "duelo"]


## La varita va hacia el blanco: es cuando deja estela.
func is_casting() -> bool:
	return _move in WandMoves.CASTS and _time < float(_data(_move)["fire"]) + 0.12


## Atacando: las piernas las lleva HeroStride y no los clips. En guardia con la espada, también si está quieto o anda de
## lado o hacia atrás; corriendo, los clips.
func is_striding() -> bool:
	if _move == "guardia":
		var speed := stride.travel.length()
		if speed < 0.3:
			return true
		var ahead := get_skeleton().global_basis.z
		var off := Vector2(ahead.x, ahead.z).angle_to(Vector2(stride.travel.x, stride.travel.z))
		return speed < STRAFE.x and absf(rad_to_deg(off)) > STRAFE.y
	return MOVES.has(_move) or wand["moves"].has(_move)


## En guardia y corriendo: lleva la espada en alto junto al hombro (GUARD_RUN).
func is_running() -> bool:
	return _move == "guardia" and stride.weight < 0.5 and idle < 0.5


## Se puede empezar otro ataque.
func can_chain() -> bool:
	return _grab == "" and (not is_busy() or _time >= _data(_move).get("chain", INF))


## Lleva la mano a la espalda, a por el arma o a dejarla. Avisa con `grabbed` cuando llega.
func grab(what: String) -> void:
	_grab = what
	_grab_time = 0.0
	_move = ""
	cutting = false


## Deja lo que esté haciendo, sin guardar el arma: los brazos vuelven poco a poco.
func let_go() -> void:
	_move = ""
	_grab = ""
	cutting = false
	pull = 0.0


## Deja todo como si no hubiera arma (al cambiarla).
func reset() -> void:
	_move = ""
	_grab = ""
	_now = []
	_last = []
	_last_step = 0.0
	_elbows.clear()
	_whirl = 0.0
	_second = 1.0
	_weight = 0.0
	stride.weight = 0.0
	cutting = false
	pull = 0.0


## Lo que gira la espada en la mano derecha, que ha rodado alrededor del mango o la hace girar en el molinete. Para después de los
## modificadores.
func weapon_turn() -> Basis:
	if not _rolling:
		_roll *= exp(-_delta * 14.0)
		_spin["Left"] = 0.0
		_spin["Right"] = -_roll
	var turn := Basis(Vector3.UP, _roll)
	if _whirl <= 0.0 or _whirl >= 1.0:
		return turn
	var held := (get_skeleton().get_bone_global_pose(_bones["RightHand"]).basis.orthonormalized() * (holds["Right"] as Transform3D).basis).orthonormalized()
	return held.inverse() * Basis(WHIRL_AXIS.normalized(), _whirl * TAU) * held * turn


## La espada da vueltas en la mano: deja estela, pero no corta.
func is_whirling() -> bool:
	return _move == "molinete" and _whirl > 0.0 and _whirl < 1.0


## Lleva la vuelta del molinete y la mano izquierda, que lo suelta y lo vuelve a coger.
func _twirl(delta: float) -> void:
	if _move == "molinete":
		var next := smoothstep(WHIRL.x, WHIRL.y, _time)
		_whirl_speed = maxf(next - _whirl, 0.0) / maxf(delta, 0.001)
		_whirl = next
		_second = 1.0 - smoothstep(WHIRL_LET.x, WHIRL_LET.y, _time) + smoothstep(WHIRL_TAKE.x, WHIRL_TAKE.y, _time)
		return
	if _whirl > 0.0 and _whirl < 1.0:
		_whirl_speed = minf(_whirl_speed + WHIRL_RUSH.x * delta, sqrt(2.0 * WHIRL_RUSH.y * (1.0 - _whirl)) + 0.2)
		_whirl = minf(_whirl + _whirl_speed * delta, 1.0)
	else:
		_whirl = 0.0
	_second = move_toward(_second, 1.0, delta * 9.0)


## Postura de los dedos de cada mano ("": la de siempre).
func hand_pose(side: String) -> String:
	if not drawn and _grab == "":
		return ""
	if kind == "espada":
		return sword_hand if side == MAIN[kind] or (drawn and _weight > 0.2 and _second > 0.5) else ""
	if side == MAIN.get(kind, ""):
		return wand["hand"] if kind == "varita" else "agarre"
	if kind == "arco" and _move == "tensar":
		return "cuerda"
	if kind == "arco" and _move == "soltar" and _time < 0.45:
		return "abierta"
	if kind == "varita" and _move != "":
		return wand["free_hands"].get(_move, wand["free_hand"])
	return ""


func _ready() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	for key in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftShoulder", "RightShoulder", "LeftArm", "RightArm", "LeftForeArm", "RightForeArm",
			"LeftHand", "RightHand", "LeftUpLeg", "RightUpLeg", "LeftFoot", "RightFoot"]:
		_bones[key] = skeleton.find_bone("mixamorig_" + key)
	stride.setup(skeleton)


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or _bones.is_empty() or _gestures == null or kind == "":
		return
	_delta = delta
	_rolling = false
	_feel_run(skeleton, delta)
	_last = _now
	_last_step = delta
	_advance(delta)
	_twirl(delta)
	if _move == "" or _last.is_empty():
		_last_step = 0.0
	_weight = move_toward(_weight, 1.0 if _move != "" or _grab != "" else 0.0, delta * (FADE_IN if _move != "" or _grab != "" else FADE_OUT))
	if _weight <= 0.0 or (_now.is_empty() and _grab == ""):
		pull = 0.0
		if stride.weight > 0.0:
			stride.update(skeleton, delta, false, Vector3.ZERO, 0.0, 0.0)
		return
	_aimed = move_toward(_aimed, 1.0 if _move in ["tensar", "soltar", "cargar"] or _move in WandMoves.CASTS else 0.0, delta * 8.0)
	var w := smoothstep(0.0, 1.0, _weight)
	var arm := _gestures._length(skeleton, "LeftForeArm") + _gestures._length(skeleton, "LeftHand")
	if _grab != "":
		if stride.weight > 0.0:
			stride.update(skeleton, delta, false, Vector3.ZERO, 0.0, 0.0)
		_reach_back(skeleton, arm, w)
		return
	_middle = _shoulders(skeleton)
	stride.kind = kind
	stride.manner = wand["body"] if kind == "varita" else {}
	stride.lunge = _now[3] if kind == "espada" or _move in WandMoves.CASTS else 0.0
	stride.carry = (_now[4] as Vector3) * w
	var hips: Vector3 = _now[2]
	if kind == "varita":
		_loosen(delta)
	elif kind == "espada":
		_coil(delta)
		hips = _ahead(COIL_HIPS)
		stride.tilt = -hips.z * COIL_HIP_TILT * w
	else:
		stride.chain = []
	if kind != "espada":
		stride.tilt = 0.0
	# Al cargar la varita el peso también se va atrás.
	stride.update(skeleton, delta, is_striding(), hips, w, smoothstep(0.1, 0.6, _time) if _move == "cargar" else pull)
	# Las manos van con el cuerpo: si baja o avanza, el arma también.
	_middle += stride.moved
	if kind == "espada":
		_keep_watch(skeleton, _watch, w)
	elif kind == "varita":
		_keep_watch(skeleton, (stride.chain[0] + stride.chain[1] + stride.chain[2]) / 3.0, w)
	if kind == "arco":
		_archery(skeleton, _goal(skeleton, arm), arm, w, delta)
		return
	var goal := _goal(skeleton, arm)
	if kind == "espada":
		var off := (stride.chain[2] as Vector3).y - (_now[2] as Vector3).y
		goal.origin = _middle + Quaternion(Vector3.UP, deg_to_rad(off) * COIL_RIDE) * (goal.origin - _middle)
		_two_hands(skeleton, goal, w)
		return
	_wand_hand(skeleton, goal, w, delta)
	_free_hand(skeleton, arm, w, delta)


## La mano de la varita. Mientras no lanza, el brazo va con el pecho cuando se mece o anda: si se quedara quieto en el
## aire, el codo tendría que bombear para compensarlo.
func _wand_hand(skeleton: Skeleton3D, goal: Transform3D, w: float, delta: float) -> void:
	var main: String = MAIN["varita"]
	_ride = lerpf(_ride, 0.0 if _move in WandMoves.CASTS else 1.0, 1.0 - exp(-delta * RIDE_RATE))
	if _move != "":
		_elbow = _elbow.lerp(_wand_elbow(_move), 1.0 - exp(-delta * ELBOW_RATE))
	var extra := deg_to_rad((stride.chain[2] as Vector3).y - (_now[2] as Vector3).y) * _ride
	var more := Quaternion(Vector3.UP, extra)
	goal = Transform3D(Basis(Vector3.UP, extra * RIDE_WAND) * goal.basis, _middle + more * (goal.origin - _middle))
	_shrug(skeleton, main, goal.origin, w)
	var arm := _gestures._length(skeleton, main + "ForeArm") + _gestures._length(skeleton, main + "Hand")
	goal.origin = _unfold(skeleton.get_bone_global_pose(_bones[main + "Arm"]).origin, goal.origin, arm)
	_hold(skeleton, main, goal, more * _elbow, w, WAND_SPIN)


func _wand_elbow(move: String) -> Vector3:
	return (wand["elbows"] as Dictionary).get(move, wand["elbow"])


## La espada, con las dos manos en el mango.
func _two_hands(skeleton: Skeleton3D, goal: Transform3D, w: float) -> void:
	var second := Transform3D(Basis.IDENTITY, Vector3(0, -SECOND_HAND, 0))
	_shrug(skeleton, "Right", goal.origin, w)
	_shrug(skeleton, "Left", (goal * second).origin, w * _second)
	var held := _hold(skeleton, "Right", goal, _swivel(skeleton, "Right", goal.origin), w, SPIN.x)
	_rolling = true
	_roll = -_spin["Right"] * w
	# La izquierda va a donde ha quedado de verdad la empuñadura.
	_hold(skeleton, "Left", held * second, _swivel(skeleton, "Left", (held * second).origin), w * _second, SPIN.y)


## La mano que no lleva la varita equilibra el cuerpo, y se mueve con el paso.
func _free_hand(skeleton: Skeleton3D, arm: float, w: float, delta: float) -> void:
	if _move != "":
		var next := _spring(_free, _free_speed, WandMoves.free_at(wand, _move, _time), float(wand["free_rate"]) * 1.6, FREE_DAMP, delta)
		_free = next[0]
		_free_speed = next[1]
	# «free_ride»: la mano va con el pecho y no se queda donde estaba al girar; el paso ya se lo da él.
	var riding: float = wand["free_ride"]
	var ride := Quaternion(Vector3.UP, deg_to_rad((stride.chain[2] as Vector3).y) * riding)
	var at := _middle + ride * (_free + Vector3(0, 0, stride.split * WandMoves.FREE_SWING * (1.0 - riding))) * arm
	_shrug(skeleton, "Left", at, w)
	var shoulder := skeleton.get_bone_global_pose(_bones["LeftArm"]).origin
	at = HeroStride.soften(shoulder, _unfold(shoulder, at, arm), arm)
	var hand := skeleton.get_bone_global_pose(_bones["LeftHand"]).origin
	_gestures._two_bones(skeleton, "LeftArm", "LeftForeArm", "LeftHand", hand.lerp(at, w), ride * (wand["free_elbow"] as Vector3), w)
	# La muñeca, recta con el antebrazo.
	var bone: int = _bones["LeftHand"]
	var rest := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(rest, w))


## Aparta la muñeca del hombro si está más cerca que FOLD.
static func _unfold(shoulder: Vector3, at: Vector3, arm: float) -> Vector3:
	var away := at - shoulder
	return at if away.length() >= arm * FOLD else shoulder + away.normalized() * arm * FOLD


## El tronco persigue el giro del movimiento vértebra a vértebra (LOOSE), y al andar el pecho va en contra de la cadera.
func _loosen(delta: float) -> void:
	if stride.chain.is_empty():
		stride.chain = [_now[2], _now[2], _now[2]]
		_chain_speed = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	for i in 3:
		var want: Vector3 = _now[2] - Vector3(0, stride.split * LOOSE_STEP * lerpf(1.0, RIDE_STEP, _ride) * i, 0)
		var next := _spring(stride.chain[i], _chain_speed[i], want, LOOSE[i], LOOSE_DAMP, delta)
		stride.chain[i] = next[0]
		_chain_speed[i] = next[1]


## El tronco con la espada (COIL): cada vértebra persigue dónde va a estar el tajo un poco después, la cintura más que el
## pecho, así que se enrosca al cargar y se desenrosca de abajo arriba al cortar.
func _coil(delta: float) -> void:
	if stride.chain.is_empty():
		stride.chain = [_now[2], _now[2], _now[2]]
		_chain_speed = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
		_watch = _now[2]
		_watch_speed = Vector3.ZERO
	for i in 3:
		var want := _ahead(COIL_LEAD[i]) - Vector3(0, stride.split * COIL_STEP * i, 0)
		var next := _spring(stride.chain[i], _chain_speed[i], want, COIL[i], COIL_DAMP, delta)
		stride.chain[i] = next[0]
		_chain_speed[i] = next[1]
	var seen := _spring(_watch, _watch_speed, (stride.chain[0] + stride.chain[1] + stride.chain[2]) / 3.0, WATCH.x, WATCH.y, delta)
	_watch = seen[0]
	_watch_speed = seen[1]


## El giro del tronco dentro de `lead` segundos; en guardia, el de ahora.
func _ahead(lead: float) -> Vector3:
	if _move == "" or not _data(_move).has("cut"):
		return _now[2]
	return _sample(_data(_move)["keys"], _time + lead, _data(_move).get("axis", Vector3.ZERO))[2]


## Un muelle de rapidez `rate` (rad/s) hacia `want`: [dónde queda, su velocidad]. En pasos cortos, para que a pocos
## fotogramas por segundo no se dispare.
static func _spring(at: Vector3, speed: Vector3, want: Vector3, rate: float, damp: float, delta: float) -> Array:
	var steps := maxi(ceili(delta / 0.005), 1)
	var dt := delta / steps
	for i in steps:
		speed += ((want - at) * rate * rate - speed * 2.0 * damp * rate) * dt
		at += speed * dt
	return [at, speed]


## Con la varita en guardia o cargando, el tronco se mece y la varita flota un poco detrás de él.
func _alive() -> void:
	var on := smoothstep(0.15, 0.8, _time)
	var turn := _time * TAU * float(wand["alive_rate"])
	var sway: Vector3 = wand["alive"]
	_now[2] += Vector3(sin(turn * 2.0) * sway.x * 0.5, sin(turn) * sway.y, sin(turn + 0.6) * sway.z) * on
	_now[0] += Vector3(-sin(turn - 0.7) * 0.8, sin(turn * 2.0 - 0.7), 0) * float(wand["alive_hand"]) * on


## Tirar con el arco. La flecha va por una línea recta que pasa junto a la mandíbula: el brazo izquierdo se estira
## del todo sobre ella y la mano derecha recorre esa misma línea hacia atrás.
func _archery(skeleton: Skeleton3D, low: Transform3D, arm: float, w: float, delta: float) -> void:
	var way := Quaternion(Vector3.RIGHT, -aim_pitch * _aiming()) * Vector3.BACK
	var anchor := skeleton.get_bone_global_pose(_bones["Head"]).origin + ANCHOR * arm
	var shoulder := skeleton.get_bone_global_pose(_bones["LeftArm"]).origin
	# Hasta dónde llega el brazo estirado sobre esa línea.
	var reach := arm * 0.965 + (holds["Left"] as Transform3D).origin.length()
	var to := anchor - shoulder
	var along := to.dot(way)
	var far := -along + sqrt(maxf(along * along - to.length_squared() + reach * reach, 0.0))
	# Algo ladeado, para que la cuerda no roce el pecho.
	var up := Vector3(0.16, 1, 0)
	up = (up - way * up.dot(way)).normalized()
	var high := Transform3D(Basis(way, up, way.cross(up)), anchor + way * far - up * REST)
	if _move == "tensar":
		_raised = lerpf(_raised_was, 1.0, smoothstep(RAISE.x, RAISE.y, _time))
		_nod = _nod_was * (1.0 - smoothstep(0.0, RAISE.y, _time))
	elif _move == "soltar":
		_raised = _raised_was * (1.0 - smoothstep(0.36, 0.80, _time))
		# El arco cabecea hacia delante al salir la flecha.
		_nod = smoothstep(0.02, 0.30, _time)
	high.basis = high.basis.rotated(way.cross(up).normalized(), -0.16 * _nod)
	var held := _hold(skeleton, "Left", low.interpolate_with(high, _raised), Vector3(0.5, -0.9, -0.1), w)
	var rest := held * Vector3(-STRING, REST, 0)
	if _move == "tensar":
		# Arranca suave y frena al llegar.
		var k := clampf((_time - DRAW.x) / DRAW.y, 0.0, 1.0)
		pull = sin(k * PI / 2.0) * smoothstep(0.0, 0.35, k)
		var at := rest.lerp(anchor, pull)
		if pull >= 1.0:
			# Aguantando, el pulso y la respiración.
			at += up * sin(_time * 2.4) * 0.0025 + way * sin(_time * 31.0) * 0.0008
		nock = held.affine_inverse() * at
		# Si aún volvía del disparo anterior, sigue desde donde estaba.
		var reached := smoothstep(0.0, DRAW.x, _time)
		if _string_was > 0.01:
			at = (_middle + _string_from).lerp(at, reached)
		_string_on = lerpf(_string_was, 1.0, reached)
		_string_hand(skeleton, held, at, w * _string_on, delta)
	elif _move == "soltar":
		pull = 0.0
		# La cuerda vibra al soltarse.
		nock = Vector3(-STRING + 0.03 * sin(_time * 95.0) * exp(-_time * 16.0), REST, 0)
		var back := 1.0 - pow(1.0 - clampf(_time / 0.16, 0.0, 1.0), 3.0)
		var at := rest.lerp(anchor, _loosed) - way * arm * FOLLOW * back * _loosed + Vector3(-0.02, -0.02, 0) * back
		_string_on = 1.0 - smoothstep(0.14, 0.66, _time)
		_string_hand(skeleton, held, at, w * _string_on, delta)
	else:
		pull = 0.0
		nock = Vector3(-STRING, REST, 0)
		_raised = 0.0
		_string_on = 0.0


func _string_hand(skeleton: Skeleton3D, held: Transform3D, at: Vector3, on: float, delta: float) -> void:
	_string_at = at - _middle
	_open = lerpf(_open, maxf(pull, _loosed if _move == "soltar" else 0.0), 1.0 - exp(-delta * 22.0))
	if on <= 0.0:
		return
	# El hombro se va atrás, para que el codo quede en línea con la flecha.
	HeroPose._apply(skeleton, _bones["RightShoulder"], Quaternion(Vector3.UP, -deg_to_rad(16.0) * on * _open))
	var arm := _gestures._length(skeleton, "RightForeArm") + _gestures._length(skeleton, "RightHand") + (holds["Right"] as Transform3D).origin.length()
	at = HeroStride.soften(skeleton.get_bone_global_pose(_bones["RightArm"]).origin, at, arm)
	_hold(skeleton, "Right", Transform3D(held.basis.orthonormalized(), at), Vector3(-0.65, 0.12, -1.0), on)


## Pasa el tiempo del movimiento y calcula la pose.
func _advance(delta: float) -> void:
	if _grab != "":
		_grab_time += delta
		if _grab_time >= GRAB:
			var done := _grab
			_grab = ""
			if done == "sacar":
				drawn = true
				if kind == "espada":
					_move = "guardia"
					_start = 0.0
					_ready_in = READY.x
					_time = 0.0
			else:
				drawn = false
			_from = _now
			_from_step = 0.0
			_elbows.clear()
			_emit.call_deferred("grabbed")
		return
	if _move == "":
		return
	var data := _data(_move)
	_time += delta * _rate()
	var keys: Array = data["keys"]
	if _move == "guardia":
		keys = [[_ready_in] + (keys[0] as Array).slice(1)]
	_now = _sample(keys, _time, data.get("axis", Vector3.ZERO))
	if _move == "guardia":
		_ready_sway()
	if _move in ["duelo", "cargar"]:
		_alive()
	if _move == "cargar":
		# La punta hace círculos mientras se carga.
		var turn := _time * TAU * (wand["circle"] as Vector2).y
		var wide := (wand["circle"] as Vector2).x * smoothstep(0.3, 0.8, _time)
		_now[1] = Quaternion(Vector3.RIGHT, sin(turn) * wide) * Quaternion(Vector3.UP, cos(turn) * wide) * (_now[1] as Quaternion)
	cutting = data.has("cut") and _time >= data["cut"][0] and _time <= data["cut"][1]
	if data.has("fire") and not _fired and _time >= data["fire"]:
		_fired = true
		_emit.call_deferred("fired")
		stride.kick(_loosed if kind == "arco" else float(wand["body"]["kick"]))
	if _move == "tajo3" and _time >= WHIRL_FROM:
		play("molinete")
		finished.emit("tajo3")
	elif _time >= keys[-1][0] and not data.has("hold"):
		var done := _move
		_move = {"espada": "guardia", "varita": "duelo"}.get(kind, "")
		_begin_from_now()
		_time = 0.0
		_start = 0.0
		_ready_in = READY.x
		finished.emit(done)
	elif _move == "duelo" and (_time > WandMoves.READY or stride.travel.length() > 0.3):
		# Se relaja al rato, o al echar a andar.
		_move = ""


func _emit(what: String) -> void:
	emit_signal(what)


## En guardia no está quieto: respira con todo el cuerpo y, si corre, cruza la espada.
func _ready_sway() -> void:
	var on := smoothstep(0.2, 0.9, _time)
	var wave := sin((_time - 0.2) * TAU * SWAY_RATE) * on * idle
	var late := sin((_time - 0.45) * TAU * SWAY_RATE) * on * idle
	_now[0] += Vector3(0, SWAY.x * late, 0)
	_now[1] = Quaternion(Vector3.RIGHT, 0.035 * late) * (_now[1] as Quaternion)
	_now[4] += Vector3(0, SWAY.y * wave, 0)
	# El peso va de un pie al otro; el tronco lo sigue, y las manos y la punta llegan detrás.
	var turn_time := (_time - 0.2) * TAU * SWAY_RATE * 0.5
	var lean := sin(turn_time) * on * idle
	var after := sin(turn_time - 0.55) * on * idle
	var last := sin(turn_time - 1.0) * on * idle
	_now[4] += Vector3(SHIFT_HIPS * lean, 0, 0)
	_now[2] += Vector3(SHIFT.x * late, SHIFT.y * after, -SHIFT.z * lean)
	_now[0] += Vector3(SHIFT_HANDS * after, 0, 0)
	_now[1] = Quaternion(Vector3.BACK, -SHIFT_BLADE * last) * Quaternion(Vector3.UP, SHIFT_BLADE * 0.6 * after) * (_now[1] as Quaternion)
	var run := _key(GUARD_RUN)
	# Las manos y el pecho van contra las piernas, y la espada pesa: se queda atrás cuando el cuerpo sube o baja.
	run[0] += Vector3(_stride_swing * RUN_HANDS.x, -_bounce * RUN_HANDS.y, absf(_stride_swing) * RUN_HANDS.z)
	run[1] = Quaternion(Vector3.UP, _stride_swing * RUN_BLADE.x) * Quaternion(Vector3.RIGHT, _bounce * RUN_BLADE.y) * (run[1] as Quaternion)
	run[2] += Vector3(0, _stride_swing * RUN_CHEST, 0)
	var k := smoothstep(0.0, 1.0, 1.0 - maxf(idle, stride.weight)) * smoothstep(0.0, _ready_in, _time)
	# Se suma lo que cambia de la guardia a correr, y no se va directo: desde un tajo hay media vuelta hasta la postura de
	# correr, y la hoja saltaría de un lado al otro.
	var guard := _key(MOVES["guardia"]["keys"][0])
	var turn := Quaternion.IDENTITY.slerp((guard[1] as Quaternion).inverse() * (run[1] as Quaternion), k)
	_now = [_now[0] + (run[0] - guard[0]) * k, ((_now[1] as Quaternion) * turn).normalized(), _now[2] + (run[2] - guard[2]) * k,
			_now[3] + (run[3] - guard[3]) * k, _now[4] + (run[4] - guard[4]) * k]


## A qué ritmo pasa el tiempo del movimiento.
func _rate() -> float:
	var data := _data(_move)
	return windup if data.has("cut") and _time < data["cut"][0] else tempo


## Lee en el clip el paso que se lleva: qué pierna va delante y lo que bota la cadera.
func _feel_run(skeleton: Skeleton3D, delta: float) -> void:
	if kind != "espada":
		return
	var left := skeleton.get_bone_global_pose(_bones["LeftFoot"]).origin.z
	var right := skeleton.get_bone_global_pose(_bones["RightFoot"]).origin.z
	var high := skeleton.get_bone_global_pose(_bones["Hips"]).origin.y
	var leg := _gestures._length(skeleton, "LeftLeg") + _gestures._length(skeleton, "LeftFoot")
	if _hips_level == 0.0:
		_hips_level = high
	_hips_level = lerpf(_hips_level, high, 1.0 - exp(-delta * 3.0))
	var follow := 1.0 - exp(-delta * RUN_RATE)
	_stride_swing = lerpf(_stride_swing, clampf((left - right) / leg, -1.0, 1.0), follow)
	_bounce = lerpf(_bounce, clampf(high - _hips_level, -0.06, 0.06), follow)


static func _key(key: Array, axis := Vector3.ZERO) -> Array:
	var y: Vector3 = (key[2] as Vector3).normalized()
	var x: Vector3 = key[3] if key[3] != CUT else axis.cross(y)
	x = (x - y * x.dot(y)).normalized()
	return [key[1], Basis(x, y, x.cross(y)).get_rotation_quaternion(), key[4], key[5], key[6]]


## La pose en ese segundo: pasa por todas las claves sin pararse en ellas.
func _sample(keys: Array, at: float, axis := Vector3.ZERO) -> Array:
	var times: Array[float] = [_start]
	var poses := [_from]
	for key: Array in keys:
		times.append(key[0])
		poses.append(_key(key, axis))
	var last := times.size() - 1
	if at >= times[last]:
		return poses[last]
	var i := 0
	while at >= times[i + 1]:
		i += 1
	var a: Array = poses[i]
	var b: Array = poses[i + 1]
	var pre: Array = poses[maxi(i - 1, 0)]
	var post: Array = poses[mini(i + 2, last)]
	var long := times[i + 1] - times[i]
	var k := (at - times[i]) / long
	var before := times[maxi(i - 1, 0)] - times[i]
	var after := times[mini(i + 2, last)] - times[i]
	if i == 0:
		before = -long
	if i + 2 > last:
		after = long * 2.0
	if kind == "espada":
		# Empieza con la velocidad que traía (o parado) y llega a la última clave frenando.
		if i == 0:
			pre = _from_last if _from_step > 0.0 else b
			before = -_from_step * _rate() if _from_step > 0.0 else -long
		if i + 2 > last:
			post = a
	elif i == 0 and last == 1:
		k = smoothstep(0.0, 1.0, k)
	return [
		(a[0] as Vector3).cubic_interpolate_in_time(b[0], pre[0], post[0], k, long, before, after),
		(a[1] as Quaternion).spherical_cubic_interpolate_in_time(b[1], pre[1], post[1], k, long, before, after).normalized(),
		(a[2] as Vector3).cubic_interpolate_in_time(b[2], pre[2], post[2], k, long, before, after),
		cubic_interpolate_in_time(a[3], b[3], pre[3], post[3], k, long, before, after) if kind == "espada" else lerpf(a[3], b[3], smoothstep(0.0, 1.0, k)),
		(a[4] as Vector3).cubic_interpolate_in_time(b[4], pre[4], post[4], k, long, before, after),
	]


## Medio de los hombros sin contar el giro del tronco.
var _middle := Vector3.ZERO


func _goal(_skeleton: Skeleton3D, arm: float) -> Transform3D:
	var tilt := Quaternion(Vector3.RIGHT, -aim_pitch * _aiming())
	return Transform3D(Basis(tilt * (_now[1] as Quaternion)), _middle + tilt * (_now[0] as Vector3) * arm)


## Los disparos siguen la altura del objetivo; los tajos, no.
func _aiming() -> float:
	return smoothstep(0.0, 1.0, _aimed)


## Con la espada y la varita, la cabeza deshace parte del giro del tronco (`turn`).
func _keep_watch(skeleton: Skeleton3D, turn: Vector3, w: float) -> void:
	var back := Quaternion(Vector3.UP, -deg_to_rad(turn.y) * HEAD_STAY.y * w / 2.0) * Quaternion(Vector3.RIGHT, -deg_to_rad(turn.x) * (HEAD_UP if kind == "espada" else HEAD_STAY.x) * w / 2.0)
	if kind == "espada":
		# Se ladea el tronco, pero los ojos siguen casi a nivel.
		back = Quaternion(Vector3.BACK, -deg_to_rad(turn.z) * HEAD_LEVEL * w / 2.0) * back
	for key in ["Neck", "Head"]:
		HeroPose._apply(skeleton, _bones[key], back)


func _shoulders(skeleton: Skeleton3D) -> Vector3:
	return (skeleton.get_bone_global_pose(_bones["LeftArm"]).origin + skeleton.get_bone_global_pose(_bones["RightArm"]).origin) / 2.0


## Con la espada en alto, los codos van hacia fuera y hacia delante, no hacia abajo.
func _sword_pole(side: String) -> Vector3:
	var out := 1.0 if side == "Left" else -1.0
	return Vector3(out * 0.8, -0.75, -0.35).lerp(Vector3(out * 0.9, 0.1, 0.8), smoothstep(-0.1, 0.7, (_now[0] as Vector3).y))


## Hacia dónde se dobla el codo: va hacia _sword_pole girando alrededor del brazo, sin saltos. Cuando la mano pasa justo
## por esa dirección el codo podría ir a cualquier lado, así que ahí apenas se mueve.
func _swivel(skeleton: Skeleton3D, side: String, to: Vector3) -> Vector3:
	var pole := _sword_pole(side).normalized()
	var line := (to - skeleton.get_bone_global_pose(_bones[side + "Arm"]).origin).normalized()
	var want := pole - line * pole.dot(line)
	if not _elbows.has(side):
		_elbows[side] = want.normalized()
		return pole
	var was: Vector3 = _elbows[side]
	was = (was - line * was.dot(line)).normalized()
	if was == Vector3.ZERO or want.length() < 0.02:
		return _elbows[side]
	var angle := was.signed_angle_to(want, line) * (1.0 - exp(-_delta * SWIVEL.x * want.length()))
	var most := deg_to_rad(SWIVEL.y) * _delta
	_elbows[side] = was.rotated(line, clampf(angle, -most, most))
	return _elbows[side]


## La clavícula acompaña al brazo hacia donde va la mano.
func _shrug(skeleton: Skeleton3D, side: String, to: Vector3, w: float) -> void:
	var from := skeleton.get_bone_global_pose(_bones[side + "Shoulder"]).origin
	var now := (skeleton.get_bone_global_pose(_bones[side + "Arm"]).origin - from).normalized()
	var turn := Quaternion(now, (to - from).normalized())
	var angle := turn.get_angle()
	if angle > 0.01:
		HeroPose._apply(skeleton, _bones[side + "Shoulder"], Quaternion(turn.get_axis(), minf(angle * SHRUG.x, deg_to_rad(SHRUG.y)) * w))


## Lleva esa mano a coger algo que está en `goal` (la empuñadura: X hacia los nudillos, Y a lo largo). Devuelve dónde
## ha quedado de verdad, que la muñeca no se dobla más de la cuenta. Con `roll`, la mano rueda hasta esos grados alrededor
## de la empuñadura.
func _hold(skeleton: Skeleton3D, side: String, goal: Transform3D, pole: Vector3, w: float, roll := 0.0) -> Transform3D:
	var hand: int = _bones[side + "Hand"]
	var fore: int = _bones[side + "ForeArm"]
	var hold: Transform3D = holds[side]
	var was := skeleton.get_bone_global_pose(hand)
	var was_turn := was.basis.get_rotation_quaternion()
	var want := (goal.basis * hold.basis.inverse()).get_rotation_quaternion()
	var turn := want
	var rest := skeleton.get_bone_rest(hand).basis.get_rotation_quaternion()
	if roll > 0.0:
		want = (Basis(goal.basis.y.normalized(), _spin[side]) * goal.basis * hold.basis.inverse()).get_rotation_quaternion()
		turn = want
	for i in 2:
		var wrist := goal.origin - turn * hold.origin
		_gestures._two_bones(skeleton, side + "Arm", side + "ForeArm", side + "Hand", was.origin.lerp(wrist, w), pole, w)
		var straight := skeleton.get_bone_global_pose(fore).basis.get_rotation_quaternion() * rest
		if roll > 0.0 and i == 0:
			var best := _easiest(straight.inverse(), goal.basis, hold.basis.inverse(), roll, rad_to_deg(_spin[side]))
			if kind == "varita":
				_spin[side] = wrapf(lerp_angle(_spin[side], best, 1.0 - exp(-_delta * WAND_SPIN_RATE)), -PI, PI)
			else:
				_spin[side] = lerpf(_spin[side], best, 1.0 - exp(-_delta * 30.0))
			want = (Basis(goal.basis.y.normalized(), _spin[side]) * goal.basis * hold.basis.inverse()).get_rotation_quaternion()
		turn = straight * _limit(straight.inverse() * want, roll >= 180.0)
	if roll > 0.0:
		# Con la muñeca ya decidida, el brazo la lleva justo al mango.
		_gestures._two_bones(skeleton, side + "Arm", side + "ForeArm", side + "Hand", was.origin.lerp(goal.origin - turn * hold.origin, w), pole, w)
		if roll >= 180.0:
			# El antebrazo se ha movido un poco: que la muñeca no se pase por ello.
			var fixed := skeleton.get_bone_global_pose(fore).basis.get_rotation_quaternion() * rest
			turn = fixed * _limit(fixed.inverse() * want, true)
	_gestures._face(skeleton, hand, was_turn.slerp(turn, w))
	var held := skeleton.get_bone_global_pose(hand).orthonormalized() * hold
	# Lo que ha rodado la mano no lo rueda el arma.
	return held if roll <= 0.0 else held * Transform3D(Basis(Vector3.UP, -_spin[side] * w), Vector3.ZERO)


## Cuánto rodar la mano alrededor del mango para que la muñeca vaya más cómoda, sin alejarse sin motivo de `now`, lo
## que ya ha rodado (grados): si no, a medio tajo saltaría de un lado al otro.
func _easiest(from: Quaternion, grip: Basis, hold: Basis, roll: float, now: float) -> float:
	var best := 0.0
	var least := INF
	var axis := grip.y.normalized()
	var a := -roll
	while a <= roll:
		var q := from * (Basis(axis, deg_to_rad(a)) * grip * hold).get_rotation_quaternion()
		var twist := rad_to_deg(wrapf(2.0 * atan2(q.y, q.w), -PI, PI))
		var bend := rad_to_deg(2.0 * acos(clampf(Vector2(q.y, q.w).length(), 0.0, 1.0)))
		# Con la varita, lo lejos que está de `now` es dando la vuelta por donde menos.
		var free := roll >= 180.0
		var over := maxf(absf(wrapf(twist - WAND_TWIST.x, -180.0, 180.0)) - WAND_TWIST.y, 0.0) if free else maxf(absf(twist) - EASY.y, 0.0)
		var far := rad_to_deg(angle_difference(deg_to_rad(now), deg_to_rad(a))) if free else a - now
		var cost := pow(maxf(bend - EASY.x, 0.0), 2.0) + over * over * (1.5 if free else 0.6) + bend * bend * 0.05 + a * a * (WAND_SPIN_COST if free else 0.04) + far * far * 0.03
		if cost < least:
			least = cost
			best = a
		a += SPIN_STEP
	return deg_to_rad(best)


## Lo que puede una muñeca: girar con el antebrazo (su eje es Y) y doblarse. Con `wand`, los topes de WAND_TWIST.
static func _limit(q: Quaternion, wand_hand := false) -> Quaternion:
	var middle := deg_to_rad(WAND_TWIST.x) if wand_hand else 0.0
	var most_twist := deg_to_rad(WAND_TWIST.z if wand_hand else WRIST_TWIST)
	var angle := middle + wrapf(2.0 * atan2(q.y, q.w) - middle, -PI, PI)
	var twist := Quaternion(Vector3.UP, angle)
	var swing := q * twist.inverse()
	if swing.w < 0.0:
		swing = -swing
	var bend := swing.get_angle()
	var most := deg_to_rad(WRIST_SWING)
	if bend > most:
		swing = Quaternion.IDENTITY.slerp(swing, most / bend)
	return swing * Quaternion(Vector3.UP, clampf(angle, middle - most_twist, middle + most_twist))


## La mano va al arma que está a la espalda, o la lleva allí.
func _reach_back(skeleton: Skeleton3D, arm: float, w: float) -> void:
	_middle = _shoulders(skeleton)
	var spine := skeleton.find_bone("mixamorig_Spine2")
	var there := skeleton.get_bone_global_pose(spine).orthonormalized() * skeleton.get_bone_global_rest(spine).orthonormalized().affine_inverse() * back_place
	var main: String = MAIN[kind]
	var goal := there
	if _grab == "guardar" and not _now.is_empty():
		var k := smoothstep(0.0, 1.0, _grab_time / GRAB)
		var start := Transform3D(Basis(_now[1] as Quaternion), _middle + (_now[0] as Vector3) * arm)
		goal = start.interpolate_with(there, k)
	else:
		_now = [(there.origin - _middle) / arm, there.basis.get_rotation_quaternion(), Vector3.ZERO, 0.0, Vector3.ZERO]
	_hold(skeleton, main, goal, Vector3(-0.8 if main == "Right" else 0.8, 0.7, 0.2), w)
