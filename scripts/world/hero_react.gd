class_name HeroReact
extends SkeletonModifier3D
## Lo que hacen los golpes al cuerpo del adulto: el tronco cede hacia donde lo empujan, se gira si le dan de lado y dobla las
## rodillas con los fuertes; sin vida, se cae de espaldas y se levanta. Va detrás de HeroGestures y manda sobre los demás.
##
## Espacio del esqueleto: arriba +Y, delante +Z, la izquierda del personaje +X.

## Muelle del tronco al recibir un golpe, y lo más que se dobla (radianes).
const STIFF := 130.0
const DAMP := 13.0
const MOST := 0.7
## Lo que lo dobla cada golpe (radianes por segundo, por su fuerza).
const BEND := 9.5
## El golpe da en el pecho: lo que se dobla cada vértebra, de la cintura al pecho, y la rapidez con la que lo sigue la cintura.
const SHARE := [0.24, 0.34, 0.42]
const WAIST_RATE := 13.0
## La cabeza se queda atrás y luego llega de golpe, como un latigazo: la parte del tronco que acompaña, su muelle, y lo más
## que se dobla el cuello (radianes).
const WHIP := 0.55
const WHIP_SPRING := Vector2(150.0, 11.0)
const WHIP_MOST := 0.55
## Lo que se gira el tronco con un golpe de lado, y como mucho (radianes). Vuelve algo más despacio.
const TWIST := 12.5
const TWIST_MOST := 0.80
const TWIST_SPRING := Vector2(95.0, 10.5)
## Lo que bajan las caderas (m por segundo) con la fuerza que pasa de SINK_FROM, más si el tajo viene de arriba y menos si
## sube; y como mucho (m).
const SINK := 2.0
const SINK_FROM := 0.7
const SINK_MOST := 0.15
const SINK_SPRING := Vector2(80.0, 11.0)
## Segundos que tarda en caer y en levantarse.
const FALL_TIME := 0.8
const RISE_TIME := 1.25

## En el suelo (o cayendo). Al quitarlo, se levanta.
var down := false
## 0 de pie, 1 tumbado.
var amount := 0.0

## Los muertos caen y se levantan a su manera (AdultModel.become). Si no lo es, null.
var undead: HeroUndead

var _gestures: HeroGestures
var _combat: HeroCombat
var _bones := {}
var _bend := Vector2.ZERO
var _speed := Vector2.ZERO
## La cintura, que va detrás del pecho, y la cabeza, con su velocidad.
var _waist := Vector2.ZERO
var _head := Vector2.ZERO
var _head_speed := Vector2.ZERO
var _twist := 0.0
var _twist_speed := 0.0
var _nod := 0.0
var _nod_speed := 0.0
var _sink := 0.0
var _sink_speed := 0.0
var _breath := 0.0


func setup(gestures: HeroGestures, combat: HeroCombat) -> void:
	_gestures = gestures
	_combat = combat


## Golpe que empuja hacia `way`.
func hit(way: Vector3, force: float) -> void:
	var flat := Vector2(way.x, way.z).normalized()
	_speed += flat * BEND * force
	# Le dan por delante o por detrás: el lado al que empujan lo gira al revés.
	_twist_speed += flat.x * (1.0 if way.z <= 0.0 else -1.0) * TWIST * force
	_sink_speed += maxf(force - SINK_FROM, 0.0) * SINK * (1.0 - 0.6 * clampf(way.y, -1.0, 1.0))
	# Uno que sube le echa la cabeza atrás; uno que baja, se la agacha.
	_nod_speed += clampf(way.y, -1.0, 1.0) * 7.0 * force
	if undead:
		undead.jolt(force)


func _ready() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	for key in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftArm", "RightArm", "LeftForeArm", "RightForeArm",
			"LeftHand", "RightHand", "LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg", "LeftFoot", "RightFoot"]:
		_bones[key] = skeleton.find_bone("mixamorig_" + key)


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or _bones.is_empty() or _gestures == null:
		return
	delta = minf(delta, 0.05)
	var next := Spring.step(_bend, _speed, Vector2.ZERO, STIFF, DAMP, delta)
	_bend = (next[0] as Vector2).limit_length(MOST)
	_speed = next[1]
	_waist = _waist.lerp(_bend, 1.0 - exp(-delta * WAIST_RATE))
	next = Spring.step(_head, _head_speed, _bend * WHIP, WHIP_SPRING.x, WHIP_SPRING.y, delta)
	_head = next[0]
	_head_speed = next[1]
	next = Spring.step(_twist, _twist_speed, 0.0, TWIST_SPRING.x, TWIST_SPRING.y, delta)
	_twist = clampf(next[0], -TWIST_MOST, TWIST_MOST)
	_twist_speed = next[1]
	next = Spring.step(_nod, _nod_speed, 0.0, STIFF, DAMP, delta)
	_nod = clampf(next[0], -MOST, MOST)
	_nod_speed = next[1]
	next = Spring.step(_sink, _sink_speed, 0.0, SINK_SPRING.x, SINK_SPRING.y, delta)
	_sink = clampf(next[0], 0.0, SINK_MOST)
	_sink_speed = next[1]
	var time := FALL_TIME if down else RISE_TIME
	if undead:
		time = HeroUndead.FALL_TIME if down else HeroUndead.RISE_TIME
		undead.fallen = 0.0
	amount = move_toward(amount, 1.0 if down else 0.0, delta / time)
	if maxf(maxf(_bend.length(), _head.length()), maxf(absf(_twist), maxf(absf(_nod), _sink * 4.0))) > 0.002 and amount <= 0.0:
		_give(skeleton)
	if amount > 0.0 and undead:
		undead.crumple(skeleton, HeroUndead.progress(amount, down))
	elif amount > 0.0:
		_breath += delta
		_lie(skeleton, pow(amount, 1.6) if down else smoothstep(0.0, 1.0, amount))


func _turn(skeleton: Skeleton3D, key: String, axis: Vector3, angle: float) -> void:
	HeroPose._apply(skeleton, _bones[key], Quaternion(axis, angle))


## Dobla el hueso hacia ese lado (radianes: a la izquierda y adelante).
func _tip(skeleton: Skeleton3D, key: String, to: Vector2) -> void:
	if to.length() > 0.0001:
		_turn(skeleton, key, Vector3(to.y, 0, -to.x).normalized(), to.length())


## El tronco cede y la cabeza se queda un poco atrás.
func _give(skeleton: Skeleton3D) -> void:
	if _sink > 0.001:
		var feet := {}
		for side in ["Left", "Right"]:
			feet[side] = skeleton.get_bone_global_pose(_bones[side + "Foot"])
		skeleton.set_bone_pose_position(_bones["Hips"], skeleton.get_bone_pose_position(_bones["Hips"]) + Vector3(0, -_sink, -_sink * 0.35))
		for side: String in feet:
			var foot: Transform3D = feet[side]
			var knee := _at(skeleton, side + "Leg") - (_at(skeleton, side + "UpLeg") + foot.origin) * 0.5
			_gestures._two_bones(skeleton, side + "UpLeg", side + "Leg", side + "Foot", foot.origin, knee + Vector3(0, 0, 0.05), 1.0)
			_gestures._face(skeleton, _bones[side + "Foot"], foot.basis.get_rotation_quaternion())
	for i in 3:
		var key: String = ["Spine", "Spine1", "Spine2"][i]
		_tip(skeleton, key, _waist.lerp(_bend, i / 2.0) * SHARE[i])
		_turn(skeleton, key, Vector3.UP, _twist / 3.0)
	var neck := (_head - _bend).limit_length(WHIP_MOST)
	_tip(skeleton, "Neck", neck * 0.55)
	_tip(skeleton, "Head", neck * 0.45)
	_turn(skeleton, "Neck", Vector3.UP, -_twist * 0.35)
	_turn(skeleton, "Head", Vector3.RIGHT, -_nod)


func _at(skeleton: Skeleton3D, key: String) -> Vector3:
	return skeleton.get_bone_global_pose(_bones[key]).origin


## De pie (0) a tumbado boca arriba (1): se le doblan las rodillas, se sienta y rueda sobre la espalda.
func _lie(skeleton: Skeleton3D, p: float) -> void:
	var high := _at(skeleton, "Hips").y
	var feet := {}
	for side in ["Left", "Right"]:
		feet[side] = skeleton.get_bone_global_pose(_bones[side + "Foot"])
	var leg := _gestures._length(skeleton, "LeftLeg") + _gestures._length(skeleton, "LeftFoot")
	var sit := smoothstep(0.0, 0.78, p)
	var roll := smoothstep(0.22, 1.0, p)
	var stretch := smoothstep(0.35, 1.0, p)
	var move := Vector3(0, (high * 0.135 - high) * sit, -high * 0.42 * sit)
	skeleton.set_bone_pose_position(_bones["Hips"], skeleton.get_bone_pose_position(_bones["Hips"]) + move)
	_turn(skeleton, "Hips", Vector3.RIGHT, -deg_to_rad(88.0) * roll)
	var hips := _at(skeleton, "Hips")
	# Encoge el tronco a media caída y lo deja recto en el suelo.
	var curl := sin(p * PI)
	for key in ["Spine", "Spine1", "Spine2"]:
		_turn(skeleton, key, Vector3.RIGHT, deg_to_rad(9.0) * curl)
	for side: String in feet:
		var out := 1.0 if side == "Left" else -1.0
		var foot: Transform3D = feet[side]
		# La pierna izquierda acaba estirada; la derecha, con la rodilla en alto.
		var end := Vector3(hips.x + out * leg * 0.24, leg * 0.09, hips.z + leg * (0.95 if side == "Left" else 0.62))
		var to := foot.origin.lerp(end, stretch)
		_gestures._two_bones(skeleton, side + "UpLeg", side + "Leg", side + "Foot", to, Vector3(out * 0.35, 1.0, 0.6 * (1.0 - roll)), 1.0)
		var tip := deg_to_rad(-52.0) * stretch if side == "Left" else 0.0
		_gestures._face(skeleton, _bones[side + "Foot"], Quaternion(Vector3.UP, out * 0.3 * stretch) * Quaternion(Vector3.RIGHT, tip) * foot.basis.get_rotation_quaternion())
	_turn(skeleton, "Neck", Vector3.RIGHT, deg_to_rad(28.0) * curl)
	# La cabeza cae a un lado.
	var up := skeleton.get_bone_global_pose(_bones["Head"]).basis.y.normalized()
	_turn(skeleton, "Head", up, deg_to_rad(34.0) * roll)
	_arms(skeleton, smoothstep(0.25, 1.0, p))


## Los brazos se abren y quedan en el suelo; el arma, tumbada al lado.
func _arms(skeleton: Skeleton3D, k: float) -> void:
	var arm := _gestures._length(skeleton, "LeftForeArm") + _gestures._length(skeleton, "LeftHand")
	var armed: String = HeroCombat.MAIN.get(_combat.kind, "") if _combat.drawn else ""
	for side in ["Left", "Right"]:
		var out := 1.0 if side == "Left" else -1.0
		var shoulder := _at(skeleton, side + "Arm")
		var to := Vector3(shoulder.x + out * arm * 0.72, arm * 0.13, shoulder.z + arm * (0.42 if side == "Left" else 0.55))
		var pole := Vector3(out, 0.25, -0.6)
		if side == armed:
			var y := Vector3(out * 0.55, 0.0, 0.84).normalized()
			var x := Vector3(out * 0.84, 0.0, -0.55).normalized()
			_combat._hold(skeleton, side, Transform3D(Basis(x, y, x.cross(y)), to), pole, k)
		else:
			var hand := skeleton.get_bone_global_pose(_bones[side + "Hand"]).origin
			_gestures._two_bones(skeleton, side + "Arm", side + "ForeArm", side + "Hand", hand.lerp(to, k), pole, k)
