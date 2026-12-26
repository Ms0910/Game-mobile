class_name HeroDodge
extends SkeletonModifier3D
## Esquiva del protagonista adulto: un salto bajo hacia cualquier lado. El pie de ese lado sale primero, el otro empuja contra
## el suelo hasta que la pierna no da más y lo sigue; el cuerpo se lanza hacia donde va, cae agachado frenando y se recoge.
## Va detrás de HeroPickup y delante de HeroGestures. El sitio de los pies es del mundo: el que está en el suelo no resbala.
##
## Espacio del esqueleto: arriba +Y, delante +Z, la izquierda del personaje +X.

## Lo que dura (s).
const TIME := 0.46
## Cuándo está en el aire el pie que abre y el que empuja (s, de cuándo a cuándo).
const LEAD := Vector2(0.0, 0.23)
const TRAIL := Vector2(0.09, 0.36)
## Lo que tarda en mandar, en dejar de hacerlo al acabar y en soltarlo si ya está atacando (s).
const FADE := Vector3(0.05, 0.14, 0.09)
## Por segundo: lo que bajan las caderas y lo que se adelantan a los pies (largos de pierna), y lo que se inclina (grados).
const DROP := [[0.0, 0.0], [0.03, 0.02], [0.08, 0.10], [0.16, 0.10], [0.25, 0.215], [0.35, 0.11], [0.46, 0.0]]
const SHIFT := [[0.0, 0.0], [0.03, 0.02], [0.08, 0.08], [0.16, 0.05], [0.26, -0.02], [0.36, -0.02], [0.46, 0.0]]
const LEAN := [[0.0, 0.0], [0.03, 5.0], [0.08, 18.0], [0.15, 25.0], [0.26, -2.0], [0.35, -8.0], [0.46, 0.0]]
## Hacia atrás no se tumba: echa el pecho hacia delante, para no caerse (parte de LEAN).
const BACKWARD := 0.65
## De la inclinación, lo que hace la cadera; lo que tarda en llegar al pecho (s), y lo que la cabeza deshace.
const HIPS := 0.35
const LATE := 0.03
const HEAD := 0.6
## De lado, lo que la cadera se gira hacia donde va (grados), sin que el pecho deje de mirar al frente.
const OPEN := 20.0
## Lo que sube cada pie (largos de pierna), y el talón al despegar (grados).
const LIFT := Vector2(0.10, 0.15)
const HEEL := 48.0
## Dónde caen los pies: lo que se abren, y lo que se adelanta uno al otro (m), sin espada y con ella.
const STANCE := Vector2(0.03, 0.06)
const TOE_OUT := 8.0
## Desde qué velocidad, aparte del empujón, va corriendo (m/s).
const RUNNING := 2.0
## Pierna estirada del todo (partes de su largo): entonces el pie que empuja se levanta ya.
const FULL := 0.97
## Sin nada en las manos, lo que se abren los brazos y se doblan los codos (grados).
const ARMS := Vector2(26.0, 55.0)
## Un pie más alto que esto (m) ya venía en el aire.
const AIRBORNE := 0.06
## Lo que tarda el cuerpo en coger un empujón (s): BodyMotion.SHOVE_RATE.
const LAG := 1.0 / 32.0


class Foot:
	## De dónde sale, dónde cae y dónde está (mundo), y su altura al empezar (m, en el esqueleto).
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var at := Vector3.ZERO
	var high := 0.0
	## Giro que traía y al que va, en el mundo.
	var was := Quaternion.IDENTITY
	var yaw := 0.0
	var time := Vector2.ZERO
	var lift := 0.0


## Hacia dónde y a qué velocidad va el cuerpo (AdultModel).
var travel := Vector3.ZERO

var _gestures: HeroGestures
var _combat: HeroCombat
var _bones := {}
var _feet := {}
## Tiempo; menos de 0, no hay. Cuánto manda.
var _time := -1.0
var _weight := 0.0
var _way := Vector3.ZERO
var _speed := 0.0
var _brake := 1.0
## Va corriendo: al acabar sigue la carrera.
var _running := false


func setup(gestures: HeroGestures, combat: HeroCombat) -> void:
	_gestures = gestures
	_combat = combat


## Sale hacia `way` (mundo) con un empujón de `speed` m/s que se frena a `brake` m/s².
func start(way: Vector3, speed: float, brake: float) -> void:
	_way = Vector3(way.x, 0, way.z).normalized()
	_speed = speed
	_brake = brake
	_time = 0.0
	_weight = 0.0
	_feet.clear()


func is_on() -> bool:
	return _time >= 0.0


func _ready() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	for key in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftArm", "RightArm", "LeftForeArm", "RightForeArm", "LeftUpLeg", "RightUpLeg", "LeftFoot", "RightFoot",
			"LeftToeBase", "RightToeBase"]:
		_bones[key] = skeleton.find_bone("mixamorig_" + key)


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or _bones.is_empty() or _gestures == null or _time < 0.0:
		return
	_time += delta
	# Si ya contesta con un ataque, le deja el cuerpo.
	if _combat.is_busy():
		_weight -= delta / FADE.z
	elif _time > TIME - FADE.y:
		_weight -= delta / FADE.y
	else:
		_weight = minf(_weight + delta / FADE.x, 1.0)
	if _weight <= 0.0 or _time >= TIME:
		_time = -1.0
		return
	_pose(skeleton, smoothstep(0.0, 1.0, _weight))


func _at(skeleton: Skeleton3D, key: String) -> Vector3:
	return skeleton.get_bone_global_pose(_bones[key]).origin


func _turn(skeleton: Skeleton3D, key: String, turn: Quaternion) -> void:
	HeroPose._apply(skeleton, _bones[key], turn)


## Valor de esas claves [segundo, valor] en `at`, sin pararse en ninguna.
static func _read(keys: Array, at: float) -> float:
	var last := keys.size() - 1
	if at <= keys[0][0]:
		return keys[0][1]
	if at >= keys[last][0]:
		return keys[last][1]
	var i := 0
	while at >= keys[i + 1][0]:
		i += 1
	var a: Array = keys[i]
	var b: Array = keys[i + 1]
	var pre: Array = keys[maxi(i - 1, 0)]
	var post: Array = keys[mini(i + 2, last)]
	var long: float = b[0] - a[0]
	return cubic_interpolate_in_time(a[1], b[1], pre[1], post[1], (at - a[0]) / long, long,
			pre[0] - a[0] if i > 0 else -long, post[0] - a[0] if i + 2 <= last else long * 2.0)


func _pose(skeleton: Skeleton3D, w: float) -> void:
	var frame := skeleton.global_transform
	var size := frame.basis.get_scale().x
	var way := frame.basis.orthonormalized().inverse() * _way
	var leg := _gestures._length(skeleton, "LeftLeg") + _gestures._length(skeleton, "LeftFoot")
	if _feet.is_empty():
		_lift_off(skeleton, frame, way)
	var clip := {}
	for side: String in _feet:
		clip[side] = skeleton.get_bone_global_pose(_bones[side + "Foot"])
	_step(skeleton, frame, size)

	# La cadera baja, va por delante de los pies y luego se queda atrás, frenando.
	var hips: int = _bones["Hips"]
	var center := (_at(skeleton, "LeftUpLeg") + _at(skeleton, "RightUpLeg")) / 2.0
	var open := Quaternion(Vector3.UP, deg_to_rad(OPEN) * way.x * sin(clampf(_time / TIME, 0.0, 1.0) * PI) * w)
	skeleton.set_bone_pose_position(hips, center + open * (skeleton.get_bone_pose_position(hips) - center)
			+ (way * _read(SHIFT, _time) + Vector3.DOWN * _read(DROP, _time)) * leg * w)
	_turn(skeleton, "Hips", _tip(way, _read(LEAN, _time) * HIPS * w) * open)
	for i in 3:
		var late := _read(LEAN, _time - LATE * (i + 1))
		_turn(skeleton, ["Spine", "Spine1", "Spine2"][i], _tip(way, late * (1.0 - HIPS) / 3.0 * w) * Quaternion.IDENTITY.slerp(open.inverse(), 1.0 / 3.0))
	var head := _tip(way, -_read(LEAN, _time - LATE * 3.0) * HEAD * 0.5 * w)
	_turn(skeleton, "Neck", head)
	_turn(skeleton, "Head", head)
	if not _combat.drawn:
		var up := sin(clampf(_time / TIME, 0.0, 1.0) * PI) * w
		for out: float in [1.0, -1.0]:
			var side := "Left" if out > 0.0 else "Right"
			_turn(skeleton, side + "Arm", Quaternion(Vector3.BACK, deg_to_rad(ARMS.x) * up * out))
			_turn(skeleton, side + "ForeArm", Quaternion(Vector3.RIGHT, -deg_to_rad(ARMS.y) * up))
	for side: String in _feet:
		_leg(skeleton, side, frame, clip[side], leg, w)


## Inclinación de esos grados hacia `way`.
func _tip(way: Vector3, degrees: float) -> Quaternion:
	var to := Vector3(way.x, 0, way.z if way.z > 0.0 else -way.z * BACKWARD)
	if to.length() < 0.01:
		return Quaternion.IDENTITY
	return Quaternion(Vector3.UP.cross(to).normalized(), deg_to_rad(degrees) * to.length())


## Qué pie abre y desde dónde sale cada uno.
func _lift_off(skeleton: Skeleton3D, frame: Transform3D, way: Vector3) -> void:
	var lead := "Left" if (way.x if absf(way.x) > absf(way.z) * 0.8 else way.z) > 0.0 else "Right"
	for side in ["Left", "Right"]:
		var foot := Foot.new()
		var pose := skeleton.get_bone_global_pose(_bones[side + "Foot"])
		foot.high = maxf(pose.origin.y - skeleton.get_bone_global_rest(_bones[side + "Foot"]).origin.y, 0.0)
		foot.from = frame * Vector3(pose.origin.x, 0, pose.origin.z)
		foot.at = foot.from
		foot.to = foot.from
		foot.was = frame.basis.get_rotation_quaternion() * pose.basis.get_rotation_quaternion()
		foot.time = LEAD if side == lead else TRAIL
		foot.lift = LIFT.x if side == lead else LIFT.y
		if foot.high > AIRBORNE:
			foot.time.x = 0.0
		_feet[side] = foot


## Mueve los pies que están en el aire hacia donde va a parar el cuerpo.
func _step(skeleton: Skeleton3D, frame: Transform3D, size: float) -> void:
	var facing := atan2(frame.basis.z.x, frame.basis.z.z)
	var push := maxf(_speed - _brake * _time, 0.0)
	# Lo que queda de empujón, y lo que anda aparte.
	var rest := push * push / (2.0 * _brake) + push * LAG
	var walk := travel - _way * clampf(travel.dot(_way), 0.0, push)
	var sword := _combat.kind == "espada" and _combat.drawn
	# Si va corriendo no cae en guardia ni con los pies abiertos: sigue la carrera.
	_running = walk.length() > RUNNING
	var guard := sword and not _running
	var stance: Vector2 = HeroStride.SWORD_STANCE if guard else STANCE
	for side: String in _feet:
		var foot: Foot = _feet[side]
		foot.from.y = frame.origin.y
		if _time <= foot.time.y or foot.at == foot.from:
			var left := side == "Left"
			var wide: float = HeroStride.SWORD_NARROW if _running else absf(skeleton.get_bone_global_rest(_bones[side + "Foot"]).origin.x) + stance.x
			var home := Vector3(wide if left else -wide, 0, stance.y if left else -stance.y)
			foot.to = frame * home + _way * rest + walk * maxf(foot.time.y - _time, 0.0)
			foot.yaw = facing + deg_to_rad((HeroStride.SWORD_FEET.x if left else HeroStride.SWORD_FEET.y) if guard else (TOE_OUT if left else -TOE_OUT))
		foot.at = foot.from.lerp(foot.to, _gone(foot))
		foot.at.y = frame.origin.y
		# Al acabar, los pasos siguen desde aquí.
		if _weight >= 1.0:
			_combat.stride.place(side, foot.at, foot.yaw)


## Parte del vuelo que lleva ese pie.
func _gone(foot: Foot) -> float:
	return smoothstep(foot.time.x, foot.time.y, _time)


func _leg(skeleton: Skeleton3D, side: String, frame: Transform3D, clip: Transform3D, leg: float, w: float) -> void:
	var foot: Foot = _feet[side]
	var inverse := frame.affine_inverse()
	var spin := frame.basis.get_rotation_quaternion().inverse()
	var gone := _gone(foot)
	var rest := skeleton.get_bone_global_rest(_bones[side + "Foot"])
	var toe := skeleton.get_bone_global_rest(_bones[side + "ToeBase"]).origin - rest.origin
	var ahead := Quaternion(Vector3.UP, foot.yaw) * Vector3.BACK
	# El talón se despega empujando, y la punta es lo último que deja el suelo.
	var pitch := deg_to_rad(HEEL) * smoothstep(-0.07, 0.03, _time - foot.time.x) * (1.0 - smoothstep(0.15, 0.85, gone)) if foot.time.x > 0.0 else 0.0
	var flat := Quaternion(Vector3.UP, foot.yaw) * rest.basis.get_rotation_quaternion()
	var turn := (spin * Quaternion(Vector3.UP.cross(ahead).normalized(), pitch) * foot.was.slerp(flat, smoothstep(0.0, 0.8, gone) if gone > 0.0 else 0.0)).normalized()
	var pivot := spin * (Quaternion(Vector3.UP, foot.yaw) * Vector3(0, -rest.origin.y, toe.z))
	var tilt := Quaternion((spin * Vector3.UP.cross(ahead)).normalized(), pitch)
	var to := inverse * foot.at + Vector3(0, rest.origin.y + foot.high * (1.0 - gone) + sin(gone * PI) * foot.lift * leg, 0) + pivot - tilt * pivot
	var joint := _at(skeleton, side + "UpLeg")
	if gone <= 0.0 and foot.time.x > _time and joint.distance_to(to) > leg * FULL:
		foot.time.x = _time
	to = clip.origin.lerp(HeroStride.soften(joint, to, leg), w)
	var out := 1.0 if side == "Left" else -1.0
	var pole := spin * ahead + Vector3(out * (0.06 if _running else 0.25), 0.1, 0)
	_gestures._two_bones(skeleton, side + "UpLeg", side + "Leg", side + "Foot", to, pole, w)
	_gestures._face(skeleton, _bones[side + "Foot"], clip.basis.get_rotation_quaternion().slerp(turn, w))
	if pitch > 0.0 and gone < 0.5:
		HeroPose._apply(skeleton, _bones[side + "ToeBase"], Quaternion(tilt.get_axis(), -pitch * 0.8 * w))
