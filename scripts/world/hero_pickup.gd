class_name HeroPickup
extends SkeletonModifier3D
## Recoger algo del suelo con el cuerpo adulto: baja, lo coge con una mano, se levanta y se lo guarda en el cinto. Va entre
## HeroCombat y HeroGestures, que después ponen la mirada, los dedos y la ropa sobre esta postura. No sabe qué se coge:
## avisa con `took` cuando la mano se cierra y con `stashed` cuando llega al cinto.
##
## Cada complexión lo hace a su manera (STYLES), en los mismos tiempos:
## - Masculina: hinca la rodilla del lado de la mano y se apoya en la otra.
## - Femenina: se acuclilla de puntillas, con las rodillas juntas y a un lado, y la espalda más recta.
##
## Espacio del esqueleto: arriba +Y, delante +Z, la izquierda del personaje +X. Los largos van en largos de pierna.

## La mano se ha cerrado, y ha llegado al cinto.
signal took
signal stashed

## Segundos: abajo del todo, se cierra la mano, empieza a subir, llega al cinto, y de pie.
const DOWN := 0.42
const TAKE := 0.50
const RISE := 0.58
const STASH := 0.98
const END := 1.24
## Cuándo sale la mano hacia el suelo, y desde qué altura (de 0, de pie, a 1) ya se puede echar a andar.
const HAND_GO := 0.08
const FREE := 0.30
## A qué distancia del cuerpo tiene que estar lo que se coge (m del esqueleto).
const STANCE := 0.50
## Cinto, desde la cadera: hacia el lado de la mano, arriba y adelante (m).
const BELT := Vector3(0.19, 0.07, 0.13)
## Dónde lleva la varita, desde la rodilla: hacia fuera, arriba y adelante (m).
const WAND_ASIDE := Vector3(0.17, -0.10, -0.04)
## Lo que se levanta el pie al cambiar de sitio.
const FOOT_LIFT := 0.05
## Parte del brazo que usa como mucho para llegar: lo demás lo pone la espalda.
const ARM_USE := 0.90
## Segundos que tarda en deshacerse si lo cortan.
const DROP_TIME := 0.22

## «drop», «back»: lo que baja y se echa atrás la cadera. «hips», «spine»: lo que se inclinan (grados). «twist», «side»: lo que
## gira y se ladea el tronco hacia la mano. «near», «far»: el pie del lado de la mano y el otro: dónde va la punta (hacia fuera y
## adelante), lo que gira hacia fuera, lo que sube el talón (grados) y hacia dónde va la rodilla. «rest»: dónde se apoya la
## otra mano, desde esa rodilla hacia la cadera (parte del muslo) y por encima (m).
const STYLES := {
	"masculino": {"drop": 0.50, "back": 0.02, "hips": 26.0, "spine": 30.0, "twist": 16.0, "side": 5.0, "head": -16.0,
		"near": {"at": Vector2(0.02, -0.46), "yaw": 4.0, "heel": 62.0, "knee": Vector3(0.12, -0.5, 1.0)},
		"far": {"at": Vector2(0.05, 0.40), "yaw": 8.0, "heel": 0.0, "knee": Vector3(0.18, 0.3, 1.0)},
		"rest": Vector2(0.22, 0.075)},
	"femenino": {"drop": 0.60, "back": 0.10, "hips": 18.0, "spine": 32.0, "twist": 12.0, "side": 3.0, "head": -12.0,
		"near": {"at": Vector2(-0.03, -0.16), "yaw": -10.0, "heel": 48.0, "knee": Vector3(-0.30, 0.1, 1.0)},
		"far": {"at": Vector2(-0.02, 0.14), "yaw": 12.0, "heel": 14.0, "knee": Vector3(0.28, 0.3, 1.0)},
		"rest": Vector2(0.12, 0.06)},
}

## La de su complexión (la pone AdultModel).
var style: Dictionary = STYLES["masculino"]
## Mano que coge.
var side := "Right"
## Se levanta más deprisa si quiere andar.
var hurry := false

var _gestures: HeroGestures
var _combat: HeroCombat
var _bones := {}
var _point := Vector3.ZERO
## Tiempo del gesto; menos de 0, no hay.
var _time := -1.0
var _took := false
var _stashed := false
## Cuánto manda: baja a 0 si lo cortan.
var _weight := 1.0
var _cut := false


func setup(gestures: HeroGestures, combat: HeroCombat) -> void:
	_gestures = gestures
	_combat = combat


## Empieza a coger lo que hay en ese punto del mundo.
func start(point: Vector3, hand: String) -> void:
	_point = point
	side = hand
	_time = 0.0
	_took = false
	_stashed = false
	_weight = 1.0
	_cut = false
	hurry = false


## Lo deja a medias (un golpe).
func cancel() -> void:
	_cut = true


func is_on() -> bool:
	return _time >= 0.0 and not _cut


## Aún no puede andar: está agachado.
func is_planted() -> bool:
	return is_on() and (_time < RISE or _low() > FREE)


## Postura de los dedos de esa mano ("": la que tuviera).
func hand_pose(which: String) -> String:
	if not is_on() or which != side or _time < HAND_GO:
		return ""
	if _time < TAKE - 0.08:
		return "abierta"
	return "agarre" if _time < STASH + 0.06 else ""


func _ready() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	for key in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "LeftArm", "RightArm", "LeftHand", "RightHand", "LeftHandMiddle1", "RightHandMiddle1", "LeftUpLeg", "RightUpLeg",
			"LeftLeg", "RightLeg", "LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase"]:
		_bones[key] = skeleton.find_bone("mixamorig_" + key)


func _at(skeleton: Skeleton3D, key: String) -> Vector3:
	return skeleton.get_bone_global_pose(_bones[key]).origin


func _turn(skeleton: Skeleton3D, key: String, axis: Vector3, degrees: float) -> void:
	HeroPose._apply(skeleton, _bones[key], Quaternion(axis, deg_to_rad(degrees)))


## Lo agachado que está: 0 de pie, 1 abajo.
func _low() -> float:
	return smoothstep(0.0, DOWN, _time) * (1.0 - smoothstep(RISE, END - 0.10, _time))


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or _bones.is_empty() or _gestures == null or _time < 0.0:
		return
	if _cut:
		_weight -= delta / DROP_TIME
	else:
		_time += delta * (1.6 if hurry and _time > RISE else 1.0)
	if _weight <= 0.0 or _time >= END:
		_time = -1.0
		return
	if not _cut and not _took and _time >= TAKE:
		_took = true
		_emit.call_deferred("took")
	if not _cut and not _stashed and _time >= STASH:
		_stashed = true
		_emit.call_deferred("stashed")
	_pose(skeleton, smoothstep(0.0, 1.0, _weight))


func _emit(what: String) -> void:
	emit_signal(what)


func _pose(skeleton: Skeleton3D, w: float) -> void:
	var low := _low() * w
	var out := 1.0 if side == "Left" else -1.0
	var other := "Right" if side == "Left" else "Left"
	var leg := _gestures._length(skeleton, "LeftLeg") + _gestures._length(skeleton, "LeftFoot")
	var feet := {}
	for key: String in [side, other]:
		feet[key] = skeleton.get_bone_global_pose(_bones[key + "Foot"])
	var hand := _at(skeleton, side + "Hand")
	var spare := _at(skeleton, other + "Hand")

	var hips: int = _bones["Hips"]
	skeleton.set_bone_pose_position(hips, skeleton.get_bone_pose_position(hips) + Vector3(0, -float(style["drop"]), -float(style["back"])) * leg * low)
	_turn(skeleton, "Hips", Vector3.RIGHT, float(style["hips"]) * low)
	_leg(skeleton, side, style["near"], feet[side], leg, w)
	_leg(skeleton, other, style["far"], feet[other], leg, w)

	# El tronco: se inclina, y el hombro de la mano que coge va por delante.
	for key in ["Spine", "Spine1", "Spine2"]:
		HeroPose._apply(skeleton, _bones[key], Quaternion(Vector3.UP, deg_to_rad(-out * float(style["twist"])) * low / 3.0)
				* Quaternion(Vector3.BACK, deg_to_rad(-out * float(style["side"])) * low / 3.0)
				* Quaternion(Vector3.RIGHT, deg_to_rad(float(style["spine"])) * low / 3.0))
	var item := skeleton.global_transform.affine_inverse() * _point
	var reach := _gestures._length(skeleton, side + "ForeArm") + _gestures._length(skeleton, side + "Hand")
	var palm := _gestures._length(skeleton, side + "HandMiddle1")
	_bend_to(skeleton, item, (reach + palm) * ARM_USE, low)
	_turn(skeleton, "Neck", Vector3.RIGHT, float(style["head"]) * low)

	# La mano: al suelo, al cinto y a su sitio.
	var shoulder := _at(skeleton, side + "Arm")
	var ground := item - (item - shoulder).normalized() * palm
	var belt := skeleton.get_bone_global_pose(hips).origin + Vector3(BELT.x * out, BELT.y, BELT.z)
	var go := smoothstep(HAND_GO, TAKE - 0.04, _time)
	var up := smoothstep(RISE - 0.04, STASH, _time)
	var goal := ground.lerp(belt, up)
	# Sube por delante del cuerpo y no a través de la rodilla.
	goal += Vector3(out * 0.05, 0.02, 0.12) * sin(up * PI)
	var amount := go * (1.0 - smoothstep(STASH, END, _time)) * w
	_gestures._two_bones(skeleton, side + "Arm", side + "ForeArm", side + "Hand", hand.lerp(goal, amount),
			Vector3(out * 0.8, -0.1, -0.7), amount)
	# La muñeca se dobla para que los dedos vayan al saquito.
	var wrist := _at(skeleton, side + "Hand")
	var now := (_at(skeleton, side + "HandMiddle1") - wrist).normalized()
	var toward := Quaternion(now, (item - wrist).normalized())
	HeroPose._apply(skeleton, _bones[side + "Hand"], Quaternion.IDENTITY.slerp(toward, amount * (1.0 - up)))

	# La otra se apoya en su rodilla.
	var knee := _at(skeleton, other + "Leg")
	var thigh := _at(skeleton, other + "UpLeg")
	var lean: Vector2 = style["rest"]
	var on := knee.lerp(thigh, lean.x) + Vector3(0, lean.y, 0)
	var rest := smoothstep(0.35, 1.0, low)
	if _combat.drawn and HeroCombat.MAIN.get(_combat.kind, "") == other:
		# Con la varita no se apoya: la lleva por fuera de la rodilla, apuntando hacia delante, para no clavársela.
		var y := Vector3(-out * 0.42, -0.10, 0.90).normalized()
		var x := Vector3(-out * 0.35, -0.94, 0.0)
		x = (x - y * x.dot(y)).normalized()
		_combat._hold(skeleton, other, Transform3D(Basis(x, y, x.cross(y)), knee + Vector3(-out * WAND_ASIDE.x, WAND_ASIDE.y, WAND_ASIDE.z)),
				Vector3(-out * 0.6, -0.4, -0.7), smoothstep(0.0, 0.8, low))
		return
	_gestures._two_bones(skeleton, other + "Arm", other + "ForeArm", other + "Hand", spare.lerp(on, rest), Vector3(-out * 0.9, 0.0, -0.5), rest)


## Lleva la punta del pie a su sitio de «how» y la pierna detrás. Con el talón en alto, el pie gira sobre la punta.
func _leg(skeleton: Skeleton3D, which: String, how: Dictionary, clip: Transform3D, leg: float, w: float) -> void:
	var out := 1.0 if which == "Left" else -1.0
	# Los pies cambian de sitio antes de que baje el cuerpo, y vuelven cuando ya casi está de pie.
	var step := smoothstep(0.0, DOWN * 0.8, _time) * (1.0 - smoothstep(RISE + 0.12, END, _time)) * w
	var low := _low() * w
	var rest := skeleton.get_bone_global_rest(_bones[which + "Foot"])
	var toe := skeleton.get_bone_global_rest(_bones[which + "ToeBase"]).origin - rest.origin
	var at: Vector2 = how["at"]
	var ball := Vector3(rest.origin.x + out * at.x * leg, rest.origin.y + toe.y, rest.origin.z + toe.z + at.y * leg)
	var turn := Quaternion(Vector3.UP, deg_to_rad(out * float(how["yaw"]))) * Quaternion(Vector3.RIGHT, deg_to_rad(float(how["heel"])) * low)
	var ankle := ball - turn * toe
	var to := clip.origin.lerp(ankle, step) + Vector3(0, sin(step * PI) * FOOT_LIFT * (1.0 - low * 0.6), 0)
	var knee: Vector3 = how["knee"]
	_gestures._two_bones(skeleton, which + "UpLeg", which + "Leg", which + "Foot", to, Vector3(out * knee.x, knee.y, knee.z), step)
	_gestures._face(skeleton, _bones[which + "Foot"], clip.basis.get_rotation_quaternion().slerp(turn * rest.basis.get_rotation_quaternion(), step))
	# Los dedos siguen en el suelo al levantar el talón.
	HeroPose._apply(skeleton, _bones[which + "ToeBase"], Quaternion(turn * Vector3.RIGHT, -deg_to_rad(float(how["heel"])) * 0.8 * low * step))


## Si el brazo no llega (está algo lejos o más abajo), la espalda pone lo que falta.
func _bend_to(skeleton: Skeleton3D, item: Vector3, reach: float, low: float) -> void:
	var total := 0.0
	for i in 4:
		var short := _at(skeleton, side + "Arm").distance_to(item) - reach
		if short <= 0.0 or total > 30.0:
			return
		var more := minf(rad_to_deg(short / 0.42), 14.0)
		total += more
		for key in ["Spine", "Spine1", "Spine2"]:
			_turn(skeleton, key, Vector3.RIGHT, more * low / 3.0)
