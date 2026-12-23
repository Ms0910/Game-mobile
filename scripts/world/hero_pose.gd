class_name HeroPose
extends SkeletonModifier3D
## Retoques de la pose del protagonista encima de las animaciones de Mixamo. Va como hijo
## del esqueleto, así que se aplica cada fotograma después del AnimationPlayer:
## - Brazos: el reposo de Mixamo los deja pegados al cuerpo y las manos se meten en los
##   muslos; se separan un poco (ARM_OUT) y se doblan algo los codos (ELBOW_BEND). Al
##   andar se separan menos (MOVING_ARMS), lo justo para no rozar la barriga. Con el cuerpo
##   grande, algo más (STRONG_ARM_OUT).
## - Proporciones (_proportions): la cabeza algo menor que la de la malla; y con el cuerpo grande
##   (strong), menor aún, hombros más anchos y piernas más largas.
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
## Con el cuerpo grande (strong), el tronco y los dorsales son más anchos: los brazos se
## separan esto más, en grados, y salen de más afuera (SHOULDER_OUT).
const STRONG_ARM_OUT := 2.0
## Proporciones del cuerpo grande, que se ponen en los huesos (así valen para todos los clips):
## - SHOULDER_OUT: cuánto se corren los brazos hacia fuera, en partes del largo del brazo
##   (de hombro a codo). Son hombros más anchos sin engordar el brazo.
## - LEGS: cuánto se alargan las piernas; la cadera sube lo mismo y los pies siguen en el suelo.
## - STRONG_HEAD: tamaño de la cabeza respecto a la del cuerpo normal (el modelo entero ya crece,
##   HeroModel.BUILD_SCALE).
## Si se cambian LEGS, HEAD o STRONG_HEAD, hay que volver a medir HeroModel.BUILD_SCALE y
## BUILD_HEIGHT.
const SHOULDER_OUT := 0.20
const LEGS := 1.06
const STRONG_HEAD := 0.95
## Tamaño de la cabeza respecto a la de la malla, en todos los cuerpos.
const HEAD := 0.91
const ELBOW_BEND := 6.0
## Parte de la separación de los brazos que se queda al andar o correr.
const MOVING_ARMS := 0.5
## En marcha, cuánto se endereza la muñeca del adulto (el clip la echa hacia atrás).
const MOVING_WRIST := 0.65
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
## Tamaño de la cabeza (el adulto lleva la suya tal cual: 1).
var head_size := HEAD
## Lo que se separan los brazos, en grados, y lo que se abre de más el derecho (con el adulto, menos).
var arm_out := ARM_OUT
var right_extra := RIGHT_ARM_EXTRA
## Con dedos de verdad (el adulto): quieto del todo y en marcha en parte (MOVING_WRIST), la muñeca sigue al antebrazo y los dedos los pone
## HeroGestures. En grados, lo que se dobla la muñeca hacia la palma; NAN, la mano del clip.
var wrist_rest := NAN
## Parte de SHOULDER_OUT que se usa (la complexión femenina, menos; lo pone HeroModel).
var shoulders := 1.0

var _time := 0.0
var _bones := {}
## Postura: giro fijo de cada hueso del tronco, en grados (negativo, hacia atrás). El adulto la usa
## para ir erguido (AdultModel.POSTURE).
var posture := {}
## Cadenas de dedos que hay: el rig de Mixamo solo tiene una; el adulto, las cuatro.
var _fingers: Array[String] = []
## Altura del suelo en el esqueleto (la de la punta de los pies en reposo).
var _floor_y := 0.0


func _ready() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	for key in ["Spine1", "Spine2", "Neck", "LeftShoulder", "RightShoulder", "LeftArm", "RightArm",
			"LeftForeArm", "RightForeArm", "LeftHand", "RightHand", "Hips", "LeftUpLeg", "RightUpLeg",
			"LeftFoot", "RightFoot", "LeftToe_End", "RightToe_End", "Head"]:
		_bones[key] = _find(skeleton, key)
	for finger: String in ["Index", "Middle", "Ring", "Pinky"]:
		if _find(skeleton, "LeftHand%s1" % finger) == -1:
			continue
		_fingers.append(finger)
		for side in ["Left", "Right"]:
			for i in [1, 2, 3]:
				var key := "%sHand%s%d" % [side, finger, i]
				_bones[key] = _find(skeleton, key)
	for key in ["LeftToe_End", "LeftFoot"]:
		if _bones[key] != -1:
			_floor_y = skeleton.get_bone_global_rest(_bones[key]).origin.y
			break


static func _find(skeleton: Skeleton3D, key: String) -> int:
	var index := skeleton.find_bone("mixamorig_" + key)
	return index if index != -1 else skeleton.find_bone(key)


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or _bones.is_empty():
		return
	_time += delta
	_proportions(skeleton)
	var wave := sin(_time * TAU * BREATH_RATE)
	var breath := wave * idle
	# 0 al acabar de espirar, 1 con el pecho lleno.
	var inhale := (wave + 1.0) * 0.5
	var side := Vector3.RIGHT
	for key in posture:
		_turn(skeleton, key, side, deg_to_rad(posture[key]))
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
		var spread := arm_out + (right_extra if name == "Right" else 0.0) + STRONG_ARM_OUT * strong
		_swing(skeleton, name + "Arm", name + "ForeArm", out, deg_to_rad(spread) * arms)
		_swing(skeleton, name + "Arm", name + "ForeArm", Vector3.FORWARD, deg_to_rad(ARM_BACK) * idle)
		# Antebrazo: la palma hacia el muslo.
		_twist(skeleton, name + "ForeArm", name + "Hand", -deg_to_rad(forearm_twist) * s[1] * idle)
		# Codo: el antebrazo hacia delante.
		_swing(skeleton, name + "ForeArm", name + "Hand", Vector3.BACK, deg_to_rad(ELBOW_BEND) * idle)
		# Muñeca hacia delante y algo hacia fuera; dedos un poco curvados hacia delante.
		var relax := idle
		if not is_nan(wrist_rest):
			_rest_wrist(skeleton, name)
			continue
		_swing(skeleton, name + "Hand", name + "HandIndex1", Vector3.BACK + out * 0.25,
				deg_to_rad(WRIST_BEND + FINGER_BREATH * inhale) * relax)
		for finger in _fingers:
			for i in [1, 2, 3]:
				var bone := "%sHand%s%d" % [name, finger, i]
				var child := "%sHand%s%d" % [name, finger, i + 1]
				_swing(skeleton, bone, child, Vector3.BACK - out * 0.3,
						deg_to_rad(FINGER_BEND + FINGER_BREATH * inhale) * relax)


## Muñeca en línea con el antebrazo, como en la malla, y algo doblada hacia la palma.
func _rest_wrist(skeleton: Skeleton3D, side: String) -> void:
	var hand: int = _bones[side + "Hand"]
	var rest := skeleton.get_bone_rest(hand).basis.get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(hand, skeleton.get_bone_pose_rotation(hand).slerp(rest, lerpf(MOVING_WRIST, 1.0, idle)))
	var at := func(key: String) -> Vector3: return skeleton.get_bone_global_pose(_find(skeleton, side + "Hand" + key)).origin
	var forward: Vector3 = at.call("Middle1") - skeleton.get_bone_global_pose(hand).origin
	var palm := forward.cross(at.call("Index1") - at.call("Pinky1")) * (1.0 if side == "Left" else -1.0)
	_apply(skeleton, hand, Quaternion(forward.cross(palm).normalized(), deg_to_rad(wrist_rest) * idle))


## Proporciones: la cabeza algo menor y, con el cuerpo grande, hombros más anchos y piernas más
## largas. Va antes que los giros.
func _proportions(skeleton: Skeleton3D) -> void:
	# Cabeza: se encoge desde el cuello. La barbilla y la mandíbula siguen en parte al cuello, y
	# si solo se encogiera la cabeza la piel taparía la boca, que va en la lámina de la cara.
	var neck: int = _bones["Neck"]
	if neck != -1:
		skeleton.set_bone_pose_scale(neck, skeleton.get_bone_pose_scale(neck) * head_size * lerpf(1.0, STRONG_HEAD, strong))
	if strong <= 0.0:
		return
	# Piernas: crecen desde la cadera, que sube lo que crece su parte por encima del suelo
	# (así el pie que pisa sigue pisando, con la pierna recta o doblada).
	var legs := lerpf(1.0, LEGS, strong)
	var hips: int = _bones["Hips"]
	var left: int = _bones["LeftUpLeg"]
	var right: int = _bones["RightUpLeg"]
	if hips != -1 and left != -1 and right != -1:
		var joint := (skeleton.get_bone_global_pose(left).origin.y + skeleton.get_bone_global_pose(right).origin.y) * 0.5
		var lift := maxf(joint - _floor_y, 0.0) * (legs - 1.0)
		_move(skeleton, hips, Vector3.UP * lift)
		for leg in [left, right]:
			skeleton.set_bone_pose_scale(leg, skeleton.get_bone_pose_scale(leg) * legs)
	# Hombros: el brazo entero se corre hacia fuera, en la dirección de un hombro al otro.
	var arm_left: int = _bones["LeftArm"]
	var arm_right: int = _bones["RightArm"]
	var elbow: int = _bones["LeftForeArm"]
	if arm_left != -1 and arm_right != -1 and elbow != -1:
		var from := skeleton.get_bone_global_pose(arm_left).origin
		var across := (from - skeleton.get_bone_global_pose(arm_right).origin).normalized()
		var out := across * from.distance_to(skeleton.get_bone_global_pose(elbow).origin) \
				* SHOULDER_OUT * shoulders * strong
		_move(skeleton, arm_left, out)
		_move(skeleton, arm_right, -out)


## Mueve un hueso `offset` (en el espacio del esqueleto).
func _move(skeleton: Skeleton3D, bone: int, offset: Vector3) -> void:
	var parent := skeleton.get_bone_parent(bone)
	if parent != -1:
		offset = skeleton.get_bone_global_pose(parent).basis.inverse() * offset
	skeleton.set_bone_pose_position(bone, skeleton.get_bone_pose_position(bone) + offset)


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
static func _apply(skeleton: Skeleton3D, bone: int, turn: Quaternion) -> void:
	var parent := skeleton.get_bone_parent(bone)
	var parent_rot := skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion() \
			if parent != -1 else Quaternion.IDENTITY
	var local := skeleton.get_bone_pose_rotation(bone)
	skeleton.set_bone_pose_rotation(bone, (parent_rot.inverse() * turn * parent_rot * local).normalized())
