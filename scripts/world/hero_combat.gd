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
## el arma, hacia dónde van los nudillos (el filo), giro del tronco (grados: inclinado hacia delante, girado a la
## izquierda, ladeado), paso (0 a 1), sin usar]. «cut»: cuándo corta la hoja. «fire»: cuándo sale el
## disparo. «chain»: desde cuándo se puede encadenar otro. «hold»: se queda en la última clave. Los de la varita están
## en WandMoves.
const MOVES := {
	"guardia": {"hold": true, "keys": [
		[0.24, Vector3(-0.12, -0.58, 0.62), Vector3(0.22, 0.86, 0.46), Vector3(0.0, -0.46, 0.88), Vector3(3, -14, 0), 0.0, 0.0]]},
	"tajo1": {"cut": [0.17, 0.33], "chain": 0.34, "keys": [
		[0.14, Vector3(-0.52, 0.10, 0.22), Vector3(-0.42, 0.72, -0.55), Vector3(0.1, 0.62, 0.78), Vector3(-3, -40, -4), 0.1, 0.0],
		[0.24, Vector3(-0.10, -0.28, 0.86), Vector3(-0.10, 0.10, 1.0), Vector3(0.85, -0.52, 0.0), Vector3(8, 2, 0), 0.9, 0.0],
		[0.32, Vector3(0.46, -0.58, 0.56), Vector3(0.88, -0.30, 0.36), Vector3(0.1, -0.75, 0.65), Vector3(12, 38, 4), 1.0, 0.0],
		[0.46, Vector3(0.48, -0.60, 0.48), Vector3(0.90, -0.16, 0.20), Vector3(0.0, -0.75, 0.65), Vector3(10, 40, 4), 0.8, 0.0],
		[0.72, Vector3(-0.12, -0.58, 0.62), Vector3(0.22, 0.86, 0.46), Vector3(0.0, -0.46, 0.88), Vector3(3, -14, 0), 0.0, 0.0]]},
	"tajo2": {"cut": [0.17, 0.33], "chain": 0.34, "keys": [
		[0.14, Vector3(0.44, -0.12, 0.40), Vector3(0.72, 0.50, -0.42), Vector3(0.2, 0.40, 0.88), Vector3(-2, 42, 4), 0.2, 0.0],
		[0.24, Vector3(0.04, -0.26, 0.88), Vector3(0.12, 0.10, 1.0), Vector3(-0.85, -0.45, 0.1), Vector3(8, 0, 0), 0.9, 0.0],
		[0.32, Vector3(-0.60, -0.50, 0.58), Vector3(-0.88, -0.26, 0.40), Vector3(-0.1, -0.70, 0.70), Vector3(12, -34, -4), 1.0, 0.0],
		[0.46, Vector3(-0.62, -0.54, 0.50), Vector3(-0.90, -0.10, 0.24), Vector3(-0.1, -0.70, 0.70), Vector3(10, -36, -4), 0.8, 0.0],
		[0.72, Vector3(-0.12, -0.58, 0.62), Vector3(0.22, 0.86, 0.46), Vector3(0.0, -0.46, 0.88), Vector3(3, -14, 0), 0.0, 0.0]]},
	"tajo3": {"cut": [0.27, 0.45], "chain": 0.58, "keys": [
		[0.20, Vector3(-0.06, 0.78, 0.16), Vector3(0.05, 0.42, -0.90), Vector3(0.0, 0.90, 0.42), Vector3(-13, -6, 0), 0.0, 0.0],
		[0.27, Vector3(-0.05, 0.74, 0.40), Vector3(0.0, 0.92, -0.20), Vector3(0.0, 0.20, 0.95), Vector3(-6, -3, 0), 0.4, 0.0],
		[0.35, Vector3(-0.04, 0.10, 0.92), Vector3(0.0, 0.25, 0.97), Vector3(0.0, -0.97, 0.25), Vector3(14, 0, 0), 1.0, 0.0],
		[0.43, Vector3(-0.04, -0.62, 0.74), Vector3(0.0, -0.40, 0.92), Vector3(0.0, -0.92, -0.40), Vector3(27, 2, 0), 1.4, 0.0],
		[0.64, Vector3(-0.04, -0.66, 0.70), Vector3(0.0, -0.36, 0.93), Vector3(0.0, -0.93, -0.36), Vector3(26, 2, 0), 1.3, 0.0],
		[0.98, Vector3(-0.12, -0.58, 0.62), Vector3(0.22, 0.86, 0.46), Vector3(0.0, -0.46, 0.88), Vector3(3, -14, 0), 0.0, 0.0]]},
	"tensar": {"hold": true, "keys": [
		[0.22, Vector3(0.20, -0.10, 1.05), Vector3(0.10, 1.0, 0.05), Vector3(0.0, 0.0, 1.0), Vector3(1, -52, 0), 0.3, 0.0],
		[0.50, Vector3(0.0, 0.18, 1.30), Vector3(-0.08, 1.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(-2, -72, 0), 0.5, 0.0],
		[0.86, Vector3(0.0, 0.18, 1.30), Vector3(-0.08, 1.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(-4, -80, 0), 0.55, 0.0]]},
	"soltar": {"fire": 0.0, "chain": 0.42, "keys": [
		[0.09, Vector3(0.0, 0.18, 1.30), Vector3(-0.08, 1.0, 0.06), Vector3(0.0, 0.0, 1.0), Vector3(-5, -85, 0), 0.55, 0.0],
		[0.38, Vector3(0.0, 0.14, 1.28), Vector3(-0.08, 0.95, 0.20), Vector3(0.0, -0.20, 1.0), Vector3(-3, -80, 0), 0.5, 0.0],
		[0.86, Vector3(0.40, -0.62, 0.62), Vector3(0.0, 0.70, 0.70), Vector3(0.0, -0.70, 0.70), Vector3(2, -18, 0), 0.0, 0.0]]},
}
## Mano que lleva cada arma y mano que ayuda (la otra).
const MAIN := {"espada": "Right", "varita": "Right", "arco": "Left"}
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
## Pies en guardia (m): separación hacia delante y hacia los lados, y lo que baja la cadera.
const STANCE := Vector2(0.17, 0.035)
const CROUCH := 0.035
const STEP := 0.13

## Lo pone AdultModel: arma, cómo se coge en cada mano (en el hueso) y dónde está a la espalda (en el esqueleto).
var kind := ""
var holds := {}
var back_place := Transform3D.IDENTITY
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
## Piernas, cadera y tronco al disparar con el arco o la varita.
var stride := HeroStride.new()
## Arco: lo que está en alto, lo que cabecea y lo que lleva la mano a la cuerda (cuánto, dónde respecto a _middle y
## cuánto se echa atrás su hombro). Los «_was» son los de cuando empezó el movimiento, para seguir desde ahí.
var _raised := 0.0
var _nod := 0.0
var _string_on := 0.0
var _string_at := Vector3.ZERO
var _open := 0.0
## Cuánto sigue el arma la altura del blanco, y dónde va la mano que no lleva la varita (WandMoves.FREE).
var _aimed := 0.0
var _free := Vector3.ZERO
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
## Pose de ahora y la de cuando empezó el movimiento: [empuñadura, giro del arma, tronco, paso, cuerda].
var _now := []
var _from := []
## "": nada; "sacar" o "guardar", con su tiempo.
var _grab := ""
var _grab_time := 0.0
var _stance := 0.0


func setup(gestures: HeroGestures) -> void:
	_gestures = gestures
	stride.gestures = gestures


## Empieza un movimiento desde la pose de ahora.
func play(move: String) -> void:
	var fresh := _weight < 0.05
	if _weight < 0.05 or _now.is_empty():
		_now = _key(_data(move)["keys"][0])
		_raised = 0.0
		_nod = 0.0
		_string_on = 0.0
		_open = 0.0
	_raised_was = _raised
	_nod_was = _nod
	_string_was = _string_on
	_string_from = _string_at
	_from = _now
	if move == "soltar":
		_loosed = pull
	if fresh:
		_free = WandMoves.FREE.get(move, Vector3.ZERO)
	_move = move
	_time = 0.0
	_fired = false
	cutting = false


static func _data(move: String) -> Dictionary:
	return WandMoves.MOVES[move] if WandMoves.MOVES.has(move) else MOVES[move]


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


## Disparando: las piernas las lleva HeroStride y no los clips.
func is_striding() -> bool:
	return _move in ["tensar", "soltar"] or WandMoves.MOVES.has(_move)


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
	_weight = 0.0
	stride.weight = 0.0
	cutting = false
	pull = 0.0


## Postura de los dedos de cada mano ("": la de siempre).
func hand_pose(side: String) -> String:
	if not drawn and _grab == "":
		return ""
	if side == MAIN.get(kind, ""):
		return "varita" if kind == "varita" else "agarre"
	if kind == "espada" and _weight > 0.2:
		return "agarre"
	if kind == "arco" and _move == "tensar":
		return "cuerda"
	if kind == "arco" and _move == "soltar" and _time < 0.45:
		return "abierta"
	if kind == "varita" and _move in ["cargar", "lanzar", "hechizo4"]:
		return "abierta"
	return ""


func _ready() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	for key in ["Hips", "Spine", "Spine1", "Spine2", "Head", "RightShoulder", "LeftArm", "RightArm", "LeftForeArm", "RightForeArm",
			"LeftHand", "RightHand", "LeftUpLeg", "RightUpLeg", "LeftFoot", "RightFoot"]:
		_bones[key] = skeleton.find_bone("mixamorig_" + key)
	stride.setup(skeleton)


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or _bones.is_empty() or _gestures == null or kind == "":
		return
	_advance(delta)
	_weight = move_toward(_weight, 1.0 if _move != "" or _grab != "" else 0.0, delta * (FADE_IN if _move != "" or _grab != "" else FADE_OUT))
	if _weight <= 0.0 or (_now.is_empty() and _grab == ""):
		pull = 0.0
		_stance = 0.0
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
	if kind == "espada":
		_body(skeleton, delta, w)
	else:
		_middle = _shoulders(skeleton)
		stride.kind = kind
		stride.lunge = _now[3] if _move in WandMoves.CASTS else 0.0
		# Al cargar la varita el peso también se va atrás.
		stride.update(skeleton, delta, is_striding(), _now[2], w, smoothstep(0.1, 0.6, _time) if _move == "cargar" else pull)
		_middle += stride.moved
	if kind == "arco":
		_archery(skeleton, _goal(skeleton, arm), arm, w, delta)
		return
	var goal := _goal(skeleton, arm)
	var main: String = MAIN[kind]
	var other := "Left" if main == "Right" else "Right"
	var held := _hold(skeleton, main, goal, _pole(main), w)
	match kind:
		"varita":
			_free_hand(skeleton, arm, w, delta)
		"espada":
			# La izquierda va a donde ha quedado de verdad la empuñadura.
			_hold(skeleton, other, held * Transform3D(Basis.IDENTITY, Vector3(0, -SECOND_HAND, 0)), _pole(other), w)


## La mano que no lleva la varita equilibra el cuerpo, y se mueve con el paso.
func _free_hand(skeleton: Skeleton3D, arm: float, w: float, delta: float) -> void:
	_free = _free.lerp(WandMoves.FREE.get(_move, _free), 1.0 - exp(-delta * WandMoves.FREE_RATE))
	var at := _middle + (_free + Vector3(0, 0, stride.split * WandMoves.FREE_SWING)) * arm
	at = HeroStride.soften(skeleton.get_bone_global_pose(_bones["LeftArm"]).origin, at, arm)
	var hand := skeleton.get_bone_global_pose(_bones["LeftHand"]).origin
	_gestures._two_bones(skeleton, "LeftArm", "LeftForeArm", "LeftHand", hand.lerp(at, w), Vector3(0.3, -0.65, -0.7), w)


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
					_time = 0.0
			else:
				drawn = false
			_from = _now
			_emit.call_deferred("grabbed")
		return
	if _move == "":
		return
	var data := _data(_move)
	_time += delta * (windup if data.has("cut") and _time < data["cut"][0] else tempo)
	var keys: Array = data["keys"]
	_now = _sample(keys, _time)
	if _move == "cargar":
		# La punta hace círculos mientras se carga.
		var turn := _time * TAU * WandMoves.CIRCLE.y
		var wide := WandMoves.CIRCLE.x * smoothstep(0.3, 0.8, _time)
		_now[1] = Quaternion(Vector3.RIGHT, sin(turn) * wide) * Quaternion(Vector3.UP, cos(turn) * wide) * (_now[1] as Quaternion)
	cutting = data.has("cut") and _time >= data["cut"][0] and _time <= data["cut"][1]
	if data.has("fire") and not _fired and _time >= data["fire"]:
		_fired = true
		_emit.call_deferred("fired")
		stride.kick(_loosed if kind == "arco" else 0.4)
	if _time >= keys[-1][0] and not data.has("hold"):
		var done := _move
		_move = {"espada": "guardia", "varita": "duelo"}.get(kind, "")
		_from = _now
		_time = 0.0
		finished.emit(done)
	elif _move == "duelo" and (_time > WandMoves.READY or stride.travel.length() > 0.3):
		# Se relaja al rato, o al echar a andar.
		_move = ""


func _emit(what: String) -> void:
	emit_signal(what)


static func _key(key: Array) -> Array:
	var y: Vector3 = (key[2] as Vector3).normalized()
	var x: Vector3 = key[3]
	x = (x - y * x.dot(y)).normalized()
	return [key[1], Basis(x, y, x.cross(y)).get_rotation_quaternion(), key[4], key[5], key[6]]


## La pose en ese segundo: pasa por todas las claves sin pararse en ellas.
func _sample(keys: Array, at: float) -> Array:
	var times: Array[float] = [0.0]
	var poses := [_from]
	for key: Array in keys:
		times.append(key[0])
		poses.append(_key(key))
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
	if i == 0 and last == 1:
		k = smoothstep(0.0, 1.0, k)
	return [
		(a[0] as Vector3).cubic_interpolate_in_time(b[0], pre[0], post[0], k, long, before, after),
		(a[1] as Quaternion).spherical_cubic_interpolate_in_time(b[1], pre[1], post[1], k, long, before, after).normalized(),
		(a[2] as Vector3).cubic_interpolate_in_time(b[2], pre[2], post[2], k, long, before, after),
		lerpf(a[3], b[3], smoothstep(0.0, 1.0, k)),
		lerpf(a[4], b[4], smoothstep(0.0, 1.0, k)),
	]


## Medio de los hombros sin contar el giro del tronco.
var _middle := Vector3.ZERO


func _goal(_skeleton: Skeleton3D, arm: float) -> Transform3D:
	var tilt := Quaternion(Vector3.RIGHT, -aim_pitch * _aiming())
	return Transform3D(Basis(tilt * (_now[1] as Quaternion)), _middle + tilt * (_now[0] as Vector3) * arm)


## Los disparos siguen la altura del objetivo; los tajos, no.
func _aiming() -> float:
	return smoothstep(0.0, 1.0, _aimed)


## Tronco y piernas: gira, se inclina y, quieto, planta los pies.
func _body(skeleton: Skeleton3D, delta: float, w: float) -> void:
	_middle = _shoulders(skeleton)
	var turn: Vector3 = _now[2]
	var still := idle * w
	_stance = lerpf(_stance, 1.0, 1.0 - exp(-delta * 9.0))
	var hips: int = _bones["Hips"]
	var hips_yaw := deg_to_rad(turn.y) * 0.4 * still
	if still > 0.01:
		var feet := {}
		for side in ["Left", "Right"]:
			feet[side] = skeleton.get_bone_global_pose(_bones[side + "Foot"])
		var step: float = _now[3]
		var place := STANCE * _stance * still
		skeleton.set_bone_pose_position(hips, skeleton.get_bone_pose_position(hips)
				+ Vector3(0, -(CROUCH + absf(step) * 0.03) * still, step * STEP * 0.6 * still))
		HeroPose._apply(skeleton, hips, Quaternion(Vector3.UP, hips_yaw))
		for side: String in feet:
			var out := 1.0 if side == "Left" else -1.0
			var foot: Transform3D = feet[side]
			var to := foot.origin + Vector3(out * place.y, 0, out * place.x)
			if side == "Left":
				to.z += maxf(step, 0.0) * STEP * still
				# El paso adelante levanta un poco el pie.
				to.y += sin(clampf(step, 0.0, 1.0) * PI) * 0.03 * still
			_gestures._two_bones(skeleton, side + "UpLeg", side + "Leg", side + "Foot", to, Vector3(out * 0.25, 0, 1), still)
			var yaw := Quaternion(Vector3.UP, hips_yaw * (0.35 if side == "Left" else 1.1))
			_gestures._face(skeleton, _bones[side + "Foot"], yaw * foot.basis.get_rotation_quaternion())
	var left := deg_to_rad(turn.y) * w - hips_yaw
	for key in ["Spine", "Spine1", "Spine2"]:
		HeroPose._apply(skeleton, _bones[key], Quaternion(Vector3.UP, left / 3.0)
				* Quaternion(Vector3.RIGHT, deg_to_rad(turn.x) * w / 3.0) * Quaternion(Vector3.BACK, deg_to_rad(turn.z) * w / 3.0))


func _shoulders(skeleton: Skeleton3D) -> Vector3:
	return (skeleton.get_bone_global_pose(_bones["LeftArm"]).origin + skeleton.get_bone_global_pose(_bones["RightArm"]).origin) / 2.0


func _pole(side: String) -> Vector3:
	return Vector3(0.8 if side == "Left" else -0.8, -0.75, -0.35)


## Lleva esa mano a coger algo que está en `goal` (la empuñadura: X hacia los nudillos, Y a lo largo). Devuelve dónde
## ha quedado de verdad, que la muñeca no se dobla más de la cuenta.
func _hold(skeleton: Skeleton3D, side: String, goal: Transform3D, pole: Vector3, w: float) -> Transform3D:
	var hand: int = _bones[side + "Hand"]
	var fore: int = _bones[side + "ForeArm"]
	var hold: Transform3D = holds[side]
	var was := skeleton.get_bone_global_pose(hand)
	var was_turn := was.basis.get_rotation_quaternion()
	var want := (goal.basis * hold.basis.inverse()).get_rotation_quaternion()
	var turn := want
	var rest := skeleton.get_bone_rest(hand).basis.get_rotation_quaternion()
	for i in 2:
		var wrist := goal.origin - turn * hold.origin
		_gestures._two_bones(skeleton, side + "Arm", side + "ForeArm", side + "Hand", was.origin.lerp(wrist, w), pole, w)
		var straight := skeleton.get_bone_global_pose(fore).basis.get_rotation_quaternion() * rest
		turn = straight * _limit(straight.inverse() * want)
	_gestures._face(skeleton, hand, was_turn.slerp(turn, w))
	return skeleton.get_bone_global_pose(hand).orthonormalized() * hold


## Lo que puede una muñeca: girar con el antebrazo (su eje es Y) y doblarse.
static func _limit(q: Quaternion) -> Quaternion:
	var angle := wrapf(2.0 * atan2(q.y, q.w), -PI, PI)
	var twist := Quaternion(Vector3.UP, angle)
	var swing := q * twist.inverse()
	if swing.w < 0.0:
		swing = -swing
	var bend := swing.get_angle()
	var most := deg_to_rad(WRIST_SWING)
	if bend > most:
		swing = Quaternion.IDENTITY.slerp(swing, most / bend)
	return swing * Quaternion(Vector3.UP, clampf(angle, -deg_to_rad(WRIST_TWIST), deg_to_rad(WRIST_TWIST)))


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
		_now = [(there.origin - _middle) / arm, there.basis.get_rotation_quaternion(), Vector3.ZERO, 0.0, 0.0]
	_hold(skeleton, main, goal, Vector3(-0.8 if main == "Right" else 0.8, 0.7, 0.2), w)
