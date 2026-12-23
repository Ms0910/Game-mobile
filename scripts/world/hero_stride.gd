class_name HeroStride
extends RefCounted
## Piernas, cadera y tronco mientras se dispara con el arco o la varita (lo usa HeroCombat). Se apunta a un sitio y se anda hacia
## otro, así que no vale el clip de andar: cada pie se planta en el suelo del mundo y no se mueve de ahí hasta que da
## el paso siguiente, hacia donde va el cuerpo. Con eso salen los pasos en cualquier dirección, arrancar, parar y
## recolocarse al girar en el sitio.
## - La cadera gira hacia donde menos se cruzan las piernas (HIPS_WAY) y sigue al paso.
## - El tronco va encima con un muelle: se inclina al arrancar, se pasa un poco al parar y encaja el disparo.
##
## Espacio del esqueleto: arriba +Y, delante +Z, la izquierda del personaje +X. Los pies se guardan en el mundo.

## Rapidez con la que las piernas dejan los clips y vuelven a ellos.
const FADE_IN := 6.0
const FADE_OUT := 4.5
## Giro de la cadera (grados, a la izquierda) según hacia dónde se anda, cada 45° desde delante y hacia la izquierda.
## Con el arco el pecho mira a la derecha (se tira de lado): hacia allí y hacia delante se anda de frente; hacia el otro
## lado y hacia atrás, de espaldas. Con la varita va de mirar a la derecha (cargando) a mirar a la izquierda (en guardia y
## al lanzar, con ese hombro por delante), y se pasa de una a otra.
const HIPS_WAY := {
	"arco": [-28.0, -10.0, -64.0, -45.0, -30.0, -72.0, -76.0, -50.0],
	"varita": [-4.0, 22.0, -42.0, -32.0, -8.0, 24.0, -46.0, -32.0],
	"duelo": [16.0, 34.0, 50.0, -8.0, 14.0, 30.0, 48.0, 4.0],
}
## Quieto, la parte del giro del tronco que hace la cadera, y la del pie de delante y la del de atrás.
const HIPS_STILL := 0.4
const FEET_STILL := Vector2(0.35, 1.1)
## Rapidez con la que la cadera sigue al cuerpo, y lo más que se separa del pecho (grados).
const HIPS_RATE := 9.0
const HIPS_MOST := 78.0
## Pies quietos (m): lo que se separan de como están en la malla, hacia los lados y hacia delante o atrás.
const STANCE := Vector2(0.035, 0.17)
## Andando, a qué distancia del centro pisan, y lo que miran hacia fuera (grados).
const WIDTH := 0.10
const TOE_OUT := 7.0
## Largo del paso (m): fijo y por cada m/s. Y lo que puede durar.
const STEP := Vector2(0.31, 0.13)
const STEP_TIME := Vector2(0.24, 0.42)
## Parte del paso con los dos pies en el suelo.
const BOTH := 0.12
## Velocidad de la que no baja la cuenta de dónde pisar al frenar (m/s).
const SLOWEST := 1.0
## Lo que se puede alejar de su sitio el pie apoyado antes de que el otro se dé prisa (m, desde y hasta), y cuánta.
const FAR := Vector2(0.36, 0.58)
const HURRY := 1.2
## Lo que sube el pie (m): fijo y por cada m/s.
const LIFT := Vector2(0.045, 0.022)
## Quieto: cuánto se tiene que ir un pie de su sitio para dar un paso (m; girado, 0,01 m por cada 2,5°) y lo que tarda.
const SETTLE := 0.055
const SETTLE_TIME := 0.24
## Lo que baja la cadera quieto y andando, y lo que se estira la pierna como mucho.
const CROUCH := Vector2(0.035, 0.066)
const STRETCH := 0.95
## Una pierna o un brazo frenan antes de quedar rectos, que si no la rodilla o el codo dan un tirón: desde y hasta qué
## parte de su largo.
const SOFT := Vector2(0.93, 0.985)
## Rapidez con la que cambia de idea sobre dónde caer el pie que está en el aire; al final del paso, ninguna.
const REAIM := 26.0
## Lo que se levanta el talón del pie que se queda atrás, y la punta del que va por delante, en grados.
const HEEL_UP := 40.0
const TOE_UP := 13.0
## La cadera hacia el pie que pisa (m) y lo que cae por el otro lado (grados), y lo que gira con el paso.
const SWAY := 0.02
const ROLL := 2.6
const SWING := 0.22
## Tronco: grados que se inclina por cada m/s, la parte que queda al ir hacia atrás, y su muelle.
const LEAN := 2.1
const LEAN_BACK := 0.35
const LEAN_STIFF := 95.0
const LEAN_DAMP := 10.5
## Empujón del disparo en el tronco (rad/s) y lo que se carga el peso atrás al tensar (m).
const KICK := 0.85
const WEIGHT_BACK := 0.035
## Al lanzar parado, lo que se adelantan el pie de delante y la cadera (m).
const LUNGE := Vector2(0.13, 0.078)


class Foot:
	## Dónde pisa (mundo) y hacia dónde mira.
	var at := Vector3.ZERO
	var yaw := 0.0
	## Paso: de 0 a 1 (1 = en el suelo), de dónde sale y lo que dura.
	var step := 1.0
	var from := Vector3.ZERO
	var from_yaw := 0.0
	## Dónde va a caer.
	var to := Vector3.ZERO
	var time := 0.3
	## El pie como lo trae el clip este fotograma (espacio del esqueleto).
	var clip := Transform3D.IDENTITY


## 0 con los clips, 1 con esto.
var weight := 0.0
## Velocidad del personaje en el mundo. La pone AdultModel.
var travel := Vector3.ZERO
## Arma con la que se dispara (HIPS_WAY), y cuánto se adelanta al lanzar (0 a 1).
var kind := "arco"
var lunge := 0.0
## Distancia entre los pies a lo largo del paso (+ el derecho delante), suavizada.
var split := 0.0
## Lo que se ha movido la cadera este fotograma (espacio del esqueleto).
var moved := Vector3.ZERO

var gestures: HeroGestures
var _bones := {}
var _feet := {}
## Segundos con los dos pies en el suelo desde el último paso.
var _rest := 0.0
var _speed := Vector3.ZERO
var _hips_yaw := 0.0
var _drop := 0.0
var _sway := 0.0
var _back := 0.0
var _forward := 0.0
## Pie que va delante parado.
var _front := "Left"
## Inclinación del tronco (radianes: hacia delante, a la izquierda) y su velocidad.
var _lean := Vector2.ZERO
var _lean_speed := Vector2.ZERO


func setup(skeleton: Skeleton3D) -> void:
	for key in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "LeftUpLeg", "RightUpLeg", "LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase",
			"LeftArm", "LeftForeArm"]:
		_bones[key] = skeleton.find_bone("mixamorig_" + key)


## El tirón del disparo, de 0 a 1.
func kick(power: float) -> void:
	_lean_speed.x -= KICK * power


## Pone piernas, cadera y tronco. `turn`: giro del tronco (grados: hacia delante, a la izquierda, ladeado); `w`: cuánto
## manda el ataque en el tronco; `pull`: lo tensada que está la cuerda.
func update(skeleton: Skeleton3D, delta: float, on: bool, turn: Vector3, w: float, pull: float) -> void:
	moved = Vector3.ZERO
	weight = move_toward(weight, 1.0 if on else 0.0, delta * (FADE_IN if on else FADE_OUT))
	if weight <= 0.0:
		_feet.clear()
		_lean = Vector2.ZERO
		_lean_speed = Vector2.ZERO
		_spine(skeleton, turn, w, 0.0, 0.0)
		return
	var k := smoothstep(0.0, 1.0, weight)
	var frame := skeleton.global_transform
	var facing := atan2(frame.basis.z.x, frame.basis.z.z)
	var size := frame.basis.get_scale().x
	if _feet.is_empty():
		_plant(skeleton, facing)
	_speed = _speed.lerp(travel / size, 1.0 - exp(-delta * 16.0))
	var local := Quaternion(Vector3.UP, -facing) * _speed
	var speed := Vector2(local.x, local.z).length()
	var going := smoothstep(0.15, 0.7, speed)
	_turn_hips(delta, facing, local, going, turn)
	var hips := wrapf(_hips_yaw - facing, -PI, PI)
	# El centro de la cadera, entre las dos piernas.
	var center := (_at(skeleton, "LeftUpLeg") + _at(skeleton, "RightUpLeg")) / 2.0
	for side: String in _feet:
		_feet[side].clip = skeleton.get_bone_global_pose(_bones[side + "Foot"])
	_walk(skeleton, delta, _flat(center), hips, facing, speed, going, turn)
	_carry(skeleton, delta, k, center, hips, facing, going, pull)
	_legs(skeleton, k, facing, _flat(center))
	_bend(delta, local)
	_spine(skeleton, turn, w, hips, k)


func _at(skeleton: Skeleton3D, key: String) -> Vector3:
	return skeleton.get_bone_global_pose(_bones[key]).origin


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


## Empieza con los pies donde los tiene el clip.
func _plant(skeleton: Skeleton3D, facing: float) -> void:
	for side in ["Left", "Right"]:
		var foot := Foot.new()
		foot.at = skeleton.global_transform * _flat(_at(skeleton, side + "Foot"))
		foot.yaw = facing
		_feet[side] = foot
	_hips_yaw = facing
	_speed = travel / skeleton.global_basis.get_scale().x
	_drop = 0.0
	_sway = 0.0
	_back = 0.0
	_forward = 0.0
	split = 0.0
	_rest = 1.0


func _turn_hips(delta: float, facing: float, local: Vector3, going: float, turn: Vector3) -> void:
	var way := fposmod(rad_to_deg(atan2(local.x, local.z)), 360.0) / 45.0
	var i := int(way) % 8
	var table: Array = HIPS_WAY[kind]
	var between := smoothstep(0.0, 1.0, way - floorf(way))
	var walking := lerpf(table[i], table[(i + 1) % 8], between)
	if kind == "varita":
		table = HIPS_WAY["duelo"]
		walking = lerpf(walking, lerpf(table[i], table[(i + 1) % 8], between), smoothstep(-20.0, 25.0, turn.y))
	if kind == "arco":
		# Con el tronco aún de frente, la cadera también.
		walking *= clampf(-turn.y / 70.0, 0.0, 1.0)
	var want := facing + deg_to_rad(lerpf(turn.y * HIPS_STILL, walking, going))
	_hips_yaw = lerp_angle(_hips_yaw, want, 1.0 - exp(-delta * HIPS_RATE))
	var chest := facing + deg_to_rad(turn.y)
	_hips_yaw = chest + clampf(wrapf(_hips_yaw - chest, -PI, PI), -deg_to_rad(HIPS_MOST), deg_to_rad(HIPS_MOST))


## Decide qué pie da el paso y mueve el que está en el aire.
func _walk(skeleton: Skeleton3D, delta: float, center: Vector3, hips: float, facing: float, speed: float, going: float, turn: Vector3) -> void:
	var frame := skeleton.global_transform
	# Al frenar de golpe (se corre y se dispara), el pie cae donde pide la velocidad nueva, no la que se traía.
	var velocity := _speed.limit_length(maxf(travel.length() / frame.basis.get_scale().x, SLOWEST)) * frame.basis.get_scale().x
	# El ritmo es el de la velocidad que va a llevar: si no, al arrancar el primer paso llegaría tarde.
	var pace := maxf(speed, travel.length() / frame.basis.get_scale().x)
	var time := clampf((STEP.x + STEP.y * pace) / maxf(pace, 0.01), STEP_TIME.x, STEP_TIME.y)
	# Dónde y hacia dónde debería estar cada pie con el cuerpo aquí, y cuánto le falta.
	# Se adelanta el pie del hombro que va delante.
	if absf(turn.y) > 8.0:
		_front = "Right" if turn.y > 0.0 else "Left"
	var homes := {}
	var looks := {}
	var error := {}
	for side: String in _feet:
		var out := 1.0 if side == "Left" else -1.0
		var rest := skeleton.get_bone_global_rest(_bones[side + "Foot"]).origin
		var still := Vector3(rest.x + out * STANCE.x, 0, center.z + (STANCE.y if side == _front else -STANCE.y))
		if side == _front:
			still.z += lunge * LUNGE.x
		var walking := center + Quaternion(Vector3.UP, hips) * Vector3(out * WIDTH, 0, 0)
		homes[side] = frame * still.lerp(walking, going)
		looks[side] = facing + lerpf(deg_to_rad(turn.y) * HIPS_STILL * (FEET_STILL.x if side == _front else FEET_STILL.y), hips + deg_to_rad(out * TOE_OUT), going)
		var foot: Foot = _feet[side]
		if foot.at.distance_to(frame.origin) > 2.0:
			# Ha aparecido en otro sitio.
			foot.at = homes[side]
			foot.yaw = looks[side]
			foot.step = 1.0
		error[side] = foot.at.distance_to(homes[side]) + absf(wrapf(looks[side] - foot.yaw, -PI, PI)) * 0.23
	var flying := false
	for side: String in _feet:
		var foot: Foot = _feet[side]
		if foot.step >= 1.0:
			continue
		if pace > 0.7:
			foot.time = minf(foot.time, time * (1.0 - BOTH))
		var left_behind: float = error["Right" if side == "Left" else "Left"]
		foot.step = minf(foot.step + delta / foot.time * (1.0 + HURRY * smoothstep(FAR.x, FAR.y, left_behind)), 1.0)
		# Cae por delante de su sitio la mitad de lo que el cuerpo va a avanzar mientras pise.
		var ahead := foot.time * (1.0 - foot.step) + time * (1.0 + BOTH) * 0.5 * going
		var u := smoothstep(0.0, 1.0, foot.step)
		foot.to = foot.to.lerp(homes[side] + velocity * ahead, 1.0 - exp(-delta * REAIM * (1.0 - foot.step)))
		foot.at = foot.from.lerp(foot.to, u)
		foot.yaw = lerp_angle(foot.from_yaw, looks[side], u)
		flying = true
	if flying:
		_rest = 0.0
		return
	_rest += delta
	var next := ""
	if going > 0.3:
		if _rest >= time * BOTH or maxf(error["Left"], error["Right"]) > FAR.y:
			# El que se ha quedado más atrás: andando seguido es uno y luego el otro, y al cambiar de rumbo, el que toca.
			var way := velocity.normalized()
			next = "Left" if (_feet["Left"].at - homes["Left"]).dot(way) < (_feet["Right"].at - homes["Right"]).dot(way) else "Right"
	else:
		var worst := "Left" if error["Left"] > error["Right"] else "Right"
		if error[worst] > SETTLE:
			next = worst
	if next == "":
		return
	var lifted: Foot = _feet[next]
	lifted.from = lifted.at
	lifted.from_yaw = lifted.yaw
	lifted.step = 0.0
	lifted.time = lerpf(SETTLE_TIME, time * (1.0 - BOTH), going)
	lifted.to = homes[next] + velocity * (lifted.time + time * (1.0 + BOTH) * 0.5 * going)


## Lleva la cadera: gira, se carga sobre el pie que pisa y baja lo justo para que lleguen las piernas.
func _carry(skeleton: Skeleton3D, delta: float, k: float, center: Vector3, hips: float, facing: float, going: float, pull: float) -> void:
	var inverse := skeleton.global_transform.affine_inverse()
	var spin := Quaternion(Vector3.UP, hips)
	var ahead := {}
	var air := 0.0
	for side: String in _feet:
		var foot: Foot = _feet[side]
		ahead[side] = (spin.inverse() * (inverse * foot.at - center)).z
		if foot.step < 1.0:
			air += sin(foot.step * PI) * (1.0 if side == "Left" else -1.0)
	# El lado de la pierna que va delante se adelanta.
	var swing: float = clampf((ahead["Right"] - ahead["Left"]) * SWING, -0.16, 0.16) * going
	_sway = lerpf(_sway, -air, 1.0 - exp(-delta * 11.0))
	_back = lerpf(_back, pull * (1.0 - going * 0.7), 1.0 - exp(-delta * 7.0))
	_forward = lerpf(_forward, lunge * (1.0 - going), 1.0 - exp(-delta * 16.0))
	split = lerpf(split, (ahead["Right"] - ahead["Left"]) * going, 1.0 - exp(-delta * 14.0))
	var shift := spin * Vector3(_sway * SWAY, 0, 0) + Vector3(0, 0, _forward * LUNGE.y - WEIGHT_BACK * _back)
	var leg := (gestures._length(skeleton, "LeftLeg") + gestures._length(skeleton, "LeftFoot")) * STRETCH
	var drop := lerpf(CROUCH.x, CROUCH.y, going)
	for side: String in _feet:
		var foot: Foot = _feet[side]
		var out := 1.0 if side == "Left" else -1.0
		var joint := center + shift + spin * Vector3(out * absf(_at(skeleton, side + "UpLeg").x - center.x), 0, 0)
		var ankle := _ankle(skeleton, side, facing, _flat(center))
		var away := Vector2(joint.x - ankle.x, joint.z - ankle.z).length()
		var need := joint.y - (ankle.y + sqrt(maxf(leg * leg - away * away, 0.0)))
		drop = maxf(drop, need * (1.0 if foot.step >= 1.0 else smoothstep(0.3, 0.85, foot.step)))
	_drop = lerpf(_drop, minf(drop, 0.14), 1.0 - exp(-delta * 22.0))
	shift.y = -_drop
	var bone: int = _bones["Hips"]
	var turn := Quaternion(Vector3.UP, (hips + swing) * k)
	# Gira alrededor del centro de las piernas, no del hueso, que queda más atrás.
	skeleton.set_bone_pose_position(bone, center + turn * (skeleton.get_bone_pose_position(bone) - center) + shift * k)
	HeroPose._apply(skeleton, bone, Quaternion(spin * Vector3.BACK, deg_to_rad(ROLL) * _sway * k) * turn)
	moved = shift * k


## Inclinación del pie según lo que haya quedado delante o detrás del cuerpo (+ talón arriba).
func _pitch(foot: Foot, at: Vector3, facing: float, center: Vector3) -> float:
	var behind := (center - at).dot(Quaternion(Vector3.UP, foot.yaw - facing) * Vector3.BACK)
	var pitch := smoothstep(0.10, 0.44, behind) * HEEL_UP - smoothstep(0.20, 0.42, -behind) * TOE_UP
	if foot.step < 1.0:
		pitch += sin(foot.step * PI) * 9.0
	return deg_to_rad(pitch)


## Dónde queda el tobillo (espacio del esqueleto), con el pie apoyado en la punta o en el talón.
func _ankle(skeleton: Skeleton3D, side: String, facing: float, center: Vector3) -> Vector3:
	var foot: Foot = _feet[side]
	var at := _flat(skeleton.global_transform.affine_inverse() * foot.at)
	var rest := skeleton.get_bone_global_rest(_bones[side + "Foot"]).origin
	var toe := skeleton.get_bone_global_rest(_bones[side + "ToeBase"]).origin - rest
	var pitch := _pitch(foot, at, facing, center)
	var pivot := Vector3(0, -rest.y, toe.z if pitch > 0.0 else -0.05)
	var lift := pow(sin(pow(foot.step, 0.85) * PI), 1.5) * (LIFT.x + LIFT.y * _speed.length()) if foot.step < 1.0 else 0.0
	return at + Vector3(0, rest.y + lift, 0) + Quaternion(Vector3.UP, foot.yaw - facing) * (pivot - Quaternion(Vector3.RIGHT, pitch) * pivot)


func _legs(skeleton: Skeleton3D, k: float, facing: float, center: Vector3) -> void:
	var leg := gestures._length(skeleton, "LeftLeg") + gestures._length(skeleton, "LeftFoot")
	for side: String in _feet:
		var foot: Foot = _feet[side]
		var out := 1.0 if side == "Left" else -1.0
		var bone: int = _bones[side + "Foot"]
		var pitch := _pitch(foot, _flat(skeleton.global_transform.affine_inverse() * foot.at), facing, center)
		var spin := Quaternion(Vector3.UP, foot.yaw - facing)
		var to := foot.clip.origin.lerp(_ankle(skeleton, side, facing, center), k)
		var joint := _at(skeleton, side + "UpLeg")
		to = to.lerp(soften(joint, to, leg), k)
		gestures._two_bones(skeleton, side + "UpLeg", side + "Leg", side + "Foot", to, spin * Vector3(out * 0.12, 0, 1), k)
		var rest := skeleton.get_bone_global_rest(bone).basis.get_rotation_quaternion()
		gestures._face(skeleton, bone, foot.clip.basis.get_rotation_quaternion().slerp(spin * Quaternion(Vector3.RIGHT, pitch) * rest, k))
		# Los dedos siguen en el suelo al levantar el talón.
		if pitch > 0.0:
			HeroPose._apply(skeleton, _bones[side + "ToeBase"], Quaternion(spin * Vector3.RIGHT, -pitch * 0.8 * k))


## Hasta dónde llega hacia `to` un miembro de largo `size` que sale de `joint`, frenando antes de quedar recto (SOFT).
static func soften(joint: Vector3, to: Vector3, size: float) -> Vector3:
	var part := joint.distance_to(to) / size
	if part <= SOFT.x:
		return to
	var room := SOFT.y - SOFT.x
	return joint + (to - joint) / part * (SOFT.x + room * (1.0 - exp((SOFT.x - part) / room)))


## Muelle del tronco: hacia donde se anda.
func _bend(delta: float, local: Vector3) -> void:
	var want := Vector2(local.z if local.z > 0.0 else local.z * LEAN_BACK, local.x) * deg_to_rad(LEAN)
	# En pasos cortos, que a pocos fotogramas por segundo no se dispare.
	var steps := ceili(delta / 0.017)
	for i in steps:
		_lean_speed += ((want - _lean) * LEAN_STIFF - _lean_speed * LEAN_DAMP) * delta / steps
		_lean = (_lean + _lean_speed * delta / steps).limit_length(0.3)


## El tronco pone el giro que no hace la cadera, y el cuello deshace parte de la inclinación.
func _spine(skeleton: Skeleton3D, turn: Vector3, w: float, hips: float, k: float) -> void:
	var left := deg_to_rad(turn.y) * w - hips * k
	var lean := Quaternion(Vector3.RIGHT, _lean.x * k / 3.0) * Quaternion(Vector3.BACK, -_lean.y * k / 3.0)
	for key in ["Spine", "Spine1", "Spine2"]:
		HeroPose._apply(skeleton, _bones[key], lean * Quaternion(Vector3.UP, left / 3.0)
				* Quaternion(Vector3.RIGHT, deg_to_rad(turn.x) * w / 3.0) * Quaternion(Vector3.BACK, deg_to_rad(turn.z) * w / 3.0))
	HeroPose._apply(skeleton, _bones["Neck"], Quaternion(Vector3.RIGHT, -_lean.x * k * 0.7) * Quaternion(Vector3.BACK, _lean.y * k * 0.7))
