class_name HeroReact
extends SkeletonModifier3D
## Lo que hacen los golpes al cuerpo del adulto: el tronco cede hacia donde lo empujan y, sin vida, se cae de espaldas
## y se levanta. Va detrás de HeroGestures y manda sobre los demás.
##
## Espacio del esqueleto: arriba +Y, delante +Z, la izquierda del personaje +X.

## Muelle del tronco al recibir un golpe, y lo más que se dobla (radianes).
const STIFF := 130.0
const DAMP := 13.0
const MOST := 0.5
## Segundos que tarda en caer y en levantarse.
const FALL_TIME := 0.8
const RISE_TIME := 1.25

## En el suelo (o cayendo). Al quitarlo, se levanta.
var down := false
## 0 de pie, 1 tumbado.
var amount := 0.0

var _gestures: HeroGestures
var _combat: HeroCombat
var _bones := {}
var _bend := Vector2.ZERO
var _speed := Vector2.ZERO
var _breath := 0.0


func setup(gestures: HeroGestures, combat: HeroCombat) -> void:
	_gestures = gestures
	_combat = combat


## Golpe que empuja hacia `way`.
func hit(way: Vector3, force: float) -> void:
	_speed += Vector2(way.x, way.z).normalized() * 3.4 * force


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
	_speed += (-_bend * STIFF - _speed * DAMP) * delta
	_bend = (_bend + _speed * delta).limit_length(MOST)
	amount = move_toward(amount, 1.0 if down else 0.0, delta / (FALL_TIME if down else RISE_TIME))
	if _bend.length() > 0.002 and amount <= 0.0:
		_give(skeleton)
	if amount > 0.0:
		_breath += delta
		_lie(skeleton, pow(amount, 1.6) if down else smoothstep(0.0, 1.0, amount))


func _turn(skeleton: Skeleton3D, key: String, axis: Vector3, angle: float) -> void:
	HeroPose._apply(skeleton, _bones[key], Quaternion(axis, angle))


## El tronco cede y la cabeza se queda un poco atrás.
func _give(skeleton: Skeleton3D) -> void:
	var axis := Vector3(_bend.y, 0, -_bend.x).normalized()
	for key in ["Spine", "Spine1", "Spine2"]:
		_turn(skeleton, key, axis, _bend.length() / 3.0)
	_turn(skeleton, "Neck", axis, -_bend.length() * 0.45)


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
