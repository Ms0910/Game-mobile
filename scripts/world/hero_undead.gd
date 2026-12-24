class_name HeroUndead
extends SkeletonModifier3D
## Cómo se mueven los muertos (AdultModel.become). Sustituye al reposo, a andar y a correr de las personas: va detrás de HeroRun y
## delante de HeroCombat, que pone encima el arma.
## - Encorvado y torcido: un hombro caído, la cabeza colgando de lado, las rodillas dobladas.
## - Cojea: la pierna izquierda da el paso y la derecha va detrás a rastras, con el pie torcido. El paso va con lo que avanza el
##   cuerpo, en cualquier dirección, así que el pie que pisa no patina.
## - Avanza a tirones (lurch): se frena al arrastrar la pierna y se echa encima con la buena.
## - Los brazos cuelgan y se balancean solos (_dangle). No respira; de vez en cuando le da un espasmo (_twitch).
## - Al apuntar se endereza en parte (aiming).
## - Cae de rodillas y de bruces, y se levanta a tirones (crumple, que lo llama HeroReact).
##
## Espacio del esqueleto: arriba +Y, delante +Z, la izquierda del personaje +X. Ángulos en grados.

## Tronco: lo que se dobla hacia delante cada parte respecto a la vertical, quieto y andando.
const HUNCH := {"Hips": Vector2(6, 10), "Spine": Vector2(16, 20), "Spine1": Vector2(28, 33), "Spine2": Vector2(38, 43), "Neck": Vector2(44, 40),
	"Head": Vector2(30, 14)}
## Lo que se ladea hacia la derecha (el hombro caído) y lo que se gira.
const CROOKED := {"Hips": Vector2(3, 0), "Spine": Vector2(4, 2), "Spine1": Vector2(6, 4), "Spine2": Vector2(9, 6), "Neck": Vector2(4, 4),
	"Head": Vector2(-13, -4)}
## Parte de todo eso que se le quita al apuntar.
const STRAIGHTEN := 0.62
## Cómo sigue cada parte al paso: lo tarde que le llega (en partes del ciclo) y cuánto.
const FOLLOW := {"Hips": Vector2(0.0, 0.5), "Spine": Vector2(0.03, 0.7), "Spine1": Vector2(0.06, 0.9), "Spine2": Vector2(0.10, 1.0),
	"Neck": Vector2(0.17, 1.3), "Head": Vector2(0.24, 1.7)}
## Lo que el tronco se echa adelante, se ladea y se gira con cada paso.
const HEAVE := Vector3(6.0, 6.0, 7.0)

## Largo del ciclo (dos pasos, m): fijo y por cada m/s.
const CYCLE := Vector2(0.58, 0.36)
## Pierna buena y pierna que arrastra. stance: parte del ciclo en el suelo. front: dónde pisa, en partes del ciclo, por delante de
## la cadera. lift: lo que sube (m). toe: lo que mira hacia fuera. drag: lo que lleva el talón levantado en el aire. place: dónde
## se queda quieta (m: hacia fuera de su sitio, adelante).
const LEGS := {
	"Left": {"phase": 0.0, "stance": 0.60, "front": 0.32, "lift": 0.115, "toe": 9.0, "drag": 14.0, "place": Vector2(0.03, 0.07)},
	"Right": {"phase": 0.5, "stance": 0.43, "front": 0.18, "lift": 0.012, "toe": 34.0, "drag": 30.0, "place": Vector2(0.05, -0.09)},
}
## Largo de la pierna al que va la cadera, quieto y andando, y lo que se hunde sobre la mala (partes del largo).
const LOW := Vector2(0.94, 0.88)
const SINK := 0.040
## Lo que la cadera se carga de lado y se adelanta con cada tirón (m).
const SWAY := 0.045
const SURGE := 0.050
## Lo que cambia la velocidad en cada paso (lurch).
const LURCH := 0.42
## Girando en el sitio va cambiando de pie: m de paso por cada radián.
const SHUFFLE := 0.22

## Brazos: hacia delante, hacia fuera, codo y lo que cae la muñeca; quieto y andando. El izquierdo lleva el arco.
const ARMS := {
	"Left": {"forward": Vector2(6, 10), "out": Vector2(17, 20), "elbow": Vector2(20, 30), "wrist": Vector2(4, 4), "palm": Vector2(10, 10)},
	"Right": {"forward": Vector2(9, 30), "out": Vector2(9, 12), "elbow": Vector2(24, 58), "wrist": Vector2(20, 52), "palm": Vector2(25, 65)},
}
## Balanceo de los brazos: muelle, freno, y grados por segundo por cada m/s² del cuerpo.
const DANGLE := Vector3(48.0, 3.2, 26.0)
const DANGLE_MOST := 26.0
## Espasmos: cada cuánto (s), lo que tuercen la cabeza (cabeceo, giro, ladeo) y el tronco, y lo que duran. El muelle los hace secos.
const TWITCH_EVERY := Vector2(0.9, 3.4)
const TWITCH := Vector3(9.0, 15.0, 17.0)
const TWITCH_BODY := 0.28
const TWITCH_HOLD := Vector2(0.10, 0.65)
const TWITCH_SPRING := Vector2(520.0, 26.0)

## Segundos que tarda en caer y en levantarse, y tirones que da al levantarse.
const FALL_TIME := 1.1
const RISE_TIME := 2.3
const RISE_JERKS := 3.0

## Lo pone AdultModel: si está puesto, a dónde quiere ir (mundo) y si apunta.
var on := false
var travel := Vector3.ZERO
var aiming := false
## De 0 (de pie) a 1 (tumbado): lo pone HeroReact.
var fallen := 0.0
## Fase de la pierna buena: en 0 pisa.
var phase := 0.0

var _bones := {}
var _gestures: HeroGestures
var _combat: HeroCombat
var _last := Vector3.INF
var _facing := 0.0
var _moves := false
## Velocidad (espacio del esqueleto), la suavizada con la que se mide el paso, y cuánto anda (0 a 1).
var _speed := Vector3.ZERO
var _pace := 0.0
var _go := 0.0
var _way := Vector3.BACK
var _straight := 0.0
var _time := 0.0
var _leg := 1.0
var _swing := {"Left": Vector2.ZERO, "Right": Vector2.ZERO}
var _swing_speed := {"Left": Vector2.ZERO, "Right": Vector2.ZERO}
var _jolt := Vector3.ZERO
var _jolt_speed := Vector3.ZERO
var _jolt_to := Vector3.ZERO
var _jolt_wait := 1.0
var _jolt_hold := 0.0


func setup(skeleton: Skeleton3D, gestures: HeroGestures, combat: HeroCombat) -> void:
	_gestures = gestures
	_combat = combat
	for key in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head"]:
		_bones[key] = skeleton.find_bone("mixamorig_" + key)
	for side in ["Left", "Right"]:
		for key in ["Shoulder", "Arm", "ForeArm", "Hand", "UpLeg", "Leg", "Foot", "ToeBase"]:
			_bones[side + key] = skeleton.find_bone("mixamorig_" + side + key)
	_time = randf() * 20.0
	phase = randf()


## Por cuánto se multiplica su velocidad en este momento del paso.
func lurch() -> float:
	return 1.0 - LURCH * sin(TAU * phase) * _go * (1.0 - _straight)


## Un golpe también lo sacude.
func jolt(force: float) -> void:
	_jolt_speed += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 260.0 * force
	for side: String in _swing_speed:
		_swing_speed[side] += Vector2(randf_range(-1, 1), randf_range(0, 1)) * 190.0 * force


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if not on or skeleton == null or _bones.is_empty():
		return
	_time += delta
	_feel(skeleton, delta)
	_twitch(delta)
	_straight = lerpf(_straight, 1.0 if aiming else 0.0, 1.0 - exp(-delta * 7.0))
	_trunk(skeleton)
	for side: String in LEGS:
		_step(skeleton, side)
		_arm(skeleton, side)


# --- Lo que hace el cuerpo --------------------------------------------------------

## Mide lo que avanza y hace pasar la fase con ello.
func _feel(skeleton: Skeleton3D, delta: float) -> void:
	var frame := skeleton.global_transform
	var size := frame.basis.get_scale().x
	var facing := atan2(frame.basis.z.x, frame.basis.z.z)
	var turn := 0.0
	var moved := Vector3.ZERO
	if _last != Vector3.INF and delta > 0.0:
		moved = (frame.origin - _last) / delta
		moved.y = 0.0
		turn = angle_difference(_facing, facing) / delta
	_last = frame.origin
	_facing = facing
	if moved.length() > 20.0:
		# Ha aparecido en otro sitio.
		moved = Vector3.ZERO
		turn = 0.0
	_moves = _moves or moved.length() > 0.2
	if not _moves:
		moved = travel
	var local := Quaternion(Vector3.UP, -facing) * moved / size
	var was := _speed
	_speed = _speed.lerp(local, 1.0 - exp(-delta * 18.0))
	var speed := _speed.length()
	_pace = lerpf(_pace, speed, 1.0 - exp(-delta * 4.0))
	_go = lerpf(_go, smoothstep(0.08, 0.7, speed), 1.0 - exp(-delta * 9.0))
	if speed > 0.15:
		_way = _way.slerp(_speed / speed, 1.0 - exp(-delta * 10.0)).normalized() if _way.dot(_speed) > -0.98 * speed else _speed / speed
	phase = fposmod(phase + (speed + absf(turn) * SHUFFLE * (1.0 - _go)) * delta / _cycle(), 1.0)
	if delta > 0.0:
		_dangle((_speed - was) / delta, delta)


func _cycle() -> float:
	return CYCLE.x + CYCLE.y * _pace


## Los brazos se quedan atrás cuando el cuerpo da el tirón, y siguen solos.
func _dangle(push: Vector3, delta: float) -> void:
	push = push.limit_length(18.0)
	var steps := maxi(ceili(delta / 0.017), 1)
	for side: String in _swing:
		var out := 1.0 if side == "Left" else -1.0
		var force := Vector2(-push.z, -push.x * out) * DANGLE.z
		for i in steps:
			_swing_speed[side] += (force - _swing[side] * DANGLE.x - _swing_speed[side] * DANGLE.y) * delta / steps
			_swing[side] = (_swing[side] + _swing_speed[side] * delta / steps).limit_length(DANGLE_MOST)


func _twitch(delta: float) -> void:
	_jolt_wait -= delta
	_jolt_hold -= delta
	if _jolt_wait <= 0.0:
		_jolt_wait = randf_range(TWITCH_EVERY.x, TWITCH_EVERY.y)
		_jolt_hold = randf_range(TWITCH_HOLD.x, TWITCH_HOLD.y)
		_jolt_to = Vector3(randf_range(-1, 0.4), randf_range(-1, 1), randf_range(-1, 1)) * TWITCH
		_swing_speed["Left" if randf() < 0.3 else "Right"] += Vector2(randf_range(-1, 1), 0.4) * 120.0
	elif _jolt_hold <= 0.0:
		_jolt_to = Vector3.ZERO
	var steps := maxi(ceili(delta / 0.008), 1)
	for i in steps:
		_jolt_speed += ((_jolt_to - _jolt) * TWITCH_SPRING.x - _jolt_speed * TWITCH_SPRING.y) * delta / steps
		_jolt += _jolt_speed * delta / steps
	_jolt = _jolt.limit_length(34.0)


## Una onda por ciclo, que llega arriba en la fase `top`.
func _wave(top: float) -> float:
	return cos(TAU * (phase - top))


func _trunk(skeleton: Skeleton3D) -> void:
	_leg = _at(skeleton, "LeftUpLeg").distance_to(_at(skeleton, "LeftLeg")) + _at(skeleton, "LeftLeg").distance_to(_at(skeleton, "LeftFoot"))
	# Tumbado, el cuerpo queda recto; apuntando, casi.
	var bent := (1.0 - STRAIGHTEN * _straight) * (1.0 - fallen)
	var heave := _go * (1.0 - 0.6 * _straight) * (1.0 - fallen)
	# Se bambolea un poco aunque esté quieto.
	var drift := Vector2(sin(_time * 0.83) + 0.5 * sin(_time * 1.9 + 1.0), sin(_time * 0.61 + 2.0) + 0.5 * sin(_time * 1.43)) * 1.7 * (1.0 - fallen)
	# Andando hacia atrás o de lado se echa menos hacia delante.
	var ahead := lerpf(0.35, 1.0, clampf(_way.z * 0.5 + 0.5, 0.0, 1.0))
	for key: String in HUNCH:
		var hunch: Vector2 = HUNCH[key]
		var crooked: Vector2 = CROOKED[key]
		var follow: Vector2 = FOLLOW[key]
		var late := follow.x
		var pitch := lerpf(hunch.x, hunch.y, _go * ahead) * bent + HEAVE.x * _wave(0.92 + late) * follow.y * heave + drift.x * follow.y
		var roll := -crooked.x * bent - HEAVE.y * _wave(0.78 + late) * follow.y * heave + drift.y * follow.y
		var turn := -crooked.y * bent + HEAVE.z * _wave(0.05 + late) * follow.y * heave
		var part := 1.0 if key == "Head" else 0.6 if key == "Neck" else TWITCH_BODY * follow.y if key != "Hips" else 0.0
		part *= (1.0 - 0.55 * _straight) * (1.0 - fallen)
		pitch += _jolt.x * part
		turn += _jolt.y * part
		roll += _jolt.z * part
		_face(skeleton, key, HeroRun._turned(pitch, turn, roll))
		if key == "Hips":
			_seat(skeleton)
	for key in ["Spine2", "Neck", "LeftShoulder", "RightShoulder"]:
		# No respira.
		skeleton.set_bone_pose_scale(_bones[key], Vector3.ONE)


## Pone la cadera: baja, sobre todo al cargar en la pierna mala, y a tirones.
func _seat(skeleton: Skeleton3D) -> void:
	var bone: int = _bones["Hips"]
	var center := (_at(skeleton, "LeftUpLeg") + _at(skeleton, "RightUpLeg")) / 2.0
	var ankle := skeleton.get_bone_global_rest(_bones["LeftFoot"]).origin.y
	var bad := maxf(_wave(0.78), 0.0) * _go
	var want := Vector3(lerpf(0.012, SWAY * _wave(0.30), _go), ankle + _leg * (lerpf(LOW.x, LOW.y, _go) - SINK * bad), 0.0)
	want += _way * SURGE * _wave(0.02) * _go
	skeleton.set_bone_pose_position(bone, skeleton.get_bone_pose_position(bone) + want - center)


# --- Piernas ----------------------------------------------------------------------

func _step(skeleton: Skeleton3D, side: String) -> void:
	var how: Dictionary = LEGS[side]
	var out := 1.0 if side == "Left" else -1.0
	var p := fposmod(phase + float(how["phase"]), 1.0)
	var stance: float = how["stance"]
	var front: float = how["front"]
	var rest := skeleton.get_bone_global_rest(_bones[side + "Foot"]).origin
	var place: Vector2 = how["place"]
	var still := Vector3(rest.x + out * place.x, 0, rest.z + place.y)
	var along := 0.0
	var lift := 0.0
	var pitch := 0.0
	var drag: float = how["drag"]
	if p < stance:
		# Pisa: se queda en el suelo mientras el cuerpo pasa por encima.
		along = front - p
		pitch = drag * smoothstep(stance * 0.55, stance, p)
	else:
		var u := (p - stance) / (1.0 - stance)
		# La buena sale despacio y cae de golpe.
		along = lerpf(front - stance, front, smoothstep(0.0, 1.0, pow(u, 0.85)))
		lift = float(how["lift"]) * pow(sin(pow(u, 1.25) * PI), 1.2)
		pitch = drag * (1.0 - smoothstep(0.55, 1.0, u))
	# Girando en el sitio solo levanta los pies.
	var walk := Vector3(rest.x + out * place.x * 0.5, 0, rest.z + (0.0 if side == "Left" else -0.03)) + _way * along * _cycle()
	var at := still.lerp(walk, _go)
	pitch *= _go
	lift *= maxf(_go, 0.4 if p >= stance else 0.0) if _go > 0.02 or absf(lift) < 0.004 else 0.35
	var yaw := Quaternion(Vector3.UP, deg_to_rad(float(how["toe"]) * out))
	var toe := skeleton.get_bone_global_rest(_bones[side + "ToeBase"]).origin - rest
	var tip := Quaternion(Vector3.RIGHT, deg_to_rad(pitch))
	var pivot := Vector3(0, toe.y, toe.z)
	var to := at + Vector3(0, rest.y + lift, 0) + yaw * (pivot - tip * pivot)
	for key in ["UpLeg", "Leg", "Foot", "ToeBase"]:
		var bone: int = _bones[side + key]
		skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_rest(bone).basis.get_rotation_quaternion())
	var joint := _at(skeleton, side + "UpLeg")
	to = HeroStride.soften(joint, to, _leg)
	# La rodilla mala se mete hacia dentro.
	var knee := yaw * Vector3.RIGHT if side == "Left" else Quaternion(Vector3.UP, deg_to_rad(10.0)) * Vector3.RIGHT
	_gestures._two_bones(skeleton, side + "UpLeg", side + "Leg", side + "Foot", to, (to - joint).normalized().cross(knee), 1.0)
	_face(skeleton, side + "Foot", yaw * tip)
	if pitch > 0.0:
		HeroPose._apply(skeleton, _bones[side + "ToeBase"], Quaternion(yaw * Vector3.RIGHT, -deg_to_rad(pitch) * 0.8))


# --- Brazos -----------------------------------------------------------------------

## Cuelgan hacia el suelo, no siguen al tronco. Las cuentas del codo, como en HeroRun._arm.
func _arm(skeleton: Skeleton3D, side: String) -> void:
	var out := 1.0 if side == "Left" else -1.0
	var how: Dictionary = ARMS[side]
	var reach := _go * clampf(_way.z + 0.4, 0.0, 1.0)
	var value := func(key: String) -> float: return lerpf((how[key] as Vector2).x, (how[key] as Vector2).y, reach)
	var swing: Vector2 = _swing[side]
	var beat := _wave(0.15 if side == "Left" else 0.55) * _go
	var forward := deg_to_rad(value.call("forward") + swing.x + beat * 9.0)
	var wide := deg_to_rad(value.call("out") + swing.y * 0.6)
	var shoulder: int = _bones[side + "Shoulder"]
	skeleton.set_bone_pose_rotation(shoulder, skeleton.get_bone_rest(shoulder).basis.get_rotation_quaternion())
	# Hombros caídos y echados hacia delante.
	HeroPose._apply(skeleton, shoulder, Quaternion(Vector3.BACK, -out * deg_to_rad(7.0 if side == "Left" else 13.0)) * Quaternion(Vector3.UP, -out * deg_to_rad(14.0)))
	var down := Quaternion(Vector3.RIGHT, -forward) * (Quaternion(Vector3.BACK, out * wide) * Vector3.DOWN)
	var front := Quaternion(Vector3.UP, -out * deg_to_rad(14.0)) * Quaternion(Vector3.RIGHT, -forward) * Vector3.BACK
	front = (front - down * front.dot(down)).normalized()
	var bone: int = _bones[side + "Arm"]
	var rest := (skeleton.get_bone_global_rest(_bones[side + "ForeArm"]).origin - skeleton.get_bone_global_rest(bone).origin).normalized()
	var ahead := (Vector3.BACK - rest * Vector3.BACK.dot(rest)).normalized()
	var turn := (Basis(down, front, down.cross(front)) * Basis(rest, ahead, rest.cross(ahead)).inverse()).get_rotation_quaternion()
	_face(skeleton, side + "Arm", turn)
	var hinge := down.cross(front)
	var bend := Quaternion(hinge, deg_to_rad(maxf(value.call("elbow") + swing.x * 0.7 + beat * 6.0, 4.0)))
	var along := bend * down
	var palm := out * deg_to_rad(value.call("palm"))
	_face(skeleton, side + "ForeArm", Quaternion(along, palm * 0.5) * bend * turn)
	# La mano cae muerta de la muñeca.
	_face(skeleton, side + "Hand", Quaternion(hinge, -deg_to_rad(value.call("wrist") - swing.x * 0.8)) * Quaternion(along, palm) * bend * turn)


# --- Caer y levantarse ------------------------------------------------------------

## Lo tumbado que está con `amount` (0 a 1): cae cada vez más deprisa y se levanta a tirones.
static func progress(amount: float, down: bool) -> float:
	if down:
		return pow(amount, 1.35)
	return clampf(amount - sin(amount * TAU * RISE_JERKS) / (TAU * RISE_JERKS) * 0.85, 0.0, 1.0)


## De pie (0) a de bruces (1): se le doblan las rodillas, cae sobre ellas y luego de cara.
func crumple(skeleton: Skeleton3D, p: float) -> void:
	fallen = smoothstep(0.35, 1.0, p)
	var kneel := smoothstep(0.0, 0.5, p)
	var topple := smoothstep(0.42, 1.0, p)
	var feet := {}
	for side in ["Left", "Right"]:
		feet[side] = skeleton.get_bone_global_pose(_bones[side + "Foot"])
	var thigh := _gestures._length(skeleton, "LeftLeg")
	var shin := _gestures._length(skeleton, "LeftFoot")
	var hips: int = _bones["Hips"]
	var from := _at(skeleton, "Hips")
	var high := lerpf(lerpf(from.y, thigh * 0.93, kneel), 0.125, topple)
	# De rodillas queda algo adelantado, y al caer, más.
	var at := Vector3(from.x, high, from.z + shin * 0.35 * kneel + thigh * 0.55 * topple)
	skeleton.set_bone_pose_position(hips, skeleton.get_bone_pose_position(hips) + at - from)
	HeroPose._apply(skeleton, hips, Quaternion(Vector3.BACK, deg_to_rad(5.0) * topple) * Quaternion(Vector3.RIGHT, deg_to_rad(86.0 * topple - 8.0 * sin(kneel * PI))))
	# El tronco se vence al caer de rodillas y queda recto en el suelo.
	var slump := deg_to_rad(9.0) * sin(clampf(p / 0.8, 0.0, 1.0) * PI)
	for key in ["Spine", "Spine1", "Spine2"]:
		HeroPose._apply(skeleton, _bones[key], Quaternion(Vector3.RIGHT, slump - deg_to_rad(2.0) * topple))
	for side: String in feet:
		var out := 1.0 if side == "Left" else -1.0
		var foot: Transform3D = feet[side]
		var joint := _at(skeleton, side + "UpLeg")
		var down := Vector3(joint.x + out * 0.05, 0.10, joint.z - shin * 0.93)
		# Una pierna queda estirada y la otra, encogida hacia fuera.
		var flat := Vector3(joint.x + out * (0.08 if side == "Left" else 0.20), 0.10, joint.z - (thigh + shin) * (0.95 if side == "Left" else 0.76))
		var to := foot.origin.lerp(down, smoothstep(0.12, 0.5, p)).lerp(flat, topple)
		var pole := Vector3(0, 0, 1).lerp(Vector3(out * (0.15 if side == "Left" else 1.4), -1.0, 0.1), topple)
		_gestures._two_bones(skeleton, side + "UpLeg", side + "Leg", side + "Foot", to, pole, 1.0)
		var bend := deg_to_rad(lerpf(0.0, 118.0, smoothstep(0.12, 0.5, p)) + 24.0 * topple)
		_gestures._face(skeleton, _bones[side + "Foot"], Quaternion(Vector3.UP, out * 0.25 * topple) * Quaternion(Vector3.RIGHT, bend) * foot.basis.get_rotation_quaternion())
	# La cabeza cae de lado.
	var up := skeleton.get_bone_global_pose(_bones["Head"]).basis.y.normalized()
	HeroPose._apply(skeleton, _bones["Head"], Quaternion(up, deg_to_rad(48.0) * topple))
	HeroPose._apply(skeleton, _bones["Neck"], Quaternion(Vector3.RIGHT, -deg_to_rad(14.0) * topple))
	_sprawl(skeleton, smoothstep(0.35, 0.95, p), smoothstep(0.05, 0.42, p))


## Un brazo queda estirado hacia delante, como si aún quisiera agarrar algo; el del arma, al lado, y se tumba antes
## (`laid`), para que el arco no se clave en el suelo.
func _sprawl(skeleton: Skeleton3D, k: float, laid: float) -> void:
	if laid <= 0.0:
		return
	var arm := _gestures._length(skeleton, "LeftForeArm") + _gestures._length(skeleton, "LeftHand")
	var armed: String = HeroCombat.MAIN.get(_combat.kind, "") if _combat.drawn else ""
	for side in ["Left", "Right"]:
		var out := 1.0 if side == "Left" else -1.0
		var shoulder := _at(skeleton, side + "Arm")
		var to := shoulder + (Vector3(out * 0.62, 0, 0.45) if side == armed else Vector3(out * 0.22, 0, 0.88)) * arm
		to.y = 0.07 if side != armed else maxf(0.07, shoulder.y - arm * 0.93)
		var pole := Vector3(out, 0.35, 0.0)
		if side == armed:
			var y := Vector3(out * 0.45, 0.0, 0.89).normalized()
			var x := Vector3(out * 0.89, 0.0, -0.45).normalized()
			_combat._hold(skeleton, side, Transform3D(Basis(x, y, x.cross(y)), to), pole, laid)
		else:
			var hand := _at(skeleton, side + "Hand")
			_gestures._two_bones(skeleton, side + "Arm", side + "ForeArm", side + "Hand", hand.lerp(to, k), pole, k)


# --- Cuentas ----------------------------------------------------------------------

func _at(skeleton: Skeleton3D, key: String) -> Vector3:
	return skeleton.get_bone_global_pose(_bones[key]).origin


## Deja el hueso girado `turn` respecto a como está en la malla (espacio del esqueleto).
func _face(skeleton: Skeleton3D, key: String, turn: Quaternion) -> void:
	var bone: int = _bones[key]
	_gestures._face(skeleton, bone, turn * skeleton.get_bone_global_rest(bone).basis.get_rotation_quaternion())
