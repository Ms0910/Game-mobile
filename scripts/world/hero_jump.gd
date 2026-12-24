class_name HeroJump
extends SkeletonModifier3D
## Salto del protagonista adulto. Parado o peleando, se agacha, se impulsa con los dos pies, encoge las piernas y amortigua la
## caída. Corriendo no pierde el paso: alarga la zancada, se impulsa con un pie y cae con el otro (HeroRun.leap).
## Solo lleva las piernas, la cadera y, sin nada que sujetar, los brazos, encima de lo que ya haga el cuerpo: así se puede
## saltar en guardia, apuntando o en medio de un tajo. Va detrás de HeroDodge y delante de HeroGestures.
## Lo que sube el cuerpo entero lo pone AdultModel con `lift`.
##
## Espacio del esqueleto: arriba +Y, delante +Z, la izquierda del personaje +X.

## Cuándo despega y cuándo pisa (s), y hasta cuándo cuenta como salto: enseguida puede volver a saltar o esquivar.
const OFF := 0.12
const TOUCH := 0.62
const DONE := 0.68
## Cuándo acaba de recogerse (s).
const TIME := 0.94
## Lo que sube, antes de la escala del jugador (m).
const HEIGHT := 0.42

## Claves [segundo, valor], parado o en guardia. drop: lo que baja la cadera; tuck: lo que suben los pies hacia ella; fore: lo
## que van por delante (largos de pierna). gather: lo que se juntan bajo la cadera (partes). heel: talón arriba; lean: tronco
## hacia delante; arm, elbow y open: brazos hacia delante, codos y separados (grados).
const STAND := {
	"drop": [[0.0, 0.0], [0.07, 0.17], [0.12, 0.0], [0.30, 0.0], [0.62, 0.02], [0.66, 0.13], [0.71, 0.18], [0.81, 0.08], [0.94, 0.0]],
	"tuck": [[0.12, 0.0], [0.19, 0.03], [0.36, 0.31], [0.50, 0.15], [0.62, 0.0]],
	"fore": [[0.12, 0.0], [0.22, -0.10], [0.40, 0.04], [0.53, 0.07], [0.62, 0.0]],
	"gather": [[0.12, 0.0], [0.32, 0.5], [0.46, 0.4], [0.62, 0.0]],
	"heel": [[0.0, 0.0], [0.07, 6.0], [0.12, 40.0], [0.18, 48.0], [0.36, 22.0], [0.54, 6.0], [0.62, 0.0]],
	"lean": [[0.0, 0.0], [0.07, 15.0], [0.13, 5.0], [0.22, -3.0], [0.38, 11.0], [0.54, 5.0], [0.62, 4.0], [0.72, 15.0], [0.94, 0.0]],
	"arm": [[0.0, 0.0], [0.07, -28.0], [0.17, 34.0], [0.30, 52.0], [0.46, 32.0], [0.62, 16.0], [0.72, -6.0], [0.94, 0.0]],
	"elbow": [[0.0, 0.0], [0.07, 22.0], [0.20, 48.0], [0.42, 42.0], [0.62, 28.0], [0.74, 18.0], [0.94, 0.0]],
	"open": [[0.12, 0.0], [0.34, 22.0], [0.58, 28.0], [0.74, 8.0], [0.94, 0.0]],
}
## Corriendo, las piernas ya van en la zancada: aquí, lo que se exagera. Y el pie de atrás (trail) se encoge más que el otro.
const RUN := {
	"drop": [[0.0, 0.0], [0.06, 0.04], [0.12, 0.0], [0.62, 0.0], [0.67, 0.055], [0.74, 0.045], [0.86, 0.0]],
	"tuck": [[0.12, 0.0], [0.30, 0.24], [0.48, 0.12], [0.62, 0.0]],
	"trail": [[0.12, 0.0], [0.24, 0.02], [0.44, 0.20], [0.62, 0.0]],
	"fore": [[0.12, 0.0], [0.36, 0.13], [0.62, 0.0]],
	"lean": [[0.0, 0.0], [0.06, 4.0], [0.16, -3.0], [0.38, 4.0], [0.62, 0.0], [0.70, 6.0], [0.86, 0.0]],
	"open": [[0.10, 0.0], [0.34, 16.0], [0.58, 14.0], [0.80, 0.0]],
}
## De la inclinación, lo que hace la cadera; lo que tarda en llegar al pecho (s), y lo que la cabeza deshace.
const HIPS := 0.4
const LATE := 0.015
const HEAD := 0.65
## Con un arma en las manos se inclina menos, y apuntando casi nada (partes).
const ARMED := 0.6
const AIMING := 0.2
## Un pie se encoge antes y más que el otro: segundos y parte.
const UNEVEN := Vector2(0.025, 0.82)
## Lo que tarda en soltar o coger los brazos (por segundo).
const ARMS_RATE := 9.0
## Si salta otra vez sin haberse recogido, lo que tarda en deshacer lo que quedaba (s).
const AGAIN := 0.09
## Lo que tardan las piernas en ser del todo suyas (s); al recogerse las suelta igual, poco a poco.
const TAKE := 0.05
## Corriendo, si acaba de levantar el pie vale ese impulso (partes del ciclo).
const JUST_OFF := 0.13

var _gestures: HeroGestures
var _combat: HeroCombat
var _run: HeroRun
var _bones := {}
## Tiempo; menos de 0, no hay.
var _time := -1.0
var _running := false
## Corriendo: fase de la carrera al empezar, al despegar y al pisar, y pie con el que cae.
var _phases := Vector3.ZERO
var _lead := "Left"
## Lo que vale ahora cada clave, y lo que quedaba del salto anterior.
var _now := {}
var _left := {}
var _free := 1.0


func setup(gestures: HeroGestures, combat: HeroCombat, run: HeroRun) -> void:
	_gestures = gestures
	_combat = combat
	_run = run


func start() -> void:
	_left = _now.duplicate() if _time >= 0.0 else {}
	_now = {}
	_time = 0.0
	_free = 1.0 if _hands_free() else 0.0
	_running = _run.on and _run.weight > 0.5
	if not _running:
		return
	# El impulso, con el pie que antes vaya a despegar.
	var nearest := 1.0
	for side in ["Left", "Right"]:
		var off: float = _run._stance + (0.0 if side == "Left" else 0.5)
		var wait := fposmod(off - _run.phase + JUST_OFF, 1.0) - JUST_OFF
		if wait < nearest:
			nearest = wait
			_lead = "Right" if side == "Left" else "Left"
	_phases = Vector3(_run.phase, _run.phase + maxf(nearest, 0.0), _run.phase + nearest + 0.5 - _run._stance)


## Una vez por fotograma, antes de colocar el cuerpo.
func step(delta: float) -> void:
	if _time < 0.0:
		return
	_time += delta
	_run.leap = _phase() if _running and _time < TOUCH else -1.0
	if _time >= TIME:
		_time = -1.0
		_now = {}


## Saltando: desde que se agacha hasta que ha pisado.
func is_on() -> bool:
	return _time >= 0.0 and _time < DONE


func is_airborne() -> bool:
	return _time >= OFF and _time < TOUCH


## Salta en plena carrera, y aún no ha pisado.
func is_leaping() -> bool:
	return _running and _time >= 0.0 and _time < TOUCH


## Aún no ha pisado, y no venía corriendo.
func is_hopping() -> bool:
	return not _running and _time >= 0.0 and _time < TOUCH


## Lo que sube el cuerpo entero (m): sale deprisa, se para arriba y cae cada vez más rápido.
func lift() -> float:
	if not is_airborne():
		return 0.0
	var u := (_time - OFF) / (TOUCH - OFF)
	return HEIGHT * 4.0 * u * (1.0 - u)


func _ready() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	for key in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftArm", "RightArm", "LeftForeArm", "RightForeArm", "LeftUpLeg", "RightUpLeg",
			"LeftLeg", "RightLeg", "LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase"]:
		_bones[key] = skeleton.find_bone("mixamorig_" + key)


## Fase de la carrera: llega al impulso, se queda casi colgada en el aire y pisa ya con su ritmo.
func _phase() -> float:
	var pace := 1.0 / float(_run.style["period"])
	var air := TOUCH - OFF
	# Lo deprisa que va al empezar, al despegar y al pisar, sin pasarse nunca de largo.
	var ground := _phases.y - _phases.x
	var hang := _phases.z - _phases.y
	var leaving := minf(minf(pace * 0.5, ground * 2.5 / OFF), hang * 2.5 / air)
	if _time < OFF:
		return HeroRun._hermite(_phases.x, minf(pace * OFF, ground * 2.5), _phases.y, leaving * OFF, _time / OFF)
	return HeroRun._hermite(_phases.y, leaving * air, _phases.z, minf(pace * 0.7 * air, hang * 2.5), (_time - OFF) / air)


func _hands_free() -> bool:
	return _combat.move() == "" and not _combat.is_busy()


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or _bones.is_empty() or _gestures == null or _time < 0.0:
		return
	_free = move_toward(_free, 1.0 if _hands_free() else 0.0, delta * ARMS_RATE)
	_pose(skeleton)


func _at(skeleton: Skeleton3D, key: String) -> Vector3:
	return skeleton.get_bone_global_pose(_bones[key]).origin


func _turn(skeleton: Skeleton3D, key: String, turn: Quaternion) -> void:
	HeroPose._apply(skeleton, _bones[key], turn)


func _read(key: String, late := 0.0) -> float:
	var keys: Dictionary = RUN if _running else STAND
	var value := HeroDodge._read(keys[key], _time - late) if keys.has(key) else 0.0
	return value + float(_left.get(key, 0.0)) * (1.0 - smoothstep(0.0, AGAIN, _time - late))


func _pose(skeleton: Skeleton3D) -> void:
	for key: String in STAND:
		_now[key] = _read(key)
	var leg := _gestures._length(skeleton, "LeftLeg") + _gestures._length(skeleton, "LeftFoot")
	# Dónde tiene los pies y hacia dónde dobla las rodillas lo que lleve debajo: pasos, carrera o reposo.
	var feet := {}
	var knees := {}
	for side in ["Left", "Right"]:
		feet[side] = skeleton.get_bone_global_pose(_bones[side + "Foot"])
		var joint := _at(skeleton, side + "UpLeg")
		var line: Vector3 = feet[side].origin - joint
		var knee := _at(skeleton, side + "Leg") - joint
		knees[side] = knee - line * (knee.dot(line) / line.length_squared())

	var stiff := AIMING if _combat.move() in ["tensar", "soltar", "cargar"] or _combat.move() in WandMoves.CASTS else lerpf(ARMED, 1.0, _free)
	var hips: int = _bones["Hips"]
	skeleton.set_bone_pose_position(hips, skeleton.get_bone_pose_position(hips) + Vector3.DOWN * float(_now["drop"]) * leg)
	_turn(skeleton, "Hips", Quaternion(Vector3.RIGHT, deg_to_rad(float(_now["lean"]) * HIPS * stiff)))
	for i in 3:
		_turn(skeleton, ["Spine", "Spine1", "Spine2"][i], Quaternion(Vector3.RIGHT, deg_to_rad(_read("lean", LATE * (i + 1)) * (1.0 - HIPS) / 3.0 * stiff)))
	var head := Quaternion(Vector3.RIGHT, -deg_to_rad(_read("lean", LATE * 3.0) * HEAD * 0.5 * stiff))
	_turn(skeleton, "Neck", head)
	_turn(skeleton, "Head", head)
	if _free > 0.0:
		var k := smoothstep(0.0, 1.0, _free)
		for out: float in [1.0, -1.0]:
			var side := "Left" if out > 0.0 else "Right"
			_turn(skeleton, side + "Arm", Quaternion(Vector3.BACK, deg_to_rad(float(_now["open"])) * k * out) * Quaternion(Vector3.RIGHT, -deg_to_rad(float(_now["arm"])) * k))
			_turn(skeleton, side + "ForeArm", Quaternion(Vector3.RIGHT, -deg_to_rad(float(_now["elbow"])) * k))
	for side: String in feet:
		_leg(skeleton, side, feet[side], knees[side], leg)


func _leg(skeleton: Skeleton3D, side: String, foot: Transform3D, knee: Vector3, leg: float) -> void:
	var joint := _at(skeleton, side + "UpLeg")
	var tuck := float(_now["tuck"])
	if _running:
		tuck = tuck if side == _lead else _read("trail")
	elif side != "Left":
		tuck = _read("tuck", UNEVEN.x) * UNEVEN.y if _time < TOUCH else 0.0
	var fore := float(_now["fore"]) if not _running or side == _lead else 0.0
	# Hacia dónde mira el pie en el suelo: de la malla en reposo, girado como lo tiene ahora.
	var turned := foot.basis.get_rotation_quaternion() * skeleton.get_bone_global_rest(_bones[side + "Foot"]).basis.get_rotation_quaternion().inverse()
	var ahead := turned * Vector3.BACK
	ahead = Vector3(ahead.x, 0, ahead.z).normalized() if Vector2(ahead.x, ahead.z).length() > 0.05 else Vector3.BACK
	var tilt := Quaternion(Vector3.UP.cross(ahead), deg_to_rad(float(_now["heel"])))
	# El talón se despega girando sobre la punta.
	var rest := skeleton.get_bone_global_rest(_bones[side + "Foot"]).origin
	var reach := skeleton.get_bone_global_rest(_bones[side + "ToeBase"]).origin - rest
	var pivot := ahead * Vector2(reach.x, reach.z).length() + Vector3.DOWN * rest.y
	var gather := float(_now["gather"])
	var to := foot.origin
	to.x = lerpf(to.x, joint.x, gather)
	to.z = lerpf(to.z, joint.z, gather)
	to += pivot - tilt * pivot + Vector3(0, tuck, fore) * leg
	var w := 1.0 if not _left.is_empty() and _time < TOUCH else smoothstep(0.0, TAKE, _time) * (1.0 - smoothstep(DONE, TIME, _time))
	to = to.lerp(HeroStride.soften(joint, to, leg), w)
	_gestures._two_bones(skeleton, side + "UpLeg", side + "Leg", side + "Foot", to, knee + ahead * 0.06, w)
	_gestures._face(skeleton, _bones[side + "Foot"], tilt * foot.basis.get_rotation_quaternion())
	if float(_now["heel"]) > 0.0 and _time < OFF + 0.08:
		# Los dedos siguen en el suelo mientras empuja.
		_turn(skeleton, side + "ToeBase", Quaternion(tilt.get_axis(), -tilt.get_angle() * 0.8 * (1.0 - smoothstep(OFF, OFF + 0.08, _time))))
