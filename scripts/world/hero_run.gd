class_name HeroRun
extends SkeletonModifier3D
## Carrera del protagonista adulto. Sustituye al clip de correr, que era el mismo para todos, iba muy echado hacia delante
## y no cambiaba con la velocidad. Va detrás de HeroPose y delante de HeroCombat, que pone encima el arma.
## - El pie que pisa va hacia atrás justo a la velocidad del cuerpo: no patina, corra lo que corra. El ritmo y lo que
##   dura cada apoyo salen de la velocidad y del largo de la pierna.
## - La cadera baja al pisar y sube en el aire, se carga sobre el pie que pisa, y gira y cae con la pierna.
## - El pecho y los brazos van al revés que las piernas, y la cabeza se queda quieta mirando al frente.
## - El tronco se echa hacia delante al arrancar y hacia atrás al frenar, y el cuerpo se inclina hacia dentro al girar.
## - Cada complexión y constitución corre a su manera (STYLES).
##
## Espacio del esqueleto: arriba +Y, delante +Z, la izquierda del personaje +X. La fase de cada pierna va de 0 a 1: en 0
## pisa, y levanta el pie en `_stance`. La derecha va medio ciclo después.

## Maneras de correr. Distancias, en largos de pierna; ángulos, en grados.
## period: segundos por ciclo (dos pasos) a PACE. front, back: dónde pisa la punta por delante de la cadera, y dónde la deja.
## low: largo de la pierna que pisa cuando más se dobla. bob: lo que bota la cadera. sway: lo que se carga sobre cada pie.
## width: lo que se separa cada pie del centro. toe_out: lo que mira hacia fuera. strike: lo que levanta la punta al pisar.
## lean: inclinación del tronco. hips: lo que la cadera gira y cae con cada paso. chest: lo que gira y se ladea el pecho.
## arm: brazo, en medio de su recorrido (+ hacia delante) y lo que va a cada lado. out: lo que se separa. elbow: codo, en
## medio y lo que cambia. cross: lo que el antebrazo se mete hacia el centro delante. shrug: lo que el hombro va con el brazo.
const STYLES := {
	"masculino": {
		"normal": {"period": 0.68, "front": 0.43, "back": 0.44, "low": 0.900, "bob": 0.036, "sway": 0.022, "width": 0.080,
			"toe_out": 6.0, "strike": 9.0, "lean": 13.0, "hips": Vector2(8, 3), "chest": Vector2(14, 2.5), "arm": Vector2(-16, 41),
			"out": 15.0, "elbow": Vector2(90, 14), "cross": 20.0, "shrug": 6.0, "hand": "punio"},
		"grande": {"period": 0.73, "front": 0.43, "back": 0.44, "low": 0.895, "bob": 0.040, "sway": 0.032, "width": 0.105,
			"toe_out": 9.0, "strike": 11.0, "lean": 15.0, "hips": Vector2(7, 2.5), "chest": Vector2(17, 4), "arm": Vector2(-12, 34),
			"out": 23.0, "elbow": Vector2(84, 12), "cross": 24.0, "shrug": 8.0, "hand": "punio"},
	},
	"femenino": {
		"normal": {"period": 0.635, "front": 0.40, "back": 0.42, "low": 0.898, "bob": 0.031, "sway": 0.024, "width": 0.045,
			"toe_out": 2.0, "strike": 4.0, "lean": 9.0, "hips": Vector2(11, 5.5), "chest": Vector2(12, 2.0), "arm": Vector2(-17, 31),
			"out": 11.0, "elbow": Vector2(103, 11), "cross": 26.0, "shrug": 4.0, "hand": "carrera"},
		"grande": {"period": 0.665, "front": 0.41, "back": 0.42, "low": 0.892, "bob": 0.034, "sway": 0.028, "width": 0.062,
			"toe_out": 4.0, "strike": 6.0, "lean": 11.0, "hips": Vector2(10, 4.5), "chest": Vector2(14, 2.5), "arm": Vector2(-15, 34),
			"out": 16.0, "elbow": Vector2(96, 12), "cross": 24.0, "shrug": 5.0, "hand": "punio"},
	},
}
## Velocidad a la que valen los STYLES (m/s), y cuánto cambia el ritmo con ella (0: solo la zancada; 1: solo el ritmo).
const PACE := 5.0
const TEMPO := 0.38
const SLOWEST := 2.2
## Rapidez con la que las piernas siguen a la velocidad.
const PACE_RATE := 14.0
## Lo más que dura el apoyo de cada pie, en partes del ciclo.
const STANCE_MOST := 0.44
## Fase de las claves en la que se levanta el pie (la de verdad depende de la velocidad).
const OFF := 0.25
## Inclinación del pie por fase (grados, + talón arriba). La primera y la última las pone «strike».
const FOOT := [[0.05, 0.0], [0.12, 0.0], [0.17, 16.0], [0.25, 56.0], [0.36, 82.0], [0.55, 86.0], [0.70, 58.0], [0.85, 14.0]]
## Por dónde va el tobillo en el aire: [parte del vuelo, delante de la cadera, por debajo de ella], en largos de pierna.
const SWING := [[0.20, -0.57, 0.56], [0.40, -0.40, 0.49], [0.60, -0.08, 0.60], [0.77, 0.24, 0.775], [0.90, 0.36, 0.885]]
## Una pierna no se estira del todo (partes de su largo): desde dónde frena y hasta dónde llega.
const STRAIGHT := 0.988
## Lo que la palma, que mira hacia dentro, se vuelve hacia el suelo (grados).
const PALM_DOWN := 18.0
## Rapidez con la que entra y sale (por segundo).
const FADE_IN := 6.5
const FADE_OUT := 5.0
## Arrancar y frenar: grados de tronco por cada m/s² y lo más que da. Girar: grados por cada m/s² y lo más.
const PUSH := 0.42
const PUSH_MOST := Vector2(-9.0, 11.0)
const BANK := 0.42
const BANK_MOST := 11.0
## Muelle de esas dos cosas.
const STIFF := 110.0
const DAMP := 15.0
## De la inclinación al girar, lo que la cadera se va hacia dentro (m por grado).
const BANK_SHIFT := 0.0045

## Está corriendo (lo pone AdultModel).
var on := false
## Hacia dónde y a qué velocidad quiere ir, en el mundo (AdultModel). Solo si el cuerpo no se mueve de verdad.
var travel := Vector3.ZERO
var style: Dictionary = STYLES["masculino"]["normal"]
## Hombro en reposo, por lado (AdultModel).
var shoulders := {}
## 0 con el clip, 1 con esto.
var weight := 0.0
## Fase de la pierna izquierda.
var phase := 0.0

var _bones := {}
var _gestures: HeroGestures
var _stance := OFF
var _speed := 0.0
## La que siguen las piernas, que no cambia de golpe.
var _pace := 0.0
var _last := Vector3.INF
var _facing := 0.0
## Inclinación de más: adelante y a la izquierda (grados), y su velocidad.
var _tilt := Vector2.ZERO
var _tilt_speed := Vector2.ZERO
var _leg := 1.0
## Lo que las piernas del cuerpo grande han crecido (HeroPose.LEGS).
var _grown := 1.0


func setup(skeleton: Skeleton3D, gestures: HeroGestures) -> void:
	_gestures = gestures
	for key in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head"]:
		_bones[key] = skeleton.find_bone("mixamorig_" + key)
	for side in ["Left", "Right"]:
		for key in ["Shoulder", "Arm", "ForeArm", "Hand", "UpLeg", "Leg", "Foot", "ToeBase"]:
			_bones[side + key] = skeleton.find_bone("mixamorig_" + side + key)


func hand() -> String:
	return style["hand"]


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or _bones.is_empty():
		return
	_feel(skeleton, delta)
	if on and weight <= 0.0:
		_pace = 0.0
		phase = _first_phase(skeleton)
	weight = move_toward(weight, 1.0 if on else 0.0, delta * (FADE_IN if on else FADE_OUT))
	if weight <= 0.0:
		return
	var before := {}
	for key: String in _bones:
		before[key] = skeleton.get_bone_pose_rotation(_bones[key])
	var at := skeleton.get_bone_pose_position(_bones["Hips"])
	_advance(skeleton, delta)
	_body(skeleton)
	for side in ["Left", "Right"]:
		_step(skeleton, side)
		_arm(skeleton, side)
	var w := smoothstep(0.0, 1.0, weight)
	if w >= 1.0:
		return
	skeleton.set_bone_pose_position(_bones["Hips"], at.lerp(skeleton.get_bone_pose_position(_bones["Hips"]), w))
	for key: String in _bones:
		skeleton.set_bone_pose_rotation(_bones[key], (before[key] as Quaternion).slerp(skeleton.get_bone_pose_rotation(_bones[key]), w))


# --- Velocidad y ritmo --------------------------------------------------------------

## Mide la velocidad de verdad, y con ella lo que el cuerpo se inclina al arrancar, frenar y girar.
func _feel(skeleton: Skeleton3D, delta: float) -> void:
	var frame := skeleton.global_transform
	var size := frame.basis.get_scale().x
	var facing := atan2(frame.basis.z.x, frame.basis.z.z)
	var speed := 0.0
	var turn := 0.0
	if _last != Vector3.INF and delta > 0.0:
		var moved := frame.origin - _last
		moved.y = 0.0
		speed = moved.length() / delta / size
		turn = angle_difference(_facing, facing) / delta
	_last = frame.origin
	_facing = facing
	if speed > 20.0:
		# Ha aparecido en otro sitio.
		speed = _speed
		turn = 0.0
	elif speed < 0.4 and on:
		speed = travel.length() / size if travel.length() > 0.4 else PACE
	var was := _speed
	_speed = lerpf(_speed, speed, 1.0 - exp(-delta * 30.0))
	var want := Vector2.ZERO
	if delta > 0.0:
		want.x = clampf((_speed - was) / delta * PUSH, PUSH_MOST.x, PUSH_MOST.y)
		want.y = clampf(_speed * turn * BANK, -BANK_MOST, BANK_MOST)
	# En pasos cortos, que a pocos fotogramas por segundo no se dispare.
	var steps := maxi(ceili(delta / 0.017), 1)
	for i in steps:
		_tilt_speed += ((want - _tilt) * STIFF - _tilt_speed * DAMP) * delta / steps
		_tilt += _tilt_speed * delta / steps


## Sigue por el pie que lleve delante; parado, arranca empujando con el izquierdo.
func _first_phase(skeleton: Skeleton3D) -> float:
	var ahead := _at(skeleton, "LeftFoot").z - _at(skeleton, "RightFoot").z
	if absf(ahead) < 0.12:
		return OFF * 0.35
	return 0.95 if ahead > 0.0 else 0.45


func _advance(skeleton: Skeleton3D, delta: float) -> void:
	_leg = _at(skeleton, "LeftUpLeg").distance_to(_at(skeleton, "LeftLeg")) + _at(skeleton, "LeftLeg").distance_to(_at(skeleton, "LeftFoot"))
	_grown = _leg / (_gestures._length(skeleton, "LeftLeg") + _gestures._length(skeleton, "LeftFoot"))
	# Al arrancar, ya con el paso de la velocidad que va a llevar.
	var goal := _speed
	if on and weight < 1.0 and travel.length() > 0.4:
		goal = travel.length() / skeleton.global_basis.get_scale().x
	_pace = lerpf(goal, _pace, exp(-delta * PACE_RATE)) if _pace > 0.0 else goal
	var pace := maxf(_pace, SLOWEST)
	var period: float = style["period"] * pow(PACE / pace, TEMPO)
	phase = fposmod(phase + delta / period, 1.0)
	_stance = minf((float(style["front"]) + float(style["back"])) * _leg / (pace * period), STANCE_MOST)


## Lo que el suelo se va hacia atrás mientras dura un apoyo.
func _ground() -> float:
	var pace := maxf(_pace, SLOWEST)
	return _stance * minf(_pace, pace) * float(style["period"]) * pow(PACE / pace, TEMPO)


# --- Cuerpo -----------------------------------------------------------------------

## Cuánto va hacia delante (1) o hacia atrás (-1) algo que da una vuelta por ciclo y llega delante en la fase `top`.
func _wave(top: float) -> float:
	return cos(TAU * (phase - top))


## Alto del centro de las caderas en la fase `p` (de cualquiera de las dos piernas).
func _height(skeleton: Skeleton3D, p: float) -> float:
	var ankle := skeleton.get_bone_global_rest(_bones["LeftFoot"]).origin.y * _grown
	return ankle + _leg * (float(style["low"]) + float(style["bob"]) * (1.0 - cos(2.0 * TAU * (p - _stance * 0.5))))


static func _turned(pitch: float, left: float, roll: float) -> Quaternion:
	return Quaternion(Vector3.UP, deg_to_rad(left)) * Quaternion(Vector3.BACK, deg_to_rad(roll)) * Quaternion(Vector3.RIGHT, deg_to_rad(pitch))


func _body(skeleton: Skeleton3D) -> void:
	var hips: Vector2 = style["hips"]
	var chest: Vector2 = style["chest"]
	var over := _wave(_stance * 0.5)
	# Al encajar cada pisada el tronco cede un poco hacia delante.
	var give := cos(2.0 * TAU * (phase - _stance * 0.6)) * 1.3
	var lean: float = style["lean"] + _tilt.x
	var low := _turned(lean * 0.45, -hips.x * _wave(0.95), hips.y * over - _tilt.y * 0.5)
	var high := _turned(lean + give, chest.x * _wave(0.92), -chest.y * over - _tilt.y)
	var bone: int = _bones["Hips"]
	_face(skeleton, "Hips", low)
	var center := (_at(skeleton, "LeftUpLeg") + _at(skeleton, "RightUpLeg")) / 2.0
	var want := Vector3(float(style["sway"]) * _leg * over + _tilt.y * BANK_SHIFT, _height(skeleton, phase), 0.0)
	skeleton.set_bone_pose_position(bone, skeleton.get_bone_pose_position(bone) + want - center)
	_face(skeleton, "Spine", low.slerp(high, 0.34))
	_face(skeleton, "Spine1", low.slerp(high, 0.68))
	_face(skeleton, "Spine2", high)
	# La cabeza, al frente y nivelada.
	var head := _turned(lean * 0.18, chest.x * _wave(0.92) * 0.08, -_tilt.y * 0.35)
	_face(skeleton, "Neck", high.slerp(head, 0.45))
	_face(skeleton, "Head", head)


# --- Piernas ----------------------------------------------------------------------

## Fase de las claves: el apoyo ocupa siempre hasta OFF.
func _keyed(p: float) -> float:
	return p / _stance * OFF if p < _stance else OFF + (p - _stance) / (1.0 - _stance) * (1.0 - OFF)


func _pitch(p: float) -> float:
	var strike := -float(style["strike"])
	var keys := [[0.0, strike]]
	keys.append_array(FOOT)
	keys.append([0.95, strike * 1.2])
	return _loop(keys, _keyed(p))


## Tobillo del pie que pisa, en la fase `p`: apoyado en el talón o en la punta, que van con el suelo.
func _planted(skeleton: Skeleton3D, side: String, p: float) -> Vector3:
	var ankle := skeleton.get_bone_global_rest(_bones[side + "Foot"]).origin * _grown
	var toe := skeleton.get_bone_global_rest(_bones[side + "ToeBase"]).origin * _grown - ankle
	var pitch := deg_to_rad(_pitch(p))
	# De puntillas gira por donde se doblan los dedos, que siguen planos en el suelo.
	var pivot := Vector3(0, toe.y, toe.z) if pitch > 0.0 else Vector3(0, -ankle.y, -0.05)
	# Repartido alrededor de donde pisa a PACE, también con zancadas más cortas.
	var front: float = style["front"]
	var long := _ground()
	var from := long * front / (front + float(style["back"]))
	return Vector3(0, ankle.y, from - toe.z - long * p / _stance) + _out(side) * (pivot - Quaternion(Vector3.RIGHT, pitch) * pivot)


## Lo que ese pie mira hacia fuera.
func _out(side: String) -> Quaternion:
	return Quaternion(Vector3.UP, deg_to_rad(float(style["toe_out"]) * (1.0 if side == "Left" else -1.0)))


## Tobillo en la fase `p`: delante de la cadera y, de lado, lo que se aparta de su sitio (style.width).
func _ankle(skeleton: Skeleton3D, side: String, p: float) -> Vector3:
	if p <= _stance:
		return _planted(skeleton, side, p)
	# En el aire: sale y llega con la velocidad que lleva en el suelo.
	var long := 1.0 - _stance
	var little := 0.01
	var hang := func(at: Vector3, when: float) -> Vector2: return Vector2(at.z, _height(skeleton, when) - at.y)
	var off := _planted(skeleton, side, _stance)
	var leave: Vector2 = hang.call(off, _stance)
	var land: Vector2 = hang.call(_planted(skeleton, side, 0.0), 0.0)
	var leaving: Vector2 = (leave - hang.call(_planted(skeleton, side, _stance - little), _stance - little)) / little * long
	var landing: Vector2 = (hang.call(_planted(skeleton, side, little), little) - land) / little * long
	# Con zancadas cortas el pie también vuela menos.
	var part := clampf(_ground() / ((float(style["front"]) + float(style["back"])) * _leg), 0.25, 1.0)
	var points := [[0.0, leave]]
	for key: Array in SWING:
		points.append([key[0], Vector2(key[1] * part, lerpf(0.86, key[2], part)) * _leg])
	points.append([1.0, land])
	var u := (p - _stance) / long
	var i := 0
	while i < points.size() - 2 and u >= points[i + 1][0]:
		i += 1
	var slope := func(k: int) -> Vector2:
		if k == 0:
			return leaving
		if k == points.size() - 1:
			return landing
		return (points[k + 1][1] - points[k - 1][1]) / (points[k + 1][0] - points[k - 1][0])
	var gap: float = points[i + 1][0] - points[i][0]
	var at: Vector2 = _hermite(points[i][1], slope.call(i) * gap, points[i + 1][1], slope.call(i + 1) * gap, (u - points[i][0]) / gap)
	return Vector3(off.x * (1.0 - smoothstep(0.0, 0.5, u)), _height(skeleton, p) - at.y, at.x)


func _step(skeleton: Skeleton3D, side: String) -> void:
	var out := 1.0 if side == "Left" else -1.0
	var p := phase if side == "Left" else fposmod(phase + 0.5, 1.0)
	for key in ["UpLeg", "Leg", "Foot", "ToeBase"]:
		var bone: int = _bones[side + key]
		skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_rest(bone).basis.get_rotation_quaternion())
	var joint := _at(skeleton, side + "UpLeg")
	var to := _ankle(skeleton, side, p)
	to.x += out * float(style["width"]) * _leg
	var line := to - joint
	to = joint + line.limit_length(_leg * STRAIGHT)
	var yaw := _out(side)
	var pole := (to - joint).normalized().cross(yaw * Vector3.RIGHT)
	_gestures._two_bones(skeleton, side + "UpLeg", side + "Leg", side + "Foot", to, pole, 1.0)
	var pitch := deg_to_rad(_pitch(p))
	_face(skeleton, side + "Foot", yaw * Quaternion(Vector3.RIGHT, pitch))
	# Los dedos siguen en el suelo al levantar el talón, y se estiran ya en el aire.
	if pitch > 0.0:
		var bend := 1.0 if p <= _stance else 1.0 - smoothstep(0.0, 0.3, (p - _stance) / (1.0 - _stance))
		HeroPose._apply(skeleton, _bones[side + "ToeBase"], Quaternion(yaw * Vector3.RIGHT, -minf(pitch, 0.9) * lerpf(0.12, 0.9, bend)))


# --- Brazos -----------------------------------------------------------------------

## Cada brazo va con la pierna del otro lado. El giro de cada hueso sale entero de la pose en cruz de la malla, así que el
## codo se dobla siempre por su sitio.
func _arm(skeleton: Skeleton3D, side: String) -> void:
	var out := 1.0 if side == "Left" else -1.0
	var other := 0.5 if side == "Left" else 0.0
	var swing := _wave(0.90 - other)
	var arm: Vector2 = style["arm"]
	var elbow: Vector2 = style["elbow"]
	var chest := skeleton.get_bone_global_pose(_bones["Spine2"]).basis.orthonormalized() \
			* skeleton.get_bone_global_rest(_bones["Spine2"]).basis.orthonormalized().inverse()
	# El brazo cuelga del pecho, pero solo sigue en parte a su inclinación.
	var trunk := Quaternion.IDENTITY.slerp(chest.get_rotation_quaternion(), 0.7)
	var shoulder: int = _bones[side + "Shoulder"]
	skeleton.set_bone_pose_rotation(shoulder, shoulders.get(side, skeleton.get_bone_rest(shoulder).basis.get_rotation_quaternion()))
	HeroPose._apply(skeleton, shoulder, Quaternion(Vector3.UP, -out * deg_to_rad(float(style["shrug"]) * swing)))
	var forward := deg_to_rad(arm.x + arm.y * swing)
	# Atrás se abre un poco más, para no rozar el costado.
	var wide := deg_to_rad(float(style["out"]) * (1.0 - 0.25 * swing))
	var down := Quaternion(Vector3.RIGHT, -forward) * (Quaternion(Vector3.BACK, out * wide) * Vector3.DOWN)
	# El eje del codo: de lado a lado, y girado para que la mano vaya hacia el centro.
	var cross := deg_to_rad(float(style["cross"]) * (0.65 + 0.35 * swing))
	var front := Quaternion(Vector3.UP, -out * cross) * Quaternion(Vector3.RIGHT, -forward) * Vector3.BACK
	front = (front - down * front.dot(down)).normalized()
	var bone: int = _bones[side + "Arm"]
	var rest := (skeleton.get_bone_global_rest(_bones[side + "ForeArm"]).origin - skeleton.get_bone_global_rest(bone).origin).normalized()
	# En la malla, el codo se dobla hacia delante.
	var ahead := (Vector3.BACK - rest * Vector3.BACK.dot(rest)).normalized()
	var turn := trunk * (Basis(down, front, down.cross(front)) * Basis(rest, ahead, rest.cross(ahead)).inverse()).get_rotation_quaternion()
	_face(skeleton, side + "Arm", turn)
	# Con el brazo a medio camino el codo se abre; delante y detrás se cierra.
	var bend := deg_to_rad(elbow.x + elbow.y * (0.55 * swing + 0.45 * (2.0 * swing * swing - 1.0)))
	var hinge := trunk * down.cross(front)
	var fore := Quaternion(hinge, bend) * turn
	# La palma mira hacia dentro y un poco al suelo: la mitad la pone el antebrazo y la otra la muñeca.
	var along := Quaternion(hinge, bend) * (trunk * down)
	var palm := out * deg_to_rad(PALM_DOWN)
	_face(skeleton, side + "ForeArm", Quaternion(along, palm * 0.5) * fore)
	_face(skeleton, side + "Hand", Quaternion(along, palm) * Quaternion(hinge, deg_to_rad(6.0)) * fore)


# --- Cuentas ----------------------------------------------------------------------

func _at(skeleton: Skeleton3D, key: String) -> Vector3:
	return skeleton.get_bone_global_pose(_bones[key]).origin


## Deja el hueso girado `turn` respecto a como está en la malla (espacio del esqueleto).
func _face(skeleton: Skeleton3D, key: String, turn: Quaternion) -> void:
	var bone: int = _bones[key]
	_gestures._face(skeleton, bone, turn * skeleton.get_bone_global_rest(bone).basis.get_rotation_quaternion())


static func _hermite(a: Variant, slope_a: Variant, b: Variant, slope_b: Variant, t: float) -> Variant:
	var t2 := t * t
	var t3 := t2 * t
	return a * (2.0 * t3 - 3.0 * t2 + 1.0) + slope_a * (t3 - 2.0 * t2 + t) + b * (3.0 * t2 - 2.0 * t3) + slope_b * (t3 - t2)


## Valor en `at` de unas claves [fase, valor] que se repiten cada ciclo.
static func _loop(keys: Array, at: float) -> float:
	var count := keys.size()
	var key := func(i: int) -> Vector2:
		var k: Array = keys[posmod(i, count)]
		return Vector2(k[0] + floorf(float(i) / count), k[1])
	var i := count - 1
	while i > 0 and at < keys[i][0]:
		i -= 1
	var a: Vector2 = key.call(i)
	var b: Vector2 = key.call(i + 1)
	var pre: Vector2 = key.call(i - 1)
	var post: Vector2 = key.call(i + 2)
	var gap: float = b.x - a.x
	# Si es un pico, llega plano: así no se pasa.
	var slope_a: float = 0.0 if (a.y - pre.y) * (b.y - a.y) <= 0.0 else (b.y - pre.y) / (b.x - pre.x)
	var slope_b: float = 0.0 if (b.y - a.y) * (post.y - b.y) <= 0.0 else (post.y - a.y) / (post.x - a.x)
	return _hermite(a.y, slope_a * gap, b.y, slope_b * gap, (at - a.x) / gap)
