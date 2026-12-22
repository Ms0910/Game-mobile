class_name HeroPose
extends SkeletonModifier3D
## Retoques de la pose del protagonista encima de las animaciones de Mixamo. Va como hijo
## del esqueleto, así que se aplica cada fotograma después del AnimationPlayer:
## - Brazos: el reposo de Mixamo los deja pegados al cuerpo y las manos se meten en los
##   muslos; se separan un poco (ARM_OUT) y se doblan algo los codos (ELBOW_BEND). Al
##   andar se separan menos (MOVING_ARMS), lo justo para no rozar la barriga. Con el cuerpo
##   grande, algo más (STRONG_ARM_OUT).
## - Respiración (solo quieto): el pecho se ensancha y se echa un poco atrás, los
##   hombros suben y el cuello lo compensa para que la cabeza no cabecee.
## - Manos (solo quieto): palma hacia el muslo, muñeca algo doblada y dedos un poco curvados que se mueven con la
##   respiración, para que no parezcan tiesas. Con poco giro: el rig tiene una sola cadena
##   de dedo y si se dobla mucho la mano entera se cierra como una manopla.
##
## Los giros son en el espacio del esqueleto: arriba +Y, delante +Z, la derecha del
## personaje hacia -X.

## Cuánto se separan los brazos del cuerpo, cuánto van hacia atrás (en el clip cuelgan
## algo por delante y las manos quedan delante de la ingle) y cuánto se doblan los codos,
## en grados.
const ARM_OUT := 11.0
## El clip deja la mano derecha 1,3 cm más pegada al cuerpo que la izquierda y los dedos
## se metían en el muslo: ese brazo se abre un poco más.
const RIGHT_ARM_EXTRA := 4.0
const ARM_BACK := 5.0
## Con el cuerpo grande (strong), el tronco, los dorsales y los brazos son más anchos: los
## brazos se separan esto más, en grados.
const STRONG_ARM_OUT := 10.0
const ELBOW_BEND := 6.0
## Parte de la separación de los brazos que se queda al andar o correr.
const MOVING_ARMS := 0.5
## Respiraciones por segundo y cuánto se mueven pecho, hombros y cuello, en grados.
const BREATH_RATE := 0.27
const BREATH_CHEST := 1.2
const BREATH_SHOULDERS := 2.6
const BREATH_NECK := 0.9
## Cuánto se ensancha el pecho al llenarse (fracción). El cuello y los hombros lo
## deshacen, así que la cabeza y los brazos no cambian de tamaño, solo se apartan un poco.
const BREATH_SWELL := 0.018
## Giro del antebrazo para que la palma mire al muslo y el pulgar hacia delante, en grados.
## Poco: con más de ~30° la palma se ve de frente y la mano parece girada hacia fuera.
const FOREARM_TWIST := 15.0
## Manos: muñeca hacia delante (no hacia el muslo, que los dedos se meterían en él), curva
## de cada falange y cuánto se mueve al respirar.
const WRIST_BEND := 7.0
const FINGER_BEND := 8.0
const FINGER_BREATH := 2.5

## 1 quieto, 0 andando, saltando o con otro clip (lo pone HeroModel.animate, suavizado).
var idle := 1.0
## Giro del antebrazo en uso (FOREARM_TWIST salvo que se cambie para probar).
var forearm_twist := FOREARM_TWIST
## 1 con el cuerpo grande, 0 con el normal (lo pone HeroModel.set_build).
var strong := 0.0

var _time := 0.0
var _bones := {}


func _ready() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	for key in ["Spine1", "Spine2", "Neck", "LeftShoulder", "RightShoulder", "LeftArm", "RightArm",
			"LeftForeArm", "RightForeArm", "LeftHand", "RightHand"]:
		_bones[key] = _find(skeleton, key)
	for side in ["Left", "Right"]:
		for i in [1, 2, 3]:
			var key := "%sHandIndex%d" % [side, i]
			_bones[key] = _find(skeleton, key)


static func _find(skeleton: Skeleton3D, key: String) -> int:
	var index := skeleton.find_bone("mixamorig_" + key)
	return index if index != -1 else skeleton.find_bone(key)


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or _bones.is_empty():
		return
	_time += delta
	var wave := sin(_time * TAU * BREATH_RATE)
	var breath := wave * idle
	# 0 al acabar de espirar, 1 con el pecho lleno.
	var inhale := (wave + 1.0) * 0.5
	var side := Vector3.RIGHT
	# Pecho hacia atrás y arriba; el cuello lo devuelve casi todo.
	_turn(skeleton, "Spine1", side, -deg_to_rad(BREATH_CHEST * 0.4) * breath)
	_turn(skeleton, "Spine2", side, -deg_to_rad(BREATH_CHEST * 0.6) * breath)
	_turn(skeleton, "Neck", side, deg_to_rad(BREATH_NECK) * breath)
	var swell := 1.0 + BREATH_SWELL * inhale * idle
	var chest: int = _bones.get("Spine2", -1)
	if chest != -1 and swell != 1.0:
		skeleton.set_bone_pose_scale(chest, skeleton.get_bone_pose_scale(chest) * swell)
		for key in ["Neck", "LeftShoulder", "RightShoulder"]:
			var child: int = _bones.get(key, -1)
			if child != -1:
				skeleton.set_bone_pose_scale(child, skeleton.get_bone_pose_scale(child) / swell)
	var arms := lerpf(MOVING_ARMS, 1.0, idle)
	for s in [["Left", 1.0], ["Right", -1.0]]:
		var name: String = s[0]
		var out := Vector3(s[1], 0.0, 0.0)
		# Hombros: suben al respirar (giro alrededor de delante, hacia arriba).
		_turn(skeleton, name + "Shoulder", Vector3.BACK, deg_to_rad(BREATH_SHOULDERS) * breath * s[1])
		# Brazo: se aparta del cuerpo hacia su lado.
		var spread := ARM_OUT + (RIGHT_ARM_EXTRA if name == "Right" else 0.0) + STRONG_ARM_OUT * strong
		_swing(skeleton, name + "Arm", name + "ForeArm", out, deg_to_rad(spread) * arms)
		_swing(skeleton, name + "Arm", name + "ForeArm", Vector3.FORWARD, deg_to_rad(ARM_BACK) * idle)
		# Antebrazo: la palma hacia el muslo.
		_twist(skeleton, name + "ForeArm", name + "Hand", -deg_to_rad(forearm_twist) * s[1] * idle)
		# Codo: el antebrazo hacia delante.
		_swing(skeleton, name + "ForeArm", name + "Hand", Vector3.BACK, deg_to_rad(ELBOW_BEND) * idle)
		# Muñeca hacia delante y algo hacia fuera; dedos un poco curvados hacia delante.
		var relax := idle
		_swing(skeleton, name + "Hand", name + "HandIndex1", Vector3.BACK + out * 0.25,
				deg_to_rad(WRIST_BEND + FINGER_BREATH * inhale) * relax)
		for i in [1, 2, 3]:
			var bone := "%sHandIndex%d" % [name, i]
			var child := "%sHandIndex%d" % [name, i + 1]
			_swing(skeleton, bone, child, Vector3.BACK - out * 0.3,
					deg_to_rad(FINGER_BEND + FINGER_BREATH * inhale) * relax)


## Gira el hueso `key` alrededor de `axis` (espacio del esqueleto) sobre su propio origen.
func _turn(skeleton: Skeleton3D, key: String, axis: Vector3, angle: float) -> void:
	var bone: int = _bones.get(key, -1)
	if bone == -1 or absf(angle) < 1e-5:
		return
	_apply(skeleton, bone, Quaternion(axis.normalized(), angle))


## Gira el hueso `key` para que su punta (el hueso `tip`) vaya hacia `toward`.
func _swing(skeleton: Skeleton3D, key: String, tip: String, toward: Vector3, angle: float) -> void:
	var bone: int = _bones.get(key, -1)
	var end := skeleton.find_bone("mixamorig_" + tip)
	if end == -1:
		end = skeleton.find_bone(tip)
	if bone == -1 or end == -1 or absf(angle) < 1e-5:
		return
	var from := skeleton.get_bone_global_pose(bone).origin
	var dir := skeleton.get_bone_global_pose(end).origin - from
	var axis := dir.cross(toward)
	if axis.length() < 1e-12:
		return
	_apply(skeleton, bone, Quaternion(axis.normalized(), angle))


## Gira el hueso `key` sobre sí mismo (alrededor de la recta hasta `tip`).
func _twist(skeleton: Skeleton3D, key: String, tip: String, angle: float) -> void:
	var bone: int = _bones.get(key, -1)
	var end := skeleton.find_bone("mixamorig_" + tip)
	if end == -1:
		end = skeleton.find_bone(tip)
	if bone == -1 or end == -1 or absf(angle) < 1e-5:
		return
	var dir := skeleton.get_bone_global_pose(end).origin - skeleton.get_bone_global_pose(bone).origin
	if dir.length() < 1e-12:
		return
	_apply(skeleton, bone, Quaternion(dir.normalized(), angle))


## Añade el giro `turn` (en el espacio del esqueleto) a la pose del hueso.
func _apply(skeleton: Skeleton3D, bone: int, turn: Quaternion) -> void:
	var parent := skeleton.get_bone_parent(bone)
	var parent_rot := skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion() \
			if parent != -1 else Quaternion.IDENTITY
	var local := skeleton.get_bone_pose_rotation(bone)
	skeleton.set_bone_pose_rotation(bone, (parent_rot.inverse() * turn * parent_rot * local).normalized())
