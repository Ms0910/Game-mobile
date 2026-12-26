class_name HeroSwim
extends SkeletonModifier3D
## Nadar del protagonista adulto. Avanzando, a crol: tumbado en el agua, el cuerpo rueda de lado a lado, cada brazo entra por delante,
## tira por debajo y vuelve por el aire con el codo alto, y las piernas baten tres veces por brazada. Cada dos brazadas saca la cara a
## respirar. Quieto, se mantiene a flote de pie: las manos barren el agua y las piernas pedalean. De lo uno a lo otro pasa según la
## velocidad que lleva.
##
## Hace el cuerpo entero, partiendo de la malla en reposo y no de lo que lleve debajo, así que no depende de ningún clip. Va detrás de
## HeroJump y delante de HeroGestures. La altura la manda el agua (`level`), no los pies.
##
## Espacio del esqueleto: arriba +Y, delante +Z, la izquierda del personaje +X.

## Una mano entra en el agua en ese punto del mundo.
signal dipped(at: Vector3)

## Lo que tarda en ponerse a nadar y en ponerse de pie (s).
const IN := 0.42
const OUT := 0.38
## Desde qué velocidad se empieza a tumbar y con cuál va a crol del todo (m/s), y lo que tarda en notarla.
const CRAWL := Vector2(0.5, 1.7)
const PACE_RATE := 4.5
## Lo que tarda en gastarse el impulso que llevaba al cambiar (s), y lo más que cuenta de él (rad/s).
const EASE := 0.07
const SLIP := 14.0
## Muelle con el que se tumba y se endereza: sin rebote.
const LIE := Vector2(46.0, 13.6)
## Ciclos de brazos por segundo despacio y a toda velocidad, y qué velocidad es esa (m/s).
const RATE := Vector2(0.55, 0.92)
const FULL := 3.2
## Tumbado: lo que se inclina cada parte (grados; 90, del todo). La cabeza va alta, mirando hacia delante.
const PRONE := {"Hips": 84.0, "Spine": 82.0, "Spine1": 78.0, "Spine2": 74.0, "Neck": 60.0, "Head": 46.0}
## Lo que rueda (grados), y la parte que hace cada hueso.
const ROLL := 34.0
const ROLL_SHARE := {"Hips": 0.55, "Spine": 0.7, "Spine1": 0.85, "Spine2": 1.0, "Neck": 0.45, "Head": 0.1}
## Lo que quedan por debajo del agua las caderas (m), poco para que se vea la espalda, y lo que se retrasan; y lo que sube y baja con cada
## brazada.
const LOW := -0.005
const BACK := 0.16
const HEAVE := 0.014
## Al respirar, lo que gira la cara y lo que la levanta (grados).
const BREATH := Vector2(62.0, 6.0)

## El brazo izquierdo en cada parte del ciclo: dónde va la mano desde el hombro (hacia fuera, hacia la cabeza y hacia el fondo; en largos
## de brazo), hacia dónde apunta el codo y hacia dónde mira la palma. Entra en 0, tira hasta 0,56 y vuelve por el aire. El derecho, medio
## ciclo después.
const HAND := [
	[0.0, Vector3(0.05, 0.84, 0.16)], [0.13, Vector3(0.03, 0.98, 0.10)], [0.25, Vector3(0.16, 0.80, 0.46)], [0.36, Vector3(0.14, 0.24, 0.72)],
	[0.47, Vector3(0.06, -0.42, 0.62)], [0.56, Vector3(0.16, -0.86, 0.20)], [0.66, Vector3(0.38, -0.56, -0.20)], [0.77, Vector3(0.52, 0.02, -0.26)],
	[0.89, Vector3(0.32, 0.58, -0.10)]]
const ELBOW := [
	[0.0, Vector3(0.7, 0.1, -0.7)], [0.13, Vector3(0.8, 0.0, -0.6)], [0.25, Vector3(0.9, 0.35, -0.3)], [0.36, Vector3(1.0, 0.2, -0.1)],
	[0.47, Vector3(0.9, 0.0, -0.5)], [0.56, Vector3(0.5, 0.0, -0.9)], [0.66, Vector3(0.35, 0.1, -1.0)], [0.77, Vector3(0.3, 0.1, -1.0)],
	[0.89, Vector3(0.5, 0.1, -0.9)]]
const PALM := [
	[0.0, Vector3(-0.1, -0.1, 1.0)], [0.13, Vector3(0.0, -0.2, 1.0)], [0.25, Vector3(0.0, -0.8, 0.6)], [0.36, Vector3(0.0, -1.0, 0.1)],
	[0.47, Vector3(-0.3, -1.0, 0.0)], [0.56, Vector3(-0.9, -0.5, -0.2)], [0.66, Vector3(-0.9, -0.5, 0.2)], [0.77, Vector3(-0.4, -0.7, 0.6)],
	[0.89, Vector3(-0.1, -0.4, 1.0)]]
## Batido: patadas por ciclo, lo que va y viene el muslo (grados, y dónde queda en medio), lo que dobla la rodilla y lo que se estira el pie.
const KICKS := 3.0
const THIGH := Vector2(11.0, 3.0)
const KNEE := Vector2(11.0, 12.0)
const FOOT := Vector2(52.0, 12.0)
## Lo que se inclinan las piernas (grados): algo menos que el cuerpo, para que los pies rompan la superficie sin salirse del agua.
const LEGS := 78.0

## A flote: lo que se inclina el cuerpo (grados), a qué altura de los hombros llega el agua (m por encima) y lo que cabecea.
const UPRIGHT := {"Hips": 14.0, "Spine": 12.0, "Spine1": 8.0, "Spine2": 5.0, "Neck": 2.0, "Head": -3.0}
const CHIN := 0.05
const BOB := 0.022
## Barridos de las manos y pedaladas por segundo.
const SCULL := 0.72
const PEDAL := 0.85
## Dónde van las manos (como HAND) y lo que barren.
const FLOAT_HAND := Vector3(0.66, -0.34, 0.44)
const FLOAT_SWEEP := Vector3(0.24, 0.05, -0.10)
## Piernas al pedalear (grados): muslo delante, lo que se abre, y rodilla; en medio, y lo que va y viene.
const FLOAT_THIGH := Vector2(46.0, 13.0)
const FLOAT_OPEN := 17.0
const FLOAT_KNEE := Vector2(72.0, 24.0)
const FLOAT_FOOT := Vector2(26.0, 20.0)

## Lo que la clavícula sigue al brazo: hacia la cabeza y hacia el fondo (grados).
const SHOULDER := Vector2(24.0, 14.0)
## Lo más que se estira un brazo, y lo que puede girar la mano hacia dentro y hacia fuera (grados).
const STRETCH := 0.985
const WRIST := Vector2(80.0, 75.0)

const TRUNK := ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head"]

## Si nada, y a qué altura está el agua (en el mundo).
var on := false
var level := 0.0
## Hacia dónde y a qué velocidad quiere ir el cuerpo (AdultModel).
var travel := Vector3.ZERO
## Cuánto manda, y cuánto va a crol y no a flote (0 a 1).
var weight := 0.0
var crawl := 0.0

var _gestures: HeroGestures
var _bones := {}
## Los que mueve, por orden de padres a hijos, y su giro en reposo en el esqueleto.
var _order: Array[int] = []
var _rest := {}
var _pace := 0.0
var _lying := 0.0
## La postura que se ve (las caderas y cada giro), y al empezar o acabar de nadar, lo que la separaba de la nueva y los segundos que lleva.
var _shown := []
var _off := []
var _since := 0.0
var _was_on := false
## Lo que se vio antes, lo que se movía por fotograma al cambiar, y lo que iba más deprisa que la postura nueva (por segundo).
var _before := []
var _going := []
var _slip := []
var _goal_was := []
var _under_was := []
## Por dónde va el ciclo de brazos, cuántos lleva, y el tiempo a flote.
var _phase := 0.0
var _cycle := 0
var _time := 0.0


func setup(gestures: HeroGestures) -> void:
	_gestures = gestures


func _ready() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	var keys: Array = TRUNK.duplicate()
	for side in ["Left", "Right"]:
		for key in ["Shoulder", "Arm", "ForeArm", "Hand", "UpLeg", "Leg", "Foot"]:
			keys.append(side + key)
	for key: String in keys:
		_bones[key] = skeleton.find_bone("mixamorig_" + key)
		_order.append(_bones[key])
		_rest[key] = skeleton.get_bone_global_rest(_bones[key]).basis.get_rotation_quaternion()


## En parte o del todo, nadando.
func is_on() -> bool:
	return on or not _shown.is_empty()


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or _bones.is_empty() or _gestures == null:
		return
	weight = move_toward(weight, 1.0 if on else 0.0, delta / (IN if on else OUT))
	if not on and _shown.is_empty():
		_pace = Vector2(travel.x, travel.z).length()
		_phase = 0.9
		_was_on = false
		return
	# Lo que lleve debajo, si ya no nada; si nada, las dos maneras, una detrás de otra, y se queda con lo que toque de cada una.
	var under := _shape(skeleton)
	var goal := under
	if on:
		_advance(skeleton, delta)
		var top := (skeleton.global_transform.affine_inverse() * Vector3(skeleton.global_position.x, level, skeleton.global_position.z)).y
		if crawl < 1.0:
			_float(skeleton, top)
			goal = _shape(skeleton)
		if crawl > 0.0:
			_stroke(skeleton, top)
			goal = _between(goal, _shape(skeleton), crawl) if crawl < 1.0 else _shape(skeleton)
	if on != _was_on:
		# Lo que se ve sigue desde la postura que había, y lo que le separa de la nueva se deshace poco a poco.
		_was_on = on
		_since = 0.0
		_going = _step(_before, _shown) if _before.size() == _shown.size() and not _shown.is_empty() else []
		_off = _step(goal, under if _going.is_empty() else _add(_going, _shown))
		_slip.clear()
	elif _slip.is_empty():
		# Y con la velocidad que llevaba, que se frena enseguida: si no, brazos y piernas se pararían de golpe.
		var was := _step(_goal_was, goal)
		var going := _going if not _going.is_empty() else _step(_under_was, under)
		_slip.append(((going[0] as Vector3) - (was[0] as Vector3)) / delta)
		for i in range(1, goal.size()):
			var more := ((going[i] as Quaternion) * (_off[i] as Quaternion) * (was[i] as Quaternion).inverse() * (_off[i] as Quaternion).inverse()).normalized()
			_slip.append((_turn(more) / delta).limit_length(SLIP))
	_goal_was = goal.duplicate()
	_under_was = under
	var left := 1.0 - smoothstep(0.0, IN if on else OUT, _since)
	if left > 0.0:
		var drift := EASE * (1.0 - exp(-_since / EASE)) * left
		for i in goal.size():
			var extra: Vector3 = _slip[i] * drift if not _slip.is_empty() else Vector3.ZERO
			if i == 0:
				goal[0] = (goal[0] as Vector3) + (_off[0] as Vector3) * left + extra
				continue
			var push := Quaternion.IDENTITY if extra.is_zero_approx() else Quaternion(extra.normalized(), extra.length())
			goal[i] = push * Quaternion.IDENTITY.slerp(_off[i], left) * (goal[i] as Quaternion)
	_since += delta
	skeleton.set_bone_pose_position(_bones["Hips"], goal[0])
	for i in _order.size():
		skeleton.set_bone_pose_rotation(_order[i], goal[i + 1])
	_before = _shown
	_shown = goal if on or left > 0.0 else []


func _advance(skeleton: Skeleton3D, delta: float) -> void:
	_pace = lerpf(_pace, Vector2(travel.x, travel.z).length(), 1.0 - exp(-delta * PACE_RATE))
	if _shown.is_empty():
		crawl = smoothstep(CRAWL.x, CRAWL.y, _pace)
		_lying = 0.0
	var next := Spring.step(crawl, _lying, smoothstep(CRAWL.x, CRAWL.y, _pace), LIE.x, LIE.y, delta)
	crawl = clampf(next[0], 0.0, 1.0)
	_lying = next[1]
	_time += delta
	var before := _phase
	_phase += delta * lerpf(RATE.x, RATE.y, clampf(_pace / FULL, 0.0, 1.0)) * smoothstep(0.0, 0.3, crawl)
	if weight > 0.6 and crawl > 0.5:
		for side: Array in [["Left", 1.0], ["Right", 0.5]]:
			if before < side[1] and _phase >= side[1]:
				var hand := skeleton.global_transform * skeleton.get_bone_global_pose(_bones[side[0] + "Hand"]).origin
				dipped.emit(Vector3(hand.x, level, hand.z) + skeleton.global_basis.z.normalized() * 0.1)
	if _phase >= 1.0:
		_phase -= 1.0
		_cycle += 1


# --- Las dos posturas ---------------------------------------------------------------

## A crol.
func _stroke(skeleton: Skeleton3D, top: float) -> void:
	# Rueda hacia el brazo que va por delante: el hombro del que vuelve por el aire queda arriba.
	var roll := deg_to_rad(ROLL) * cos(TAU * (_phase - 0.77))
	# Respira por la derecha, cada dos ciclos, mientras vuelve ese brazo.
	var breath := smoothstep(0.08, 0.22, _phase) * (1.0 - smoothstep(0.36, 0.52, _phase)) if _cycle % 2 == 1 else 0.0
	_place(skeleton, Vector3(0, top - LOW + HEAVE * sin(TAU * 2.0 * _phase), -BACK))
	for key: String in TRUNK:
		var turn := roll * float(ROLL_SHARE[key])
		var tilt := deg_to_rad(PRONE[key])
		if key == "Neck" or key == "Head":
			var part := 0.4 if key == "Neck" else 1.0
			turn -= deg_to_rad(BREATH.x) * breath * part
			tilt -= deg_to_rad(BREATH.y) * breath * part
		_face(skeleton, key, Quaternion(Vector3.RIGHT, tilt) * Quaternion(Vector3.UP, turn))
	for side in ["Left", "Right"]:
		var at := _phase if side == "Left" else fposmod(_phase + 0.5, 1.0)
		_arm(skeleton, side, _round(HAND, at), _round(ELBOW, at), _round(PALM, at))
		# Las patadas van por su cuenta, pero cuadran con los brazos.
		var beat := TAU * (KICKS * _phase + (0.0 if side == "Left" else 0.5))
		_leg(skeleton, side, Quaternion(Vector3.RIGHT, deg_to_rad(LEGS)) * Quaternion(Vector3.UP, roll * 0.35),
				THIGH.y + THIGH.x * sin(beat), 0.5, KNEE.x + KNEE.y * cos(beat + 1.2), FOOT.x + FOOT.y * cos(beat + 0.6))


## Quieto, a flote.
func _float(skeleton: Skeleton3D, top: float) -> void:
	var pedal := TAU * PEDAL * _time
	var scull := TAU * SCULL * _time
	var hips := skeleton.get_bone_global_rest(_bones["Hips"]).origin
	var shoulders := skeleton.get_bone_global_rest(_bones["LeftArm"]).origin
	_place(skeleton, Vector3(0, top - CHIN - (shoulders.y - hips.y) + BOB * sin(scull * 2.0), hips.z - 0.05))
	for key: String in TRUNK:
		var sway := deg_to_rad(3.0) * sin(pedal) * (1.0 if key == "Hips" else -0.4)
		_face(skeleton, key, Quaternion(Vector3.RIGHT, deg_to_rad(UPRIGHT[key])) * Quaternion(Vector3.UP, sway))
	for side in ["Left", "Right"]:
		var off := 0.0 if side == "Left" else 0.35
		var sweep := sin(scull + off)
		_arm(skeleton, side, FLOAT_HAND + Vector3(FLOAT_SWEEP.x * sweep, FLOAT_SWEEP.y * cos((scull + off) * 2.0), FLOAT_SWEEP.z * sweep),
				Vector3(0.6, -0.8, -0.35), Vector3(-0.45 * cos(scull + off), -1.0, 0.15))
		var beat := pedal + (0.0 if side == "Left" else PI)
		_leg(skeleton, side, Quaternion(Vector3.RIGHT, deg_to_rad(8.0)), FLOAT_THIGH.x + FLOAT_THIGH.y * sin(beat), FLOAT_OPEN,
				FLOAT_KNEE.x + FLOAT_KNEE.y * cos(beat + 0.4), FLOAT_FOOT.x - FLOAT_FOOT.y * cos(beat - 0.6))


# --- Piezas --------------------------------------------------------------------------

## Dónde están las caderas y cómo está girado cada hueso.
func _shape(skeleton: Skeleton3D) -> Array:
	var out := [skeleton.get_bone_pose_position(_bones["Hips"])]
	for bone in _order:
		out.append(skeleton.get_bone_pose_rotation(bone))
	return out


static func _between(a: Array, b: Array, k: float) -> Array:
	var out := [(a[0] as Vector3).lerp(b[0], k)]
	for i in range(1, a.size()):
		out.append((a[i] as Quaternion).slerp(b[i], k))
	return out


## Lo que hay que añadir a la postura `a` para que sea `b`, y la postura con eso añadido.
static func _step(a: Array, b: Array) -> Array:
	var out := [(b[0] as Vector3) - (a[0] as Vector3)]
	for i in range(1, a.size()):
		out.append(((b[i] as Quaternion) * (a[i] as Quaternion).inverse()).normalized())
	return out


static func _add(more: Array, a: Array) -> Array:
	var out := [(a[0] as Vector3) + (more[0] as Vector3)]
	for i in range(1, a.size()):
		out.append((more[i] as Quaternion) * (a[i] as Quaternion))
	return out


## Un giro como eje por ángulo, por el camino corto.
static func _turn(q: Quaternion) -> Vector3:
	var short := q if q.w >= 0.0 else -q
	return short.get_axis() * short.get_angle() if short.get_angle() > 0.0001 else Vector3.ZERO


func _place(skeleton: Skeleton3D, hips: Vector3) -> void:
	skeleton.set_bone_pose_position(_bones["Hips"], hips)


## Gira el hueso `turn` desde como está en reposo.
func _face(skeleton: Skeleton3D, key: String, turn: Quaternion) -> void:
	_gestures._face(skeleton, _bones[key], turn * (_rest[key] as Quaternion))


## Lo que valen esas claves [parte del ciclo, valor] en `at`, dando la vuelta sin saltos.
static func _round(keys: Array, at: float) -> Vector3:
	var many := keys.size()
	var i := many - 1
	while keys[i][0] > at:
		i -= 1
	var t := func(k: int) -> float: return float(keys[posmod(k, many)][0]) + floorf(float(k) / many)
	var from: float = t.call(i)
	var long: float = t.call(i + 1) - from
	return (keys[i][1] as Vector3).cubic_interpolate_in_time(keys[(i + 1) % many][1], keys[posmod(i - 1, many)][1], keys[(i + 2) % many][1],
			(at - from) / long, long, float(t.call(i - 1)) - from, float(t.call(i + 2)) - from)


## Lleva la mano a `hand` desde el hombro, con el codo hacia `elbow` y la palma hacia `palm` (los tres hacia fuera, hacia la cabeza y hacia
## el pecho). El brazo gira sobre sí mismo lo que pide el codo, que es una bisagra: así no se retuerce por muy atrás que vaya.
func _arm(skeleton: Skeleton3D, side: String, hand: Vector3, elbow: Vector3, palm: Vector3) -> void:
	var out := 1.0 if side == "Left" else -1.0
	var chest := (skeleton.get_bone_global_pose(_bones["Spine2"]).basis.get_rotation_quaternion() * (_rest["Spine2"] as Quaternion).inverse()).normalized()
	var way := func(v: Vector3) -> Vector3: return chest * Vector3(v.x * out, v.y, v.z)
	_face(skeleton, side + "Shoulder", chest * Quaternion(Vector3.BACK, deg_to_rad(SHOULDER.x) * smoothstep(-0.1, 1.0, hand.y) * out)
			* Quaternion(Vector3.UP, -deg_to_rad(SHOULDER.y) * hand.z * out))
	var joint := skeleton.get_bone_global_pose(_bones[side + "Arm"]).origin
	var upper := skeleton.get_bone_rest(_bones[side + "ForeArm"]).origin.length()
	var fore := skeleton.get_bone_rest(_bones[side + "Hand"]).origin.length()
	var line: Vector3 = way.call(hand)
	var far := clampf(line.length(), 0.35, STRETCH) * (upper + fore)
	line = line.normalized()
	var pole: Vector3 = way.call(elbow)
	pole = (pole - line * pole.dot(line)).normalized()
	var along := (upper * upper - fore * fore + far * far) / (2.0 * far)
	var middle := line * along + pole * sqrt(maxf(upper * upper - along * along, 0.0))
	var hinge := line.cross(-pole).normalized()
	# En reposo, el brazo sale de lado y el codo se dobla hacia delante.
	var flat := (skeleton.get_bone_global_rest(_bones[side + "ForeArm"]).origin - skeleton.get_bone_global_rest(_bones[side + "Arm"]).origin).normalized()
	var flat_hinge := flat.cross(Vector3.BACK).normalized()
	var from := Basis(flat, flat_hinge, flat.cross(flat_hinge)).transposed()
	var first := middle.normalized()
	var second := (line * far - middle).normalized()
	_face(skeleton, side + "Arm", (Basis(first, hinge, first.cross(hinge)) * from).get_rotation_quaternion())
	var turn := (Basis(second, hinge, second.cross(hinge)) * from).get_rotation_quaternion()
	_face(skeleton, side + "ForeArm", turn)
	# La mano sigue al antebrazo, y gira con él lo que puede.
	var want: Vector3 = way.call(palm)
	want -= second * want.dot(second)
	var spin := (turn * Vector3.DOWN).signed_angle_to(want, second) * out
	spin = clampf(spin, -deg_to_rad(WRIST.x), deg_to_rad(WRIST.y)) * out
	_face(skeleton, side + "Hand", Quaternion(second, spin) * turn)


## Una pierna: el muslo hacia delante y abierto, la rodilla doblada y el pie estirado (grados), desde como cuelga con el cuerpo en `body`.
func _leg(skeleton: Skeleton3D, side: String, body: Quaternion, thigh: float, open: float, knee: float, foot: float) -> void:
	var out := 1.0 if side == "Left" else -1.0
	var turn := body * Quaternion(Vector3.BACK, deg_to_rad(open) * out) * Quaternion(Vector3.RIGHT, -deg_to_rad(thigh))
	_face(skeleton, side + "UpLeg", turn)
	turn *= Quaternion(Vector3.RIGHT, deg_to_rad(maxf(knee, 1.0)))
	_face(skeleton, side + "Leg", turn)
	_face(skeleton, side + "Foot", turn * Quaternion(Vector3.RIGHT, deg_to_rad(foot)))
